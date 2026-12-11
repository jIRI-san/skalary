#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]$Plan,
    [Parameter(Mandatory)]$Context,
    [Parameter(Mandatory)]$Baseline,
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][object[]]$Steps,
    [Parameter(Mandatory)][hashtable]$InputData
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CiIssue.psm1') -DisableNameChecking

function Read-ExecutionGit([string]$Root, [string[]]$Arguments) {
    $value = @(& git -C $Root @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) { throw 'Selected execution repository revision is unavailable.' }
    return ($value -join "`n").Trim()
}

$view = [ordered]@{
    Status = 'unavailable'; Detail = 'No known owner result supplied; the plan selects no run.'
    RunId = $null; WriterId = $null; Journal = $null; SourceCommit = $null
    Acceptance = @(); Assignments = @(); Decisions = @(); Blockers = @(); UnmatchedObservations = 0
    Podman = [ordered]@{
        Status = 'unavailable'; Detail = 'No exact owner-supplied container/engine observation; status unverified.'
        Engine = $null; Connection = $null; ContainerId = $null; State = $null
    }
}
try {
    $source = $InputData.source
    if ($source.kind -cnotin @('ordinary', 'issue') -or
        $source.runId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        [string]::IsNullOrWhiteSpace($source.writerId)) {
        throw 'Supply one known ordinary owner result or explicit recorded issue run.'
    }
    $path = Join-Path $Plan.Path "assets\coordination-$($source.runId).jsonl"
    if (-not [IO.Path]::IsPathFullyQualified($source.journalPath) -or
        [IO.Path]::GetFullPath($source.journalPath) -ne $path) {
        throw 'Journal path does not match the selected plan and run.'
    }
    $view.RunId = $source.runId
    $view.WriterId = $source.writerId
    $view.Journal = $path
    $view.Status = 'missing'
    foreach ($root in $source.repositoryRoots.Values) {
        if (-not [IO.Path]::IsPathFullyQualified($root) -or -not (Test-Path -LiteralPath $root -PathType Container)) {
            throw 'An explicitly declared repository root is missing.'
        }
    }
    $view.Status = 'unavailable'
    if ($source.kind -ceq 'issue') {
        $view.Status = 'missing'
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'The selected issue journal is missing.' }
        $view.Status = 'unavailable'
        $stream = Open-ConfinedPlanFile -Context $Context -Path $path
        try {
            if ($stream.Length -gt 1MB) { throw 'Canvas execution input exceeds the bounded view size.' }
            $buffer = [IO.MemoryStream]::new()
            try { $stream.CopyTo($buffer); $records = @(Read-CiJournalTransport -Content $buffer.ToArray()) }
            finally { $buffer.Dispose() }
        }
        finally { $stream.Dispose() }
        $result = Get-CiIssueHandback -OwnerRoot $RepoRoot -PlanReference $Plan.Id `
            -RunId $source.runId -RepositoryRoot $source.repositoryRoots
    }
    else {
        # Consume the owner's existing read-only result; do not obtain or resume a writer.
        $result = $source.ownerResult
        $lines = @($result.Records | ForEach-Object { ConvertTo-Json $_ -Depth 40 -Compress })
        $bytes = [Text.Encoding]::UTF8.GetBytes(($lines -join "`n") + "`n")
        if ($bytes.Length -gt 1MB) { throw 'Canvas execution input exceeds the bounded view size.' }
        $records = @(Read-CiJournalTransport -Content $bytes)
    }
    $header = $records[0]
    if ($header.PlanId -cne $Plan.Id -or $header.RunId -cne $source.runId -or
        $header.WriterId -cne $source.writerId -or
        $header.CriteriaCommit -cne $Baseline.BaselineCommit -or $header.Marker -cne $Baseline.Marker) {
        throw 'Owner plan/run/writer/criteria binding does not match the selected source.'
    }
    if ($null -eq $source.repositoryRoots -or $source.repositoryRoots.Count -ne $header.Repositories.Count -or
        @($source.repositoryRoots.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        (Resolve-Path -LiteralPath $source.repositoryRoots[$header.Owner]).Path -ne $RepoRoot) {
        throw 'Supply exactly the owner-declared repository roots, including the selected plan owner.'
    }
    $head = Read-ExecutionGit $RepoRoot @('rev-parse', 'HEAD')
    $view.SourceCommit = $result.SourceCommit
    $view.Status = 'stale'
    if ($result.SourceCommit -cne $head) { throw 'Owner source revision differs from the selected repository HEAD.' }
    $view.Status = 'unavailable'
    $events = @($records | Select-Object -Skip 1)
    $historical = $Plan.IsArchived -or $source.kind -ceq 'issue' -or
        $result.RequiresCurrentEvidenceAndScopeReview -isnot [bool] -or $result.RequiresCurrentEvidenceAndScopeReview -ne $false -or
        $InputData.transientCurrent -ne $true
    $dirty = Read-ExecutionGit $RepoRoot @('status', '--porcelain', '--untracked-files=all')
    $view.Status = if ($events.Count -and $events[-1].Kind -ceq 'terminal') { 'terminal' } else { 'snapshot' }
    $view.Detail = 'Owner-bound snapshot; freshness unverified. Records and activity never grant acceptance.'
    $view.Acceptance = @(
        foreach ($accepted in @($result.Accepted)) {
            if ($null -eq $accepted -or $accepted -is [bool] -or
                ($accepted.PSObject.Properties.Name -contains 'Accepted' -and $accepted.Accepted -eq $false) -or
                ($accepted -is [hashtable] -and $accepted.ContainsKey('Accepted') -and $accepted.Accepted -eq $false)) { continue }
            $slice = @($header.Slices | Where-Object { $_.Id -ceq $accepted.SliceId -and $_.Repo -ceq $accepted.Repo })
            $integrations = @($events | Where-Object { $_.Kind -ceq 'integrate' -and
                $_.Outcome -ceq 'success' -and $_.SliceId -ceq $accepted.SliceId })
            $matched = @($integrations | Where-Object {
                $commits = @($_.References | Where-Object Kind -CEQ commit)
                $commits.Count -eq 3 -and
                -not @($commits | Where-Object { -not $_.Available -or $_.Repo -cne $accepted.Repo }).Count -and
                $commits[0].Value -ceq $accepted.StartCommit -and $commits[1].Value -ceq $accepted.ResultCommit -and
                @($_.References | Where-Object { $_.Kind -ceq 'evidence' -and $_.Available }).Count
            })
            if ($slice.Count -ne 1 -or $matched.Count -ne 1) { continue }
            $commits = @($matched[0].References | Where-Object Kind -CEQ commit)
            if (-not $historical -and $commits[2].Value -cne $accepted.IntegrationCommit) { continue }
            $repoHead = Read-ExecutionGit $source.repositoryRoots[$accepted.Repo] @('rev-parse', 'HEAD')
            foreach ($commit in @($accepted.ResultCommit, $accepted.IntegrationCommit, $commits[2].Value)) {
                if ($commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Accepted integration has no exact revision.' }
                Read-ExecutionGit $source.repositoryRoots[$accepted.Repo] @('merge-base', '--is-ancestor', $commit, $repoHead) | Out-Null
            }
            $repoDirty = Read-ExecutionGit $source.repositoryRoots[$accepted.Repo] @('status', '--porcelain', '--untracked-files=all')
            $exact = $accepted.IntegrationCommit -ceq $repoHead -and -not $dirty -and -not $repoDirty
            [pscustomobject]@{
                SliceId = $accepted.SliceId; StepId = $slice[0].StepId
                ResultCommit = $accepted.ResultCommit; IntegrationCommit = $accepted.IntegrationCommit
                Status = if ($historical) { 'historical acceptance; not current proof' }
                    elseif ($exact) { 'exact-source owner-checked integration' }
                    else { 'historical acceptance; source has advanced or changed' }
            }
        }
    )
    $view.Decisions = @($events | Where-Object Kind -CEQ decision | ForEach-Object {
        $decision = [ordered]@{ SliceId = $_.SliceId; Reason = $_.Reason; Outcome = $_.Outcome }
        if ($_.PSObject.Properties.Name -contains 'UnattendedDecision') {
            $decision.UnattendedDecision = $_.UnattendedDecision |
                Select-Object Criterion, Choice, Assumption, Rationale, Consequence, Disposition
        }
        [pscustomobject]$decision
    })
    $view.Blockers = @($events | Where-Object { $_.Outcome -cin @('needs-human', 'failure', 'refused', 'offline-rebundle') } |
        ForEach-Object {
            $slice = @($header.Slices | Where-Object Id -CEQ $_.SliceId)
            [pscustomobject]@{
                SliceId = $_.SliceId
                StepId = if ($slice.Count -eq 1) { $slice[0].StepId } else { $null }
                Scope = if ($slice.Count -eq 1) { 'recorded affected step; not a current gate' } else { 'unavailable affected scope' }
                Reason = $_.Reason; Outcome = $_.Outcome
            }
        })
    $observations = @($InputData.observations)
    $used = @()
    $view.Assignments = @(
        foreach ($slice in $header.Slices) {
            $step = @($Steps | Where-Object Id -CEQ $slice.StepId)
            if ($step.Count -ne 1) { continue }
            $dispatch = @($events | Where-Object { $_.Kind -ceq 'dispatch' -and $_.SliceId -ceq $slice.Id } | Select-Object -Last 1)
            $sessions = @($dispatch | ForEach-Object References | Where-Object { $_.Kind -ceq 'session' -and $_.Available })
            $sessionId = if ($sessions.Count -eq 1) { $sessions[0].Value } else { $null }
            $matches = @($observations | Where-Object {
                $null -ne $_ -and $sessionId -and $_.sessionId -ceq $sessionId -and
                $_.sliceId -ceq $slice.Id -and $_.runId -ceq $header.RunId -and
                $_.writerId -ceq $header.WriterId -and $_.sourceCommit -ceq $head -and
                $_.planId -ceq $Plan.Id -and $_.root -eq $RepoRoot -and $_.journalPath -eq $path
            })
            $status = 'unavailable'
            $activity = $null
            $pending = $null
            if ($matches.Count -eq 1) {
                $observation = $matches[0]
                $used += $observation
                $status = if ($InputData.transientCurrent -ne $true) { 'stale' }
                    elseif ($Plan.IsArchived -or $view.Status -ceq 'terminal') { 'terminal' }
                    elseif ($observation.status -cin @('live', 'missing', 'stale', 'terminal', 'inaccessible', 'unavailable')) {
                        $observation.status
                    } else { 'unavailable' }
                if ($status -ceq 'live') {
                    if ($observation.activity -cin @('busy', 'idle', 'unknown')) { $activity = $observation.activity }
                    if ($observation.pendingInput -is [bool]) { $pending = $observation.pendingInput }
                }
            }
            [pscustomobject]@{
                SliceId = $slice.Id; StepId = $slice.StepId; SessionId = $sessionId
                Status = $status; Activity = $activity; PendingInput = $pending
            }
        }
    )
    $view.UnmatchedObservations = @($observations | Where-Object { $null -ne $_ -and $_ -notin $used }).Count
    $target = $source['podmanTarget']
    $container = $InputData['podmanObservation']
    # The owner supplies the known target separately; journal image identity is not a container binding.
    if ($target -is [hashtable] -and $container -is [hashtable] -and
        $target['engine'] -ceq 'podman' -and $target['containerId'] -cmatch '^[0-9a-f]{64}$' -and
        $target['connection'] -is [string] -and -not [string]::IsNullOrWhiteSpace($target['connection']) -and
        $target['connection'].Length -le 256 -and $target['connection'] -notmatch '[\r\n]' -and
        $container['engine'] -ceq $target['engine'] -and $container['connection'] -ceq $target['connection'] -and
        $container['containerId'] -ceq $target['containerId'] -and
        $container['root'] -eq $RepoRoot -and $container['planId'] -ceq $Plan.Id -and
        $container['runId'] -ceq $header.RunId -and $container['writerId'] -ceq $header.WriterId -and
        $container['journalPath'] -eq $path -and $container['sourceCommit'] -ceq $head) {
        $status = if ($InputData.transientCurrent -ne $true) { 'stale' }
            elseif ($Plan.IsArchived -or $view.Status -ceq 'terminal') { 'terminal' }
            elseif ($container['status'] -cin @('live', 'missing', 'stale', 'terminal', 'inaccessible', 'unavailable')) {
                $container['status']
            } else { 'unavailable' }
        if ($status -ceq 'live' -and $container['state'] -cnotin @('created', 'running', 'paused', 'stopped', 'exited')) {
            $status = 'unavailable'
        }
        $view.Podman.Status = $status
        if ($status -ceq 'live') {
            $view.Podman.Engine = $target.engine
            $view.Podman.Connection = $target.connection
            $view.Podman.ContainerId = $target.containerId
            $view.Podman.State = $container['state']
            $view.Podman.Detail = 'Matched owner-supplied live observation at transfer only; snapshot freshness unverified, not accepted progress.'
        }
        else {
            $view.Podman.Detail = "Matched observation is $status; current container status unavailable/unverified."
        }
    }
}
catch [UnauthorizedAccessException] {
    $view.Status = 'inaccessible'
    $view.Detail = 'The selected owner source is inaccessible.'
    $view.Acceptance = @(); $view.Assignments = @(); $view.Decisions = @(); $view.Blockers = @()
}
catch {
    if ($view.Status -notin @('missing', 'stale')) { $view.Status = 'unavailable' }
    $view.Detail = $_.Exception.Message
    $view.Acceptance = @(); $view.Assignments = @(); $view.Decisions = @(); $view.Blockers = @()
}
[pscustomobject]$view
