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

    It 'test:AiCreditBudget.AutopilotDefaults uses the mid alias, medium effort, and default context' {
        foreach ($config in @($repoConfig, $example)) {
            $config.model | Should -Be 'primary-model-mid'
            $config.context | Should -Be 'default'
            $config.reasoningEffort | Should -Be 'medium'
        }
        $agent | Should -Not -Match '(?m)^model:'
    }

    It 'keeps long context available as an explicit opt-in' {
        $schema.required | Should -Contain 'context'
        $schema.properties.context.enum | Should -Be @('default', 'long_context')
        $schema.required | Should -Contain 'reasoningEffort'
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

    It 'test:AiCreditBudget.LongContextOptIn keeps every committed autopilot config on default' {
        $configPaths = @(
            (Join-Path $repoRoot '.autopilot.json'),
            (Join-Path $pluginRoot '.autopilot.json.example')
        )
        foreach ($path in $configPaths) {
            (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json).context |
                Should -Be 'default' -Because $path
        }
    }

    It 'test:ModelRouting.AutopilotInvocation captures all six alias requests in each host branch and generated Sandbox call' {
        foreach ($alias in $modelPolicy.Aliases.Keys) {
            $config = Resolve-LauncherModel ([pscustomobject]@{
                model = $alias; context = 'long_context'; reasoningEffort = 'medium'
                git = [pscustomobject]@{ name = 'Fixture'; email = 'fixture@example.invalid' }
            })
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
        foreach ($mode in @('next-phase', 'app-phase', 'app-finalization')) {
            foreach ($alias in @('primary-model-low', 'primary-model-mid', 'secondary-model-high')) {
                $saved = [pscustomobject]@{
                    model = $alias; context = 'long_context'; reasoningEffort = 'medium'
                    git = [pscustomobject]@{ name = 'Fixture'; email = 'fixture@example.invalid' }
                }
                $parameters = @{ Config = ($saved | ConvertTo-Json | ConvertFrom-Json); Mode = $mode }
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

    It 'test:ModelRouting.AutopilotInvocation resolves whole-container High from admitted policy with high/default ownership' {
        $content = Get-Content $wholeEntrypoint -Raw
        $command = [regex]::Match($content, "(?s)selection=`"\`$\(pwsh -NoProfile -Command '(?<body>.*?)'\)").Groups['body'].Value
        $command | Should -Not -BeNullOrEmpty
        $selection = & ([scriptblock]::Create($command.Replace(
            '/opt/skalary/plugins/autopilot/skills/autopilot/assets/model-aliases.psd1',
            "'$(Join-Path $pluginRoot 'skills\autopilot\assets\model-aliases.psd1')'"
        )))
        $selection | Should -BeExactly 'fusion'
        $output = & bash -c '
            source "${1//\\//}"
            pwsh() { printf "%s\n" "$SELECTION"; }
            export SELECTION="$2"
            ci_container_model_args
        ' -- $wholeEntrypoint $selection 2>&1
        $LASTEXITCODE | Should -Be 0
        @($output | ForEach-Object ToString) | Should -BeExactly @(
            '--model', 'fusion', '--fusion-tier', 'high', '--context', 'default', '--effort', 'high'
        )
        $content | Should -Match '"\$\{model_args\[@\]\}"'
        $content | Should -Match 'model_output=.*\|\| preserve 42'
    }

    It 'test:ModelRouting.UnsupportedRuntimeStop discloses old-policy retention and rejects missing, Max or conflicting tiers' {
        $policy = Import-PowerShellDataFile $modelPolicyPath
        foreach ($binding in $policy.Aliases.Values) { $binding.Remove('DesiredFusionTier') }
        $warnings = @()
        $config = Resolve-LauncherModel ([pscustomobject]@{ model = 'primary-model-low' }) -Policy $policy -WarningVariable warnings
        $config.model | Should -BeExactly 'gpt-6.1-sol'
        $config.fusionTier | Should -BeExactly ''
        ($warnings -join ' ') | Should -Match 'retaining direct binding.*Desired Fusion is not applied'
        (Invoke-ContainerModelRequest $config.model '').Output | Should -BeExactly @('--model', 'gpt-6.1-sol')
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
            pwsh() { printf "gpt-6.1-sol\n"; }
            ci_container_model_args
            pwsh() { return 23; }
            if ci_container_model_args; then exit 1; else [[ $? == 42 ]] || exit 1; fi
        ' -- $wholeEntrypoint 2>&1
        $LASTEXITCODE | Should -Be 0
        ($output -join "`n") | Should -Match 'retaining direct Sol.*Desired Fusion is not applied'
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