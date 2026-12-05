#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('Redirect', 'Pause', 'Uncertain', 'MovedSource', 'Retained', 'ChangedBytes')][string]$Scenario = 'Redirect',
    [string]$OwnerRoot,
    [string]$WorkRoot,
    [string]$StartCommit,
    [switch]$FirstVisit
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Import-Module (Join-Path $repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $repo 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'IntentMonitorFixture.ps1')
$planRelative = 'docs/implementation-plans/standalone-2026-12-03-abc123-intent/plan.md'
$journalRelative = 'docs/implementation-plans/standalone-2026-12-03-abc123-intent/assets/coordination-recovery-demo.jsonl'

if ($OwnerRoot) {
    $header = Get-Content -LiteralPath (Join-Path $OwnerRoot $journalRelative) -First 1 | ConvertFrom-Json
    $journal = Resume-CiCoordinationJournal -OwnerRoot $OwnerRoot -PlanReference abc123 `
        -RunId recovery-demo -WriterId coordinator -Identity $header.Identity -RepositoryRoot @{ local = $OwnerRoot }
    $actionScript = Join-Path $PSScriptRoot 'Invoke-IntentMonitorAction.ps1'
    function Action([string]$Id, [string]$Name) {
        @{ Id = $Id; FilePath = $actionScript; ArgumentList = @{ WorkRoot = $WorkRoot; Action = $Name } }
    }
    $commands = @(
        Action accepted-predecessor-effect commit-bookkeeping
        $next = Action finish-runnable-proof finish-proof
        $next.DirectionChange = $true
        $next
    )
    if ($Scenario -eq 'Uncertain') { $commands = @(Action uncertain-effect interrupted-effect) }
    if ($Scenario -in @('Retained', 'ChangedBytes')) { $commands = @(Action prepare-proof prepare-proof) }
    $correction = Action bounded-correction $(if ($Scenario -eq 'Pause') { 'bookkeeping' } else { 'prepare-proof' })
    $observations = @{ Count = 0 }
    $assessmentCalls = [Collections.Generic.List[object]]::new()
    $events = [Collections.Generic.List[object]]::new()
    $interrupted = $false
    $code = 0
    try {
        & (Join-Path $repo 'scripts\skalary\Invoke-CiIntentRunner.ps1') -OptIn -Journal $journal `
            -RevisionSet $journal.RevisionSet -SliceId recovery -WorkRoot $WorkRoot `
            -ExpectedStartCommit $StartCommit -NextProof 'local proof' -Command $commands -Correction $correction `
            -AssessDirection {
                param($Proposal, $Context, $AllowedWritePath)
                $assessmentCalls.Add([pscustomobject]@{
                    ActionId = $Proposal.Id; Assignment = $Context.Assignment.Id
                    Accepted = $Context.Accepted; AssignedSource = $Context.AssignedSource
                    Decisions = $Context.Agreement.Decisions
                })
                @{ Proof = 'local proof'; WritePath = @('app.ps1', 'implementation.txt')
                    ReopensDecision = @(); MaterialChange = $false }
            } -Observe {
                $observations.Count++
                if ($FirstVisit -and $Scenario -in @('Redirect', 'MovedSource') -and $observations.Count -eq 3) {
                    throw 'fixture: interrupted before the correction'
                }
                if ($FirstVisit -and $Scenario -eq 'Pause' -and $observations.Count -eq 1) {
                    return @{ Proof = 'local proof'; Status = 'unknown'; Blocker = ''
                        Reference = 'local:observation-unavailable' }
                }
                $actual = & (Join-Path $WorkRoot 'app.ps1')
                $remaining = @(
                    if (-not $actual.Ready) { 'runnable-prerequisite' }
                    if ($actual.Value -ne 42) { 'returns-42' }
                )
                @{ Proof = 'local proof'; Status = if ($remaining.Count) { 'failed' } else { 'passed' }
                    Blocker = $remaining -join ', '; Remaining = $remaining; Reference = 'local:app-result' }
            } | ForEach-Object { $events.Add($_) }
        $code = $LASTEXITCODE
    }
    catch {
        if ($_.Exception.Message -notlike 'fixture: interrupted*' -and
            $_.Exception.Message -notlike '*fixture: effect completed but response lost*') { throw }
        $interrupted = $true
        $code = 42
    }
    [pscustomobject]@{ ProcessId = $PID; ExitCode = $code; Interrupted = $interrupted
        Events = $events.ToArray(); Assessments = $assessmentCalls.ToArray()
        Accepted = $journal.RevisionSet.Accepted
        Ready = @(Get-CiReadySlice $journal.RevisionSet | ForEach-Object Id) } |
        ConvertTo-Json -Depth 40 -Compress
    exit 0
}

$scratch = Join-Path ([IO.Path]::GetTempPath()) ('skalary-intent-recovery-' + [guid]::NewGuid().ToString('N'))
$fixture = $null
try {
    $fixture = New-IntentFixture -Root $scratch -Recovery
    $identity = [pscustomobject][ordered]@{
        Runtime = 'sandbox'; HostVersion = 'fixture'; CliVersion = 'fixture'
        CliSha256 = '1' * 64; NativeRevision = $fixture.Base
        NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64; DockerImageId = ''
    }
    $journal = Open-CiCoordinationJournal $fixture.Set -RunId recovery-demo -WriterId coordinator -Identity $identity
    function Commit-Journal {
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', $journalRelative) | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Owner journal checkpoint') | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
    }
    $dispatch = Commit-Journal
    Invoke-IntentFixtureGit $fixture.Worker @('merge', '--ff-only', $dispatch) | Out-Null
    Add-Content -LiteralPath (Join-Path $fixture.Worker 'implementation.txt') 'accepted predecessor'
    $workerPlan = Join-Path $fixture.Worker $planRelative
    Set-Content -LiteralPath $workerPlan -NoNewline ((Get-Content -LiteralPath $workerPlan -Raw).Replace('[ ] 1.1', '[x] 1.1'))
    Invoke-IntentFixtureGit $fixture.Worker @('add', '--', 'implementation.txt', $planRelative) | Out-Null
    Invoke-IntentFixtureGit $fixture.Worker @('commit', '-qm', 'Verified predecessor') | Out-Null
    $accepted = Invoke-IntentFixtureGit $fixture.Worker @('rev-parse', 'HEAD')
    Invoke-IntentFixtureGit $fixture.Root @('merge', '--ff-only', $accepted) | Out-Null
    $result = [pscustomobject]@{ SliceId = 'gate'; Repo = 'local'; StartCommit = $dispatch
        ResultCommit = $accepted; IntegrationCommit = $dispatch }
    Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $accepted -EventId accepted-predecessor `
        -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:IntentMonitor.ContextRecovery' }) | Out-Null
    Add-CiJournalEvent $journal -EventId recovery-dispatch -Kind dispatch -Outcome started `
        -SliceId recovery -Reason 'Continue the accepted predecessor in the still-open recovery step.' | Out-Null
    $start = Commit-Journal
    Invoke-IntentFixtureGit $fixture.Worker @('merge', '--ff-only', $start) | Out-Null
    function Visit([switch]$First) {
        $info = [Diagnostics.ProcessStartInfo]::new((Join-Path $PSHOME 'pwsh'))
        $info.UseShellExecute = $false
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        foreach ($arg in @('-NoProfile', '-File', $PSCommandPath, '-Scenario', $Scenario, '-OwnerRoot', $fixture.Root,
            '-WorkRoot', $fixture.Worker, '-StartCommit', $start)) { $info.ArgumentList.Add($arg) }
        if ($First) { $info.ArgumentList.Add('-FirstVisit') }
        $process = [Diagnostics.Process]::Start($info)
        try {
            $stdout = $process.StandardOutput.ReadToEndAsync()
            $stderr = $process.StandardError.ReadToEndAsync()
            $process.WaitForExit()
            if ($process.ExitCode -ne 0) { throw "Recovery visit failed: $($stderr.Result) $($stdout.Result)" }
            $stdout.Result | ConvertFrom-Json
        }
        finally { $process.Dispose() }
    }
    $originalApp = Get-Content -LiteralPath (Join-Path $fixture.Worker 'app.ps1') -Raw
    $first = Visit -First
    $firstHead = Invoke-IntentFixtureGit $fixture.Worker @('rev-parse', 'HEAD')
    $firstReady = (& (Join-Path $fixture.Worker 'app.ps1')).Ready
    Commit-Journal | Out-Null
    $recordsBeforeResume = @(Read-CiCoordinationJournal $journal).Count
    if ($Scenario -eq 'ChangedBytes') {
        Set-Content -LiteralPath (Join-Path $fixture.Worker 'app.ps1') -Value $originalApp -NoNewline
    }
    if ($Scenario -eq 'MovedSource') {
        Set-Content -LiteralPath (Join-Path $fixture.Root 'app.ps1') '[pscustomobject]@{ Ready = $true; Value = 999 }'
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'app.ps1') | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Unaccepted integration source change') | Out-Null
    }
    $resumed = Visit
    $resumedHead = Invoke-IntentFixtureGit $fixture.Worker @('rev-parse', 'HEAD')
    $records = @(Read-CiCoordinationJournal $journal)
    $checkpoints = @($records | Select-Object -Skip 1 | Where-Object Kind -CEQ checkpoint)
    $last = $checkpoints[-1]
    $redelivered = Add-CiJournalEvent $journal -EventId $last.EventId -Kind $last.Kind -Outcome $last.Outcome `
        -Reason $last.Reason -SliceId $last.SliceId -IntentCheckpoint $last.IntentCheckpoint
    $countAfter = @(Read-CiCoordinationJournal $journal).Count
    $conflictRefused = $false
    $changed = $last.IntentCheckpoint | ConvertTo-Json -Depth 40 | ConvertFrom-Json
    $changed.Gate.Paused = -not $changed.Gate.Paused
    try {
        Add-CiJournalEvent $journal -EventId $last.EventId -Kind $last.Kind -Outcome $last.Outcome `
            -Reason $last.Reason -SliceId $last.SliceId -IntentCheckpoint $changed | Out-Null
    }
    catch {
        if ($_.Exception.Message -notlike '*identity reused*') { throw }
        $conflictRefused = $true
    }
    $unknownFieldRefused = $false
    $changed = $last.IntentCheckpoint | ConvertTo-Json -Depth 40 | ConvertFrom-Json
    $changed | Add-Member -NotePropertyName Transcript -NotePropertyValue 'not metadata'
    try {
        Add-CiJournalEvent $journal -EventId invalid-checkpoint -Kind checkpoint -Outcome success `
            -Reason 'Invalid payload is refused, not silently stripped.' -SliceId recovery -IntentCheckpoint $changed | Out-Null
    }
    catch {
        if ($_.Exception.Message -notlike '*Invalid or sensitive intent checkpoint metadata*') { throw }
        $unknownFieldRefused = $true
    }
    $lines = @(Get-Content -LiteralPath (Join-Path $fixture.Worker 'implementation.txt'))
    $actual = & (Join-Path $fixture.Worker 'app.ps1')
    [pscustomobject]@{
        Scenario = $Scenario; First = $first; Resumed = $resumed
        ExpectedAcceptedSource = $accepted; AssignedSource = $start
        Checkpoints = $checkpoints.IntentCheckpoint; RedeliverySequence = $redelivered.Sequence
        OriginalSequence = $last.Sequence; RecordsBefore = $records.Count; RecordsAfter = $countAfter
        RecordsBeforeResume = $recordsBeforeResume; SameWorkerHead = $firstHead -ceq $resumedHead
        FirstReady = $firstReady; AppReady = $actual.Ready
        ConflictRefused = $conflictRefused; Answer = $actual.Value
        UnknownFieldRefused = $unknownFieldRefused
        BookkeepingEffects = @($lines | Where-Object { $_ -eq 'bookkeeping only' }).Count
        FinishEffects = @($lines | Where-Object { $_ -eq 'permitted-finish' }).Count
        UncertainEffects = @($lines | Where-Object { $_ -eq 'uncertain-effect' }).Count
        StepOpen = (Get-Content -LiteralPath (Join-Path $fixture.Plan 'plan.md') -Raw) -match '\[ \] 1.2'
    }
}
finally {
    if ($fixture) {
        Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $fixture.Worker) | Out-Null
    }
    if (Test-Path -LiteralPath $scratch) { Remove-Item -LiteralPath (Resolve-Path -LiteralPath $scratch).Path -Recurse -Force }
}
