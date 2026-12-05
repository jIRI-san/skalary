#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native plugin consumer resource helpers' {
    BeforeAll {
        $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:nativeNames = @('autopilot', 'continue-implementation', 'create-implementation-plan',
            'design-review', 'code-review', 'factory-loop', 'skalary-config')
        $script:publisher = Join-Path $TestDrive 'publisher'
        $script:nativeRoot = Join-Path $script:publisher 'plugins'
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:nativeRevision = New-NativePublisherFixture -RepoRoot $repo -Publisher $script:publisher -Name $script:nativeNames
        Import-Module (Join-Path $script:nativeRoot 'autopilot\scripts\NativePluginSource.psm1') -Force
    }

    It 'test:NativePlugins.CleanConsumer executes admitted native helpers and Podman COPY sources independently of the publisher and consumer' {
        $source = New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $script:nativeNames `
            -LauncherPath (Join-Path $script:nativeRoot 'autopilot\scripts\launch.ps1')
        $consumer = Join-Path $TestDrive 'native-complete-consumer'
        New-Item -ItemType Directory -Path $consumer | Out-Null
        git -C $consumer init -q
        $hiddenPublisher = "$script:publisher-hidden"
        Move-Item -LiteralPath $script:publisher -Destination $hiddenPublisher
        Push-Location $consumer
        try {
            $plugins = Join-Path $source.Root 'plugins'
            (Get-Item (Join-Path $plugins 'create-implementation-plan\skills\cip\assets\plan-template.md')).IsReadOnly |
                Should -BeTrue -Because 'native resources must remain separate from writable consumer state'
            $planner = Join-Path $plugins 'create-implementation-plan\skills\cep\scripts\New-Plan.ps1'
            $created = & $planner -Title 'Native gate' -Slug native-gate -PlanId abc127 -RepoRoot $consumer
            Confirm-NativeFixturePlan $created.PlanFile $consumer $plugins
            Import-Module (Join-Path $plugins 'continue-implementation/skills/ci/scripts/DirectWorkflow.psm1') -Force -DisableNameChecking
            (Test-PlanCriteriaBaseline -RepoRoot $consumer -PlanReference abc127).Status | Should -BeExactly ready
            $autopilot = Join-Path $plugins 'autopilot'
            Import-Module (Join-Path $autopilot 'skills/autopilot/scripts/PlanState.psm1') -Force -DisableNameChecking
            (Get-PlanInventory -RepoRoot $consumer).Id | Should -BeExactly abc127
            foreach ($relative in 'code-review/skills/cr', 'design-review/skills/dr') {
                $reader = Join-Path $plugins "$relative/scripts/Get-DirectPlanArtifactConsumerContext.ps1"
                $context = & $reader -RepoRoot $consumer -PlanId abc127 -ArtifactKind Intent `
                    -Relationship operator-selected -Format Json | ConvertFrom-Json
                $context.accepted[0].authority | Should -BeExactly 'historical-context-only'
            }
            Import-Module (Join-Path $plugins 'continue-implementation\skills\ci\scripts\TerminalFeedback.psm1') `
                -Force -DisableNameChecking
            $scope = Join-Path $plugins 'code-review\agents\scripts\Get-ReviewScope.ps1'
            @(& $scope -Mode paths -Paths docs -RepoRoot $consumer).Count | Should -BeGreaterThan 0
            $factory = Join-Path $plugins 'factory-loop\skills\factory-loop\scripts'
            $preview = & (Join-Path $factory 'Setup-FactoryLoop.ps1') -Action preview -RepoRoot $consumer | ConvertFrom-Json
            @($preview.files).Count | Should -Be 3
            & (Join-Path $factory 'Setup-FactoryLoop.ps1') -Action apply -RepoRoot $consumer -ExpectedDigest $preview.digest | Out-Null
            Import-Module (Join-Path $factory 'FactoryLoop.Runtime.psm1') -Force -PassThru -DisableNameChecking |
                ForEach-Object {
                    (& $_ { param($root) Get-FactoryLoopCriteriaBaseline -RepoRoot $root -PlanReference abc127 } $consumer).Status |
                        Should -BeExactly ready
                }
            $reader = Join-Path $plugins 'skalary-config\skills\skalary-config\scripts\Read-SkalaryConfig.ps1'
            $state = & $reader -Action preview -Category autopilot -RepoRoot $consumer -AutopilotRoot $autopilot | ConvertFrom-Json
            $state.SourceDigest | Should -Match '^[a-f0-9]{64}$'
            foreach ($line in Get-Content (Join-Path $autopilot 'devcontainer\Dockerfile')) {
                if ($line -notmatch '^COPY (.+) \S+$') { continue }
                foreach ($relative in $Matches[1] -split ' ') {
                    Test-Path -LiteralPath (Join-Path $source.Root $relative) | Should -BeTrue -Because "Podman must transport $relative from the admitted source"
                }
            }
            $entry = Get-Content (Join-Path $autopilot 'scripts\container-entrypoint.sh') -Raw
            $entry | Should -Match '"\$\{NATIVE_PLUGIN_ARGS\[@\]\}"'
            Test-Path (Join-Path $consumer '.github') | Should -BeFalse
            Test-Path (Join-Path $consumer 'plugins') | Should -BeFalse
            Test-Path (Join-Path $consumer 'scripts\skalary') | Should -BeFalse
        }
        finally {
            Pop-Location
            Move-Item -LiteralPath $hiddenPublisher -Destination $script:publisher
            Remove-Item -LiteralPath $source.Root -Recurse -Force
        }
    }
}
