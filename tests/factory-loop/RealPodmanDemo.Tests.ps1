#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'explicitly approved real Podman demo' -Skip:($env:SKALARY_REAL_PODMAN_SCOPE -cne '04acc4-20261211') {
    It 'test:FactoryIntegration.RealPodmanDemo installed public lifecycle returns the actual scenario result' {
        $scenario = $env:SKALARY_REAL_PODMAN_SCENARIO
        $scenario | Should -BeIn @('success', 'wrong-result', 'missing-coverage')
        $demo = Join-Path ([IO.Path]::GetTempPath()) 'skalary-04acc4-podman-demo-20261211'
        (Get-Content (Join-Path $demo 'scope.txt') -Raw).Trim() | Should -BeExactly '04acc4-20261211'
        $root = Join-Path $demo $scenario
        $phaseClock = [Diagnostics.Stopwatch]::StartNew()
        $phases = [Collections.Generic.List[object]]::new()
        Test-Path $root | Should -BeFalse
        [void](New-Item $root -ItemType Directory)
        $scripts = Join-Path $demo 'native\factory-loop\skills\factory-loop\scripts'
        function Git([string[]]$Arguments) {
            $output = @(& git.exe -C $root -c user.name=Fixture -c user.email=fixture@example.invalid @Arguments 2>&1)
            if ($LASTEXITCODE) { throw "Demo Git failed: $($output -join "`n")" }
            $output
        }
        function Read-State([string]$Name = 'checkpoint') {
            Get-Content (Join-Path $root ".factory-loop\$Name.json") -Raw |
                ConvertFrom-Json -AsHashtable -Depth 40
        }
        function Write-State([string]$Name, $Value) {
            $Value | ConvertTo-Json -Depth 40 -Compress |
                Set-Content (Join-Path $root ".factory-loop\$Name.json") -NoNewline
        }
        function Tick([switch]$Continue) {
            $before = Read-State
            $tickClock = [Diagnostics.Stopwatch]::StartNew()
            $state = & (Join-Path $scripts 'Invoke-FactoryLoopTick.ps1') -RepoRoot $root `
                -ContinueTestDelivery:$Continue | ConvertFrom-Json -AsHashtable -Depth 40
            $phases.Add(@{ phase = "$scenario-$($before.stage)"; elapsedSeconds = [math]::Round($tickClock.Elapsed.TotalSeconds, 3) })
            ConvertTo-Json -InputObject $phases.ToArray() -Depth 5 |
                Set-Content (Join-Path $demo "$scenario.timings.json")
            Write-Host "Real $scenario stage=$($state.stage) reason=$($state.reason)"
            if ($state.reason -and $Error.Count) {
                Write-Host "Local demo diagnostic: $($Error[0].Exception.Message)"
            }
            $state
        }
        $preview = & (Join-Path $scripts 'Setup-FactoryLoop.ps1') -Action preview -Runtime podman `
            -RepoRoot $root | ConvertFrom-Json
        & (Join-Path $scripts 'Setup-FactoryLoop.ps1') -Action apply -Runtime podman `
            -RepoRoot $root -ExpectedDigest $preview.digest | Out-Null
        Copy-Item (Join-Path $PSScriptRoot 'fixtures\PreMergeProvider.ps1') (Join-Path $root 'scripts\factory-loop\Provider.ps1')
        Copy-Item (Join-Path $PSScriptRoot 'fixtures\podman-demo\Acceptance.ps1') `
            (Join-Path $root 'scripts\factory-loop\acceptance\PodmanAcceptance.ps1')
        $config = Read-State factory-loop
        $config.preMerge = @{ providerId = 'fixture'; repositoryId = 'demo/simulated-provider'; requiredCheck = 'simulated-ci' }
        $config.observationSeconds = 1
        $config.testDelivery = @{
            runtime = 'podman'; environment = 'test'; buildContextPath = 'application'
            target = @{
                mode = 'connection'; connection = 'podman-machine-default-root'
                uri = 'ssh://root@127.0.0.1:55687/run/podman/podman.sock'; machine = 'podman-machine-default'
                host = 'xps15'; rootless = $false; socketPath = 'unix:///run/podman/podman.sock'
                graphRoot = '/var/lib/containers/storage'
            }
            workload = "skalary-04acc4-demo-$scenario"; network = 'podman'; memoryMiB = 128; cpus = 1; pidsLimit = 64
            pullRequestCommand = 'scripts/factory-loop/Provider.ps1'
            acceptanceCommand = 'scripts/factory-loop/acceptance/PodmanAcceptance.ps1'; signals = @{ PULSE = 'ok' }
        }
        Write-State factory-loop $config
        Write-State provider-scenario @{ mode = 'passed' }
        $plan = Join-Path $root 'docs\implementation-plans\standalone-2026-12-11-abc123-demo'
        [void](New-Item (Join-Path $plan 'assets') -ItemType Directory -Force)
        @'
# abc123: Disposable runtime fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: pending -->

## Assets
- Intent - [assets/intent.md](assets/intent.md)
- Requirements - [assets/requirements.md](assets/requirements.md)
- Risks - [assets/risks.md](assets/risks.md)
- Decisions - [assets/decisions.md](assets/decisions.md)

## Phase 1: Fixture
- [ ] 1.1 Complete the disposable sample request `S`
'@ | Set-Content (Join-Path $plan 'plan.md')
        foreach ($name in 'intent', 'requirements', 'risks', 'decisions') {
            "# $name`nDisposable real runtime fixture; remote provider is simulated." |
                Set-Content (Join-Path $plan "assets\$name.md")
        }
        Git @('init', '--quiet', '--initial-branch=main')
        Git @('config', 'core.autocrlf', 'false')
        Import-Module (Join-Path $demo 'native\factory-loop\skills\ci\scripts\PlanState.psm1') -DisableNameChecking
        $digest = Get-PlanningContextDigest -PlanDir $plan
        (Get-Content (Join-Path $plan 'plan.md') -Raw).Replace('planning-confirmed: pending',
            "planning-confirmed: sha256:$digest") | Set-Content (Join-Path $plan 'plan.md') -NoNewline
        Git @('add', '--', 'docs')
        Git @('commit', '--quiet', '-m', 'Confirmed disposable fixture criteria')
        Git @('switch', '--quiet', '-c', 'feature/sample')
        $application = Join-Path $root 'application'
        [void](New-Item $application -ItemType Directory)
        Copy-Item (Join-Path $PSScriptRoot 'fixtures\podman-demo\app.cjs') $application
        @{ name = $scenario } | ConvertTo-Json -Compress | Set-Content (Join-Path $application 'scenario.json')
        @"
FROM sha256:638ba469d588b3cb0f612c751f2442c1d2a4a06cc31cef4ad06a5b8cb9dd193e
LABEL skalary.demo.scope="04acc4-20261211" skalary.demo.scenario="$scenario"
WORKDIR /app
COPY app.cjs scenario.json ./
CMD ["node", "app.cjs"]
"@ | Set-Content (Join-Path $application 'Containerfile')
        Git @('add', '--', 'application', 'scripts')
        Git @('commit', '--quiet', '-m', 'Deterministic sample; simulated PR provider')
        $source = (Git @('rev-parse', 'HEAD')).Trim()
        & (Join-Path $scripts 'Start-FactoryLoopChain.ps1') -RepoRoot $root -ChainId "demo-$scenario" `
            -WorkItemId simulated-item -PlanReference abc123 -Branch feature/sample -SourceSha $source `
            -TestDelivery | Out-Null
        $phases.Add(@{ phase = "$scenario-setup-start"; elapsedSeconds = [math]::Round($phaseClock.Elapsed.TotalSeconds, 3) })
        (Tick).stage | Should -BeExactly 'awaiting-checks'
        (Tick).stage | Should -BeExactly 'awaiting-test-merge'
        Git @('switch', '--quiet', 'main')
        Git @('merge', '--quiet', '--no-ff', 'feature/sample', '-m', 'Approved local fixture merge; provider simulated')
        $merge = (Git @('rev-parse', 'HEAD')).Trim()
        Write-State provider-scenario @{ mode = 'passed'; human = $true; mergeCommit = $merge }
        (Tick -Continue).stage | Should -BeExactly 'test-image'
        (Tick).stage | Should -BeExactly 'test-container'
        (Tick).stage | Should -BeExactly 'test-container-read'
        (Tick).stage | Should -BeExactly 'test-functional-acceptance'
        $state = Tick
        if ($scenario -ceq 'wrong-result') {
            $state.outcome | Should -BeExactly 'test-failed'
            $state.reason | Should -BeExactly 'test-functional-result-mismatch'
        }
        else {
            $state.stage | Should -BeExactly 'test-bounded-observation'
            Start-Sleep -Milliseconds 1600
            $state = Tick
            if ($scenario -ceq 'missing-coverage') {
                $state.outcome | Should -BeExactly 'blocked'
                $state.reason | Should -BeExactly 'test-observation-coverage-inconclusive'
                $logs = @(podman --remote=true --connection podman-machine-default-root logs $state.testDeploymentId)
                $LASTEXITCODE | Should -Be 0
                $logs.Count | Should -Be 0
            }
            else {
                $state.outcome | Should -BeExactly 'test-accepted'
                $state.testObservation.eventCount | Should -BeGreaterThan 0
                $state.testObservation.failureCount | Should -Be 0
                $state.testObservation.instanceId | Should -BeExactly $state.testDeploymentId
                $state.testObservation.imageId | Should -BeExactly $state.imageId
            }
        }
        $state.mergeCommit | Should -BeExactly $merge
        $state.artifactDigest | Should -MatchExactly '^[0-9a-f]{64}$'
        $state.imageId | Should -MatchExactly '^sha256:[0-9a-f]{64}$'
        $container = podman --remote=true --connection podman-machine-default-root container inspect `
            --format '{{json .}}' $state.testDeploymentId | ConvertFrom-Json
        $LASTEXITCODE | Should -Be 0
        ('sha256:' + $container.Image.Replace('sha256:', '')) | Should -BeExactly $state.imageId
        $container.HostConfig.Memory | Should -Be 134217728
        $container.HostConfig.PidsLimit | Should -Be 64
        $container.HostConfig.CpuQuota | Should -Be $container.HostConfig.CpuPeriod
        @($container.Mounts) | Should -HaveCount 0
        @((Read-State provider-fixture).calls.action | Select-Object -Unique) |
            Should -Be @('reconcile', 'open', 'checks', 'read')
        $state = Read-State
        $summary = @{
            scenario = $scenario; source = $source; merge = $merge; artifact = $state.artifactDigest
            image = $state.imageId; container = $state.testDeploymentId; outcome = $state.outcome
            reason = $state.reason; observation = $state['testObservation']
            requestedFromUtc = $state.telemetryStartedAtUtc; observationSeconds = $state.observationSeconds
            provider = 'simulated'; runtime = 'real Podman'
        }
        $summary | ConvertTo-Json -Depth 12 -Compress | Set-Content (Join-Path $demo "$scenario.result.json")
    }
}
