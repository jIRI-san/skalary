#requires -Version 7.0
<#
.SYNOPSIS
Emits deterministic cross-plan REQ / RISK / decision records and filtered historical intent candidates.

.DESCRIPTION
`/cip` reconciles a new plan against what earlier plans already required, risked, and decided. Parsing
every plan for that is expensive and grows with the archive, so this script aggregates the records once
into an addressable index — markdown for reading, JSON for tooling. A supplied case-insensitive filter
also searches intent statements in active/archived plans and epic Goal/Decomposition notes, returning
only bounded, provenance-bearing snippets.

Coverage is the whole corpus: active *and* archived plans, in both the `plan.md` + `assets/` layout and
the legacy in-`plan.md` layout. Layout resolution is delegated to `Get-PlanMetadata`/`Resolve-PlanSection`
so the index sees exactly what the validator sees. Filtered lookups reuse screened archived plan
records in a local cache keyed by source bytes; active plans and epic intent are always read live.

The output is deterministic by construction: plans and records are ordered by their own ids (ordinal, not
culture-sensitive), paths are repo-relative with forward slashes, and nothing timestamped or
environment-derived is emitted. Two runs over the same tree produce byte-identical text.

A plan that cannot be parsed is reported in an `errors` list rather than aborting the whole index: one
malformed archived plan must not make the index unusable mid-interview. The failure stays visible.
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path,

    [ValidateSet('Markdown', 'Json')]
    [string]$Format = 'Markdown',

    # Regex (case-insensitive) applied to plan titles, requirement/risk/decision text, and intent.
    # The full index across an aged archive is large; reconciling one topic should not mean reading all of it.
    [string]$Filter
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -Force -DisableNameChecking

$repoRootPath = [System.IO.Path]::GetFullPath($RepoRoot)

# A mis-rooted invocation must not read as "no prior art". The `prior-art` gate treats an empty index as
# "nothing to reconcile", so resolving a wrong -RepoRoot to a clean empty result would silently unblock
# drafting. A repo that genuinely has no plans still has the corpus folder.
$plansRoot = Join-Path $repoRootPath 'docs/implementation-plans'
if (-not (Test-Path -LiteralPath $plansRoot -PathType Container)) {
    throw "No plan corpus at '$plansRoot'. Pass -RepoRoot pointing at the repository root; an unresolvable root must not read as an empty index."
}
$corpusContext = New-PlanCorpusConfinementContext -RepoRoot $repoRootPath

function ConvertTo-IndexText {
    param([AllowNull()][AllowEmptyString()][string]$Text)

    if ([string]::IsNullOrWhiteSpace($Text)) { return '' }
    return ((($Text -replace "`r`n", ' ') -replace "[`r`n`t]+", ' ') -replace '\s+', ' ').Trim()
}

function ConvertTo-RepoRelativePath {
    param([Parameter(Mandatory)][string]$Path)

    $full = [System.IO.Path]::GetFullPath($Path)
    $prefix = $repoRootPath.TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
    if ($full.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
        $full = $full.Substring($prefix.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
    }
    return ($full -replace '\\', '/')
}

function Get-PlanTitle {
    param([Parameter(Mandatory)][AllowEmptyCollection()][AllowEmptyString()][string[]]$Line)

    foreach ($candidate in $Line) {
        if ($candidate -match '^\s*#\s+(?<title>.+?)\s*$') {
            return (ConvertTo-IndexText $Matches.title)
        }
    }
    return ''
}

function Read-IndexIntent {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string[]]$SectionNames,
        [object]$Context
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    if ($null -eq $Context) {
        $Context = New-PlanConfinementContext -PlanDir ([IO.Path]::GetDirectoryName($Path)) `
            -CorpusContext $corpusContext
    }
    $stream = Open-ConfinedPlanFile -Context $Context -Path $Path
    try {
        $reader = [System.IO.StreamReader]::new($stream, [System.Text.UTF8Encoding]::new($false, $true), $true)
        try {
            $raw = $reader.ReadToEnd()
        }
        finally {
            $reader.Dispose()
        }
    }
    finally {
        $stream.Dispose()
    }

    $lines = Remove-FencedCodeBlocks -Lines (($raw -replace "`r`n", "`n").Split("`n"))
    $rows = [System.Collections.Generic.List[object]]::new()
    $activeSection = $null
    foreach ($line in $lines) {
        if ($line -match '^##\s+(?<section>.+?)\s*#*\s*$') {
            $heading = $Matches.section.Trim()
            $activeSection = if ($SectionNames -icontains $heading) { $heading }
            continue
        }
        if ($activeSection) { $rows.Add([ordered]@{ section = $activeSection; line = [string]$line }) }
    }
    return [ordered]@{ rows = $rows.ToArray() }
}

function Get-FilteredIntentCandidate {
    param(
        [Parameter(Mandatory)][string]$Kind,
        [Parameter(Mandatory)][string]$Id,
        [Parameter(Mandatory)][bool]$IsArchived,
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][System.Text.RegularExpressions.Regex]$Pattern,
        [Parameter(Mandatory)][string]$RecordPath,
        [System.Collections.IDictionary]$Intent
    )

    $selectedLines = [System.Collections.Generic.List[object]]::new()
    $secretMatchOmitted = $false
    if ($null -ne $Intent) {
        foreach ($row in $Intent.rows) {
            if (-not $Pattern.IsMatch($row.line)) { continue }
            $snippet = ConvertTo-IndexText $row.line
            if ([string]::IsNullOrWhiteSpace($snippet)) { continue }
            if (@(Find-HighConfidenceSecret -Value $snippet).Count -gt 0) {
                $secretMatchOmitted = $true
                continue
            }
            if ($snippet.Length -gt 240) { $snippet = $snippet.Substring(0, 240) }
            $selectedLines.Add([pscustomobject]@{ Section = $row.section; Snippet = $snippet })
        }
    }

    if ($selectedLines.Count -eq 0) {
        if (-not $secretMatchOmitted -and -not $Pattern.IsMatch($Title)) { return $null }
        return [pscustomobject][ordered]@{
            kind = $Kind
            id = $Id
            path = $RecordPath
            isArchived = $IsArchived
            matchedSection = $null
            snippets = @()
            missingContextReason = if ($secretMatchOmitted) { 'Matching intent text was omitted by secret screening.' }
            elseif ($null -eq $Intent) { 'Intent artifact does not exist.' }
            else { 'No matching statement was found in the available intent sections.' }
        }
    }

    $snippets = @($selectedLines | Select-Object -First 3)
    $sections = @($snippets | ForEach-Object Section | Select-Object -Unique)
    return [pscustomobject][ordered]@{
        kind = $Kind
        id = $Id
        path = $RecordPath
        isArchived = $IsArchived
        matchedSection = $sections -join ', '
        snippets = @($snippets | ForEach-Object Snippet)
        missingContextReason = $null
    }
}

function Read-IndexPlan {
    param($Entry, [string]$PlanFile, [switch]$IncludeIntent)

    $metadata = Get-PlanMetadata -Path $PlanFile -RepoRoot $repoRootPath
    $intent = $null
    $intentPath = $null
    if ($IncludeIntent) {
        $intentPath = Resolve-PlanAssetPath -PlanDir $Entry.Path -Kind Intent -Layout $metadata.Layout
        # Validate the selected parent even when intent is absent; the stable open validates the file.
        $context = New-PlanConfinementContext -PlanDir ([IO.Path]::GetDirectoryName($intentPath)) `
            -CorpusContext $corpusContext
        $intent = Read-IndexIntent -Path $intentPath -Context $context `
            -SectionNames @('Goal', 'Desired outcome', 'Success signals', 'Non-goals', 'Definition of done')
    }

    $requirements = [System.Collections.Generic.List[object]]::new()
    foreach ($requirement in @($metadata.Requirements.Values | Sort-Object Number)) {
        $requirements.Add([ordered]@{
            id         = $requirement.Id
            text       = (ConvertTo-IndexText $requirement.Text)
            acceptance = (ConvertTo-IndexText $requirement.AcceptanceCriteria)
            steps      = (ConvertTo-IndexText $requirement.Steps)
        })
    }

    # Risks carry only their number in $metadata.Risks (the contiguity check consumes it as an int), so the
    # prose is read back off the resolved section lines rather than re-resolving the layout here.
    $riskRows = [System.Collections.Generic.List[object]]::new()
    foreach ($line in @($metadata.Sections['Risks'].Lines)) {
        if ($null -eq $line -or -not $line.Trim().StartsWith('|')) { continue }
        $cells = Split-MarkdownTableCells -Row $line
        if ($cells.Count -lt 2 -or $cells[0] -notmatch '^RISK-(?<num>\d+)$') { continue }
        $riskRows.Add([pscustomobject]@{
            Number     = [int]$Matches.num
            Record     = [ordered]@{
                id         = $cells[0]
                text       = (ConvertTo-IndexText $cells[1])
                mitigation = if ($cells.Count -ge 5) { (ConvertTo-IndexText $cells[4]) } else { '' }
            }
        })
    }
    $risks = @($riskRows | Sort-Object Number | ForEach-Object { $_.Record })

    return [ordered]@{
        Intent = $intent
        IntentPath = if ($intentPath) { ConvertTo-RepoRelativePath $intentPath }
        Record  = [ordered]@{
            id           = $entry.Id
            folderName   = $entry.FolderName
            planFile     = (ConvertTo-RepoRelativePath $planFile)
            title        = (Get-PlanTitle -Line $metadata.AllLines)
            scheme       = $entry.Scheme
            layout       = $metadata.Layout
            isArchived   = [bool]$entry.IsArchived
            requirements = @($requirements)
            risks        = $risks
            decisions    = @($metadata.Decisions | ForEach-Object { ConvertTo-IndexText $_ })
        }
    }
}

function Get-IndexTextHash {
    param([string]$Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))).Replace('-', '') }
    finally { $sha.Dispose() }
}

function Get-ArchiveIndexFingerprint {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $archive = [IO.DirectoryInfo]::new((Join-Path $plansRoot 'archived'))
        if (-not $archive.Exists) { return $null }
        if ($archive.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            Write-Verbose 'Archive cache bypassed: the archive is linked.'
            return $null
        }

        $inputs = [System.Collections.Generic.List[string]]::new()
        $inputs.Add($parserFingerprint)
        foreach ($dir in ($archive.GetDirectories() | Sort-Object -Property Name -CaseSensitive)) {
            if (-not (ConvertFrom-PlanFolderName -FolderName $dir.Name)) { continue }
            if ($dir.Attributes -band [IO.FileAttributes]::Hidden) { continue }
            if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-Verbose "Archive cache bypassed: '$($dir.Name)' is linked."
                return $null
            }
            $assets = [IO.DirectoryInfo]::new((Join-Path $dir.FullName 'assets'))
            if ([int]$assets.Attributes -ne -1 -and ($assets.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                Write-Verbose "Archive cache bypassed: '$($dir.Name)' has linked assets."
                return $null
            }
            $inputs.Add($dir.Name)
            # Keep the fingerprint in step with the layout inputs read by PlanState.
            foreach ($path in @('plan.md', 'intent.md', 'assets/intent.md', 'assets/requirements.md',
                    'assets/risks.md', 'assets/decisions.md')) {
                $file = [IO.FileInfo]::new((Join-Path $dir.FullName $path))
                $attributes = $file.Attributes
                if ([int]$attributes -eq -1) { continue }
                if ($attributes -band ([IO.FileAttributes]::Directory -bor [IO.FileAttributes]::ReparsePoint)) {
                    Write-Verbose "Archive cache bypassed: '$($dir.Name)/$path' is not a regular file."
                    return $null
                }
                $stream = $file.OpenRead()
                try { $inputs.Add("$path=$([BitConverter]::ToString($sha.ComputeHash($stream)))") }
                finally { $stream.Dispose() }
            }
        }
        return (Get-IndexTextHash ($inputs -join "`0"))
    }
    catch [IO.IOException], [UnauthorizedAccessException] {
        Write-Warning "Unable to fingerprint archived plans; reading Markdown: $($_.Exception.Message)"
        return $null
    }
    finally { $sha.Dispose() }
}

function Read-ArchiveIndexCache {
    param([string]$Path, [string]$Fingerprint)
    try {
        $file = [IO.FileInfo]::new($Path)
        if ([int]$file.Attributes -eq -1) { return $null }
        if ($file.Attributes -band ([IO.FileAttributes]::Directory -bor [IO.FileAttributes]::ReparsePoint)) {
            throw [IO.InvalidDataException]::new('Cache path is not a regular file.')
        }
        $cache = [Management.Automation.PSSerializer]::Deserialize([IO.File]::ReadAllText($Path))
        if ($cache -isnot [System.Collections.IDictionary] -or -not $cache.Contains('fingerprint') -or
            -not $cache.Contains('plans') -or $cache.plans -isnot [System.Collections.IList]) {
            throw [IO.InvalidDataException]::new('Cache has an invalid shape.')
        }
        if ($cache.fingerprint -cne $Fingerprint) { return $null }

        $records = [System.Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
        foreach ($plan in $cache.plans) {
            if ($plan -isnot [System.Collections.IDictionary] -or $plan['Record'] -isnot [System.Collections.IDictionary] -or
                $plan.Record['folderName'] -isnot [string] -or
                -not $records.TryAdd($plan.Record.folderName, $plan)) {
                throw [IO.InvalidDataException]::new('Cache contains an invalid or duplicate plan.')
            }
        }
        return ,$records
    }
    catch [IO.IOException], [IO.InvalidDataException], [UnauthorizedAccessException], [Xml.XmlException],
          [Management.Automation.RuntimeException] {
        Write-Warning "Unable to read the archived plan cache; reading Markdown: $($_.Exception.Message)"
    }
    return $null
}

function Write-ArchiveIndexCache {
    param([string]$Path, [string]$Fingerprint, [object[]]$Plans)
    $directory = [IO.Path]::GetDirectoryName($Path)
    $tempPath = [IO.Path]::Combine($directory, "$([guid]::NewGuid().ToString('N')).tmp")
    try {
        [void][IO.Directory]::CreateDirectory($directory)
        $cache = [ordered]@{ fingerprint = $Fingerprint; plans = $Plans }
        [IO.File]::WriteAllText($tempPath, [Management.Automation.PSSerializer]::Serialize($cache, 12))
        [IO.File]::Move($tempPath, $Path, $true)
    }
    catch [IO.IOException], [UnauthorizedAccessException] {
        Write-Warning "Unable to save the archived plan cache: $($_.Exception.Message)"
    }
    finally {
        if ([IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -ErrorAction Continue
        }
    }
}

$errors = [System.Collections.Generic.List[string]]::new()
$planRecords = [System.Collections.Generic.List[object]]::new()
$intentCandidates = [System.Collections.Generic.List[object]]::new()
$filterPattern = if (-not [string]::IsNullOrWhiteSpace($Filter)) {
    [regex]::new($Filter, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
}
$archiveCachePath = $null
$archiveFingerprint = $null
$archiveRecords = $null
$newArchiveRecords = [System.Collections.Generic.List[object]]::new()
if ($filterPattern) {
    $cacheHome = if ($env:XDG_CACHE_HOME -and [IO.Path]::IsPathFullyQualified($env:XDG_CACHE_HOME)) {
        $env:XDG_CACHE_HOME
    }
    else { [Environment]::GetFolderPath('LocalApplicationData', 'DoNotVerify') }
    if ($cacheHome) {
        $sourcePaths = @($PSCommandPath, (Join-Path $PSScriptRoot 'PlanState.psm1'),
            (Join-Path $PSScriptRoot 'SecretGuard.psm1'))
        $parserFingerprint = ((Get-FileHash -LiteralPath $sourcePaths).Hash -join ':') + ":$($PSVersionTable.PSVersion)"
        $archiveFingerprint = Get-ArchiveIndexFingerprint
        if ($archiveFingerprint) {
            $rootHash = Get-IndexTextHash $corpusContext.PhysicalRepoPath
            $archiveCachePath = [IO.Path]::Combine($cacheHome, 'skalary', 'plan-index', "$rootHash.clixml")
            $archiveRecords = Read-ArchiveIndexCache -Path $archiveCachePath -Fingerprint $archiveFingerprint
            if ($null -ne $archiveRecords) {
                Write-Verbose "Reusing $($archiveRecords.Count) cached archived plan records."
            }
        }
    }
}

$planInventory = @(Get-PlanInventory -RepoRoot $repoRootPath)
foreach ($entry in $planInventory) {
    $planFile = Join-Path $entry.Path 'plan.md'
    if (-not (Test-Path -LiteralPath $planFile -PathType Leaf)) {
        $errors.Add("$(ConvertTo-RepoRelativePath $entry.Path): no plan.md")
        continue
    }

    try {
        $item = $null
        if (-not ($entry.IsArchived -and $null -ne $archiveRecords -and
                $archiveRecords.TryGetValue($entry.FolderName, [ref]$item))) {
            $item = Read-IndexPlan -Entry $entry -PlanFile $planFile -IncludeIntent:([bool]$filterPattern)
            if ($entry.IsArchived -and $archiveFingerprint -and $null -eq $archiveRecords) {
                # Preserve raw regex matching on intent lines without persisting an item that contains secrets.
                $text = $item | ConvertTo-Json -Depth 8
                if (@(Find-HighConfidenceSecret -Value $text).Count -eq 0) { $newArchiveRecords.Add($item) }
            }
        }
        if ($filterPattern) {
            $candidate = Get-FilteredIntentCandidate -Kind 'plan' -Id $entry.Id `
                -IsArchived ([bool]$entry.IsArchived) -Title $item.Record.title `
                -Pattern $filterPattern -RecordPath $item.IntentPath -Intent $item.Intent
            if ($candidate) { $intentCandidates.Add($candidate) }
        }
    }
    catch {
        # Repo-relative so the message is identical on any machine.
        $errors.Add("$(ConvertTo-RepoRelativePath $planFile): $(ConvertTo-IndexText ($_.Exception.Message.Replace($repoRootPath, '.')))")
        continue
    }

    $planRecords.Add([pscustomobject]@{
        Id = $entry.Id
        Folder = $entry.FolderName
        Record = $item.Record
    })
}

if ($newArchiveRecords.Count -gt 0 -and $archiveFingerprint -ceq (Get-ArchiveIndexFingerprint)) {
    Write-ArchiveIndexCache -Path $archiveCachePath -Fingerprint $archiveFingerprint -Plans $newArchiveRecords.ToArray()
}

if ($filterPattern) {
    foreach ($epic in @(Get-EpicInventory -RepoRoot $repoRootPath)) {
        try {
            $intent = Read-IndexIntent -Path $epic.EpicFile -SectionNames @('Goal', 'Decomposition notes')
            $candidate = Get-FilteredIntentCandidate -Kind 'epic' -Id $epic.Id `
                -IsArchived ([bool]$epic.IsArchived) -Title ([string]$epic.Title) `
                -Pattern $filterPattern -RecordPath (ConvertTo-RepoRelativePath $epic.EpicFile) -Intent $intent
            if ($candidate) { $intentCandidates.Add($candidate) }
        }
        catch {
            $errors.Add("$(ConvertTo-RepoRelativePath $epic.EpicFile): $(ConvertTo-IndexText ($_.Exception.Message.Replace($repoRootPath, '.')))")
        }
    }
}

$intentCandidates.Sort([System.Comparison[object]] {
    param($a, $b)
    $byKind = [string]::CompareOrdinal([string]$a.kind, [string]$b.kind)
    if ($byKind -ne 0) { return $byKind }
    $byId = [string]::CompareOrdinal([string]$a.id, [string]$b.id)
    if ($byId -ne 0) { return $byId }
    return [string]::CompareOrdinal([string]$a.path, [string]$b.path)
})

# Ordinal ordering, not Sort-Object: culture-aware comparison would let the same tree index differently on
# a different machine, which is exactly what the deterministic contract forbids.
$planRecords.Sort([System.Comparison[object]] {
    param($a, $b)
    $byId = [string]::CompareOrdinal($a.Id, $b.Id)
    if ($byId -ne 0) { return $byId }
    return [string]::CompareOrdinal($a.Folder, $b.Folder)
})
$errors.Sort([System.Comparison[string]] { param($a, $b) [string]::CompareOrdinal($a, $b) })

$plans = @($planRecords | ForEach-Object { $_.Record })

if ($filterPattern) {
    $pattern = $filterPattern
    $matched = [System.Collections.Generic.List[object]]::new()
    foreach ($plan in $plans) {
        $titleHit = $pattern.IsMatch([string]$plan.title)
        $plan.requirements = @($plan.requirements | Where-Object { $titleHit -or $pattern.IsMatch("$($_.id) $($_.text) $($_.acceptance)") })
        $plan.risks = @($plan.risks | Where-Object { $titleHit -or $pattern.IsMatch("$($_.id) $($_.text) $($_.mitigation)") })
        $plan.decisions = @($plan.decisions | Where-Object { $titleHit -or $pattern.IsMatch($_) })
        if ($titleHit -or @($plan.requirements).Count -gt 0 -or @($plan.risks).Count -gt 0 -or @($plan.decisions).Count -gt 0) {
            $matched.Add($plan)
        }
    }
    $plans = @($matched)
}

$activeCount = @($plans | Where-Object { -not $_.isArchived }).Count
$archivedCount = @($plans | Where-Object { $_.isArchived }).Count
$reqCount = ($plans | ForEach-Object { @($_.requirements).Count } | Measure-Object -Sum).Sum
$riskCount = ($plans | ForEach-Object { @($_.risks).Count } | Measure-Object -Sum).Sum
$decisionCount = ($plans | ForEach-Object { @($_.decisions).Count } | Measure-Object -Sum).Sum

if ($Format -eq 'Json') {
    $document = [ordered]@{
        schema  = 'plan-index/v1'
        filter  = if ($Filter) { $Filter } else { '' }
        totals  = [ordered]@{
            plans        = $plans.Count
            active       = $activeCount
            archived     = $archivedCount
            requirements = [int]$reqCount
            risks        = [int]$riskCount
            decisions    = [int]$decisionCount
        }
        plans   = $plans
        intentCandidates = @($intentCandidates)
        errors  = @($errors)
    }
    return ($document | ConvertTo-Json -Depth 8)
}

$dash = [char]0x2014
$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Plan Index')
$lines.Add('')
$lines.Add('<!-- Generated by scripts/skalary/Get-PlanIndex.ps1. Deterministic and untimestamped — do not hand-edit. -->')
$lines.Add('')
$lines.Add("Plans: $($plans.Count) (active $activeCount, archived $archivedCount) $dash requirements $([int]$reqCount), risks $([int]$riskCount), decisions $([int]$decisionCount)")
if ($Filter) {
    $lines.Add('')
    $lines.Add("Filtered by ``$Filter`` $dash this is a subset, not the full corpus.")
    $lines.Add('')
    $lines.Add('## Historical intent candidates')
    $lines.Add('')
    if ($intentCandidates.Count -eq 0) {
        $lines.Add('No matching plan or epic intent statements were indexed; this does not prove that no historical context exists.')
    }
    foreach ($candidate in $intentCandidates) {
        $state = if ($candidate.isArchived) { 'archived' } else { 'active' }
        $lines.Add("- $($candidate.kind) $($candidate.id) — ``$($candidate.path)`` — $state — section: $(if ($candidate.matchedSection) { $candidate.matchedSection } else { 'missing' })")
        foreach ($snippet in $candidate.snippets) {
            $lines.Add("  - $snippet")
        }
        if ($candidate.missingContextReason) {
            $lines.Add("  - Missing context: $($candidate.missingContextReason)")
        }
    }
}

foreach ($plan in $plans) {
    $state = if ($plan.isArchived) { 'archived' } else { 'active' }
    $lines.Add('')
    $lines.Add("## $($plan.id) $dash $($plan.title)")
    $lines.Add('')
    $lines.Add("``$($plan.planFile)`` $dash $state $dash $($plan.layout) layout")

    if (@($plan.requirements).Count -gt 0) {
        $lines.Add('')
        $lines.Add('### Requirements')
        $lines.Add('')
        foreach ($requirement in $plan.requirements) {
            $lines.Add("- $($requirement.id) $dash $($requirement.text)")
        }
    }

    if (@($plan.risks).Count -gt 0) {
        $lines.Add('')
        $lines.Add('### Risks')
        $lines.Add('')
        foreach ($risk in $plan.risks) {
            $lines.Add("- $($risk.id) $dash $($risk.text)")
        }
    }

    if (@($plan.decisions).Count -gt 0) {
        $lines.Add('')
        $lines.Add('### Decisions')
        $lines.Add('')
        foreach ($decision in $plan.decisions) {
            $lines.Add("- $decision")
        }
    }
}

if ($errors.Count -gt 0) {
    $lines.Add('')
    $lines.Add('## Unindexed plans')
    $lines.Add('')
    foreach ($planError in $errors) {
        $lines.Add("- $planError")
    }
}

return ($lines -join "`n")
