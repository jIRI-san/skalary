#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native planning canvas slice' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
        $packages = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $packages -Name 'planning-execution-canvas'
        $package = Join-Path $packages 'planning-execution-canvas'
        $reader = Join-Path $package 'skills\planning-execution-canvas\scripts\Read-PlanningCanvas.ps1'
        $nodeFixture = Join-Path $repoRoot 'scripts\skalary\Test-PlanningCanvas.mjs'
        foreach ($module in 'CiCoordination', 'CoordinationJournal', 'CiIssue', 'DirectWorkflow', 'PlanState') {
            Import-Module (Join-Path $repoRoot "scripts\skalary\$module.psm1") -DisableNameChecking
        }
        function New-CanvasOwnerFixture([string]$Name, [switch]$Issue, [switch]$NoIntegration, [switch]$Container) {
            $fixture = New-IntentFixture -Root (Join-Path $TestDrive $Name) -Recovery -Unattended:$Issue
            # Only disposable fixture journals are ignored, keeping the checked integration exact.
            Add-Content (Join-Path $fixture.Root '.git\info\exclude') 'coordination-*.jsonl'
            $identity = [pscustomobject][ordered]@{
                Runtime = $(if ($Container) { 'container' } else { 'sandbox' }); HostVersion = 'local-fixture'; CliVersion = 'fixture'
                CliSha256 = '1' * 64; NativeRevision = $fixture.Base; NativeCompanions = @('continue-implementation')
                NativePayloadSha256 = '2' * 64; DockerImageId = $(if ($Container) { 'sha256:' + ('4' * 64) } else { '' })
            }
            if ($Issue) {
                Invoke-IntentFixtureGit $fixture.Root @('remote', 'add', 'origin', 'https://github.com/fixture/consumer.git') | Out-Null
                $relative = [IO.Path]::GetRelativePath($fixture.Root, (Join-Path $fixture.Plan 'plan.md')).Replace('\', '/')
                $base = $fixture.Base
                $run = Open-CiIssueRun -RevisionSet $fixture.Set -RunId canvas -WriterId coordinator -Identity $identity `
                    -SelectedIssue 'https://github.com/fixture/consumer/issues/7' -Repository 'fixture/consumer' `
                    -PlanCommit $base -Agreement @{
                        Decision = 'DEC-2'; Finish = 'local-work'; Delegated = @('reversible implementation choices')
                        HumanOnly = @('merge', 'deploy', 'issue-close', 'human-steps', 'publication')
                    } -ReadIssue {
                        [pscustomobject]@{ Url = 'https://github.com/fixture/consumer/issues/7'
                            Body = "https://github.com/fixture/consumer/blob/$base/$relative" }
                    }
                $journal = $run.Journal
            }
            else {
                $journal = Open-CiCoordinationJournal -RevisionSet $fixture.Set -RunId canvas -WriterId coordinator -Identity $identity
            }
            Add-CiJournalEvent $journal -EventId worker -Kind dispatch -Outcome started -SliceId gate `
                -Reason 'Assigned local proof' -Reference @(@{ Kind = 'session'; Value = 'child-gate' }) | Out-Null
            Add-CiJournalEvent $journal -EventId decision -Kind decision -Outcome needs-human -SliceId gate `
                -Reason 'REQ-1 needs operator clarification' | Out-Null
            Add-CiJournalEvent $journal -EventId unmapped -Kind wait -Outcome needs-human `
                -Reason 'No affected slice was recorded' | Out-Null
            $sourceCommit = $fixture.Base
            if (-not $NoIntegration) {
            Set-Content (Join-Path $fixture.Worker 'independent.txt') 'Independent outcome proved'
            $workerPlan = Join-Path $fixture.Worker ([IO.Path]::GetRelativePath($fixture.Root, (Join-Path $fixture.Plan 'plan.md')))
            Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
            Invoke-IntentFixtureGit $fixture.Worker @('add', '--', 'independent.txt', 'docs') | Out-Null
            Invoke-IntentFixtureGit $fixture.Worker @('commit', '-qm', 'Prove independent outcome') | Out-Null
            $checked = Test-CiSliceResult $fixture.Set -SliceId independent -WorkerRoot $fixture.Worker `
                -ExpectedIntegrationCommit $fixture.Base -ExpectedStartCommit $fixture.Base
            Invoke-IntentFixtureGit $fixture.Root @('merge', '--ff-only', $checked.ResultCommit) | Out-Null
            Add-CiJournalIntegration $journal -Result $checked -IntegrationCommit $checked.ResultCommit `
                -EventId integration -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:CanvasExecutionProjection' }) | Out-Null
            $sourceCommit = $checked.ResultCommit
            }
            $source = @{
                kind = $(if ($Issue) { 'issue' } else { 'ordinary' }); runId = 'canvas'; writerId = 'coordinator'
                journalPath = $journal.Path; repositoryRoots = @{ local = $fixture.Root }
                ownerResult = @{
                    Records = @(Read-CiCoordinationJournal $journal -ReadOnly); Accepted = @($fixture.Set.Accepted)
                    SourceCommit = $sourceCommit; RequiresCurrentEvidenceAndScopeReview = $false
                }
            }
            $observation = @{
                root = $fixture.Root; planId = 'abc123'; runId = 'canvas'; writerId = 'coordinator'
                journalPath = $journal.Path; sourceCommit = $sourceCommit
                sessionId = 'child-gate'; sliceId = 'gate'; status = 'live'; activity = 'busy'; pendingInput = $true
            }
            [pscustomobject]@{ Fixture = $fixture; Journal = $journal; Source = $source; Observation = $observation
                Run = if ($Issue) { $run } else { $null }
                Baseline = Test-PlanCriteriaBaseline -RepoRoot $fixture.Root -PlanReference abc123 }
        }
        function Read-CanvasOwnerFixture($Owner, [hashtable]$Data) {
            $fixture = $Owner.Fixture
            $plan = Resolve-Plan -Reference abc123 -RepoRoot $fixture.Root
            $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $fixture.Root
            $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $fixture.Root
            $adapter = Join-Path $package 'skills\planning-execution-canvas\scripts\Read-CanvasExecution.ps1'
            & $adapter -Plan $plan -Context $context -Baseline $Owner.Baseline -RepoRoot $fixture.Root `
                -Steps @($metadata.Steps) -InputData $Data
        }
        function New-CanvasPodmanTransfer($Owner) {
            # Synthetic scoped owner input; no real container or connection was observed.
            $Owner.Source.podmanTarget = @{ engine = 'podman'; connection = 'fixture-connection'; containerId = '3' * 64 }
            $observation = @{
                root = $Owner.Fixture.Root; planId = 'abc123'; runId = $Owner.Source.runId
                writerId = $Owner.Source.writerId; journalPath = $Owner.Source.journalPath
                sourceCommit = $Owner.Source.ownerResult.SourceCommit
                engine = 'podman'; connection = 'fixture-connection'; containerId = '3' * 64
                status = 'live'; state = 'running'
            }
            @{ source = $Owner.Source; observations = @(); podmanObservation = $observation; transientCurrent = $true }
        }
        function Test-CanvasSelector([string]$InputMode) {
            $fixture = New-IntentFixture -Root (Join-Path $TestDrive "selector-$InputMode") -SourceOnly
            $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
                Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
            }
            $output = & node $nodeFixture "selector-$InputMode" $package $fixture.Root $fixture.Plan $sdkRoot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        function Test-CanvasSessionOverview([string]$Mode) {
            $fixture = New-IntentFixture -Root (Join-Path $TestDrive $Mode) -SourceOnly
            $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
                Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
            }
            $output = & node $nodeFixture $Mode $package $fixture.Root $fixture.Plan $sdkRoot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
    }

    It 'test:CanvasPodmanObservation exact scoped transfer projects only display fields, never acceptance' {
        $owner = New-CanvasOwnerFixture podman-positive -NoIntegration -Container
        try {
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $beforeStatus = Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')
            $data = New-CanvasPodmanTransfer $owner
            $data.podmanObservation.inspect = @{ private = 'RAW INSPECT INVENTORY'; unrelatedContainer = 'OTHER CONTAINER' }
            foreach ($state in 'running', 'stopped') {
                $data.podmanObservation.state = $state
                $result = Read-CanvasOwnerFixture $owner $data
                $result.Podman.Status | Should -BeExactly live -Because $result.Detail
                $result.Podman.Engine | Should -BeExactly podman
                $result.Podman.Connection | Should -BeExactly 'fixture-connection'
                $result.Podman.ContainerId | Should -BeExactly ('3' * 64)
                $result.Podman.State | Should -BeExactly $state
                $result.Podman.Detail | Should -Match 'at transfer only.*unverified.*not accepted progress'
                $result.Acceptance.Count | Should -Be 0
                ($result | ConvertTo-Json -Depth 10) | Should -Not -Match 'RAW INSPECT|OTHER CONTAINER|DockerImageId'
            }
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
            (Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')) | Should -BeExactly $beforeStatus
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation rejects each mismatched run and target binding' {
        $owner = New-CanvasOwnerFixture podman-bindings -NoIntegration
        try {
            $data = New-CanvasPodmanTransfer $owner
            foreach ($field in 'root', 'planId', 'runId', 'writerId', 'journalPath', 'sourceCommit', 'engine', 'connection', 'containerId') {
                $old = $data.podmanObservation[$field]
                $data.podmanObservation[$field] = 'mismatched'
                $result = Read-CanvasOwnerFixture $owner $data
                $result.Status | Should -BeExactly snapshot -Because $result.Detail
                $result.Podman.Status | Should -BeExactly unavailable -Because $field
                $result.Podman.State | Should -BeNullOrEmpty
                $result.Podman.ContainerId | Should -BeNullOrEmpty
                $data.podmanObservation[$field] = $old
            }
            foreach ($field in 'engine', 'connection', 'containerId') {
                $old = $data.source.podmanTarget[$field]
                $data.source.podmanTarget[$field] = 'wrong'
                (Read-CanvasOwnerFixture $owner $data).Podman.Status | Should -BeExactly unavailable -Because $field
                $data.source.podmanTarget[$field] = $old
            }
            $owner.Source.ownerResult.SourceCommit = 'f' * 40
            $data.podmanObservation.sourceCommit = 'f' * 40
            $staleSource = Read-CanvasOwnerFixture $owner $data
            $staleSource.Status | Should -BeExactly stale
            $staleSource.Podman.State | Should -BeNullOrEmpty
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation absent target, image, name and attempt exit cannot supply status' {
        $owner = New-CanvasOwnerFixture podman-absent -NoIntegration -Container
        try {
            $data = New-CanvasPodmanTransfer $owner
            $observation = $data.podmanObservation
            $data.Remove('podmanObservation')
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Podman.Status | Should -BeExactly unavailable
            $result.Podman.State | Should -BeNullOrEmpty
            $data.podmanObservation = $observation
            $target = $data.source.podmanTarget
            $data.source.Remove('podmanTarget')
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Podman.Status | Should -BeExactly unavailable
            $data.source.podmanTarget = $target
            $data.podmanObservation = @{
                status = 'live'; state = 'running'; engine = 'podman'; connection = 'fixture-connection'
                DockerImageId = $owner.Source.ownerResult.Records[0].Identity.DockerImageId
                imageTag = 'fixture:latest'; containerName = 'skalary-ci-canvas'; ExitCode = 0; Accepted = $false
            }
            Add-CiJournalEvent $owner.Journal -EventId attempt -Kind wait -Outcome success -Reason 'Attempt exited 0' | Out-Null
            $owner.Source.ownerResult.Records = @(Read-CiCoordinationJournal $owner.Journal -ReadOnly)
            $owner.Source.ownerResult.Accepted = $false
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Podman.Status | Should -BeExactly unavailable
            $result.Podman.State | Should -BeNullOrEmpty
            $result.Acceptance.Count | Should -Be 0
            $data.podmanObservation = $observation
            $data.source.podmanTarget.connection = ' '
            $observation.connection = ' '
            (Read-CanvasOwnerFixture $owner $data).Podman.Status | Should -BeExactly unavailable
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation stale and terminal observations never retain container state' {
        $owner = New-CanvasOwnerFixture podman-lifecycle -NoIntegration
        try {
            $data = New-CanvasPodmanTransfer $owner
            foreach ($status in 'missing', 'stale', 'terminal', 'inaccessible', 'unavailable', 'unknown') {
                $data.podmanObservation.status = $status
                $result = Read-CanvasOwnerFixture $owner $data
                $result.Podman.Status | Should -BeExactly $(if ($status -eq 'unknown') { 'unavailable' } else { $status })
                $result.Podman.State | Should -BeNullOrEmpty
            }
            $data.podmanObservation.status = 'live'
            $data.podmanObservation.state = 'unsupported'
            (Read-CanvasOwnerFixture $owner $data).Podman.Status | Should -BeExactly unavailable
            $data.podmanObservation.state = 'running'
            $data.transientCurrent = $false
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Podman.Status | Should -BeExactly stale
            $result.Podman.State | Should -BeNullOrEmpty
            $data.transientCurrent = $true
            Add-CiJournalEvent $owner.Journal -EventId terminal -Kind terminal -Outcome success -Reason 'Owner run ended' | Out-Null
            $owner.Source.ownerResult.Records = @(Read-CiCoordinationJournal $owner.Journal -ReadOnly)
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly terminal
            $result.Podman.Status | Should -BeExactly terminal
            $result.Podman.State | Should -BeNullOrEmpty
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation provider rehydrate clears live projection' {
        $owner = New-CanvasOwnerFixture podman-provider -NoIntegration
        try {
            $payload = Join-Path $TestDrive 'podman.json'
            $data = New-CanvasPodmanTransfer $owner
            $data.Remove('transientCurrent')
            $manifest = Get-Content (Join-Path $package 'com.github.copilot\extensions\planning-execution-canvas\extension.json') -Raw | ConvertFrom-Json
            $schema = $manifest.canvases[0].actions[0].inputSchema | ConvertTo-Json -Depth 40
            $json = $data | ConvertTo-Json -Depth 40
            $json | Test-Json -Schema $schema | Should -BeTrue
            $data.podmanObservation.inspect = @{ private = 'RAW INSPECT INVENTORY' }
            $invalidJson = $data | ConvertTo-Json -Depth 40
            Test-Json -Json $invalidJson -Schema $schema -ErrorAction SilentlyContinue | Should -BeFalse
            $json | Set-Content $payload
            & node $nodeFixture podman $package $owner.Fixture.Root $payload 2>&1 |
                Tee-Object -Variable output | ForEach-Object { Write-Host $_ }
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation provider source switch discards the former live projection' {
        $owner = New-CanvasOwnerFixture podman-switch -NoIntegration
        try {
            $payload = Join-Path $TestDrive 'podman-switch.json'
            $data = New-CanvasPodmanTransfer $owner
            $data.Remove('transientCurrent')
            $data | ConvertTo-Json -Depth 40 | Set-Content $payload
            $output = & node $nodeFixture podman-switch $package $owner.Fixture.Root $payload 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation provider refresh cannot re-observe container state' {
        $owner = New-CanvasOwnerFixture podman-refresh -NoIntegration
        try {
            $payload = Join-Path $TestDrive 'podman-refresh.json'
            $data = New-CanvasPodmanTransfer $owner
            $data.Remove('transientCurrent')
            $data | ConvertTo-Json -Depth 40 | Set-Content $payload
            $output = & node $nodeFixture podman-refresh $package $owner.Fixture.Root $payload 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPodmanObservation archived plan cannot revive a matched live transfer' {
        $owner = New-CanvasOwnerFixture podman-archived -NoIntegration
        try {
            $data = New-CanvasPodmanTransfer $owner
            $archive = Join-Path $owner.Fixture.Root 'docs\implementation-plans\archived'
            [void](New-Item -ItemType Directory $archive)
            Move-Item -LiteralPath $owner.Fixture.Plan -Destination $archive
            Invoke-IntentFixtureGit $owner.Fixture.Root @('add', '--', 'docs') | Out-Null
            Invoke-IntentFixtureGit $owner.Fixture.Root @('commit', '-qm', 'Archive fixture') | Out-Null
            $plan = Resolve-Plan -Reference abc123 -RepoRoot $owner.Fixture.Root
            $owner.Source.journalPath = Join-Path $plan.Path 'assets\coordination-canvas.jsonl'
            $owner.Source.ownerResult.SourceCommit = Invoke-IntentFixtureGit $owner.Fixture.Root @('rev-parse', 'HEAD')
            $data.podmanObservation.journalPath = $owner.Source.journalPath
            $data.podmanObservation.sourceCommit = $owner.Source.ownerResult.SourceCommit
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Podman.Status | Should -BeExactly terminal
            $result.Podman.State | Should -BeNullOrEmpty
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection known owner separates checked integration, mappings and blockers' {
        $owner = New-CanvasOwnerFixture execution
        try {
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $data = @{ source = $owner.Source; observations = @($owner.Observation,
                (@{} + $owner.Observation + @{ unexpected = 'not displayed' })); transientCurrent = $true }
            $data.observations[1].sessionId = 'unassigned'
            $data.observations[1].question = 'PRIVATE QUESTION ANSWER'
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Acceptance.Count | Should -Be 1
            $result.Acceptance[0].Status | Should -BeExactly 'exact-source owner-checked integration'
            $result.Acceptance[0].StepId | Should -BeExactly '1.3'
            $result.Decisions[0].Reason | Should -Match REQ-1
            $result.Blockers[0].StepId | Should -BeExactly '1.1'
            $result.Blockers[1].Scope | Should -BeExactly 'unavailable affected scope'
            $gate = $result.Assignments | Where-Object StepId -EQ '1.1'
            $gate.Status | Should -BeExactly live
            $gate.PendingInput | Should -BeTrue
            ($result.Assignments | Where-Object StepId -EQ '1.3').Status | Should -BeExactly unavailable
            $result.UnmatchedObservations | Should -Be 1
            ($result | ConvertTo-Json -Depth 10) | Should -Not -Match 'PRIVATE QUESTION ANSWER|unexpected'
            $data.transientCurrent = $false
            $stale = Read-CanvasOwnerFixture $owner $data
            $stale.Assignments[0].Status | Should -BeExactly stale
            $stale.Assignments[0].Activity | Should -BeNullOrEmpty
            $stale.Acceptance[0].Status | Should -Match historical
            $data.transientCurrent = $true
            $owner.Source.ownerResult.Accepted = $false
            (Read-CanvasOwnerFixture $owner $data).Acceptance.Count | Should -Be 0
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection provider rehydrate loses transient owner observations' {
        $owner = New-CanvasOwnerFixture provider-execution -NoIntegration
        try {
            $payload = Join-Path $TestDrive 'execution.json'
            @{ source = $owner.Source; observations = @($owner.Observation) } | ConvertTo-Json -Depth 40 | Set-Content $payload
            $output = & node $nodeFixture execution $package $owner.Fixture.Root $payload 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection refresh cannot re-observe supplied activity' {
        $owner = New-CanvasOwnerFixture refresh-execution -NoIntegration
        try {
            $payload = Join-Path $TestDrive 'execution-refresh.json'
            @{ source = $owner.Source; observations = @($owner.Observation) } | ConvertTo-Json -Depth 40 | Set-Content $payload
            $output = & node $nodeFixture execution-refresh $package $owner.Fixture.Root $payload 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection rejects mismatches and preserves source-supported unavailable states' {
        $owner = New-CanvasOwnerFixture mismatches -NoIntegration
        try {
            $data = @{ source = $owner.Source; observations = @($owner.Observation); transientCurrent = $true }
            foreach ($status in 'missing', 'stale', 'terminal', 'inaccessible', 'unavailable', 'unknown') {
                $owner.Observation.status = $status
                $result = Read-CanvasOwnerFixture $owner $data
                $result.Assignments[0].Status | Should -BeExactly $(if ($status -eq 'unknown') { 'unavailable' } else { $status })
                $result.Assignments[0].PendingInput | Should -BeNullOrEmpty
            }
            $owner.Observation.status = 'live'
            foreach ($field in 'writerId', 'runId', 'sourceCommit', 'planId', 'root', 'journalPath', 'sliceId') {
                $old = $owner.Observation[$field]; $owner.Observation[$field] = 'mismatched'
                (Read-CanvasOwnerFixture $owner $data).Assignments[0].Status | Should -BeExactly unavailable
                $owner.Observation[$field] = $old
            }
            $owner.Source.writerId = 'wrong'
            (Read-CanvasOwnerFixture $owner $data).Status | Should -BeExactly unavailable
            $owner.Source.writerId = 'coordinator'
            $owner.Source.ownerResult.SourceCommit = 'f' * 40
            (Read-CanvasOwnerFixture $owner $data).Status | Should -BeExactly stale
            $owner.Source.ownerResult.SourceCommit = $owner.Observation.sourceCommit
            $owner.Source.repositoryRoots.local = Join-Path $TestDrive absent
            (Read-CanvasOwnerFixture $owner $data).Status | Should -BeExactly missing
            $owner.Source.repositoryRoots.local = $owner.Fixture.Root
            $owner.Source.ownerResult.Accepted = $false
            (Read-CanvasOwnerFixture $owner $data).Acceptance.Count | Should -Be 0
            Add-CiJournalEvent $owner.Journal -EventId terminal -Kind terminal -Outcome success -Reason 'Owner run ended' | Out-Null
            $owner.Source.ownerResult.Records = @(Read-CiCoordinationJournal $owner.Journal -ReadOnly)
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly terminal
            $result.Assignments[0].Status | Should -BeExactly terminal
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection structured issue decision preserves owner metadata as inert history' {
        $owner = New-CanvasOwnerFixture issue-decision -Issue -NoIntegration
        try {
            $decision = @{
                Criterion = 'REQ-1'; Choice = 'Use "local" & bounded proof'
                Assumption = 'The authorized local fixture is available'
                Rationale = 'Keep the original evidence boundary'
                Consequence = 'Leave the affected proof open for the operator'
                Disposition = 'needs-human'
            }
            Add-CiIssueDecision -Run $owner.Run -EventId structured-decision -SliceId gate @decision | Out-Null
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $beforeStatus = Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')
            $data = @{ source = $owner.Source; observations = @(); transientCurrent = $true }
            # The packaged adapter uses recorded Get-CiIssueHandback, not the fixture's live Run.
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Acceptance.Count | Should -Be 0
            $projected = @($result.Decisions | Where-Object { $_.PSObject.Properties.Name -contains 'UnattendedDecision' })
            $projected.Count | Should -Be 1
            $projected[0].Reason | Should -BeExactly 'Consequential unattended choice; recorded claims are not approvals.'
            $projected[0].SliceId | Should -BeExactly gate
            foreach ($field in $decision.Keys) {
                $projected[0].UnattendedDecision.$field | Should -BeExactly $decision[$field]
            }
            $result.Decisions[0].Reason | Should -BeExactly 'REQ-1 needs operator clarification'
            $snapshot = Join-Path $TestDrive 'issue-decision.json'
            @{ PlanId = 'abc123'; Slug = 'intent'; Progress = @{ Completed = 0; Total = 4 }
                Execution = $result } | ConvertTo-Json -Depth 10 | Set-Content $snapshot
            $output = & node $nodeFixture execution-decision $package $snapshot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
            (Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')) | Should -BeExactly $beforeStatus
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection recorded issue acceptance remains historical' {
        $owner = New-CanvasOwnerFixture issue-history -Issue
        try {
            $data = @{ source = $owner.Source; observations = @(); transientCurrent = $true }
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Acceptance.Count | Should -Be 1
            $result.Acceptance[0].Status | Should -Match historical
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
            $owner.Source.runId = 'absent'
            $owner.Source.journalPath = Join-Path (Split-Path $owner.Source.journalPath) 'coordination-absent.jsonl'
            (Read-CanvasOwnerFixture $owner $data).Status | Should -BeExactly missing
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasExecutionProjection archived ordinary acceptance is not current proof' {
        $owner = New-CanvasOwnerFixture archived-history
        try {
            $archive = Join-Path $owner.Fixture.Root 'docs\implementation-plans\archived'
            [void](New-Item -ItemType Directory $archive)
            Move-Item -LiteralPath $owner.Fixture.Plan -Destination $archive
            Invoke-IntentFixtureGit $owner.Fixture.Root @('add', '--', 'docs') | Out-Null
            Invoke-IntentFixtureGit $owner.Fixture.Root @('commit', '-qm', 'Archive fixture history') | Out-Null
            $owner.Source.journalPath = Join-Path $archive (Split-Path $owner.Fixture.Plan -Leaf) 'assets\coordination-canvas.jsonl'
            $owner.Source.ownerResult.SourceCommit = Invoke-IntentFixtureGit $owner.Fixture.Root @('rev-parse', 'HEAD')
            $owner.Source.ownerResult.RequiresCurrentEvidenceAndScopeReview = $true
            $data = @{ source = $owner.Source; observations = @(); transientCurrent = $true }
            $result = Read-CanvasOwnerFixture $owner $data
            $result.Status | Should -BeExactly snapshot -Because $result.Detail
            $result.Acceptance.Count | Should -Be 1
            $result.Acceptance[0].Status | Should -Match historical
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasPlanScopeAndBaseline retains confined draft and rejects missing identity' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'draft') -SourceOnly
        $path = Join-Path $fixture.Plan 'plan.md'
        Set-Content $path ((Get-Content $path -Raw).Replace(
            'planning-confirmed: sha256:' + ('a' * 64), 'planning-confirmed: pending')) -NoNewline
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.PlanId | Should -BeExactly abc123
        $result.Slug | Should -BeExactly intent
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Match 'no valid planning-confirmed marker'
        $result.Intent | Should -Match 'Show one authorized local result'
        { & $reader -RepoRoot $fixture.Root -PlanId ffffff } | Should -Throw
        { & $reader -RepoRoot $fixture.Root -PlanId '../abc123' } | Should -Throw
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanScopeAndBaseline verifies Git criteria rather than a marker' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'verified') -SourceOnly
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline.Status | Should -BeExactly ready
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Steps.Count | Should -Be 3
        $result.Steps[1].After | Should -Contain '1.1'
        $result.Progress.Completed | Should -Be 0
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanScopeAndBaseline reports changed criteria as unverified while retaining intent' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'changed') -SourceOnly
        Add-Content (Join-Path $fixture.Plan 'assets\requirements.md') 'Changed protected requirement.'
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Match 'criteria|Requirements'
        $result.Intent | Should -Match 'Show one authorized local result'
    }

    It 'test:CanvasPlanScopeAndBaseline reads archived history without claiming live work' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'archived') -SourceOnly
        $archive = Join-Path $fixture.Root 'docs\implementation-plans\archived'
        [void](New-Item -ItemType Directory $archive)
        Move-Item -LiteralPath $fixture.Plan -Destination $archive
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'docs') | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Archive fixture') | Out-Null
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.IsArchived | Should -BeTrue
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Intent | Should -Match 'Show one authorized local result'
    }

    It 'test:CanvasPlanScopeAndBaseline refuses a linked asset directory outside the plan' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'confined') -SourceOnly
        $assets = Join-Path $fixture.Plan 'assets'
        $outside = Join-Path $TestDrive 'outside-assets'
        Move-Item -LiteralPath $assets -Destination $outside
        [void](New-Item -ItemType Junction -Path $assets -Target $outside)
        try {
            { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw
        }
        finally {
            Remove-Item -LiteralPath $assets -Force
        }
    }

    It 'test:CanvasSessionOverviewOpen scopes the bare and selected-plan status views and refreshes both' {
        Test-CanvasSessionOverview session-overview-open
    }

    It 'test:CanvasSessionOverviewScope nests verified descendants and separates session and plan freshness' {
        Test-CanvasSessionOverview session-overview-scope
    }

    It 'test:CanvasSessionOverviewAgentCards shows compact summaries, scoped credits, and focused agent details' {
        Test-CanvasSessionOverview session-overview-agent-cards
    }

    It 'test:CanvasAutoOpen honors the personal preference and keeps plan selection' {
        Test-CanvasSessionOverview auto-open
    }

    It 'test:CanvasActivity samples read-only APIs, reconciles marks and preserves auto-refresh state' {
        $output = & node $nodeFixture activity $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasActivity explicitly selects confined recorded journals without accepting them' {
        $owner = New-CanvasOwnerFixture recorded-run -NoIntegration
        try {
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $selected = & $reader -RepoRoot $owner.Fixture.Root -PlanId abc123 -RunId canvas | ConvertFrom-Json
            $selected.RunError | Should -BeNullOrEmpty
            $selected.Run.EventCount | Should -Be 3
            $selected.Run.CriteriaMatches | Should -BeTrue
            $selected.Run.Assignments.SessionId | Should -Not -Contain 'child-gate'
            $selected.Execution | Should -BeNullOrEmpty
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasActivity reads confined ordinary App decision history without run attribution' {
        $owner = New-CanvasOwnerFixture app-history -NoIntegration
        $historyPath = Join-Path $owner.Fixture.Plan 'assets\unattended-decissions.md'
        $text = @'
# Unattended execution decisions

## 1.3: LOG-ONLY DECISION

- Choice: Use the existing confined reader.
- Rationale: Preserve plan scope, even when the selected journal is named canvas.
- Consequence: No new writer or run attribution.

<script>alert("not executable")</script>

```requirement-disposition
{"RequirementId":"REQ-1","StepId":"1.3","Branch":"delivered","DecidingRole":"operator","Reason":"Recorded choice","Consequence":"History only"}
```
'@
        try {
            Set-Content -LiteralPath $historyPath -Value $text -NoNewline
            $before = (Get-FileHash $historyPath).Hash
            $journalBefore = (Get-FileHash $owner.Journal.Path).Hash
            $statusBefore = Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')
            $noRun = & $reader -RepoRoot $owner.Fixture.Root -PlanId abc123 | ConvertFrom-Json
            $noRun.AppDecisionHistory.Text | Should -BeExactly $text
            $noRun.AppDecisionHistory.Error | Should -BeNullOrEmpty
            $noRun.Run | Should -BeNullOrEmpty
            $noRun.Execution | Should -BeNullOrEmpty
            $selected = & $reader -RepoRoot $owner.Fixture.Root -PlanId abc123 -RunId canvas | ConvertFrom-Json
            $selected.AppDecisionHistory.Source | Should -BeExactly 'assets/unattended-decissions.md'
            $selected.AppDecisionHistory.Text | Should -BeExactly $text
            $selected.AppDecisionHistory.PSObject.Properties.Name | Should -Not -Contain RunId
            $selected.Run.EventCount | Should -Be 3
            ($selected.Run | ConvertTo-Json -Depth 8) | Should -Not -Match 'LOG-ONLY DECISION'
            $selected.Execution | Should -BeNullOrEmpty
            $snapshot = Join-Path $TestDrive 'app-history.json'
            $selected | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $snapshot
            $output = & node $nodeFixture app-decision-history $package $snapshot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
            (Get-FileHash $historyPath).Hash | Should -BeExactly $before
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $journalBefore
            (Invoke-IntentFixtureGit $owner.Fixture.Root @('status', '--porcelain')) | Should -BeExactly $statusBefore
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasActivity shows missing optional files as empty states without read errors' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'missing-canvas-files') -SourceOnly
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'assets\intent.md')
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $missing = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $missing.AppDecisionHistory.Missing | Should -BeTrue
        $missing.AppDecisionHistory.Error | Should -BeNullOrEmpty
        $missing.AppDecisionHistory.Text | Should -BeNullOrEmpty
        $missing.Intent | Should -BeNullOrEmpty
        $missing.IntentError | Should -BeNullOrEmpty
        $missing.Planning.Plan.Text | Should -Not -BeNullOrEmpty
        $snapshot = Join-Path $TestDrive 'missing-canvas-files.json'
        $missing | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $snapshot
        $output = & node $nodeFixture missing-optional-files $package $snapshot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
        Test-Path -LiteralPath (Join-Path $fixture.Plan 'assets\unattended-decissions.md') | Should -BeFalse
    }

    It 'test:CanvasActivity preserves journal and plan sources on ordinary App history read and parse errors' {
        $owner = New-CanvasOwnerFixture app-history-errors -NoIntegration
        $historyPath = Join-Path $owner.Fixture.Plan 'assets\unattended-decissions.md'
        try {
            Set-Content -LiteralPath $historyPath -Value '# Execution decisions'
            $journalBefore = (Get-FileHash $owner.Journal.Path).Hash
            $lock = [IO.File]::Open($historyPath, 'Open', 'ReadWrite', 'None')
            try {
                $unreadable = & $reader -RepoRoot $owner.Fixture.Root -PlanId abc123 -RunId canvas | ConvertFrom-Json
                $unreadable.AppDecisionHistory.Error | Should -Match 'Ordinary App decision history could not be read'
                $unreadable.AppDecisionHistory.Text | Should -BeNullOrEmpty
                $unreadable.Run.EventCount | Should -Be 3
            }
            finally { $lock.Dispose() }
            $badText = '```requirement-disposition' + "`n{broken}`n" + '```'
            Set-Content -LiteralPath $historyPath -Value $badText -NoNewline
            $bad = & $reader -RepoRoot $owner.Fixture.Root -PlanId abc123 -RunId canvas | ConvertFrom-Json
            $bad.AppDecisionHistory.Error | Should -Not -BeNullOrEmpty
            $bad.AppDecisionHistory.Text | Should -BeNullOrEmpty
            $bad.Run.EventCount | Should -Be 3
            $bad.Planning.Plan.Text | Should -Not -BeNullOrEmpty
            [IO.File]::ReadAllText($historyPath) | Should -BeExactly $badText
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $journalBefore
        }
        finally {
            Invoke-IntentFixtureGit $owner.Fixture.Root @('worktree', 'remove', '--force', $owner.Fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasActivity rejects empty, interrupted and undecodable ordinary App history' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'invalid-app-history') -SourceOnly
        $historyPath = Join-Path $fixture.Plan 'assets\unattended-decissions.md'
        foreach ($badText in @('', ('```requirement-disposition' + "`n{"), ('```requirement-disposition' + "`n[]`n" + '```'))) {
            Set-Content -LiteralPath $historyPath -Value $badText -NoNewline
            $bad = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            $bad.AppDecisionHistory.Error | Should -Not -BeNullOrEmpty
            $bad.AppDecisionHistory.Text | Should -BeNullOrEmpty
            $bad.Planning.Plan.Text | Should -Not -BeNullOrEmpty
            [IO.File]::ReadAllText($historyPath) | Should -BeExactly $badText
        }
        [IO.File]::WriteAllBytes($historyPath, [byte[]]@(0xc3, 0x28))
        $invalidEncoding = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $invalidEncoding.AppDecisionHistory.Error | Should -Not -BeNullOrEmpty
        $invalidEncoding.AppDecisionHistory.Text | Should -BeNullOrEmpty
    }

    It 'test:CanvasActivity refuses linked and oversized ordinary App history without reading outside the plan' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'unsafe-app-history') -SourceOnly
        $historyPath = Join-Path $fixture.Plan 'assets\unattended-decissions.md'
        $outside = Join-Path $TestDrive 'outside-history.md'
        Set-Content -LiteralPath $outside -Value 'OUTSIDE HISTORY MUST NOT BE READ'
        [void](New-Item -ItemType HardLink -Path $historyPath -Target $outside)
        $before = (Get-FileHash $outside).Hash
        $unsafe = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $unsafe.AppDecisionHistory.Error | Should -Match 'single-link regular file'
        $unsafe.AppDecisionHistory.Text | Should -BeNullOrEmpty
        $unsafe.Planning.Plan.Text | Should -Not -BeNullOrEmpty
        ($unsafe | ConvertTo-Json -Depth 10) | Should -Not -Match 'OUTSIDE HISTORY MUST NOT BE READ'
        (Get-FileHash $outside).Hash | Should -BeExactly $before
        Remove-Item -LiteralPath $historyPath
        Set-Content -LiteralPath $historyPath -Value ('x' * 65537) -NoNewline
        $oversized = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $oversized.AppDecisionHistory.Error | Should -Match 'bounded metadata limit'
        $oversized.AppDecisionHistory.Text | Should -BeNullOrEmpty
    }

    It 'test:CanvasActivity refuses an interrupted recorded journal without losing plan documents' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'broken-recorded-run') -SourceOnly
        Set-Content -LiteralPath (Join-Path $fixture.Plan 'assets\coordination-broken.jsonl') -Value '{"interrupted":' -NoNewline
        $broken = & $reader -RepoRoot $fixture.Root -PlanId abc123 -RunId broken | ConvertFrom-Json
        $broken.Run | Should -BeNullOrEmpty
        $broken.RunError | Should -Match 'interrupted tail'
        $broken.Planning.Plan.Text | Should -Not -BeNullOrEmpty
    }

    It 'test:CanvasActivity observes worker progress without merging and refuses the primary checkout' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'worker-checklist') -Recovery
        try {
            $relative = [IO.Path]::GetRelativePath($fixture.Root, (Join-Path $fixture.Plan 'plan.md'))
            $workerPlan = Join-Path $fixture.Worker $relative
            Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
            $parent = Get-Content (Join-Path $fixture.Plan 'plan.md') -Raw
            $snapshot = & $reader -RepoRoot $fixture.Worker -PlanId abc123 -WorkerOwnerRoot $fixture.Root | ConvertFrom-Json
            ($snapshot.Steps | Where-Object Id -EQ '1.3').Status | Should -BeExactly x
            (Get-Content (Join-Path $fixture.Plan 'plan.md') -Raw) | Should -BeExactly $parent
            { & $reader -RepoRoot $fixture.Root -PlanId abc123 -WorkerOwnerRoot $fixture.Worker } |
                Should -Throw '*not the primary checkout*'
        }
        finally {
            Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $fixture.Worker) | Out-Null
        }
    }

    It 'test:CanvasHumanPlanReferences renders canonical ID plus slug and disables active content' {
        $output = & node $nodeFixture references $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasSavedReviewsIndependent renders saved content once outside structured run filters' {
        $output = & node $nodeFixture saved-reviews $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasReviewHistoryBoundedView selects recent files within the existing byte budget' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'bounded-reviews') -SourceOnly
        $historyScript = Join-Path $package 'skills\planning-execution-canvas\scripts\ReviewHistory.ps1'
        $previousHome = $env:COPILOT_HOME
        try {
            $env:COPILOT_HOME = Join-Path $TestDrive 'bounded-review-home'
            function Save-BoundedReview($Entry) {
                & $historyScript -RepoRoot $fixture.Root -EntryJson ($Entry | ConvertTo-Json -Depth 6)
            }
            $seed = Save-BoundedReview @{
                Action = 'start'; Id = 'recent-01'; Kind = 'cr'; Title = 'Fixture'; Scope = 'Local'; Source = $fixture.Base
            }
            $directory = Split-Path -Parent $seed.Path
            $time = [DateTime]::UtcNow.AddDays(-2)
            $padding = ' ' * 1MB
            function Write-FullReview($Id, $Kind, [DateTime]$FileUpdate) {
                $json = [ordered]@{
                    Version = 1; Id = $Id; Kind = $Kind; Title = $Id; Scope = 'Local'; Source = $fixture.Base
                    StartedAt = '2000-01-01T00:00:00Z'; UpdatedAt = '2000-01-01T00:00:00Z'
                    Status = 'running'; Verdict = $null; Report = $null; Findings = @(); Decisions = @()
                } | ConvertTo-Json -Compress
                $path = Join-Path $directory "$Id.json"
                [IO.File]::WriteAllText($path, $json + $padding.Substring($json.Length))
                [IO.File]::SetLastWriteTimeUtc($path, $FileUpdate)
            }
            function Measure-ReviewBytes($History) {
                ($History.Runs | ForEach-Object { (Get-Item -LiteralPath (Join-Path $directory "$($_.Id).json")).Length } |
                    Measure-Object -Sum).Sum
            }
            $recentIds = @(7..1 | ForEach-Object { 'recent-{0:00}' -f $_ })
            for ($i = 1; $i -le 7; $i++) {
                Write-FullReview ('recent-{0:00}' -f $i) cr $time.AddMinutes($i)
            }
            $below = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $below.Error | Should -BeNullOrEmpty
            $below.TotalCount | Should -Be 7
            $below.OmittedCount | Should -Be 0
            ($below.Runs.Id -join ' ') | Should -BeExactly ($recentIds -join ' ')
            (Measure-ReviewBytes $below) | Should -Be 7MB

            Write-FullReview 'tie-z' cr $time
            $exact = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $exact.Error | Should -BeNullOrEmpty
            $exact.TotalCount | Should -Be 8
            $exact.OmittedCount | Should -Be 0
            $exact.Runs.Count | Should -Be 8
            (Measure-ReviewBytes $exact) | Should -Be 8MB

            $emptyPath = Join-Path $directory 'older-empty.json'
            [IO.File]::WriteAllText($emptyPath, '')
            [IO.File]::SetLastWriteTimeUtc($emptyPath, $time.AddMinutes(-1))
            $empty = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $empty.Error | Should -Match '^Review history unavailable:'
            $empty.Runs.Count | Should -Be 0
            (Get-Item -LiteralPath $emptyPath).Length | Should -Be 0
            [IO.File]::WriteAllText($emptyPath, ' ' * (1MB + 1))
            [IO.File]::SetLastWriteTimeUtc($emptyPath, $time.AddMinutes(-1))
            $oversizedOmitted = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $oversizedOmitted.Error | Should -BeNullOrEmpty
            $oversizedOmitted.TotalCount | Should -Be 9
            $oversizedOmitted.OmittedCount | Should -Be 1
            (Measure-ReviewBytes $oversizedOmitted) | Should -Be 8MB
            Remove-Item -LiteralPath $emptyPath

            Write-FullReview 'tie-a' dr $time
            $old = Save-BoundedReview @{
                Action = 'start'; Id = 'old-run'; Kind = 'cr'; Title = 'Recently reassessed'; Scope = 'Local'; Source = $fixture.Base
            }
            Save-BoundedReview @{
                Action = 'result'; Id = $old.Id; Verdict = 'findings'; Report = 'Original report'
                Findings = @(@{ Id = 'F1'; Text = 'Old finding' })
            } | Out-Null
            [IO.File]::SetLastWriteTimeUtc($old.Path, $time.AddDays(-1))
            $saved = New-Item -ItemType Directory -Path (Join-Path $fixture.Plan 'assets\reviews')
            Set-Content -LiteralPath (Join-Path $saved.FullName 'phase-1.md') '# BOUNDED SAVED REPORT'
            $omittedDirectory = Join-Path $directory 'older-directory.json'
            [void](New-Item -ItemType Directory -Path $omittedDirectory)
            [IO.Directory]::SetLastWriteTimeUtc($omittedDirectory, $time.AddDays(-2))
            $before = @(Get-ChildItem -LiteralPath $directory -File | Get-FileHash)
            $over = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            $over.Reviews.Error | Should -BeNullOrEmpty
            $over.Reviews.TotalCount | Should -Be 10
            $over.Reviews.OmittedCount | Should -Be 2
            $over.Reviews.Directory | Should -BeExactly $directory
            ($over.Reviews.Runs.Id -join ' ') | Should -BeExactly (($recentIds + 'tie-a') -join ' ')
            (Measure-ReviewBytes $over.Reviews) | Should -Be 8MB
            Compare-Object $before @(Get-ChildItem -LiteralPath $directory -File | Get-FileHash) -Property Path, Hash |
                Should -BeNullOrEmpty
            (Get-Item -LiteralPath $omittedDirectory).PSIsContainer | Should -BeTrue
            Remove-Item -LiteralPath $omittedDirectory

            $omittedPath = Join-Path $directory 'tie-z.json'
            [IO.File]::WriteAllText($omittedPath, '{broken')
            [IO.File]::SetLastWriteTimeUtc($omittedPath, $time)
            $omitted = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $omitted.Error | Should -BeNullOrEmpty
            $omitted.OmittedCount | Should -Be 2
            ($omitted.Runs.Id -join ' ') | Should -BeExactly ($over.Reviews.Runs.Id -join ' ')

            Save-BoundedReview @{
                Action = 'decision'; Id = $old.Id; FindingId = 'F1'; Actor = 'agent'; Outcome = 'fixed'; Reason = 'Follow-up proof'
            } | Out-Null
            $updated = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $updated.Error | Should -BeNullOrEmpty
            $updated.OmittedCount | Should -Be 2
            ($updated.Runs.Id -join ' ') | Should -BeExactly ((@('old-run') + $recentIds) -join ' ')
            $updated.Runs[0].Decisions[0].Reason | Should -BeExactly 'Follow-up proof'
            (Measure-ReviewBytes $updated) | Should -BeLessThan 8MB

            # Move the omitted corrupt file to the front, then exercise the other selected-record guards.
            [IO.File]::SetLastWriteTimeUtc($omittedPath, [DateTime]::UtcNow.AddHours(1))
            $corrupt = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            [IO.File]::WriteAllText($omittedPath, ('{"token":"\u0067hp_' + ('a' * 36) + '"}'))
            [IO.File]::SetLastWriteTimeUtc($omittedPath, [DateTime]::UtcNow.AddHours(1))
            $secret = & $historyScript -RepoRoot $fixture.Root -ReadOnly
            $secret.Error | Should -Match 'Sensitive review history was withheld'
            $secret.Runs.Count | Should -Be 0
            Remove-Item -LiteralPath $omittedPath
            [void](New-Item -ItemType Directory -Path $omittedPath)
            [IO.Directory]::SetLastWriteTimeUtc($omittedPath, [DateTime]::UtcNow.AddHours(1))
            $unsafe = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            $unsafe.Reviews.Error | Should -Match 'regular files and directories'
            foreach ($failed in $corrupt, $unsafe) {
                $failed.Reviews.Error | Should -Match '^Review history unavailable:'
                $failed.Reviews.Runs.Count | Should -Be 0
                $failed.Planning.Plan.Text | Should -Match 'One running implementation'
                $failed.SavedReviews[0].Text | Should -Match 'BOUNDED SAVED REPORT'
            }
            $snapshot = Join-Path $TestDrive 'bounded-reviews.json'
            @{ Untruncated = @($below, $exact); Over = $over; Failed = @($corrupt, $unsafe) } |
                ConvertTo-Json -Depth 14 | Set-Content -LiteralPath $snapshot
            $output = & node $nodeFixture bounded-review-history $package $snapshot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
        }
        finally { $env:COPILOT_HOME = $previousHome }
    }

    It 'test:CanvasReviewHistory retains every result and decision without changing reviewed source' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'reviews') -SourceOnly
        $historyScript = Join-Path $package 'skills\planning-execution-canvas\scripts\ReviewHistory.ps1'
        $previousHome = $env:COPILOT_HOME
        try {
            $env:COPILOT_HOME = Join-Path $TestDrive 'review-home'
            function Save-Review($Entry) {
                & $historyScript -RepoRoot $fixture.Root -PlanId abc123 -SessionId fixture-session `
                    -EntryJson ($Entry | ConvertTo-Json -Depth 10)
            }
            $saved = Join-Path $fixture.Plan 'assets\reviews'
            [void](New-Item -ItemType Directory $saved)
            Set-Content (Join-Path $saved 'phase-1.md') '# LEGACY SAVED REPORT'
            $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
            Save-Review @{ Action = 'start'; Id = 'design-one'; Kind = 'dr'; Title = 'Design boundaries'; Scope = 'Draft boundary'; Source = $fixture.Base } |
                Select-Object -ExpandProperty Id | Should -BeExactly design-one
            Save-Review @{
                Action = 'result'; Id = 'design-one'; Verdict = 'findings'
                Report = "# FULL DR RESULT`n`n<script>unsafe()</script>`n[link](command:danger)"
                Findings = @(
                    @{ Id = 'F1'; Text = 'Choice changed over time' }
                    @{ Id = 'F2'; Text = 'Rejected finding retained' }
                    @{ Id = 'F3'; Text = 'Explicit operator choice needed' }
                    @{ Id = 'F4'; Text = 'Not assessed yet' }
                )
            } | Out-Null
            Save-Review @{ Action = 'decision'; Id = 'design-one'; FindingId = 'F1'; Actor = 'agent'; Outcome = 'deferred'; Reason = 'Earlier agent reason' } | Out-Null
            Save-Review @{ Action = 'decision'; Id = 'design-one'; FindingId = 'F1'; Actor = 'operator'; Outcome = 'accepted'; Reason = 'Later explicit operator choice'; Reference = 'Fixture explicit answer' } | Out-Null
            Save-Review @{ Action = 'decision'; Id = 'design-one'; FindingId = 'F2'; Actor = 'agent'; Outcome = 'rejected'; Reason = 'Existing guard disproves the trigger' } | Out-Null
            Save-Review @{ Action = 'decision'; Id = 'design-one'; FindingId = 'F3'; Actor = 'agent'; Outcome = 'needs-operator'; Reason = 'Changes confirmed behavior' } | Out-Null
            Save-Review @{ Action = 'start'; Id = 'code-clean'; Kind = 'cr'; Title = 'Code review'; Scope = 'Changed files'; Source = $fixture.Base } | Out-Null
            Save-Review @{ Action = 'result'; Id = 'code-clean'; Verdict = 'clean'; Report = 'No findings in the selected scope.'; Findings = @() } | Out-Null
            Save-Review @{ Action = 'start'; Id = 'code-unfinished'; Kind = 'cr'; Title = 'Interrupted review'; Scope = 'Another risk'; Source = $fixture.Base } | Out-Null
            $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            $result.Reviews.Error | Should -BeNullOrEmpty
            $result.Reviews.Runs.Count | Should -Be 3
            $design = $result.Reviews.Runs | Where-Object Id -EQ design-one
            $design.Findings.Count | Should -Be 4
            $design.Decisions.Count | Should -Be 4
            $design.Decisions[0].Reason | Should -BeExactly 'Earlier agent reason'
            $design.Decisions[1].Actor | Should -BeExactly operator
            ($result.Reviews.Runs | Where-Object Id -EQ code-unfinished).Status | Should -BeExactly running
            $inventory = & $reader -RepoRoot $fixture.Root -ListPlans | ConvertFrom-Json
            $inventory.Reviews.Runs.Count | Should -Be 3
            $inventory.Reviews.Runs.Findings.Text | Should -Contain 'Rejected finding retained'
            $snapshot = Join-Path $TestDrive 'reviews.json'
            $result | ConvertTo-Json -Depth 14 | Set-Content $snapshot
            $output = & node $nodeFixture review-history $package $snapshot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
            (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
        }
        finally { $env:COPILOT_HOME = $previousHome }
    }

    It 'test:CanvasReviewHistory native tool retains large reports and refuses replacement' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'review-tool') -SourceOnly
        $previousHome = $env:COPILOT_HOME
        try {
            $env:COPILOT_HOME = Join-Path $TestDrive 'review-tool-home'
            $snapshot = Join-Path $TestDrive 'review-tool.json'
            @{
                Root = $fixture.Root
                PlanId = 'abc123'
                Baseline = @{ BaselineCommit = $fixture.Base }
            } | ConvertTo-Json -Depth 3 | Set-Content $snapshot
            $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
            $output = & node $nodeFixture review-history-tool $package $snapshot 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            Write-Host ($output -join "`n")
            (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
        }
        finally { $env:COPILOT_HOME = $previousHome }
    }

    It 'test:CanvasReviewHistory refuses invalid updates and exposes corrupt history separately' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'review-errors') -SourceOnly
        $historyScript = Join-Path $package 'skills\planning-execution-canvas\scripts\ReviewHistory.ps1'
        $previousHome = $env:COPILOT_HOME
        try {
            $env:COPILOT_HOME = Join-Path $TestDrive 'review-errors-home'
            $start = & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'start'; Kind = 'cr'; Title = 'Boundary check'; Scope = 'Local change'; Source = $fixture.Base
            } | ConvertTo-Json)
            $before = (Get-FileHash $start.Path).Hash
            { & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'result'; Id = $start.Id; Verdict = 'clean'; Report = 'Contradictory result'
                Findings = @(@{ Id = 'F1'; Text = 'An actual finding' })
            } | ConvertTo-Json -Depth 5) } | Should -Throw '*verdict*'
            { & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'decision'; Id = $start.Id; FindingId = 'missing'; Actor = 'operator'; Outcome = 'accepted'; Reason = 'No matching finding'
            } | ConvertTo-Json) } | Should -Throw '*existing finding*'
            { & $historyScript -RepoRoot $fixture.Root -EntryJson '{"Action":"start","Id":"../escape","Kind":"dr"}' } |
                Should -Throw '*Invalid review ID*'
            { & $historyScript -RepoRoot $fixture.Root -EntryJson (
                '{"Action":"result","Id":"' + $start.Id + '","Verdict":"clean","Report":"\u0067hp_' +
                ('a' * 36) + '","Findings":[]}') } | Should -Throw '*Sensitive review history*'
            (Get-FileHash $start.Path).Hash | Should -BeExactly $before
            & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'result'; Id = $start.Id; Verdict = 'incomplete'; Report = 'Reviewer unavailable'; Findings = @()
            } | ConvertTo-Json) | Out-Null
            { & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'result'; Id = $start.Id; Verdict = 'clean'; Report = 'Not a new review'; Findings = @()
            } | ConvertTo-Json) } | Should -Throw '*cannot be replaced*'
            Set-Content $start.Path '{broken'
            $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
            $result.Reviews.Error | Should -Match 'Review history unavailable'
            $result.Reviews.Runs.Count | Should -Be 0
            $result.Planning.Plan.Text | Should -Match '#'
        }
        finally { $env:COPILOT_HOME = $previousHome }
    }

    It 'test:CanvasReviewHistory shares linked-worktree history but not another repository' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'review-sharing') -SourceOnly
        $other = New-IntentFixture -Root (Join-Path $TestDrive 'review-other') -SourceOnly
        $historyScript = Join-Path $package 'skills\planning-execution-canvas\scripts\ReviewHistory.ps1'
        $previousHome = $env:COPILOT_HOME
        $worker = Join-Path $TestDrive 'review-linked-worktree'
        try {
            $env:COPILOT_HOME = Join-Path $TestDrive 'review-sharing-home'
            $record = & $historyScript -RepoRoot $fixture.Root -EntryJson (@{
                Action = 'start'; Kind = 'dr'; Title = 'Shared review'; Scope = 'Draft'; Source = $fixture.Base
            } | ConvertTo-Json)
            Invoke-IntentFixtureGit $fixture.Root @('worktree', 'add', '--detach', $worker, $fixture.Base) | Out-Null
            $shared = & $historyScript -RepoRoot $worker -ReadOnly
            $shared.Runs[0].Id | Should -BeExactly $record.Id
            (& $historyScript -RepoRoot $other.Root -ReadOnly).Runs.Count | Should -Be 0
            $bytes = [IO.File]::ReadAllBytes($record.Path)
            try {
                [IO.File]::WriteAllText($record.Path, ('{"token":"' + 'ghp_' + ('a' * 36) + '"}'))
                (& $historyScript -RepoRoot $worker -ReadOnly).Error | Should -Match 'Sensitive review history'
            }
            finally { [IO.File]::WriteAllBytes($record.Path, $bytes) }
        }
        finally {
            $env:COPILOT_HOME = $previousHome
            if (Test-Path -LiteralPath $worker) {
                Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $worker) | Out-Null
            }
        }
    }

    It 'test:CanvasPlanningProjection shows recorded context without approving mutable RFC or capture' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        $capture = @'
Selected wording: "Show one result"; interpretation: preserve the existing local proof.
Open question: Should the proof include a second result?
Owner: /cip original planning conversation. Affected: REQ-1, DEC-1.
Disposition: open. No answer or approval recorded.
Earlier question: Should the host publish? Disposition: resolved by DEC-1.
'@
        $design = @'
# RFC
Mutable explanation, not a confirmed promise.
```mermaid
flowchart LR
  Caller --> Owner
  click Owner "javascript:alert(1)"
```
<script>globalThis.compromised=true</script>
[execute](command:danger)
'@
        Set-Content (Join-Path $logs 'capture.md') $capture -NoNewline
        Set-Content (Join-Path $fixture.Plan 'assets\design.md') $design -NoNewline
        Set-Content (Join-Path $fixture.Plan 'assets\domain.md') '# Domain context'
        Set-Content (Join-Path $fixture.Plan 'assets\references.md') '# Supporting references'
        $planPath = Join-Path $fixture.Plan 'plan.md'
        Set-Content $planPath ((Get-Content $planPath -Raw).Replace('[ ] 1.1', '[x] 1.1').Replace('[ ] 1.2', '[~] 1.2') +
            "`n## Phase 2: Completed slice`n`n- [x] 2.1 Delivered slice ``S```n`n## Phase 3: Empty phase`n")
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Planning.Capture.Source | Should -BeExactly 'assets/logs/capture.md'
        $result.Planning.Capture.Text | Should -BeExactly $capture
        $result.Planning.Design.Text | Should -BeExactly $design
        $result.Planning.Plan.Source | Should -BeExactly 'plan.md'
        $result.Planning.Plan.Text | Should -BeExactly (Get-Content (Join-Path $fixture.Plan 'plan.md') -Raw)
        $result.Planning.Risks.Text | Should -BeExactly (Get-Content (Join-Path $fixture.Plan 'assets\risks.md') -Raw)
        $result.Planning.Domain.Text | Should -Match '# Domain context'
        $result.Planning.References.Text | Should -Match '# Supporting references'
        $result.Phases.Count | Should -Be 3
        $result.Phases[0].Total | Should -Be 3
        $result.Phases[0].Completed | Should -Be 1
        $result.Phases[1].Completed | Should -Be 1
        $result.Phases[2].Total | Should -Be 0
        $result.Planning.Decisions.Text | Should -Match 'DEC-1: Trust the local worker; only host publishes'
        $result.ReturnReferences.Id | Should -Contain 'DEC-1'
        $result.ReturnReferences.Id | Should -Contain 'REQ-1'
        $result.ReturnReferences.Id | Should -Not -Contain 'REQ-99'
        $snapshot = Join-Path $TestDrive 'planning.json'
        $result | ConvertTo-Json -Depth 10 | Set-Content $snapshot
        $output = & node $nodeFixture planning $package $snapshot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
        (Get-Content (Join-Path $logs 'capture.md') -Raw) | Should -BeExactly $capture
        (Get-Content (Join-Path $fixture.Plan 'assets\design.md') -Raw) | Should -BeExactly $design
    }

    It 'test:CanvasPlanningProjection keeps unverified decisions and missing follow-ups distinct' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-unverified') -SourceOnly
        Add-Content (Join-Path $fixture.Plan 'assets\decisions.md') '- DEC-2: Proposed, unconfirmed change.'
        $before = Invoke-IntentFixtureGit $fixture.Root @('diff', 'HEAD', '--')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Not -BeNullOrEmpty
        $result.Planning.Decisions.Text | Should -Match 'DEC-2: Proposed, unconfirmed change'
        $result.Planning.Capture.Text | Should -BeNullOrEmpty
        $result.Planning.Capture.Source | Should -BeNullOrEmpty
        $result.Planning.Design.Text | Should -BeNullOrEmpty
        (Invoke-IntentFixtureGit $fixture.Root @('diff', 'HEAD', '--')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanningProjection uses legacy capture and inline decision references' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-legacy') -SourceOnly
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'assets\requirements.md')
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'assets\decisions.md')
        Add-Content (Join-Path $fixture.Plan 'plan.md') @'

## Requirements
| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Exact context | Observe source | 1.1 |

## Decisions
- **DEC-7 - Recorded choice:** Preserve the original owner.
```text
- DEC-99: An example is not a recorded decision.
```
'@
        Set-Content (Join-Path $fixture.Plan 'capture.md') 'Open question: Which proof? Affected: REQ-1. Disposition: open.'
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Planning.Capture.Source | Should -BeExactly 'capture.md'
        $result.Planning.Capture.Text | Should -Match 'Which proof'
        $result.Planning.Decisions.Source | Should -BeExactly 'plan.md ## Decisions'
        $result.ReturnReferences.Id | Should -Contain 'DEC-7'
        $result.ReturnReferences.Id | Should -Contain 'REQ-1'
        $result.ReturnReferences.Id | Should -Not -Contain 'DEC-99'
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanningProjection refuses split capture and linked capture scope' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-scope') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        Set-Content (Join-Path $logs 'capture.md') 'Current recap.'
        Set-Content (Join-Path $fixture.Plan 'capture.md') 'Conflicting recap.'
        { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw '*both*'
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'capture.md')
        $outside = Join-Path $TestDrive 'outside-capture'
        Move-Item -LiteralPath $logs -Destination $outside
        [void](New-Item -ItemType Junction -Path $logs -Target $outside)
        try {
            { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw
        }
        finally {
            Remove-Item -LiteralPath $logs -Force
        }
    }

    It 'test:CanvasPlanningProjection withholds sensitive capture without hiding other records' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-sensitive') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        $sensitive = '-----BEGIN ' + 'PRIVATE KEY-----' + "`nfixture`n" + '-----END ' + 'PRIVATE KEY-----'
        Set-Content (Join-Path $logs 'capture.md') $sensitive -NoNewline
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Planning.Capture.Text | Should -BeNullOrEmpty
        $result.Planning.Capture.Error | Should -Match 'Capture withheld'
        $result.Planning.Decisions.Text | Should -Match 'DEC-1'
        $result.Baseline.Status | Should -BeExactly ready
        (Get-Content (Join-Path $logs 'capture.md') -Raw) | Should -BeExactly $sensitive
    }

    It 'test:CanvasPlanningReturn exposes only copyable ordinary references without submission' {
        $output = & node $nodeFixture return $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasReadOnlyBoundary refreshes selected plan files and marks a failed read stale' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'refresh-plan') -SourceOnly
        $output = & node $nodeFixture boundary-plan $package $fixture.Root $fixture.Plan 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) |
            Should -Match '^M .+/assets/decisions\.md$'
    }

    It 'test:CanvasReadOnlyBoundary revalidates only the selected run and drops transfers on reconnect' {
        $output = & node $nodeFixture boundary-lifecycle $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:PlanningCanvas.DocumentQuestion queues a contextual request with compact display and protects unsent drafts' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'document-question') -SourceOnly
        $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
            Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
        }
        $output = & node $nodeFixture document-question $package $fixture.Root $fixture.Plan $sdkRoot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeNullOrEmpty
    }

    It 'test:CanvasNativePackage input-free omitted requires explicit choice and rejects stale selection' {
        Test-CanvasSelector omitted
    }

    It 'test:CanvasNativePackage input-free empty resets selection on rehydrate' {
        Test-CanvasSelector empty
    }

    It 'test:CanvasNativePackage input-free null requires explicit choice' {
        Test-CanvasSelector null
    }

    It 'test:CanvasNativePackage selection switches clear owner transfers and expose inventory errors' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'selector-switch') -SourceOnly
        $output = & node $nodeFixture selector-switch $package $fixture.Root 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        $output = & node $nodeFixture selector-errors $package $fixture.Root 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasNativePackage inventory contains identities only and retains archived plans' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'inventory') -SourceOnly
        $result = & $reader -RepoRoot $fixture.Root -ListPlans | ConvertFrom-Json
        $result.Status | Should -BeExactly ready
        $result.Plans.Count | Should -Be 1
        $result.Plans[0].PlanId | Should -BeExactly abc123
        $result.Plans[0].Slug | Should -BeExactly intent
        ($result | ConvertTo-Json -Depth 4) | Should -Not -Match 'Show one authorized|Execution|planning-confirmed'
        $archive = Join-Path $fixture.Root 'docs\implementation-plans\archived'
        New-Item -ItemType Directory $archive | Out-Null
        Move-Item -LiteralPath $fixture.Plan -Destination $archive
        $result = & $reader -RepoRoot $fixture.Root -ListPlans | ConvertFrom-Json
        $result.Plans[0].IsArchived | Should -BeTrue
        $result.Plans.Count | Should -Be 1
    }

    It 'test:CanvasNativePackage inventory distinguishes missing empty and inaccessible enumeration' {
        $root = Join-Path $TestDrive 'empty-corpus'
        New-Item -ItemType Directory $root | Out-Null
        (& $reader -RepoRoot $root -ListPlans | ConvertFrom-Json).Status | Should -BeExactly missing
        $corpus = Join-Path $root 'docs\implementation-plans'
        New-Item -ItemType Directory $corpus -Force | Out-Null
        (& $reader -RepoRoot $root -ListPlans | ConvertFrom-Json).Status | Should -BeExactly empty
        Mock Get-ChildItem { throw [UnauthorizedAccessException]::new('Fixture enumeration denied.') } `
            -ParameterFilter { $LiteralPath -like '*empty-corpus*implementation-plans' }
        $result = & $reader -RepoRoot $root -ListPlans | ConvertFrom-Json
        $result.Status | Should -BeExactly inaccessible
        $result.Detail | Should -Match 'Fixture enumeration denied'
        { & $reader -RepoRoot $root -PlanId abc123 } | Should -Throw '*Fixture enumeration denied*'
    }

    It 'test:CanvasPlanScopeAndBaseline confines corpus and candidate before inventory or direct metadata reads' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'linked-inventory') -SourceOnly
        $corpus = Join-Path $fixture.Root 'docs\implementation-plans'
        $archive = Join-Path $corpus 'archived'
        New-Item -ItemType Directory $archive | Out-Null
        $archivedPlan = Join-Path $archive (Split-Path $fixture.Plan -Leaf)
        Copy-Item -LiteralPath $fixture.Plan -Destination $archivedPlan -Recurse
        foreach ($target in @($fixture.Plan, $archivedPlan, $archive, $corpus)) {
            $outside = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            Move-Item -LiteralPath $target -Destination $outside
            New-Item -ItemType Junction -Path $target -Target $outside | Out-Null
            try {
                $result = & $reader -RepoRoot $fixture.Root -ListPlans | ConvertFrom-Json
                $result.Status | Should -BeExactly unsafe
                $result.Plans.Count | Should -Be 0
                { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw '*not a regular directory*'
            }
            finally {
                Remove-Item -LiteralPath $target -Force
                Move-Item -LiteralPath $outside -Destination $target
            }
        }
    }

    It 'test:CanvasNativePackage contains its reader closure and opens a disposable SDK fixture' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'provider') -SourceOnly
        Set-Content -LiteralPath (Join-Path $fixture.Plan 'assets\design.md') -Value @(
            "Recorded wording: $([char]0x201c)caf$([char]0xe9)$([char]0x201d)"
            '', '```mermaid', 'flowchart TD', 'A[Read plan] --> B[Show diagram]', '```'
        )
        $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
            Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
        }
        (Join-Path $sdkRoot 'extension.js') | Should -Exist
        $manifest = Get-Content (Join-Path $package 'plugin.json') -Raw | ConvertFrom-Json
        foreach ($file in $manifest.files) {
            (Join-Path $package $file.src) | Should -Exist
            if ($file.src -match '/scripts/(?<name>[^/]+\.psm?1)$') {
                (Get-FileHash (Join-Path $package $file.src)).Hash |
                    Should -BeExactly (Get-FileHash (Join-Path $repoRoot "scripts\skalary\$($Matches.name)")).Hash
            }
        }
        (Join-Path $fixture.Root 'scripts') | Should -Not -Exist
        (Join-Path $fixture.Root '.github\extensions') | Should -Not -Exist
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $output = & node $nodeFixture provider $package $fixture.Root $sdkRoot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        Write-Host "SDK callback/loopback fixture elapsed: $($clock.Elapsed.TotalSeconds.ToString('F2'))s; not native App installation/rendering qualification."
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }
}
