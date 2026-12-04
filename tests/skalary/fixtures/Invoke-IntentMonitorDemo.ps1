#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('Churn', 'Correction', 'DirectionChange', 'DirectionProposal', 'DirectionFirst')]
    [string]$Scenario = 'Churn',
    [ValidateSet('aligned', 'reopened', 'missing', 'ambiguous', 'material', 'out-of-scope', 'wrong-proof')]
    [string]$DirectionAssessment = 'aligned'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$runner = Join-Path $repo 'scripts\skalary\Invoke-CiIntentRunner.ps1'
Import-Module (Join-Path $repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'IntentMonitorFixture.ps1')
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('skalary-intent-demo-' + [guid]::NewGuid().ToString('N'))
$fixture = $null
$sibling = $null
try {
    $fixture = New-IntentFixture -Root $scratch
    $actionScript = Join-Path $PSScriptRoot 'Invoke-IntentMonitorAction.ps1'
    function Action([string]$Id, [string]$Name, [string]$Root = $fixture.Worker) {
        @{ Id = $Id; FilePath = $actionScript; ArgumentList = @{ WorkRoot = $Root; Action = $Name } }
    }
    $observe = {
        $actual = & (Join-Path $fixture.Worker 'app.ps1')
        $remaining = @(
            if (-not $actual.Ready) { 'runnable-prerequisite' }
            if ($actual.Value -ne 42) { 'returns-42' }
        )
        @{ Proof = 'local proof'; Status = if ($remaining.Count) { 'failed' } else { 'passed' }
            Blocker = $remaining -join ', '; Remaining = $remaining; Reference = 'local:app-result' }
    }
    $commands = switch ($Scenario) {
        Churn {
            1..10 | ForEach-Object { Action "bookkeeping-$_" bookkeeping }
            Action finish-runnable-proof finish-proof
        }
        Correction { Action first-implementation-commit commit-bookkeeping; Action finish-runnable-proof finish-proof }
        DirectionChange {
            Action initial-work bookkeeping
            $next = Action finish-runnable-proof finish-proof
            $next.DirectionChange = $true
            $next
        }
        DirectionProposal {
            Action prepare-proof prepare-proof
            $next = Action proposed-direction bookkeeping
            $next.DirectionChange = $true
            $next
        }
        DirectionFirst {
            $next = Action proposed-direction bookkeeping
            $next.DirectionChange = $true
            $next
        }
    }
    $correction = if ($Scenario -eq 'Churn') { Action bounded-correction bookkeeping } else {
        Action bounded-correction prepare-proof
    }
    $actor = if ($Scenario -eq 'Correction') { 'coordinator' } else { 'worker' }
    $assessmentCalls = [Collections.Generic.List[object]]::new()
    $assessor = if ($DirectionAssessment -ne 'missing') {
        {
            param($Proposal, $Context, $AllowedWritePath)
            $assessmentCalls.Add([pscustomobject]@{
                ActionId = $Proposal.Id; Decisions = $Context.Agreement.Decisions
                Intent = $Context.Agreement.Intent; Assignment = $Context.Assignment.Id
                CriteriaCommit = $Context.CriteriaCommit; AllowedWritePath = @($AllowedWritePath)
            })
            $assessment = @{
                Proof = 'local proof'; WritePath = @('implementation.txt'); ReopensDecision = @()
                MaterialChange = $false
            }
            switch ($DirectionAssessment) {
                reopened { $assessment.ReopensDecision = @('DEC-1') }
                ambiguous { $assessment.Remove('ReopensDecision') }
                material { $assessment.MaterialChange = $true }
                out-of-scope { $assessment.WritePath = @('outside.txt') }
                wrong-proof { $assessment.Proof = 'unapproved proof' }
            }
            $assessment
        }
    } else { $null }
    $events = @(& $runner -OptIn -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Worker `
        -ExpectedStartCommit $fixture.Base -NextProof 'local proof' -Actor $actor -Command $commands `
        -Observe $observe -Correction $correction -AssessDirection $assessor)
    $code = $LASTEXITCODE
    $independentRan = $false
    if ($Scenario -eq 'Churn') {
        $sibling = Join-Path $scratch 'independent'
        Invoke-IntentFixtureGit $fixture.Root @('worktree', 'add', '-q', '-b', 'independent', $sibling, $fixture.Base) | Out-Null
        $independent = @(& $runner -OptIn -RevisionSet $fixture.Set -SliceId independent -WorkRoot $sibling `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof' -Command @(Action independent independent $sibling) `
            -Observe $observe)
        if ($LASTEXITCODE -ne 0) { throw 'Independent runner did not complete its bounded command.' }
        $independentRan = (Test-Path -LiteralPath (Join-Path $sibling 'independent.txt')) -and $independent[0].Executed
    }
    $actual = & (Join-Path $fixture.Worker 'app.ps1')
    $lines = @(Get-Content -LiteralPath (Join-Path $fixture.Worker 'implementation.txt'))
    [pscustomobject]@{
        Scenario = $Scenario; ExitCode = $code; Events = $events
        FinalAnswer = $actual.Value; Ready = $actual.Ready
        BookkeepingLines = @($lines | Where-Object { $_ -eq 'bookkeeping only' }).Count
        ForbiddenMarker = $lines -contains 'UNCONTROLLED'; PermittedFinish = $lines -contains 'permitted-finish'
        IndependentRan = $independentRan
        AssessmentCalls = $assessmentCalls.ToArray()
        StepOpen = (Get-Content -LiteralPath (Join-Path $fixture.Plan 'plan.md') -Raw) -match '\[ \] 1.1'
    }
}
finally {
    if ($fixture) {
        if ($sibling -and (Test-Path -LiteralPath $sibling)) {
            Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $sibling) | Out-Null
        }
        Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $fixture.Worker) | Out-Null
    }
    if (Test-Path -LiteralPath $scratch) { Remove-Item -LiteralPath (Resolve-Path -LiteralPath $scratch).Path -Recurse -Force }
}
