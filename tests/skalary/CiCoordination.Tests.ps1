#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Exact cross-repository coordination' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -Force
        function Git([string]$Root, [string[]]$Argument) {
            $executable = @(Get-Command git -CommandType Application)[0].Source
            $output = @(& $executable -c core.fsmonitor=false -C $Root @Argument 2>&1)
            if ($LASTEXITCODE -ne 0) { throw "Fixture Git failed: $($output -join ' ')" }
            return ($output -join "`n").Trim()
        }
        function Commit([string]$Root) {
            Git $Root @('add', '--', '.') | Out-Null
            Git $Root @('commit', '-qm', 'fixture') | Out-Null
            Git $Root @('rev-parse', 'HEAD')
        }
        function Heads {
            @{ producer = (Git $script:producer @('rev-parse', 'HEAD'))
                consumer = (Git $script:consumer @('rev-parse', 'HEAD')) }
        }
        function Verify {
            {
                param($Revisions, $Checks)
                $Revisions.Repo | Should -Be @('producer', 'consumer')
                $Checks | Should -Be @('version agreement')
                (Get-Content (Join-Path $Revisions[0].Root 'version.txt') -Raw) -ceq
                    (Get-Content (Join-Path $Revisions[1].Root 'version.txt') -Raw)
            }
        }
    }
    BeforeEach {
        $script:scratch = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $script:producer = Join-Path $script:scratch 'producer'
        $script:consumer = Join-Path $script:scratch 'consumer'
        $script:producerWorker = Join-Path $script:scratch 'producer-worker'
        $script:consumerWorker = Join-Path $script:scratch 'consumer-worker'
        $script:folder = 'standalone-2026-01-01-abc123-fixture'
        $planDir = Join-Path $script:producer "docs\implementation-plans\$script:folder"
        $assets = Join-Path $planDir 'assets'
        New-Item -ItemType Directory $assets -Force | Out-Null
        $script:plan = Join-Path $planDir 'plan.md'
        Set-Content $script:plan @'
# abc123: Fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Assets

- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: Independent source changes

- [ ] 1.1 Producer `S`
- [ ] 1.2 Consumer `S`
- [ ] 1.3 Human @human `S`
'@
        Set-Content (Join-Path $assets 'intent.md') @'
# Intent

## Goal

Agree on versions.

## Desired outcome

Two accepted revisions.

## Success signals

Exact current version check.

## Non-goals

Remote merge.

## Definition of done

Both results verified.
'@
        Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

Producer owns version. Consumer reads it.

## Program flow

```mermaid
flowchart TD
  A[Producer] --> C[Combined check]
  B[Consumer] --> C
```
'@
        Set-Content (Join-Path $assets 'requirements.md') "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Versions | file:plan.md#exists | 1.1, 1.2 |"
        Set-Content (Join-Path $assets 'risks.md') "# Risks`n`n| ID | Risk | Likelihood | Impact | Mitigation | Steps |`n|---|---|---|---|---|---|`n| RISK-1 | Drift | Low | Low | Check both | 1.1, 1.2 |"
        Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n`n- Producer owns interface. No remote merge."
        foreach ($root in @($script:producer, $script:consumer)) {
            New-Item -ItemType Directory $root -Force | Out-Null
            Set-Content (Join-Path $root '.gitattributes') '* text=auto eol=lf'
            Set-Content (Join-Path $root 'version.txt') 'v1'
            Git $root @('init', '-q', '--initial-branch=main') | Out-Null
            Git $root @('config', 'core.fsmonitor', 'false') | Out-Null
            Git $root @('config', 'user.name', 'Fixture') | Out-Null
            Git $root @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        }
        & (Join-Path $script:repo '.github\skills\cip\scripts\Set-PlanStage.ps1') `
            -PlanFile $script:plan -Stage drafted -ConfirmPlanningContext | Out-Null
        $script:producerBase = Commit $script:producer
        $script:consumerBase = Commit $script:consumer
        Git $script:producer @('worktree', 'add', '-qb', 'worker', $script:producerWorker, $script:producerBase) | Out-Null
        Git $script:consumer @('worktree', 'add', '-qb', 'worker', $script:consumerWorker, $script:consumerBase) | Out-Null
        $script:repositories = @(
            @{ Id = 'producer'; Root = $script:producer; Branch = 'main'; Base = $script:producerBase }
            @{ Id = 'consumer'; Root = $script:consumer; Branch = 'main'; Base = $script:consumerBase }
        )
        $script:slices = @(
            @{ Id = 'produce'; StepId = '1.1'; Repo = 'producer'; Dependencies = @(); WritePath = @('version.txt'); InterfaceOwner = 'producer' }
            @{ Id = 'consume'; StepId = '1.2'; Repo = 'consumer'; Dependencies = @(); WritePath = @('version.txt'); InterfaceOwner = 'producer' }
        )
        $script:set = New-CiRevisionSet -Owner producer -PlanReference abc123 `
            -Repository $script:repositories -Slice $script:slices -Verification 'version agreement'
    }
    It 'test:CiCoordinator.CrossRepoBarrier checks the exact combined producer and consumer revisions' {
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'v2'
        $workerPlan = Join-Path $script:producerWorker "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        $producerHead = Commit $script:producerWorker
        $producerResult = Test-CiSliceResult $script:set -SliceId produce -WorkerRoot $script:producerWorker `
            -ExpectedIntegrationCommit $script:producerBase
        Git $script:producer @('merge', '--ff-only', $producerHead) | Out-Null
        Add-CiAcceptedSlice $script:set -Result $producerResult -IntegrationCommit $producerHead
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $consumerHead = Commit $script:consumerWorker
        $consumerResult = Test-CiSliceResult $script:set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase
        Git $script:consumer @('merge', '--ff-only', $consumerHead) | Out-Null
        Add-CiAcceptedSlice $script:set -Result $consumerResult -IntegrationCommit $consumerHead
        (Test-CiRevisionSet $script:set -ExpectedHead (Heads) -Verify (Verify)).Status | Should -Be 'verified'
        $script:set.Accepted.ResultCommit | Should -Be @($producerHead, $consumerHead)
        Test-Path (Join-Path $script:consumer 'docs\implementation-plans') | Should -BeFalse
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
    }
    It 'preserves partially accepted work and refuses duplicate redispatch' {
        (Get-CiReadySlice $script:set -ActiveSlice produce).Id | Should -Be @('consume')
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'v2'
        $workerPlan = Join-Path $script:producerWorker "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        $producerHead = Commit $script:producerWorker
        $producerResult = Test-CiSliceResult $script:set -SliceId produce -WorkerRoot $script:producerWorker `
            -ExpectedIntegrationCommit $script:producerBase
        Git $script:producer @('merge', '--ff-only', $producerHead) | Out-Null
        Add-CiAcceptedSlice $script:set -Result $producerResult -IntegrationCommit $producerHead
        $partial = Test-CiRevisionSet $script:set -ExpectedHead (Heads) -Verify { throw 'partial failure releases barrier' }
        $partial.Status | Should -Be 'waiting'
        $partial.MissingSlice | Should -Be @('consume')
        Add-CiAcceptedSlice $script:set -Result $producerResult -IntegrationCommit $producerHead
        $script:set.Accepted.Count | Should -Be 1
        { Test-CiSliceResult $script:set -SliceId produce -WorkerRoot $script:producerWorker `
            -ExpectedIntegrationCommit $producerHead } | Should -Throw '*already accepted*'
    }
    It 'revalidates a late base move before accepting a foreign result' {
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $consumerHead = Commit $script:consumerWorker
        Set-Content (Join-Path $script:consumer 'base-move.txt') 'unrelated base update'
        $moved = Commit $script:consumer
        { Test-CiSliceResult $script:set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase } | Should -Throw '*HEAD moved*'
        $consumerResult = Test-CiSliceResult $script:set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $moved
        Git $script:consumer @('merge', '--no-edit', $consumerHead) | Out-Null
        $combined = Git $script:consumer @('rev-parse', 'HEAD')
        Add-CiAcceptedSlice $script:set -Result $consumerResult -IntegrationCommit $combined
        $oldHeads = Heads
        Set-Content (Join-Path $script:consumer 'version.txt') 'incompatible interface'
        Commit $script:consumer | Out-Null
        { Test-CiRevisionSet $script:set -ExpectedHead $oldHeads -Verify (Verify) } | Should -Throw '*HEAD moved*'
    }
    It 'refuses undeclared authority, blocked dependencies and foreign writes' {
        $script:slices[1].Dependencies = @('produce')
        $dependent = New-CiRevisionSet -Owner producer -PlanReference abc123 `
            -Repository $script:repositories -Slice $script:slices -Verification 'version agreement'
        (Get-CiReadySlice $dependent).Id | Should -Be @('produce')
        { Test-CiSliceResult $dependent -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase } | Should -Throw '*dependency-blocked*'
        $script:slices[1].InterfaceOwner = 'unknown'
        { New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice $script:slices -Verification check } | Should -Throw '*interface owner*'
        Set-Content (Join-Path $script:consumerWorker 'undeclared.txt') 'unexpected'
        Commit $script:consumerWorker | Out-Null
        { Test-CiSliceResult $script:set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase } | Should -Throw '*undeclared scope*'
        { Test-CiRevisionSet $script:set -ExpectedHead @{ producer = $script:producerBase } -Verify { $true } } |
            Should -Throw '*exact declared repository set*'
    }
}
