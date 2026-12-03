#requires -Version 7.0
<#
.SYNOPSIS
Collects bounded read-only evidence for the existing terminal analyzer, by trusted consumer name.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9 ._-]{0,95}$')][string]$Consumer,
    [Parameter(Mandatory)][hashtable]$TrustedConsumer,
    [ValidateRange(1, 5)][int]$Limit = 5,
    [ValidateSet('Object', 'Json')][string]$Format = 'Object'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerminalFeedback.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking

if (-not $TrustedConsumer.ContainsKey($Consumer)) { throw 'Consumer is not in the host-supplied trusted local repository mapping.' }
$root = [IO.Path]::GetFullPath([string]$TrustedConsumer[$Consumer])
$coverage = [Collections.Generic.List[object]]::new()
$artifacts = [Collections.Generic.List[object]]::new()
$contents = [Collections.Generic.List[object]]::new()
$limitations = [Collections.Generic.List[string]]::new()
$runs = @{}
$totalBytes = 0

function Read-AdviceArtifact($Context, [string]$Commit, [string]$Path) {
    Read-CiFeedbackArtifact -Root $root -Context $Context `
        -Reference ([pscustomobject]@{ Commit = $Commit; Path = $Path }) -MaxBytes 128KB
}

function Add-AdviceContent([string]$Commit, [string]$Path, [string]$Text) {
    if (@($artifacts | Where-Object { $_.Commit -ceq $Commit -and $_.Path -ceq $Path }).Count) { return $true }
    $bytes = [Text.Encoding]::UTF8.GetByteCount($Text)
    if ($script:totalBytes + $bytes -gt 512KB) {
        $limitations.Add('Evidence exceeds the 512 KiB total read budget; omitted artifacts are not evidence.')
        return $false
    }
    $script:totalBytes += $bytes
    $reference = [pscustomobject]@{ Repo = $Consumer; Commit = $Commit; Path = $Path }
    $artifacts.Add($reference)
    $contents.Add([pscustomobject]@{ Reference = $reference; Content = $Text })
    return $true
}

try {
    $corpus = New-PlanCorpusConfinementContext -RepoRoot $root
    $head = @(& git -C $root rev-parse --verify 'HEAD^{commit}' 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Consumer HEAD is unavailable.' }
    $refs = @(& git -C $root for-each-ref --count=21 --sort=-committerdate `
        '--format=%(objectname)' refs/skalary/feedback/ 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Consumer feedback snapshot inventory is unavailable.' }
    if ($refs.Count -gt 20) { $limitations.Add('Only the 20 most recent local feedback refs were inspected.') }
    $snapshots = @(@($head) + @($refs | Select-Object -First 20) | Select-Object -Unique)
    $candidates = 0
    :snapshot foreach ($commit in $snapshots) {
        $paths = @(& git -C $root ls-tree -r --name-only $commit -- docs/implementation-plans 2>$null)
        if ($LASTEXITCODE -ne 0) { throw 'Consumer journal inventory is unavailable.' }
        foreach ($path in $paths) {
            if ($path -cnotmatch '^docs/implementation-plans/(?:[A-Za-z0-9._-]+/)+assets/coordination-(?<run>[A-Za-z0-9][A-Za-z0-9._-]{0,95})\.jsonl$') {
                continue
            }
            if ($candidates++ -ge 100) {
                $limitations.Add('Only 100 journal snapshots were inspected; recent-run coverage may be incomplete.')
                break snapshot
            }
            $runId = $Matches.run
            $entry = [pscustomobject][ordered]@{
                RunId = $runId; Status = 'unreadable'; Commit = $commit; Path = $path
                LastObservedUtc = $null; TimeBasis = 'unknown'; Snapshots = 1; Events = 0
                Instrumentation = 'unknown'; RecordedOutcome = 'unknown'; Resumed = $false
                FirstCheckpoint = $null; Reason = $null
            }
            try {
                $planDir = Split-Path -Parent (Split-Path -Parent (Join-Path $root $path))
                $context = New-PlanConfinementContext -PlanDir $planDir -CorpusContext $corpus
                $read = Read-AdviceArtifact $context $commit $path
                if ($read.Problem) { $entry.Reason = $read.Problem; $coverage.Add($entry); continue }
                $records = @(Read-CiJournalTransport -Content ([Text.Encoding]::UTF8.GetBytes($read.Content)))
                $header = $records[0]
                if (@($header.PSObject.Properties.Name | Where-Object {
                    $_ -cnotin @('Schema', 'RunId', 'WriterId', 'PlanId', 'CriteriaCommit', 'Marker',
                        'Identity', 'Owner', 'Repositories', 'Slices', 'Verification', 'Feedback')
                }).Count -or $header.RunId -cne $runId -or $header.PlanId -cnotmatch '^[0-9a-f]{6}$' -or
                    $header.CriteriaCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
                    $header.Marker -cnotmatch '^sha256:[0-9a-f]{64}$') {
                    throw 'Journal path and declared run/criteria identity disagree.'
                }
                $events = @($records | Select-Object -Skip 1)
                $time = [DateTimeOffset]::MinValue
                foreach ($event in $events) {
                    $parsed = [DateTimeOffset]::MinValue
                    if ($event.TimeUtc -is [DateTime] -or $event.TimeUtc -is [DateTimeOffset]) {
                        $parsed = [DateTimeOffset]$event.TimeUtc
                    }
                    elseif (-not [DateTimeOffset]::TryParse([string]$event.TimeUtc,
                        [Globalization.CultureInfo]::InvariantCulture,
                        [Globalization.DateTimeStyles]::RoundtripKind, [ref]$parsed)) {
                        throw 'Journal has an invalid observation timestamp.'
                    }
                    if ($parsed -gt $time) { $time = $parsed }
                }
                if (-not $events.Count) {
                    $date = @(& git -C $root show -s --format=%cI $commit 2>$null)
                    if ($LASTEXITCODE -ne 0 -or -not [DateTimeOffset]::TryParse(($date -join ''), [ref]$time)) {
                        throw 'Journal snapshot timestamp is unavailable.'
                    }
                }
                $entry.LastObservedUtc = $time.ToUniversalTime().ToString('o')
                $entry.TimeBasis = if ($events.Count) { 'recorded-event-time' } else { 'snapshot-commit-time' }
                $entry.Status = 'readable'
                $entry.Events = $events.Count
                $checkpoints = @($events | Where-Object Kind -CEQ checkpoint)
                $entry.Instrumentation = if ($checkpoints.Count) { 'checkpoint' } else { 'uninstrumented' }
                $entry.Resumed = @($events | Where-Object Kind -CEQ restart).Count -gt 0
                $terminal = @($events | Where-Object Kind -CEQ terminal | Select-Object -Last 1)
                $entry.RecordedOutcome = if ($terminal.Count) { $terminal[0].Outcome } else { 'non-terminal' }
                if ($checkpoints.Count) {
                    $first = $checkpoints[0]
                    $entry.FirstCheckpoint = [pscustomobject]@{
                        EventId = $first.EventId; Sequence = $first.Sequence; SliceId = $first.SliceId
                        NextProof = $first.IntentCheckpoint.NextProof
                        Decision = $first.IntentCheckpoint.Gate.LastDecision.Decision
                        SourceCommit = $first.IntentCheckpoint.Gate.LastObservation.SourceCommit
                    }
                }
                $candidate = [pscustomobject]@{
                    Coverage = $entry; Records = $records; Context = $context; Content = $read.Content
                }
                if ($runs.ContainsKey($runId)) {
                    $prior = $runs[$runId]
                    $entry.Snapshots += $prior.Coverage.Snapshots
                    $common = [Math]::Min($prior.Records.Count, $records.Count)
                    $conflict = $prior.Coverage.Status -ceq 'conflicting'
                    for ($i = 0; $i -lt $common; $i++) {
                        if ((ConvertTo-Json $prior.Records[$i] -Depth 40 -Compress) -cne
                            (ConvertTo-Json $records[$i] -Depth 40 -Compress)) { $conflict = $true; break }
                    }
                    if ($conflict) {
                        $entry.Status = 'conflicting'
                        $entry.Reason = 'Snapshots for this run disagree; no version was selected as authority.'
                    }
                    elseif ($prior.Records.Count -ge $records.Count) {
                        $prior.Coverage.Snapshots = $entry.Snapshots
                        continue
                    }
                }
                $runs[$runId] = $candidate
            }
            catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
                [UnauthorizedAccessException] {
                $entry.Reason = 'Snapshot refused by confinement, secret screening or journal metadata validation.'
                $coverage.Add($entry)
            }
        }
    }
    foreach ($conflict in @($runs.Values | Where-Object { $_.Coverage.Status -ceq 'conflicting' })) {
        $coverage.Add($conflict.Coverage)
    }
    $ordered = @($runs.Values | Where-Object { $_.Coverage.Status -ceq 'readable' } |
        Sort-Object @{ Expression = { $_.Coverage.LastObservedUtc }; Descending = $true },
            @{ Expression = { $_.Coverage.RunId }; Descending = $false })
    foreach ($run in @($ordered | Select-Object -First $Limit)) {
        $entry = $run.Coverage
        $coverage.Add($entry)
        if (-not (Add-AdviceContent $entry.Commit $entry.Path $run.Content)) {
            $entry.Status = 'omitted-budget'
            $entry.Reason = 'Journal did not fit the total evidence budget.'
            continue
        }
        $folder = $entry.Path.Substring(0, $entry.Path.LastIndexOf('/assets/', [StringComparison]::Ordinal))
        foreach ($relative in @('plan.md', 'assets/intent.md', 'assets/design.md', 'assets/requirements.md',
            'assets/risks.md', 'assets/decisions.md')) {
            $path = "$folder/$relative"
            if (@($artifacts | Where-Object { $_.Commit -ceq $entry.Commit -and $_.Path -ceq $path }).Count) {
                continue
            }
            try {
                $read = Read-AdviceArtifact $run.Context $entry.Commit $path
                if ($read.Problem) { $limitations.Add("$($entry.RunId): $relative unavailable or oversized."); continue }
                [void](Add-AdviceContent $entry.Commit $path $read.Content)
            }
            catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
                [UnauthorizedAccessException] {
                $limitations.Add("$($entry.RunId): $relative refused by confined, secret-screened artifact read.")
            }
        }
    }
    if ($ordered.Count -gt $Limit) { $limitations.Add("$($ordered.Count - $Limit) older readable distinct runs were not selected.") }
}
catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
    [UnauthorizedAccessException] {
    $limitations.Add('Named consumer local plan/journal inventory is unavailable; no remote or transcript fallback was attempted.')
}

$data = ConvertTo-Json -InputObject @($contents) -Depth 10
$result = [pscustomobject][ordered]@{
    Consumer = $Consumer; ReadOnly = $true; Authority = 'historical-context-only'; DeliveryChanged = $false
    Limit = $Limit; ReadableRuns = @($coverage | Where-Object Status -CEQ readable).Count
    Coverage = @($coverage); Limitations = @($limitations | Select-Object -Unique)
    Artifacts = @($artifacts)
    UntrustedEvidence = ConvertTo-UntrustedReviewBlock -Content $data -Label 'read-only run evidence'
    Assessment = $null
}
if (-not $result.ReadableRuns -or -not $artifacts.Count) {
    $result.Assessment = [pscustomobject]@{
        Conclusion = 'insufficient-evidence'; Cause = 'unknown'
        Reason = 'No bounded readable run evidence was available for this named consumer.'
        Evidence = @(); Proposal = ''; Replay = ''
    }
}
if ($Format -ceq 'Json') { ConvertTo-Json $result -Depth 15 } else { $result }
