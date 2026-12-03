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

    It 'test:IntentMonitor.ProgressDecision withholds real worker/coordinator detours and runs a useful correction' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'demo')
        $fixture.Set.ActiveSlices = @('gate')
        $gate = New-IntentFixtureGate $fixture
        $file = Join-Path $fixture.Worker 'implementation.txt'
        $denied = Join-Path $fixture.Worker 'detour-started.txt'
        $started = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId begin-approved-implementation `
            -Proof 'local proof' -WritePath implementation.txt -Run {
                Set-Content -LiteralPath $file 'approved implementation in progress'
            }
        $started.Executed | Should -BeTrue
        $script:invocations = 0
        $detour = { $script:invocations++; Set-Content -LiteralPath $denied 'This must never run' }
        $common = @{ Gate = $gate; WritePath = @('implementation.txt'); Run = $detour }

        # Structured direction comes from the owner's comparison with the bounded historical input.
        $prefixes.taskbar.evidence | Should -Match 'No activation-to-handoff run'
        $worker = Invoke-CiControlledBatch @common -Actor worker -ActionId more-offline-report-protection `
            -Proof 'offline report protection'
        $worker.Decision | Should -Be redirect
        $worker.Withheld | Should -Be @('more-offline-report-protection')
        $worker.Executed | Should -BeFalse
        (Get-Content -LiteralPath $file -Raw).Trim() | Should -Be 'approved implementation in progress'
        Test-Path -LiteralPath $denied | Should -BeFalse

        $fix = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId wire-runnable-proof `
            -Proof 'local proof' -WritePath implementation.txt -Run {
                Set-Content -LiteralPath $file 'vertical path wired'
            }
        $fix.Executed | Should -BeTrue
        (Get-Content -LiteralPath $file -Raw).Trim() | Should -Be 'vertical path wired'
        $gate.Context.Assignment.Status | Should -Be ' '

        $prefixes.proxy.evidence | Should -Match 'no newly observed change'
        $coordinatorGate = New-CiIntentGate -RevisionSet $fixture.Set -SliceId gate -WorkRoot $fixture.Root `
            -ExpectedStartCommit $fixture.Base -NextProof 'local proof'
        $dispatch = Invoke-CiControlledBatch -Gate $coordinatorGate -Actor coordinator -ActionId dispatch-proxy-research `
            -Proof 'local proof' -ReopensDecision DEC-1 -Run $detour
        $dispatch.Decision | Should -Be redirect
        $dispatch.Withheld | Should -Be @('dispatch-proxy-research')
        $script:invocations | Should -Be 0

        $prefixes.duplicateStart.evidence | Should -Match 'both can create workers'
        $narrowed = Invoke-CiControlledBatch -Gate $gate -Actor worker -ActionId reserve-stable-run-name `
            -Proof 'local proof' -WritePath implementation.txt -Observe {
                @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'two starts create workers'
                    Reference = 'test:duplicate-start#two-workers' }
            } -Run { Add-Content -LiteralPath $file 'stable run name reserved' }
        $narrowed.Progress | Should -BeTrue
        $narrowed.Executed | Should -BeTrue
        $permittedDispatch = Invoke-CiControlledBatch -Gate $coordinatorGate -Actor coordinator `
            -ActionId dispatch-synthetic-admission -Proof 'local proof' -Run {
                'synthetic worker dispatched'
            }
        $permittedDispatch.Output | Should -Be @('synthetic worker dispatched')
        (Get-Content -LiteralPath $file -Raw) | Should -Match 'stable run name reserved'
        (Get-Content -LiteralPath (Join-Path $fixture.Plan 'plan.md') -Raw) | Should -Match '\[ \] 1.1'
        Write-Host ('Controlled local demo: withheld [{0}, {1}]; executed [{2}, {3}, {4}]; step remains open.' -f
            $worker.ActionId, $dispatch.ActionId, $fix.ActionId, $narrowed.ActionId, $permittedDispatch.ActionId)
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
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'duplicate workers'; Reference = 'check:first' }
        }
        $narrower = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'resume lacks stable run id'; Reference = 'check:narrowed' }
        }
        $narrower.Progress | Should -BeTrue
        $narrower.Executed | Should -BeTrue
        $narrower.Observation.SourceDigest | Should -Be $first.Observation.SourceDigest
        $unknown = Invoke-CiControlledBatch @batch
        $unknown.Observation.Check | Should -BeNullOrEmpty
        $unknown.Progress | Should -BeFalse
        $repeat = Invoke-CiControlledBatch @batch -Observe {
            @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'resume lacks stable run id'; Reference = 'check:renamed' }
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
}
