#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'consumer-owned runtime test delivery (offline)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:scripts = Join-Path $script:repo 'plugins\factory-loop\skills\factory-loop\scripts'
        $script:privateRoot = Join-Path ([IO.Path]::GetTempPath()) ('fl-' + [guid]::NewGuid().ToString('N').Substring(0, 12))
        [void](New-Item $script:privateRoot -ItemType Directory)
        Import-Module (Join-Path $script:scripts 'FactoryLoop.Runtime.psm1') -Force -DisableNameChecking

        function Invoke-FixtureGit {
            param($Fixture, [string[]]$Arguments)
            $output = @(git -C $Fixture.Root -c user.name=Fixture -c user.email=fixture@example.invalid @Arguments 2>&1)
            if ($LASTEXITCODE) { throw "Fixture Git failed: $($output -join "`n")" }
            $output
        }
        function Read-Json {
            param($Fixture, [string]$Name)
            Get-Content (Join-Path $Fixture.Root ".factory-loop\$Name.json") -Raw |
                ConvertFrom-Json -AsHashtable -Depth 30
        }
        function Write-Json {
            param($Fixture, [string]$Name, $Value)
            $Value | ConvertTo-Json -Depth 30 -Compress |
                Set-Content (Join-Path $Fixture.Root ".factory-loop\$Name.json") -NoNewline
        }
        function New-IntegrationFixture {
            param([switch]$Git, [ValidateSet('podman', 'kubernetes')][string]$Runtime = 'podman',
                [ValidateSet('42', '41')][string]$AcceptanceActual = '42')
            $fixture = [pscustomobject]@{
                Root = Join-Path $script:privateRoot ([guid]::NewGuid().ToString('N').Substring(0, 8))
                ChainId = 'podman-fixture'; Branch = 'feature/podman'; SourceSha = ''
                Runtime = $Runtime
            }
            [void](New-Item $fixture.Root -ItemType Directory)
            $preview = & (Join-Path $script:scripts 'Setup-FactoryLoop.ps1') -Action preview -Runtime $Runtime `
                -RepoRoot $fixture.Root | ConvertFrom-Json
            & (Join-Path $script:scripts 'Setup-FactoryLoop.ps1') -Action apply -Runtime $Runtime `
                -RepoRoot $fixture.Root -ExpectedDigest $preview.digest | Out-Null
            Copy-Item (Join-Path $PSScriptRoot 'fixtures\PreMergeProvider.ps1') `
                (Join-Path $fixture.Root 'scripts\factory-loop\Provider.ps1')
            $config = Read-Json $fixture factory-loop
            $config.preMerge = @{ providerId = 'fixture'; repositoryId = 'project/repository'; requiredCheck = 'required-ci' }
            $config.observationSeconds = 1
            $config.testDelivery = @{
                runtime = 'podman'; environment = 'test'; buildContextPath = 'application'
                target = [ordered]@{
                    mode = 'connection'; connection = 'fixture-connection'
                    uri = 'ssh://core@127.0.0.1:2222/run/user/1000/podman/podman.sock'
                    machine = 'fixture-machine'; host = 'fixture-host'; rootless = $true
                    socketPath = '/run/user/1000/podman/podman.sock'; graphRoot = '/home/core/.local/share/containers/storage'
                }
                workload = 'fixture-app'; network = 'fixture-network'; memoryMiB = 128; cpus = 1; pidsLimit = 64
                pullRequestCommand = 'scripts/factory-loop/Provider.ps1'
                acceptanceCommand = 'scripts/factory-loop/acceptance/PodmanAcceptance.ps1'
                signals = @{ PULSE = 'ok'; APP_ERROR = 'error'; APP_FAILED = 'failed'; APP_CRITICAL = 'critical' }
            }
            if ($Runtime -ceq 'kubernetes') {
                $config.testDelivery = @{
                    runtime = 'kubernetes'; environment = 'test'; buildContextPath = 'application'
                    target = @{ context = 'fixture-context'; namespace = 'fixture-namespace'; server = 'https://fixture.invalid' }
                    workload = 'fixture-app'; container = 'app'; replicas = 2; imageRepository = 'fixture.invalid/app'
                    pullRequestCommand = 'scripts/factory-loop/Provider.ps1'
                    acceptanceCommand = 'scripts/factory-loop/acceptance/KubernetesAcceptance.ps1'
                    buildCommand = 'scripts/factory-loop/KubernetesBuild.ps1'
                    signals = @{ PULSE = 'ok'; APP_ERROR = 'error'; APP_FAILED = 'failed'; APP_CRITICAL = 'critical' }
                }
                @'
param([string]$PayloadJson)
$p = ConvertFrom-Json $PayloadJson -AsHashtable
if ($p.artifactPath -notlike '*[\\/]artifacts[\\/]*' -or
    (Get-Content (Join-Path $p.artifactPath 'image-source.txt') -Raw).Trim() -cne 'merge-owned-content') {
    throw 'Offline builder did not receive the immutable merge snapshot.'
}
$PayloadJson | Set-Content -LiteralPath (Join-Path $PSScriptRoot '../../.factory-loop/offline-build.json')
@{ artifactDigest = $p.artifactDigest; mergeCommit = $p.mergeCommit
   imageRepository = 'fixture.invalid/app'; imageId = 'sha256:' + ('a' * 64) } | ConvertTo-Json -Compress
'@ | Set-Content (Join-Path $fixture.Root $config.testDelivery.buildCommand)
            }
            Write-Json $fixture factory-loop $config
            @'
param([string]$PayloadJson)
$payload = ConvertFrom-Json $PayloadJson -AsHashtable
$mode = (Get-Content (Join-Path $global:FactoryPodmanFixtureRoot '.factory-loop/podman-fixture.json') -Raw | ConvertFrom-Json).mode
if ($mode -eq 'acceptance-error') { throw 'PRIVATE_DIAGNOSTIC acceptance failure' }
@{
    deploymentId = if ($mode -eq 'wrong-target') { 'f' * 64 } else { $payload.deploymentId }
    imageId = $payload.imageId; scenario = 'completed-job'; expected = 'job:completed:42'
    actual = if ($mode -eq 'wrong-result') { 'job:completed:41' } else { 'job:completed:42' }
} | ConvertTo-Json -Compress
'@ | Set-Content (Join-Path $fixture.Root $config.testDelivery.acceptanceCommand)
            if ($Runtime -ceq 'kubernetes') {
                @'
param([string]$PayloadJson)
$p = ConvertFrom-Json $PayloadJson -AsHashtable
@{ deploymentId = $p.deploymentId; imageId = $p.imageId
   scenario = 'completed-job'; expected = '42'; actual = '__ACTUAL__' } | ConvertTo-Json -Compress
'@.Replace('__ACTUAL__', $AcceptanceActual) | Set-Content (Join-Path $fixture.Root $config.testDelivery.acceptanceCommand)
                Write-Json $fixture kubernetes-fixture @{
                    mode = 'ok'; calls = @(); deployed = $false; startedAt = [datetime]::UtcNow.AddMinutes(-2).ToString('o')
                }
            }
            Write-Json $fixture provider-scenario @{ mode = 'passed' }
            Write-Json $fixture podman-fixture @{
                mode = 'ok'; calls = @(); deployed = $false; operation = ''; startedAt = ''
            }
            if ($Git) {
                $plan = Join-Path $fixture.Root 'docs\implementation-plans\standalone-2026-01-01-abc123-fixture'
                [void](New-Item (Join-Path $plan 'assets') -ItemType Directory -Force)
                @(
                    '# abc123: Offline fixture'
                    '<!-- plan-id: abc123 -->'
                    '<!-- cip-stage: done -->'
                    ('<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->')
                    ''
                    '## Assets'
                    '- Intent - [assets/intent.md](assets/intent.md)'
                    '- Requirements - [assets/requirements.md](assets/requirements.md)'
                    '- Risks - [assets/risks.md](assets/risks.md)'
                    '- Decisions - [assets/decisions.md](assets/decisions.md)'
                    ''
                    '## Phase 1: Fixture'
                    '- [ ] 1.1 Offline fixture `S`'
                ) -join "`n" | Set-Content (Join-Path $plan 'plan.md')
                foreach ($name in 'intent', 'requirements', 'risks', 'decisions') {
                    "# $name`nOffline fixture criteria." | Set-Content (Join-Path $plan "assets\$name.md")
                }
                Invoke-FixtureGit $fixture @('init', '--quiet', '--initial-branch=main')
                Invoke-FixtureGit $fixture @('config', 'core.autocrlf', 'false')
                Invoke-FixtureGit $fixture @('add', '--', 'docs')
                Invoke-FixtureGit $fixture @('commit', '--quiet', '-m', 'Fixture criteria baseline')
                Invoke-FixtureGit $fixture @('switch', '--quiet', '-c', $fixture.Branch)
                [void](New-Item (Join-Path $fixture.Root 'application') -ItemType Directory)
                'FROM scratch' | Set-Content (Join-Path $fixture.Root 'application\Containerfile')
                'merge-owned-content' | Set-Content (Join-Path $fixture.Root 'application\image-source.txt')
                Invoke-FixtureGit $fixture @('add', '--', 'application', 'scripts')
                Invoke-FixtureGit $fixture @('commit', '--quiet', '-m', 'Fixture application')
                $fixture.SourceSha = (Invoke-FixtureGit $fixture @('rev-parse', 'HEAD')).Trim()
            }
            return $fixture
        }
        function Start-Integration {
            param($Fixture, [bool]$TestDelivery = $true, [string]$ChainId = $Fixture.ChainId)
            & (Join-Path $script:scripts 'Start-FactoryLoopChain.ps1') -RepoRoot $Fixture.Root `
                -ChainId $ChainId -WorkItemId fixture-item -PlanReference abc123 -Branch $Fixture.Branch `
                -SourceSha $Fixture.SourceSha -TestDelivery:$TestDelivery | ConvertFrom-Json -AsHashtable -Depth 30
        }
        function With-Podman {
            param($Fixture, [scriptblock]$Invoke)
            if (Test-Path Function:\podman) { throw 'Offline fixture refuses to replace an existing Podman function.' }
            $global:FactoryPodmanFixtureRoot = $Fixture.Root
            $global:FactoryPodmanFixtureCommand = Join-Path $PSScriptRoot 'fixtures\PodmanCommand.ps1'
            function global:podman { & $global:FactoryPodmanFixtureCommand -Arguments $args }
            try {
                if ((Get-Command podman).CommandType -ne 'Function') { throw 'Offline Podman command is not active.' }
                & $Invoke
            }
            finally {
                Remove-Item Function:\podman
                Remove-Variable FactoryPodmanFixtureRoot, FactoryPodmanFixtureCommand -Scope Global
            }
        }
        function Tick {
            param($Fixture, [switch]$Continue)
            if ($Fixture.Runtime -ceq 'kubernetes') {
                return With-Kubernetes $Fixture {
                    & (Join-Path $script:scripts 'Invoke-FactoryLoopTick.ps1') -RepoRoot $Fixture.Root `
                        -ContinueTestDelivery:$Continue | ConvertFrom-Json -AsHashtable -Depth 30
                }
            }
            With-Podman $Fixture {
                & (Join-Path $script:scripts 'Invoke-FactoryLoopTick.ps1') -RepoRoot $Fixture.Root `
                    -ContinueTestDelivery:$Continue | ConvertFrom-Json -AsHashtable -Depth 30
            }
        }
        function With-Kubernetes {
            param($Fixture, [scriptblock]$Invoke)
            if (Test-Path Function:\kubectl) { throw 'Offline fixture refuses to replace an existing kubectl function.' }
            $global:FactoryKubernetesFixtureRoot = $Fixture.Root
            $global:FactoryKubernetesFixtureCommand = Join-Path $PSScriptRoot 'fixtures\KubernetesCommand.ps1'
            function global:kubectl { & $global:FactoryKubernetesFixtureCommand -Arguments $args }
            try {
                if ((Get-Command kubectl).CommandType -ne 'Function') { throw 'Offline kubectl fixture is not active.' }
                & $Invoke
            }
            finally {
                Remove-Item Function:\kubectl
                Remove-Variable FactoryKubernetesFixtureRoot, FactoryKubernetesFixtureCommand -Scope Global
            }
        }
        function Set-KubernetesMode {
            param($Fixture, [string]$Mode)
            $state = Read-Json $Fixture kubernetes-fixture
            $state.mode = $Mode
            Write-Json $Fixture kubernetes-fixture $state
        }
        function New-KubernetesPayload {
            param($Fixture)
            $payload = New-CommandPayload $Fixture
            $payload.runtime = 'kubernetes'
            $payload.deploymentId = '11111111-1111-1111-1111-111111111111'
            $payload.instances = @('33333333-3333-3333-3333-333333333331/containerd://container1',
                '33333333-3333-3333-3333-333333333332/containerd://container2')
            $checkpoint = Read-Json $Fixture checkpoint
            $checkpoint.chainId = $Fixture.ChainId
            Write-Json $Fixture checkpoint $checkpoint
            Write-Json $Fixture kubernetes-fixture @{
                mode = 'ok'; calls = @(); deployed = $true; startedAt = [datetime]::UtcNow.AddMinutes(-2).ToString('o')
            }
            $payload
        }
        function Invoke-KubernetesFixture {
            param($Fixture, [string]$Domain, [string]$Action, $Payload)
            With-Kubernetes $Fixture {
                & (Join-Path $Fixture.Root 'scripts\factory-loop\FactoryLoop.Kubernetes.ps1') -Domain $Domain -Action $Action `
                    -OperationId fixture-command -PayloadJson ($Payload | ConvertTo-Json -Depth 15 -Compress) |
                    ConvertFrom-Json -AsHashtable -Depth 20
            }
        }
        function Set-Mode {
            param($Fixture, [string]$Mode)
            $state = Read-Json $Fixture podman-fixture
            $state.mode = $Mode
            Write-Json $Fixture podman-fixture $state
        }
        function Merge-Fixture {
            param($Fixture)
            Invoke-FixtureGit $Fixture @('switch', '--quiet', 'main')
            Invoke-FixtureGit $Fixture @('merge', '--quiet', '--no-ff', $Fixture.Branch, '-m', 'Explicit simulated human merge')
            $merge = (Invoke-FixtureGit $Fixture @('rev-parse', 'HEAD')).Trim()
            Write-Json $Fixture provider-scenario @{ mode = 'passed'; human = $true; mergeCommit = $merge }
            return $merge
        }
        function Ready-Fixture {
            param($Fixture)
            Start-Integration $Fixture | Out-Null
            (Tick $Fixture).stage | Should -BeExactly 'awaiting-checks'
            (Tick $Fixture).stage | Should -BeExactly 'awaiting-test-merge'
        }
        function Restore-Stage {
            param($Fixture, $Original, [string]$Stage, [switch]$Deployed)
            $checkpoint = $Original | ConvertTo-Json -Depth 30 | ConvertFrom-Json -AsHashtable -Depth 30
            $checkpoint.stage = $Stage
            $checkpoint.mergeCommit = 'e' * 40
            $checkpoint.artifactDigest = 'd' * 64
            $checkpoint.artifactPath = Join-Path $Fixture.Root ('.factory-loop\artifacts\' + ('d' * 64))
            $checkpoint.imageId = 'sha256:' + ('a' * 64)
            $checkpoint.testDeploymentId = if ($Fixture.Runtime -ceq 'kubernetes') { $null } else { 'b' * 64 }
            $checkpoint.telemetryStartedAtUtc = ([datetime]::UtcNow).AddSeconds(-15).ToString('o')
            Write-Json $Fixture checkpoint $checkpoint
            Write-Json $Fixture podman-fixture @{
                mode = 'ok'; calls = @(); deployed = [bool]$Deployed
                operation = "$($Fixture.ChainId):deployment:test:deploy"
                startedAt = ([datetime]::UtcNow).AddMinutes(-2).ToString('o')
            }
            return $checkpoint
        }
        function Invoke-CommandFixture {
            param($Fixture, [string]$Domain, [string]$Action, [hashtable]$Payload)
            With-Podman $Fixture {
                & (Join-Path $Fixture.Root 'scripts\factory-loop\FactoryLoop.Podman.ps1') -Domain $Domain -Action $Action `
                    -OperationId fixture-command -PayloadJson ($Payload | ConvertTo-Json -Depth 15 -Compress) |
                    ConvertFrom-Json -AsHashtable -Depth 20
            }
        }
        function New-CommandPayload {
            param($Fixture)
            $config = Read-Json $Fixture factory-loop
            $from = ([datetime]::UtcNow).AddSeconds(-15)
            Write-Json $Fixture checkpoint @{
                artifactDigest = 'd' * 64; telemetryStartedAtUtc = $from.ToString('o'); observationSeconds = 1
            }
            Write-Json $Fixture podman-fixture @{
                mode = 'ok'; calls = @(); deployed = $true
                operation = "$($Fixture.ChainId):deployment:test:deploy"; startedAt = $from.AddMinutes(-1).ToString('o')
            }
            @{
                runtime = 'podman'; target = $config.testDelivery.target; workload = 'fixture-app'; environment = 'test'
                artifactDigest = 'd' * 64; sourceSha = 'f' * 40; mergeCommit = 'e' * 40
                imageId = 'sha256:' + ('a' * 64); deploymentId = 'b' * 64
                deploymentOperationId = "$($Fixture.ChainId):deployment:test:deploy"
                fromUtc = $from.ToString('o'); throughUtc = $from.AddSeconds(1).ToString('o')
            }
        }
    }
    AfterAll {
        if ($script:privateRoot -and (Test-Path -LiteralPath $script:privateRoot)) {
            Remove-Item -LiteralPath $script:privateRoot -Recurse -Force
        }
    }

    It 'test:FactoryIntegration.KubernetesContract binds native Deployment rollout and actual images without ambient targets' {
        $fixture = New-IntegrationFixture -Runtime kubernetes
        $payload = New-KubernetesPayload $fixture
        $result = Invoke-KubernetesFixture $fixture deployment read $payload
        $result.status | Should -BeExactly 'ok'
        $result.data.instances | Should -Be $payload.instances
        Set-KubernetesMode $fixture pending
        (Invoke-KubernetesFixture $fixture deployment read $payload).status | Should -BeExactly 'waiting'
        $cases = @{
            denied = '*failed or returned oversized*'
            'wrong-server' = '*selected API server*'
            'wrong-image' = '*immutable image differs*'
            'wrong-operation' = '*ownership*'
            'changed-generation' = '*generation*'
            'wrong-uid' = '*UID changed*'
            ambiguous = '*conflicting ownership*'
            'rollout-failed' = '*rollout failed*'
            'wrong-pod-image' = '*actual pod image*'
            'previous-container' = '*previous-container history*'
            'missing-replica' = '*pod coverage*'
        }
        foreach ($mode in $cases.Keys) {
            Set-KubernetesMode $fixture $mode
            { Invoke-KubernetesFixture $fixture deployment read $payload } | Should -Throw $cases[$mode]
        }
        @((Read-Json $fixture kubernetes-fixture).calls | Where-Object { $_[0] -eq 'create' }).Count | Should -Be 0
    }

    It 'test:FactoryIntegration.KubernetesLifecycle public start tick reach two-replica test acceptance from a real Git merge' {
        $fixture = New-IntegrationFixture -Git -Runtime kubernetes
        Ready-Fixture $fixture
        (Read-Json $fixture kubernetes-fixture).calls.Count | Should -Be 0
        Merge-Fixture $fixture | Out-Null
        (Tick $fixture -Continue).stage | Should -BeExactly 'test-image'
        'dirty-source' | Set-Content (Join-Path $fixture.Root 'application\image-source.txt')
        (Tick $fixture).stage | Should -BeExactly 'test-container'
        (Tick $fixture).stage | Should -BeExactly 'test-container-read'
        (Tick $fixture).stage | Should -BeExactly 'test-functional-acceptance'
        (Tick $fixture).stage | Should -BeExactly 'test-bounded-observation'
        Start-Sleep -Milliseconds 1100
        $state = Tick $fixture
        $state.outcome | Should -BeExactly 'test-accepted'
        $state.testObservation.instances.Count | Should -Be 2
        $state.testObservation.failureCount | Should -Be 0
        $state.testDeploymentId | Should -BeExactly '11111111-1111-1111-1111-111111111111'
        @((Read-Json $fixture kubernetes-fixture).calls | Where-Object { $_[0] -eq 'create' }).Count | Should -Be 1
        @((Read-Json $fixture provider-fixture).calls.action | Select-Object -Unique) |
            Should -Be @('reconcile', 'open', 'checks', 'read')
        ($state | ConvertTo-Json -Depth 30) | Should -Not -Match 'PRIVATE_DIAGNOSTIC|PULSE'
    }

    It 'test:FactoryIntegration.KubernetesLifecycle adopts a lost create once and waits for rollout' {
        $fixture = New-IntegrationFixture -Git -Runtime kubernetes
        $original = Start-Integration $fixture
        Restore-Stage $fixture $original test-container | Out-Null
        Set-KubernetesMode $fixture lose-after-create
        (Tick $fixture).outcome | Should -BeExactly 'inconclusive'
        Set-KubernetesMode $fixture pending
        (Tick $fixture).stage | Should -BeExactly 'test-container-read'
        (Tick $fixture).outcome | Should -BeExactly 'waiting-for-test-rollout'
        Set-KubernetesMode $fixture ok
        (Tick $fixture).stage | Should -BeExactly 'test-functional-acceptance'
        @((Read-Json $fixture kubernetes-fixture).calls | Where-Object { $_[0] -eq 'create' }).Count | Should -Be 1
    }

    It 'test:FactoryIntegration.KubernetesLifecycle refuses absent uncertain create and stale builder configuration' {
        $fixture = New-IntegrationFixture -Git -Runtime kubernetes
        $original = Start-Integration $fixture
        Restore-Stage $fixture $original test-container | Out-Null
        Set-KubernetesMode $fixture lose-before-create
        (Tick $fixture).outcome | Should -BeExactly 'inconclusive'
        Set-KubernetesMode $fixture ok
        $result = Tick $fixture
        $result.outcome | Should -BeExactly 'blocked'
        $result.reason | Should -BeExactly 'test-container-reconciliation-inconclusive'
        @((Read-Json $fixture kubernetes-fixture).calls | Where-Object { $_[0] -eq 'create' }).Count | Should -Be 1
        Write-Json $fixture checkpoint $original
        Add-Content (Join-Path $fixture.Root 'scripts\factory-loop\KubernetesBuild.ps1') '# owner edit'
        (Tick $fixture).reason | Should -BeExactly 'Original test configuration, commands or confirmed criteria changed.'
    }

    It 'test:FactoryIntegration.Observations Kubernetes requires every stable replica and complete mapped current-file history' {
        $fixture = New-IntegrationFixture -Runtime kubernetes
        $payload = New-KubernetesPayload $fixture
        $result = Invoke-KubernetesFixture $fixture telemetry query $payload
        $result.data.covered | Should -BeTrue
        $result.data.instances | Should -Be $payload.instances
        $cases = @{
            replacement = '*instances changed*'
            'replace-during-read' = '*instances changed*'
            'young-pod' = '*replacement pod*'
            'previous-container' = '*previous-container history*'
            'missing-replica' = '*pod coverage*'
            'empty-logs' = '*empty or capped*'
            'logs-denied' = '*failed or returned oversized*'
            rotated = '*complete bounded window*'
            'lost-suffix' = '*complete bounded window*'
            capped = '*failed or returned oversized*'
            malformed = '*signal is malformed*'
            'unknown-signal' = '*unmapped*'
            unordered = '*unordered*'
        }
        foreach ($mode in $cases.Keys) {
            Set-KubernetesMode $fixture $mode
            { Invoke-KubernetesFixture $fixture telemetry query $payload } | Should -Throw $cases[$mode]
        }
        foreach ($mode in 'error-event', 'failed-event', 'critical-event') {
            Set-KubernetesMode $fixture $mode
            $data = (Invoke-KubernetesFixture $fixture telemetry query $payload).data
            @($data.events | Where-Object { $_.status -in @('failed', 'error') -or $_.severity -eq 'critical' }).Count |
                Should -Be 1
            ($data | ConvertTo-Json -Depth 20) | Should -Not -Match 'PRIVATE_DIAGNOSTIC|PULSE|APP_'
        }
    }

    It 'test:FactoryIntegration.Setup preserves <Runtime> consumer files and rejects incomplete targets and stale previews' -ForEach @(
        @{ Runtime = 'podman'; Entry = 'FactoryLoop.Podman.ps1'; Acceptance = 'PodmanAcceptance.ps1'; Count = 4 }
        @{ Runtime = 'kubernetes'; Entry = 'FactoryLoop.Kubernetes.ps1'; Acceptance = 'KubernetesAcceptance.ps1'; Count = 5 }
    ) {
        $root = Join-Path $script:privateRoot "setup-$Runtime"
        [void](New-Item $root -ItemType Directory)
        $setup = Join-Path $script:scripts 'Setup-FactoryLoop.ps1'
        $preview = & $setup -Action preview -Runtime $Runtime -RepoRoot $root | ConvertFrom-Json
        Test-Path (Join-Path $root '.factory-loop') | Should -BeFalse
        $preview.files.path | Should -Contain "scripts/factory-loop/$Entry"
        $preview.files.path | Should -Contain "scripts/factory-loop/acceptance/$Acceptance"
        $preview.files.path.Count | Should -Be $Count
        { & $setup -Action apply -RepoRoot $root -ExpectedDigest $preview.digest } | Should -Throw '*current preview*'
        & $setup -Action apply -Runtime $Runtime -RepoRoot $root -ExpectedDigest $preview.digest | Out-Null
        $command = Join-Path $root "scripts\factory-loop\$Entry"
        'consumer owned' | Set-Content $command
        $configPath = Join-Path $root '.factory-loop\factory-loop.json'
        '{"ownerEdit":true}' | Set-Content $configPath
        { & $setup -Action apply -Runtime $Runtime -RepoRoot $root -ExpectedDigest $preview.digest } | Should -Throw '*current preview*'
        $next = & $setup -Action preview -Runtime $Runtime -RepoRoot $root | ConvertFrom-Json
        & $setup -Action apply -Runtime $Runtime -RepoRoot $root -ExpectedDigest $next.digest | Out-Null
        Get-Content $command | Should -BeExactly 'consumer owned'
        Get-Content $configPath | Should -BeExactly '{"ownerEdit":true}'
        @($next.files | Where-Object action -EQ create).Count | Should -Be 0

        $fixture = New-IntegrationFixture -Git -Runtime $Runtime
        $config = Read-Json $fixture factory-loop
        if ($Runtime -eq 'podman') { $config.testDelivery.target.rootless = $null }
        else { $config.testDelivery.target.context = $null }
        Write-Json $fixture factory-loop $config
        { Start-Integration $fixture } | Should -Throw
        Test-Path (Join-Path $fixture.Root '.factory-loop\checkpoint.json') | Should -BeFalse
    }

    It 'test:FactoryIntegration.ConsumerIsolation test:FactoryIntegration.InstalledConsumer runs separate runtime commands and results from one native payload' {
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $native = Join-Path $script:privateRoot 'native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $native -Name factory-loop
        $originalScripts = $script:scripts
        $script:scripts = Join-Path $native 'factory-loop\skills\factory-loop\scripts'
        $before = @(Get-ChildItem $native -File -Recurse | Sort-Object FullName | Get-FileHash).Hash
        try {
            $podman = New-IntegrationFixture -Git
            $kubernetes = New-IntegrationFixture -Git -Runtime kubernetes -AcceptanceActual 41
            foreach ($fixture in @($podman, $kubernetes)) {
                Test-Path (Join-Path $fixture.Root '.github\skills') | Should -BeFalse
                @(Get-ChildItem $fixture.Root -Recurse -Filter DirectWorkflow.psm1).Count | Should -Be 0
                $original = Start-Integration $fixture
                # Lifecycle cases prove merge/build/deploy; this case isolates installed acceptance dispatch.
                $checkpoint = Restore-Stage $fixture $original test-functional-acceptance -Deployed
                if ($fixture.Runtime -ceq 'kubernetes') {
                    $checkpoint.testDeploymentId = '11111111-1111-1111-1111-111111111111'
                    $checkpoint.testInstances = @(
                        '33333333-3333-3333-3333-333333333331/containerd://container1'
                        '33333333-3333-3333-3333-333333333332/containerd://container2'
                    )
                    Write-Json $fixture checkpoint $checkpoint
                    $runtimeState = Read-Json $fixture kubernetes-fixture
                    $runtimeState.deployed = $true
                    Write-Json $fixture kubernetes-fixture $runtimeState
                }
            }
            $otherCheckpoint = (Get-FileHash (Join-Path $kubernetes.Root '.factory-loop\checkpoint.json')).Hash
            (Tick $podman).stage | Should -BeExactly 'test-bounded-observation'
            (Get-FileHash (Join-Path $kubernetes.Root '.factory-loop\checkpoint.json')).Hash | Should -Be $otherCheckpoint
            (Tick $kubernetes).outcome | Should -BeExactly 'test-failed'
            (Read-Json $podman checkpoint).stage | Should -BeExactly 'test-bounded-observation'
            (Read-Json $kubernetes checkpoint).reason | Should -BeExactly 'test-functional-result-mismatch'
            (Read-Json $podman checkpoint).originalRequest.testDelivery.runtime | Should -BeExactly 'podman'
            (Read-Json $kubernetes checkpoint).originalRequest.testDelivery.runtime | Should -BeExactly 'kubernetes'
            @((Read-Json $podman podman-fixture).calls | Where-Object { $_[0] -eq 'run' }).Count | Should -Be 0
            @((Read-Json $kubernetes kubernetes-fixture).calls | Where-Object { $_[0] -eq 'create' }).Count | Should -Be 0
            @(Get-ChildItem $native -File -Recurse | Sort-Object FullName | Get-FileHash).Hash | Should -Be $before
            Test-Path (Join-Path $native '.factory-loop') | Should -BeFalse
        }
        finally { $script:scripts = $originalScripts }
    }

    It 'test:FactoryIntegration.TestLifecycle public setup start tick prove actual Git merge to immutable build and test-only acceptance' {
        $fixture = New-IntegrationFixture -Git
        Ready-Fixture $fixture
        $merge = Merge-Fixture $fixture
        (Tick $fixture -Continue).stage | Should -BeExactly 'test-image'
        'dirty-worktree-is-not-the-build' | Set-Content (Join-Path $fixture.Root 'application\image-source.txt')
        (Tick $fixture).stage | Should -BeExactly 'test-container'
        (Tick $fixture).stage | Should -BeExactly 'test-container-read'
        $run = @((Read-Json $fixture podman-fixture).calls | Where-Object { $_[0] -ceq 'run' })
        $run.Count | Should -Be 1
        $run[0] | Should -Not -Contain '--log-opt=max-size=-1'
        (Tick $fixture).stage | Should -BeExactly 'test-functional-acceptance'
        $state = Tick $fixture
        $state.stage | Should -BeExactly 'test-bounded-observation'
        $state.mergeCommit | Should -BeExactly $merge
        $state.artifactDigest | Should -MatchExactly '^[0-9a-f]{64}$'
        $state.imageId | Should -BeExactly ('sha256:' + ('a' * 64))
        Start-Sleep -Milliseconds 1100
        $state = Tick $fixture
        $state.outcome | Should -BeExactly 'test-accepted'
        $state.testObservation.instanceId | Should -BeExactly ('b' * 64)
        $state.testObservation.failureCount | Should -Be 0
        @((Read-Json $fixture provider-fixture).calls.action | Select-Object -Unique) |
            Should -Be @('reconcile', 'open', 'checks', 'read')
    }

    It 'test:FactorySnapshot.BuildContext passes root and subtree merge snapshots to the offline builder' {
        $fixture = New-IntegrationFixture -Git -Runtime kubernetes
        $config = Read-Json $fixture factory-loop
        $config.testDelivery.buildContextPath = '.'
        Write-Json $fixture factory-loop $config

        [void](New-Item (Join-Path $fixture.Root 'src\Qz') -ItemType Directory -Force)
        $binary = [byte[]]@(0, 13, 10, 255, 128, 26)
        [IO.File]::WriteAllBytes((Join-Path $fixture.Root 'src\Qz\fixture.bin'), $binary)
        $recipe = "FROM scratch`nCOPY src/Qz/ /app/`n"
        [IO.File]::WriteAllText((Join-Path $fixture.Root '.gitattributes'), "Dockerfile text eol=crlf`nsrc/Qz/fixture.bin export-ignore`n")
        foreach ($path in 'image-source.txt', 'src\Qz\image-source.txt') {
            'merge-owned-content' | Set-Content (Join-Path $fixture.Root $path)
        }
        'unselected' | Set-Content (Join-Path $fixture.Root 'src\sibling.txt')
        Invoke-FixtureGit $fixture @('add', '--', '.gitattributes', 'src', 'image-source.txt')
        Invoke-FixtureGit $fixture @('commit', '--quiet', '-m', 'Add context source and sibling')
        $fixture.SourceSha = (Invoke-FixtureGit $fixture @('rev-parse', 'HEAD')).Trim()
        Invoke-FixtureGit $fixture @('switch', '--quiet', 'main')
        [IO.File]::WriteAllText((Join-Path $fixture.Root 'Dockerfile'), $recipe)
        Invoke-FixtureGit $fixture @('add', '--', 'Dockerfile')
        Invoke-FixtureGit $fixture @('commit', '--quiet', '-m', 'Add first-parent Dockerfile')
        Invoke-FixtureGit $fixture @('switch', '--quiet', $fixture.Branch)

        Start-Integration $fixture | Out-Null
        (Tick $fixture).stage | Should -BeExactly 'awaiting-checks'
        # The application lifecycle covers checks; the root case continues through actual merge verification.
        $ready = Read-Json $fixture checkpoint
        $ready.stage = 'awaiting-test-merge'
        Write-Json $fixture checkpoint $ready
        $merge = Merge-Fixture $fixture
        (Tick $fixture -Continue).stage | Should -BeExactly 'test-image'
        'dirty' | Set-Content (Join-Path $fixture.Root 'Dockerfile')
        'dirty' | Set-Content (Join-Path $fixture.Root 'src\Qz\fixture.bin')
        'untracked' | Set-Content (Join-Path $fixture.Root 'src\Qz\untracked.txt')
        $worktrees = Invoke-FixtureGit $fixture @('worktree', 'list', '--porcelain')

        Import-Module (Join-Path $script:scripts 'FactoryLoop.psm1') -DisableNameChecking
        $capture = Join-Path $fixture.Root '.factory-loop\offline-build.json'
        foreach ($context in '.', 'src/Qz') {
            if ($context -cne '.') {
                # Admit a second chain against the same verified merge, without replaying the PR fixture.
                $completed = Read-Json $fixture checkpoint
                $completed.status = 'completed'
                Write-Json $fixture checkpoint $completed
                $fixture.ChainId = 'subtree-fixture'
                $config.testDelivery.buildContextPath = $context
                Write-Json $fixture factory-loop $config
                $subtree = Start-Integration $fixture
                $subtree.stage = 'test-image'
                $subtree.mergeCommit = $merge
                Write-Json $fixture checkpoint $subtree
                Remove-Item -LiteralPath $capture
            }
            (Tick $fixture).stage | Should -BeExactly 'test-container'
            $build = Read-Json $fixture offline-build
            $build.mergeCommit | Should -BeExactly $merge
            $build.sourceSha | Should -BeExactly $fixture.SourceSha
            $build.artifactDigest | Should -BeExactly (Split-Path -Leaf $build.artifactPath)
            $build.artifactDigest | Should -BeExactly (Get-FactoryLoopApplicationDigest $build.artifactPath)
            $prefix = if ($context -ceq '.') { 'src\Qz\' } else { '' }
            [Convert]::ToHexString([IO.File]::ReadAllBytes((Join-Path $build.artifactPath "${prefix}fixture.bin"))) |
                Should -BeExactly ([Convert]::ToHexString($binary))
            $actual = @(Get-ChildItem -LiteralPath $build.artifactPath -Recurse -Force -File | ForEach-Object {
                [IO.Path]::GetRelativePath($build.artifactPath, $_.FullName).Replace('\', '/')
            } | Sort-Object -CaseSensitive)
            if ($context -ceq '.') {
                [IO.File]::ReadAllText((Join-Path $build.artifactPath 'Dockerfile')) | Should -BeExactly $recipe
                $expected = @(Invoke-FixtureGit $fixture @('ls-tree', '-r', '--name-only', $merge) | Sort-Object -CaseSensitive)
                $actual | Should -Be $expected
            }
            else {
                $actual | Should -Be @('fixture.bin', 'image-source.txt')
                # The existing digest ignores directories; reuse must still refuse a different tree.
                [void](New-Item (Join-Path $build.artifactPath 'extra-empty-directory') -ItemType Directory)
                {
                    New-FactoryLoopMergedArtifactSnapshot -RepoRoot $fixture.Root -MergeCommit $merge `
                        -SourceSha $fixture.SourceSha -BuildContextPath $context
                } | Should -Throw '*paths differ from the selected Git tree*'
            }
            Test-Path -LiteralPath (Join-Path $build.artifactPath '.git') | Should -BeFalse
        }
        (Invoke-FixtureGit $fixture @('worktree', 'list', '--porcelain')) | Should -Be $worktrees
    }

    It 'test:FactorySnapshot.Admission refuses invalid, changed and unexportable selections without a build' {
        $fixture = New-IntegrationFixture -Git
        Invoke-FixtureGit $fixture @('config', 'core.symlinks', 'false')
        $blob = (Invoke-FixtureGit $fixture @('rev-parse', 'HEAD:application/image-source.txt')).Trim()
        Invoke-FixtureGit $fixture @('update-index', '--add', '--cacheinfo', "120000,$blob,unsafe/link")
        Invoke-FixtureGit $fixture @('update-index', '--add', '--cacheinfo', "160000,$($fixture.SourceSha),unsafe/module")
        Invoke-FixtureGit $fixture @('update-index', '--add', '--cacheinfo', "100755,$blob,executable/script")
        Invoke-FixtureGit $fixture @('commit', '--quiet', '-m', 'Add unsupported tree entries')
        $fixture.SourceSha = (Invoke-FixtureGit $fixture @('rev-parse', 'HEAD')).Trim()
        $config = Read-Json $fixture factory-loop
        [void]$config.testDelivery.Remove('buildContextPath')
        Write-Json $fixture factory-loop $config
        { Start-Integration $fixture } | Should -Throw '*buildContextPath*'
        foreach ($path in 42, 'C:\application', 'application/../src', 'application/.git') {
            $config.testDelivery.buildContextPath = $path
            Write-Json $fixture factory-loop $config
            { Start-Integration $fixture } | Should -Throw '*buildContextPath*'
        }
        Test-Path (Join-Path $fixture.Root '.factory-loop\checkpoint.json') | Should -BeFalse
        $config.testDelivery.buildContextPath = 'does/not/exist'
        Write-Json $fixture factory-loop $config
        $pinned = Start-Integration $fixture
        $merge = Merge-Fixture $fixture
        $pinned.mergeCommit = $merge
        $pinned.stage = 'test-image'
        Write-Json $fixture checkpoint $pinned
        $pinned.originalRequest.testDelivery.buildContextPath | Should -BeExactly 'does/not/exist'
        (Tick $fixture).reason | Should -BeExactly 'test-build-context-unverified'
        Write-Json $fixture checkpoint $pinned
        $config.testDelivery.buildContextPath = '.'
        Write-Json $fixture factory-loop $config
        { Start-Integration $fixture } | Should -Throw '*changed original request*'
        (Tick $fixture).reason | Should -BeExactly 'test-delivery-configuration-or-criteria-changed'
        $config.testDelivery.buildContextPath = 'does/not/exist'
        Write-Json $fixture factory-loop $config
        [void]$pinned.originalRequest.testDelivery.Remove('buildContextPath')
        Write-Json $fixture checkpoint $pinned
        (Tick $fixture).reason | Should -BeExactly 'test-delivery-configuration-or-criteria-changed'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
        Import-Module (Join-Path $script:scripts 'FactoryLoop.psm1') -DisableNameChecking
        $argsForSnapshot = @{ RepoRoot = $fixture.Root; MergeCommit = $merge; SourceSha = $fixture.SourceSha }
        { New-FactoryLoopMergedArtifactSnapshot @argsForSnapshot -BuildContextPath application/Containerfile } |
            Should -Throw '*not a directory*'
        foreach ($path in 'unsafe', 'unsafe/module') {
            { New-FactoryLoopMergedArtifactSnapshot @argsForSnapshot -BuildContextPath $path } |
                Should -Throw '*unsupported entry*'
        }
        if ($IsWindows) {
            { New-FactoryLoopMergedArtifactSnapshot @argsForSnapshot -BuildContextPath executable } |
                Should -Throw '*cannot preserve Git executable modes*'
        }
        else {
            $snapshot = New-FactoryLoopMergedArtifactSnapshot @argsForSnapshot -BuildContextPath executable
            $scriptFile = Join-Path $snapshot.artifactPath 'script'
            $mode = [IO.File]::GetUnixFileMode($scriptFile)
            $mode -band [IO.UnixFileMode]::UserExecute | Should -Be ([IO.UnixFileMode]::UserExecute)
            [IO.File]::SetUnixFileMode($scriptFile, ($mode -bxor [IO.UnixFileMode]::UserExecute))
            { New-FactoryLoopMergedArtifactSnapshot @argsForSnapshot -BuildContextPath executable } |
                Should -Throw '*executable modes differ*'
        }
    }

    It 'test:FactoryIntegration.HumanAndProductionGates retains merge reservation until explicit continuation' {
        $fixture = New-IntegrationFixture -Git
        Ready-Fixture $fixture
        { Start-Integration $fixture -ChainId other } | Should -Throw '*active factory-loop chain*'
        (Tick $fixture -Continue).stage | Should -BeExactly 'awaiting-test-merge'
        Merge-Fixture $fixture | Out-Null
        (Tick $fixture).stage | Should -BeExactly 'awaiting-test-merge'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
    }

    It 'test:FactoryIntegration.HumanAndProductionGates rejects false merge proof and drift' {
        $fixture = New-IntegrationFixture -Git
        Ready-Fixture $fixture
        $original = Read-Json $fixture checkpoint
        $merge = Merge-Fixture $fixture
        foreach ($case in 'non-human', 'non-merge') {
            Write-Json $fixture checkpoint $original
            Write-Json $fixture provider-scenario @{
                mode = 'passed'; human = $case -cne 'non-human'
                mergeCommit = if ($case -ceq 'non-merge') { $fixture.SourceSha } else { $merge }
            }
            (Tick $fixture -Continue).reason | Should -BeExactly 'test-human-merge-or-source-unverified'
        }
        Write-Json $fixture checkpoint $original
        Add-Content (Join-Path $fixture.Root '.factory-loop\factory-loop.json') ' '
        (Tick $fixture -Continue).reason | Should -BeExactly 'test-delivery-configuration-or-criteria-changed'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
    }

    It 'test:FactoryIntegration.HumanAndProductionGates accepted test chain has no downstream or repeated dispatch' {
        $fixture = New-IntegrationFixture
        Write-Json $fixture checkpoint @{
            schemaVersion = 1; provider = 'live'; status = 'completed'; outcome = 'test-accepted'
            chainId = $fixture.ChainId; stage = 'test-accepted'; reason = $null; pullRequestId = 'PR-1'
            originalRequest = @{ repoRoot = $fixture.Root; testDelivery = @{ runtime = 'podman'; buildContextPath = 'application' } }
        }
        (Tick $fixture).outcome | Should -BeExactly 'test-accepted'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
        Test-Path (Join-Path $fixture.Root '.factory-loop\provider-fixture.json') | Should -BeFalse
    }

    It 'test:FactoryIntegration.HumanAndProductionGates default admission cannot be upgraded and production commands remain forbidden' {
        $fixture = New-IntegrationFixture -Git
        Start-Integration $fixture -TestDelivery $false | Out-Null
        { Start-Integration $fixture } | Should -Throw '*changed original request*'
        { Tick $fixture -Continue } | Should -Throw '*originally opted-in*'
        Tick $fixture | Out-Null
        (Tick $fixture).stage | Should -BeExactly 'ready-for-human-merge'
        $payload = New-CommandPayload $fixture
        foreach ($pair in @(@('deployment', 'trigger'), @('approval', 'approve'), @('evidence', 'publish'),
                @('work-item', 'close'), @('pull-request', 'merge'))) {
            $payload.environment = 'production'
            { Invoke-CommandFixture $fixture $pair[0] $pair[1] $payload } | Should -Throw
        }
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
    }

    It 'test:FactoryIntegration.PodmanContract maps explicit connections machines local identity and native image shapes without fallback' {
        $fixture = New-IntegrationFixture
        $payload = New-CommandPayload $fixture
        (Invoke-CommandFixture $fixture deployment read $payload).data.binding.imageId |
            Should -BeExactly ('sha256:' + ('a' * 64))
        foreach ($mode in 'wrong-uri', 'machine-stopped', 'wrong-host', 'wrong-rootless', 'wrong-store',
                'wrong-running-image', 'instance-restarted', 'conflict', 'denied') {
            Set-Mode $fixture $mode
            { Invoke-CommandFixture $fixture deployment reconcile $payload } | Should -Throw -Because $mode
        }
        $payload.phase = 'build'
        $payload.artifactPath = Join-Path $fixture.Root ('.factory-loop\artifacts\' + $payload.artifactDigest)
        [void](New-Item $payload.artifactPath -ItemType Directory -Force)
        'FROM scratch' | Set-Content (Join-Path $payload.artifactPath 'Containerfile')
        'merge-owned-content' | Set-Content (Join-Path $payload.artifactPath 'image-source.txt')
        Set-Mode $fixture wrong-build-image
        { Invoke-CommandFixture $fixture deployment trigger $payload } | Should -Throw '*inspectable immutable image*'
        $config = Read-Json $fixture factory-loop
        $config.testDelivery.target.mode = 'local'
        $config.testDelivery.target.connection = $config.testDelivery.target.uri = $config.testDelivery.target.machine = $null
        $config.testDelivery.target.rootless = $false
        Write-Json $fixture factory-loop $config
        $payload.target = $config.testDelivery.target
        Set-Mode $fixture ok
        (Invoke-CommandFixture $fixture deployment read $payload).data.binding.target.rootless | Should -BeFalse
        $state = Read-Json $fixture podman-fixture
        @($state.calls | Where-Object { $_[0] -cin @('run', 'start', 'prune') }).Count | Should -Be 0
    }

    It 'test:FactoryIntegration.PodmanContract test:FactoryIntegration.Restart reconciles uncertain create once and refuses uncertain build and acceptance' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        foreach ($mode in 'lose-after-create', 'lose-before-create') {
            Restore-Stage $fixture $original test-container | Out-Null
            Set-Mode $fixture $mode
            (Tick $fixture).outcome | Should -BeExactly 'inconclusive'
            $pending = (Read-Json $fixture checkpoint).pendingOperation
            $pending.operationId | Should -BeExactly "$($fixture.ChainId):deployment:test:deploy"
            Set-Mode $fixture ok
            $restarted = Tick $fixture
            $restarted.stage | Should -BeExactly $(if ($mode -ceq 'lose-after-create') { 'test-container-read' } else { 'blocked' })
            if ($mode -ceq 'lose-after-create') {
                $restarted.testDeploymentId | Should -BeExactly ('b' * 64)
                (Read-Json $fixture checkpoint).pendingOperation | Should -BeNullOrEmpty
                (Tick $fixture).stage | Should -BeExactly 'test-functional-acceptance'
            }
            else {
                $restarted.reason | Should -BeExactly 'test-container-reconciliation-inconclusive'
                (Tick $fixture).outcome | Should -BeExactly 'blocked'
            }
            @((Read-Json $fixture podman-fixture).calls | Where-Object { $_[0] -ceq 'run' }).Count | Should -Be 1
        }
        $checkpoint = Restore-Stage $fixture $original test-image
        $checkpoint.pendingOperation = @{ domain = 'deployment'; action = 'trigger'; operationId = 'uncertain-build' }
        Write-Json $fixture checkpoint $checkpoint
        (Tick $fixture).reason | Should -BeExactly 'test-image-build-identity-unverified'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
        $checkpoint = Restore-Stage $fixture $original test-functional-acceptance -Deployed
        $checkpoint.pendingOperation = @{
            domain = 'acceptance'; action = 'run'; operationId = "$($fixture.ChainId):acceptance:test:run"
        }
        Write-Json $fixture checkpoint $checkpoint
        (Tick $fixture).reason | Should -BeExactly 'test-functional-result-inconclusive'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
    }

    It 'test:FactoryIntegration.Restart refuses changed runtime identity or ownership before adopting an uncertain create' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        foreach ($mode in 'wrong-host', 'wrong-rootless', 'wrong-running-image', 'conflict', 'denied') {
            $checkpoint = Restore-Stage $fixture $original test-container -Deployed
            $checkpoint.pendingOperation = @{
                domain = 'deployment'; action = 'trigger'; operationId = "$($fixture.ChainId):deployment:test:deploy"
            }
            Write-Json $fixture checkpoint $checkpoint
            Set-Mode $fixture $mode
            $result = Tick $fixture
            $result.outcome | Should -BeExactly 'blocked' -Because $mode
            $result.reason | Should -BeExactly 'test-container-reconciliation-inconclusive'
            @((Read-Json $fixture podman-fixture).calls | Where-Object { $_[0] -ceq 'run' }).Count | Should -Be 0
        }
    }

    It 'test:FactoryIntegration.Restart refuses configuration and command drift before recovery dispatch' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        $configPath = Join-Path $fixture.Root '.factory-loop\factory-loop.json'
        $configBytes = [IO.File]::ReadAllBytes($configPath)
        $checkpoint = Restore-Stage $fixture $original test-container -Deployed
        Add-Content $configPath ' '
        $result = Tick $fixture
        $result.outcome | Should -BeExactly 'blocked'
        $result.reason | Should -BeExactly 'test-delivery-configuration-or-criteria-changed'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
        [IO.File]::WriteAllBytes($configPath, $configBytes)
        Write-Json $fixture checkpoint $checkpoint
        Add-Content (Join-Path $fixture.Root 'scripts\factory-loop\acceptance\PodmanAcceptance.ps1') '# owner edit'
        $result = Tick $fixture
        $result.outcome | Should -BeExactly 'blocked'
        $result.reason | Should -BeExactly 'test-delivery-configuration-or-criteria-changed'
        (Read-Json $fixture podman-fixture).calls.Count | Should -Be 0
    }

    It 'test:FactoryIntegration.Acceptance test:FactoryIntegration.EvidenceHygiene wrong results targets and command failures cannot pass or persist raw diagnostics' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        foreach ($mode in 'wrong-result', 'wrong-target', 'acceptance-error') {
            Restore-Stage $fixture $original test-functional-acceptance -Deployed | Out-Null
            Set-Mode $fixture $mode
            $filesBefore = @(Get-ChildItem (Join-Path $fixture.Root '.factory-loop') -Recurse -File |
                Select-Object -ExpandProperty FullName | Sort-Object)
            (Tick $fixture).outcome | Should -BeExactly $(if ($mode -ceq 'wrong-result') { 'test-failed' } else { 'blocked' })
            Get-Content (Join-Path $fixture.Root '.factory-loop\checkpoint.json') -Raw |
                Should -Not -Match 'PRIVATE_DIAGNOSTIC|job:completed'
            @(Get-ChildItem (Join-Path $fixture.Root '.factory-loop') -Recurse -File |
                Select-Object -ExpandProperty FullName | Sort-Object) | Should -Be $filesBefore
            @((Read-Json $fixture podman-fixture).calls | Where-Object { $_[0] -ceq 'logs' }).Count | Should -Be 0
        }
    }

    It 'test:FactoryIntegration.EvidenceHygiene retains only bounded observation metadata without raw-log files' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        foreach ($mode in 'ok', 'error-event', 'malformed-logs') {
            $checkpoint = Restore-Stage $fixture $original test-bounded-observation -Deployed
            Set-Mode $fixture $mode
            $filesBefore = @(Get-ChildItem (Join-Path $fixture.Root '.factory-loop') -Recurse -File |
                Select-Object -ExpandProperty FullName | Sort-Object)
            $result = Tick $fixture
            $expected = switch ($mode) { ok { 'test-accepted' } error-event { 'test-failed' } default { 'blocked' } }
            $result.outcome | Should -BeExactly $expected
            $persisted = Read-Json $fixture checkpoint
            if ($mode -cne 'malformed-logs') {
                $observation = $persisted.testObservation
                @($observation.Keys | Sort-Object) | Should -Be @(
                    'eventCount', 'failureCount', 'fromUtc', 'imageId', 'instanceId',
                    'observedFromUtc', 'observedThroughUtc', 'throughUtc'
                )
                $observation.instanceId | Should -BeExactly $checkpoint.testDeploymentId
                $observation.imageId | Should -BeExactly $checkpoint.imageId
                ([datetime]$observation.fromUtc).ToUniversalTime() |
                    Should -Be ([datetime]$checkpoint.telemetryStartedAtUtc).ToUniversalTime()
                ([datetime]$observation.throughUtc) | Should -Be ([datetime]$observation.fromUtc).AddSeconds(1)
                ([datetime]$observation.observedFromUtc) | Should -BeLessOrEqual ([datetime]$observation.fromUtc)
                ([datetime]$observation.observedThroughUtc) | Should -BeGreaterOrEqual ([datetime]$observation.throughUtc)
                $observation.eventCount | Should -BeLessOrEqual 256
                $observation.failureCount | Should -Be $(if ($mode -ceq 'ok') { 0 } else { 1 })
            }
            else {
                $persisted.reason | Should -BeExactly 'test-observation-coverage-inconclusive'
                $persisted.ContainsKey('testObservation') | Should -BeFalse
            }
            Get-Content (Join-Path $fixture.Root '.factory-loop\checkpoint.json') -Raw |
                Should -Not -Match 'PRIVATE_DIAGNOSTIC|PULSE|APP_ERROR|job:completed'
            @(Get-ChildItem (Join-Path $fixture.Root '.factory-loop') -Recurse -File |
                Select-Object -ExpandProperty FullName | Sort-Object) | Should -Be $filesBefore
            $callsBefore = (Read-Json $fixture podman-fixture).calls.Count
            @((Read-Json $fixture podman-fixture).calls | Where-Object { $_[0] -ceq 'logs' }).Count | Should -Be 1
            (Tick $fixture).outcome | Should -BeExactly $expected
            (Read-Json $fixture podman-fixture).calls.Count | Should -Be $callsBefore
        }
    }

    It 'test:FactoryIntegration.Observations requires continuous retained coverage and maps failure signals separately' {
        $fixture = New-IntegrationFixture
        $payload = New-CommandPayload $fixture
        foreach ($mode in 'empty-logs', 'logs-denied', 'lost-prefix', 'lost-suffix', 'capped-logs', 'malformed-logs',
                'unknown-signal', 'instance-restarted', 'rotated') {
            Set-Mode $fixture $mode
            { Invoke-CommandFixture $fixture telemetry query $payload } | Should -Throw -Because $mode
        }
        foreach ($mode in 'error-event', 'failed-event', 'critical-event') {
            Set-Mode $fixture $mode
            $result = Invoke-CommandFixture $fixture telemetry query $payload
            $result.data.covered | Should -BeTrue
            $result.data.instances | Should -Be @('b' * 64)
            @($result.data.events | Where-Object { $_.status -cin @('error', 'failed') -or $_.severity -ceq 'critical' }).Count |
                Should -Be 1
            $result | ConvertTo-Json -Depth 20 | Should -Not -Match 'PRIVATE_DIAGNOSTIC|PULSE|APP_'
        }
    }

    It 'test:FactoryIntegration.Observations owner fails error critical and failed events and blocks missing coverage' {
        $fixture = New-IntegrationFixture -Git
        $original = Start-Integration $fixture
        foreach ($mode in 'error-event', 'failed-event', 'critical-event', 'empty-logs') {
            Restore-Stage $fixture $original test-bounded-observation -Deployed | Out-Null
            Set-Mode $fixture $mode
            (Tick $fixture).outcome | Should -BeExactly $(if ($mode -ceq 'empty-logs') { 'blocked' } else { 'test-failed' })
        }
    }
}
