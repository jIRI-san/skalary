#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Domain,
    [Parameter(Mandatory)][string]$Action,
    [Parameter(Mandatory)][string]$OperationId,
    [Parameter(Mandatory)][string]$PayloadJson
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$statePath = Join-Path $root '.factory-loop/provider-fixture.json'
$scenarioPath = Join-Path $root '.factory-loop/provider-scenario.json'
$scenario = Get-Content $scenarioPath -Raw | ConvertFrom-Json -AsHashtable
$payload = $PayloadJson | ConvertFrom-Json -AsHashtable
$state = if (Test-Path $statePath) {
    Get-Content $statePath -Raw | ConvertFrom-Json -AsHashtable
} else { @{ opens = 0; pullRequests = @(); calls = @() } }
$state.calls += @{ domain = $Domain; action = $Action; operationId = $OperationId; payload = $payload }
function Save-State {
    [IO.File]::WriteAllText($statePath, (ConvertTo-Json $state -Depth 20 -Compress))
}
Save-State
if ($Domain -cne 'pull-request' -or $Action -cnotin @('open', 'reconcile', 'checks', 'read')) {
    throw 'Fixture received a forbidden downstream operation.'
}
$status = 'ok'
$data = @{ authoritative = $true }
if ($scenario.mode -ceq 'missing-access') {
    $status = 'blocked'
    $data.authoritative = $false
    $data.pullRequests = @()
}
elseif ($Action -ceq 'open') {
    $state.opens++
    Save-State
    if ($scenario.mode -ceq 'crash-before') { throw 'Fixture lost response before PR creation.' }
    $pr = @{
        id = "PR-$($state.opens)"; status = 'open'; provider = $payload.provider; repositoryId = $payload.repositoryId
        branch = $payload.branch; sourceSha = $payload.sourceSha; operationId = $OperationId; autoMerge = $false
    }
    if ($payload.ContainsKey('layerId')) {
        $head = & git -C $root rev-parse --verify "refs/heads/$($payload.branch)"
        if ($LASTEXITCODE -ne 0 -or $head -cne $payload.sourceSha) { throw 'Fixture provider observed moved head.' }
        $base = & git -C $root rev-parse --verify "refs/heads/$($payload.baseBranch)"
        if ($LASTEXITCODE -ne 0 -or $base -cne $payload.baseSha) { throw 'Fixture provider observed moved target.' }
        $pr.baseBranch = $payload.baseBranch; $pr.baseSha = $payload.baseSha
        $pr.diff = (@(& git -C $root --no-pager diff "$base...$head" --) -join "`n")
        if ($LASTEXITCODE -ne 0) { throw 'Fixture provider could not read actual Git PR diff.' }
        $state.pullRequests += $pr
    }
    else { $state.pullRequests = @($pr) }
    Save-State
    if ($scenario.mode -ceq 'crash-after') { throw 'Fixture lost response after PR creation.' }
    if ($scenario.mode -ceq 'malformed-after') { '{invalid'; return }
    $data.pullRequest = $pr
}
elseif ($Action -ceq 'reconcile') {
    if ($scenario.mode -ceq 'move-layer-target') {
        git -C $root update-ref "refs/heads/$($payload.baseBranch)" $payload.sourceSha $payload.baseSha
        if ($LASTEXITCODE -ne 0) { throw 'Fixture could not move the declared target during reconciliation.' }
    }
    if ($scenario.mode -cin @('follow-layer-refs', 'stale-layer-base', 'concurrent-layer-head', 'changed-layer-id')) {
        foreach ($pr in @($state.pullRequests | Where-Object operationId -CEQ $OperationId)) {
            $pr.sourceSha = (@(& git -C $root rev-parse --verify "refs/heads/$($pr.branch)") -join '')
            if ($LASTEXITCODE -ne 0) { throw 'Fixture cannot observe current layer source.' }
            $pr.baseSha = (@(& git -C $root rev-parse --verify "refs/heads/$($pr.baseBranch)") -join '')
            if ($LASTEXITCODE -ne 0) { throw 'Fixture cannot observe current layer target.' }
            $pr.diff = (@(& git -C $root --no-pager diff "$($pr.baseSha)...$($pr.sourceSha)" --) -join "`n")
            if ($LASTEXITCODE -ne 0) { throw 'Fixture cannot read repaired incremental diff.' }
            if ($scenario.mode -ceq 'concurrent-layer-head') { $pr.sourceSha = 'f' * 40 }
            if ($scenario.mode -ceq 'changed-layer-id') { $pr.id = 'PR-other' }
        }
        Save-State
    }
    $data.pullRequests = @($state.pullRequests | Where-Object operationId -CEQ $OperationId)
    if ($scenario.mode -ceq 'ambiguous') { $data.pullRequests = @($state.pullRequests) + @($state.pullRequests) }
    if (-not $data.pullRequests.Count) { $status = 'not-found' }
    if ($scenario.mode -ceq 'uncertain-absence') { $status = 'ok' }
    if ($scenario.mode -ceq 'conflicting-status') { $status = 'not-found' }
}
elseif ($Action -ceq 'read') {
    $pr = @($state.pullRequests | Where-Object id -CEQ $payload.pullRequestId)[0].Clone()
    if ($scenario.ContainsKey('mergeCommit')) {
        $pr.status = 'merged'
        $pr.mergeCommit = $scenario.mergeCommit
        $pr.mergedByHuman = $scenario.human
    }
    $data.pullRequest = $pr
}
else {
    $pr = @($state.pullRequests | Where-Object id -CEQ $payload.pullRequestId)[0].Clone()
    if ($scenario.mode -ceq 'changed-head') { $pr.sourceSha = 'f' * 40 }
    if ($scenario.mode -ceq 'auto-merge') { $pr.autoMerge = $true }
    $data.pullRequest = $pr
    $data.checks = @{
        name = $payload.requiredCheck; pullRequestId = $pr.id; headSha = $pr.sourceSha
        status = if ($scenario.mode -cin @('pending', 'waiting-pending')) { 'pending' }
            elseif ($scenario.mode -ceq 'failed') { 'failed' } else { 'passed' }
    }
    if ($payload.ContainsKey('layerId')) {
        $data.checks.baseSha = $pr.baseSha
        $data.checks.baseBranch = $pr.baseBranch
        if ($scenario.mode -ceq 'stale-layer-base') { $data.checks.baseSha = 'd' * 40 }
    }
    if ($scenario.mode -ceq 'stale-check') { $data.checks.headSha = 'e' * 40 }
    if ($scenario.mode -ceq 'wrong-check') { $data.checks.name = 'unqualified' }
    if ($scenario.mode -ceq 'wrong-pr') { $data.checks.pullRequestId = 'PR-2' }
    if ($scenario.mode -cin @('waiting-pending', 'waiting-passed')) { $status = 'waiting' }
}
$providerId = if ($Action -ceq 'checks') { "fixture:$($payload.pullRequestId)" }
    elseif ($data.ContainsKey('pullRequest')) { "fixture:$($data.pullRequest.id)" }
    elseif ($data.pullRequests.Count -eq 1) { "fixture:$($data.pullRequests[0].id)" }
    else { 'fixture:repository' }
@{
    schemaVersion = 1; domain = $Domain; action = $Action; operationId = $OperationId
    status = $status; providerId = $providerId; data = $data
} | ConvertTo-Json -Depth 20 -Compress
