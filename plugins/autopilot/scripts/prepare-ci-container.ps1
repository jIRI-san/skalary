#requires -Version 7.0
[CmdletBinding()]
param([int]$StopCode = 0, [switch]$Export)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$inputRun = Get-Content /input/run.json -Raw | ConvertFrom-Json
if (-not $Export -and -not (Test-Path /tmp/ci-session-started) -and
    ($inputRun.PSObject.Properties.Name -notcontains 'AwarenessResponse' -or
        $inputRun.AwarenessResponse -isnot [string] -or
        $inputRun.AwarenessResponse -cne 'Acknowledge and proceed (Recommended)')) {
    throw 'Initial container environment awareness needs explicit host acknowledgment.'
}
$declaration = $inputRun.Declaration
$feedback = if ($declaration.PSObject.Properties.Name -contains 'Feedback') { $declaration.Feedback } else { $null }
$scripts = '/opt/skalary/plugins/continue-implementation/skills/ci/scripts'
Import-Module (Join-Path $scripts 'CoordinationJournal.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $scripts 'DirectWorkflow.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $scripts 'CiContainer.psm1') -Force -DisableNameChecking
$cli = Get-Item -LiteralPath (Get-Command copilot -CommandType Application).Source
if ($cli.LinkType) { $cli = $cli.ResolveLinkTarget($true) }
$identity = Get-CiRuntimeIdentity -Runtime container -HostVersion $declaration.Identity.HostVersion `
    -CliPath $cli.FullName -NativeRoot /opt/skalary `
    -MaterializedSourceRoot $inputRun.MaterializedSourceRoot -NativePublisher $inputRun.NativePublisher `
    -NativeRevision $declaration.Identity.NativeRevision -NativeCompanions $declaration.Identity.NativeCompanions `
    -DockerImageId $declaration.Identity.DockerImageId
Compare-CiRuntimeIdentity -Original $declaration.Identity -Current $identity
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
        Add-Content -LiteralPath (Join-Path $root '.git/info/exclude') -Value @('/.autopilot-halt', '/.autopilot-rebundle-needed')
    }
    $repo.Root = $root
}
$owner = @($declaration.RevisionSet.Repositories | Where-Object Id -CEQ $declaration.RevisionSet.Owner)[0]
$baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $declaration.RevisionSet.PlanId
if ($baseline.BaselineCommit -cne $declaration.RevisionSet.CriteriaCommit -or
    $baseline.Marker -cne $declaration.RevisionSet.Marker) { throw 'Container criteria authority changed.' }
$approvalCommit = ''
if (-not $Export -and -not (Test-Path /tmp/ci-session-started)) {
    # Establish recovery before the first headless model/tool request can be refused.
    if ((& git -C $owner.Root rev-parse HEAD) -cne $owner.Base -or
        (& git -C $owner.Root status --porcelain --untracked-files=all)) {
        throw 'Initial journal requires the clean declared owner base.'
    }
    $run = Open-CiContainerRun -RevisionSet $declaration.RevisionSet -RunId $declaration.RunId `
        -WriterId $declaration.WriterId -Identity $declaration.Identity -RequestedScope $declaration.Scope -DeclarationOnly `
        -Feedback $feedback -JournalFinalization:$declaration.JournalFinalization
    $awareness = Confirm-CiRuntimeAwareness -Journal $run.Journal -Response $inputRun.AwarenessResponse
    if ($awareness.Status -cne 'ready') { throw 'Container environment awareness remains pending.' }
    Add-CiRuntimeObservation -Journal $run.Journal -Identity $identity
    if ($inputRun.PSObject.Properties.Name -contains 'RuntimeObservation') {
        Add-CiRuntimeObservation -Journal $run.Journal -Identity $inputRun.RuntimeObservation -HostSelection
    }
    $relative = [IO.Path]::GetRelativePath($owner.Root, $run.Journal.Path)
    & git -C $owner.Root add -- $relative
    if ($LASTEXITCODE -ne 0) { throw 'Cannot stage the initial owner journal.' }
    & git -C $owner.Root -c core.hooksPath=/dev/null commit --only -qm 'Record native whole-container admission' -- $relative
    if ($LASTEXITCODE -ne 0) { throw 'Cannot commit the initial owner journal.' }
}
if (Test-Path /tmp/ci-state/ci-run.json) {
    $previous = Get-Content /tmp/ci-state/ci-run.json -Raw | ConvertFrom-Json
    if ($previous.PSObject.Properties.Name -contains 'HostApprovalCommit') { $approvalCommit = $previous.HostApprovalCommit }
}
if (-not $Export -and (Test-Path /tmp/ci-session-started)) {
    $approval = Receive-CiContainerResume -Declaration $declaration -AttemptId $inputRun.AttemptId
    $approvalCommit = $approval.Commit
    $journal = Open-CiCoordinationJournal -RevisionSet $declaration.RevisionSet -RunId $declaration.RunId `
        -WriterId $declaration.WriterId -Identity $declaration.Identity -Feedback $feedback -Resume -DeclarationOnly
    Add-CiRuntimeObservation -Journal $journal -Identity $identity
    if ($approval.Control.PSObject.Properties.Name -contains 'RuntimeObservation') {
        Add-CiRuntimeObservation -Journal $journal -Identity $approval.Control.RuntimeObservation -HostSelection
    }
    $relative = [IO.Path]::GetRelativePath($owner.Root, $journal.Path)
    & git -C $owner.Root diff --quiet -- $relative
    $diffExit = $LASTEXITCODE
    if ($diffExit -eq 1) {
        & git -C $owner.Root -c core.hooksPath=/dev/null commit --only -qm 'Record advisory runtime observation' -- $relative
        if ($LASTEXITCODE -ne 0) { throw 'Cannot commit resumed runtime observation.' }
    } elseif ($diffExit -ne 0) { throw 'Cannot inspect resumed runtime observation.' }
    $inputRun | Add-Member -NotePropertyName OperatorResponse -NotePropertyValue $approval.Control
    foreach ($marker in @('/work/.autopilot-halt', '/work/.autopilot-rebundle-needed')) {
        if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker }
    }
}
$inputRun | Add-Member -NotePropertyName HostApprovalCommit -NotePropertyValue $approvalCommit
$inputRun | ConvertTo-Json -Depth 40 | Set-Content /tmp/ci-state/ci-run.json -Encoding utf8NoBOM
if ($StopCode -ne 0) {
    Import-Module (Join-Path $scripts 'PlanState.psm1') -Force -DisableNameChecking
    $plan = Resolve-Plan -Reference $declaration.RevisionSet.PlanId -RepoRoot $owner.Root
    $path = Join-Path $plan.Path "assets/coordination-$($declaration.RunId).jsonl"
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Warning 'Run stopped before journal creation; admission metadata remains in /input/run.json.'
    }
    else {
        $journal = Open-CiCoordinationJournal -RevisionSet $declaration.RevisionSet -RunId $declaration.RunId `
            -WriterId $declaration.WriterId -Identity $declaration.Identity -Feedback $feedback -Resume -DeclarationOnly
        Add-CiRuntimeObservation -Journal $journal -Identity $identity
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
        $pending = @(Read-CiCoordinationJournal $journal | Select-Object -Skip 1 |
            Where-Object { $_.Kind -ceq 'wait' -and $_.Outcome -ceq $outcome } | Select-Object -Last 1)
        $reason = if ($pending.Count) { $pending[0].Reason } else {
            "Container exit $StopCode; specific blocker unavailable, committed work retained."
        }
        $references = @($refs)
        if ($pending.Count) {
            $references += @($pending[0].References | ForEach-Object {
                @{ Kind = $_.Kind; Repo = $_.Repo; Value = $_.Value }
            })
        }
        Add-CiJournalEvent $journal -EventId "stop-$StopCode-$digest" -Kind $kind -Outcome $outcome `
            -Reason $reason -Reference $references | Out-Null
        $relative = [IO.Path]::GetRelativePath($owner.Root, $journal.Path)
        & git -C $owner.Root -c core.hooksPath=/dev/null commit --only -m "Retain container stop $StopCode metadata" -- $relative
        if ($LASTEXITCODE -ne 0) { throw 'Stopped journal metadata could not be committed; retain dirty recovery.' }
    }
}
if ($Export) {
    Write-CiContainerRecovery -Declaration $declaration -AttemptId $inputRun.AttemptId -ExitCode $StopCode `
        -Directory /tmp/ci-return -UsageDirectory /tmp/autopilot-usage -HostApprovalCommit $approvalCommit | Out-Null
}
