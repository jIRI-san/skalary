#requires -Version 7.0
[CmdletBinding()]
param([int]$StopCode = 0)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$inputRun = Get-Content /input/run.json -Raw | ConvertFrom-Json
$declaration = $inputRun.Declaration
$scripts = '/opt/skalary/plugins/continue-implementation/skills/ci/scripts'
Import-Module (Join-Path $scripts 'CoordinationJournal.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $scripts 'DirectWorkflow.psm1') -Force -DisableNameChecking
$cli = Get-Item -LiteralPath (Get-Command copilot -CommandType Application).Source
if ($cli.LinkType) { $cli = $cli.ResolveLinkTarget($true) }
$identity = Get-CiRuntimeIdentity -Runtime container -HostVersion $declaration.Identity.HostVersion `
    -CliPath $cli.FullName -NativeRoot /opt/skalary `
    -MaterializedSourceRoot $inputRun.MaterializedSourceRoot -NativePublisher $inputRun.NativePublisher `
    -NativeRevision $declaration.Identity.NativeRevision -NativeCompanions $declaration.Identity.NativeCompanions `
    -DockerImageId $declaration.Identity.DockerImageId
if ((ConvertTo-Json $identity -Compress) -cne (ConvertTo-Json $declaration.Identity -Compress)) {
    throw 'Qualified container CLI/native/image identity changed; preserve work and stop.'
}
foreach ($repo in $declaration.RevisionSet.Repositories) {
    $root = if ($repo.Id -ceq $declaration.RevisionSet.Owner) { '/work' } else { "/tmp/ci-repos/$($repo.Id)" }
    if (-not (Test-Path (Join-Path $root '.git'))) {
        & git -c core.hooksPath=/dev/null clone --quiet --no-checkout "/input/$($repo.Id).bundle" $root
        if ($LASTEXITCODE -ne 0) { throw 'Admitted source bundle cannot be cloned.' }
        & git -C $root -c core.hooksPath=/dev/null checkout --quiet -B $repo.Branch $repo.Base
        if ($LASTEXITCODE -ne 0) { throw 'Admitted base cannot be checked out.' }
        & git -C $root remote remove origin
        & git -C $root config user.name 'autopilot'
        & git -C $root config user.email 'autopilot@noreply'
    }
    $repo.Root = $root
}
$owner = @($declaration.RevisionSet.Repositories | Where-Object Id -CEQ $declaration.RevisionSet.Owner)[0]
$baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $declaration.RevisionSet.PlanId
if ($baseline.BaselineCommit -cne $declaration.RevisionSet.CriteriaCommit -or
    $baseline.Marker -cne $declaration.RevisionSet.Marker) { throw 'Container criteria authority changed.' }
$inputRun | ConvertTo-Json -Depth 40 | Set-Content /tmp/ci-run.json -Encoding utf8NoBOM
if ($StopCode -ne 0) {
    Import-Module (Join-Path $scripts 'PlanState.psm1') -Force -DisableNameChecking
    $plan = Resolve-Plan -Reference $declaration.RevisionSet.PlanId -RepoRoot $owner.Root
    $path = Join-Path $plan.Path "assets/coordination-$($declaration.RunId).jsonl"
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Warning 'Run stopped before journal creation; admission metadata remains in /input/run.json.'
        return
    }
    $journal = Open-CiCoordinationJournal -RevisionSet $declaration.RevisionSet -RunId $declaration.RunId `
        -WriterId $declaration.WriterId -Identity $identity -Resume
    $refs = foreach ($repo in $declaration.RevisionSet.Repositories) {
        $head = & git -C $repo.Root rev-parse HEAD
        if ($LASTEXITCODE -ne 0) { throw 'Stopped run has no recoverable source identity.' }
        @{ Kind = 'commit'; Repo = $repo.Id; Value = $head }
    }
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes(($refs.Value -join ',')))).ToLowerInvariant().Substring(0, 12)
    $outcome = switch ($StopCode) { 42 { 'needs-human' } 43 { 'offline-rebundle' } default { 'failure' } }
    $kind = if ($StopCode -eq 143) { 'interrupted' } else { 'terminal' }
    # Pauses/rebundle are not terminal analysis notifications or review authority.
    if ($StopCode -in @(42, 43)) { $kind = 'wait' }
    Add-CiJournalEvent $journal -EventId "stop-$StopCode-$digest" -Kind $kind -Outcome $outcome `
        -Reason "Container stopped with exit $StopCode; exact committed work retained." -Reference $refs | Out-Null
}
