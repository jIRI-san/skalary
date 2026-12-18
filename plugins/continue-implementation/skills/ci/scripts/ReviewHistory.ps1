#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [switch]$ReadOnly,
    [string]$EntryJson,
    [switch]$EntryInput,
    [switch]$AsJson,
    [ValidatePattern('^[0-9a-f]{6}$')][string]$PlanId,
    [string]$SessionId
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking

$recordByteLimit = 1MB

function Write-HistoryOutput($Value) {
    if ($AsJson) { return $Value | ConvertTo-Json -Depth 14 -EscapeHandling EscapeNonAscii }
    return [pscustomobject]$Value
}

function Assert-SafeReviewText($Value) {
    if ($Value -is [string]) {
        if (@(Find-HighConfidenceSecret -Value $Value).Count) { throw 'Sensitive review history was withheld.' }
    }
    elseif ($Value -is [System.Collections.IDictionary]) {
        foreach ($item in $Value.Values) { Assert-SafeReviewText $item }
    }
    elseif ($Value -is [array]) {
        foreach ($item in $Value) { Assert-SafeReviewText $item }
    }
}

function Assert-RegularHistoryPath([string]$Path, [switch]$Directory) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.PSIsContainer -ne [bool]$Directory) {
        throw 'Review history requires regular files and directories.'
    }
}

function Read-HistoryRecord([string]$Path, [long]$SelectedLength = $recordByteLimit) {
    Assert-RegularHistoryPath $Path
    $stream = [IO.File]::OpenRead($Path)
    try {
        if ($stream.Length -gt $recordByteLimit) { throw 'Review record exceeds the 1 MiB limit.' }
        if ($stream.Length -gt $SelectedLength) { throw 'Review record grew during selection; refresh review history.' }
        $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
        try { $text = $reader.ReadToEnd() }
        finally { $reader.Dispose() }
    }
    finally { $stream.Dispose() }
    $record = $text | ConvertFrom-Json -AsHashtable
    Assert-SafeReviewText $record
    if ($record.Version -ne 1 -or $record.Id -cnotmatch '^[a-z0-9][a-z0-9._-]{0,95}$' -or
        $record.Id -cne [IO.Path]::GetFileNameWithoutExtension($Path) -or
        $record.Kind -cnotin @('dr', 'cr') -or $record.Status -cnotin @('running', 'complete', 'incomplete') -or
        $record.Findings -isnot [array] -or $record.Decisions -isnot [array]) {
        throw 'Invalid review history record.'
    }
    foreach ($field in 'StartedAt', 'UpdatedAt') {
        if ($record[$field] -is [DateTime]) { $record[$field] = $record[$field].ToUniversalTime().ToString('o') }
    }
    foreach ($field in 'Title', 'Scope', 'Source', 'StartedAt', 'UpdatedAt') {
        $null = Require-Text $record[$field] $field
    }
    $findingIds = @{}
    foreach ($finding in $record.Findings) {
        $findingId = Require-Text $finding.Id 'Finding ID'
        $null = Require-Text $finding.Text 'Finding text'
        if ($findingIds.ContainsKey($findingId)) { throw 'Duplicate recorded finding ID.' }
        $findingIds[$findingId] = $true
    }
    foreach ($decision in $record.Decisions) {
        if (-not $findingIds.ContainsKey([string]$decision.FindingId) -or
            $decision.Actor -cnotin @('agent', 'operator') -or
            $decision.Outcome -cnotin @('accepted', 'rejected', 'deferred', 'fixed', 'needs-operator')) {
            throw 'Invalid recorded finding disposition.'
        }
        $null = Require-Text $decision.Reason 'Decision reason'
    }
    if ($record.Status -ceq 'running') {
        if ($record.Verdict -or $record.Report -or $record.Findings.Count -or $record.Decisions.Count) {
            throw 'Unfinished review contains a result.'
        }
    }
    else {
        $null = Require-Text $record.Report 'Report'
        if (($record.Status -ceq 'incomplete' -and $record.Verdict -cne 'incomplete') -or
            ($record.Status -ceq 'complete' -and $record.Verdict -cnotin @('clean', 'findings')) -or
            ($record.Verdict -ceq 'clean' -and $record.Findings.Count) -or
            ($record.Verdict -ceq 'findings' -and -not $record.Findings.Count)) {
            throw 'Invalid recorded review verdict.'
        }
    }
    return $record
}

function Require-Text($Value, [string]$Label) {
    if ($Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Value)) { throw "$Label is required." }
    return $Value
}

try {
    if (-not [IO.Path]::IsPathFullyQualified($RepoRoot)) { throw 'Review history requires an absolute repository root.' }
    $common = & git -C $RepoRoot rev-parse --path-format=absolute --git-common-dir 2>$null
    if ($LASTEXITCODE -or @($common).Count -ne 1) { throw 'Review history requires a Git repository.' }
    $identity = [IO.Path]::GetFullPath([string]$common)
    if ($IsWindows) { $identity = $identity.ToLowerInvariant() }
    $key = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($identity))).ToLowerInvariant()
    $homePath = if ($env:COPILOT_HOME) { $env:COPILOT_HOME } else { Join-Path $HOME '.copilot' }
    if (-not [IO.Path]::IsPathFullyQualified($homePath)) { throw 'COPILOT_HOME must be absolute.' }
    $directory = $homePath
    foreach ($segment in 'extensions', 'planning-execution-canvas', 'artifacts', 'reviews', $key) {
        $directory = Join-Path $directory $segment
        Assert-RegularHistoryPath $directory -Directory
    }
    if ($ReadOnly) {
        $runs = @()
        $totalCount = 0
        if (Test-Path -LiteralPath $directory) {
            [IO.FileSystemInfo[]]$files = @(Get-ChildItem -LiteralPath $directory -Filter '*.json' -Force -ErrorAction Stop)
            $totalCount = $files.Count
            [Array]::Sort($files, [Comparison[IO.FileSystemInfo]]{
                param($left, $right)
                $byUpdate = $right.LastWriteTimeUtc.CompareTo($left.LastWriteTimeUtc)
                if ($byUpdate -ne 0) { return $byUpdate }
                return [StringComparer]::Ordinal.Compare($left.Name, $right.Name)
            })
            $remaining = 8MB
            $selected = @(foreach ($file in $files) {
                if ($remaining -eq 0) { break }
                Assert-RegularHistoryPath $file.FullName
                $length = $file.Length
                if ($length -gt $recordByteLimit) { throw 'Review record exceeds the 1 MiB limit.' }
                if ($length -gt $remaining) { break }
                $remaining -= $length
                [pscustomobject]@{ Path = $file.FullName; Length = $length }
            })
            $runs = @($selected | ForEach-Object { Read-HistoryRecord $_.Path $_.Length })
        }
        return Write-HistoryOutput ([ordered]@{
            Runs = $runs; Error = $null; Directory = $directory
            TotalCount = $totalCount; OmittedCount = $totalCount - $runs.Count
        })
    }
    if ($EntryInput) {
        $inputReader = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.UTF8Encoding]::new($false, $true))
        try { $EntryJson = $inputReader.ReadToEnd() }
        finally { $inputReader.Dispose() }
    }
    $entry = (Require-Text $EntryJson 'EntryJson') | ConvertFrom-Json -AsHashtable
    Assert-SafeReviewText $entry
    if ($entry.Action -cnotin @('start', 'result', 'decision')) { throw 'Use start, result or decision.' }
    $id = if ($entry.Action -ceq 'start' -and -not $entry['Id']) { [guid]::NewGuid().ToString('N') } else { $entry['Id'] }
    if ($id -isnot [string] -or $id -cnotmatch '^[a-z0-9][a-z0-9._-]{0,95}$') { throw 'Invalid review ID.' }
    $path = Join-Path $directory "$id.json"
    $now = [DateTime]::UtcNow.ToString('o')
    if ($entry.Action -ceq 'start') {
        if (Test-Path -LiteralPath $path) { throw 'Review ID already exists; do not restart an existing run.' }
        if ($entry.Kind -cnotin @('dr', 'cr')) { throw 'Review kind must be dr or cr.' }
        $record = [ordered]@{
            Version = 1; Id = $id; Kind = $entry.Kind
            Title = Require-Text $entry.Title 'Title'
            Scope = Require-Text $entry.Scope 'Scope'
            Source = Require-Text $entry.Source 'Source'
            PlanId = $PlanId; SessionId = $SessionId; StartedAt = $now; UpdatedAt = $now
            Status = 'running'; Verdict = $null; Report = $null; ReportReference = $null
            Findings = @(); Decisions = @()
        }
    }
    else {
        $record = Read-HistoryRecord $path
        if ($entry.Action -ceq 'result') {
            if ($record.Status -cne 'running') { throw 'A completed review result cannot be replaced; start a new run for another review.' }
            if ($entry.Verdict -cnotin @('clean', 'findings', 'incomplete')) { throw 'Invalid review verdict.' }
            if ($entry.Findings -isnot [array]) { throw 'Findings must be an array, including when empty.' }
            $findings = @($entry.Findings | ForEach-Object {
                [ordered]@{ Id = Require-Text $_.Id 'Finding ID'; Text = Require-Text $_.Text 'Finding text' }
            })
            $ids = @{}
            foreach ($finding in $findings) {
                if ($ids.ContainsKey($finding.Id)) { throw 'Finding IDs must be unique within the review.' }
                $ids[$finding.Id] = $true
            }
            if (($entry.Verdict -ceq 'clean' -and $findings.Count) -or
                ($entry.Verdict -ceq 'findings' -and -not $findings.Count)) {
                throw 'Review verdict does not match the recorded findings.'
            }
            $record.Status = if ($entry.Verdict -ceq 'incomplete') { 'incomplete' } else { 'complete' }
            $record.Verdict = $entry.Verdict
            $record.Report = Require-Text $entry.Report 'Report'
            $record.ReportReference = if ($entry['ReportReference']) { Require-Text $entry['ReportReference'] 'Report reference' } else { $null }
            $record.Findings = $findings
        }
        else {
            if (@($record.Findings | Where-Object Id -CEQ $entry.FindingId).Count -ne 1) { throw 'Select an existing finding.' }
            if ($entry.Outcome -cnotin @('accepted', 'rejected', 'deferred', 'fixed', 'needs-operator')) { throw 'Invalid finding outcome.' }
            if ($entry.Actor -cnotin @('agent', 'operator')) { throw 'Decision actor must be agent or operator.' }
            $record.Decisions += [ordered]@{
                FindingId = $entry.FindingId; Outcome = $entry.Outcome; Actor = $entry.Actor
                Reason = Require-Text $entry.Reason 'Decision reason'
                Reference = if ($entry['Reference']) { Require-Text $entry['Reference'] 'Decision reference' } else { $null }
                RecordedAt = $now
            }
        }
        $record.UpdatedAt = $now
    }
    $json = $record | ConvertTo-Json -Depth 12
    if ([Text.Encoding]::UTF8.GetByteCount($json) -gt $recordByteLimit) { throw 'Review record exceeds the 1 MiB limit.' }
    [void][IO.Directory]::CreateDirectory($directory)
    $temporary = Join-Path $directory ".$id.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($temporary, $json, [Text.UTF8Encoding]::new($false))
        [IO.File]::Move($temporary, $path, $entry.Action -cne 'start')
    }
    finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force } }
    Write-HistoryOutput ([ordered]@{ Id = $id; Path = $path; Status = $record.Status })
}
catch {
    if (-not $ReadOnly) { throw }
    Write-HistoryOutput ([ordered]@{ Runs = @(); Error = "Review history unavailable: $($_.Exception.Message)"; Directory = $null })
}
