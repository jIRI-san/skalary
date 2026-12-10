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
$excludedCoverage = [Collections.Generic.List[object]]::new()
$runs = @{}
$criteriaCache = @{}
$refs = @()
$worktreeTips = @()
$snapshots = @()
$totalBytes = 0

function Read-AdviceArtifact([string]$Commit, [string]$Path) {
    Read-CiFeedbackArtifact -Root $root -GitSnapshot `
        -Reference ([pscustomobject]@{ Commit = $Commit; Path = $Path }) -MaxBytes 128KB
}

function Add-AdviceContent([string]$Commit, [string]$Path, [string]$Text, [string]$Basis) {
    if (@($artifacts | Where-Object { $_.Commit -ceq $Commit -and $_.Path -ceq $Path }).Count) { return $true }
    $bytes = [Text.Encoding]::UTF8.GetByteCount($Text)
    if ($script:totalBytes + $bytes -gt 512KB) {
        $limitations.Add('Evidence exceeds the 512 KiB total read budget; omitted artifacts are not evidence.')
        return $false
    }
    $script:totalBytes += $bytes
    $reference = [pscustomobject]@{ Repo = $Consumer; Commit = $Commit; Path = $Path }
    $artifacts.Add($reference)
    $contents.Add([pscustomobject]@{ Reference = $reference; Basis = $Basis; Content = $Text })
    return $true
}

function Get-AdviceCriteria($Header, [string]$Snapshot) {
    $key = "$($Header.CriteriaCommit)|$($Header.PlanId)|$($Header.Marker)"
    & git -C $root merge-base --is-ancestor $Header.CriteriaCommit $Snapshot 2>$null
    if ($LASTEXITCODE -ne 0) {
        return [pscustomobject]@{
            Status = 'unavailable'; PlanId = $Header.PlanId; Commit = $Header.CriteriaCommit; Path = $null
            Reason = 'Recorded criteria commit is unavailable or not an ancestor of this run snapshot.'; Content = $null
        }
    }
    if ($criteriaCache.ContainsKey($key)) { return $criteriaCache[$key] }
    $result = [pscustomobject]@{
        Status = 'unavailable'; PlanId = $Header.PlanId; Commit = $Header.CriteriaCommit; Path = $null
        Reason = 'Recorded criteria plan could not be identified unambiguously.'; Content = $null
    }
    $paths = @(& git -C $root ls-tree -r --name-only $Header.CriteriaCommit -- docs/implementation-plans 2>$null)
    if ($LASTEXITCODE -eq 0) {
        $plans = @($paths | Where-Object {
            $_ -cmatch '^docs/implementation-plans/(?:[A-Za-z0-9._-]+/)+plan\.md$'
        })
        if ($plans.Count -gt 100) {
            $result.Reason = 'Criteria inventory exceeds the 100-plan bound; uniqueness is not established.'
        }
        else {
            $matches = [Collections.Generic.List[object]]::new()
            $uncertain = $false
            foreach ($path in $plans) {
                try {
                    $read = Read-AdviceArtifact $Header.CriteriaCommit $path
                    if ($read.Problem) { $uncertain = $true; continue }
                    $markers = Get-PlanHeaderMarkers -Content $read.Content
                    if ($markers.PlanId -ceq $Header.PlanId) {
                        $matches.Add([pscustomobject]@{ Path = $path; Markers = $markers; Content = $read.Content })
                    }
                }
                catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
                    [UnauthorizedAccessException] { $uncertain = $true }
            }
            if ($uncertain) {
                $result.Reason = 'Some criteria plan identities are unreadable; uniqueness is not established.'
            }
            elseif ($matches.Count -ne 1 -or $matches[0].Markers.PlanningConfirmed -cne $Header.Marker) {
                $result.Status = 'mismatched'
                $result.Reason = 'Recorded plan identity or confirmation marker is missing, ambiguous or mismatched.'
            }
            else {
                $result.Status = 'ready'
                $result.Path = $matches[0].Path
                $result.Content = $matches[0].Content
                $result.Reason = $null
            }
        }
    }
    $criteriaCache[$key] = $result
    return $result
}

try {
    $root = Resolve-PhysicalRepoPath -Path $root
    $gitRoot = @(& git -C $root rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -ne 0 -or
        -not [string]::Equals($root, [IO.Path]::GetFullPath(($gitRoot -join '')),
            [StringComparison]::OrdinalIgnoreCase)) { throw 'Trusted consumer mapping must name a local repository root.' }
    $head = @(& git -C $root rev-parse --verify 'HEAD^{commit}' 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Consumer HEAD is unavailable.' }
    $refs = @(& git -C $root for-each-ref --count=21 --sort=-committerdate `
        '--format=%(objectname)' refs/skalary/feedback/ 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Consumer feedback snapshot inventory is unavailable.' }
    if ($refs.Count -gt 20) { $limitations.Add('Only the 20 most recent local feedback refs were inspected.') }
    $worktrees = @(& git -C $root worktree list --porcelain -z 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Consumer local worktree tip inventory is unavailable.' }
    $worktreeTips = @([regex]::Matches(($worktrees -join "`n"), '(?:^|\x00)HEAD ([0-9a-f]{40}|[0-9a-f]{64})(?=\x00)') |
        ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
    if ($worktreeTips.Count -gt 20) { $limitations.Add('Only the first 20 distinct registered local worktree tips were inspected.') }
    $snapshots = @(@($head) + @($refs | Select-Object -First 20) +
        @($worktreeTips | Select-Object -First 20) | Select-Object -Unique)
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
                FirstCheckpoint = $null; Reason = $null; Criteria = $null
            }
            try {
                $read = Read-AdviceArtifact $commit $path
                if ($read.Problem) { $entry.Reason = $read.Problem; $coverage.Add($entry); continue }
                $records = @(Read-CiJournalTransport -Content ([Text.Encoding]::UTF8.GetBytes($read.Content)))
                $header = $records[0]
                if (@($header.PSObject.Properties.Name | Where-Object {
                    $_ -cnotin @('Schema', 'RunId', 'WriterId', 'PlanId', 'CriteriaCommit', 'Marker',
                        'Identity', 'Owner', 'Repositories', 'Slices', 'Verification', 'Feedback', 'IssueAdmission', 'FinalizationOnly')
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
                    Coverage = $entry; Records = $records; Content = $read.Content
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
        if (-not (Add-AdviceContent $entry.Commit $entry.Path $run.Content 'snapshot-journal')) {
            $entry.Status = 'omitted-budget'
            $entry.Reason = 'Journal did not fit the total evidence budget.'
            continue
        }
        $folder = $entry.Path.Substring(0, $entry.Path.LastIndexOf('/assets/', [StringComparison]::Ordinal))
        foreach ($relative in @('plan.md', 'assets/design.md')) {
            $path = "$folder/$relative"
            if (@($artifacts | Where-Object { $_.Commit -ceq $entry.Commit -and $_.Path -ceq $path }).Count) {
                continue
            }
            try {
                $read = Read-AdviceArtifact $entry.Commit $path
                if ($read.Problem) { $limitations.Add("$($entry.RunId): $relative unavailable or oversized."); continue }
                [void](Add-AdviceContent $entry.Commit $path $read.Content 'snapshot-context-not-confirmed-authority')
            }
            catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
                [UnauthorizedAccessException] {
                $limitations.Add("$($entry.RunId): $relative refused by confined, secret-screened artifact read.")
            }
        }
        $criteria = Get-AdviceCriteria $run.Records[0] $entry.Commit
        $entry.Criteria = $criteria | Select-Object Status, PlanId, Commit, Path, Reason
        if ($criteria.Status -cne 'ready') {
            $limitations.Add("$($entry.RunId): $($criteria.Reason) Current criteria were not substituted.")
            continue
        }
        if (-not (Add-AdviceContent $criteria.Commit $criteria.Path $criteria.Content 'recorded-criteria-identity')) {
            $entry.Criteria.Status = 'incomplete'
            $entry.Criteria.Reason = 'Historical criteria identity did not fit the evidence budget.'
        }
        $criteriaFolder = $criteria.Path.Substring(0, $criteria.Path.LastIndexOf('/'))
        foreach ($asset in @('intent', 'requirements', 'risks', 'decisions')) {
            $path = "$criteriaFolder/assets/$asset.md"
            if (@($artifacts | Where-Object { $_.Commit -ceq $criteria.Commit -and $_.Path -ceq $path }).Count) {
                continue
            }
            try {
                $read = Read-AdviceArtifact $criteria.Commit $path
                if ($read.Problem -or -not (Add-AdviceContent $criteria.Commit $path $read.Content 'recorded-criteria')) {
                    $entry.Criteria.Status = 'incomplete'
                }
            }
            catch [System.Management.Automation.RuntimeException], [ArgumentException], [IO.IOException],
                [UnauthorizedAccessException] { $entry.Criteria.Status = 'incomplete' }
            if ($entry.Criteria.Status -ceq 'incomplete') {
                $entry.Criteria.Reason = 'Historical protected assets are missing, refused or outside the evidence budget.'
                $limitations.Add("$($entry.RunId): historical $asset unavailable; agreement is incomplete.")
            }
        }
    }
    foreach ($older in @($ordered | Select-Object -Skip $Limit)) {
        $older.Coverage.Status = 'excluded-older'
        $older.Coverage.Reason = 'Older readable distinct run beyond the requested recent-run limit.'
        $excludedCoverage.Add($older.Coverage)
    }
    if ($excludedCoverage.Count) { $limitations.Add("$($excludedCoverage.Count) older readable distinct runs were not selected.") }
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
    ExcludedCoverage = @($excludedCoverage)
    Discovery = [pscustomobject]@{
        SnapshotCommits = $snapshots
        FeedbackTipsInspected = [Math]::Min(20, $refs.Count); ExcludedFeedbackTipsAtLeast = [Math]::Max(0, $refs.Count - 20)
        WorktreeTipsInspected = [Math]::Min(20, $worktreeTips.Count); ExcludedWorktreeTips = [Math]::Max(0, $worktreeTips.Count - 20)
    }
    Artifacts = @($artifacts)
    UntrustedEvidence = ConvertTo-UntrustedReviewBlock -Content $data -Label 'read-only run evidence'
    Assessment = $null
}
if (-not $result.ReadableRuns -or -not $artifacts.Count -or
    -not @($coverage | Where-Object { $_.Criteria -and $_.Criteria.Status -ceq 'ready' }).Count) {
    $result.Assessment = [pscustomobject]@{
        Conclusion = 'insufficient-evidence'; Cause = 'unknown'
        Reason = 'No bounded readable run with complete matching historical criteria was available for this named consumer.'
        Evidence = @(); Proposal = ''; Replay = ''
    }
}
if ($Format -ceq 'Json') { ConvertTo-Json $result -Depth 15 } else { $result }
