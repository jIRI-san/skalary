#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Skalary configuration catalog and read-only adapter' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
        $script:pluginRoot = Join-Path $script:repoRoot 'plugins/skalary-config'
        $script:autopilotRoot = Join-Path $script:repoRoot 'plugins/autopilot'
        $script:catalog = Get-Content -LiteralPath (Join-Path $script:pluginRoot 'skills/skalary-config/assets/catalog.md') -Raw
        $script:skill = Get-Content -LiteralPath (Join-Path $script:pluginRoot 'skills/skalary-config/SKILL.md') -Raw
        $script:reader = Join-Path $script:pluginRoot 'skills/skalary-config/scripts/Read-SkalaryConfig.ps1'
        $script:writer = Join-Path $script:pluginRoot 'skills/skalary-config/scripts/Set-SkalaryConfig.ps1'
        $script:authValidator = Join-Path $script:pluginRoot 'skills/skalary-config/scripts/Test-AutopilotAuth.ps1'
    }

    It 'test:SkalaryConfig.Catalog provides every accepted category and catalog boundary' {
        Test-Path -LiteralPath (Join-Path $script:pluginRoot 'plugin.json') -PathType Leaf | Should -BeTrue
        foreach ($category in @(
                'Autopilot', 'Models and reviews', 'Local review standards', 'Terminal approvals', 'Planning canvas',
                'Evals', 'Design and architecture', 'Plugin distribution', 'Repository and toolchain'
            )) {
            $catalog | Should -Match ([regex]::Escape($category))
        }
        $catalog | Should -Match 'Canonical and default paths'
        $catalog | Should -Match 'Generated paths and precedence'
        $catalog | Should -Match 'Installed consumer'
        $catalog | Should -Match 'not executable configuration policy'
    }

    It 'test:SkalaryConfig.ReadOnly discovers source state without exposing credential values' {
        $result = & $script:reader -Action show -Category autopilot -RepoRoot $script:repoRoot -AutopilotRoot $script:autopilotRoot | ConvertFrom-Json
        $result.Layout | Should -Be 'source'
        $result.Precedence | Should -Match 'overrides'
        $result.SourceDigest | Should -Match '^[a-f0-9]{64}$'
        $result.EffectiveValues.model | Should -Be 'primary-model-mid'
        $result | ConvertTo-Json -Depth 5 | Should -Not -Match 'github_pat_'
    }

    It 'shows all six model aliases and their role bindings from the canonical authority' {
        $result = & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot | ConvertFrom-Json
        @($result.EffectiveValues.Aliases.psobject.Properties).Count | Should -Be 6
        $result.EffectiveValues.Roles.Routine.Primary | Should -Be 'primary-model-low'
        $result.EffectiveValues.Roles.WazaExecutor | Should -Be 'primary-model-low'
    }

    It 'test:SkalaryConfig.Preview is category-bounded and detects changed canonical inputs' {
        $preview = & $script:reader -Action preview -Category models-reviews -RepoRoot $script:repoRoot | ConvertFrom-Json
        $preview.Proposal | Should -Match 'No requested changes'
        $preview.Redaction | Should -Match 'never read'

        {
            & $script:reader -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
                -ExpectedDigest ('0' * 64) | Out-Null
        } | Should -Throw '*SourceChanged*'
    }

    It 'reports advanced categories as unavailable in an installed consumer layout' {
        $consumer = Join-Path $TestDrive 'consumer'
        New-Item -ItemType Directory -Path $consumer -Force | Out-Null
        $result = & $script:reader -Action validate -Category models-reviews -RepoRoot $consumer | ConvertFrom-Json
        $result.Layout | Should -Be 'installed-consumer'
        $result.Validation | Should -Match 'requires maintainer source'
    }

    It 'distinguishes legacy workspace approval entries from active Copilot harness permissions' {
        $consumer = Join-Path $TestDrive 'terminal-approvals'
        $settingsDirectory = Join-Path $consumer '.vscode'
        New-Item -ItemType Directory -Path $settingsDirectory | Out-Null
        $readOnlyScript = 'plugins/continue-implementation/skills/ci/scripts/Get-PlanState.ps1'
        @{
            'chat.tools.terminal.autoApprove' = @{ $readOnlyScript = $true; 'git push' = $true }
        } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $settingsDirectory 'settings.json')

        $approvals = & $script:reader -Action show -Category terminal-approvals -RepoRoot $consumer | ConvertFrom-Json
        $approvals.OwnerCommand | Should -Match 'VS Code User settings'
        $approvals.EffectiveValuesScope | Should -Match 'Legacy workspace settings only; User settings are not read and active approvals are unknown'
        $approvals.EffectiveValues.ReadOnlyApprovals | Should -Be @($readOnlyScript)
    }

    It 'test:SkalaryConfig.Categories routes remaining categories through safe owner state' {
        $evals = & $script:reader -Action show -Category evals -RepoRoot $script:repoRoot | ConvertFrom-Json
        $evals.OwnerCommand | Should -Match 'Invoke-WazaEvals'
        @($evals.EffectiveValues.WazaSpecs).Count | Should -BeGreaterThan 0
        @($evals.EffectiveValues.WazaSpecs | Where-Object { $_.Model -notmatch '^[a-z0-9][a-z0-9.-]*$' }) | Should -BeNullOrEmpty
        $evals | ConvertTo-Json -Depth 8 | Should -Not -Match 'github_pat_'

        $notes = & $script:reader -Action show -Category design-architecture -RepoRoot $script:repoRoot | ConvertFrom-Json
        $notes.EffectiveValues.DesignNotesPresent | Should -BeTrue
        $notes.EffectiveValues.ArchitectureNotesPresent | Should -BeTrue
        ($notes.OwnerCommands -join "`n") | Should -Match 'Initialize-DesignNotes'

        $advanced = & $script:reader -Action preview -Category plugin-distribution -RepoRoot $script:repoRoot | ConvertFrom-Json
        $advanced.Proposal | Should -Match 'no generic façade writer'
        $advanced | ConvertTo-Json -Depth 8 | Should -Not -Match 'Sync-Dogfood|\.github/(skills|agents|prompts)'
        $distribution = & $script:reader -Action show -Category plugin-distribution -RepoRoot $script:repoRoot | ConvertFrom-Json
        $distribution.OwnerCommand | Should -Match 'Sync-PluginScripts\.ps1 and Build-Marketplace\.ps1'
        $distribution | ConvertTo-Json -Depth 8 | Should -Not -Match 'Sync-Dogfood|\.github/(skills|agents|prompts)'
    }

    It 'test:SkalaryConfig.Safety refuses generic writers for remaining categories' {
        $writerText = Get-Content -LiteralPath $script:writer -Raw
        $writerText | Should -Not -Match "ValidateSet\([^)]*terminal-approvals"
        $catalog | Should -Match 'never values or a generic spec editor'
        $skill | Should -Match 'advanced, source-only owner controls'
    }

    It 'test:SkalaryConfig.CanvasAutoOpen previews and applies the personal preference without a repository file' {
        $previousHome = $env:COPILOT_HOME
        $env:COPILOT_HOME = (New-Item -ItemType Directory -Path (Join-Path $TestDrive 'copilot-home')).FullName
        $userFile = Join-Path $env:COPILOT_HOME 'skalary-canvas.json'
        $otherRepo = (New-Item -ItemType Directory -Path (Join-Path $TestDrive 'other-repo')).FullName
        $disable = '{"autoOpen":false}'
        try {
            $default = & $script:reader -Action show -Category planning-canvas | ConvertFrom-Json
            $default.EffectiveValues.autoOpen | Should -BeTrue
            $default.IsDefault | Should -BeTrue
            $preview = & $script:writer -Action preview -Category planning-canvas -ChangesJson $disable | ConvertFrom-Json
            $preview.After.autoOpen | Should -BeFalse
            Test-Path -LiteralPath $userFile | Should -BeFalse
            & $script:writer -Action apply -Category planning-canvas -ChangesJson $disable `
                -ExpectedDigest $preview.SourceDigest | Out-Null
            $other = & $script:reader -Action show -Category planning-canvas -RepoRoot $otherRepo | ConvertFrom-Json
            $other.EffectiveValues.autoOpen | Should -BeFalse
            Test-Path -LiteralPath (Join-Path $otherRepo 'skalary-canvas.json') | Should -BeFalse
            { & $script:writer -Action apply -Category planning-canvas -ChangesJson '{"autoOpen":true}' `
                    -ExpectedDigest $preview.SourceDigest } | Should -Throw '*SourceChanged*'
            { & $script:writer -Action preview -Category planning-canvas -ChangesJson '{"autoOpen":"false"}' } |
                Should -Throw '*Boolean autoOpen*'
            $reset = & $script:writer -Action reset -Category planning-canvas -Key autoOpen | ConvertFrom-Json
            & $script:writer -Action apply -ProposedAction reset -Category planning-canvas -Key autoOpen `
                -ExpectedDigest $reset.SourceDigest | Out-Null
            (& $script:reader -Action show -Category planning-canvas | ConvertFrom-Json).EffectiveValues.autoOpen |
                Should -BeTrue
        }
        finally { $env:COPILOT_HOME = $previousHome }
    }

    It 'test:SkalaryConfig.Mutation previews, applies, and preserves unrelated autopilot JSON' {
        $fixture = Join-Path $TestDrive 'mutation-repo'
        $fixtureScripts = Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts'
        New-Item -ItemType Directory -Path $fixtureScripts -Force | Out-Null
        Copy-Item -LiteralPath $script:reader, $script:writer -Destination $fixtureScripts
        $configPath = Join-Path $fixture '.autopilot.json'
        $config = Get-Content -LiteralPath (Join-Path $script:autopilotRoot '.autopilot.json.example') -Raw | ConvertFrom-Json -AsHashtable
        $config.unrelated = 'preserve-me'
        $config | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $configPath -Encoding utf8NoBOM

        $preview = & (Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts/Set-SkalaryConfig.ps1') `
            -Action preview -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $fixture -ChangesJson '{"model":"primary-model-low"}' | ConvertFrom-Json
        $preview.Diff | Should -Match 'primary-model-low'
        $apply = & (Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts/Set-SkalaryConfig.ps1') `
            -Action apply -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $fixture -ExpectedDigest $preview.SourceDigest `
            -ChangesJson '{"model":"primary-model-low"}' | ConvertFrom-Json
        $apply.Result | Should -Match 'Applied canonical'
        $written = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
        $written.model | Should -Be 'primary-model-low'
        $written.unrelated | Should -Be 'preserve-me'

        $resetPreview = & (Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts/Set-SkalaryConfig.ps1') `
            -Action reset -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $fixture -Key model | ConvertFrom-Json
        & (Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts/Set-SkalaryConfig.ps1') `
            -Action apply -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $fixture -ExpectedDigest $resetPreview.SourceDigest `
            -ProposedAction reset -Key model | Out-Null
        (Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json).model | Should -Be 'primary-model-mid'

        $beforeCancel = [System.IO.File]::ReadAllBytes($configPath)
        & (Join-Path $fixture 'plugins/skalary-config/skills/skalary-config/scripts/Set-SkalaryConfig.ps1') -Action cancel -Category autopilot -RepoRoot $fixture -AutopilotRoot $script:autopilotRoot | Out-Null
        [System.IO.File]::ReadAllBytes($configPath) | Should -Be $beforeCancel
    }

    It 'test:SkalaryConfig.Mutation refuses stale previews and executable or long-context settings without acknowledgement' {
        {
            & $script:writer -Action preview -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $script:repoRoot `
                -ExpectedDigest ('0' * 64) -ChangesJson '{"model":"primary-model-low"}' | Out-Null
        } | Should -Throw '*SourceChanged*'
        {
            & $script:writer -Action preview -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $script:repoRoot `
                -ChangesJson '{"build":"npm run dangerous"}' | Out-Null
        } | Should -Throw '*AcknowledgeExecutableSettings*'
        {
            & $script:writer -Action preview -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $script:repoRoot `
                -ChangesJson '{"context":"long_context"}' | Out-Null
        } | Should -Throw '*AcknowledgeLongContextCost*'
    }

    It 'test:SkalaryConfig.Failures requires a digest and reports direct recovery without rollback' {
        {
            & $script:writer -Action apply -Category autopilot -AutopilotRoot $script:autopilotRoot -RepoRoot $script:repoRoot `
                -ChangesJson '{"model":"primary-model-low"}' | Out-Null
        } | Should -Throw '*Apply requires the SourceDigest*'

        $writerText = Get-Content -LiteralPath $script:writer -Raw
        $writerText | Should -Match 'Write failed for'
        $writerText | Should -Match 'Model synchronization failed'
        $writerText | Should -Match 'Model validation failed'
        $writerText | Should -Match 'No rollback was attempted; inspect the visible diff'
        $writerText | Should -Match 'Get-RecoveryCommand'
    }

    It 'test:SkalaryConfig.Models scopes model proposals to the selected alias or role and refuses invalid aliases' {
        $preview = & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
            -ChangesJson '{"Roles.Routine.Primary":"primary-model-mid"}' | ConvertFrom-Json
        $preview.Diff | Should -Match 'Routine'
        $preview.Diff | Should -Not -Match 'Deep'
        {
            & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
                -ChangesJson '{"Roles.Routine.Primary":"not-an-alias"}' | Out-Null
        } | Should -Throw '*known alias*'
        {
            & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
                -ChangesJson '{"Aliases.primary-model-low.Model":"bad''; injected = ''value"}' | Out-Null
        } | Should -Throw '*invalid host-specific format*'
    }

    It 'previews the shared Copilot model ID without accepting the legacy Local display name' {
        $preview = & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
            -ChangesJson '{"Aliases.primary-model-low.Model":"gpt-6.1-sol"}' | ConvertFrom-Json
        $preview.Diff | Should -Match "Model\s+= 'gpt-6.1-sol'"
        {
            & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
                -ChangesJson '{"Aliases.primary-model-low.Model":"GPT-6.2 Sol (copilot)"}' | Out-Null
        } | Should -Throw '*Copilot runtime model ID*'
    }

    It 'previews alias effort and context without changing the model binding' {
        $preview = & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
            -ChangesJson '{"Aliases.primary-model-low.ReasoningEffort":"high","Aliases.primary-model-low.Context":"long_context"}' `
            -AcknowledgeLongContextCost |
            ConvertFrom-Json
        $preview.Diff | Should -Match "ReasoningEffort\s+= 'high'"
        $preview.Diff | Should -Match "Context\s+= 'long_context'"
        $preview.Diff | Should -Not -Match '(?m)^\+\s+Model\s*='
        {
            & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
                -ChangesJson '{"Aliases.primary-model-low.Context":"long_context"}' | Out-Null
        } | Should -Throw '*AcknowledgeLongContextCost*'
    }

    It 'test:SkalaryConfig.ModelSynchronization applies a no-op model proposal through the owned sync and validator' {
        $preview = & $script:writer -Action preview -Category models-reviews -RepoRoot $script:repoRoot `
            -ChangesJson '{"Roles.Routine.Primary":"primary-model-low"}' | ConvertFrom-Json
        $result = & $script:writer -Action apply -Category models-reviews -RepoRoot $script:repoRoot `
            -ExpectedDigest $preview.SourceDigest -ChangesJson '{"Roles.Routine.Primary":"primary-model-low"}' | ConvertFrom-Json
        $result.Result | Should -Match 'Applied canonical'
        $result.FinalDiff | Should -BeNullOrEmpty
    }

    It 'bootstraps parser-compatible review standards and confines managed edits to one line' {
        $fixture = Join-Path $TestDrive 'review-standards'
        New-Item -ItemType Directory -Path (Join-Path $fixture 'docs') -Force | Out-Null
        $proposal = & $script:writer -Action bootstrap -Category local-review-standards -RepoRoot $fixture | ConvertFrom-Json
        $proposal.Diff | Should -Match '# Review standards'
        $proposal.Diff | Should -Not -Match 'extend `focus`'
        Set-Content -LiteralPath (Join-Path $fixture 'docs/review-standards.md') -Encoding utf8NoBOM -Value @'
# Review standards
- extend `focus`: Existing focus.
- replace `other`: Preserve this.
'@
        $preview = & $script:writer -Action edit -Category local-review-standards -RepoRoot $fixture `
            -ChangesJson '{"focus":"Changed focus."}' | ConvertFrom-Json
        $preview.Diff | Should -Match 'Changed focus'
        $preview.Diff | Should -Match 'Preserve this'

        Import-Module (Join-Path $script:repoRoot 'scripts/skalary/DirectWorkflow.psm1') -Force
        $resolved = Resolve-DirectReviewStandards -RepoRoot $fixture -BaseStandard @(
            [pscustomobject]@{ Id = 'other'; Guidance = 'Preserve this.'; Localizable = $true }
        )
        @($resolved | Where-Object Id -eq 'focus').Guidance | Should -Match 'Existing focus'
    }

    It 'test:SkalaryConfig.Autopilot and test:SkalaryConfig.AutopilotAuth provide separate-shell, secret-safe setup and validation' {
        $skill | Should -Match 'separate shell'
        $skill | Should -Match 'github.com/settings/tokens'
        $skill | Should -Match 'copilot login'
        $auth = Get-Content -LiteralPath $script:authValidator -Raw
        $auth | Should -Match 'copilot-autopilot'
        $auth | Should -Match 'copilot-cli'
        $auth | Should -Match 'GitProvider = \$config.gitProvider'
        $auth | Should -Match 'REDACTED'
        $auth | Should -Not -Match 'function Invoke-RestMethod'
        $auth | Should -Not -Match 'function Invoke-WebRequest'
        $auth | Should -Not -Match 'CredentialValue'
        (Get-Content -LiteralPath (Join-Path $script:repoRoot 'plugins/autopilot/scripts/validate-auth.ps1') -Raw) |
            Should -Match 'Bearer \$Token'
    }

    It 'test:SkalaryConfig.Distribution publishes the stable source manifest through the native marketplace' {
        $manifest = Get-Content -LiteralPath (Join-Path $script:pluginRoot 'plugin.json') -Raw | ConvertFrom-Json
        [string]$manifest.status | Should -Be 'stable'

        $marketplace = Get-Content -LiteralPath (Join-Path $script:repoRoot '.github/plugin/marketplace.json') -Raw |
            ConvertFrom-Json -Depth 100
        $marketplaceEntry = @($marketplace.plugins | Where-Object { $_.name -eq 'skalary-config' })
        $marketplaceEntry | Should -HaveCount 1
        [string]$marketplaceEntry[0].version | Should -Be ([string]$manifest.version)
        [string]$marketplaceEntry[0].source | Should -Be 'plugins/skalary-config'

        foreach ($mapping in @($manifest.files)) {
            $source = Join-Path $script:pluginRoot ([string]$mapping.src)
            Test-Path -LiteralPath $source -PathType Leaf | Should -BeTrue
        }

        (Get-Content -LiteralPath (Join-Path $script:repoRoot 'README.md') -Raw) |
            Should -Match '\[native catalog\]\(\.github/plugin/marketplace\.json\)'
        (Get-Content -LiteralPath (Join-Path $script:repoRoot 'docs/operator-guide/configuration.md') -Raw) |
            Should -Match 'skalary-config'
    }

    It 'test:SkalaryConfig.ConsumerInstall runs the installed read-only payload without source files' {
        $consumer = Join-Path $TestDrive 'installed-consumer'
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $native -Name skalary-config
        New-Item -ItemType Directory -Path $consumer | Out-Null
        $reader = Join-Path $native 'skalary-config/skills/skalary-config/scripts/Read-SkalaryConfig.ps1'
        $result = & $reader -Action validate -Category autopilot -RepoRoot $consumer -AutopilotRoot $script:autopilotRoot | ConvertFrom-Json
        $result.Layout | Should -Be 'installed-consumer'
        $result.InstalledConsumerAvailable | Should -BeTrue
        Test-Path -LiteralPath (Join-Path $consumer 'plugins') | Should -BeFalse
        $shown = & $reader -Action show -Category models-reviews -RepoRoot $consumer | ConvertFrom-Json
        $shown.ModelSettings.DesiredCheckout.Source | Should -Be 'unknown'
        $shown.ModelSettings.AdmittedRequests.EffectiveModel | Should -Be 'unknown'
        $shown.ModelSettings.VSCode.UISelection | Should -Be 'unknown'
        $revision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
        $admitted = @{
            Source = 'explicit consumer request fixture'; Revision = $revision
            Requests = @(@{
                Task = 'Routine'; Runtime = 'native-task'; Mode = 'task'
                SourceRevision = $revision; Model = 'gpt-6.1-sol'
            })
        }
        $withEvidence = & $reader -Action show -Category models-reviews -RepoRoot $consumer `
            -AdmittedSource $admitted | ConvertFrom-Json
        $withEvidence.ModelSettings.DesiredCheckout.Source | Should -Be 'unknown'
        $withEvidence.ModelSettings.AdmittedRequests.Requests[0].Model | Should -Be 'gpt-6.1-sol'
        $withEvidence.ModelSettings.AdmittedRequests.Requests[0].Context | Should -Be 'unknown'
        $withEvidence.ModelSettings.AdmittedRequests.EffectiveTier | Should -Be 'unknown'
        $admitted.Requests = @(@{
            Task = 'Standard'; Runtime = 'app-created-worker'; Mode = 'app-worker'
            SourceRevision = $revision; Model = 'auto'; AutoTier = 'standard'
            ReasoningEffort = 'high'; Context = 'default'; Qualification = 'request-evidenced'
        })
        $appEvidence = & $reader -Action show -Category models-reviews -RepoRoot $consumer `
            -AdmittedSource $admitted | ConvertFrom-Json
        $appEvidence.ModelSettings.DesiredCheckout.Source | Should -Be 'unknown'
        $appEvidence.ModelSettings.AdmittedRequests.Requests[0].AutoTier | Should -Be 'standard'
        $appEvidence.ModelSettings.AdmittedRequests.Requests[0].FusionTier | Should -Be 'standard'
        $appEvidence.ModelSettings.AdmittedRequests.EffectiveTier | Should -Be 'unknown'
        $appEvidence.ModelSettings.AdmittedRequests.EffectiveReasoningEffort | Should -Be 'unknown'
        $appEvidence.ModelSettings.AdmittedRequests.EffectiveContext | Should -Be 'unknown'
    }

    Describe 'Source-qualified model request settings' {
        BeforeAll {
            $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
            $script:reader = Join-Path $script:repoRoot 'plugins\skalary-config\skills\skalary-config\scripts\Read-SkalaryConfig.ps1'
            $script:autopilotRoot = Join-Path $script:repoRoot 'plugins\autopilot'
            $script:oldRevision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
            $script:checkoutRevision = (& git -C $script:repoRoot rev-parse --verify HEAD)
            $script:oldPolicy = @{
                Source = 'explicit old admitted Sol policy fixture; not a live invocation'
                Revision = $script:oldRevision
                Model = 'gpt-6.1-sol'
                Tasks = @(
                    @{ Task = 'Routine'; Tier = 'standard'; Effort = 'medium' }
                    @{ Task = 'Standard'; Tier = 'high'; Effort = 'high' }
                    @{ Task = 'Deep'; Tier = 'high'; Effort = 'high' }
                    @{ Task = 'Independent'; Tier = 'high'; Effort = 'high' }
                )
            }
            function New-ModelRequest {
                param(
                    [string]$Task = 'Routine',
                    [string]$Runtime = 'host',
                    [string]$Mode = 'ordinary',
                    [string]$Model = 'gpt-6.1-sol',
                    [string]$Tier = 'none',
                    [string]$Effort = 'medium',
                    [string]$Context = 'long_context',
                    [string]$Qualification = 'request-evidenced',
                    [string]$SourceRevision = $script:oldRevision
                )
                @{
                    Task = $Task; Runtime = $Runtime; Mode = $Mode
                    SourceRevision = $SourceRevision
                    Model = $Model; FusionTier = $Tier
                    ReasoningEffort = $Effort; Context = $Context
                    FallbackModel = $Model; Qualification = $Qualification
                }
            }
            function Read-ModelSettings {
                param(
                    [object[]]$Requests,
                    [string]$Category = 'models-reviews',
                    [string]$Revision = $script:oldRevision
                )
                $admitted = @{
                    Source = if ($Revision -ceq $script:oldRevision) { $script:oldPolicy.Source } else { 'explicit current Fusion policy fixture' }
                    Revision = $Revision
                    Requests = @($Requests)
                }
                & $script:reader -Action show -Category $Category -RepoRoot $script:repoRoot `
                    -AutopilotRoot $script:autopilotRoot -AdmittedSource $admitted | ConvertFrom-Json
            }
            function New-AppWorkerRequest {
                param([string]$AutoTier = 'standard')
                @{
                    Task = 'Standard'; Runtime = 'app-created-worker'; Mode = 'app-worker'
                    SourceRevision = $script:checkoutRevision
                    Model = 'auto'; AutoTier = $AutoTier
                    ReasoningEffort = 'high'; Context = 'default'
                    FallbackModel = 'none'; Qualification = 'request-evidenced'
                }
            }
        }

        It 'test:ModelRouting.EffectiveSettings separates checkout tiers and all role efforts from old admitted direct requests' {
            $requests = foreach ($task in $script:oldPolicy.Tasks) {
                New-ModelRequest -Task $task.Task -Effort $task.Effort -Model $script:oldPolicy.Model
            }
            $result = Read-ModelSettings -Requests $requests
            $settings = $result.ModelSettings
            $result.EffectiveValuesScope | Should -Match 'Checkout canonical.*not admitted'
            @($result.EffectiveValues.Aliases.psobject.Properties).Count | Should -Be 6
            $settings.DesiredCheckout.Source | Should -Be (Join-Path $script:repoRoot 'tools\model-allowlist.psd1')
            $settings.DesiredCheckout.Revision | Should -Not -Be $script:oldRevision
            $settings.DesiredCheckout.SourceDigest | Should -Match '^[a-f0-9]{64}$'
            $settings.AdmittedRequests.Source | Should -Be $script:oldPolicy.Source
            $settings.AdmittedRequests.Revision | Should -Be $script:oldRevision
            foreach ($expected in $script:oldPolicy.Tasks) {
                $desired = $settings.DesiredCheckout.Tasks | Where-Object Task -eq $expected.Task
                $request = $settings.AdmittedRequests.Requests | Where-Object Task -eq $expected.Task
                $desiredModel = switch ($expected.Task) {
                    'Routine' { 'gpt-6-luna' }
                    'Deep' { 'gpt-6.3-astra' }
                    default { 'gpt-6.2-sol' }
                }
                $desiredReplacement = switch ($expected.Task) {
                    'Routine' { 'gpt-6-luna' }
                    'Deep' { 'gpt-6.2-sol' }
                    default { 'mai-code-2' }
                }
                $desiredEffort = if ($expected.Task -eq 'Deep') { 'high' } else { 'xhigh' }
                $desired.CliTier | Should -Be 'none'
                $desired.ReasoningEffort | Should -Be $desiredEffort
                $desired.Context | Should -Match 'not inferred'
                $desired.NativeTaskModel | Should -Be $desiredModel
                $desired.CliReasoningEffort | Should -Be $desiredEffort
                $desired.CliContext | Should -Be 'default'
                $desired.VSCodeModel | Should -Be $desiredModel
                $desired.FallbackModel | Should -Be $desiredReplacement
                $desired.AvailabilityFallback | Should -Be ($desiredReplacement -ne $desiredModel)
                $request.Selection | Should -Be 'direct'
                $request.Model | Should -Be 'gpt-6.1-sol'
                $request.FusionTier | Should -Be 'none'
                $request.ReasoningEffort | Should -Be $expected.Effort
                $request.Context | Should -Be 'long_context'
                $request.AvailabilityFallback | Should -BeFalse
            }
            $settings.AdmittedRequests.EffectiveModel | Should -Be 'unknown'
            $settings.AdmittedRequests.EffectiveTier | Should -Be 'unknown'
            $settings.AdmittedRequests.ProviderFallback | Should -Be 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings reports explicitly supplied ordinary CLI tiers separately from configured effort and context' {
            $requests = foreach ($runtime in @('host', 'container', 'sandbox')) {
                foreach ($task in $script:oldPolicy.Tasks) {
                    New-ModelRequest -Runtime $runtime -Task $task.Task -Model fusion -Tier $task.Tier `
                        -Effort $task.Effort -SourceRevision $script:checkoutRevision
                }
            }
            $result = Read-ModelSettings -Requests $requests -Revision $script:checkoutRevision
            $result.ModelSettings.AdmittedRequests.Requests | Should -HaveCount 12
            foreach ($request in $result.ModelSettings.AdmittedRequests.Requests) {
                $expected = $script:oldPolicy.Tasks | Where-Object Task -eq $request.Task
                $request.Selection | Should -Be 'fusion'
                $request.FusionTier | Should -Be $expected.Tier
                $request.ReasoningEffort | Should -Be $expected.Effort
                $request.Context | Should -Be 'long_context'
            }
            $configured = Read-ModelSettings -Category autopilot -Revision $script:checkoutRevision -Requests @(
                (New-ModelRequest -Task Standard -Model fusion -Tier high -Effort low -SourceRevision $script:checkoutRevision)
            )
            $configured.EffectiveValues.model | Should -Be 'primary-model-mid'
            $configured.ModelSettings.AdmittedRequests.Requests[0].ReasoningEffort | Should -Be 'low'
            $configured.ModelSettings.AdmittedRequests.Requests[0].Context | Should -Be 'long_context'
            $configured.ModelSettings.AdmittedRequests.EffectiveTier | Should -Be 'unknown'
        }

        It 'reports coordinated App kickoff profiles without treating them as admitted settings' {
            $result = & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot |
                ConvertFrom-Json
            $rows = $result.ModelSettings.DesiredCheckout.AppKickoffs
            $rows.Role | Should -Be @('Implementor', 'Coordinator', 'Finalizer')
            $rows.Alias | Should -Be @('primary-model-mid', 'primary-model-high', 'primary-model-high')
            $rows.Model | Should -Be @('gpt-6.2-sol', 'gpt-6.3-astra', 'gpt-6.3-astra')
            $rows.ReasoningEffort | Should -Be @('xhigh', 'high', 'high')
            $rows.Context | Should -Be @('default', 'default', 'default')
            $result.ModelSettings.AdmittedRequests.EffectiveModel | Should -BeExactly 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings retains explicit high/default ci-plan and retained CLI App mode overrides' {
            $requests = @(
                (New-ModelRequest -Runtime container -Mode ci-plan -Task Standard -Model fusion -Tier high `
                    -Effort high -Context default -SourceRevision $script:checkoutRevision)
            )
            foreach ($runtime in @('container', 'sandbox')) {
                foreach ($mode in @('app-phase', 'app-finalization')) {
                    $requests += New-ModelRequest -Runtime $runtime -Mode $mode -Task Standard `
                        -Model fusion -Tier high -Effort high -Context default -SourceRevision $script:checkoutRevision
                }
            }
            $result = Read-ModelSettings -Category autopilot -Requests $requests -Revision $script:checkoutRevision
            $result.ModelSettings.AdmittedRequests.Requests | Should -HaveCount 5
            foreach ($request in $result.ModelSettings.AdmittedRequests.Requests) {
                $request.FusionTier | Should -Be 'high'
                $request.ReasoningEffort | Should -Be 'high'
                $request.Context | Should -Be 'default'
            }
            $result.ModelSettings.AdmittedRequests.EffectiveModel | Should -Be 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings leaves values unknown without admission, request revision or mode evidence' {
            $missing = & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot |
                ConvertFrom-Json
            $missing.ModelSettings.AdmittedRequests.Qualification | Should -Be 'missing-admission'
            $missing.ModelSettings.AdmittedRequests.Requests | Should -BeNullOrEmpty
            $noMode = New-ModelRequest -Model fusion -Tier standard
            $noMode.Remove('Mode')
            $noRevision = New-ModelRequest
            $noRevision.Remove('SourceRevision')
            $mismatch = New-ModelRequest
            $mismatch.SourceRevision = '0' * 40
            $result = Read-ModelSettings -Requests @($noMode, $noRevision, $mismatch)
            $result.ModelSettings.AdmittedRequests.Requests.Qualification | Should -Be @(
                'missing-mode-evidence', 'missing-request-revision', 'source-revision-mismatch'
            )
            foreach ($request in $result.ModelSettings.AdmittedRequests.Requests) {
                foreach ($field in @('Selection', 'Model', 'FusionTier', 'ReasoningEffort', 'Context', 'FallbackModel', 'AvailabilityFallback')) {
                    $request.$field | Should -Be 'unknown'
                }
            }
            $sourceOnly = Read-ModelSettings -Requests @()
            $sourceOnly.ModelSettings.AdmittedRequests.Qualification | Should -Be 'missing-request-evidence'
            $partial = @{
                Revision = $script:oldRevision
                Requests = @((New-ModelRequest))
            }
            $noSource = & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot `
                -AdmittedSource $partial | ConvertFrom-Json
            $noSource.ModelSettings.AdmittedRequests.Qualification | Should -Be 'missing-admission'
            $noSource.ModelSettings.AdmittedRequests.Requests | Should -BeNullOrEmpty
        }

        It 'test:ModelRouting.EffectiveSettings preserves old admitted direct App workers, native tasks and Waza with absent fields unknown' {
            $native = New-ModelRequest -Runtime native-task -Mode task -Qualification direct-retained
            $native.Remove('Context')
            $waza = New-ModelRequest -Runtime waza -Mode eval -Task WazaExecutor -Qualification direct-retained
            $waza.Remove('ReasoningEffort')
            $waza.Remove('Context')
            $result = Read-ModelSettings -Requests @(
                $native
                (New-ModelRequest -Runtime app-created-worker -Mode app-worker -Task Standard -Effort high -Context default -Qualification unqualified)
                $waza
            )
            $result.ModelSettings.DesiredCheckout.Waza.ExecutorModel | Should -Be 'gpt-6-luna'
            $result.ModelSettings.DesiredCheckout.Waza.JudgeModel | Should -Be 'gpt-6.2-sol'
            foreach ($request in $result.ModelSettings.AdmittedRequests.Requests) {
                $request.Selection | Should -Be 'direct'
                $request.FusionTier | Should -Be 'none'
                $request.Model | Should -Be 'gpt-6.1-sol'
                $request.AvailabilityFallback | Should -BeFalse
            }
            $result.ModelSettings.AdmittedRequests.Requests[0].Context | Should -Be 'unknown'
            $result.ModelSettings.AdmittedRequests.Requests[1].Qualification | Should -Be 'unqualified'
            $result.ModelSettings.AdmittedRequests.Requests[1].ReasoningEffort | Should -Be 'high'
            $result.ModelSettings.AdmittedRequests.Requests[1].Context | Should -Be 'default'
            $result.ModelSettings.AdmittedRequests.Requests[2].ReasoningEffort | Should -Be 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings shows matching App Standard and retained High requests without claiming effective settings' {
            foreach ($category in @('models-reviews', 'autopilot')) {
                $result = Read-ModelSettings -Category $category -Requests @(
                    (New-AppWorkerRequest), (New-AppWorkerRequest -AutoTier hydrafusion)
                ) `
                    -Revision $script:checkoutRevision
                $admitted = $result.ModelSettings.AdmittedRequests
                $admitted.Revision | Should -Be $script:checkoutRevision
                $admitted.Requests | Should -HaveCount 2
                $row = $admitted.Requests[0]
                $row.SourceRevision | Should -Be $script:checkoutRevision
                $row.Qualification | Should -Be 'request-evidenced'
                $row.Selection | Should -Be 'fusion'
                $row.Model | Should -Be 'auto'
                $row.AutoTier | Should -Be 'standard'
                $row.FusionTier | Should -Be 'standard'
                $row.ReasoningEffort | Should -Be 'high'
                $row.Context | Should -Be 'default'
                $row.AvailabilityFallback | Should -BeFalse
                $admitted.Requests[1].AutoTier | Should -Be 'hydrafusion'
                $admitted.Requests[1].FusionTier | Should -Be 'high'
                $admitted.Requests[1].ReasoningEffort | Should -Be 'high'
                $admitted.Requests[1].Context | Should -Be 'default'
                foreach ($field in @('EffectiveModel', 'EffectiveTier', 'EffectiveReasoningEffort', 'EffectiveContext', 'ProviderFallback')) {
                    $admitted.$field | Should -Be 'unknown'
                }
            }
            $noFallbackEvidence = New-AppWorkerRequest
            $noFallbackEvidence.Remove('FallbackModel')
            $unknownFallback = Read-ModelSettings -Requests @($noFallbackEvidence) -Revision $script:checkoutRevision
            $unknownFallback.ModelSettings.AdmittedRequests.Requests[0].AvailabilityFallback | Should -Be 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings leaves App Standard unknown for absent or mismatched admission and mode evidence' {
            $absent = Read-ModelSettings -Requests @() -Revision $script:checkoutRevision
            $absent.ModelSettings.AdmittedRequests.Requests | Should -BeNullOrEmpty
            $noMode = New-AppWorkerRequest
            $noMode.Remove('Mode')
            $noRevision = New-AppWorkerRequest
            $noRevision.Remove('SourceRevision')
            $mismatch = New-AppWorkerRequest
            $mismatch.SourceRevision = $script:oldRevision
            $result = Read-ModelSettings -Requests @($noMode, $noRevision, $mismatch) -Revision $script:checkoutRevision
            $result.ModelSettings.AdmittedRequests.Requests.Qualification | Should -Be @(
                'missing-mode-evidence', 'missing-request-revision', 'source-revision-mismatch'
            )
            foreach ($row in $result.ModelSettings.AdmittedRequests.Requests) {
                foreach ($field in @('Selection', 'Model', 'AutoTier', 'FusionTier', 'ReasoningEffort', 'Context')) {
                    $row.$field | Should -Be 'unknown'
                }
            }
        }

        It 'test:ModelRouting.EffectiveSettings rejects incomplete, contradictory and other-host App Standard evidence' {
            $invalid = @(
                @{ AutoTier = 'high' }, @{ AutoTier = 'balance' }, @{ AutoTier = 'hydrafusion-max' },
                @{ Model = 'hydrafusion' }, @{ Model = 'gpt-6.1-sol' }, @{ FusionTier = 'high' },
                @{ AutoTier = 'hydrafusion'; FusionTier = 'standard' },
                @{ ReasoningEffort = 'medium' }, @{ Context = 'long_context' },
                @{ Runtime = 'host' }, @{ Runtime = 'native-task' }, @{ Runtime = 'cloud' },
                @{ Mode = 'ordinary' }, @{ FallbackModel = 'gpt-6.1-sol' }
            )
            foreach ($change in $invalid) {
                $request = New-AppWorkerRequest
                foreach ($key in $change.Keys) { $request[$key] = $change[$key] }
                { Read-ModelSettings -Requests @($request) -Revision $script:checkoutRevision } |
                    Should -Throw '*App worker*'
            }
            foreach ($field in @('AutoTier', 'ReasoningEffort', 'Context')) {
                $request = New-AppWorkerRequest
                $request.Remove($field)
                { Read-ModelSettings -Requests @($request) -Revision $script:checkoutRevision } |
                    Should -Throw '*Local App worker evidence requires*'
            }
        }

        It 'test:ModelRouting.EffectiveSettings keeps a sourced UI selection separate from effective settings' {
            $result = Read-ModelSettings -Requests @()
            $result.ModelSettings.VSCode.PSObject.Properties.Name | Should -Not -Contain 'RecommendedTiers'
            $result.ModelSettings.VSCode.UISelection | Should -Be 'unknown'
            $result.ModelSettings.VSCode.EffectiveTier | Should -Be 'unknown'
            $observed = @{
                UIObservation = @{
                    Source = 'operator screenshot fixture'
                    ObservedAt = '2026-12-05'
                    Selection = 'standard'
                }
            }
            $withUI = & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot `
                -AdmittedSource $observed | ConvertFrom-Json
            $withUI.ModelSettings.VSCode.UISelection | Should -Be 'standard'
            $withUI.ModelSettings.VSCode.UIObservationSource | Should -Be 'operator screenshot fixture'
            $withUI.ModelSettings.VSCode.EffectiveTier | Should -Be 'unknown'
            $withUI.ModelSettings.AdmittedRequests.Qualification | Should -Be 'missing-admission'
        }

        It 'test:ModelRouting.EffectiveSettings reports unsupported requests without implying qualification or effective routing' {
            $result = Read-ModelSettings -Requests @(
                (New-ModelRequest -Runtime container -Model fusion -Tier high -Qualification unsupported)
            )
            $result.ModelSettings.AdmittedRequests.Requests[0].Qualification | Should -Be 'unsupported'
            $result.ModelSettings.AdmittedRequests.EffectiveTier | Should -Be 'unknown'
            $result.ModelSettings.AdmittedRequests.ProviderFallback | Should -Be 'unknown'
        }

        It 'test:ModelRouting.EffectiveSettings rejects contradictory or malformed supplied request evidence' {
            { Read-ModelSettings -Requests @((New-ModelRequest -Model fusion -Tier max)) } |
                Should -Throw '*explicit standard or high tier*'
            { Read-ModelSettings -Requests @((New-ModelRequest -Tier high)) } |
                Should -Throw '*direct model request cannot carry a Fusion tier*'
            { Read-ModelSettings -Requests @((New-ModelRequest -Qualification invented)) } |
                Should -Throw '*Invalid admitted request Qualification*'
            { Read-ModelSettings -Requests @((New-ModelRequest -Effort invented)) } |
                Should -Throw '*Invalid admitted model, fallback, effort or context*'
            foreach ($selector in @('auto', 'hydrafusion', 'hydrafusion-max', 'efficiency', 'balance', 'intelligence')) {
                {
                    Read-ModelSettings -Requests @(
                        (New-ModelRequest -Runtime native-task -Mode task -Model $selector -Qualification unqualified)
                    )
                } |
                    Should -Throw '*Auto tiers are not inferred*'
                $fallback = New-ModelRequest -Runtime native-task -Mode task -Qualification unqualified
                $fallback.FallbackModel = $selector
                { Read-ModelSettings -Requests @($fallback) } |
                    Should -Throw '*Auto tiers are not inferred*'
            }
            {
                & $script:reader -Action show -Category models-reviews -RepoRoot $script:repoRoot `
                    -AdmittedSource @{ Source = 'fixture'; Revision = 'short' }
            } | Should -Throw '*source label and full revision*'
        }

        It 'test:ModelRouting.EffectiveSettings leaves source digests and existing non-show actions independent of request evidence' {
            $before = & $script:reader -Action preview -Category autopilot -RepoRoot $script:repoRoot `
                -AutopilotRoot $script:autopilotRoot | ConvertFrom-Json
            $admitted = @{
                Source = $script:oldPolicy.Source; Revision = $script:oldRevision
                Requests = @((New-ModelRequest))
            }
            $shown = Read-ModelSettings -Category autopilot -Requests $admitted.Requests
            $shown.SourceDigest | Should -Be $before.SourceDigest
            foreach ($action in @('preview', 'validate', 'diff')) {
                $result = & $script:reader -Action $action -Category autopilot -RepoRoot $script:repoRoot `
                    -AutopilotRoot $script:autopilotRoot -ExpectedDigest $before.SourceDigest -AdmittedSource $admitted |
                    ConvertFrom-Json
                $result.SourceDigest | Should -Be $before.SourceDigest
                $result.psobject.Properties.Name | Should -Not -Contain 'ModelSettings'
            }
        }
    }

    It 'test:SkalaryConfig.Final retains the facade boundary and direct subsystem routes' {
        $guide = Get-Content -LiteralPath (Join-Path $script:repoRoot 'docs/operator-guide/configuration.md') -Raw
        $guide | Should -Match 'central\s+configuration store'
        $guide | Should -Match 'Invoke-WazaEvals'
        $guide | Should -Match 'removes only this facade'
        $skill | Should -Match 'marketplace'
    }
}
