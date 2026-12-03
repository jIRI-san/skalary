#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Owner-journal local runner recovery' {
    It 'test:IntentMonitor.ContextRecovery continues an interrupted open slice from its actual journal in fresh processes' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentRecoveryDemo.ps1') -Scenario Redirect
        $demo.First.Interrupted | Should -BeTrue
        $demo.First.Events.Decision | Should -Be @('continue', 'redirect')
        $demo.First.ProcessId | Should -Not -Be $demo.Resumed.ProcessId
        $demo.Resumed.ExitCode | Should -Be 0
        $demo.Resumed.Events.Decision | Should -Be @('continue', 'continue')
        $demo.Resumed.Events[-1].Progress | Should -BeTrue
        $demo.Resumed.Events[-1].Observation.Check.Status | Should -Be failed
        $demo.Resumed.Events[-1].Resolved | Should -Be @('runnable-prerequisite')
        $demo.Resumed.Assessments[0].Assignment | Should -Be '1.2'
        $demo.Resumed.Assessments[0].Decisions | Should -Match 'Trust the local worker'
        $demo.Resumed.Assessments[0].AssignedSource | Should -Be $demo.AssignedSource
        $demo.Resumed.Assessments[0].Accepted[0].SliceId | Should -Be gate
        $demo.Resumed.Assessments[0].Accepted[0].ResultCommit | Should -Be $demo.ExpectedAcceptedSource
        $demo.ExpectedAcceptedSource | Should -Not -Be $demo.AssignedSource
        $demo.BookkeepingEffects | Should -Be 1
        $demo.FinishEffects | Should -Be 1
        $demo.Answer | Should -Be 42
        $demo.StepOpen | Should -BeTrue
        $demo.Resumed.Ready | Should -Be @('independent')
        $demo.RecordsAfter | Should -Be $demo.RecordsBefore
        $demo.RedeliverySequence | Should -Be $demo.OriginalSequence
        $demo.ConflictRefused | Should -BeTrue
        $demo.UnknownFieldRefused | Should -BeTrue
        @($demo.Checkpoints | Where-Object { $_.Gate.LastDecision.Decision -eq 'redirect' }).Count | Should -Be 1
        @($demo.Checkpoints | Where-Object { $_.Gate.LastDecision.Progress }).Count | Should -BeGreaterThan 0
    }

    It 'test:IntentMonitor.JournalReplay retains a real runner pause and leaves an independent slice eligible' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentRecoveryDemo.ps1') -Scenario Pause
        $demo.First.ExitCode | Should -Be 42
        $demo.First.Events.Decision | Should -Be @('continue', 'redirect', 'continue', 'needs-operator')
        $demo.Resumed.ExitCode | Should -Be 42
        $demo.Resumed.Events.Count | Should -Be 1
        $demo.Resumed.Events[0].Decision | Should -Be needs-operator
        $demo.Resumed.Events[0].Executed | Should -BeFalse
        $demo.Resumed.Ready | Should -Be @('independent')
        $demo.BookkeepingEffects | Should -Be 2
        $demo.FinishEffects | Should -Be 0
        $demo.StepOpen | Should -BeTrue
        $demo.Checkpoints[0].Gate.LastObservation.Check.Status | Should -Be unknown
        $demo.Checkpoints[0].Gate.LastObservation.Measured | Should -BeFalse
        $demo.Checkpoints[0].Gate.LastDecision.Progress | Should -BeFalse
        $demo.Checkpoints[-1].Gate.Paused | Should -BeTrue
        $demo.RecordsAfter | Should -Be $demo.RecordsBefore
        $demo.RecordsBefore | Should -Be $demo.RecordsBeforeResume
        $demo.ConflictRefused | Should -BeTrue
    }

    It 'test:IntentMonitor.UncertainRecovery never repeats an action whose completed effect was not acknowledged' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentRecoveryDemo.ps1') -Scenario Uncertain
        $demo.First.Interrupted | Should -BeTrue
        $demo.Resumed.ExitCode | Should -Be 42
        $demo.Resumed.Events[0].Decision | Should -Be insufficient-evidence
        $demo.Resumed.Events[0].Executed | Should -BeFalse
        $demo.UncertainEffects | Should -Be 1
        $demo.FinishEffects | Should -Be 0
        $demo.Resumed.Ready | Should -Be @('independent')
    }

    It 'test:IntentMonitor.SourceBinding refuses unaccepted integration source movement before resuming the correction' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentRecoveryDemo.ps1') -Scenario MovedSource
        $demo.First.Interrupted | Should -BeTrue
        $demo.Resumed.ExitCode | Should -Be 42
        $demo.Resumed.Events[0].Decision | Should -Be insufficient-evidence
        $demo.Resumed.Events[0].Reason | Should -Match 'changed beyond this journal'
        $demo.Resumed.Events[0].Executed | Should -BeFalse
        $demo.Resumed.Assessments.Count | Should -Be 0
        $demo.BookkeepingEffects | Should -Be 1
        $demo.FinishEffects | Should -Be 0
        $demo.Answer | Should -Be 0
        $demo.Resumed.Ready | Should -Be @('independent')
    }

    foreach ($case in @(
        @{ Scenario = 'Retained'; ExitCode = 0; AppReady = $true }
        @{ Scenario = 'ChangedBytes'; ExitCode = 42; AppReady = $false }
    )) {
        It "test:IntentMonitor.RetainedState.$($case.Scenario) binds completed dirty effects before returning completion" -TestCases $case {
            param($Scenario, $ExitCode, $AppReady)
            $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentRecoveryDemo.ps1') -Scenario $Scenario
            $demo.First.ExitCode | Should -Be 0
            $demo.First.Events[0].Executed | Should -BeTrue
            $demo.FirstReady | Should -BeTrue
            $demo.SameWorkerHead | Should -BeTrue
            $demo.Checkpoints[-1].Phase | Should -Be completed
            $demo.Resumed.ExitCode | Should -Be $ExitCode
            $demo.Resumed.Events.Count | Should -Be ([int]($Scenario -eq 'ChangedBytes'))
            if ($Scenario -eq 'ChangedBytes') {
                $demo.Resumed.Events[0].Decision | Should -Be insufficient-evidence
                $demo.Resumed.Events[0].Reason | Should -Match 'Retained worker contents changed'
                $demo.Resumed.Events[0].Executed | Should -BeFalse
            }
            $demo.AppReady | Should -Be $AppReady
            $demo.RecordsBefore | Should -Be $demo.RecordsBeforeResume
            $demo.RecordsAfter | Should -Be $demo.RecordsBefore
            $demo.FinishEffects | Should -Be 0
            $demo.StepOpen | Should -BeTrue
            $demo.Resumed.Ready | Should -Be @('independent')
        }
    }
}
