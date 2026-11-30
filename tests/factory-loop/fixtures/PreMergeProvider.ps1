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
if ($Domain -cne 'pull-request' -or $Action -cnotin @('open', 'reconcile', 'checks')) {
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
        id = 'PR-1'; status = 'open'; provider = $payload.provider; repositoryId = $payload.repositoryId
        branch = $payload.branch; sourceSha = $payload.sourceSha; operationId = $OperationId; autoMerge = $false
    }
    $state.pullRequests = @($pr)
    Save-State
    if ($scenario.mode -ceq 'crash-after') { throw 'Fixture lost response after PR creation.' }
    if ($scenario.mode -ceq 'malformed-after') { '{invalid'; return }
    $data.pullRequest = $pr
}
elseif ($Action -ceq 'reconcile') {
    $data.pullRequests = @($state.pullRequests)
    if ($scenario.mode -ceq 'ambiguous') { $data.pullRequests = @($state.pullRequests) + @($state.pullRequests) }
    if (-not $data.pullRequests.Count) { $status = 'not-found' }
    if ($scenario.mode -ceq 'uncertain-absence') { $status = 'ok' }
    if ($scenario.mode -ceq 'conflicting-status') { $status = 'not-found' }
}
else {
    $pr = $state.pullRequests[0].Clone()
    if ($scenario.mode -ceq 'changed-head') { $pr.sourceSha = 'f' * 40 }
    if ($scenario.mode -ceq 'auto-merge') { $pr.autoMerge = $true }
    $data.pullRequest = $pr
    $data.checks = @{
        name = $payload.requiredCheck; pullRequestId = $pr.id; headSha = $pr.sourceSha
        status = if ($scenario.mode -cin @('pending', 'waiting-pending')) { 'pending' }
            elseif ($scenario.mode -ceq 'failed') { 'failed' } else { 'passed' }
    }
    if ($scenario.mode -ceq 'stale-check') { $data.checks.headSha = 'e' * 40 }
    if ($scenario.mode -ceq 'wrong-check') { $data.checks.name = 'unqualified' }
    if ($scenario.mode -ceq 'wrong-pr') { $data.checks.pullRequestId = 'PR-2' }
    if ($scenario.mode -cin @('waiting-pending', 'waiting-passed')) { $status = 'waiting' }
}
$providerId = if ($state.pullRequests.Count) { 'fixture:PR-1' } else { 'fixture:repository' }
@{
    schemaVersion = 1; domain = $Domain; action = $Action; operationId = $OperationId
    status = $status; providerId = $providerId; data = $data
} | ConvertTo-Json -Depth 20 -Compress
