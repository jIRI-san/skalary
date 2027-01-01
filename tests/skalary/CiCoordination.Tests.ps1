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
        function Initialize-FinalizationFixture {
            Initialize-Fixture -JournalOnly
            $native = Join-Path $script:scratch 'native'
            $payload = Join-Path $native 'plugins\continue-implementation\helper.ps1'
            New-Item -ItemType Directory (Split-Path -Parent $payload) -Force | Out-Null
            Set-Content $payload 'fixture helper'
            (Get-Item $payload).IsReadOnly = $true
            @{
                Publisher = $script:producer; Revision = $script:producerBase
                Root = $native; Companions = @('continue-implementation')
            } | ConvertTo-Json | Set-Content (Join-Path $native 'native-source.json')
            $script:currentIdentity = Get-CiRuntimeIdentity -Runtime app -HostVersion fixture-host `
                -CliPath $script:cli -NativeRoot $native -NativePublisher $script:producer `
                -NativeRevision $script:producerBase -NativeCompanions continue-implementation
            $oldIdentity = $script:currentIdentity | ConvertTo-Json | ConvertFrom-Json
            $oldIdentity.HostVersion = 'historical-host'
            $script:oldJournal = Open-CiCoordinationJournal (New-FixtureRevisionSet) `
                -RunId historical-run -WriterId historical-owner -Identity $oldIdentity
            Add-CiJournalEvent $script:oldJournal -EventId historical-failure -Kind terminal -Outcome failure `
                -Reason 'Historical runtime cannot resume.' | Out-Null
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
            $script:completedHead = Commit $script:producer
            $script:oldJournalBytes = [IO.File]::ReadAllBytes($script:oldJournal.Path)
            $script:finalArgs = @{
                Owner = 'producer'; PlanReference = 'abc123'
                Repository = @(@{ Id = 'producer'; Root = $script:producer; Branch = 'main'; Base = $script:completedHead })
                Verification = @('test:Fixture.Version', 'review:cr')
                FinalizationOnly = $true; RunId = 'finalization-run'
            }
        }
        function Verify-Finalization {
            {
                param($Revisions, $Checks)
                $evidence = Invoke-DirectEvidence -RepoRoot $Revisions[0].Root -Marker $Checks `
                    -TestResult @{ 'Fixture.Version' = ((Get-Content (Join-Path $Revisions[0].Root 'version.txt') -Raw).Trim() -ceq 'v1') } `
                    -ActiveReviewResult $script:finalReview -CurrentSource $script:reviewedHead -RequestedScope @('whole-plan')
                -not @($evidence | Where-Object { -not $_.Success }).Count
            }
        }
        function Initialize-ArchiveRetryFixture {
            Initialize-Fixture -JournalOnly -SingleStep
            Import-Module (Join-Path $script:repo 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ] 1.1', '- [x] 1.1')) -NoNewline
            $script:archiveSource = Commit $script:producer
            $script:archiveReview = @{
                OwnerSessionId = 'archive-owner'
                Authorization = @{
                    Reference = 'original-owner-choice'; OwnerSessionId = 'archive-owner'
                    PlanId = 'abc123'; CriteriaCommit = $script:producerBase; Effect = 'local-archive'
                }
                Observation = @{
                    AuthorizationRef = 'original-owner-choice'; State = 'not-started'; Starts = @()
                }
            }
        }
        function Start-FixtureArchiveReview([string]$RunId, [switch]$PreflightRefused, [switch]$Clean) {
            $head = Git $script:producer @('rev-parse', 'HEAD')
            $set = New-CiRevisionSet -Owner producer -PlanReference abc123 -FinalizationOnly -RunId $RunId `
                -Repository @(@{ Id = 'producer'; Root = $script:producer; Branch = 'main'; Base = $head }) `
                -Verification @('test:Fixture.Version', 'review:cr') -AppArchiveReview $script:archiveReview
            if ($PreflightRefused) { return 'preflight-refused' }
            $result = Write-DirectReviewReport -RepoRoot $script:producer -PlanReference abc123 `
                -ReviewType cr -Stage final -Source $head -Scope @('whole-plan') -ResultOnly `
                -Task @([pscustomobject]@{ Name = 'fixture sign-off'; Status = 'complete' }) `
                -Verdict $(if ($Clean) { 'clean' } else { 'findings' }) `
                -Finding @(if (-not $Clean) { 'The version agreement needs repair.' })
            $script:archiveReview.Observation.State = 'reconciled'
            $script:archiveReview.Observation.Starts += @{
                Id = "review-$RunId"; RunId = $RunId; SourceCommit = $result.Source
                Outcome = if ($Clean) { 'clean' } else { 'actionable-failure' }
            }
            return [pscustomobject]@{ Set = $set; Result = $result }
        }
        function Set-FixtureArchiveRepair {
            Set-Content (Join-Path $script:producer 'version.txt') 'v2'
            $script:repairHead = Commit $script:producer
            $script:archiveReview.VerifyRepair = {
                param($Failed, $Root, $Candidate)
                $Failed['SourceCommit'] -ceq $script:archiveSource -and $Candidate -ceq $script:repairHead -and
                    (Git $Root @('diff', '--name-only', $Failed['SourceCommit'], $Candidate)) -ceq 'version.txt' -and
                    (Get-Content (Join-Path $Root 'version.txt') -Raw).Trim() -ceq 'v2'
            }
        }
        function New-FixtureArchiveHandback {
            @{
                Goal = 'Archive the confirmed version agreement without weakening sign-off.'
                Criteria = 'REQ-1: The producer and consumer agree on the current version.'
                Delivered = 'The producer reports v2.'
                Missing = 'The consumer has not been shown to accept v2.'
                FailingBoundary = 'Consumer version parser'
                Trigger = 'Consumer reads v2'
                Expected = 'Consumer accepts the producer version.'
                Observed = 'Consumer still expects v1.'
                Evidence = @('test:Fixture.ProducerVersion', 'review-retry')
                Tried = @(@{
                    Hypothesis = 'The producer emits a stale version.'
                    Action = 'Fix the producer default.'
                    Result = 'Producer check passed; consumer check still failed.'
                })
            }
        }
        function Test-FinalizationAcceptance($Parameters) {
            # Keep the fixture's Git shorthand out of the acceptance script's command lookup.
            & (Get-Module CiCoordination) {
                param($Script, $BoundParameters)
                & $Script @BoundParameters
            } (Join-Path $script:repo 'scripts\skalary\Test-AppCiWorkerResult.ps1') $Parameters
        }
        function Initialize-RecoveryCloseout {
            Initialize-Fixture -JournalOnly
            $script:slices += @{
                Id = 'second'; StepId = '1.2'; Repo = 'producer'; Dependencies = @('produce')
                WritePath = @('version.txt'); InterfaceOwner = 'producer'
            }
            $set = New-FixtureRevisionSet
            $identity = [pscustomobject][ordered]@{
                Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
                CliSha256 = '1' * 64; NativeRevision = $script:producerBase
                NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
                DockerImageId = ''
            }
            $journal = Open-CiCoordinationJournal $set -RunId history-run -WriterId coordinator -Identity $identity
            $start = Commit $script:producer
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
            Set-Content (Join-Path $script:producer 'version.txt') 'v2'
            $first = Commit $script:producer
            $result = [pscustomobject]@{
                SliceId = 'produce'; Repo = 'producer'; StartCommit = $start
                ResultCommit = $first; IntegrationCommit = $first
            }
            Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $first `
                -EventId first-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Fixture.Version' }) |
                Out-Null
            Commit $script:producer | Out-Null
            Set-Content (Join-Path $script:producer 'version.txt') 'v3'
            $source = Commit $script:producer
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ] 1.2 ', '- [x] 1.2 ')) -NoNewline
            $completion = Commit $script:producer
            $script:closeoutJournal = $journal
            $script:closeoutArgs = @{
                OwnerRoot = $script:producer; PlanReference = 'abc123'; RunId = 'history-run'
                WriterId = 'coordinator'; Identity = $identity; RepositoryRoot = @{ producer = $script:producer }
                SliceId = 'second'; EventId = 'closeout-second'; Reason = 'Owner delivery; worker acceptance refused.'
                SourceCommit = $source; CompletionCommit = $completion
                Reference = @(@{ Kind = 'artifact'; Value = 'assets/decisions.md' })
            }
        }
    }
    It 'test:CiCoordinator.RecoveryCloseout closes history and replays without accepting the completed slice' {
        Initialize-RecoveryCloseout
        $prefix = [IO.File]::ReadAllBytes($script:closeoutJournal.Path)
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId history-run `
            -WriterId coordinator -Identity $script:closeoutArgs.Identity -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*no accepted journal reference*'
        $summary = Close-CiJournalHistory @script:closeoutArgs
        $summary.Status | Should -BeExactly 'closed-history-only'
        @($summary.PSObject.Properties.Name) | Should -Be @('Status', 'RunId', 'EventId')
        $after = [IO.File]::ReadAllBytes($script:closeoutJournal.Path)
        [Convert]::ToBase64String($after[0..($prefix.Length - 1)]) | Should -BeExactly ([Convert]::ToBase64String($prefix))
        $event = @(Read-CiCoordinationJournal $script:closeoutJournal)[-1]
        $event.Kind | Should -BeExactly 'terminal'
        $event.Outcome | Should -BeExactly 'refused'
        $event.SliceId | Should -BeExactly 'second'
        $event.References.Value | Should -Contain $script:closeoutArgs.SourceCommit
        $event.References.Value | Should -Contain $script:closeoutArgs.CompletionCommit
        (Close-CiJournalHistory @script:closeoutArgs).Status | Should -BeExactly 'closed-history-only'
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path)) |
            Should -BeExactly ([Convert]::ToBase64String($after))
        Commit $script:producer | Out-Null
        (Close-CiJournalHistory @script:closeoutArgs).Status | Should -BeExactly 'closed-history-only'
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId history-run `
            -WriterId coordinator -Identity $script:closeoutArgs.Identity -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*no accepted journal reference*'
    }

    It 'test:CiCoordinator.RecoveryCloseoutBoundary refuses wrong identity, references, drift and damaged history without append' {
        Initialize-RecoveryCloseout
        $prefix = [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path))
        $wrong = $script:closeoutArgs.Clone()
        $wrong.WriterId = 'other'
        { Close-CiJournalHistory @wrong } | Should -Throw
        $wrong = $script:closeoutArgs.Clone()
        $wrong.RunId = 'other-run'
        { Close-CiJournalHistory @wrong } | Should -Throw
        $wrong = $script:closeoutArgs.Clone()
        $wrong.Identity = $script:closeoutArgs.Identity | ConvertTo-Json | ConvertFrom-Json
        $wrong.Identity.NativeCompanions = @('other')
        { Close-CiJournalHistory @wrong } | Should -Throw
        $wrong = $script:closeoutArgs.Clone()
        $wrong.SourceCommit = 'a' * 40
        { Close-CiJournalHistory @wrong } | Should -Throw
        $orphan = Git $script:producer @('commit-tree', 'HEAD^{tree}', '-m', 'unrelated')
        $wrong = $script:closeoutArgs.Clone()
        $wrong.SourceCommit = $orphan
        { Close-CiJournalHistory @wrong } | Should -Throw
        $wrong = $script:closeoutArgs.Clone()
        $wrong.Reference = @(@{ Kind = 'artifact'; Value = 'assets/missing.md' })
        { Close-CiJournalHistory @wrong } | Should -Throw
        $criteria = Join-Path (Split-Path $script:plan) 'assets\requirements.md'
        $original = [IO.File]::ReadAllBytes($criteria)
        Add-Content $criteria 'Drift.'
        { Close-CiJournalHistory @script:closeoutArgs } | Should -Throw
        [IO.File]::WriteAllBytes($criteria, $original)
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path)) | Should -BeExactly $prefix
        Close-CiJournalHistory @script:closeoutArgs | Out-Null
        $after = [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path))
        $wrong = $script:closeoutArgs.Clone()
        $wrong.Reason = 'Conflicting replay.'
        { Close-CiJournalHistory @wrong } | Should -Throw
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path)) | Should -BeExactly $after
        Commit $script:producer | Out-Null
        $wrong = $script:closeoutArgs.Clone()
        $wrong.EventId = 'another-closeout'
        { Close-CiJournalHistory @wrong } | Should -Throw '*different terminal refusal*'
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path)) | Should -BeExactly $after
        Set-Content (Join-Path $script:producer 'version.txt') 'drift'
        { Close-CiJournalHistory @script:closeoutArgs } | Should -Throw
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:closeoutJournal.Path)) | Should -BeExactly $after
        [IO.File]::AppendAllText($script:closeoutJournal.Path, '{"broken"')
        { Close-CiJournalHistory @script:closeoutArgs } | Should -Throw '*interrupted tail*'
    }

    It 'test:CoordinationJournal.RecoveryCloseoutArchived leaves archived journal history read-only' {
        $archived = New-ArchivedJournalFixture
        $archiveHash = (Get-FileHash $archived.JournalPath).Hash
        { Close-CiJournalHistory -OwnerRoot $script:producer -PlanReference abc123 -RunId archive-run `
            -WriterId coordinator -Identity $archived.Identity -RepositoryRoot @{ producer = $script:producer } `
            -SliceId produce -EventId archived -Reason 'Refused.' -SourceCommit $archived.ResultCommit `
            -CompletionCommit $archived.ResultCommit } | Should -Throw '*read-only*'
        (Get-FileHash $archived.JournalPath).Hash | Should -Be $archiveHash
    }

    It 'test:CiCoordinator.FinalizationOnlyLifecycle admits new tooling and finalizes without inheriting historical acceptance' {
        Initialize-FinalizationFixture
        Import-Module (Join-Path $script:repo 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
        $set = New-CiRevisionSet @script:finalArgs
        $set.Slices.Count | Should -Be 0
        $set.Accepted.Count | Should -Be 0
        $set.RequiresJournalReconciliation | Should -BeFalse
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity
        $script:reviewedHead = Commit $script:producer
        $script:finalReview = $null
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $script:reviewedHead } -Verify (Verify-Finalization) } |
            Should -Throw '*verification failed*'
        $script:finalReview = Write-DirectReviewReport -RepoRoot $script:producer -PlanReference abc123 `
            -ReviewType cr -Stage final -Source $script:reviewedHead -Scope @('whole-plan') -Verdict clean `
            -Task @([pscustomobject]@{ Name = 'fixture review'; Status = 'complete' }) -Finding @() -ResultOnly
        $verified = Test-CiRevisionSet $set -ExpectedHead @{ producer = $script:reviewedHead } -Verify (Verify-Finalization)
        $verified.Status | Should -Be 'verified'
        $verified.VerifiedSlices.Count | Should -Be 0
        Git $script:producer @('worktree', 'add', '-qb', 'finalizer', $script:producerWorker, $script:reviewedHead) | Out-Null
        & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -RepoRoot $script:producerWorker -Plan abc123 | Out-Null
        $archiveHead = Commit $script:producerWorker
        $acceptance = @{
            IntegrationRoot = $script:producer; WorkerRoot = $script:producerWorker; PlanReference = 'abc123'
            ExpectedStartCommit = $script:reviewedHead; ExpectedCriteriaCommit = $set.CriteriaCommit
            Finalization = $true; ReviewedSourceCommit = $script:reviewedHead; RunId = $set.RunId
            ActiveReviewResult = $script:finalReview; RequestedScope = @('whole-plan')
        }
        $acceptance.ActiveReviewResult = $null
        { Test-FinalizationAcceptance $acceptance } | Should -Throw '*original clean source-bound*'
        $acceptance.ActiveReviewResult = $script:finalReview
        $acceptance.RequestedScope = @('wrong-scope')
        { Test-FinalizationAcceptance $acceptance } | Should -Throw '*original clean source-bound*'
        $acceptance.RequestedScope = @('whole-plan')
        (Test-FinalizationAcceptance $acceptance).Status | Should -Be 'finalized'
        Git $script:producer @('merge', '--ff-only', $archiveHead) | Out-Null
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner `
            -Identity $script:currentIdentity -Resume
        Add-CiJournalEvent $journal -EventId final-review -Kind review -Outcome success `
            -Reason 'Current whole-plan review accepted.' -Reference @(@{ Kind = 'evidence'; Value = 'review:cr' }) | Out-Null
        Add-CiJournalEvent $journal -EventId terminal -Kind terminal -Outcome success -Reason 'Reviewed archive integrated.' `
            -Reference @(@{ Kind = 'commit'; Repo = 'producer'; Value = $script:reviewedHead }) | Out-Null
        $terminalHead = Commit $script:producer
        (Test-CiRevisionSet $set -ExpectedHead @{ producer = $terminalHead } -Verify (Verify-Finalization)).Status |
            Should -Be 'verified'
        $records = @(Read-CiCoordinationJournal $journal)
        $records[0].FinalizationOnly | Should -BeTrue
        $records[0].Identity.HostVersion | Should -Be 'fixture-host'
        $records[0].Repositories[0].Base | Should -Be $script:completedHead
        $records[0].WriterId | Should -Be 'current-owner'
        @($records | Where-Object { $_.PSObject.Properties.Name -contains 'Kind' -and $_.Kind -eq 'terminal' }).Count | Should -Be 1
        $historicalPath = Join-Path (Split-Path -Parent $journal.Path) 'coordination-historical-run.jsonl'
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($historicalPath)) |
            Should -Be ([Convert]::ToBase64String($script:oldJournalBytes))
        Get-Content $historicalPath -Raw | Should -Match '"Outcome":"failure"'
        $set.Accepted.Count | Should -Be 0
    }
    It 'test:CiCoordinator.FinalizationOnlyNativeReview keeps worker-owned review live without a tracked report' {
        foreach ($path in @(
            'plugins\continue-implementation\skills\ci\assets\app-coordinator.md',
            'plugins\autopilot\agents\autopilot.agent.md',
            'plugins\code-review\skills\cr\SKILL.md'
        )) {
            Get-Content (Join-Path $script:repo $path) -Raw |
                Should -Match '(?s)finalization-only\s+native App worker.{0,400}Write-DirectReviewReport -ResultOnly'
        }
        Initialize-FinalizationFixture
        Import-Module (Join-Path $script:repo 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
        $script:finalArgs.Verification = @('test:Fixture.Version')
        $set = New-CiRevisionSet @script:finalArgs
        Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner `
            -Identity $script:currentIdentity | Out-Null
        $source = Commit $script:producer
        Git $script:producer @('worktree', 'add', '-qb', 'finalizer', $script:producerWorker, $source) | Out-Null
        $workerReview = Write-DirectReviewReport -RepoRoot $script:producerWorker -PlanReference abc123 `
            -ReviewType cr -Stage final -Source $source -Scope @('whole-plan') -Verdict clean `
            -Task @([pscustomobject]@{ Name = 'worker fixture review'; Status = 'complete' }) -ResultOnly
        $workerReview.ReportPath | Should -BeNullOrEmpty
        (Test-DirectReviewResult $workerReview -Kind cr -CurrentSource $source -RequestedScope @('whole-plan')) |
            Should -BeTrue
        $workerEvidence = Invoke-DirectEvidence -RepoRoot $script:producerWorker -Marker @('test:Fixture.Version', 'review:cr') `
            -TestResult @{ 'Fixture.Version' = ((Get-Content (Join-Path $script:producerWorker 'version.txt') -Raw).Trim() -ceq 'v1') } `
            -ActiveReviewResult $workerReview -CurrentSource $source -RequestedScope @('whole-plan')
        @($workerEvidence | Where-Object { -not $_.Success }).Count | Should -Be 0
        Git $script:producerWorker @('status', '--porcelain', '--untracked-files=all') | Should -BeNullOrEmpty
        Test-Path (Join-Path $script:producerWorker "docs\implementation-plans\$script:folder\assets\reviews") | Should -BeFalse
        & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -RepoRoot $script:producerWorker -Plan abc123 | Out-Null
        $archiveHead = Commit $script:producerWorker
        $acceptance = Test-FinalizationAcceptance @{
            IntegrationRoot = $script:producer; WorkerRoot = $script:producerWorker; PlanReference = 'abc123'
            ExpectedStartCommit = $source; ExpectedCriteriaCommit = $set.CriteriaCommit
            Finalization = $true; ReviewedSourceCommit = $source; RunId = $set.RunId
        }
        $acceptance.Status | Should -Be 'finalized'
        Git $script:producer @('merge', '--ff-only', $archiveHead) | Out-Null
        (Test-CiRevisionSet $set -ExpectedHead @{ producer = $archiveHead } -Verify {
            param($Revisions, $Checks)
            $evidence = Invoke-DirectEvidence -RepoRoot $Revisions[0].Root -Marker $Checks `
                -TestResult @{ 'Fixture.Version' = ((Get-Content (Join-Path $Revisions[0].Root 'version.txt') -Raw).Trim() -ceq 'v1') }
            -not @($evidence | Where-Object { -not $_.Success }).Count
        }).Status | Should -Be 'verified'
        Test-Path (Join-Path $script:producer "docs\implementation-plans\archived\$script:folder\assets\reviews") | Should -BeFalse
    }
    It 'test:CiCoordinator.BoundedArchiveRetry needs a verified repair and retains the exact live review gate' {
        Initialize-ArchiveRetryFixture
        $script:archiveReview.RetryAwareness = @{
            Reference = 'original-advisory-ack'; AuthorizationRef = 'original-owner-choice'; AdvisoriesUnchanged = $true
        }
        Start-FixtureArchiveReview 'no-review' -PreflightRefused | Should -Be 'preflight-refused'
        $first = Start-FixtureArchiveReview 'initial'
        $first.Result.Verdict | Should -Be 'findings'
        $first.Set.PSObject.Properties.Name | Should -Not -Contain 'InheritedAwarenessRef'
        $script:archiveReview.Observation.Starts += $script:archiveReview.Observation.Starts[0]
        $script:archiveReview.VerifyRepair = { throw 'Unchanged source must not run repair proof.' }
        { Start-FixtureArchiveReview 'same-source' } | Should -Throw '*requires a changed candidate*'

        Set-FixtureArchiveRepair
        $verifyRepair = $script:archiveReview.VerifyRepair
        $script:archiveReview.VerifyRepair = { $false }
        { Start-FixtureArchiveReview 'failed-proof' } | Should -Throw '*verified in-scope repair*'
        $script:archiveReview.VerifyRepair = $verifyRepair
        $retry = Start-FixtureArchiveReview 'retry' -Clean
        $retry.Result.Source | Should -Be $script:repairHead
        $retry.Set.InheritedAwarenessRef | Should -BeExactly 'original-advisory-ack'
        $retry.Set.RunId | Should -BeExactly 'retry'
        $verify = {
            param($Revisions, $Checks)
            $testPassed = (Get-Content (Join-Path $Revisions[0].Root 'version.txt') -Raw).Trim() -ceq 'v2'
            $evidence = Invoke-DirectEvidence -RepoRoot $Revisions[0].Root -Marker $Checks `
                -TestResult @{ 'Fixture.Version' = $testPassed } -ActiveReviewResult $live `
                -CurrentSource $Revisions[0].Commit -RequestedScope @('whole-plan')
            -not @($evidence | Where-Object { -not $_.Success }).Count
        }
        $heads = @{ producer = $script:repairHead }
        $live = $null
        { Test-CiRevisionSet $retry.Set -ExpectedHead $heads -Verify $verify } | Should -Throw '*verification failed*'
        $live = $first.Result
        { Test-CiRevisionSet $retry.Set -ExpectedHead $heads -Verify $verify } | Should -Throw '*verification failed*'
        $live = $retry.Result
        (Test-CiRevisionSet $retry.Set -ExpectedHead $heads -Verify $verify).Status | Should -Be 'verified'
        { Start-FixtureArchiveReview 'not-a-live-review-recovery' } | Should -Throw '*original live evidence*'
    }
    It 'test:CiCoordinator.BoundedArchiveRetry retains the observed failure when the prior review source is unavailable' {
        Initialize-ArchiveRetryFixture
        Start-FixtureArchiveReview 'initial' | Out-Null
        Set-FixtureArchiveRepair
        $unavailable = 'f' * 40
        $script:archiveReview.Observation.Starts[0].SourceCommit = $unavailable
        $script:archiveReview.VerifyRepair = { throw 'A missing prior commit must not run repair proof.' }
        $stop = Get-CiAppArchiveReviewAdmission -RepoRoot $script:producer -Branch main `
            -SourceCommit $script:repairHead -PlanReference abc123 @script:archiveReview
        $stop.Status | Should -Be 'stop'
        $stop.StartsUsed | Should -Be 1
        $stop.LastReviewId | Should -Be 'review-initial'
        $stop.Reason | Should -Match "$unavailable.*unavailable as the exact commit"
        $errorRecord = $null
        try { Start-FixtureArchiveReview 'missing-source' | Out-Null }
        catch { $errorRecord = $_ }
        $errorRecord.Exception.Message | Should -Be "App archive review admission (stop): $($stop.Reason)"
        $errorRecord.Exception.Data['ArchiveReviewAdmission'].StartsUsed | Should -Be 1
        $errorRecord.Exception.Data['ArchiveReviewAdmission'].LastReviewId | Should -Be 'review-initial'
    }
    It 'test:CiCoordinator.BoundedArchiveRetry does not refill exhausted attempts on a new run and base' {
        Initialize-ArchiveRetryFixture
        Start-FixtureArchiveReview 'initial' | Out-Null
        Git $script:producer @('commit', '--allow-empty', '-qm', 'different commit, same tree') | Out-Null
        $script:archiveReview.VerifyRepair = { throw 'An unchanged tree is not a repair.' }
        { Start-FixtureArchiveReview 'moved-base' } | Should -Throw '*requires a changed candidate*'
        Set-FixtureArchiveRepair
        Start-FixtureArchiveReview 'retry' | Out-Null
        Set-Content (Join-Path $script:producer 'version.txt') 'v3'
        $source = Commit $script:producer
        $script:archiveReview.VerifyRepair = { throw 'Exhaustion must precede repair verification.' }
        { Start-FixtureArchiveReview 'new-run' } | Should -Throw '*automatic retry are exhausted*'
        $admission = Get-CiAppArchiveReviewAdmission -RepoRoot $script:producer -Branch main `
            -SourceCommit $source -PlanReference abc123 @script:archiveReview
        $admission.Status | Should -Be 'stop'
        $admission.StartsUsed | Should -Be 2
    }
    It 'test:CiCoordinator.BoundedArchiveRetry refuses active or unknown dispatch and changed authorization' {
        Initialize-ArchiveRetryFixture
        $observations = $script:archiveReview.Observation
        foreach ($state in @('active', 'unknown', 'reconciled')) {
            $observations.State = $state
            { Start-FixtureArchiveReview "consider-$state" } | Should -Throw '*admission (reconcile)*'
        }
        $observations.State = 'not-started'
        $observations.AuthorizationRef = 'unrelated-choice'
        { Start-FixtureArchiveReview 'unbound-observation' } | Should -Throw '*admission (reconcile)*'
        $observations.AuthorizationRef = 'original-owner-choice'
        $script:archiveReview.Authorization.OwnerSessionId = 'other-owner'
        { Start-FixtureArchiveReview 'different-owner' } | Should -Throw '*original local archive authorization*'
        $observations.Starts.Count | Should -Be 0
    }
    It 'test:CiCoordinator.ArchiveExhaustionDecision preserves evidence and leaves non-consent pending' {
        Initialize-ArchiveRetryFixture
        $decisionArgs = @{
            Handback = (New-FixtureArchiveHandback); AuthorizationRef = 'original-owner-choice'
            AfterReviewId = 'review-retry'; StartsUsed = 2
            Proposal = @{ Hypothesis = 'The consumer compares against a fixed default.'; ProofTarget = 'test:Fixture.ConsumerVersion' }
        }
        $pending = Get-CiAppArchiveExhaustionDecision @decisionArgs
        $pending.Status | Should -Be 'pending'
        $pending.Options | Should -Be @('Continue with one targeted attempt', 'Inspect the plan', 'Stop', 'I need more details')
        $pending.Handback.FailingBoundary | Should -Be 'Consumer version parser'
        $pending.Handback.Tried[0].Result | Should -Be 'Producer check passed; consumer check still failed.'
        $pending.Handback.Evidence | Should -Contain 'test:Fixture.ProducerVersion'
        $pending.Handback.Expected | Should -Not -Be $pending.Handback.Observed
        $details = Get-CiAppArchiveExhaustionDecision @decisionArgs -Selection 'I need more details'
        $details.Status | Should -Be 'details'
        $details.Options | Should -Be $pending.Options
        $details.Default | Should -Be $pending.Default
        $details.Extension | Should -BeNullOrEmpty
        $mixed = Get-CiAppArchiveExhaustionDecision @decisionArgs `
            -Selection @('Continue with one targeted attempt', 'I need more details') -OperatorDecisionRef 'choice'
        $mixed.Status | Should -Be 'pending'
        $mixed.Extension | Should -BeNullOrEmpty
        (Get-CiAppArchiveExhaustionDecision @decisionArgs -Selection 'Continue with one targeted attempt').Status |
            Should -Be 'pending'
        $inspect = Get-CiAppArchiveExhaustionDecision @decisionArgs -Selection 'Inspect the plan'
        $inspect.Status | Should -Be 'inspect'
        $inspect.Extension | Should -BeNullOrEmpty
        $stop = Get-CiAppArchiveExhaustionDecision @decisionArgs -Selection 'Stop'
        $stop.Status | Should -Be 'stopped'
        $stop.Extension | Should -BeNullOrEmpty
        Git $script:producer @('rev-parse', 'HEAD') | Should -Be $script:archiveSource
        Git $script:producer @('status', '--porcelain=v1') | Should -BeNullOrEmpty

        $decisionArgs.StartsUsed = 1
        $decisionArgs.Proposal.Hypothesis = ' the producer emits a stale version. '
        $repeat = Get-CiAppArchiveExhaustionDecision @decisionArgs -Selection 'Continue with one targeted attempt' `
            -OperatorDecisionRef 'choice'
        $repeat.Options | Should -Not -Contain 'Continue with one targeted attempt'
        $repeat.Extension | Should -BeNullOrEmpty
        $decisionArgs.Proposal.Hypothesis = 'The consumer compares against a fixed default.'
        $decisionArgs.Handback.Evidence = @()
        (Get-CiAppArchiveExhaustionDecision @decisionArgs).Options | Should -Not -Contain 'Continue with one targeted attempt'
    }
    It 'test:CiCoordinator.ArchiveExhaustionDecision admits only the targeted additional start after verified repair' {
        Initialize-ArchiveRetryFixture
        Start-FixtureArchiveReview 'initial' | Out-Null
        Set-FixtureArchiveRepair
        Start-FixtureArchiveReview 'retry' | Out-Null
        $admission = Get-CiAppArchiveReviewAdmission -RepoRoot $script:producer -Branch main `
            -SourceCommit $script:repairHead -PlanReference abc123 @script:archiveReview
        $admission.Status | Should -Be 'stop'
        $decision = Get-CiAppArchiveExhaustionDecision -Handback (New-FixtureArchiveHandback) `
            -AuthorizationRef 'original-owner-choice' -AfterReviewId $admission.LastReviewId -StartsUsed $admission.StartsUsed `
            -Proposal @{ Hypothesis = 'The consumer compares against a fixed default.'; ProofTarget = 'test:Fixture.ConsumerVersion' } `
            -Selection 'Continue with one targeted attempt' -OperatorDecisionRef 'actual-choice-for-the-consumer-test'
        $decision.Status | Should -Be 'continue'
        $script:archiveReview.Extension = $decision.Extension
        $script:archiveReview.VerifyRepair = {
            param($Failed, $Root, $Candidate, $Extension)
            if ($Failed['Id'] -cne 'review-retry' -or $Extension['Hypothesis'] -cne 'The consumer compares against a fixed default.') {
                return $false
            }
            $proof = Invoke-DirectEvidence -RepoRoot $Root -Marker $Extension['ProofTarget'] -CurrentSource $Candidate `
                -TestResult @{
                    'Fixture.ProducerVersion' = $true
                    'Fixture.ConsumerVersion' = ((Get-Content (Join-Path $Root 'version.txt') -Raw).Trim() -ceq 'v3')
                }
            return $proof.Success
        }
        { Start-FixtureArchiveReview 'unchanged' } | Should -Throw '*requires a changed candidate*'
        Set-Content (Join-Path $script:producer 'version.txt') 'unrelated'
        Commit $script:producer | Out-Null
        { Start-FixtureArchiveReview 'wrong-proof' } | Should -Throw '*verified in-scope repair*'
        Set-Content (Join-Path $script:producer 'version.txt') 'v3'
        Commit $script:producer | Out-Null
        Start-FixtureArchiveReview 'one-authorized-extra' -PreflightRefused | Should -Be 'preflight-refused'
        (Start-FixtureArchiveReview 'permitted-start').Result.Verdict | Should -Be 'findings'
        Set-Content (Join-Path $script:producer 'version.txt') 'v4'
        Commit $script:producer | Out-Null
        $script:archiveReview.VerifyRepair = { throw 'A consumed extension must not run proof.' }
        { Start-FixtureArchiveReview 'replay-with-new-base' } | Should -Throw '*already used*'
        $script:archiveReview.Remove('Extension')
        { Start-FixtureArchiveReview 'no-refill' } | Should -Throw '*automatic retry are exhausted*'
        $script:archiveReview.Observation.Starts.Count | Should -Be 3
    }
    It 'test:CiCoordinator.ArchiveContractProof replays the shared extension through both readers and carries the same proof to sign-off' {
        Initialize-ArchiveRetryFixture
        Start-FixtureArchiveReview 'initial' | Out-Null
        Set-FixtureArchiveRepair
        Start-FixtureArchiveReview 'retry' | Out-Null
        $decision = Get-CiAppArchiveExhaustionDecision -Handback (New-FixtureArchiveHandback) `
            -AuthorizationRef 'original-owner-choice' -AfterReviewId 'review-retry' -StartsUsed 2 `
            -Proposal @{ Hypothesis = 'The consumer compares against a fixed default.'; ProofTarget = 'test:Fixture.ConsumerVersion' } `
            -Selection 'Continue with one targeted attempt' -OperatorDecisionRef 'actual-choice-for-the-consumer-test'
        $decision.Status | Should -Be 'continue'

        Set-Content (Join-Path $script:producer 'version.txt') 'v3'
        $candidate = Commit $script:producer
        $script:archiveReview.Extension = $decision.Extension
        $script:archiveReview.VerifyRepair = {
            param($Failed, $Root, $Candidate, $Extension)
            $proof = Invoke-DirectEvidence -RepoRoot $Root -Marker $Extension['ProofTarget'] -CurrentSource $Candidate `
                -TestResult @{ 'Fixture.ConsumerVersion' = ((Get-Content (Join-Path $Root 'version.txt') -Raw).Trim() -ceq 'v3') }
            $Failed['Id'] -ceq 'review-retry' -and $proof.Success
        }
        $dispatchArgs = @{
            RepoRoot = $script:producer; Branch = 'main'; SourceCommit = $candidate; PlanReference = 'abc123'
        }
        $declarationArgs = @{
            Owner = 'producer'; PlanReference = 'abc123'; FinalizationOnly = $true; RunId = 'targeted'
            Repository = @(@{ Id = 'producer'; Root = $script:producer; Branch = 'main'; Base = $candidate })
            Verification = @('test:Fixture.ArchiveExtensionReplay', 'review:cr')
        }
        $script:archiveReview.RetryAwareness = @{
            Reference = 'original-advisory-ack'; AuthorizationRef = 'original-owner-choice'; AdvisoriesUnchanged = $true
        }
        $dispatch = Get-CiAppArchiveReviewAdmission @dispatchArgs @script:archiveReview
        $signoff = New-CiRevisionSet @declarationArgs -AppArchiveReview $script:archiveReview
        $dispatch.InheritedAwarenessRef | Should -BeExactly 'original-advisory-ack'
        $signoff.InheritedAwarenessRef | Should -BeExactly $dispatch.InheritedAwarenessRef

        $script:archiveReview.RetryAwareness.AdvisoriesUnchanged = $false
        $fresh = Get-CiAppArchiveReviewAdmission @dispatchArgs @script:archiveReview
        $fresh.Status | Should -Be 'ready'
        $fresh.InheritedAwarenessRef | Should -BeNullOrEmpty
        $script:archiveReview.RetryAwareness.AdvisoriesUnchanged = $true
        $script:archiveReview.RetryAwareness.AuthorizationRef = 'other-effort'
        (New-CiRevisionSet @declarationArgs -AppArchiveReview $script:archiveReview).PSObject.Properties.Name |
            Should -Not -Contain 'InheritedAwarenessRef'

        $broken = $script:archiveReview.Clone()
        $broken.Extension = $decision.Extension.Clone()
        $broken.Extension.Remove('ProofTarget')
        $broken.VerifyRepair = { throw 'A partial extension must not run repair proof.' }
        $refusal = Get-CiAppArchiveReviewAdmission @dispatchArgs @broken
        $declarationRefused = try {
            New-CiRevisionSet @declarationArgs -AppArchiveReview $broken | Out-Null
            $false
        }
        catch {
            if ($_.Exception.Message -notlike '*targeted archive extension is missing*') { throw }
            $true
        }
        $replayed = $dispatch.Status -ceq 'ready' -and $refusal.Status -ceq 'stop' -and
            $refusal.Reason -like '*targeted archive extension is missing*' -and $declarationRefused
        $liveReview = Write-DirectReviewReport -RepoRoot $script:producer -PlanReference abc123 `
            -ReviewType cr -Stage final -Source $candidate -Scope @('whole-plan') -ResultOnly -Verdict clean `
            -Task @([pscustomobject]@{ Name = 'fixture sign-off'; Status = 'complete' })
        $verify = {
            param($Revisions, $Checks)
            $evidence = Invoke-DirectEvidence -RepoRoot $Revisions[0].Root -Marker $Checks `
                -CurrentSource $Revisions[0].Commit -TestResult $testResult -ActiveReviewResult $liveReview `
                -RequestedScope @('whole-plan')
            -not @($evidence | Where-Object { -not $_.Success }).Count
        }
        $expected = @{ producer = $candidate }
        $testResult = @{}
        { Test-CiRevisionSet $signoff -ExpectedHead $expected -Verify $verify } | Should -Throw '*verification failed*'
        $testResult['Fixture.ArchiveExtensionReplay'] = $replayed
        (Test-CiRevisionSet $signoff -ExpectedHead $expected -Verify $verify).Status | Should -Be 'verified'
    }
    It 'test:CiCoordinator.ArchiveContractProof rejects non-scalar or coerced extension bindings in both readers before proof' {
        Initialize-ArchiveRetryFixture
        Start-FixtureArchiveReview 'initial' | Out-Null
        Set-FixtureArchiveRepair
        $script:archiveReview.VerifyRepair = { throw 'Invalid extension binding must not reach the repair callback.' }
        $extension = @{
            AuthorizationRef = 'original-owner-choice'; StartsUsed = 1; AfterReviewId = 'review-initial'
            DecisionRef = 'operator-choice'; Hypothesis = 'Consumer parser regression'; ProofTarget = 'test:Fixture.ConsumerVersion'
        }
        $malformed = @(
            @{ StartsUsed = @(1, 1) }
            @{ StartsUsed = '1' }
            @{ StartsUsed = $true }
            @{ AfterReviewId = @('review-initial') }
            @{ AfterReviewId = 0 }
        )
        foreach ($change in $malformed) {
            $script:archiveReview.Extension = $extension + @{}
            foreach ($key in $change.Keys) { $script:archiveReview.Extension[$key] = $change[$key] }
            $stop = Get-CiAppArchiveReviewAdmission -RepoRoot $script:producer -Branch main `
                -SourceCommit $script:repairHead -PlanReference abc123 @script:archiveReview
            $stop.Status | Should -Be 'stop'
            $stop.Reason | Should -Match 'targeted archive extension is missing'
            { Start-FixtureArchiveReview 'invalid-binding' } | Should -Throw '*targeted archive extension is missing*'
        }
    }
    It 'test:CiCoordinator.FinalizationOnlyAdmission refuses incomplete, unconfirmed, empty and archived plans' {
        Initialize-Fixture -JournalOnly
        $admission = @{
            Owner = 'producer'; PlanReference = 'abc123'; Repository = $script:repositories
            Verification = @('test:Fixture.Version'); FinalizationOnly = $true; RunId = 'finish'
        }
        { New-CiRevisionSet @admission } | Should -Throw '*complete, confirmed, unarchived*'
        Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
        $admission.Repository[0].Base = Commit $script:producer
        $completed = Get-Content $script:plan -Raw
        Set-Content $script:plan ($completed -replace '(?m)^- \[x\].*\r?\n?', '') -NoNewline
        $admission.Repository[0].Base = Commit $script:producer
        { New-CiRevisionSet @admission } | Should -Throw '*complete, confirmed, unarchived*'
        Set-Content $script:plan $completed -NoNewline
        Commit $script:producer | Out-Null
        & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -RepoRoot $script:producer -Plan abc123 | Out-Null
        $admission.Repository[0].Base = Commit $script:producer
        { New-CiRevisionSet @admission } | Should -Throw '*complete, confirmed, unarchived*'
        $archivedPlan = Join-Path $script:producer "docs\implementation-plans\archived\$script:folder\plan.md"
        Set-Content $archivedPlan ($completed -replace '<!-- planning-confirmed: [^>]+ -->', '<!-- planning-confirmed: pending -->') -NoNewline
        $admission.Repository[0].Base = Commit $script:producer
        { New-CiRevisionSet @admission } | Should -Throw '*no valid planning-confirmed*'
    }
    It 'test:CiCoordinator.FinalizationOnlyGuards cannot dispatch, credit slices, select prerequisites or resume history' {
        Initialize-FinalizationFixture
        $set = New-CiRevisionSet @script:finalArgs
        { New-CiRevisionSet @script:finalArgs -Slice $script:slices } | Should -Throw
        { New-CiRevisionSet @script:finalArgs -Resume } | Should -Throw
        { New-FixtureRevisionSet } | Should -Throw '*HEAD moved*'
        $script:repositories[0].Base = $script:completedHead
        { New-FixtureRevisionSet } | Should -Throw '*unfinished AI step*'
        { New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice @() -Verification check } | Should -Throw
        $legacy = New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice $script:slices -Verification check -Resume
        { Test-CiRevisionSet $legacy -ExpectedHead @{ producer = $script:completedHead } -Verify { $true } } |
            Should -Throw '*Reconcile*'
        { Get-CiReadySlice $set } | Should -Throw '*does not authorize implementation*'
        { Test-CiSliceResult $set -SliceId produce -WorkerRoot $script:producer -ExpectedIntegrationCommit $script:completedHead } |
            Should -Throw '*does not authorize implementation*'
        { Add-CiAcceptedSlice $set -Result @{} -IntegrationCommit $script:completedHead } |
            Should -Throw '*does not authorize implementation*'
        { Complete-CiForeignStep $set -StepId '1.3' -ExpectedHead @{} -Verify { $true } } |
            Should -Throw '*does not authorize implementation*'
        { Get-CiReviewLayerRequest $set -LayerId layer -Head $script:completedHead -Verify { $true } -Approach fixture -WorkItemId fixture } |
            Should -Throw '*does not authorize implementation*'
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $script:completedHead } -RequiredSlice produce -Verify { $true } } |
            Should -Throw '*no slice selection*'
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity
        foreach ($kind in 'dispatch', 'integrate', 'checkpoint') {
            { Add-CiJournalEvent $journal -EventId forbidden -Kind $kind -Outcome started -Reason forbidden } |
                Should -Throw '*does not authorize implementation*'
        }
        Commit $script:producer | Out-Null
        { Restore-CiJournalAcceptance $journal } | Should -Throw '*no accepted slices*'
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId finalization-run `
            -WriterId current-owner -Identity $script:currentIdentity -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*cannot resume from journal history*'
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:oldJournal.Path)) |
            Should -Be ([Convert]::ToBase64String($script:oldJournalBytes))
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId historical-run `
            -WriterId historical-owner -Identity $script:currentIdentity -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*Completed plan step has no accepted journal reference*'
        $records = @(Read-CiCoordinationJournal $script:oldJournal)
        $records[0].Identity.HostVersion | Should -Be 'historical-host'
        $records[1].Outcome | Should -Be 'failure'
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($script:oldJournal.Path)) |
            Should -Be ([Convert]::ToBase64String($script:oldJournalBytes))
    }
    It 'test:CiCoordinator.FinalizationOnlyBinding refuses wrong owners, moved admission and runtime or writer substitution' {
        Initialize-FinalizationFixture
        $wrong = $script:finalArgs.Clone()
        $wrong.Owner = 'other'
        { New-CiRevisionSet @wrong } | Should -Throw '*one declared criteria owner*'
        $wrong.Owner = 'producer'
        $wrong.Repository = @($script:finalArgs.Repository[0], $script:finalArgs.Repository[0])
        { New-CiRevisionSet @wrong } | Should -Throw '*one criteria-owner*'
        $wrong = $script:finalArgs.Clone()
        $wrong.RunId = 'historical-run'
        { New-CiRevisionSet @wrong } | Should -Throw '*new run ID*'
        $set = New-CiRevisionSet @script:finalArgs
        { Open-CiCoordinationJournal $set -RunId wrong-run -WriterId current-owner -Identity $script:currentIdentity } |
            Should -Throw '*requires its new run*'
        Set-Content (Join-Path $script:producer 'uncommitted.txt') 'dirty'
        { Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity } |
            Should -Throw '*source moved or is not clean*'
        Remove-Item -LiteralPath (Join-Path $script:producer 'uncommitted.txt')
        Git $script:producer @('commit', '--allow-empty', '-qm', 'moved') | Out-Null
        { New-CiRevisionSet @script:finalArgs } | Should -Throw '*HEAD moved*'
        { Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity } |
            Should -Throw '*source moved or is not clean*'
        $script:finalArgs.Repository[0].Base = Git $script:producer @('rev-parse', 'HEAD')
        $set = New-CiRevisionSet @script:finalArgs
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity
        Commit $script:producer | Out-Null
        $changed = $script:currentIdentity | ConvertTo-Json | ConvertFrom-Json
        $changed.HostVersion = 'changed'
        $changed.CliVersion = 'changed'
        $changed.NativeRevision = 'f' * 40
        $changed.CliSha256 = 'f' * 64
        $changed.NativePayloadSha256 = 'f' * 64
        $resumed = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $changed -Resume
        $resumed.Header.Identity.HostVersion | Should -Be 'fixture-host'
        $changed.NativeCompanions = @('other-plugin')
        { Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $changed -Resume } |
            Should -Throw '*identity*'
        { Open-CiCoordinationJournal $set -RunId finalization-run -WriterId different-owner -Identity $script:currentIdentity -Resume } |
            Should -Throw '*writer*'
        @(Read-CiCoordinationJournal $journal).Count | Should -Be 2
    }
    It 'test:CiCoordinator.FinalizationOnlyEvidence refuses failed, missing and stale evidence and source changes even when restored' {
        Initialize-FinalizationFixture
        $set = New-CiRevisionSet @script:finalArgs
        $head = $script:completedHead
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $head } -Verify { $false } } |
            Should -Throw '*verification failed*'
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $head } -Verify {} } |
            Should -Throw '*no verdict*'
        { Test-CiRevisionSet $set -ExpectedHead @{ other = $head } -Verify { $true } } |
            Should -Throw '*exact declared repository set*'
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $script:producerBase } -Verify { $true } } |
            Should -Throw '*HEAD moved*'
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $head } -Verify {
            Git $script:producer @('commit', '--allow-empty', '-qm', 'moved during check') | Out-Null
            $true
        } } | Should -Throw '*HEAD moved*'
        $version = Join-Path $script:producer 'version.txt'
        Set-Content $version 'v2'
        Commit $script:producer | Out-Null
        Set-Content $version 'v1'
        $head = Commit $script:producer
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $head } -Verify { throw 'must not run' } } |
            Should -Throw '*outside new-run journal/usage*'
    }
    It 'test:CiCoordinator.FinalizationOnlyHistory preserves readable historical failure without conferring authority' {
        Initialize-FinalizationFixture
        $set = New-CiRevisionSet @script:finalArgs
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId current-owner -Identity $script:currentIdentity
        Add-CiJournalEvent $journal -EventId stopped -Kind terminal -Outcome failure -Reason 'Live review unavailable.' | Out-Null
        Commit $script:producer | Out-Null
        $context = & (Get-Module CiCoordination) {
            param($Reader, $Root)
            & $Reader -Consumer fixture -TrustedConsumer @{ fixture = $Root }
        } (Join-Path $script:repo 'scripts\skalary\Get-RecentRunAdvice.ps1') $script:producer
        $context.ReadableRuns | Should -Be 2
        $context.Authority | Should -Be 'historical-context-only'
        @($context.Coverage | Where-Object RunId -EQ 'finalization-run')[0].RecordedOutcome | Should -Be 'failure'
        @($context.Coverage | Where-Object RunId -EQ 'historical-run')[0].RecordedOutcome | Should -Be 'failure'
        Add-Content $script:oldJournal.Path 'tampered historical record'
        $head = Commit $script:producer
        { Test-CiRevisionSet $set -ExpectedHead @{ producer = $head } -Verify { throw 'must not run' } } |
            Should -Throw '*outside new-run journal/usage*'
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
    It 'test:ModelHarnessBenchmark.ModelRouting persists the admitted model and requires the same selection on journal open and resume' {
        foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
            Initialize-Fixture -JournalOnly
            $set = New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
                -Slice $script:slices -Verification 'version agreement' -BenchmarkModel $model
            $identity = [pscustomobject][ordered]@{
                Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
                CliSha256 = '1' * 64; NativeRevision = $script:producerBase
                NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
                DockerImageId = ''
            }
            { Open-CiCoordinationJournal $set -RunId benchmark -WriterId coordinator -Identity $identity } |
                Should -Throw '*context is missing or contradicts*'
            $journal = Open-CiCoordinationJournal $set -RunId benchmark -WriterId coordinator -Identity $identity `
                -ExpectedBenchmarkModel $model
            $journal.Header.BenchmarkModel | Should -BeExactly $model
            (ConvertTo-Json $journal.Header.Identity -Compress) | Should -BeExactly (ConvertTo-Json $identity -Compress)
            Commit $script:producer | Out-Null
            $resume = @{
                OwnerRoot = $script:producer; PlanReference = 'abc123'; RunId = 'benchmark'
                WriterId = 'coordinator'; Identity = $identity; RepositoryRoot = @{ producer = $script:producer }
            }
            { Resume-CiCoordinationJournal @resume } | Should -Throw '*context is missing or contradicts*'
            $other = if ($model -ceq 'gpt-6.1-sol') { 'gpt-6.2-sol' } else { 'gpt-6.1-sol' }
            { Resume-CiCoordinationJournal @resume -ExpectedBenchmarkModel $other } |
                Should -Throw '*context is missing or contradicts*'
            $resumed = Resume-CiCoordinationJournal @resume -ExpectedBenchmarkModel $model
            $resumed.RevisionSet.BenchmarkModel | Should -BeExactly $model
            $resumed.Header.BenchmarkModel | Should -BeExactly $model
            $captured = Get-CiModelRequest -Request @{ model = 'auto'; auto_tier = 'hydrafusion' } `
                -RunContext $resumed.RevisionSet -ExpectedBenchmarkModel $model
            $captured.model | Should -BeExactly $model
            $captured.Contains('auto_tier') | Should -BeFalse

            $set.PSObject.Properties.Remove('BenchmarkModel')
            { Open-CiCoordinationJournal $set -RunId benchmark -WriterId coordinator -Identity $identity `
                    -ExpectedBenchmarkModel $model -Resume } | Should -Throw '*context is missing or contradicts*'
            { Open-CiCoordinationJournal $set -RunId benchmark -WriterId coordinator -Identity $identity -Resume } |
                Should -Throw '*declared revision set changed*'
        }
    }

    It 'test:ModelHarnessBenchmark.ModelRouting retains the same explicit model for an admitted finalization worker' {
        Initialize-FinalizationFixture
        $set = New-CiRevisionSet @script:finalArgs -BenchmarkModel 'gpt-6.2-sol'
        $journal = Open-CiCoordinationJournal $set -RunId finalization-run -WriterId coordinator `
            -Identity $script:currentIdentity -ExpectedBenchmarkModel 'gpt-6.2-sol'
        $journal.Header.BenchmarkModel | Should -BeExactly 'gpt-6.2-sol'
        $journal.Header.FinalizationOnly | Should -BeTrue
        $request = Get-CiModelRequest -Request @{ model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high' } `
            -RunContext $set -ExpectedBenchmarkModel 'gpt-6.2-sol'
        $request.model | Should -BeExactly 'gpt-6.2-sol'
        $request.reasoning_effort | Should -BeExactly 'high'
        $request.Contains('auto_tier') | Should -BeFalse
    }

    It 'test:ModelHarnessBenchmark.Admission keeps descriptive candidate observations separate from installed runtime across resume' {
        Initialize-Fixture -JournalOnly
        $candidate = [ordered]@{
            Revision = 'a' * 40
            Companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
            ProjectPaths = @(
                '.github/skills/ci/SKILL.md',
                '.github/skills/ci/scripts/CiCoordination.psm1',
                '.github/agents/autopilot.agent.md',
                '.github/agents/cr.agent.md'
            )
        }
        $set = New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
            -Slice $script:slices -Verification 'version agreement' -BenchmarkModel 'gpt-6.2-sol' `
            -BenchmarkCandidate $candidate
        $identity = [pscustomobject][ordered]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        { Open-CiCoordinationJournal $set -RunId descriptive -WriterId coordinator -Identity $identity `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*candidate context is missing or contradicts*'
        $journal = Open-CiCoordinationJournal $set -RunId descriptive -WriterId coordinator -Identity $identity `
            -ExpectedBenchmarkModel 'gpt-6.2-sol' -ExpectedBenchmarkCandidate $candidate
        ($journal.Header.BenchmarkCandidate | ConvertTo-Json -Compress) |
            Should -BeExactly ((Get-CiBenchmarkCandidate @{ BenchmarkModel = 'gpt-6.2-sol'; BenchmarkCandidate = $candidate }) |
                ConvertTo-Json -Compress)
        $journal.Header.Identity.NativeRevision | Should -BeExactly $script:producerBase
        $journal.Header.Identity.NativeRevision | Should -Not -Be $candidate.Revision
        $journal.Header.Identity.PSObject.Properties.Name | Should -Not -Contain 'BenchmarkCandidate'
        Commit $script:producer | Out-Null
        $resume = @{
            OwnerRoot = $script:producer; PlanReference = 'abc123'; RunId = 'descriptive'
            WriterId = 'coordinator'; Identity = $identity; RepositoryRoot = @{ producer = $script:producer }
        }
        { Resume-CiCoordinationJournal @resume -ExpectedBenchmarkModel 'gpt-6.2-sol' } |
            Should -Throw '*candidate context is missing or contradicts*'
        $changed = @{
            Revision = $candidate.Revision
            Companions = @($candidate.Companions)
            ProjectPaths = @($candidate.ProjectPaths | Select-Object -SkipLast 1)
        }
        { Resume-CiCoordinationJournal @resume -ExpectedBenchmarkModel 'gpt-6.2-sol' `
                -ExpectedBenchmarkCandidate $changed } |
            Should -Throw '*candidate context is missing or contradicts*'
        $resumed = Resume-CiCoordinationJournal @resume -ExpectedBenchmarkModel 'gpt-6.2-sol' `
            -ExpectedBenchmarkCandidate $candidate
        $resumed.RevisionSet.BenchmarkCandidate.Revision | Should -BeExactly $candidate.Revision
        $request = Get-CiModelRequest -Request @{ model = 'auto'; auto_tier = 'hydrafusion'; agent = 'code-review:cr' } `
            -RunContext $resumed.RevisionSet -ExpectedBenchmarkModel 'gpt-6.2-sol' `
            -ExpectedBenchmarkCandidate $candidate
        $request.agent | Should -BeExactly 'cr'
        $request.model | Should -BeExactly 'gpt-6.2-sol'
    }

    It 'test:ModelHarnessBenchmark.ModelRouting keeps ordinary admission and journal headers free of benchmark fields' {
        Initialize-Fixture -JournalOnly
        $set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        $journal = Open-CiCoordinationJournal $set -RunId ordinary -WriterId coordinator -Identity $identity
        $set.PSObject.Properties.Name | Should -Not -Contain 'BenchmarkModel'
        $journal.Header.PSObject.Properties.Name | Should -Not -Contain 'BenchmarkModel'
        Commit $script:producer | Out-Null
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId ordinary `
                -WriterId coordinator -Identity $identity -RepositoryRoot @{ producer = $script:producer } `
                -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*context is missing or contradicts*'
        foreach ($invalid in @('', 'auto', 'GPT-6.2-SOL')) {
            { New-CiRevisionSet -Owner producer -PlanReference abc123 -Repository $script:repositories `
                    -Slice $script:slices -Verification 'version agreement' -BenchmarkModel $invalid } |
                Should -Throw
        }
    }

    It 'test:CoordinationJournal.HistoryValidation checks accepted history without restoring execution state' {
        Initialize-Fixture -JournalOnly
        $script:slices += @{
            Id = 'second'; StepId = '1.2'; Repo = 'producer'; Dependencies = @('produce')
            WritePath = @('version.txt'); InterfaceOwner = 'producer'
        }
        $set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        $journal = Open-CiCoordinationJournal $set -RunId history-run -WriterId coordinator -Identity $identity
        $start = Commit $script:producer
        Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        Set-Content (Join-Path $script:producer 'version.txt') 'v2'
        $resultCommit = Commit $script:producer
        $result = [pscustomobject]@{
            SliceId = 'produce'; Repo = 'producer'; StartCommit = $start
            ResultCommit = $resultCommit; IntegrationCommit = $resultCommit
        }
        Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $resultCommit `
            -EventId first-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Fixture.Version' }) |
            Out-Null
        Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace('- [ ] 1.2 ', '- [x] 1.2 ')) -NoNewline
        Commit $script:producer | Out-Null
        { Restore-CiJournalAcceptance $journal } | Should -Throw '*no accepted journal reference*'
        Add-CiJournalEvent $journal -EventId history-only -Kind terminal -Outcome refused `
            -Reason 'History-only fixture.' | Out-Null
        $set.Accepted = @()
        $records = @(Read-CiCoordinationJournal $journal)
        $validated = @(& (Get-Module CoordinationJournal) {
            param($Journal, $Records)
            Get-CiValidatedJournalIntegrations -Journal $Journal -Records $Records
        } $journal $records)
        $validated.Count | Should -Be 1
        $validated[0].SliceId | Should -BeExactly 'produce'
        $set.Accepted.Count | Should -Be 0
        $set.RequiresJournalReconciliation | Should -BeTrue
    }

    It 'test:AppCi.CheckpointRecovery reconstructs checkpoint and continuation references from the existing owner records' {
        Initialize-Fixture -JournalOnly -SingleStep
        Git $script:producer @('worktree', 'add', '-qb', 'worker', $script:producerWorker, $script:producerBase) | Out-Null
        $set = New-FixtureRevisionSet
        $identity = [pscustomobject]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        $decisionPath = Join-Path (Split-Path $script:plan) 'assets\unattended-decissions.md'
        $digest = (Get-FileHash (Join-Path $script:producerWorker 'version.txt')).Hash.ToLowerInvariant()
        $journal = Open-CiCoordinationJournal $set -RunId checkpoint-run -WriterId coordinator -Identity $identity
        Add-CiJournalEvent $journal -EventId worker-dispatch -Kind dispatch -Outcome started `
            -SliceId produce -Reason 'Worker assigned.' -Reference @(
                @{ Kind = 'session'; Value = 'worker-1' }
                @{ Kind = 'commit'; Repo = 'producer'; Value = $script:producerBase }
            ) | Out-Null
        @(Read-CiCoordinationJournal $journal).Count | Should -Be 2
        Set-Content $decisionPath "Synthetic proof-ack: worker-1, produce, criteria $($script:producerBase), source $($script:producerBase), version.txt sha256:$digest, correction unused."
        $references = @(
            @{ Kind = 'session'; Value = 'worker-1' }
            @{ Kind = 'commit'; Repo = 'producer'; Value = $script:producerBase }
            @{ Kind = 'decision'; Value = 'assets/unattended-decissions.md' }
        )
        Add-CiJournalEvent $journal -EventId proof-ack -Kind verification -Outcome success `
            -SliceId produce -Reason 'Checkpoint proof acknowledged.' -Reference $references | Out-Null
        Commit $script:producer | Out-Null
        $firstResume = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId checkpoint-run -WriterId coordinator -Identity $identity -RepositoryRoot @{ producer = $script:producer }
        $before = @(Read-CiCoordinationJournal $firstResume)
        $ack = @($before | Select-Object -Skip 1 | Where-Object EventId -EQ 'proof-ack')[0]
        $ack.References.Kind | Should -Be @('session', 'commit', 'decision')
        @($ack.References | Where-Object { -not $_.Available }).Count | Should -Be 0
        $before[0].CriteriaCommit | Should -Be $script:producerBase
        $ack.SliceId | Should -Be 'produce'
        $ack.Outcome | Should -Be 'success'
        $ack.References[0].Value | Should -Be 'worker-1'
        $ack.References[1].Value | Should -Be $script:producerBase
        (Get-Content $decisionPath -Raw) | Should -Match 'proof-ack:.*correction unused'
        @(($before | Select-Object -Skip 1) | Where-Object Reason -EQ 'Continuation intent.').Count | Should -Be 0
        (Git $script:producerWorker @('rev-parse', 'HEAD')) | Should -Be $ack.References[1].Value
        (Get-FileHash (Join-Path $script:producerWorker 'version.txt')).Hash.ToLowerInvariant() | Should -Be $digest

        Add-Content $decisionPath 'correction-intent: proof-ack, correction used.'
        Add-CiJournalEvent $firstResume -EventId correction-intent -Kind decision -Outcome started `
            -SliceId produce -Reason 'Correction intent.' -Reference $references | Out-Null
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'verified blocker narrowing'
        Git $script:producerWorker @('add', '--', 'version.txt') | Out-Null
        Git $script:producerWorker @('commit', '-qm', 'Verified correction proof') | Out-Null
        $correctedHead = Git $script:producerWorker @('rev-parse', 'HEAD')
        $correctedDigest = (Get-FileHash (Join-Path $script:producerWorker 'version.txt')).Hash.ToLowerInvariant()
        $correctedReferences = @(
            @{ Kind = 'session'; Value = 'worker-1' }
            @{ Kind = 'commit'; Repo = 'producer'; Value = $correctedHead }
            @{ Kind = 'decision'; Value = 'assets/unattended-decissions.md' }
        )
        Add-Content $decisionPath "proof-ack-2: worker-1, produce, criteria $($script:producerBase), source $correctedHead, version.txt sha256:$correctedDigest, correction used."
        Add-CiJournalEvent $firstResume -EventId proof-ack-2 -Kind verification -Outcome success `
            -SliceId produce -Reason 'Corrected checkpoint proof acknowledged.' -Reference $correctedReferences | Out-Null
        Add-Content $decisionPath 'continuation-intent: proof-ack-2, outcome unknown.'
        Add-CiJournalEvent $firstResume -EventId continuation-intent -Kind decision -Outcome started `
            -SliceId produce -Reason 'Continuation intent.' -Reference $correctedReferences | Out-Null
        Commit $script:producer | Out-Null
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId checkpoint-run -WriterId coordinator -Identity $identity -RepositoryRoot @{ producer = $script:producer }
        $records = @(Read-CiCoordinationJournal $resumed)
        $attempt = @($records | Select-Object -Skip 1 | Where-Object EventId -EQ 'continuation-intent')[0]
        $attempt.Outcome | Should -Be started
        $attempt.References[0].Value | Should -Be 'worker-1'
        $attempt.References[1].Value | Should -Be $correctedHead
        $attempt.References[2].Available | Should -BeTrue
        $ownerRecord = Get-Content $decisionPath -Raw
        $ownerRecord | Should -Match ([regex]::Escape("version.txt sha256:$digest"))
        $ownerRecord | Should -Match 'correction-intent: proof-ack, correction used'
        $ownerRecord | Should -Match 'proof-ack-2:.*correction used'
        $ownerRecord | Should -Match 'continuation-intent: proof-ack-2, outcome unknown'
        (Git $script:producerWorker @('rev-parse', 'HEAD')) | Should -Be $correctedHead
        (Get-FileHash (Join-Path $script:producerWorker 'version.txt')).Hash.ToLowerInvariant() | Should -Be $correctedDigest
        @(($records | Select-Object -Skip 1) | Where-Object {
            $_.Kind -eq 'decision' -and $_.Outcome -eq 'success' -and $_.Reason -eq 'Continuation effect observed.'
        }).Count | Should -Be 0
        $attempt.References[0].Value | Should -Not -Be 'worker-2'
        Set-Content (Join-Path $script:producerWorker 'version.txt') 'changed proof'
        (Get-FileHash (Join-Path $script:producerWorker 'version.txt')).Hash.ToLowerInvariant() | Should -Not -Be $correctedDigest
        Add-CiJournalEvent $journal -EventId missing-reference -Kind verification -Outcome success `
            -SliceId produce -Reason 'Missing reference fixture.' `
            -Reference @(@{ Kind = 'decision'; Value = 'assets/missing.md' }) | Out-Null
        $missing = @(Read-CiCoordinationJournal $journal)[-1]
        $missing.References[0].Available | Should -BeFalse
        Git $script:producerWorker @('add', '--', 'version.txt') | Out-Null
        Git $script:producerWorker @('commit', '-qm', 'Moved worker source') | Out-Null
        (Git $script:producerWorker @('rev-parse', 'HEAD')) | Should -Not -Be $correctedHead
        Add-Content (Join-Path (Split-Path $script:plan) 'assets\decisions.md') 'Changed confirmed decision.'
        Commit $script:producer | Out-Null
        { Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId checkpoint-run -WriterId coordinator -Identity $identity -RepositoryRoot @{ producer = $script:producer } } |
            Should -Throw '*baseline*'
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
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -Force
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
        $changed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 `
            -RunId archive-run -WriterId coordinator -Identity $changedIdentity `
            -RepositoryRoot @{ producer = $script:producer }
        $changed.Header.Identity.NativePayloadSha256 | Should -Be $fixture.Identity.NativePayloadSha256
        @(Read-CiCoordinationJournal $changed).Count | Should -Be 2
        (Get-FileHash $fixture.JournalPath).Hash | Should -Be $journalHash
        Git $script:producer @('status', '--porcelain') | Should -BeNullOrEmpty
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
    It 'test:VersionAdvisory.Awareness records only explicit acknowledgment and requires it for each new run' {
        Initialize-Fixture -JournalOnly
        $set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'container'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = 'sha256:' + ('3' * 64)
        }
        $journal = Open-CiCoordinationJournal $set -RunId awareness-run -WriterId coordinator -Identity $identity
        $original = [IO.File]::ReadAllText($journal.Path)
        foreach ($response in @($null, '', 'I need more details', 'Dismissed', 'Stop',
                'Acknowledge and proceed (Recommended); I need more details', 'yes')) {
            (Confirm-CiRuntimeAwareness $journal -Response $response).Status | Should -Be 'needs-human'
            [IO.File]::ReadAllText($journal.Path) | Should -BeExactly $original
        }
        $accepted = Confirm-CiRuntimeAwareness $journal -Response 'Acknowledge and proceed (Recommended)'
        $accepted.Status | Should -Be 'ready'
        $accepted.RunId | Should -Be 'awareness-run'
        @(Read-CiCoordinationJournal $journal).Count | Should -Be 2
        [IO.File]::ReadAllLines($journal.Path)[0] | Should -BeExactly $original.TrimEnd("`n")
        $recorded = [IO.File]::ReadAllText($journal.Path)
        (Confirm-CiRuntimeAwareness $journal).Status | Should -Be 'ready'
        [IO.File]::ReadAllText($journal.Path) | Should -BeExactly $recorded
        $fresh = Open-CiCoordinationJournal $set -RunId next-run -WriterId coordinator -Identity $identity
        (Confirm-CiRuntimeAwareness $fresh).Status | Should -Be 'needs-human'
        Add-CiJournalEvent $fresh -EventId runtime-awareness -Kind decision -Outcome needs-human `
            -Reason 'Details requested, not acknowledged.' | Out-Null
        { Confirm-CiRuntimeAwareness $fresh } | Should -Throw '*conflicting content*'
    }
    It 'test:VersionAdvisory.Awareness resumes legacy awareness once and inherits it unattended after later drift' {
        Initialize-Fixture -JournalOnly
        $set = New-FixtureRevisionSet
        $identity = [pscustomobject][ordered]@{
            Runtime = 'container'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:producerBase
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = 'sha256:' + ('3' * 64)
        }
        $journal = Open-CiCoordinationJournal $set -RunId legacy-run -WriterId coordinator -Identity $identity
        Commit $script:producer | Out-Null
        $args = @{
            OwnerRoot = $script:producer; PlanReference = 'abc123'; RunId = 'legacy-run'
            WriterId = 'coordinator'; Identity = $identity; RepositoryRoot = @{ producer = $script:producer }
        }
        $resumed = Resume-CiCoordinationJournal @args
        (Confirm-CiRuntimeAwareness $resumed).Status | Should -Be 'needs-human'
        (Confirm-CiRuntimeAwareness $resumed -Response 'Acknowledge and proceed (Recommended)').Status | Should -Be 'ready'
        Commit $script:producer | Out-Null
        $args.Identity = $identity | ConvertTo-Json | ConvertFrom-Json
        $args.Identity.CliVersion = 'changed'
        $args.Identity.NativePayloadSha256 = '4' * 64
        $args.Identity.NativeRevision = $null
        $args.Identity | Add-Member UnavailableReasons ([pscustomobject]@{ NativeRevision = 'Installed commit unavailable.' })
        $resumed = Resume-CiCoordinationJournal @args -WarningVariable drift
        $drift | Should -Not -BeNullOrEmpty
        # Unattended continuation reads the same owner record without supplying an operator answer.
        (Confirm-CiRuntimeAwareness $resumed).Status | Should -Be 'ready'
        $records = @(Read-CiCoordinationJournal $resumed)
        @($records | Select-Object -Skip 1 | Where-Object EventId -EQ runtime-awareness).Count | Should -Be 1
        $records[-1].RuntimeObservation.NativeRevision | Should -BeNullOrEmpty
        $records[-1].Outcome | Should -Be 'started'
        $records[0].Identity.NativeRevision | Should -Be $identity.NativeRevision
        $again = Open-CiCoordinationJournal $resumed.RevisionSet -RunId legacy-run -WriterId coordinator `
            -Identity $args.Identity -Resume
        (Confirm-CiRuntimeAwareness $again).Status | Should -Be 'ready'
        @(Read-CiCoordinationJournal $again).Count | Should -Be $records.Count
        $args.WriterId = 'another-owner'
        { Resume-CiCoordinationJournal @args } | Should -Throw '*writer*'
        [IO.File]::AppendAllText($journal.Path, '{"interrupted":')
        { Confirm-CiRuntimeAwareness $again } | Should -Throw '*interrupted tail*'
    }
    It 'test:VersionAdvisory.Resume test:VersionAdvisory.Boundaries warns on changed qualified runtime identities and refuses different writers before resume' {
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
        $headerLine = [IO.File]::ReadAllLines($journal.Path)[0]
        $changed = $identity | ConvertTo-Json | ConvertFrom-Json
        foreach ($field in @('HostVersion', 'CliVersion', 'CliSha256', 'NativeRevision', 'NativePayloadSha256', 'DockerImageId')) {
            $changed.$field = switch ($field) {
                CliVersion { 'changed' }
                HostVersion { 'changed' }
                NativeRevision { 'f' * 40 }
                DockerImageId { 'sha256:' + ('4' * 64) }
                default { '4' * 64 }
            }
        }
        $resumed = Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $changed -Resume `
            -WarningVariable drift
        $drift | Should -Not -BeNullOrEmpty
        $records = @(Read-CiCoordinationJournal $resumed)
        foreach ($field in @('HostVersion', 'CliVersion', 'CliSha256', 'NativeRevision', 'NativePayloadSha256', 'DockerImageId')) {
            $records[-1].RuntimeObservation.$field | Should -Be $changed.$field
        }
        $records[-1].Outcome | Should -Be 'started'
        [IO.File]::ReadAllLines($journal.Path)[0] | Should -BeExactly $headerLine
        $again = Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $changed -Resume
        @(Read-CiCoordinationJournal $again).Count | Should -Be $records.Count
        $reverted = Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $identity -Resume
        @(Read-CiCoordinationJournal $reverted)[-1].RuntimeObservation.CliVersion | Should -Be $identity.CliVersion
        { Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $changed -Resume -DeclarationOnly } |
            Should -Throw '*original identity declaration changed*'
        { Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId other -Identity $identity -Resume } |
            Should -Throw '*writer*'
        foreach ($field in 'Runtime', 'NativeCompanions') {
            $changed = $identity | ConvertTo-Json | ConvertFrom-Json
            if ($field -eq 'Runtime') { $changed.Runtime = 'app'; $changed.DockerImageId = '' }
            else { $changed.NativeCompanions = @('other') }
            { Open-CiCoordinationJournal $script:set -RunId identity-run -WriterId coordinator -Identity $changed -Resume } |
                Should -Throw '*identity*'
        }
        @(Read-CiCoordinationJournal $journal).Count | Should -Be 3
        $changedSet = $script:set | ConvertTo-Json -Depth 30 | ConvertFrom-Json
        $changedSet.Slices[0].WritePath = @('other.txt')
        { Open-CiCoordinationJournal $changedSet -RunId identity-run -WriterId coordinator -Identity $identity -Resume } |
            Should -Throw '*declared revision set*'
        $journalText = [IO.File]::ReadAllText($journal.Path)
        [IO.File]::WriteAllText($journal.Path, $journalText.TrimEnd("`n"))
        { Read-CiCoordinationJournal $journal } | Should -Throw '*interrupted tail*'
    }
    It 'opens and resumes a local App journal without a publisher snapshot and records changed installed bytes' {
        Initialize-Fixture -JournalOnly
        $script:set = New-FixtureRevisionSet
        $installed = Join-Path $script:scratch 'installed'
        $plugin = Join-Path $installed 'continue-implementation'
        New-Item -ItemType Directory $plugin -Force | Out-Null
        Set-Content (Join-Path $plugin 'plugin.json') '{"name":"continue-implementation","dependencies":[],"files":[{"src":"helper.ps1","dest":"not-installed.ps1"}]}'
        $payload = Join-Path $plugin 'helper.ps1'
        Set-Content $payload 'fixture helper'
        $identityArgs = @{
            Runtime = 'app'; HostVersion = 'fixture-host'; CliPath = $script:cli
            AppPluginRoot = $installed; NativeCompanions = @('continue-implementation')
        }
        $identity = Get-CiRuntimeIdentity @identityArgs
        $identity.NativeRevision | Should -Be ''
        Open-CiCoordinationJournal $script:set -RunId installed-run -WriterId coordinator -Identity $identity | Out-Null
        Commit $script:producer | Out-Null
        $resume = @{
            OwnerRoot = $script:producer; PlanReference = 'abc123'; RunId = 'installed-run'
            WriterId = 'coordinator'; RepositoryRoot = @{ producer = $script:producer }
        }
        $journal = Resume-CiCoordinationJournal @resume -Identity (Get-CiRuntimeIdentity @identityArgs)
        $journal.Header.Identity.NativePayloadSha256 | Should -Be $identity.NativePayloadSha256
        Set-Content $payload 'changed fixture helper'
        $changedIdentity = Get-CiRuntimeIdentity @identityArgs
        $changedJournal = Resume-CiCoordinationJournal @resume -Identity $changedIdentity
        $changedJournal.Header.Identity.NativePayloadSha256 | Should -Be $identity.NativePayloadSha256
        @(Read-CiCoordinationJournal $changedJournal)[-1].RuntimeObservation.NativePayloadSha256 |
            Should -Be $changedIdentity.NativePayloadSha256
        Remove-Item -LiteralPath $payload
        { Get-CiRuntimeIdentity @identityArgs } | Should -Throw '*Missing installed resource*'
        $identityArgs.Runtime = 'container'
        { Get-CiRuntimeIdentity @identityArgs } | Should -Throw '*only supported for in-context App runs*'
    }

    It 'test:journal-advisory keeps source acceptance independent of log append failure without accepting invalid source' {
        Initialize-Fixture -JournalOnly
        $set = New-FixtureRevisionSet
        Set-Content (Join-Path $script:producer 'version.txt') 'v2'
        $head = Commit $script:producer
        $result = [pscustomobject]@{
            SliceId = 'produce'; Repo = 'producer'; StartCommit = $script:producerBase
            ResultCommit = $head; IntegrationCommit = $head
        }
        $journal = [pscustomobject]@{ RevisionSet = $set }
        Mock Add-CiJournalEvent -ModuleName CoordinationJournal { throw [IO.IOException]::new('fixture log unavailable') }
        $warnings = @()
        Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $head `
            -EventId source-integrated -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Fixture.Version' }) `
            -WarningVariable warnings -WarningAction SilentlyContinue
        $warnings | Should -Match 'Source accepted, but journal append failed: fixture log unavailable'
        $set.Accepted.ResultCommit | Should -Be @($head)
        $result.ResultCommit = '0' * 40
        { Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $head `
            -EventId invalid-source -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Fixture.Version' }) } |
            Should -Throw
        $set.Accepted.ResultCommit | Should -Be @($head)
        Should -Invoke Add-CiJournalEvent -ModuleName CoordinationJournal -Exactly -Times 1
    }

    It 'test:VersionAdvisory.Resume detects changed native bytes and refuses to reset an empty interrupted header' {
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
        $resumed = Resume-CiCoordinationJournal -OwnerRoot $script:producer -PlanReference abc123 -RunId native-run `
            -WriterId coordinator -Identity $differentVersion -RepositoryRoot @{ producer = $script:producer }
        $resumed.Header.Identity.CliVersion | Should -Be $identity.CliVersion
        (Get-Item $payload).IsReadOnly = $false
        Set-Content $payload 'changed fixture helper'
        (Get-Item $payload).IsReadOnly = $true
        $changedNative = Get-CiRuntimeIdentity @identityArgs
        $resumed = Open-CiCoordinationJournal $script:set -RunId native-run -WriterId coordinator `
            -Identity $changedNative -Resume
        @(Read-CiCoordinationJournal $resumed)[-1].RuntimeObservation.NativePayloadSha256 | Should -Be $changedNative.NativePayloadSha256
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

    It 'test:VersionAdvisory.Collection test:VersionAdvisory.Boundaries records unavailable observations while retaining actual resource and criteria failures' {
        Initialize-Fixture -JournalOnly
        $set = New-FixtureRevisionSet
        $native = Join-Path $script:scratch 'native'
        $payload = Join-Path $native 'plugins\continue-implementation\helper.ps1'
        New-Item -ItemType Directory (Split-Path $payload) -Force | Out-Null
        Set-Content $payload 'fixture resource'
        (Get-Item $payload).IsReadOnly = $true
        $parameters = @{ Runtime = 'app'; HostVersion = ''; CliPath = $script:cli
            NativeRoot = $native; NativePublisher = $script:producer; NativeRevision = ''
            NativeCompanions = @('continue-implementation') }
        foreach ($body in @("'1.0.99'; exit 3", 'exit 0', "'1.0.99'; '1.0.100'; exit 0",
            "'unfamiliar output'; exit 0", "'x' * 1025; exit 0", "throw 'probe failure'")) {
            Set-Content $script:cli $body
            $identity = Get-CiRuntimeIdentity @parameters -WarningVariable unavailable
            $unavailable | Should -Not -BeNullOrEmpty
            foreach ($field in 'CliVersion', 'HostVersion', 'NativeRevision') {
                $identity.$field | Should -BeNullOrEmpty
                $identity.UnavailableReasons.$field.Length | Should -BeLessOrEqual 160
            }
        }
        $journal = Open-CiCoordinationJournal $set -RunId unavailable-run -WriterId coordinator -Identity $identity
        @(Read-CiCoordinationJournal $journal)[0].Identity.UnavailableReasons.NativeRevision |
            Should -Be 'Native revision provenance is unavailable.'
        $manifest = Join-Path $native 'native-source.json'
        foreach ($metadata in '{}', '{broken', '{"Revision":"unknown"}') {
            Set-Content $manifest $metadata
            $observed = Get-CiRuntimeIdentity @parameters
            $observed.NativeRevision | Should -BeNullOrEmpty
            $observed.UnavailableReasons.NativeRevision | Should -Not -BeNullOrEmpty
        }
        @{ Root = 'wrong-root'; Companions = @('continue-implementation') } |
            ConvertTo-Json | Set-Content $manifest
        { Get-CiRuntimeIdentity @parameters } | Should -Throw '*source root*'
        Remove-Item -LiteralPath $manifest
        Mock Get-FileHash -ModuleName CoordinationJournal { throw 'unreadable fingerprint' }
        $identity = Get-CiRuntimeIdentity @parameters
        $identity.CliSha256 | Should -BeNullOrEmpty
        $identity.NativePayloadSha256 | Should -BeNullOrEmpty
        $identity.UnavailableReasons.CliSha256 | Should -Not -BeNullOrEmpty
        $identity.UnavailableReasons.NativePayloadSha256 | Should -Not -BeNullOrEmpty
        { Get-CiRuntimeIdentity @parameters -MaterializedSourceRoot invalid } | Should -Throw '*fixed container image root*'
        $missing = $parameters.Clone()
        $missing.CliPath = Join-Path $script:scratch 'missing.exe'
        { Get-CiRuntimeIdentity @missing } | Should -Throw
        $missing = $parameters.Clone()
        $missing.NativeCompanions = @('missing')
        { Get-CiRuntimeIdentity @missing } | Should -Throw
        (Get-Item $payload).IsReadOnly = $false
        { Get-CiRuntimeIdentity @parameters } | Should -Throw '*read-only resources*'
        Add-Content (Join-Path (Split-Path $script:plan) 'assets\intent.md') 'changed protected promise'
        { Open-CiCoordinationJournal $set -RunId unavailable-run -WriterId coordinator -Identity $identity -Resume } |
            Should -Throw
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
        It 'observes the split App host and engine without requiring an ancestor' {
            InModuleScope CoordinationJournal -Parameters @{TestRoot=$TestDrive} {
                param($TestRoot)
                $cli = New-Item -Path (Join-Path $TestRoot 'copilot-runtime.exe') -Value 'host'
                $engine = New-Item -Path (Join-Path $TestRoot 'runtime.node') -Value 'engine'
                $module = [pscustomobject]@{ModuleName='runtime.node'; FileName=$engine.FullName}
                $owner = [pscustomobject]@{Path=$cli.FullName; Modules=@($module); Parent=$null}
                $child = [pscustomobject]@{Path='test-shell'; Parent=$owner}
                $before = Get-CiAppRuntimeHash $cli $child
                $before.HostObserved | Should -BeTrue
                Set-Content -LiteralPath $engine.FullName -Value 'changed engine'
                (Get-CiAppRuntimeHash $cli $child).Hash | Should -Not -Be $before.Hash
                $module.FileName = 'another/runtime.node'
                { Get-CiAppRuntimeHash $cli $child } | Should -Throw '*loaded runtime.node*'
                $child.Parent = $null
                $observations = @(Get-CiAppRuntimeHash $cli $child 3>&1)
                $unobserved = $observations | Where-Object { $_ -isnot [System.Management.Automation.WarningRecord] }
                $unobserved.HostObserved | Should -BeFalse
                $unobserved.Hash | Should -BeNullOrEmpty
                ($observations | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }).Message | Should -Match 'not observed'
            }
        }
        It 'test:VersionAdvisory.AppResourceBoundary keeps outer App collection resource failures blocking but hash failure advisory' -Skip:(-not $IsWindows) {
            $unobservedIdentity = InModuleScope CoordinationJournal -Parameters @{TestRoot=$TestDrive} {
                param($TestRoot)
                $root = Join-Path $TestRoot 'app-collector'
                $native = Join-Path $root 'native'
                $payload = Join-Path $native 'plugins\continue-implementation\helper.ps1'
                New-Item -ItemType Directory (Split-Path $payload) -Force | Out-Null
                Set-Content $payload 'fixture resource'
                (Get-Item $payload).IsReadOnly = $true
                $cli = New-Item -Path (Join-Path $root 'copilot-runtime.exe') -Value 'host'
                $engine = New-Item -Path (Join-Path $root 'runtime.node') -Value 'engine'
                $loaded = [pscustomobject]@{ModuleName='runtime.node'; FileName=$engine.FullName}
                $script:fixtureOwner = [pscustomobject]@{Path=$cli.FullName; Modules=@($loaded); Parent=$null}
                Mock Get-Process { $script:fixtureOwner }
                $parameters = @{ Runtime='app'; HostVersion='fixture'; CliPath=$cli.FullName
                    NativeRoot=$native; NativePublisher='fixture'; NativeRevision=''
                    NativeCompanions=@('continue-implementation') }
                (Get-CiRuntimeIdentity @parameters).CliSha256 | Should -Match '^[0-9a-f]{64}$'
                $script:fixtureOwner.Path = 'unrelated-host'
                $unobserved = Get-CiRuntimeIdentity @parameters -WarningVariable warning
                $unobserved.CliSha256 | Should -BeNullOrEmpty
                $unobserved.CliVersion | Should -BeNullOrEmpty
                $unobserved.UnavailableReasons.CliSha256 | Should -Match 'not observed'
                $unobserved.UnavailableReasons.CliVersion | Should -Match 'not observed'
                ($warning -join "`n") | Should -Match 'not observed'
                { Assert-CiRuntimeIdentity $unobserved } | Should -Not -Throw
                $script:fixtureOwner.Path = $cli.FullName
                $loaded.FileName = Join-Path $root 'other-runtime.node'
                { Get-CiRuntimeIdentity @parameters } | Should -Throw '*actual loaded runtime.node*'
                $loaded.FileName = $engine.FullName
                Remove-Item -LiteralPath $engine.FullName
                { Get-CiRuntimeIdentity @parameters } | Should -Throw '*does not exist*'
                New-Item -ItemType Directory $engine.FullName | Out-Null
                { Get-CiRuntimeIdentity @parameters } | Should -Throw '*regular file*'
                Remove-Item -LiteralPath $engine.FullName
                Set-Content -LiteralPath $engine.FullName 'engine'
                Mock Get-FileHash { throw 'fixture hash read failure' } -ParameterFilter {
                    $LiteralPath -like '*copilot-runtime.exe'
                }
                $identity = Get-CiRuntimeIdentity @parameters -WarningVariable warning
                $identity.CliSha256 | Should -BeNullOrEmpty
                $identity.UnavailableReasons.CliSha256 | Should -BeExactly 'App runtime fingerprint could not be read.'
                ($warning -join "`n") | Should -Match 'fingerprint could not be read'
                $identity.NativePayloadSha256 | Should -Match '^[0-9a-f]{64}$'
                $script:fixtureLinkedEngine = Get-Item -LiteralPath $engine.FullName
                $script:fixtureLinkedEngine | Add-Member -MemberType NoteProperty -Name Attributes `
                    -Value ([IO.FileAttributes]::ReparsePoint) -Force
                Mock Get-Item { $script:fixtureLinkedEngine } -ParameterFilter {
                    $LiteralPath -like '*runtime.node'
                }
                { Get-CiRuntimeIdentity @parameters } | Should -Throw '*regular file*'
                return $unobserved
            }
            Initialize-Fixture -JournalOnly
            $journal = Open-CiCoordinationJournal (New-FixtureRevisionSet) `
                -RunId unobserved-app-run -WriterId coordinator -Identity $unobservedIdentity
            $recorded = @(Read-CiCoordinationJournal $journal)[0].Identity
            $recorded.CliSha256 | Should -BeNullOrEmpty
            $recorded.CliVersion | Should -BeNullOrEmpty
            $recorded.UnavailableReasons.CliSha256 | Should -Match 'not observed'
            $recorded.UnavailableReasons.CliVersion | Should -Match 'not observed'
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
