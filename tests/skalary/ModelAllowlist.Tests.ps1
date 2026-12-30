#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# The model allowlist is the only thing standing between a committed agent and a model name
# the host cannot serve. Host is selected from a closed committed map — never inferred from
# folder layout — so these tests pin the fail-loud behaviour of every branch: unknown model,
# wrong name format for the host, unmapped agent, autopilot config drift, denied vendor.

Describe 'model allowlist validator' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:validator = Join-Path $script:repoRoot 'scripts/skalary/Test-ModelAllowlist.ps1'
        $script:allowlistPath = Join-Path $script:repoRoot 'tools/model-allowlist.psd1'
        $script:modelPolicy = Import-PowerShellDataFile -LiteralPath $script:allowlistPath
        $script:agentModel = [string]$modelPolicy.Aliases['secondary-model-high'].Model

        $script:newFixtureRoot = {
            $path = Join-Path ([System.IO.Path]::GetTempPath()) ('model-allowlist-' + [System.Guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path (Join-Path $path 'plugins/sample/agents') -Force | Out-Null
            return $path
        }

        $script:newAgent = {
            param(
                [Parameter(Mandatory)][string]$Root,
                [Parameter(Mandatory)][string]$Name,
                [string]$Model,
                [string]$Body = 'Reviewer body.'
            )

            $lines = [System.Collections.Generic.List[string]]::new()
            $lines.Add('---')
            $lines.Add("description: `"Fixture agent $Name.`"")
            $lines.Add("name: `"$Name`"")
            if ($PSBoundParameters.ContainsKey('Model') -and $Model) {
                $lines.Add("model: $Model")
            }
            $lines.Add('tools: [read, search]')
            $lines.Add('---')
            $lines.Add('')
            $lines.Add($Body)

            $path = Join-Path $Root "plugins/sample/agents/$Name.agent.md"
            Set-Content -LiteralPath $path -Value ($lines -join "`n") -Encoding utf8NoBOM
            return $path
        }

        $script:invoke = {
            param(
                [Parameter(Mandatory)][string]$Root,
                [string]$PolicyPath = $script:allowlistPath
            )

            # The validator reports through Write-Host (information stream), so `*>&1` is
            # required — a bare `2>&1` captures nothing and every message assertion would
            # silently pass against an empty string.
            $output = & $script:validator -RepoRoot $Root -AllowlistPath $PolicyPath *>&1
            return [pscustomobject]@{
                ExitCode = $LASTEXITCODE
                Output   = ($output | Out-String)
            }
        }
    }

    Context 'allowlist manifest shape' {
        It 'carries six aliases with one model ID each plus a closed agent-to-host map' {
            $allowlist = Import-PowerShellDataFile -LiteralPath $script:allowlistPath

            @($allowlist.Aliases.Keys).Count | Should -Be 6
            $allowlist.Roles.Routine.Primary | Should -Be 'primary-model-low'
            $allowlist.Roles.Standard.Primary | Should -Be 'primary-model-mid'
            $allowlist.Roles.Deep.Primary | Should -Be 'primary-model-high'
            $allowlist.Roles.Independent.Primary | Should -Be 'secondary-model-high'

            foreach ($binding in @($allowlist.Aliases.Values)) {
                $binding.Model | Should -Match '^[a-z0-9][a-z0-9.-]*$'
                $binding.Keys | Should -Not -Contain 'Cli'
                $binding.Keys | Should -Not -Contain 'VSCode'
            }

            $allowlist.AgentHosts['autopilot'] | Should -Be 'Cli'
            $allowlist.Fallback.VSCode | Should -Be 'secondary-model-mid'
        }

        It 'test:ModelAllowlist.Sol61Bindings ships the direct alias defaults and preserves the retained CLI pin' {
            foreach ($alias in @(
                    'primary-model-low', 'primary-model-mid', 'primary-model-high',
                    'secondary-model-low', 'secondary-model-mid', 'secondary-model-high'
                )) {
                $expectedModel = switch -Wildcard ($alias) {
                    '*-low' { 'gpt-6-luna' }
                    'primary-model-high' { 'gpt-6.3-astra' }
                    'secondary-model-mid' { 'mai-code-2' }
                    default { 'gpt-6.2-sol' }
                }
                $expectedEffort = if ($alias -ceq 'primary-model-high') { 'high' } else { 'xhigh' }
                $modelPolicy.Aliases[$alias].Model | Should -BeExactly $expectedModel -Because $alias
                $modelPolicy.Aliases[$alias].ReasoningEffort | Should -BeExactly $expectedEffort
                $modelPolicy.Aliases[$alias].Context | Should -BeExactly 'default'
            }
            $modelPolicy.RetainedCliModel | Should -BeExactly 'gpt-6.2-sol'
        }

        It 'rejects an invalid App coordinator context before dispatch' {
            $root = & $script:newFixtureRoot
            try {
                $policyPath = Join-Path $root 'model-policy.psd1'
                $content = [System.IO.File]::ReadAllText($script:allowlistPath)
                [System.IO.File]::WriteAllText($policyPath, $content.Replace(
                    "AppCoordinatorContext = 'default'", "AppCoordinatorContext = 'smaller'"))
                $result = & $script:invoke -Root $root -PolicyPath $policyPath
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'AppCoordinatorContext must be default or long_context'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force
            }
        }

        It 'test:ModelAllowlist.RoleEffort keeps Deep at high and the other roles at xhigh' {
            $expectedRoles = @{
                Routine = @('primary-model-low', 'secondary-model-low')
                Standard = @('primary-model-mid', 'secondary-model-mid')
                Deep = @('primary-model-high', 'primary-model-mid')
                Independent = @('secondary-model-high', 'secondary-model-mid')
            }
            foreach ($role in $expectedRoles.Keys) {
                $expectedEffort = if ($role -ceq 'Deep') { 'high' } else { 'xhigh' }
                $modelPolicy.Roles[$role].Primary | Should -BeExactly $expectedRoles[$role][0]
                $modelPolicy.Roles[$role].Fallback | Should -BeExactly $expectedRoles[$role][1]
                $modelPolicy.Roles[$role].ReasoningEffort | Should -BeExactly $expectedEffort
            }
            $modelPolicy.Roles.WazaExecutor | Should -BeExactly 'primary-model-low'
            $modelPolicy.Roles.WazaJudge | Should -BeExactly 'primary-model-mid'
        }

        It 'test:ModelRouting.FusionTierBindings ships direct host bindings without an implicit tier opt-in' {
            foreach ($alias in $modelPolicy.Aliases.Keys) {
                $modelPolicy.Aliases[$alias].ContainsKey('DesiredFusionTier') | Should -BeFalse -Because $alias
                @('auto', 'fusion') | Should -Not -Contain $modelPolicy.Aliases[$alias].Model -Because $alias
            }
        }

        It 'test:ModelRouting.FusionTierBindings accepts explicit primary tiers and refuses invalid or wrong-level tiers' {
            $root = & $script:newFixtureRoot
            try {
                $policyPath = Join-Path $root 'model-policy.psd1'
                $content = [System.IO.File]::ReadAllText($script:allowlistPath)
                $optIn = $content
                foreach ($level in 'low', 'mid', 'high') {
                    $alias = "'primary-model-$level' = @{"
                    $tier = if ($level -eq 'low') { 'standard' } else { 'high' }
                    $optIn = $optIn.Replace($alias, "$alias`n            DesiredFusionTier = '$tier'")
                }
                [System.IO.File]::WriteAllText($policyPath, $optIn)
                (& $script:invoke -Root $root -PolicyPath $policyPath).ExitCode | Should -Be 0
                foreach ($tier in @('max', 'high', '')) {
                    [System.IO.File]::WriteAllText($policyPath,
                        $optIn.Replace("DesiredFusionTier = 'standard'", "DesiredFusionTier = '$tier'"))
                    $result = & $script:invoke -Root $root -PolicyPath $policyPath
                    $result.ExitCode | Should -Be 1
                    $result.Output | Should -Match "alias 'primary-model-low' must use DesiredFusionTier 'standard'"
                }
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force
            }
        }

        It 'rejects a hosted Auto selector or a missing alias for a direct App kickoff' {
            $root = Join-Path $TestDrive 'app-kickoff-policy'
            New-Item -ItemType Directory -Path $root | Out-Null
            $path = Join-Path $root 'policy.psd1'
            $content = [IO.File]::ReadAllText($script:allowlistPath)
            [IO.File]::WriteAllText($path, $content.Replace("Model           = 'gpt-6.2-sol'", "Model           = 'auto'"))
            $result = & $script:invoke -Root $root -PolicyPath $path
            $result.ExitCode | Should -Be 1
            $result.Output | Should -Match 'must declare a direct model'
            [IO.File]::WriteAllText($path, $content.Replace("Implementor = 'primary-model-mid'", "Implementor = 'missing-alias'"))
            $result = & $script:invoke -Root $root -PolicyPath $path
            $result.ExitCode | Should -Be 1
            $result.Output | Should -Match "App kickoff role 'Implementor' must reference a known alias"
        }

        It 'test:ModelRouting.NativeDispatch checks direct native instructions and bindings without claiming host execution' {
            foreach ($relative in @(
                    'plugins\autopilot\agents\autopilot.agent.md',
                    'plugins\autopilot\skills\autopilot\SKILL.md',
                    'plugins\continue-implementation\skills\ci\SKILL.md',
                    'plugins\create-implementation-plan\skills\cip\SKILL.md',
                    'plugins\create-implementation-plan\skills\cep\SKILL.md',
                    'plugins\code-review\skills\cr\SKILL.md',
                    'plugins\design-review\skills\dr\SKILL.md'
                )) {
                $entryPath = Join-Path $repoRoot $relative
                $entry = [System.IO.File]::ReadAllText($entryPath)
                $link = [regex]::Match($entry, 'Read \[native task retention\]\((?<asset>[^)]+)\) before dispatch\.')
                $link.Success | Should -BeTrue -Because $relative
                $assetPath = Join-Path (Split-Path $entryPath -Parent) $link.Groups['asset'].Value.Replace('/', '\')
                $content = [System.IO.File]::ReadAllText($assetPath) -replace '(?m)^\s*# ?', '' -replace '\s+', ' '
                $bindings = Import-PowerShellDataFile -LiteralPath $assetPath
                foreach ($boundary in @(
                        'Ordinary CLI and new App kickoffs use the alias effort and context by default',
                        "Native tasks take effort from the selected role's ReasoningEffort in Roles and keep caller-owned context. VS Code and Waza use model IDs only.",
                        "For native replacement calls using secondary-model-mid, use that alias's ReasoningEffort instead of the primary role's effort"
                    )) {
                    $content | Should -Match ([regex]::Escape($boundary)) -Because $relative
                }
                foreach ($alias in $modelPolicy.Aliases.Keys) {
                    $bindings.Aliases[$alias].Model | Should -BeExactly $modelPolicy.Aliases[$alias].Model -Because $relative
                }
            }
        }

        It 'test:ModelHarnessBenchmark.ModelRouting applies the selected direct model in the scoped request helper' {
            Import-Module (Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\scripts\CiCoordination.psm1') -Force
            foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
                $request = Get-CiModelRequest -Request @{ model = 'auto'; auto_tier = 'hydrafusion' } `
                    -RunContext @{ BenchmarkModel = $model } -ExpectedBenchmarkModel $model
                $request.model | Should -BeExactly $model
                $request.Contains('auto_tier') | Should -BeFalse
            }
        }

        It 'test:ModelRouting.VSCodeInstructions keeps opt-in instructions out of normal skills and agents' {
            $instructions = @(
                'plugins\autopilot\skills\autopilot\SKILL.md',
                'plugins\continue-implementation\skills\ci\SKILL.md',
                'plugins\create-implementation-plan\skills\cip\SKILL.md',
                'plugins\create-implementation-plan\skills\cep\SKILL.md',
                'plugins\code-review\skills\cr\SKILL.md',
                'plugins\design-review\skills\dr\SKILL.md'
            )
            foreach ($relative in $instructions) {
                $content = [System.IO.File]::ReadAllText((Join-Path $repoRoot $relative))
                $link = [regex]::Match($content, '\[native task retention\]\((?<asset>[^)]+)\)')
                $link.Success | Should -BeTrue -Because $relative
                $assetPath = Join-Path (Split-Path (Join-Path $repoRoot $relative) -Parent) $link.Groups['asset'].Value
                (Get-Content -LiteralPath $assetPath -Raw) | Should -Not -Match '(?i)fusion'
                $content | Should -Not -Match '(?i)fusion'
                $frontmatter = [regex]::Match($content, '\A---\r?\n(?<fields>.*?)\r?\n---', 'Singleline')
                $frontmatter.Groups['fields'].Value |
                    Should -Not -Match '(?m)^(?:model|reasoning-effort|context-tier|fusion-tier):' -Because $relative
            }
            $operatorGuide = Get-Content -LiteralPath (Join-Path $repoRoot 'docs\operator-guide\configuration.md') -Raw
            [regex]::Matches($operatorGuide, '(?m)^### Optional Copilot Fusion\r?$').Count | Should -Be 1
            $operatorGuide | Should -Match 'Remove `DesiredFusionTier` to return that alias to direct'
            foreach ($relative in @(
                    'plugins\autopilot\agents\autopilot.agent.md',
                    'plugins\code-review\agents\cr.agent.md',
                    'plugins\design-review\agents\dr.agent.md'
                )) {
                $content = [System.IO.File]::ReadAllText((Join-Path $repoRoot $relative))
                $frontmatter = [regex]::Match($content, '\A---\r?\n(?<fields>.*?)\r?\n---', 'Singleline')
                $frontmatter.Success | Should -BeTrue -Because $relative
                $frontmatter.Groups['fields'].Value |
                    Should -Not -Match '(?m)^(?:model|reasoning-effort|context|context-tier|fusion-tier):' -Because (
                        "$relative retains the absent fields observed at dispatch"
                    )
            }
        }

        It 'test:ModelAllowlist.SameModelUnavailable forbids alias-switch availability retries in each instruction consumer' {
            foreach ($relative in @(
                    'plugins/autopilot/agents/autopilot.agent.md',
                    'plugins/code-review/skills/cr/SKILL.md',
                    'plugins/design-review/skills/dr/SKILL.md',
                    'plugins/create-implementation-plan/skills/cip/SKILL.md',
                    'plugins/continue-implementation/skills/ci/SKILL.md'
                )) {
                $content = [System.IO.File]::ReadAllText((Join-Path $repoRoot $relative))
                $content | Should -Match 'equal bindings are not availability fallbacks' -Because $relative
                $content | Should -Match 'If the requested model is unavailable, stop (?:that call )?visibly; never retry it through another alias' -Because $relative
                $content | Should -Match 'Independent review means a fresh context, not model diversity' -Because $relative
            }
        }

        It 'test:ModelAllowlist.GeneratedConsumers keeps skill alias assets and all Waza bindings on the canonical policy' {
            $canonical = [System.IO.File]::ReadAllBytes($script:allowlistPath)
            foreach ($relative in @(
                    'plugins/autopilot/skills/autopilot/assets/model-aliases.psd1'
                    'plugins/code-review/skills/cr/assets/model-aliases.psd1'
                    'plugins/continue-implementation/skills/ci/assets/model-aliases.psd1'
                    'plugins/create-implementation-plan/skills/cip/assets/model-aliases.psd1'
                    'plugins/design-review/skills/dr/assets/model-aliases.psd1'
                )) {
                [System.IO.File]::ReadAllBytes((Join-Path $script:repoRoot $relative)) |
                    Should -Be $canonical -Because $relative
            }
            $wazaFiles = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'plugins') -Recurse -File -Filter '*.yaml' |
                Where-Object { $_.FullName -match '[\\/]evals[\\/]waza[\\/]' })
            $wazaFiles.Count | Should -BeGreaterThan 0
            $executor = $modelPolicy.Aliases[$modelPolicy.Roles.WazaExecutor].Model
            $judge = $modelPolicy.Aliases[$modelPolicy.Roles.WazaJudge].Model
            $executorCount = 0
            $judgeCount = 0
            foreach ($file in $wazaFiles) {
                $content = [System.IO.File]::ReadAllText($file.FullName)
                if ($file.Name -ceq 'eval.yaml') {
                    $binding = [regex]::Match($content, '(?m)^  model:[ \t]*(?<model>[^\r\n]+)')
                    $binding.Groups['model'].Value.Trim() | Should -BeExactly $executor -Because $file.FullName
                    $executorCount++
                }
                foreach ($match in [regex]::Matches($content, '(?m)^(?:  judge_model|      model):[ \t]*(?<model>[^\r\n]+)')) {
                    $match.Groups['model'].Value.Trim() | Should -BeExactly $judge -Because $file.FullName
                    $judgeCount++
                }
            }
            $executorCount | Should -BeGreaterThan 0
            $judgeCount | Should -BeGreaterThan 0
        }
    }

    Context 'host-aware model validation' {
        It 'passes a mapped agent whose model matches its host list' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'cr-security' -Model $script:agentModel | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 0
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'passes a model-agnostic agent that declares no model at all' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'cr-performance' | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 0
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'test:model-allowlist-rejects-unknown fails on a model name absent from the list' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'cr-security' -Model 'Claude Opus 4.8 (copilot)' | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match "Claude Opus 4\.8 \(copilot\)"
                $result.Output | Should -Match 'not in the VSCode allowlist'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'test:model-allowlist-rejects-qualified-name-on-cli-agent fails when a CLI agent carries a qualified name' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'autopilot' -Model 'GPT-6.1 Sol (copilot)' | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'not in the Cli allowlist'
                $result.Output | Should -Match 'bare slug'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'rejects a legacy Local display name for a VS Code Copilot agent' {
            $root = Join-Path $TestDrive 'vscode-local-name'
            New-Item -ItemType Directory -Path (Join-Path $root 'plugins/sample/agents') | Out-Null
            & $script:newAgent -Root $root -Name 'cr-security' -Model 'GPT-6.2 Sol (copilot)' | Out-Null
            $result = & $script:invoke -Root $root
            $result.ExitCode | Should -Be 1
            $result.Output | Should -Match 'VS Code Copilot harness takes a runtime model ID'
        }

        It 'test:model-allowlist-fails-on-unmapped-agent refuses to infer a host' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'cr-brand-new' -Model $script:agentModel | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match "absent from the AgentHosts map"
                $result.Output | Should -Match 'host is never inferred from folder layout'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context 'autopilot runtime configuration' {
        It 'test:model-allowlist-covers-autopilot-config accepts the committed CLI slug and rejects drift' {
            $root = & $script:newFixtureRoot
            try {
                $configPath = Join-Path $root '.autopilot.json'
                Set-Content -LiteralPath $configPath -Value '{ "model": "primary-model-low" }' -Encoding utf8NoBOM
                (& $script:invoke -Root $root).ExitCode | Should -Be 0

                # The runtime model comes from this field, not from agent frontmatter, so the
                # check has to cover it or a repointed config sails through unnoticed.
                Set-Content -LiteralPath $configPath -Value '{ "model": "gpt-5.3-codex" }' -Encoding utf8NoBOM
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'gpt-5\.3-codex'
                $result.Output | Should -Match 'not in the alias map'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'covers the shipped .autopilot.json.example too' {
            $root = & $script:newFixtureRoot
            try {
                New-Item -ItemType Directory -Path (Join-Path $root 'plugins/autopilot') -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $root 'plugins/autopilot/.autopilot.json.example') `
                    -Value '{ "model": "retired-slug" }' -Encoding utf8NoBOM
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'retired-slug'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context 'denied vendors' {
        It 'test:no-anthropic-references fails on a Claude reference anywhere in an agent file' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newAgent -Root $root -Name 'cr' -Body 'Dispatch Claude for the security pass.' | Out-Null
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'denied model/vendor'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context 'committed autopilot binding' {
        It 'test:model-allowlist-covers-autopilot-config accepts the shipped alias binding unchanged' {
            $allowlist = Import-PowerShellDataFile -LiteralPath $script:allowlistPath
            $allowlist.Aliases['primary-model-low'].Model | Should -Not -BeNullOrEmpty

            $root = Join-Path $script:repoRoot 'plugins/autopilot'
            Get-Content -LiteralPath (Join-Path $root 'agents/autopilot.agent.md') -Raw | Should -Not -Match '(?m)^model:'
            $parsed = Get-Content -LiteralPath (Join-Path $root '.autopilot.json.example') -Raw | ConvertFrom-Json
            $parsed.model | Should -Be 'primary-model-mid'
            $allowlist.Aliases.ContainsKey($parsed.model) | Should -BeTrue
        }

        It 'passes the whole committed repo, agents and autopilot configs alike' {
            $result = & $script:invoke -Root $script:repoRoot
            if ($result.ExitCode -ne 0) { Write-Host $result.Output }
            $result.ExitCode | Should -Be 0
        }
    }

    Context 'dispatch roster' {
        BeforeAll {
            $script:newGuide = {
                param(
                    [Parameter(Mandatory)][string]$Root,
                    [string]$ReviewerModel = 'secondary-model-high',
                    [string]$FallbackModel = 'secondary-model-mid',
                    [switch]$OmitRosterSection
                )

                $dir = Join-Path $Root 'plugins/sample/skills/cr/assets'
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
                $heading = if ($OmitRosterSection) { '## 2. Models we like' } else { '## 2. Model roster and per-invocation override' }
                $text = @"
# Reviewer dispatch guide

$heading

| Role | Model | Notes |
|---|---|---|
| Reviewer A | ``$ReviewerModel`` | GA |
| Pro-tier fallback | ``$FallbackModel`` | GA |

## 3. Something else
"@
                Set-Content -LiteralPath (Join-Path $dir 'dispatch-guide.md') -Value $text -Encoding utf8NoBOM
            }
        }

        It 'test:model-allowlist-rejects-unknown covers the dispatched roster, not just agent frontmatter' {
            $root = & $script:newFixtureRoot
            try {
                # The concern agents are model-agnostic on purpose, so the roster in the dispatch
                # guide is the only place the dispatched model names exist.
                & $script:newGuide -Root $root -ReviewerModel 'retired-model'
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match "dispatches model alias 'retired-model'"
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'fails when the guide fallback diverges from the allowlist fallback' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newGuide -Root $root -FallbackModel 'primary-model-high'
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'Pro-tier fallback'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'fails when the roster section is renamed away instead of silently skipping the file' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newGuide -Root $root -OmitRosterSection
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match "no '## Model roster' section"
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'test:no-anthropic-references applies the denied vendors to dispatch guides too' {
            $root = & $script:newFixtureRoot
            try {
                & $script:newGuide -Root $root -ReviewerModel 'Claude-unavailable'
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match 'denied model/vendor'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'accepts the shipped guides' {
            $result = & $script:invoke -Root $script:repoRoot
            if ($result.ExitCode -ne 0) { Write-Host $result.Output }
            $result.ExitCode | Should -Be 0
            $result.Output | Should -Match 'dispatch guide\(s\)'
        }
    }

    Context 'code-review model preferences' {
        It 'rejects an unknown configured CR role model' {
            $root = & $script:newFixtureRoot
            try {
                $assets = Join-Path $root 'plugins/code-review/skills/cr/assets'
                New-Item -ItemType Directory -Path $assets -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $assets 'model-preferences.md') -Encoding utf8NoBOM -Value @'
# Code-review model preferences

## Models

| Role | Model | Reasoning effort | Context tier |
|---|---|---|---|
| Primary | `Unknown Expensive Model (copilot)` | `high` | `default` |
| Secondary | `secondary-model-high` | `high` | `default` |
| Backup | `secondary-model-mid` | `high` | `default` |
'@
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match "role 'Primary'.*not in the alias map"
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context 'hidden legacy copies' {
        It 'scans accidental .github/agents/ copies that could shadow native agents' {
            $root = & $script:newFixtureRoot
            try {
                # Enumeration without -Force misses hidden legacy copies.
                New-Item -ItemType Directory -Path (Join-Path $root '.github/agents') -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $root '.github/agents/autopilot.agent.md') -Encoding utf8NoBOM -Value @"
---
description: "Legacy copy."
name: "autopilot"
model: $($script:vsIndependentModel)
---

Body.
"@
                $result = & $script:invoke -Root $root
                $result.ExitCode | Should -Be 1
                $result.Output | Should -Match '\.github/agents/autopilot\.agent\.md'
                $result.Output | Should -Match 'not in the Cli allowlist'
            }
            finally {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}
