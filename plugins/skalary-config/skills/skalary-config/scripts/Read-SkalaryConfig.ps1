#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('show', 'validate', 'diff', 'preview')]
    [string]$Action,

    [Parameter(Mandatory)]
    [ValidateSet(
        'autopilot',
        'models-reviews',
        'local-review-standards',
        'planning-canvas',
        'terminal-approvals',
        'evals',
        'design-architecture',
        'plugin-distribution',
        'repository-toolchain'
    )]
    [string]$Category,

    [string]$RepoRoot = (Get-Location).Path,
    [string]$AutopilotRoot,
    [string]$ExpectedDigest,
    [hashtable]$AdmittedSource = @{}
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Category -eq 'planning-canvas') {
    Import-Module (Join-Path $PSScriptRoot 'CanvasAutoOpen.psm1') -DisableNameChecking
    $state = Get-CanvasAutoOpenState
    if ($ExpectedDigest -and $ExpectedDigest -cne $state.SourceDigest) {
        throw 'SourceChanged: Canvas preference changed; preview again before Apply.'
    }
    [ordered]@{
        Action = $Action
        Category = $Category
        EffectiveValuesScope = 'Current user, across repositories; never stored in Git.'
        EffectiveValues = @{ autoOpen = $state.AutoOpen }
        Default = @{ autoOpen = $true }
        IsDefault = $state.IsDefault
        SourceDigest = $state.SourceDigest
    } | ConvertTo-Json -Depth 4
    return
}

$root = [System.IO.Path]::GetFullPath($RepoRoot)
if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    throw "Repository root does not exist: $root"
}

$categories = @{
    autopilot = @{
        Canonical = @('.autopilot.json')
        Default = 'Admitted native autopilot .autopilot.json.example'
        Generated = @()
        Precedence = 'Root .autopilot.json overrides the shipped example.'
        Sensitivity = 'Executable settings; credentials are availability-only.'
        Bootstrap = 'Selected-only from the shipped example.'
        Owner = 'Autopilot launcher'
        Validator = 'tests/autopilot/ModelConfiguration.Tests.ps1'
        Installed = $true
    }
    'models-reviews' = @{
        Canonical = @('tools/model-allowlist.psd1')
        Default = 'Committed aliases and role assignments.'
        Generated = @('plugins/*/skills/*/assets/model-aliases.psd1', '.github/skills/*/assets/model-aliases.psd1')
        Precedence = 'The allowlist is authoritative; bindings are generated.'
        Sensitivity = 'Advanced maintainer policy.'
        Bootstrap = 'None.'
        Owner = 'Sync-ModelBindings.ps1'
        Validator = 'Test-ModelAllowlist.ps1'
        Installed = $false
    }
    'local-review-standards' = @{
        Canonical = @('docs/review-standards.md')
        Default = 'No shipped local file; base CR/DR rules remain active.'
        Generated = @()
        Precedence = 'Optional local standards refine supplied base rules.'
        Sensitivity = 'Non-secret Markdown.'
        Bootstrap = 'Selected-only strict Markdown scaffold.'
        Owner = 'CR/DR standards resolver'
        Validator = 'tests/skalary/ReviewPolicy.Tests.ps1'
        Installed = $true
    }
    'terminal-approvals' = @{
        Canonical = @('.vscode/settings.json')
        Default = 'No Skalary default.'
        Generated = @()
        Precedence = 'The Copilot harness reads VS Code User settings. Only the legacy Local harness reads workspace approval rules.'
        Sensitivity = 'Read-only focused scripts only.'
        Bootstrap = 'No automatic bootstrap.'
        Owner = 'VS Code User settings (Copilot harness)'
        Validator = 'Read-SkalaryConfig.ps1 -Action show -Category terminal-approvals'
        Installed = $true
    }
    evals = @{
        Canonical = @('.eval.config.json', '.eval.config.json.example')
        Default = '.eval.config.json.example'
        Generated = @('plugins/*/evals/waza/eval.yaml')
        Precedence = 'Per-plugin Waza specs own model and judge values; local config owns credential targets.'
        Sensitivity = 'Never reads credential values.'
        Bootstrap = 'Selected-only copy of the example.'
        Owner = 'Resolve-EvalToken.ps1 and Invoke-WazaEvals.ps1'
        Validator = 'tests/evals/EvalTools.Tests.ps1'
        Installed = $false
    }
    'design-architecture' = @{
        Canonical = @('docs/design-notes', 'docs/architecture-notes')
        Default = 'Owning plugin templates.'
        Generated = @()
        Precedence = 'Existing notes and contracts retain ownership.'
        Sensitivity = 'Architecture lock promotion is excluded.'
        Bootstrap = 'Use the owning scaffold command.'
        Owner = 'design-notes and architecture-notes plugins'
        Validator = 'Test-ArchContract.ps1 and architecture-notes plugin evals'
        Installed = $true
    }
    'plugin-distribution' = @{
        Canonical = @('plugins')
        Default = 'Plugin manifests.'
        Generated = @('.github/plugin/marketplace.json')
        Precedence = 'Plugin source is authoritative; native bundles and the marketplace are generated.'
        Sensitivity = 'Advanced maintainer policy.'
        Bootstrap = 'None.'
        Owner = 'distribution generators'
        Validator = 'Build-Marketplace.ps1 -WhatIf'
        Installed = $false
    }
    'repository-toolchain' = @{
        Canonical = @('package.json', 'tools/eval-tools.psd1', '.github/copilot-instructions.md')
        Default = 'Committed repository policy.'
        Generated = @('package-lock.json')
        Precedence = 'Owning package and tool policies are authoritative.'
        Sensitivity = 'Advanced and show-only by default.'
        Bootstrap = 'None.'
        Owner = 'package and tool owners'
        Validator = 'Owning focused validator'
        Installed = $false
    }
}

$entry = $categories[$Category]
$sourceLayout = (Test-Path -LiteralPath (Join-Path $root 'plugins') -PathType Container) -and
    (Test-Path -LiteralPath (Join-Path $root 'scripts/skalary') -PathType Container)
$layout = if ($sourceLayout) { 'source' } else { 'installed-consumer' }

$inputs = @()
foreach ($relative in $entry.Canonical) {
    $path = Join-Path $root $relative
    if (Test-Path -LiteralPath $path) {
        $item = Get-Item -LiteralPath $path -Force
        if ($item.LinkType) { throw "Refusing linked configuration path: $relative" }
        if ($item -is [System.IO.FileInfo]) { $inputs += $path }
    }
}
$digestInputs = @($inputs)
if ($Category -eq 'autopilot') {
    if (-not $AutopilotRoot) { throw 'Autopilot configuration requires the admitted native -AutopilotRoot.' }
    $defaultPath = Join-Path $AutopilotRoot '.autopilot.json.example'
    if (-not (Test-Path -LiteralPath $defaultPath -PathType Leaf)) {
        throw "Native autopilot example is missing: $defaultPath"
    }
    if (Test-Path -LiteralPath $defaultPath -PathType Leaf) {
        $defaultItem = Get-Item -LiteralPath $defaultPath -Force
        if ($defaultItem.LinkType) { throw "Refusing linked native configuration path: $defaultPath" }
        $digestInputs += $defaultPath
    }
}
$hasher = [System.Security.Cryptography.SHA256]::Create()
try {
    $digestMaterial = foreach ($path in @($digestInputs | Sort-Object -Unique)) {
        $relative = [System.IO.Path]::GetRelativePath($root, $path)
        "${relative}:$([Convert]::ToHexString($hasher.ComputeHash([System.IO.File]::ReadAllBytes($path))))"
    }
    if ($Category -eq 'models-reviews' -and $sourceLayout) {
        $headPolicy = & git -C $root rev-parse --verify 'HEAD:tools/model-allowlist.psd1' 2>$null
        if ($LASTEXITCODE -ne 0 -or $headPolicy -notmatch '^[0-9a-f]{40,64}$') {
            throw 'Cannot derive shipped model defaults from HEAD.'
        }
        $digestMaterial += "HEAD:tools/model-allowlist.psd1:$headPolicy"
    }
    $digest = [Convert]::ToHexString($hasher.ComputeHash([Text.Encoding]::UTF8.GetBytes(($digestMaterial -join "`n")))).ToLowerInvariant()
}
finally {
    $hasher.Dispose()
}

if ($ExpectedDigest -and $ExpectedDigest -ne $digest) {
    throw "SourceChanged: $Category canonical inputs changed; preview again before Apply."
}

$result = [ordered]@{
    Action = $Action
    Category = $Category
    Layout = $layout
    CanonicalPaths = @($entry.Canonical)
    ExistingCanonicalPaths = @($inputs | ForEach-Object { [System.IO.Path]::GetRelativePath($root, $_) })
    Default = $entry.Default
    GeneratedPaths = @($entry.Generated)
    Precedence = $entry.Precedence
    Sensitivity = $entry.Sensitivity
    Bootstrap = $entry.Bootstrap
    Owner = $entry.Owner
    Validator = $entry.Validator
    InstalledConsumerAvailable = [bool]$entry.Installed
    SourceDigest = $digest
}

function Get-TerminalApprovalState {
    $settingsPath = Join-Path $root '.vscode/settings.json'
    if (-not (Test-Path -LiteralPath $settingsPath -PathType Leaf)) {
        return [ordered]@{ SettingsPresent = $false; ReadOnlyApprovals = @() }
    }
    $options = [System.Text.Json.JsonDocumentOptions]::new()
    $options.CommentHandling = [System.Text.Json.JsonCommentHandling]::Skip
    $options.AllowTrailingCommas = $true
    try {
        $document = [System.Text.Json.JsonDocument]::Parse(
            [System.IO.File]::ReadAllText($settingsPath), $options
        )
        try {
            $approvals = [System.Collections.Generic.List[string]]::new()
            $property = @($document.RootElement.EnumerateObject() | Where-Object {
                    $_.Name -ceq 'chat.tools.terminal.autoApprove'
                }) | Select-Object -First 1
            if ($property -and $property.Value.ValueKind -eq [System.Text.Json.JsonValueKind]::Object) {
                foreach ($approval in $property.Value.EnumerateObject()) {
                    if ($approval.Value.ValueKind -eq [System.Text.Json.JsonValueKind]::True -and
                        $approval.Name -match '^(?:\.github|plugins/[a-z0-9-]+)/skills/[a-z0-9-]+/scripts/(?:Get|Find|Test|Validate)-[a-z0-9._-]+\.ps1$') {
                        $approvals.Add($approval.Name)
                    }
                }
            }
            return [ordered]@{
                SettingsPresent = $true
                ReadOnlyApprovals = @($approvals | Sort-Object -Unique)
            }
        }
        finally {
            $document.Dispose()
        }
    }
    catch {
        throw ".vscode/settings.json is malformed: $($_.Exception.Message)"
    }
}
function Get-EvalState {
    $configPath = Join-Path $root '.eval.config.json'
    $targets = @()
    if (Test-Path -LiteralPath $configPath -PathType Leaf) {
        try {
            $config = [System.IO.File]::ReadAllText($configPath) | ConvertFrom-Json -AsHashtable
        }
        catch {
            throw ".eval.config.json is malformed: $($_.Exception.Message)"
        }
        if ($config.ContainsKey('credentialTargets')) {
            $targets = @($config.credentialTargets | Where-Object { $_ -is [string] -and $_.Trim() })
        }
        elseif ($config.ContainsKey('credentialTarget') -and $config.credentialTarget -is [string] -and $config.credentialTarget.Trim()) {
            $targets = @($config.credentialTarget)
        }
    }
    $specs = @()
    if ($sourceLayout) {
        foreach ($path in @(Get-ChildItem -LiteralPath (Join-Path $root 'plugins') -Filter 'eval.yaml' -Recurse -File -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName.Replace('\', '/') -match '/evals/waza/eval\.yaml$' } | Sort-Object FullName)) {
            $content = [System.IO.File]::ReadAllText($path)
            $model = if ($content -match '(?m)^\s*model:\s*(?<value>\S+)') { $Matches.value } else { $null }
            $judgeModel = if ($content -match '(?m)^\s*judge_model:\s*(?<value>\S+)') { $Matches.value } else { $null }
            foreach ($binding in @($model, $judgeModel | Where-Object { $null -ne $_ })) {
                if ($binding -notmatch '^[a-z0-9][a-z0-9.-]*$') {
                    throw "Waza model binding in $([System.IO.Path]::GetRelativePath($root, $path.FullName)) has an invalid format."
                }
            }
            $specs += [ordered]@{
                Path = [System.IO.Path]::GetRelativePath($root, $path.FullName).Replace('\', '/')
                Model = $model
                JudgeModel = $judgeModel
            }
        }
    }
    return [ordered]@{
        ConfigPresent = (Test-Path -LiteralPath $configPath -PathType Leaf)
        CredentialTargets = @($targets | Sort-Object -Unique)
        WazaSpecs = @($specs)
    }
}

function Get-AdmittedModelSettings {
    $state = [ordered]@{
        Source = 'unknown'
        Revision = 'unknown'
        Qualification = 'missing-admission'
        Requests = @()
        EffectiveModel = 'unknown'
        EffectiveTier = 'unknown'
        EffectiveReasoningEffort = 'unknown'
        EffectiveContext = 'unknown'
        ProviderFallback = 'unknown'
    }
    if (-not $AdmittedSource['Source'] -or -not $AdmittedSource['Revision']) { return $state }
    if ($AdmittedSource['Source'] -isnot [string] -or
        $AdmittedSource['Revision'] -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'AdmittedSource requires a source label and full revision.'
    }
    $state.Source = $AdmittedSource['Source']
    $state.Revision = $AdmittedSource['Revision']
    $state.Qualification = 'missing-request-evidence'
    $requests = if ($AdmittedSource['Requests']) { @($AdmittedSource['Requests']) } else { @() }
    foreach ($request in $requests) {
        if ($request -isnot [System.Collections.IDictionary] -or
            -not $request['Task'] -or -not $request['Runtime']) {
            throw 'Each admitted request requires Task and Runtime.'
        }
        $row = [ordered]@{
            Task = $request['Task']
            Runtime = $request['Runtime']
            Mode = if ($request['Mode']) { $request['Mode'] } else { 'unknown' }
            SourceRevision = if ($request['SourceRevision']) { $request['SourceRevision'] } else { 'unknown' }
            Qualification = 'missing-mode-evidence'
            Selection = 'unknown'
            Model = 'unknown'
            AutoTier = 'unknown'
            FusionTier = 'unknown'
            ReasoningEffort = 'unknown'
            Context = 'unknown'
            FallbackModel = 'unknown'
            AvailabilityFallback = 'unknown'
        }
        if (-not $request['SourceRevision']) {
            $row.Qualification = 'missing-request-revision'
        }
        elseif ($request['SourceRevision'] -cne $AdmittedSource['Revision']) {
            $row.Qualification = 'source-revision-mismatch'
        }
        elseif ($request['Mode']) {
            $row.Qualification = if ($request['Qualification']) { $request['Qualification'] } else { 'unqualified' }
            if ($row.Qualification -cnotin @('request-evidenced', 'direct-retained', 'unqualified', 'unsupported')) {
                throw 'Invalid admitted request Qualification.'
            }
            foreach ($field in @('Model', 'ReasoningEffort', 'Context', 'FallbackModel')) {
                if ($request[$field]) { $row[$field] = $request[$field] }
            }
            if ($row.Model -cnotmatch '^(?:unknown|[a-z0-9][a-z0-9.-]*)$' -or
                $row.FallbackModel -cnotmatch '^(?:unknown|none|[a-z0-9][a-z0-9.-]*)$' -or
                $row.ReasoningEffort -cnotin @('unknown', 'low', 'medium', 'high', 'xhigh', 'max') -or
                $row.Context -cnotin @('unknown', 'default', 'long_context')) {
                throw 'Invalid admitted model, fallback, effort or context.'
            }
            if ($row.Model -ceq 'auto') {
                $appTier = switch -CaseSensitive ($request['AutoTier']) {
                    'standard' { 'standard' }
                    'hydrafusion' { 'high' }
                    default { $null }
                }
                if ($row.Runtime -cne 'app-created-worker' -or $row.Mode -cne 'app-worker' -or
                    -not $appTier -or
                    $row.ReasoningEffort -cne 'high' -or $row.Context -cne 'default' -or
                    ($request['FusionTier'] -and $request['FusionTier'] -cne $appTier) -or
                    $row.FallbackModel -cnotin @('unknown', 'none')) {
                    throw 'Local App worker evidence requires auto with standard or hydrafusion, matching requested tier, high/default and no model substitution; other Auto tiers are not inferred.'
                }
                $row.Selection = 'fusion'
                $row.AutoTier = $request['AutoTier']
                $row.FusionTier = $appTier
            }
            elseif ($request['AutoTier']) {
                throw 'AutoTier is supported only for explicit local App worker auto/standard or auto/hydrafusion requests.'
            }
            if ($row.Model -cin @('none', 'hydrafusion', 'hydrafusion-max', 'efficiency', 'balance', 'intelligence') -or
                $row.FallbackModel -cin @('auto', 'hydrafusion', 'hydrafusion-max', 'efficiency', 'balance', 'intelligence')) {
                throw 'Admitted requests require a concrete direct model or explicit Fusion selection; Auto tiers are not inferred.'
            }
            if ($row.Model -ceq 'fusion') {
                if ($request['FusionTier'] -cnotin @('standard', 'high')) {
                    throw 'An admitted Fusion request requires its explicit standard or high tier.'
                }
                $row.Selection = 'fusion'
                $row.FusionTier = $request['FusionTier']
            }
            elseif ($row.Model -cnotin @('unknown', 'auto')) {
                if ($request['FusionTier'] -and $request['FusionTier'] -cne 'none') {
                    throw 'A direct model request cannot carry a Fusion tier.'
                }
                $row.Selection = 'direct'
                $row.FusionTier = 'none'
            }
            if ($row.FallbackModel -ceq 'none') {
                $row.AvailabilityFallback = $false
            }
            elseif ($row.Model -cnotin @('unknown', 'fusion') -and
                $row.FallbackModel -cnotin @('unknown', 'fusion')) {
                $row.AvailabilityFallback = $row.FallbackModel -cne 'none' -and
                    $row.FallbackModel -cne $row.Model
            }
        }
        $state.Qualification = 'caller-supplied; not live routing evidence'
        $state.Requests += $row
    }
    return $state
}

if ($Action -eq 'show' -and $Category -in @('models-reviews', 'autopilot')) {
    $desired = [ordered]@{
        Source = 'unknown'
        Revision = 'unknown'
        SourceDigest = $digest
        Tasks = @()
        Waza = 'unknown'
        AppKickoffs = 'unknown'
    }
    $policyPath = Join-Path $root 'tools/model-allowlist.psd1'
    if ($sourceLayout -and (Test-Path -LiteralPath $policyPath -PathType Leaf)) {
        if ((Get-Item -LiteralPath $policyPath -Force).LinkType) {
            throw 'Refusing linked configuration path: tools/model-allowlist.psd1'
        }
        try {
            $policy = Import-PowerShellDataFile -LiteralPath $policyPath
        }
        catch {
            throw "tools/model-allowlist.psd1 is malformed: $($_.Exception.Message)"
        }
        $revision = & git -C $root rev-parse --verify HEAD 2>$null
        if ($LASTEXITCODE -ne 0) { $revision = 'unknown' }
        $desired.Source = $policyPath
        $desired.Revision = $revision
        $desired.SourceDigest = (Get-FileHash -LiteralPath $policyPath -Algorithm SHA256).Hash.ToLowerInvariant()
        foreach ($task in @('Routine', 'Standard', 'Deep', 'Independent')) {
            $role = $policy.Roles[$task]
            $binding = $policy.Aliases[$role.Primary]
            $fallback = $policy.Aliases[$role.Fallback]
            $model = if ($binding.ContainsKey('Model')) { $binding.Model } else { $binding.Cli }
            $vsCodeModel = if ($binding.ContainsKey('Model')) { $model } else { $binding.VSCode }
            $fallbackModel = if ($fallback.ContainsKey('Model')) { $fallback.Model } else { $fallback.Cli }
            $desired.Tasks += [ordered]@{
                Task = $task
                Alias = $role.Primary
                CliTier = if ($binding['DesiredFusionTier']) { $binding['DesiredFusionTier'] } else { 'none' }
                CliReasoningEffort = if ($binding['ReasoningEffort']) { $binding['ReasoningEffort'] } else { 'unknown' }
                CliContext = if ($binding['Context']) { $binding['Context'] } else { 'unknown' }
                ReasoningEffort = $role.ReasoningEffort
                Context = 'caller-owned; not inferred from role'
                NativeTaskModel = $model
                VSCodeModel = $vsCodeModel
                FallbackAlias = $role.Fallback
                FallbackModel = $fallbackModel
                AvailabilityFallback = $model -cne $fallbackModel
            }
        }
        if ($policy.ContainsKey('AppKickoffRoles')) {
            $desired.AppKickoffs = @(foreach ($roleName in @('Implementor', 'Coordinator', 'Finalizer')) {
                $alias = [string]$policy.AppKickoffRoles[$roleName]
                if (-not $policy.Aliases.ContainsKey($alias)) {
                    throw "Model policy is missing the App kickoff profile for '$roleName'."
                }
                $binding = $policy.Aliases[$alias]
                $profile = $binding['AppKickoff']
                if (-not $profile) {
                    $model = if ($binding.ContainsKey('Model')) { $binding.Model } else { $binding.Cli }
                    if (-not $model -or -not $binding['ReasoningEffort'] -or -not $binding['Context']) {
                        throw "Model policy has an incomplete App kickoff profile for '$roleName'."
                    }
                    $profile = @{
                        model = $model; reasoning_effort = $binding.ReasoningEffort; context_tier = $binding.Context
                    }
                }
                $context = if ($roleName -ceq 'Coordinator' -and $policy.ContainsKey('AppCoordinatorContext')) {
                    $policy.AppCoordinatorContext
                } else {
                    $profile.context_tier
                }
                [ordered]@{
                    Role = $roleName; Alias = $alias; Model = $profile.model
                    ReasoningEffort = $profile.reasoning_effort; Context = $context
                }
            })
        }
        $executor = $policy.Aliases[$policy.Roles.WazaExecutor]
        $judge = $policy.Aliases[$policy.Roles.WazaJudge]
        $desired.Waza = [ordered]@{
            Selection = 'direct'
            ExecutorModel = if ($executor.ContainsKey('Model')) { $executor.Model } else { $executor.Cli }
            JudgeModel = if ($judge.ContainsKey('Model')) { $judge.Model } else { $judge.Cli }
        }
    }
    $vsCode = [ordered]@{
        UISelection = 'unknown'
        UIObservationSource = 'unknown'
        UIObservedAt = 'unknown'
        EffectiveTier = 'unknown'
    }
    if ($AdmittedSource['UIObservation']) {
        $observation = $AdmittedSource['UIObservation']
        if ($observation -isnot [System.Collections.IDictionary] -or
            -not $observation['Source'] -or -not $observation['ObservedAt'] -or
            $observation['Selection'] -cnotin @('standard', 'high')) {
            throw 'UIObservation requires Source, ObservedAt and an explicit standard or high Selection.'
        }
        $vsCode.UISelection = $observation.Selection
        $vsCode.UIObservationSource = $observation.Source
        $vsCode.UIObservedAt = $observation.ObservedAt
    }
    $result.EffectiveValuesScope = 'Checkout canonical configuration/policy only; not admitted requests or live effective routing.'
    $result.ModelSettings = [ordered]@{
        DesiredCheckout = $desired
        AdmittedRequests = Get-AdmittedModelSettings
        VSCode = $vsCode
        Limitations = @(
            'Caller-supplied requests must already include mode overrides; no admission, source or runtime discovery is performed.'
            'Ordinary CLI launches use alias effort/context unless overridden; ci-plan and retained CLI App modes own high/default.'
            'DesiredCheckout.AppKickoffs reports the source policy for new coordinated local sessions. In-context Autopilot keeps the current App session settings. Retained App Auto request evidence can still report its historical tier and effort/context.'
            'Native task and admitted App requests are not rewritten from checkout launcher policy.'
            'Known App incompatibility, rejection or reported substitution stops dispatch; silent host behavior remains unknown.'
            'A sourced UI observation does not establish routing or per-step effort.'
            'Waza stays direct. Equal aliases are not availability fallbacks; direct retention is not failure-time substitution.'
            'Live effective model/tier, effort/context, delegation and provider fallback remain unknown.'
        )
    }
}

if ($Action -eq 'show' -and $Category -eq 'autopilot' -and $inputs) {
    try {
        $config = [System.IO.File]::ReadAllText($inputs[0]) | ConvertFrom-Json -AsHashtable
    }
    catch {
        throw ".autopilot.json is malformed: $($_.Exception.Message)"
    }
    $safeKeys = @(
        'runtime', 'copilotAuth', 'gitProvider', 'gitAuth', 'model', 'context',
        'reasoningEffort', 'maxIterationsPerStep', 'build', 'test'
    )
    $result.EffectiveValues = [ordered]@{}
    foreach ($key in $safeKeys) {
        if ($config.ContainsKey($key)) { $result.EffectiveValues[$key] = $config[$key] }
    }
}
if ($Action -eq 'show' -and $Category -eq 'models-reviews' -and $sourceLayout -and $inputs) {
    $result.EffectiveValues = [ordered]@{
        Aliases = $policy.Aliases
        Roles = $policy.Roles
        Fallback = $policy.Fallback
    }
}
if ($Action -eq 'show' -and $Category -eq 'terminal-approvals') {
    $result.EffectiveValues = Get-TerminalApprovalState
    $result.EffectiveValuesScope = 'Legacy workspace settings only; User settings are not read and active approvals are unknown.'
    $result.OwnerCommand = 'Manage chat.tools.terminal.autoApprove in VS Code User settings for the Copilot harness.'
}
if ($Action -eq 'show' -and $Category -eq 'evals') {
    $result.EffectiveValues = Get-EvalState
    $result.OwnerCommand = 'scripts/skalary/Resolve-EvalToken.ps1 -RepoRoot .; scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <plugin>'
}
if ($Action -eq 'show' -and $Category -eq 'design-architecture') {
    $result.EffectiveValues = [ordered]@{
        DesignNotesPresent = (Test-Path -LiteralPath (Join-Path $root 'docs/design-notes/.design-notes.md') -PathType Leaf)
        ArchitectureNotesPresent = (Test-Path -LiteralPath (Join-Path $root 'docs/architecture-notes/.architecture-notes.md') -PathType Leaf)
    }
    $result.OwnerCommands = @(
        '<enabled-native-design-notes-skill-base>/scripts/Initialize-DesignNotes.ps1 -RepoRoot .',
        '<enabled-native-architecture-notes-plugin-root>/scripts/Copy-ArchScaffold.ps1 -TargetRoot .'
    )
}
if ($Action -eq 'show' -and $Category -in @('plugin-distribution', 'repository-toolchain')) {
    $result.EffectiveValues = [ordered]@{
        MaintainerSourceAvailable = $sourceLayout
        CanonicalPathsPresent = @($entry.Canonical | Where-Object {
                Test-Path -LiteralPath (Join-Path $root $_)
            })
    }
    $result.OwnerCommand = if ($Category -eq 'plugin-distribution') {
        'scripts/skalary/Sync-PluginScripts.ps1 and Build-Marketplace.ps1'
    }
    else {
        'Use the owning package or toolchain policy validator; this façade is show-only.'
    }
}
if ($Action -eq 'diff') {
    $result.CurrentDiff = if ($sourceLayout) {
        (& git -C $root diff --no-ext-diff -- @($entry.Canonical)) -join "`n"
    }
    else {
        'No source Git diff is available for this category.'
    }
}
if ($Action -eq 'preview') {
    $result.Proposal = if ($Category -in @('autopilot', 'local-review-standards', 'models-reviews')) {
        'No requested changes. Use Set-SkalaryConfig.ps1 for this category-scoped mutation preview.'
    }
    else {
        'This category has no generic façade writer. Use its owner command; credential values, generated files, and advanced policy remain excluded.'
    }
    $result.Redaction = 'Credential values are never read, rendered, or included in the digest.'
}
if ($Action -eq 'validate') {
    $result.Validation = if ($layout -eq 'installed-consumer' -and -not $entry.Installed) {
        'Unavailable: this advanced category requires maintainer source and tools.'
    }
    else {
        "Available focused validator: $($entry.Validator)"
    }
}

$result | ConvertTo-Json -Depth 10
