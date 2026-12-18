Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Autopilot model configuration' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
        $script:pluginRoot = Join-Path $PSScriptRoot '../../plugins/autopilot'
        $script:repoConfig = Get-Content -LiteralPath (Join-Path $repoRoot '.autopilot.json') -Raw | ConvertFrom-Json
        $script:example = Get-Content -LiteralPath (Join-Path $pluginRoot '.autopilot.json.example') -Raw | ConvertFrom-Json
        $script:schemaPath = Join-Path $pluginRoot 'schemas/autopilot.schema.json'
        $script:schema = Get-Content -LiteralPath $schemaPath -Raw | ConvertFrom-Json
        $script:launcher = Get-Content -LiteralPath (Join-Path $pluginRoot 'scripts/launch.ps1') -Raw
        $script:hostLauncher = Get-Content -LiteralPath (Join-Path $pluginRoot 'scripts/launch-host.ps1') -Raw
        $script:containerEntrypoint = Get-Content -LiteralPath (Join-Path $pluginRoot 'scripts/container-entrypoint.sh') -Raw
        $script:sandboxLauncher = Get-Content -LiteralPath (Join-Path $pluginRoot 'scripts/launch-sandbox.ps1') -Raw
        $script:environmentWriter = Get-Content -LiteralPath (Join-Path $pluginRoot 'scripts/prepare-env-file.ps1') -Raw
        $script:agent = Get-Content -LiteralPath (Join-Path $pluginRoot 'agents/autopilot.agent.md') -Raw
        $script:modelPolicyPath = Join-Path $repoRoot 'tools/model-allowlist.psd1'
        $script:modelPolicy = Import-PowerShellDataFile -LiteralPath $modelPolicyPath
        $script:containerLauncher = Get-Content (Join-Path $pluginRoot 'scripts\launch-container.ps1') -Raw
        $script:wholeEntrypoint = Join-Path $pluginRoot 'scripts\ci-container-entrypoint.sh'

        function New-OptInPolicy {
            $policy = Import-PowerShellDataFile -LiteralPath $modelPolicyPath
            foreach ($alias in $policy.Aliases.Keys) {
                $policy.Aliases[$alias]['DesiredFusionTier'] = if ($alias.EndsWith('-low')) { 'standard' } else { 'high' }
            }
            return $policy
        }

        function Get-WholeContainerSelection {
            param([string]$PolicyPath)
            $content = Get-Content -LiteralPath $wholeEntrypoint -Raw
            $command = [regex]::Match($content, "(?s)selection=`"\`$\(pwsh -NoProfile -Command '(?<body>.*?)'\)").Groups['body'].Value
            $command | Should -Not -BeNullOrEmpty
            & ([scriptblock]::Create($command.Replace(
                '/opt/skalary/plugins/autopilot/skills/autopilot/assets/model-aliases.psd1',
                "'$($PolicyPath.Replace("'", "''"))'"
            )))
        }

        function Resolve-LauncherModel {
            [CmdletBinding()]
            param($Config, $Policy = $script:modelPolicy, [string]$Mode = 'next-phase', [int]$Phase)
            $target = @{ Mode = $Mode }
            if ($PSBoundParameters.ContainsKey('Phase')) { $target.Phase = $Phase }
            $ModelPolicy = $Policy
            $ModelAliasesPath = 'fixture-policy'
            $resolution = [regex]::Match($launcher, '(?s)\$allowedAliases =.*?(?=# --- Validate build/test commands)').Value
            & ([scriptblock]::Create($resolution))
            if ($Mode -in @('app-phase', 'app-finalization')) {
                $effectiveRuntime = 'container'; $FactoryRepair = $false
                $Branch = 'integration'; $WorkerBranch = 'isolated-worker'; $ExpectedStartCommit = 'a' * 40
                $override = [regex]::Match($launcher, '(?s)\$appWorker =.*?(?=if \(\$FactoryRepair -and)').Value
                . ([scriptblock]::Create("param([string]`$Mode, [int]`$Phase)`n" + $override)) @target
            }
            $Config
        }

        function Get-HostDefinitions {
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseInput($hostLauncher, [ref]$null, [ref]$errors)
            $errors | Should -BeNullOrEmpty
            @($ast.FindAll({ param($node)
                $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -in @('ConvertTo-CmdQuotedToken', 'ConvertTo-PowerShellQuotedToken', 'Invoke-CopilotPhase')
            }, $true).Extent.Text) -join "`n"
        }

        function Get-HostRequest {
            param($Config, [string]$Type)
            $NativeSource = [pscustomobject]@{ Root = $TestDrive; Companions = @('autopilot') }
            $definitions = Get-HostDefinitions
            $construction = $definitions.Substring(0, $definitions.IndexOf('    $process = New-Object System.Diagnostics.Process'))
            . ([scriptblock]::Create($construction + "`n    return `$psi`n}"))
            Invoke-CopilotPhase -PhaseNumber 2 -CopilotToken fixture -Cwd $TestDrive -PlanRelPath fixture `
                -CopilotPath 'C:\fixture path\copilot' -CopilotType $Type -ExtraArgs @('--add-dir', 'C:\fixture path') `
                -Model $Config.model -FusionTier $Config.fusionTier -ContextTier $Config.context `
                -ReasoningEffort $Config.reasoningEffort
        }

        function Get-SandboxBootstrap {
            param($Config, [string]$Mode = 'next-phase')
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseInput($sandboxLauncher, [ref]$null, [ref]$errors)
            $errors | Should -BeNullOrEmpty
            $assignment = $ast.Find({ param($node)
                $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and
                $node.Left.Extent.Text -eq '$bootstrapContent'
            }, $true)
            $PlanSlug = 'fixture'; $Branch = 'isolated-worker'; $StartBranch = 'integration'
            $ExpectedStartCommit = 'a' * 40; $TrustedInternalRetry = $false; $Phase = 2
            & ([scriptblock]::Create($assignment.Extent.Text + '; $bootstrapContent'))
        }

        function Invoke-ContainerModelRequest {
            param([string]$Model, [string]$Tier)
            $output = & bash -c '
                source "${1//\\//}"
                export COPILOT_MODEL="$2" COPILOT_FUSION_TIER="$3"
                autopilot_model_args
            ' -- (Join-Path $pluginRoot 'scripts\container-entrypoint.sh') $Model $Tier 2>&1
            [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = @($output | ForEach-Object ToString) }
        }

        function Get-ContainerCliRequest {
            param($Config)
            $call = [regex]::Match($containerEntrypoint, '(?ms)^        copilot -p.*? &$').Value.Replace("`r", '')
            $call | Should -Not -BeNullOrEmpty
            $body = @'
source "${1//\\//}"
export COPILOT_MODEL="$2" COPILOT_FUSION_TIER="$3" COPILOT_CONTEXT="$4" COPILOT_REASONING_EFFORT="$5"
MODEL_OUTPUT="$(autopilot_model_args)" || exit $?
mapfile -t MODEL_ARGS <<< "$MODEL_OUTPUT"
NATIVE_PLUGIN_ARGS=(--plugin-dir fixture)
TARGET_PROMPT=bounded TARGET_SESSION_ID=fixture USAGE_OUTPUT=usage.json SHARE_PATH=transcript.md
copilot() { printf '%s\n' "$@"; return 23; }
'@
            $output = & bash -c ($body + "`n" + $call + "`nwait `$!") -- `
                (Join-Path $pluginRoot 'scripts\container-entrypoint.sh') $Config.model $Config.fusionTier `
                $Config.context $Config.reasoningEffort
            [pscustomobject]@{ ExitCode = $LASTEXITCODE; Arguments = @($output | ForEach-Object ToString) }
        }

        function Invoke-InvalidModelLaunch {
            param([AllowEmptyString()][string]$Model, $Publisher, $Revision, $Companions,
                [string]$Context = 'default', [string]$Effort = 'medium')

            $fixtureRoot = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            git init --quiet $fixtureRoot
            $skills = Join-Path $Publisher 'plugins/create-implementation-plan/skills'
            $created = & (Join-Path $skills 'cip/scripts/New-Plan.ps1') -Title 'Test model' -Slug model -PlanId abc123 -RepoRoot $fixtureRoot
            Confirm-NativeFixturePlan $created.PlanFile $fixtureRoot (Join-Path $Publisher 'plugins')
            [ordered]@{
                runtime = 'host'
                copilotAuth = 'oauth'
                gitProvider = 'github'
                gitAuth = 'oauth'
                model = $Model
                context = $Context
                reasoningEffort = $Effort
                git = [ordered]@{ name = 'Test'; email = 'test@example.com' }
                maxIterationsPerStep = 1
                build = 'npm run build'
                test = 'npm test'
            } | ConvertTo-Json -Depth 10 |
                Set-Content -LiteralPath (Join-Path $fixtureRoot '.autopilot.json') -Encoding utf8NoBOM

            $start = [System.Diagnostics.ProcessStartInfo]::new()
            $start.FileName = (Get-Command pwsh -CommandType Application | Select-Object -First 1).Source
            $start.WorkingDirectory = $fixtureRoot
            $start.UseShellExecute = $false
            $start.RedirectStandardOutput = $true
            $start.RedirectStandardError = $true
            foreach ($argument in @(
                    '-NoProfile', '-File', (Join-Path $Publisher 'plugins/autopilot/scripts/launch.ps1'),
                    '-PlanSlug', $created.FolderName, '-Mode', 'next-phase',
                    '-NativePublisher', $Publisher, '-NativeRevision', $Revision, '-NativeCompanions', $Companions
                )) {
                [void]$start.ArgumentList.Add($argument)
            }

            $process = [System.Diagnostics.Process]::new()
            $process.StartInfo = $start
            [void]$process.Start()
            $stdout = $process.StandardOutput.ReadToEndAsync()
            $stderr = $process.StandardError.ReadToEndAsync()
            $process.WaitForExit()
            return [pscustomobject]@{
                ExitCode = $process.ExitCode
                Output = $stdout.Result + $stderr.Result
            }
        }
    }

    It 'test:AiCreditBudget.AutopilotDefaults resolves the mid alias to the shared workhorse profile' {
        foreach ($config in @($repoConfig, $example)) {
            $config.model | Should -Be 'primary-model-mid'
            $config.PSObject.Properties['context'] | Should -BeNullOrEmpty
            $config.PSObject.Properties['reasoningEffort'] | Should -BeNullOrEmpty
            $resolved = Resolve-LauncherModel ($config | ConvertTo-Json -Depth 10 | ConvertFrom-Json)
            $resolved.model | Should -BeExactly 'gpt-6.2-sol'
            $resolved.context | Should -BeExactly 'default'
            $resolved.reasoningEffort | Should -BeExactly 'xhigh'
        }
        $agent | Should -Not -Match '(?m)^model:'
    }

    It 'allows explicit context and effort overrides without requiring duplicated defaults' {
        $schema.required | Should -Not -Contain 'context'
        $schema.properties.context.enum | Should -Be @('default', 'long_context')
        $schema.required | Should -Not -Contain 'reasoningEffort'
        $schema.properties.reasoningEffort.enum | Should -Contain 'medium'
        $schema.properties.reasoningEffort.enum | Should -Contain 'high'
    }

    It 'rejects model aliases outside the canonical map before runtime dispatch' {
        @($script:modelPolicy.Aliases.Keys).Count | Should -Be 6
        $schema.properties.model.pattern | Should -Be '^(?:primary-model|secondary-model)-(?:low|mid|high)$'
        $invalidConfig = Get-Content -LiteralPath (
            Join-Path $pluginRoot '.autopilot.json.example'
        ) -Raw | ConvertFrom-Json
        $invalidConfig.model = 'unsupported-premium-model'
        $schemaErrors = $null
        $isValid = ($invalidConfig | ConvertTo-Json -Depth 20) |
            Test-Json -SchemaFile $schemaPath -ErrorVariable schemaErrors -ErrorAction SilentlyContinue
        $isValid | Should -BeFalse
        @($schemaErrors).Count | Should -BeGreaterThan 0
        $launcher | Should -Match '\$Config\.model -cnotin \$allowedAliases'
        $launcher | Should -Match 'Invalid model alias.*in \.autopilot\.json'
        $launcher | Should -Match '\$Config\.model = \$resolvedModel'
        $modelValidation = $launcher.IndexOf('$Config.model -cnotin $allowedAliases')
        $buildValidation = $launcher.IndexOf('# --- Validate build/test commands against allowlist ---')
        $runtimeDispatch = $launcher.IndexOf('# --- Determine runtime ---')
        $modelValidation | Should -BeGreaterOrEqual 0
        $modelValidation | Should -BeLessThan $buildValidation
        $modelValidation | Should -BeLessThan $runtimeDispatch
    }

    It 'test:ModelRouting.UnsupportedRuntimeStop rejects invalid configured selections before runtime or authentication actions' {
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $publisher = Join-Path $TestDrive 'publisher'
        $names = 'autopilot', 'continue-implementation', 'create-implementation-plan', 'code-review', 'design-review'
        $revision = New-NativePublisherFixture -RepoRoot $repoRoot -Publisher $publisher -Name $names
        foreach ($model in @('', 'unsupported-premium-model')) {
            $result = Invoke-InvalidModelLaunch $model $publisher $revision ($names -join ',')
            $result.ExitCode | Should -Be 1
            $result.Output | Should -Match 'Invalid model alias'
            $result.Output | Should -Not -Match 'Runtime:|Fetching credentials|Validating authentication'
        }
        foreach ($selection in @(
            @{ Context = 'invalid'; Effort = 'medium'; Error = 'Invalid context' }
            @{ Context = 'default'; Effort = 'invalid'; Error = 'Invalid reasoningEffort' }
        )) {
            $result = Invoke-InvalidModelLaunch 'primary-model-low' $publisher $revision ($names -join ',') `
                -Context $selection.Context -Effort $selection.Effort
            $result.ExitCode | Should -Be 1
            $result.Output | Should -Match $selection.Error
            $result.Output | Should -Not -Match 'Runtime:|Fetching credentials|Validating authentication'
        }
    }

    It 'passes resolved model, effort, and context in host mode' {
        $hostLauncher | Should -Match "\['COPILOT_MODEL'\]\s*=\s*\`$Model"
        $hostLauncher | Should -Match "ArgumentList\.Add\('--effort'\)"
        $hostLauncher | Should -Match 'ConvertTo-PowerShellQuotedToken -Token \$ReasoningEffort'
        $hostLauncher | Should -Match "ArgumentList\.Add\('--context'\)"
        $hostLauncher | Should -Match '\bContextTier\b'
    }

    It 'passes resolved model, effort, and context in container mode' {
        $containerEntrypoint | Should -Match 'MODEL_OUTPUT="\$\(autopilot_model_args\)"'
        $containerEntrypoint | Should -Match '--effort "\$\{COPILOT_REASONING_EFFORT\}"'
        $containerEntrypoint | Should -Match '--context "\$\{COPILOT_CONTEXT\}"'
        $environmentWriter | Should -Match '\bCOPILOT_CONTEXT\b'
    }

    It 'passes resolved model, effort, and context in sandbox mode' {
        $sandboxLauncher.Contains("`$modelArgs = @('--model', '`$(`$Config.model)')") | Should -BeTrue
        $sandboxLauncher.Contains("--effort '`$(`$Config.reasoningEffort)'") | Should -BeTrue
        $sandboxLauncher.Contains("--context '`$(`$Config.context)'") | Should -BeTrue
    }

    It 'test:AiCreditBudget.LongContextOptIn preserves explicit effort and context overrides' {
        $config = Resolve-LauncherModel ([pscustomobject]@{
            model = 'primary-model-mid'; context = 'long_context'; reasoningEffort = 'medium'
        })
        $config.model | Should -BeExactly 'gpt-6.2-sol'
        $config.context | Should -BeExactly 'long_context'
        $config.reasoningEffort | Should -BeExactly 'medium'
    }

    It 'test:ModelRouting.AutopilotInvocation defaults to direct host and retained App requests' {
        foreach ($alias in @('primary-model-low', 'primary-model-mid', 'primary-model-high')) {
            $config = Resolve-LauncherModel ([pscustomobject]@{
                model = $alias
            })
            $config.fusionTier | Should -BeExactly ''
            $request = Get-HostRequest $config exe
            $request.ArgumentList | Should -Contain $modelPolicy.Aliases[$alias].Model
            $request.ArgumentList | Should -Not -Contain '--fusion-tier'
            $request.ArgumentList[[Array]::IndexOf(@($request.ArgumentList), '--effort') + 1] | Should -BeExactly 'xhigh'
            $request.ArgumentList[[Array]::IndexOf(@($request.ArgumentList), '--context') + 1] | Should -BeExactly 'default'
        }
        $worker = Resolve-LauncherModel ([pscustomobject]@{
            model = 'primary-model-low'; context = 'long_context'; reasoningEffort = 'medium'
        }) -Mode app-phase -Phase 2
        $worker.modelAlias | Should -BeExactly 'primary-model-high'
        $worker.model | Should -BeExactly 'gpt-6.2-sol'
        $worker.fusionTier | Should -BeExactly ''
        $worker.context | Should -BeExactly 'default'
        $worker.reasoningEffort | Should -BeExactly 'high'
    }

    It 'test:ModelRouting.AutopilotInvocation opts in only the configured primary alias' {
        foreach ($level in 'low', 'mid', 'high') {
            $policy = Import-PowerShellDataFile -LiteralPath $modelPolicyPath
            $selected = "primary-model-$level"
            $tier = if ($level -eq 'low') { 'standard' } else { 'high' }
            $policy.Aliases[$selected]['DesiredFusionTier'] = $tier
            foreach ($alias in $policy.Aliases.Keys) {
                $config = Resolve-LauncherModel ([pscustomobject]@{ model = $alias }) -Policy $policy
                if ($alias -ceq $selected) {
                    $config.model | Should -BeExactly 'fusion'
                    $config.fusionTier | Should -BeExactly $tier
                }
                else {
                    $config.model | Should -BeExactly $policy.Aliases[$alias].Model
                    $config.fusionTier | Should -BeExactly ''
                }
            }
        }
    }

    It 'test:ModelRouting.AutopilotInvocation captures opted-in alias requests in each host branch and generated Sandbox call' {
        $policy = New-OptInPolicy
        foreach ($alias in $modelPolicy.Aliases.Keys) {
            $config = Resolve-LauncherModel ([pscustomobject]@{
                model = $alias; context = 'long_context'; reasoningEffort = 'medium'
                git = [pscustomobject]@{ name = 'Fixture'; email = 'fixture@example.invalid' }
            }) -Policy $policy
            $tier = if ($alias.EndsWith('-low')) { 'standard' } else { 'high' }
            $config.modelAlias | Should -BeExactly $alias
            $config.model | Should -BeExactly 'fusion'
            $config.fusionTier | Should -BeExactly $tier
            foreach ($type in @('exe', 'ps1', 'cmd', 'bat')) {
                $request = Get-HostRequest $config $type
                $request.EnvironmentVariables['COPILOT_MODEL'] | Should -BeExactly 'fusion'
                $request.WorkingDirectory | Should -BeExactly $TestDrive
                if ($type -eq 'exe') {
                    $tokens = @($request.ArgumentList)
                    $tokens[[Array]::IndexOf($tokens, '--model') + 1] | Should -BeExactly 'fusion'
                    $tokens[[Array]::IndexOf($tokens, '--fusion-tier') + 1] | Should -BeExactly $tier
                    $tokens[[Array]::IndexOf($tokens, '--context') + 1] | Should -BeExactly 'long_context'
                    $tokens[[Array]::IndexOf($tokens, '--effort') + 1] | Should -BeExactly 'medium'
                }
                else {
                    $request.Arguments | Should -Match '"--model" "fusion"'
                    $request.Arguments | Should -Match "`"--fusion-tier`" `"$tier`""
                    $request.Arguments | Should -Match '--context "long_context"'
                    $request.Arguments | Should -Match '--effort "medium"'
                }
            }
            $generated = Get-SandboxBootstrap $config
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseInput($generated, [ref]$null, [ref]$errors)
            $errors | Should -BeNullOrEmpty
            $setup = [regex]::Match($generated, '(?s)# --- Set environment ---(?<body>.*?)# --- Configure git').Groups['body'].Value
            $originalEnvironment = @{}
            foreach ($name in @('COPILOT_GITHUB_TOKEN', 'GH_TOKEN', 'COPILOT_ALLOW_ALL', 'COPILOT_MODEL')) {
                $originalEnvironment[$name] = [Environment]::GetEnvironmentVariable($name)
            }
            $Token = 'fixture'
            $captureFunctionCreated = $false
            try {
                . ([scriptblock]::Create($setup))
                function copilot { $script:captured = @($args) }
                $captureFunctionCreated = $true
                $nativeArgs = @('--plugin-dir', 'fixture'); $prompt = 'bounded fixture'
                $usageName = 'usage.json'; $sharePath = 'transcript.md'
                $calls = @($ast.FindAll({ param($node)
                    $node -is [System.Management.Automation.Language.CommandAst] -and $node.GetCommandName() -eq 'copilot'
                }, $true) | Where-Object { $_.Extent.Text -match '@modelArgs' })
                $calls.Count | Should -Be 2
                foreach ($call in $calls) {
                    & ([scriptblock]::Create($call.Extent.Text))
                    $captured[[Array]::IndexOf($captured, '--model') + 1] | Should -BeExactly 'fusion'
                    $captured[[Array]::IndexOf($captured, '--fusion-tier') + 1] | Should -BeExactly $tier
                    $captured[[Array]::IndexOf($captured, '--context') + 1] | Should -BeExactly 'long_context'
                    $captured[[Array]::IndexOf($captured, '--effort') + 1] | Should -BeExactly 'medium'
                }
            }
            finally {
                if ($captureFunctionCreated) { Remove-Item Function:\copilot }
                foreach ($name in $originalEnvironment.Keys) {
                    if ($null -eq $originalEnvironment[$name]) {
                        $path = "Env:\$name"
                        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
                    }
                    else {
                        [Environment]::SetEnvironmentVariable($name, $originalEnvironment[$name])
                    }
                }
            }
        }
    }

    It 'test:ModelRouting.AutopilotInvocation captures container environment, emitted arguments and retained App overrides' {
        $policy = New-OptInPolicy
        foreach ($mode in @('next-phase', 'app-phase', 'app-finalization')) {
            foreach ($alias in @('primary-model-low', 'primary-model-mid', 'secondary-model-high')) {
                $saved = [pscustomobject]@{
                    model = $alias; context = 'long_context'; reasoningEffort = 'medium'
                    git = [pscustomobject]@{ name = 'Fixture'; email = 'fixture@example.invalid' }
                }
                $parameters = @{ Config = ($saved | ConvertTo-Json | ConvertFrom-Json); Mode = $mode; Policy = $policy }
                if ($mode -eq 'app-phase') { $parameters.Phase = 2 }
                $config = Resolve-LauncherModel @parameters
                $saved.model | Should -BeExactly $alias
                $tier = if ($mode -ne 'next-phase' -or -not $alias.EndsWith('-low')) { 'high' } else { 'standard' }
                $context = if ($mode -eq 'next-phase') { 'long_context' } else { 'default' }
                $effort = if ($mode -eq 'next-phase') { 'medium' } else { 'high' }
                $config.fusionTier | Should -BeExactly $tier
                $config.context | Should -BeExactly $context
                $config.reasoningEffort | Should -BeExactly $effort
                $envFile = & (Join-Path $pluginRoot 'scripts\prepare-env-file.ps1') -Config $config -Token fixture `
                    -ExpectedStartCommit ('a' * 40) -Branch integration
                try {
                    $environment = Get-Content $envFile
                    $environment | Should -Contain 'COPILOT_MODEL=fusion'
                    $environment | Should -Contain "COPILOT_FUSION_TIER=$tier"
                    $environment | Should -Contain "COPILOT_CONTEXT=$context"
                    $environment | Should -Contain "COPILOT_REASONING_EFFORT=$effort"
                    $environment | Should -Contain ('EXPECTED_START_COMMIT=' + ('a' * 40))
                    $EnvFilePath = $envFile; $ContainerName = 'fixture'; $Branch = 'worker'; $Phase = 2
                    $FeedPath = ''; $ImageName = 'admitted-image'; $PlanSlug = 'fixture'; $Mode = $mode
                    $construction = [regex]::Match($containerLauncher, '(?s)\$podmanArgs =.*?(?=# The container call)').Value
                    . ([scriptblock]::Create($construction))
                    $podmanArgs[[Array]::IndexOf($podmanArgs, '--env-file') + 1] | Should -BeExactly $envFile
                    $podmanArgs[-1] | Should -BeExactly $mode
                    if ($mode -ne 'next-phase') { $podmanArgs | Should -Contain 'APP_CI_WORKER=true' }
                    $result = Invoke-ContainerModelRequest fusion $tier
                    $result.ExitCode | Should -Be 0
                    $result.Output | Should -BeExactly @('--model', 'fusion', '--fusion-tier', $tier)
                    $request = Get-ContainerCliRequest $config
                    $request.ExitCode | Should -Be 23
                    $tokens = $request.Arguments
                    $tokens[[Array]::IndexOf($tokens, '--model') + 1] | Should -BeExactly 'fusion'
                    $tokens[[Array]::IndexOf($tokens, '--fusion-tier') + 1] | Should -BeExactly $tier
                    $tokens[[Array]::IndexOf($tokens, '--context') + 1] | Should -BeExactly $context
                    $tokens[[Array]::IndexOf($tokens, '--effort') + 1] | Should -BeExactly $effort
                    $generated = Get-SandboxBootstrap $config $mode
                    $generated | Should -Match "'--fusion-tier', .fusionTier"
                    $generated | Should -Match "--context '$context' --effort '$effort'"
                }
                finally { Remove-Item -LiteralPath (Split-Path $envFile -Parent) -Recurse -Force }
            }
        }
    }

    It 'test:ModelRouting.AutopilotInvocation reads direct defaults and explicit High from the admitted whole-container policy' {
        Get-WholeContainerSelection $modelPolicyPath | Should -BeExactly 'gpt-6.2-sol'
        $path = Join-Path $TestDrive 'whole-container-opt-in.psd1'
        $alias = "'primary-model-high' = @{"
        $policyText = (Get-Content -LiteralPath $modelPolicyPath -Raw).Replace(
            $alias, "$alias`n            DesiredFusionTier = 'high'"
        )
        Set-Content -LiteralPath $path -Value $policyText
        Get-WholeContainerSelection $path | Should -BeExactly 'fusion'
    }

    It 'retained App container accepts only the pinned direct model at high/default' {
        $pin = Get-WholeContainerSelection $modelPolicyPath
        $pin | Should -BeExactly 'gpt-6.2-sol'
        & bash -c '
            source "${1//\\//}"
            export RETAINED_PIN="$2"
            pwsh() { printf "%s\n" "$RETAINED_PIN"; }
            export COPILOT_FUSION_TIER= COPILOT_CONTEXT=default COPILOT_REASONING_EFFORT=high
            export COPILOT_MODEL="$RETAINED_PIN"
            app_worker_model_is_admitted || exit 1
            export COPILOT_MODEL=gpt-6.1-sol
            if app_worker_model_is_admitted; then exit 1; fi
            export COPILOT_MODEL="$RETAINED_PIN" COPILOT_REASONING_EFFORT=xhigh
            if app_worker_model_is_admitted; then exit 1; fi
            exit 0
        ' -- (Join-Path $pluginRoot 'scripts\container-entrypoint.sh') $pin
        $LASTEXITCODE | Should -Be 0
    }

    It 'test:ModelRouting.AutopilotInvocation emits explicit whole-container High with high/default ownership' {
        $content = Get-Content $wholeEntrypoint -Raw
        $output = & bash -c '
            source "${1//\\//}"
            pwsh() { printf "%s\n" "$SELECTION"; }
            export SELECTION="$2"
            ci_container_model_args
        ' -- $wholeEntrypoint fusion 2>&1
        $LASTEXITCODE | Should -Be 0
        @($output | ForEach-Object ToString) | Should -BeExactly @(
            '--model', 'fusion', '--fusion-tier', 'high', '--context', 'default', '--effort', 'high'
        )
        $content | Should -Match '"\$\{model_args\[@\]\}"'
        $content | Should -Match 'model_output=.*\|\| preserve 42'
    }

    It 'test:ModelRouting.UnsupportedRuntimeStop uses direct defaults and rejects missing, Max or conflicting tiers' {
        $policy = Import-PowerShellDataFile $modelPolicyPath
        foreach ($binding in $policy.Aliases.Values) { $binding.Remove('DesiredFusionTier') }
        $warnings = @()
        $config = Resolve-LauncherModel ([pscustomobject]@{ model = 'primary-model-low' }) -Policy $policy -WarningVariable warnings
        $config.model | Should -BeExactly 'gpt-6-luna'
        $config.fusionTier | Should -BeExactly ''
        $warnings | Should -BeNullOrEmpty
        (Invoke-ContainerModelRequest $config.model '').Output | Should -BeExactly @('--model', 'gpt-6-luna')
        foreach ($tier in @('', 'max', 'invalid')) {
            (Invoke-ContainerModelRequest fusion $tier).ExitCode | Should -Be 2
        }
        (Invoke-ContainerModelRequest gpt-6.1-sol high).ExitCode | Should -Be 2
        $policy.Aliases['primary-model-low'].DesiredFusionTier = 'max'
        { Resolve-LauncherModel ([pscustomobject]@{ model = 'primary-model-low' }) -Policy $policy } |
            Should -Throw '*Invalid DesiredFusionTier*'
        foreach ($config in @(
            [pscustomobject]@{ model = 'fusion'; fusionTier = ''; context = 'default'; reasoningEffort = 'medium' }
            [pscustomobject]@{ model = 'fusion'; fusionTier = 'max'; context = 'default'; reasoningEffort = 'medium' }
            [pscustomobject]@{ model = 'gpt-6.1-sol'; fusionTier = 'high'; context = 'default'; reasoningEffort = 'medium' }
        )) {
            { Get-HostRequest $config exe } | Should -Throw
            { & (Join-Path $pluginRoot 'scripts\prepare-env-file.ps1') -Config $config -Token fixture } |
                Should -Throw '*Fusion environment requires*'
        }
        $output = & bash -c '
            source "${1//\\//}"
            pwsh() { printf "gpt-6.2-sol\n"; }
            ci_container_model_args
            pwsh() { return 23; }
            if ci_container_model_args; then exit 1; else [[ $? == 42 ]] || exit 1; fi
        ' -- $wholeEntrypoint 2>&1
        $LASTEXITCODE | Should -Be 0
        ($output -join "`n") | Should -Match '--model\s+gpt-6.2-sol\s+--context\s+default\s+--effort\s+high'
        ($output -join "`n") | Should -Match 'Whole-container model policy request failed'
        ($output -join "`n") | Should -Not -Match '--fusion-tier'
    }

    It 'test:ModelRouting.UnsupportedRuntimeStop surfaces one rejected host call without a direct-model retry' {
        $fake = Join-Path $TestDrive 'rejected-copilot.ps1'
        $counter = Join-Path $TestDrive 'rejected-calls.txt'
        Set-Content $fake "Add-Content '$counter' 'called'; Write-Output 'Fusion request rejected'; exit 23"
        $NativeSource = [pscustomobject]@{ Root = $TestDrive; Companions = @('autopilot') }
        . ([scriptblock]::Create((Get-HostDefinitions)))
        $result = Invoke-CopilotPhase -PhaseNumber 2 -CopilotToken fixture -Cwd $TestDrive -PlanRelPath fixture `
            -CopilotPath $fake -CopilotType ps1 -ExtraArgs @() -Model fusion -FusionTier standard `
            -ContextTier default -ReasoningEffort medium -ModelAlias primary-model-low -LedgerPlanFolder $TestDrive
        $result.ExitCode | Should -Be 23
        @(Get-Content $counter).Count | Should -Be 1
    }
}