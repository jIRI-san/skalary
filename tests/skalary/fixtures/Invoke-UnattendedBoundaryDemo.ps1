#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('Start', 'Agreement', 'Advice', 'Archive', 'UnacceptedArchive')]
    [string]$Scenario = 'Start',
    [string]$OwnerRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Import-Module (Join-Path $repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $repo 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $repo 'scripts\skalary\CiIssue.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'IntentMonitorFixture.ps1')
if ($OwnerRoot) {
    Get-CiIssueHandback -OwnerRoot $OwnerRoot -PlanReference abc123 -RunId issue-boundary |
        ConvertTo-Json -Depth 40 -Compress
    return
}

$scratch = Join-Path ([IO.Path]::GetTempPath()) ('skalary-issue-boundary-' + [guid]::NewGuid().ToString('N'))
$fixture = $null
try {
    $fixture = New-IntentFixture -Root $scratch -Unattended -SingleIssueStep
    Invoke-IntentFixtureGit $fixture.Root @('remote', 'add', 'origin', 'https://github.com/fixture/consumer.git') | Out-Null
    $relative = [IO.Path]::GetRelativePath($fixture.Root, (Join-Path $fixture.Plan 'plan.md')).Replace('\', '/')
    $link = "https://github.com/fixture/consumer/blob/$($fixture.Base)/$relative"
    $request = @{
        RevisionSet = $fixture.Set; RunId = 'issue-boundary'; WriterId = 'coordinator'
        Identity = [pscustomobject][ordered]@{
            Runtime = 'sandbox'; HostVersion = 'local-fixture'; CliVersion = 'fixture'
            CliSha256 = '1' * 64; NativeRevision = $fixture.Base; NativeCompanions = @('continue-implementation')
            NativePayloadSha256 = '2' * 64; DockerImageId = ''
        }
        SelectedIssue = 'https://github.com/fixture/consumer/issues/7'; Repository = 'fixture/consumer'
        PlanCommit = $fixture.Base
        Agreement = @{ Decision = 'DEC-2'; Finish = 'local-work'; Delegated = @('reversible implementation choices')
            HumanOnly = @('merge', 'deploy', 'issue-close', 'human-steps', 'publication') }
        ReadIssue = { [pscustomobject]@{ Url = 'https://github.com/fixture/consumer/issues/7'; Body = $link } }
    }
    function Snapshot {
        [pscustomobject]@{
            Head = Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
            Status = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain', '--untracked-files=all')
            Refs = Invoke-IntentFixtureGit $fixture.Root @('show-ref')
        }
    }
    if ($Scenario -eq 'Start') {
        Set-Content -LiteralPath (Join-Path $fixture.Root 'unrelated-product.txt') 'Not authorized by the issue plan'
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'unrelated-product.txt') | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Unrelated product after pinned plan') | Out-Null
        $newHead = Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
        $request.RevisionSet = New-CiRevisionSet -Owner local -PlanReference abc123 `
            -Repository @(@{ Id = 'local'; Root = $fixture.Root; Branch = 'main'; Base = $newHead }) `
            -Slice @(@{ Id = 'independent'; StepId = '1.3'; Repo = 'local'; Dependencies = @()
                WritePath = @('independent.txt'); InterfaceOwner = 'local' }) -Verification 'local proof'
    }
    if ($Scenario -in @('Start', 'Agreement')) {
        $before = Snapshot
        $refusals = @()
        foreach ($change in $(if ($Scenario -eq 'Start') { @('Start') } else { @('Finish', 'Delegated', 'HumanOnly') })) {
            $changed = @{} + $request
            $changed.Agreement = @{} + $request.Agreement
            switch ($change) {
                Finish { $changed.Agreement.Finish = 'unmerged-pr' }
                Delegated { $changed.Agreement.Delegated = @('change acceptance') }
                HumanOnly { $changed.Agreement.HumanOnly = @('merge', 'deploy', 'issue-close', 'human-steps') }
            }
            try { Open-CiIssueRun @changed | Out-Null }
            catch { $refusals += $_.Exception.Message }
        }
        [pscustomobject]@{ Refusals = $refusals
            NoEffects = ($before | ConvertTo-Json -Compress) -ceq ((Snapshot) | ConvertTo-Json -Compress)
            JournalExists = Test-Path -LiteralPath (Join-Path $fixture.Plan 'assets\coordination-issue-boundary.jsonl') }
        return
    }
    $run = Open-CiIssueRun @request
    Add-CiIssueDecision -Run $run -EventId bounded-choice -SliceId independent -Criterion REQ-2 `
        -Choice 'Use the local independent action' -Assumption 'The protected finish is local work' `
        -Rationale 'No live provider or publication is required' -Consequence 'Only a disposable result is demonstrated' `
        -Disposition delegated | Out-Null
    $journalRelative = [IO.Path]::GetRelativePath($fixture.Root, $run.Journal.Path)
    Invoke-IntentFixtureGit $fixture.Root @('add', '--', $journalRelative) | Out-Null
    Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Retain actual issue binding and decision') | Out-Null
    if ($Scenario -eq 'Advice') {
        $before = Snapshot
        $advice = & (Join-Path $repo 'scripts\skalary\Get-RecentRunAdvice.ps1') -Consumer IssueBoundary `
            -TrustedConsumer @{ IssueBoundary = $fixture.Root }
        [pscustomobject]@{ Context = $advice
            NoEffects = ($before | ConvertTo-Json -Compress) -ceq ((Snapshot) | ConvertTo-Json -Compress) }
        return
    }
    if ($Scenario -eq 'Archive') {
        $start = Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
        Invoke-IntentFixtureGit $fixture.Worker @('merge', '--ff-only', $start) | Out-Null
        $events = @(& (Join-Path $repo 'scripts\skalary\Invoke-CiIntentRunner.ps1') -OptIn `
            -RevisionSet $run.Journal.RevisionSet -SliceId independent -WorkRoot $fixture.Worker `
            -ExpectedStartCommit $start -NextProof 'local proof' `
            -Command @(@{ Id = 'independent'; FilePath = (Join-Path $PSScriptRoot 'Invoke-IntentMonitorAction.ps1')
                ArgumentList = @{ WorkRoot = $fixture.Worker; Action = 'independent' } }) `
            -Observe { @{ Proof = 'local proof'; Status = 'unknown'; Blocker = ''; Reference = 'local:independent' } })
        if ($LASTEXITCODE -ne 0 -or -not $events[0].Executed -or
            (Get-Content -LiteralPath (Join-Path $fixture.Worker 'independent.txt') -Raw).Trim() -cne 'independent action ran') {
            throw 'Actual implementation did not demonstrate the admitted result.'
        }
        $workerPlan = Join-Path $fixture.Worker $relative
        Set-Content -LiteralPath $workerPlan ((Get-Content -LiteralPath $workerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
        Invoke-IntentFixtureGit $fixture.Worker @('add', '--', 'independent.txt', $relative) | Out-Null
        Invoke-IntentFixtureGit $fixture.Worker @('commit', '-qm', 'Implement and verify the sole issue step') | Out-Null
        $result = Test-CiSliceResult $run.Journal.RevisionSet -SliceId independent -WorkerRoot $fixture.Worker `
            -ExpectedIntegrationCommit $start -ExpectedStartCommit $start
        Invoke-IntentFixtureGit $fixture.Root @('merge', '--ff-only', $result.ResultCommit) | Out-Null
        Add-CiJournalIntegration $run.Journal -Result $result -IntegrationCommit $result.ResultCommit -EventId accepted-result `
            -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Unattended.ArchivedHandback' }) | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', $journalRelative) | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Retain verified source acceptance') | Out-Null
        $head = Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
        $proof = Test-CiRevisionSet $run.Journal.RevisionSet -ExpectedHead @{ local = $head } `
            -Verify { param($revisions, $checks)
                $checks.Count -eq 1 -and $checks[0] -ceq 'local proof' -and
                (Get-Content -LiteralPath (Join-Path $revisions[0].Root 'independent.txt') -Raw).Trim() -ceq 'independent action ran'
            }
        if ($proof.Status -cne 'verified') { throw 'Completed fixture did not pass actual combined verification.' }
    }
    else {
        $planFile = Join-Path $fixture.Plan 'plan.md'
        Set-Content -LiteralPath $planFile ((Get-Content -LiteralPath $planFile -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', $relative) | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Unaccepted checklist claim') | Out-Null
    }
    $archived = & (Join-Path $repo 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 -RepoRoot $fixture.Root
    $archivedRelative = [IO.Path]::GetRelativePath($fixture.Root, $archived.Path)
    Invoke-IntentFixtureGit $fixture.Root @('add', '--', (Split-Path $relative -Parent), $archivedRelative) | Out-Null
    Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Ordinary completed plan archive move') | Out-Null
    $before = Snapshot
    if ($Scenario -eq 'UnacceptedArchive') {
        $refused = ''
        try { Get-CiIssueHandback -OwnerRoot $fixture.Root -PlanReference abc123 -RunId issue-boundary | Out-Null }
        catch { $refused = $_.Exception.Message }
        [pscustomobject]@{ Refused = $refused
            NoEffects = ($before | ConvertTo-Json -Compress) -ceq ((Snapshot) | ConvertTo-Json -Compress) }
        return
    }
    $handback = Get-CiIssueHandback -Run $run
    $info = [Diagnostics.ProcessStartInfo]::new((Join-Path $PSHOME 'pwsh'))
    $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    foreach ($arg in @('-NoProfile', '-File', $PSCommandPath, '-OwnerRoot', $fixture.Root)) { $info.ArgumentList.Add($arg) }
    $process = [Diagnostics.Process]::Start($info)
    $stdout = $process.StandardOutput.ReadToEnd(); $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw "Fresh-context archived handback failed: $stderr`n$stdout" }
    $fresh = $stdout | ConvertFrom-Json
    $executionRefusals = @()
    foreach ($resume in @($false, $true)) {
        try { Open-CiIssueRun @request -Resume:$resume | Out-Null }
        catch { $executionRefusals += $_.Exception.Message }
    }
    [pscustomobject]@{
        ArchiveStatus = $archived.Status; Handback = $handback; FreshContext = $fresh
        OriginalLink = $link; ResultCommit = $result.ResultCommit; ExecutionRefusals = $executionRefusals
        Observation = $events[0]
        NoEffects = ($before | ConvertTo-Json -Compress) -ceq ((Snapshot) | ConvertTo-Json -Compress)
    }
}
finally {
    if ($fixture) { Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $fixture.Worker) | Out-Null }
    if (Test-Path -LiteralPath $scratch) { Remove-Item -LiteralPath (Resolve-Path -LiteralPath $scratch).Path -Recurse -Force }
}
