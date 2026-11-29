#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Exact cross-repository coordination' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -Force
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -Force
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
        function New-FixtureRevisionSet {
            New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
                -Slice $script:slices -Verification 'version agreement'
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
    }
    It 'test:CiCoordinator.CrossRepoBarrier checks the exact combined producer and consumer revisions' {
        $script:set = New-FixtureRevisionSet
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
        $script:set = New-FixtureRevisionSet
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
        $script:set = New-FixtureRevisionSet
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
        $script:set = New-FixtureRevisionSet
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
    It 'test:CoordinationJournal.ResumeAndRedaction records actual partial handoffs and restarts without repeating an accepted slice' {
        $script:set = New-FixtureRevisionSet
        $native = Join-Path $script:scratch 'native'
        $payload = Join-Path $native 'plugins\continue-implementation\helper.ps1'
        New-Item -ItemType Directory (Split-Path -Parent $payload) -Force | Out-Null
        Set-Content $payload 'fixture helper'
        (Get-Item $payload).IsReadOnly = $true
        @{
            Publisher = $script:producer; Revision = $script:producerBase
            Root = $native; Companions = @('continue-implementation')
        } | ConvertTo-Json | Set-Content (Join-Path $native 'native-source.json')
        $cli = @(Get-Command git -CommandType Application)[0].Source
        $identity = Get-CiRuntimeIdentity -Runtime container -HostVersion fixture-host `
            -CliPath $cli -NativeRoot $native -NativePublisher $script:producer `
            -NativeRevision $script:producerBase -NativeCompanions continue-implementation `
            -DockerImageId ('sha256:' + ('1' * 64))
        $journal = Open-CiCoordinationJournal $script:set -RunId fixture-run -WriterId coordinator -Identity $identity
        $dispatch = @{
            Journal = $journal; EventId = 'consume-dispatch-1'; Kind = 'dispatch'; Outcome = 'started'
            SliceId = 'consume'; Reason = 'Independent consumer work assigned.'
            Reference = @(@{ Kind = 'commit'; Repo = 'consumer'; Value = $script:consumerBase })
        }
        $first = Add-CiJournalEvent @dispatch
        (Add-CiJournalEvent @dispatch).Sequence | Should -Be $first.Sequence
        $dispatch.Reason = 'different assignment'
        { Add-CiJournalEvent @dispatch } | Should -Throw '*identity reused*'
        Commit $script:producer | Out-Null
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $consumerHead = Commit $script:consumerWorker
        $checked = Test-CiSliceResult $script:set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase
        Git $script:consumer @('merge', '--ff-only', $consumerHead) | Out-Null
        { Add-CiJournalIntegration $journal -Result $checked -IntegrationCommit $consumerHead `
            -EventId consume-integrated -EvidenceReference @(@{ Kind = 'session'; Value = 'worker-1' }) } |
            Should -Throw '*missing current evidence*'
        Add-CiJournalIntegration $journal -Result $checked -IntegrationCommit $consumerHead `
            -EventId consume-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Consumer.Version' }) | Out-Null
        Add-CiJournalEvent $journal -EventId partial-failure -Kind terminal -Outcome failure `
            -Reason 'Producer failed; accepted consumer retained.' -Reference @(
                @{ Kind = 'usage'; Value = 'assets/ai-credits.json' }
            ) | Out-Null
        $secret = 'ghp_' + ('a' * 36)
        Add-CiJournalEvent $journal -EventId sensitive-input -Kind decision -Outcome needs-human `
            -Reason "password=$secret" -Reference @(
                @{ Kind = 'artifact'; Value = '../private/source.ts' }
            ) | Out-Null
        { Add-CiJournalEvent $journal -EventId source-export -Kind review -Outcome failure -Reason review `
            -Reference @(@{ Kind = 'source'; Value = 'product payload' }) } | Should -Throw '*never source*'
        Commit $script:producer | Out-Null
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId fixture-run -WriterId coordinator -Identity $identity `
            -RepositoryRoot @{ producer = $script:producer; consumer = $script:consumer }
        $resumed.RevisionSet.Accepted.ResultCommit | Should -Be @($consumerHead)
        (Get-CiReadySlice $resumed.RevisionSet).Id | Should -Be @('produce')
        $records = @(Read-CiCoordinationJournal $resumed)
        $records.Count | Should -Be 5
        ($records | Select-Object -Skip 1).Sequence | Should -Be @(1, 2, 3, 4)
        $records[3].References[0].Available | Should -BeFalse
        $records[4].Withheld | Should -Be @('reason', 'reference:artifact')
        $text = Get-Content $journal.Path -Raw
        $text | Should -Not -Match ([regex]::Escape($secret))
        $text | Should -Not -Match ([regex]::Escape($script:scratch))
        $text | Should -Not -Match 'product payload|private/source.ts|fixture helper'
        $records[0].Identity.CliSha256 | Should -Be (Get-FileHash $cli).Hash.ToLowerInvariant()
        $records[0].Identity.NativeRevision | Should -Be $script:producerBase
        $lock = [IO.File]::Open($journal.Path, 'Open', 'ReadWrite', 'None')
        try {
            { Add-CiJournalEvent $journal -EventId second-writer -Kind wait -Outcome waiting -Reason locked } |
                Should -Throw
        }
        finally { $lock.Dispose() }
        [IO.File]::AppendAllText($journal.Path, '{"EventId":"interrupted')
        { Read-CiCoordinationJournal $journal } | Should -Throw '*interrupted tail*'
    }
    It 'refuses changed qualified runtime identities and different writers before resume' {
        $script:set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'container'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = 'sha256:' + ('3' * 64)
        }
        $journal = Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $identity
        Commit $script:producer | Out-Null
        foreach ($field in @('CliVersion', 'CliSha256', 'NativeRevision', 'NativePayloadSha256', 'DockerImageId')) {
            $changed = $identity | ConvertTo-Json | ConvertFrom-Json
            $changed.$field = switch ($field) {
                CliVersion { 'changed' }
                NativeRevision { 'f' * 40 }
                DockerImageId { 'sha256:' + ('4' * 64) }
                default { '4' * 64 }
            }
            { Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $changed -Resume } |
                Should -Throw '*identity*'
        }
        { Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId other -Identity $identity -Resume } |
            Should -Throw '*writer*'
        @(Read-CiCoordinationJournal $journal).Count | Should -Be 1
    }
    It 'detects changed native bytes and refuses to reset an empty interrupted header' {
        $script:set = New-FixtureRevisionSet
        $native = Join-Path $script:scratch 'native'
        $payload = Join-Path $native 'plugins\continue-implementation\helper.ps1'
        New-Item -ItemType Directory (Split-Path -Parent $payload) -Force | Out-Null
        Set-Content $payload 'fixture helper'
        (Get-Item $payload).IsReadOnly = $true
        @{
            Publisher = $script:producer; Revision = $script:producerBase
            Root = $native; Companions = @('continue-implementation')
        } | ConvertTo-Json | Set-Content (Join-Path $native 'native-source.json')
        $identityArgs = @{
            Runtime = 'container'; HostVersion = 'fixture-host'
            CliPath = @(Get-Command git -CommandType Application)[0].Source
            NativeRoot = $native; NativePublisher = $script:producer; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); DockerImageId = 'sha256:' + ('1' * 64)
        }
        $identity = Get-CiRuntimeIdentity @identityArgs
        $journal = Open-CiCoordinationJournal $script:set -RunId native-run -WriterId coordinator -Identity $identity
        Commit $script:producer | Out-Null
        (Get-Item $payload).IsReadOnly = $false
        Set-Content $payload 'changed fixture helper'
        (Get-Item $payload).IsReadOnly = $true
        $changedNative = Get-CiRuntimeIdentity @identityArgs
        { Open-CiCoordinationJournal $script:set -RunId native-run -WriterId coordinator `
            -Identity $changedNative -Resume } | Should -Throw '*identity*'
        [IO.File]::WriteAllText($journal.Path, '')
        { Open-CiCoordinationJournal $script:set -RunId native-run -WriterId coordinator `
            -Identity $identity } | Should -Throw '*Empty interrupted*'
        (Get-Item $journal.Path).Length | Should -Be 0
    }
    It 'keeps an interrupted dispatch active and refuses incomplete integration evidence on restart' {
        $script:set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        $journal = Open-CiCoordinationJournal $script:set -RunId interrupted-run -WriterId coordinator -Identity $identity
        Add-CiJournalEvent $journal -EventId produce-dispatch -Kind dispatch -Outcome started -SliceId produce `
            -Reason 'Worker dispatched.' -Reference @(@{ Kind = 'session'; Value = 'known-worker' }) | Out-Null
        Add-CiJournalEvent $journal -EventId produce-interrupted -Kind interrupted -Outcome needs-human -SliceId produce `
            -Reason 'Response lost; worker result is unknown.' | Out-Null
        foreach ($event in @('wait', 'redirect', 'review', 'restart')) {
            Add-CiJournalEvent $journal -EventId $event -Kind $event -Outcome waiting `
                -Reason 'Current evidence is required before acceptance.' | Out-Null
        }
        Commit $script:producer | Out-Null
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId interrupted-run -WriterId coordinator -Identity $identity `
            -RepositoryRoot @{ producer = $script:producer; consumer = $script:consumer }
        (Get-CiReadySlice $resumed.RevisionSet).Id | Should -Be @('consume')
        $resumed.RevisionSet.ActiveSlices | Should -Be @('produce')
        Add-CiJournalEvent $resumed -EventId incomplete-result -Kind integrate -Outcome success -SliceId consume `
            -Reason 'Evidence unavailable.' -Reference @(
                @{ Kind = 'commit'; Repo = 'consumer'; Value = $script:consumerBase }
            ) | Out-Null
        { Restore-CiJournalAcceptance $resumed } | Should -Throw '*missing evidence*'
        { Get-CiReadySlice $resumed.RevisionSet } | Should -Throw '*Reconcile*'
    }
    It 'accepts a dependent owner slice from its actual post-integration dispatch head' {
        $script:slices[1].Repo = 'producer'
        $script:slices[1].Dependencies = @('produce')
        $script:slices[1].WritePath = @('consumer.txt')
        $set = New-CiRevisionSet -Owner producer -PlanReference abc123 `
            -Repository $script:repositories -Slice $script:slices -Verification 'version agreement'
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'v2'
        $workerPlan = Join-Path $script:producerWorker "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        $first = Commit $script:producerWorker
        $result = Test-CiSliceResult $set -SliceId produce -WorkerRoot $script:producerWorker `
            -ExpectedIntegrationCommit $script:producerBase
        Git $script:producer @('merge', '--ff-only', $first) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $first
        $dependent = Join-Path $script:scratch 'dependent-worker'
        Git $script:producer @('worktree', 'add', '-qb', 'dependent', $dependent, $first) | Out-Null
        Set-Content (Join-Path $dependent 'consumer.txt') 'v2'
        $dependentPlan = Join-Path $dependent "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $dependentPlan ((Get-Content $dependentPlan -Raw).Replace('- [ ] 1.2 ', '- [x] 1.2 ')) -NoNewline
        $second = Commit $dependent
        $checked = Test-CiSliceResult $set -SliceId consume -WorkerRoot $dependent `
            -ExpectedStartCommit $first -ExpectedIntegrationCommit $first
        $checked.StartCommit | Should -Be $first
        $checked.ResultCommit | Should -Be $second
    }
    It 'refuses failed, missing and source-moving combined checks against real integrated results' {
        $set = New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice @($script:slices[1]) -Verification 'version agreement'
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'incompatible'
        $head = Commit $script:consumerWorker
        $result = Test-CiSliceResult $set -SliceId consume -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase
        Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $head
        { Test-CiRevisionSet $set -ExpectedHead (Heads) -Verify (Verify) } | Should -Throw '*verification failed*'
        { Test-CiRevisionSet $set -ExpectedHead (Heads) -Verify { } } | Should -Throw '*no verdict*'
        { Test-CiRevisionSet $set -ExpectedHead (Heads) -Verify {
            param($Revisions, $Checks)
            Set-Content (Join-Path $Revisions[0].Root 'late.txt') 'changed during check'
            Commit $Revisions[0].Root | Out-Null
            $true
        } } | Should -Throw '*HEAD moved*'
    }
}
