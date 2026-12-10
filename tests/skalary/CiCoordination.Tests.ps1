#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Exact cross-repository coordination' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -Force
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -Force
        Import-Module (Join-Path $script:repo 'scripts\skalary\PlanState.psm1') -Force
        $script:gitExecutable = @(Get-Command git -CommandType Application)[0].Source
        function Git([string]$Root, [string[]]$Argument) {
            $output = @(& $script:gitExecutable -c core.fsmonitor=false -C $Root @Argument 2>&1)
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
        function New-ForeignPrerequisiteSet {
            $script:slices[0].Repo = 'consumer'
            $script:slices[0].Verification = @('foreign ABI v2')
            $script:slices[1].Repo = 'producer'
            $script:slices[1].Dependencies = @('produce')
            $script:slices[1].WritePath = @('consumer.txt')
            $script:slices[1].Verification = @('owner consumes foreign ABI')
            New-FixtureRevisionSet
        }
        function Verify-Foreign {
            {
                param($Revisions, $Checks)
                $Checks | Should -Be @('foreign ABI v2')
                (Get-Content (Join-Path $Revisions[1].Root 'version.txt') -Raw).Trim() -ceq 'v2'
            }
        }
        function New-JournalForeignHandoff($Set) {
            $identity = [pscustomobject][ordered]@{
                Runtime = 'app'; HostVersion = 'fixture'; CliVersion = '1.0.99-2'
                CliSha256 = '1' * 64; NativeRevision = $script:producerBase
                NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
                DockerImageId = ''
            }
            $journal = Open-CiCoordinationJournal $Set -RunId dependent-run -WriterId coordinator -Identity $identity
            Commit $script:producer | Out-Null
            Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
            $head = Commit $script:consumerWorker
            # Recovery rechecks historical source; live worker validation has its own handoff case.
            $result = [pscustomobject]@{
                SliceId = 'produce'; Repo = 'consumer'; StartCommit = $script:consumerBase
                ResultCommit = $head; IntegrationCommit = $script:consumerBase
            }
            Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
            { Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $head `
                -EventId foreign-integrated -EvidenceReference @(@{ Kind = 'session'; Value = 'worker-1' }) } |
                Should -Throw '*missing current evidence*'
            Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $head `
                -EventId foreign-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Foreign.Abi' }) | Out-Null
            Commit $script:producer | Out-Null
            return $journal
        }
        function New-ArchivedJournalFixture([string]$Fault = '') {
            Initialize-Fixture -JournalOnly -SingleStep
            $set = New-FixtureRevisionSet
            $identity = [pscustomobject][ordered]@{
                Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
                CliSha256 = '1' * 64; NativeRevision = $script:producerBase
                NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
                DockerImageId = ''
            }
            $journal = Open-CiCoordinationJournal $set -RunId archive-run -WriterId coordinator -Identity $identity
            $original = Get-Content $script:plan -Raw
            $archivedDir = Join-Path $script:producer "docs\implementation-plans\archived\$script:folder"
            $archivedPlan = Join-Path $archivedDir 'plan.md'
            $historical = if ($Fault -eq 'identity') { $original.Replace('plan-id: abc123', 'plan-id: def456') } else { $original }
            Set-Content $script:plan $historical -NoNewline
            switch ($Fault) {
                'missing' { Remove-Item -LiteralPath $script:plan }
                'ambiguous' {
                    New-Item -ItemType Directory $archivedDir -Force | Out-Null
                    Copy-Item -LiteralPath $script:plan -Destination $archivedPlan
                }
                'moved' { Move-Item -LiteralPath $script:plan -Destination (Join-Path $script:producer 'other-plan.md') }
            }
            $start = Commit $script:producer
            if ($Fault -eq 'ambiguous') { Remove-Item -LiteralPath $archivedDir -Recurse }
            if ($Fault -eq 'moved') { Remove-Item -LiteralPath (Join-Path $script:producer 'other-plan.md') }
            $completed = $original.Replace('- [ ] 1.1 ', '- [x] 1.1 ')
            $resultText = if ($Fault -eq 'tampered') { $completed + "`nUnauthorized plan prose.`n" }
                else { $historical.Replace('- [ ] 1.1 ', '- [x] 1.1 ') }
            Set-Content $script:plan $resultText -NoNewline
            Set-Content (Join-Path $script:producer 'version.txt') 'v2'
            $resultCommit = Commit $script:producer
            $result = [pscustomobject]@{
                SliceId = 'produce'; Repo = 'producer'; StartCommit = $start
                ResultCommit = $resultCommit; IntegrationCommit = $resultCommit
            }
            if ($Fault) {
                # Corrupt historical references must reach replay, without claiming live acceptance.
                Add-CiJournalEvent $journal -EventId produce-integrated -Kind integrate -Outcome success `
                    -SliceId produce -Reason 'Corrupt fixture history.' -Reference @(
                        @{ Kind = 'commit'; Repo = 'producer'; Value = $start }
                        @{ Kind = 'commit'; Repo = 'producer'; Value = $resultCommit }
                        @{ Kind = 'commit'; Repo = 'producer'; Value = $resultCommit }
                        @{ Kind = 'evidence'; Value = 'test:Archive.Source' }
                    ) | Out-Null
            }
            else {
                Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $resultCommit `
                    -EventId produce-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Archive.Source' }) |
                    Out-Null
            }
            Set-Content $script:plan $completed -NoNewline
            Commit $script:producer | Out-Null
            & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 -RepoRoot $script:producer |
                Out-Null
            $archiveCommit = Commit $script:producer
            $journal.Path = Join-Path $archivedDir 'assets\coordination-archive-run.jsonl'
            $journal.Context = New-PlanConfinementContext -PlanDir $archivedDir -RepoRoot $script:producer
            [pscustomobject]@{
                Identity = $identity; StartCommit = $start; ResultCommit = $resultCommit
                ArchiveCommit = $archiveCommit; JournalPath = $journal.Path; Journal = $journal
            }
        }
        function Initialize-Fixture([switch]$JournalOnly, [switch]$Dependent, [switch]$SingleStep) {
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
        if ($SingleStep) {
            Set-Content $script:plan ((Get-Content $script:plan -Raw) -replace '(?m)^- \[ \] 1\.[23].*\r?\n', '') -NoNewline
        }
        if ($Dependent) {
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace(
                '- [ ] 1.2 Consumer `S`', '- [ ] 1.2 Consumer [after: 1.1] `S`')) -NoNewline
        }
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
        $roots = if ($JournalOnly) { @($script:producer) } else { @($script:producer, $script:consumer) }
        foreach ($root in $roots) {
            New-Item -ItemType Directory $root -Force | Out-Null
            Set-Content (Join-Path $root '.gitattributes') '* text=auto eol=lf'
            Set-Content (Join-Path $root 'version.txt') 'v1'
            Git $root @('init', '-q', '--initial-branch=main') | Out-Null
            Git $root @('config', 'core.fsmonitor', 'false') | Out-Null
            Git $root @('config', 'user.name', 'Fixture') | Out-Null
            Git $root @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        }
        & (Join-Path $script:repo 'plugins\create-implementation-plan\skills\cip\scripts\Set-PlanStage.ps1') `
            -PlanFile $script:plan -Stage drafted -ConfirmPlanningContext | Out-Null
        $script:producerBase = Commit $script:producer
        $script:repositories = @(
            @{ Id = 'producer'; Root = $script:producer; Branch = 'main'; Base = $script:producerBase }
        )
        $script:slices = @(
            @{ Id = 'produce'; StepId = '1.1'; Repo = 'producer'; Dependencies = @(); WritePath = @('version.txt'); InterfaceOwner = 'producer' }
        )
        if (-not $JournalOnly) {
            $script:consumerBase = Commit $script:consumer
            if (-not $Dependent) {
                Git $script:producer @('worktree', 'add', '-qb', 'worker', $script:producerWorker, $script:producerBase) | Out-Null
            }
            Git $script:consumer @('worktree', 'add', '-qb', 'worker', $script:consumerWorker, $script:consumerBase) | Out-Null
            $script:repositories += @{ Id = 'consumer'; Root = $script:consumer; Branch = 'main'; Base = $script:consumerBase }
            $script:slices += @{ Id = 'consume'; StepId = '1.2'; Repo = 'consumer'; Dependencies = @(); WritePath = @('version.txt'); InterfaceOwner = 'producer' }
        }
        $script:cli = Join-Path $script:scratch 'copilot-version.ps1'
        Set-Content $script:cli @'
'GitHub Copilot CLI 1.0.99-2.'
"Run 'copilot update' to check for updates."
exit 0
'@
        }
    }
    It 'test:CiCoordinator.CrossRepoBarrier checks the exact combined producer and consumer revisions' {
        Initialize-Fixture
        $script:set = New-FixtureRevisionSet
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'v2'
        $workerPlan = Join-Path $script:producerWorker "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        $producerHead = Commit $script:producerWorker
        Git $script:producer @('merge', '--ff-only', $producerHead) | Out-Null
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $consumerHead = Commit $script:consumerWorker
        Git $script:consumer @('merge', '--ff-only', $consumerHead) | Out-Null
        # Known accepted state isolates the barrier; handoff cases run the actual acceptance helpers.
        $script:set.Accepted = @(
            [pscustomobject]@{
                SliceId = 'produce'; Repo = 'producer'; StartCommit = $script:producerBase
                ResultCommit = $producerHead; IntegrationCommit = $producerHead
            }
            [pscustomobject]@{
                SliceId = 'consume'; Repo = 'consumer'; StartCommit = $script:consumerBase
                ResultCommit = $consumerHead; IntegrationCommit = $consumerHead
            }
        )
        (Test-CiRevisionSet $script:set -ExpectedHead (Heads) -Verify (Verify)).Status | Should -Be 'verified'
        $script:set.Accepted.ResultCommit | Should -Be @($producerHead, $consumerHead)
        Test-Path (Join-Path $script:consumer 'docs\implementation-plans') | Should -BeFalse
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
    }
    It 'preserves partially accepted work and refuses duplicate redispatch' {
        Initialize-Fixture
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
        Initialize-Fixture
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
        Initialize-Fixture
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
    It 'test:CoordinationJournal.ResumeAndRedaction resumes interrupted dispatch and redacts ordered metadata' {
        Initialize-Fixture -JournalOnly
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
        $identity = Get-CiRuntimeIdentity -Runtime container -HostVersion fixture-host `
            -CliPath $script:cli -NativeRoot $native -NativePublisher $script:producer `
            -NativeRevision $script:producerBase -NativeCompanions continue-implementation `
            -DockerImageId ('sha256:' + ('1' * 64))
        $journal = Open-CiCoordinationJournal $script:set -RunId fixture-run -WriterId coordinator -Identity $identity
        $dispatch = @{
            Journal = $journal; EventId = 'produce-dispatch-1'; Kind = 'dispatch'; Outcome = 'started'
            SliceId = 'produce'; Reason = 'Producer work assigned.'
            Reference = @(@{ Kind = 'commit'; Repo = 'producer'; Value = $script:producerBase })
        }
        $first = Add-CiJournalEvent @dispatch
        (Add-CiJournalEvent @dispatch).Sequence | Should -Be $first.Sequence
        $dispatch.Reason = 'different assignment'
        { Add-CiJournalEvent @dispatch } | Should -Throw '*identity reused*'
        Add-CiJournalEvent $journal -EventId partial-failure -Kind terminal -Outcome failure `
            -Reason 'Producer response lost; source acceptance is unresolved.' -Reference @(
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
            -RepositoryRoot @{ producer = $script:producer }
        $resumed.RevisionSet.Accepted.Count | Should -Be 0
        @(Get-CiReadySlice $resumed.RevisionSet).Count | Should -Be 0
        $resumed.RevisionSet.ActiveSlices | Should -Be @('produce')
        $records = @(Read-CiCoordinationJournal $resumed)
        $records.Count | Should -Be 4
        ($records | Select-Object -Skip 1).Sequence | Should -Be @(1, 2, 3)
        $records[2].References[0].Available | Should -BeFalse
        $records[3].Withheld | Should -Be @('reason', 'reference:artifact')
        $text = Get-Content $journal.Path -Raw
        $text | Should -Not -Match ([regex]::Escape($secret))
        $text | Should -Not -Match ([regex]::Escape($script:scratch))
        $text | Should -Not -Match 'product payload|private/source.ts|fixture helper'
        $records[0].Identity.CliVersion | Should -Be '1.0.99-2'
        $text | Should -Not -Match 'copilot update'
        $records[0].Identity.CliSha256 | Should -Be (Get-FileHash $script:cli).Hash.ToLowerInvariant()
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
    It 'test:CoordinationJournal.ArchivedResume recovers non-issue acceptance from the pre-archive plan path without writes' {
        Import-Module (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\scripts\CoordinationJournal.psm1') -Force
        $fixture = New-ArchivedJournalFixture
        $journalHash = (Get-FileHash $fixture.JournalPath).Hash
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId archive-run -WriterId coordinator -Identity $fixture.Identity `
            -RepositoryRoot @{ producer = $script:producer }
        $resumed.RevisionSet.RequiresJournalReconciliation | Should -BeFalse
        $resumed.RevisionSet.Accepted.Count | Should -Be 1
        $resumed.RevisionSet.Accepted.StartCommit | Should -Be $fixture.StartCommit
        $resumed.RevisionSet.Accepted.ResultCommit | Should -Be $fixture.ResultCommit
        $resumed.RevisionSet.Accepted.IntegrationCommit | Should -Be $fixture.ArchiveCommit
        $restored = Restore-CiJournalAcceptance $resumed -ReadOnly
        $restored.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
        $restored.PendingSlice.Count | Should -Be 0
        (Get-FileHash $fixture.JournalPath).Hash | Should -Be $journalHash
        Git $script:producer @('status', '--porcelain') | Should -BeNullOrEmpty
        $changedIdentity = $fixture.Identity | ConvertTo-Json | ConvertFrom-Json
        $changedIdentity.NativePayloadSha256 = '3' * 64
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId archive-run -WriterId coordinator -Identity $changedIdentity `
            -RepositoryRoot @{ producer = $script:producer } } | Should -Throw '*identity*'
        (Get-FileHash $fixture.JournalPath).Hash | Should -Be $journalHash
    }
    foreach ($case in @(
        @{ Fault = 'missing'; Error = '*Missing or ambiguous journal plan revision*' }
        @{ Fault = 'ambiguous'; Error = '*Missing or ambiguous journal plan revision*' }
        @{ Fault = 'moved'; Error = '*Missing or ambiguous journal plan revision*' }
        @{ Fault = 'tampered'; Error = '*changed plan content*' }
        @{ Fault = 'identity'; Error = '*plan identity or criteria marker changed*' }
    )) {
        It "test:CoordinationJournal.ArchivedRefusal refuses $($case.Fault) historical plan recovery" -TestCases @($case) {
            param($Fault, $Error)
            $fixture = New-ArchivedJournalFixture -Fault $Fault
            $journalHash = (Get-FileHash $fixture.JournalPath).Hash
            { Restore-CiJournalAcceptance $fixture.Journal } | Should -Throw $Error
            $fixture.Journal.RevisionSet.RequiresJournalReconciliation | Should -BeTrue
            $fixture.Journal.RevisionSet.Accepted.Count | Should -Be 0
            (Get-FileHash $fixture.JournalPath).Hash | Should -Be $journalHash
            Git $script:producer @('rev-parse', 'HEAD') | Should -Be $fixture.ArchiveCommit
            Git $script:producer @('status', '--porcelain') | Should -BeNullOrEmpty
        }
    }
    It 'refuses changed qualified runtime identities and different writers before resume' {
        Initialize-Fixture -JournalOnly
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
        Initialize-Fixture -JournalOnly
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
            CliPath = $script:cli
            NativeRoot = $native; NativePublisher = $script:producer; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); DockerImageId = 'sha256:' + ('1' * 64)
        }
        $identity = Get-CiRuntimeIdentity @identityArgs
        $identity.CliVersion | Should -Be '1.0.99-2'
        $journal = Open-CiCoordinationJournal $script:set -RunId native-run -WriterId coordinator -Identity $identity
        Commit $script:producer | Out-Null
        $differentVersion = $identity | ConvertTo-Json | ConvertFrom-Json
        $differentVersion.CliVersion = '1.0.100-0'
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId native-run `
            -WriterId coordinator -Identity $differentVersion -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*identity*'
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
        Initialize-Fixture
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
    It 'keeps parent progress pending until every foreign slice for its step is accepted' {
        Initialize-Fixture -Dependent
        $script:slices[0].Repo = 'consumer'
        $script:slices[1].Repo = 'producer'
        $script:slices[1].Dependencies = @('produce')
        $script:slices[1].WritePath = @('consumer.txt')
        $script:slices += @{
            Id = 'produce-extra'; StepId = '1.1'; Repo = 'consumer'; Dependencies = @('produce')
            WritePath = @('extra.txt'); InterfaceOwner = 'producer'
        }
        $set = New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice $script:slices -Verification 'foreign ABI v2'
        { Test-CiRevisionSet $set -ExpectedHead (Heads) -RequiredSlice @('produce', 'produce') -Verify { $true } } |
            Should -Throw '*declared slice identities*'
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $head = Commit $script:consumerWorker
        $result = [pscustomobject]@{
            SliceId = 'produce'; Repo = 'consumer'; StartCommit = $script:consumerBase
            ResultCommit = $head; IntegrationCommit = $script:consumerBase
        }
        Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $head
        { Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead (Heads) -Verify { throw 'partial acceptance' } } |
            Should -Throw '*missing accepted slices*'
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        $set.Accepted.ResultCommit | Should -Be @($head)
    }
    It 'preserves accepted foreign work when its current verification fails' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $head = Commit $script:consumerWorker
        $result = Test-CiSliceResult $set -SliceId produce -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase
        Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $head
        @(Get-CiReadySlice $set).Count | Should -Be 0
        { Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead (Heads) -Verify { $false } } |
            Should -Throw '*verification failed*'
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
        $set.Accepted.ResultCommit | Should -Be @($head)
    }
    It 'leaves accepted foreign work incomplete when current verification supplies no verdict' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $head = Commit $script:consumerWorker
        $result = [pscustomobject]@{
            SliceId = 'produce'; Repo = 'consumer'; StartCommit = $script:consumerBase
            ResultCommit = $head; IntegrationCommit = $script:consumerBase
        }
        Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $head
        { Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead (Heads) -Verify { } } |
            Should -Throw '*no verdict*'
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
        $set.Accepted.ResultCommit | Should -Be @($head)
    }
    It 'refuses stale foreign completion and human progress while retaining accepted source' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $head = Commit $script:consumerWorker
        $result = Test-CiSliceResult $set -SliceId produce -WorkerRoot $script:consumerWorker `
            -ExpectedIntegrationCommit $script:consumerBase
        Git $script:consumer @('merge', '--ff-only', $head) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $head
        $old = Heads
        Set-Content (Join-Path $script:consumer 'version.txt') 'v3'
        Commit $script:consumer | Out-Null
        { Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead $old -Verify { $true } } |
            Should -Throw '*HEAD moved*'
        $set.Slices[0].StepId = '1.3'
        { Complete-CiForeignStep $set -StepId 1.3 -ExpectedHead (Heads) -Verify { $true } } |
            Should -Throw '*human or dependency-blocked*'
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
        $set.Accepted.ResultCommit | Should -Be @($head)
    }
    It 'completes foreign progress and resumes a true owner prerequisite at the committed parent head' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        Set-Content (Join-Path $script:consumerWorker 'version.txt') 'v2'
        $first = Commit $script:consumerWorker
        # Foreign scope has its own case; this case exercises the native owner handoff.
        $result = [pscustomobject]@{
            SliceId = 'produce'; Repo = 'consumer'; StartCommit = $script:consumerBase
            ResultCommit = $first; IntegrationCommit = $script:consumerBase
        }
        Git $script:consumer @('merge', '--ff-only', $first) | Out-Null
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $first
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        $set.Accepted.ResultCommit | Should -Be @($first)
        (Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead (Heads) -Verify (Verify-Foreign)).Status |
            Should -Be 'completed'
        $dispatchHead = Commit $script:producer
        $dependent = Join-Path $script:scratch 'dependent-worker'
        Git $script:producer @('worktree', 'add', '-qb', 'dependent', $dependent, $dispatchHead) | Out-Null
        Set-Content (Join-Path $dependent 'consumer.txt') 'v2'
        $dependentPlan = Join-Path $dependent "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $dependentPlan ((Get-Content $dependentPlan -Raw).Replace('- [ ] 1.2 ', '- [x] 1.2 ')) -NoNewline
        $second = Commit $dependent
        $checked = Test-CiSliceResult $set -SliceId consume -WorkerRoot $dependent `
            -ExpectedStartCommit $dispatchHead -ExpectedIntegrationCommit $dispatchHead
        $checked.StartCommit | Should -Be $dispatchHead
        $checked.ResultCommit | Should -Be $second
        Git $script:producer @('merge', '--ff-only', $second) | Out-Null
        (Heads).producer | Should -Be $checked.ResultCommit
        $content = Get-Content $script:plan -Raw
        $content | Should -Match '\[x\] 1.1 '
        $content | Should -Match '\[x\] 1.2 '
        $content | Should -Match '\[ \] 1.3 Human'
        Test-Path (Join-Path $script:consumer 'docs\implementation-plans') | Should -BeFalse
    }
    It 'reconciles actual foreign acceptance without granting unfinished parent progress after restart' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        $journal = New-JournalForeignHandoff $set
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId dependent-run -WriterId coordinator -Identity $journal.Header.Identity `
            -RepositoryRoot @{ producer = $script:producer; consumer = $script:consumer }
        $resumed.RevisionSet.Accepted.ResultCommit | Should -Be @($set.Accepted.ResultCommit)
        @(Get-CiReadySlice $resumed.RevisionSet).Count | Should -Be 0
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.1 '
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.2 Consumer \[after: 1.1\]'
    }
    It 'reconciles committed foreign parent progress after restart without changing accepted source' {
        Initialize-Fixture -Dependent
        $set = New-ForeignPrerequisiteSet
        $journal = New-JournalForeignHandoff $set
        Complete-CiForeignStep $set -StepId 1.1 -ExpectedHead (Heads) -Verify (Verify-Foreign) | Out-Null
        Commit $script:producer | Out-Null
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId dependent-run -WriterId coordinator -Identity $journal.Header.Identity `
            -RepositoryRoot @{ producer = $script:producer; consumer = $script:consumer }
        $resumed.RevisionSet.Accepted.ResultCommit | Should -Be @($set.Accepted.ResultCommit)
        $resumed.RevisionSet.RequiresJournalReconciliation | Should -BeFalse
        Get-Content $script:plan -Raw | Should -Match '\[x\] 1.1 '
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.2 Consumer \[after: 1.1\]'
        Get-Content $script:plan -Raw | Should -Match '\[ \] 1.3 Human'
    }
    It 'refuses failed, missing and source-moving combined checks against real integrated results' {
        Initialize-Fixture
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

    Describe 'Bounded Copilot CLI version response' {
        BeforeAll {
            Import-Module (Join-Path $PSScriptRoot '..\..\scripts\skalary\CoordinationJournal.psm1') -Force
        }
        It 'canonicalizes the observed successful CLI output without storing its update notice' {
            InModuleScope CoordinationJournal {
                ConvertFrom-CiCliVersion -ExitCode 0 -Output @(
                    'GitHub Copilot CLI 1.0.99-2.', "Run 'copilot update' to check for updates."
                ) | Should -Be '1.0.99-2'
                ConvertFrom-CiCliVersion -ExitCode 0 -Output @('1.0.99-2') | Should -Be '1.0.99-2'
            }
        }
        It 'binds the split App host and its loaded engine, not merely a sibling file' {
            InModuleScope CoordinationJournal -Parameters @{TestRoot=$TestDrive} {
                param($TestRoot)
                $cli = New-Item -Path (Join-Path $TestRoot 'copilot-runtime.exe') -Value 'host'
                $engine = New-Item -Path (Join-Path $TestRoot 'runtime.node') -Value 'engine'
                $module = [pscustomobject]@{ModuleName='runtime.node'; FileName=$engine.FullName}
                $owner = [pscustomobject]@{Path=$cli.FullName; Modules=@($module); Parent=$null}
                $child = [pscustomobject]@{Path='test-shell'; Parent=$owner}
                $before = Get-CiAppRuntimeHash $cli $child
                Set-Content -LiteralPath $engine.FullName -Value 'changed engine'
                (Get-CiAppRuntimeHash $cli $child) | Should -Not -Be $before
                $module.FileName = 'another/runtime.node'
                { Get-CiAppRuntimeHash $cli $child } | Should -Throw '*loaded runtime.node*'
                $child.Parent = $null
                { Get-CiAppRuntimeHash $cli $child } | Should -Throw '*ancestry*'
            }
        }
        It 'rejects failure, missing, ambiguous, extra and oversized version responses' {
            InModuleScope CoordinationJournal {
                { ConvertFrom-CiCliVersion -ExitCode 3 -Output @('GitHub Copilot CLI 1.0.99-2.') } | Should -Throw
                { ConvertFrom-CiCliVersion -ExitCode 0 -Output @() } | Should -Throw
                { ConvertFrom-CiCliVersion -ExitCode 0 -Output @("Run 'copilot update' to check for updates.") } | Should -Throw
                { ConvertFrom-CiCliVersion -ExitCode 0 -Output @('1.0.99-2', '1.0.100-0') } | Should -Throw '*ambiguous*'
                { ConvertFrom-CiCliVersion -ExitCode 0 -Output @('1.0.99-2', 'unrecognized response') } | Should -Throw
                { ConvertFrom-CiCliVersion -ExitCode 0 -Output @('x' * 1025) } | Should -Throw
            }
        }
    }
}
