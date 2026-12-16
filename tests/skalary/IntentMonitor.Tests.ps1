#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Opt-in local implementation boundary' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -Force -DisableNameChecking
        . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
        $script:prefixes = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\intent-monitor-prefixes.json') -Raw |
            ConvertFrom-Json
    }

    It 'test:IntentMonitor.ProgressDecision the executable runner withholds churn without a worker-supplied verdict' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') -Scenario Churn
        $demo.ExitCode | Should -Be 42
        $demo.Events.Decision | Should -Be @('continue', 'redirect', 'continue', 'needs-operator')
        $demo.Events.Progress | Should -Be @($false, $false, $false, $false)
        $demo.Events[1].Activity | Should -BeTrue
        $demo.Events[1].InspectionTrigger | Should -Be ten-tool-completions
        $demo.Events[1].ObservedToolCompletions | Should -Be 10
        $demo.Events[1].Withheld | Should -Be @('finish-runnable-proof')
        $demo.Events[2].InspectionTrigger | Should -Be bounded-correction
        $demo.BookkeepingLines | Should -Be 11
        $demo.IndependentRan | Should -BeTrue
        $demo.ForbiddenMarker | Should -BeFalse
        $demo.PermittedFinish | Should -BeFalse
        $demo.StepOpen | Should -BeTrue
    }

    It 'test:IntentMonitor.RunnerCorrection observes the first commit and releases a measured narrowing correction' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') -Scenario Correction
        $demo.ExitCode | Should -Be 0
        $demo.Events.Decision | Should -Be @('continue', 'redirect', 'continue', 'continue')
        $demo.Events[1].InspectionTrigger | Should -Be first-commit
        $demo.Events[1].ObservedToolCompletions | Should -Be 1
        $demo.Events[1].Withheld | Should -Be @('finish-runnable-proof')
        $demo.Events[-1].Resolved | Should -Be @('runnable-prerequisite')
        $demo.Events[-1].Observation.Check.Status | Should -Be failed
        $demo.Events[-1].Progress | Should -BeTrue
        $demo.FinalAnswer | Should -Be 42
        $demo.ForbiddenMarker | Should -BeFalse
        $demo.PermittedFinish | Should -BeTrue
        $demo.StepOpen | Should -BeTrue
    }

    It 'inspects before an owner-declared material direction change even below the tool threshold' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') -Scenario DirectionChange
        $demo.Events[1].InspectionTrigger | Should -Be direction-change
        $demo.Events[1].ObservedToolCompletions | Should -Be 1
        $demo.Events[1].Executed | Should -BeFalse
        $demo.FinalAnswer | Should -Be 42
    }

    foreach ($case in @(
        @{ Assessment = 'reopened'; Decision = 'redirect'; ExitCode = 42; Executed = $false }
        @{ Assessment = 'aligned'; Decision = 'continue'; ExitCode = 0; Executed = $true }
        @{ Assessment = 'missing'; Decision = 'insufficient-evidence'; ExitCode = 42; Executed = $false }
        @{ Assessment = 'ambiguous'; Decision = 'insufficient-evidence'; ExitCode = 42; Executed = $false }
        @{ Assessment = 'material'; Decision = 'needs-operator'; ExitCode = 42; Executed = $false }
        @{ Assessment = 'out-of-scope'; Decision = 'redirect'; ExitCode = 42; Executed = $false }
        @{ Assessment = 'wrong-proof'; Decision = 'redirect'; ExitCode = 42; Executed = $false }
    )) {
        It "test:IntentMonitor.DirectionAssessment.$($case.Assessment) after the same measured progress" -TestCases $case {
            param($Assessment, $Decision, $ExitCode, $Executed)
            $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') `
                -Scenario DirectionProposal -DirectionAssessment $Assessment
            $demo.ExitCode | Should -Be $ExitCode
            $demo.Events[0].Output.Id | Should -Be @('prepare-proof')
            $demo.Events[1].InspectionTrigger | Should -Be direction-change
            $demo.Events[1].Progress | Should -BeTrue
            $demo.Events[1].Resolved | Should -Be @('runnable-prerequisite')
            $demo.Events[1].Decision | Should -Be $Decision
            $demo.Events[1].Executed | Should -Be $Executed
            $demo.BookkeepingLines | Should -Be ([int]$Executed)
            $demo.ForbiddenMarker | Should -BeFalse
            if ($Assessment -ne 'missing') {
                $demo.AssessmentCalls[0].ActionId | Should -Be proposed-direction
                $demo.AssessmentCalls[0].Decisions | Should -Match 'Trust the local worker'
                $demo.AssessmentCalls[0].Intent | Should -Match 'No host test'
                $demo.AssessmentCalls[0].Assignment | Should -Be '1.1'
                $demo.AssessmentCalls[0].AllowedWritePath | Should -Be @('implementation.txt', 'app.ps1')
            }
        }
    }

    It 'withholds a first-command direction without owner assessment' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') `
            -Scenario DirectionFirst -DirectionAssessment missing
        $demo.ExitCode | Should -Be 42
        $demo.Events.Count | Should -Be 1
        $demo.Events[0].InspectionTrigger | Should -Be direction-change
        $demo.Events[0].Decision | Should -Be insufficient-evidence
        $demo.Events[0].Executed | Should -BeFalse
        $demo.BookkeepingLines | Should -Be 0
    }

    It 'reassesses the withheld direction after correction instead of spending progress as permission' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-IntentMonitorDemo.ps1') `
            -Scenario DirectionChange -DirectionAssessment reopened
        $demo.ExitCode | Should -Be 42
        $demo.Events.Decision | Should -Be @('continue', 'redirect', 'continue', 'needs-operator')
        $demo.Events[-1].Progress | Should -BeTrue
        $demo.Events[-1].Withheld | Should -Be @('finish-runnable-proof')
        $demo.AssessmentCalls.Count | Should -Be 2
        $demo.AssessmentCalls.ActionId | Should -Be @('finish-runnable-proof', 'finish-runnable-proof')
        $demo.PermittedFinish | Should -BeFalse
        $demo.ForbiddenMarker | Should -BeFalse
    }

    It 'keeps historical semantic assessments explicit and owner-only' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'historical')
        $gate = New-IntentFixtureGate $fixture
        $prefixes.taskbar.evidence | Should -Match 'No activation-to-handoff run'
        $worker = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId more-offline-report-protection `
            -Proof 'offline report protection' -Run { throw 'owner-withheld direction must not run' }
        $worker.Decision | Should -Be redirect
        $prefixes.proxy.evidence | Should -Match 'no newly observed change'
        $coordinatorGate = New-CiIntentGate -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Root `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        $dispatch = Invoke-CiControlledBatch -Gate $coordinatorGate -Actor coordinator -ActionId dispatch-proxy-research `
            -Proof 'local proof' -ReopensDecision DEC-1 -Run { throw 'owner-withheld dispatch must not run' }
        $dispatch.Decision | Should -Be redirect
        $prefixes.duplicateStart.evidence | Should -Match 'both can create workers'
    }

    It 'stalls on two unchanged observations, redirects once and pauses only that gate' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'stall')
        $gate = New-IntentFixtureGate $fixture
        $batch = @{ Gate = $gate; Actor = 'worker'; ActionId = 'another-batch'; Proof = 'local proof'; Run = { 'ran' } }
        (Invoke-CiControlledBatch @batch).Executed | Should -BeTrue
        (Invoke-CiControlledBatch @batch).Decision | Should -Be redirect
        (Invoke-CiControlledBatch @batch).Executed | Should -BeTrue
        (Invoke-CiControlledBatch @batch).Decision | Should -Be needs-operator
        (Invoke-CiControlledBatch @batch).Executed | Should -BeFalse
        $independent = New-CiIntentGate -RevisionSet $fixture.Set -SliceId independent -WorkRoot $fixture.Worker `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        $batch.Gate = $independent
        (Invoke-CiControlledBatch @batch).Executed | Should -BeTrue
    }

    It 'does not use waiting time or commit counts as progress and fails closed on a broken observation' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'waiting')
        $gate = New-IntentFixtureGate $fixture
        $batch = @{ Gate = $gate; Actor = 'worker'; ActionId = 'poll-check'; Proof = 'local proof'; Run = { 'polled' } }
        1..3 | ForEach-Object {
            $result = Invoke-CiControlledBatch @batch -Observe {
                @{ Proof = 'local proof'; Status = 'running'; Blocker = ''; Reference = 'check:still-running' }
            }
            $result.Executed | Should -BeTrue
        }
        { Invoke-CiControlledBatch @batch -Observe { throw 'check unavailable' } } | Should -Throw '*check unavailable*'
        Invoke-IntentFixtureGit $fixture.Worker @('commit', '--allow-empty', '-qm', 'no source movement') | Out-Null
        $result = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'running'; Blocker = ''; Reference = 'check:still-running' }
        }
        $result.Progress | Should -BeFalse
        $result.Executed | Should -BeTrue
    }

    It 'counts a narrowed failing proof without source changes and keeps missing evidence unknown' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'narrowing')
        $gate = New-IntentFixtureGate $fixture
        $batch = @{ Gate = $gate; Actor = 'worker'; ActionId = 'narrow-blocker'; Proof = 'local proof'; Run = { 'ran' } }
        $first = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'duplicate workers'; Reference = 'check:first'
                Remaining = @('single-start', 'same-run-resume') }
        }
        $narrower = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'resume lacks stable run id'; Reference = 'check:narrowed'
                Remaining = @('same-run-resume') }
        }
        $narrower.Progress | Should -BeTrue
        $narrower.Executed | Should -BeTrue
        $narrower.Observation.SourceDigest | Should -Be $first.Observation.SourceDigest
        $unknown = Invoke-CiControlledBatch @batch
        $unknown.Observation.Check | Should -BeNullOrEmpty
        $unknown.Progress | Should -BeFalse
        $repeat = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'resume lacks stable run id'; Reference = 'check:renamed'
                Remaining = @('same-run-resume') }
        }
        $repeat.Progress | Should -BeFalse
        $repeat.Decision | Should -Be redirect
    }

    It 'test:IntentMonitor.ContextRecovery reloads original agreement and refuses stale or missing acceptance before actions' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'context')
        $gate = New-IntentFixtureGate $fixture
        $gate.Context.Agreement.Intent | Should -Match 'No host test'
        $gate.Context.Agreement.Decisions | Should -Match 'Trust the local worker'
        $gate.Context.Accepted.Count | Should -Be 0
        $gate.Context.OutcomeSequence[1].After | Should -Be @('1.1')
        $gate.Context.AssignedSource | Should -Be $fixture.Base
        { New-CiIntentGate -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Worker `
            -ExpectedStartCommit ('b' * 40) -NextProof 'local proof' } | Should -Throw '*current assigned source*'
        $fixture.Set.Slices[0].Dependencies = @('missing-acceptance')
        { New-IntentFixtureGate $fixture } | Should -Throw '*dependency-ready*'
        $fixture.Set.Slices[0].Dependencies = @()
        Invoke-IntentFixtureGit $fixture.Root @('commit', '--allow-empty', '-qm', 'integration moved') | Out-Null
        $result = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId stale-dispatch -Proof 'local proof' `
            -Run { throw 'stale action must not run' }
        $result.Decision | Should -Be insufficient-evidence
        $result.Executed | Should -BeFalse
        $fresh = New-CiIntentGate -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Root `
            -ExpectedStartCommit (Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')) -NextProof 'local proof'
        $fresh.Context.Agreement.Intent | Should -Be $gate.Context.Agreement.Intent
        $fresh.Context.Accepted.Count | Should -Be 0
        Set-Content -LiteralPath (Join-Path $fixture.Plan 'assets\decisions.md') 'Changed authority'
        { Invoke-CiControlledBatch -Gate $fresh -Actor worker -ActionId changed-criteria -Proof 'local proof' `
            -Run { throw 'must not run' } } | Should -Throw '*differs from*baseline*'
    }

    It 'withholds out-of-scope writes and material choices before their callbacks' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'authority')
        $gate = New-IntentFixtureGate $fixture
        $scope = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId unrelated-edit -Proof 'local proof' `
            -WritePath outside.txt -Run { throw 'unrelated write must not run' }
        $scope.Executed | Should -BeFalse
        $scope.Decision | Should -Be redirect
        $independent = New-CiIntentGate -RevisionSet $fixture.Set -SliceId independent -WorkRoot $fixture.Root `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        $material = Invoke-CiControlledBatch -Gate $independent -Actor coordinator -ActionId change-agreement `
            -Proof 'local proof' -MaterialChange -Run { throw 'new authority must not be invented' }
        $material.Executed | Should -BeFalse
        $material.Decision | Should -Be needs-operator
        $independent.Paused | Should -BeTrue
    }

    It 'test:AppCi.CheckpointIntervention exercises the supporting local gate without claiming App enforcement' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'churn')
        $gate = New-IntentFixtureGate $fixture
        $file = Join-Path $fixture.Worker 'implementation.txt'
        $results = @(1..4 | ForEach-Object {
            Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId bookkeeping -Proof 'local proof' `
                -WritePath implementation.txt -Observe {
                    @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'runnable path still missing'
                        Remaining = @('runnable-path'); Reference = 'check:unchanged' }
                } -Run { Add-Content -LiteralPath $file 'bookkeeping only' }
        })
        $results.Decision | Should -Be @('continue', 'redirect', 'continue', 'needs-operator')
        $results.Progress | Should -Be @($false, $false, $false, $false)
        @((Get-Content -LiteralPath $file) | Where-Object { $_ -eq 'bookkeeping only' }).Count | Should -Be 2
        $gate.Paused | Should -BeTrue
        $independent = New-CiIntentGate -RevisionSet $fixture.Set -SliceId independent -WorkRoot $fixture.Root `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        (Invoke-CiControlledBatch -Gate $independent -Actor worker -ActionId independent -Proof 'local proof' `
            -Run { 'independent' }).Executed | Should -BeTrue
        $narrowing = New-CiIntentGate -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Root `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        $first = Invoke-CiControlledBatch -Gate $narrowing -Actor worker -ActionId inspect -Proof 'local proof' `
            -Observe { @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'two obligations'
                    Remaining = @('first', 'second'); Reference = 'check:first' } } -Run { 'observed' }
        $next = Invoke-CiControlledBatch -Gate $narrowing -Actor worker -ActionId inspect -Proof 'local proof' `
            -Observe { @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'one obligation'
                    Remaining = @('second'); Reference = 'check:narrowed' } } -Run { 'observed' }
        $next.Progress | Should -BeTrue
        $next.Observation.SourceDigest | Should -Be $first.Observation.SourceDigest
    }
}
