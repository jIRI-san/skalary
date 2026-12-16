<#
.SYNOPSIS
    Entry point for autonomous plan execution.
.DESCRIPTION
    Validates inputs, runs pre-flight checks, and dispatches to
    the host, container, or sandbox orchestrator.
.PARAMETER PlanSlug
    Plan folder name (e.g. '002-persistent-storage-for-job-data').
.PARAMETER Mode
    Execution scope: 'whole-plan' or 'next-phase'.
.PARAMETER Runtime
    Override runtime from config: 'host', 'container', or 'sandbox'. Uses config value if omitted.
#>
param(
    [Parameter(Mandatory)]
    [string]$PlanSlug,

    [Parameter(Mandatory)]
    [ValidateSet('whole-plan', 'next-phase', 'app-phase', 'app-finalization', 'ci-plan')]
    [string]$Mode,

    [ValidateRange(0, 999)]
    [int]$Phase,

    [string]$WorkerBranch,

    [ValidateSet('host', 'container', 'sandbox')]
    [string]$Runtime,

    [string]$Branch,

    [string]$ExpectedStartCommit,

    [string]$ExpectedPullRequestBase,

    [string]$Run,

    [Parameter(Mandatory)][string]$NativePublisher,
    [Parameter(Mandatory)][string]$NativeRevision,
    [Parameter(Mandatory)][string]$NativeCompanions,

    [object]$ContainerDeclaration,
    [object]$ContainerCapabilities,
    [object]$ContainerCurrentIdentity,
    [string]$ContainerAwarenessResponse,
    [string]$ContainerToken,
    [object]$ContainerPilotGrant,
    [string]$ResumeContainer,
    [object]$ResumeDecision,

    [switch]$FactoryRepair,

    [ValidateRange(1, 99)]
    [int]$FactoryRepairPhase
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = git rev-parse --show-toplevel
try {
    if ($FactoryRepair -and 'factory-loop' -cnotin ($NativeCompanions -split ',')) {
        throw "Missing native companion 'factory-loop' for repair."
    }
    Import-Module (Join-Path $PSScriptRoot 'NativePluginSource.psm1') -Force
    $NativeSource = New-NativePluginSource -Publisher $NativePublisher -Revision $NativeRevision -Companions ($NativeCompanions -split ',') -LauncherPath $PSCommandPath
}
catch {
    Write-Error "Native source admission failed: $($_.Exception.Message)" -ErrorAction Continue
    exit 42
}
try {
$AutopilotRoot = Join-Path $NativeSource.Root 'plugins/autopilot'
$ScriptDir = Join-Path $AutopilotRoot 'scripts'
Import-Module (Join-Path $AutopilotRoot 'skills/autopilot/scripts/DirectWorkflow.psm1') -Force -DisableNameChecking

# --- Validate slug ---
if ($PlanSlug -notmatch '^[a-z0-9-]+$') {
    Write-Error "Invalid plan slug '$PlanSlug'. Must match ^[a-z0-9-]+$."
    exit 1
}
if ($Branch -and (
        $Branch -notmatch '^[A-Za-z0-9][A-Za-z0-9._/-]*$' -or
        $Branch.Contains('..') -or $Branch.Contains('//') -or
        $Branch.EndsWith('/') -or $Branch.EndsWith('.') -or
        $Branch.EndsWith('.lock', [System.StringComparison]::OrdinalIgnoreCase) -or
        $Branch.Contains('@{'))) {
    Write-Error "Invalid branch '$Branch'. Use a simple Git ref containing only letters, digits, '.', '_', '/', and '-'."
    exit 1
}
if ($ExpectedStartCommit -and
    $ExpectedStartCommit -cnotmatch '^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$') {
    Write-Error "Invalid expected start commit '$ExpectedStartCommit'. Use a full Git commit id."
    exit 1
}
if ($ExpectedPullRequestBase -and (
        $ExpectedPullRequestBase -notmatch '^[A-Za-z0-9][A-Za-z0-9._/-]*$' -or
        $ExpectedPullRequestBase.Contains('..') -or
        $ExpectedPullRequestBase.Contains('//') -or
        $ExpectedPullRequestBase.EndsWith('/') -or
        $ExpectedPullRequestBase.EndsWith('.') -or
        $ExpectedPullRequestBase.EndsWith('.lock', [System.StringComparison]::OrdinalIgnoreCase) -or
        $ExpectedPullRequestBase.Contains('@{'))) {
    Write-Error "Invalid expected pull request base '$ExpectedPullRequestBase'. Use a simple Git ref containing only letters, digits, '.', '_', '/', and '-'."
    exit 1
}
$expectedStartCommitNormalized = if ($ExpectedStartCommit) {
    $ExpectedStartCommit.ToLowerInvariant()
}
else { $null }
if ($Run) {
    $parsedRun = [guid]::Empty
    if (-not [guid]::TryParseExact($Run, 'D', [ref]$parsedRun) -or
        $parsedRun.ToString('D') -cne $Run) {
        Write-Error "Invalid run '$Run'. Use a canonical GUID."
        exit 1
    }
}

Import-Module (Join-Path $AutopilotRoot 'skills/autopilot/scripts/PlanState.psm1') -DisableNameChecking
$activePlan = @(Get-PlanInventory -RepoRoot $RepoRoot | Where-Object {
    -not $_.IsArchived -and $_.FolderName -ceq $PlanSlug
})
if ($activePlan.Count -ne 1) {
    Write-Error "Expected one active plan folder named '$PlanSlug'."
    exit 1
}
$PlanFolder = $activePlan[0].Path
$PlanPath = Join-Path $PlanFolder 'plan.md'
$initialBaseline = Test-PlanCriteriaBaseline -RepoRoot $RepoRoot -PlanReference $activePlan[0].Id

if ($Mode -ceq 'ci-plan') {
    if ($Runtime -cne 'container' -or $FactoryRepair -or $PSBoundParameters.ContainsKey('Phase') -or
        $WorkerBranch -or $ExpectedPullRequestBase -or
        $null -eq $ContainerDeclaration -or $null -eq $ContainerCapabilities -or -not $ContainerToken) {
        Write-Error 'Whole-container CI requires an explicit qualified run and capability grant; no legacy fallback.' -ErrorAction Continue
        exit 42
    }
    if ($ContainerDeclaration.RevisionSet.PlanId -cne $initialBaseline.PlanId) {
        Write-Error 'Whole-container declaration does not match the requested plan.' -ErrorAction Continue
        exit 42
    }
    & (Join-Path $ScriptDir 'launch-ci-container.ps1') -NativeSource $NativeSource `
        -Declaration $ContainerDeclaration -Capabilities $ContainerCapabilities -Token $ContainerToken `
        -PilotGrant $ContainerPilotGrant -CurrentIdentity $ContainerCurrentIdentity -AwarenessResponse $ContainerAwarenessResponse `
        -ResumeContainer $ResumeContainer -ResumeDecision $ResumeDecision
    exit $LASTEXITCODE
}

# --- Load and validate config ---
$ConfigPath = Join-Path $RepoRoot '.autopilot.json'
if (-not (Test-Path $ConfigPath)) {
    Write-Error ".autopilot.json not found - run '/ci' Autonomous to generate it, or create it from .autopilot.json.example."
    exit 1
}

$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json

# Validate required fields
$requiredFields = @('runtime', 'copilotAuth', 'gitProvider', 'gitAuth', 'model', 'git', 'maxIterationsPerStep', 'build', 'test')
foreach ($field in $requiredFields) {
    if (-not ($Config.PSObject.Properties.Name -contains $field)) {
        Write-Error "Missing required field '$field' in .autopilot.json"
        exit 1
    }
}

$SchemaPath = Join-Path $AutopilotRoot './schemas/autopilot.schema.json'
if (-not (Test-Path -LiteralPath $SchemaPath -PathType Leaf)) {
    Write-Error "Autopilot schema not found: $SchemaPath"
    exit 1
}
$ModelAliasesPath = Join-Path $AutopilotRoot 'skills/autopilot/assets/model-aliases.psd1'
if (-not (Test-Path -LiteralPath $ModelAliasesPath -PathType Leaf)) {
    Write-Error "Autopilot model aliases not found: $ModelAliasesPath"
    exit 1
}
$ModelPolicy = Import-PowerShellDataFile -LiteralPath $ModelAliasesPath
$allowedAliases = @($ModelPolicy.Aliases.Keys)
if ([string]::IsNullOrWhiteSpace([string]$Config.model) -or
    [string]$Config.model -cnotin $allowedAliases) {
    Write-Error "Invalid model alias '$($Config.model)' in .autopilot.json. Allowed aliases: $($allowedAliases -join ', ')"
    exit 1
}
$modelAlias = [string]$Config.model
$binding = $ModelPolicy.Aliases[$modelAlias]
$resolvedModel = if ($binding.ContainsKey('Model')) { [string]$binding.Model } else { [string]$binding.Cli }
if ([string]::IsNullOrWhiteSpace($resolvedModel)) {
    Write-Error "Model alias '$($Config.model)' has no Copilot CLI binding in $ModelAliasesPath"
    exit 1
}
foreach ($field in @('context', 'reasoningEffort')) {
    if (-not $Config.PSObject.Properties[$field]) {
        $Config | Add-Member -NotePropertyName $field -NotePropertyValue $binding[$field]
    }
}
if ($Config.context -cnotin @('default', 'long_context')) {
    Write-Error "Invalid context '$($Config.context)' in .autopilot.json or the admitted alias policy."
    exit 1
}
if ($Config.reasoningEffort -cnotin @('low', 'medium', 'high', 'xhigh', 'max')) {
    Write-Error "Invalid reasoningEffort '$($Config.reasoningEffort)' in .autopilot.json or the admitted alias policy."
    exit 1
}
$Config | Add-Member -NotePropertyName modelAlias -NotePropertyValue $modelAlias -Force
$Config.model = $resolvedModel
$fusionTier = ''
if ($ModelPolicy.Aliases[$modelAlias].ContainsKey('DesiredFusionTier')) {
    $fusionTier = [string]$ModelPolicy.Aliases[$modelAlias].DesiredFusionTier
    if ($fusionTier -cnotin @('standard', 'high')) {
        throw "Invalid DesiredFusionTier '$fusionTier' for '$modelAlias' in admitted model policy."
    }
    $Config.model = 'fusion'
}
$Config | Add-Member -NotePropertyName fusionTier -NotePropertyValue $fusionTier -Force

# --- Validate build/test commands against allowlist ---
$buildPrefixes = @('dotnet build', 'dotnet publish', 'npm run', 'yarn run', 'pnpm run', 'make', 'cargo build', 'gradle ', 'mvn ')
$testPrefixes = @('dotnet test', 'npm test', 'npm run test', 'yarn test', 'pnpm test', 'make test', 'cargo test', 'gradle test', 'mvn test')

$buildAllowed = $false
foreach ($prefix in $buildPrefixes) {
    if ($Config.build.StartsWith($prefix)) { $buildAllowed = $true; break }
}
if (-not $buildAllowed) {
    Write-Error "Build command '$($Config.build)' does not match allowed prefixes: $($buildPrefixes -join ', ')"
    exit 1
}

$testAllowed = $false
foreach ($prefix in $testPrefixes) {
    if ($Config.test.StartsWith($prefix)) { $testAllowed = $true; break }
}
if (-not $testAllowed) {
    Write-Error "Test command '$($Config.test)' does not match allowed prefixes: $($testPrefixes -join ', ')"
    exit 1
}

# --- Determine runtime ---
$effectiveRuntime = if ($Runtime) { $Runtime } else { $Config.runtime }
Write-Host "Runtime: $effectiveRuntime"

$appWorker = $Mode -in @('app-phase', 'app-finalization')
if ($appWorker) {
    if ($effectiveRuntime -notin @('container', 'sandbox') -or $FactoryRepair -or
        -not $Branch -or -not $ExpectedStartCommit -or -not $WorkerBranch -or
        ($Mode -eq 'app-phase' -and -not $PSBoundParameters.ContainsKey('Phase')) -or
        ($Mode -eq 'app-finalization' -and $PSBoundParameters.ContainsKey('Phase'))) {
        throw 'App worker requires isolated runtime, explicit source/head/work branch and exactly one phase or finalization target.'
    }
    & git check-ref-format --branch $WorkerBranch | Out-Null
    if ($LASTEXITCODE -ne 0 -or $WorkerBranch -eq $Branch -or
        $WorkerBranch -notmatch '^[A-Za-z0-9][A-Za-z0-9._/-]*$') {
        throw 'App worker branch must be a valid distinct Git branch.'
    }
    $Config.modelAlias = 'primary-model-high'
    $Config.model = if ($ModelPolicy.ContainsKey('RetainedCliModel')) { [string]$ModelPolicy.RetainedCliModel }
        else { [string]$ModelPolicy.Aliases['primary-model-high'].Cli }
    if ($Config.model -cne 'gpt-6.1-sol') { throw 'App worker requires the exact GPT-6.1 Sol binding.' }
    $Config.fusionTier = ''
    if ($ModelPolicy.Aliases['primary-model-high'].ContainsKey('DesiredFusionTier')) {
        if ($ModelPolicy.Aliases['primary-model-high'].DesiredFusionTier -cne 'high') {
            throw 'App worker requires the admitted Fusion High request.'
        }
        $Config.model = 'fusion'
        $Config.fusionTier = 'high'
    }
    $Config.context = 'default'
    $Config.reasoningEffort = 'high'
}
elseif ($WorkerBranch -or $PSBoundParameters.ContainsKey('Phase')) {
    throw 'Phase and WorkerBranch are app-worker-only parameters.'
}

if ($FactoryRepair -and $effectiveRuntime -ne 'host') {
    Write-Error 'Factory repair mode is supported only by the host runtime.'
    exit 1
}
if ($FactoryRepair -and $Mode -ne 'next-phase') {
    Write-Error "Factory repair mode requires -Mode 'next-phase'."
    exit 1
}
if (-not $FactoryRepair -and $FactoryRepairPhase) {
    Write-Error '-FactoryRepairPhase requires -FactoryRepair.'
    exit 1
}

$factoryRepairInvocation = $null
if ($FactoryRepair) {
    if (-not $FactoryRepairPhase) {
        Write-Error '-FactoryRepair requires an explicit -FactoryRepairPhase.'
        exit 1
    }
}

if ($expectedStartCommitNormalized -and $effectiveRuntime -ne 'container' -and -not $appWorker) {
    Write-Error '-ExpectedStartCommit is supported only by the container runtime.'
    exit 1
}
if ($Run -and $effectiveRuntime -ne 'container') {
    Write-Error '-Run is supported only by the container runtime.'
    exit 1
}

if ($effectiveRuntime -eq 'host' -and $env:AUTOPILOT_DISABLE_HOST -eq 'true') {
    Write-Error "Host runtime disabled via AUTOPILOT_DISABLE_HOST."
    exit 1
}

# --- Podman pre-flight (container mode) ---
if ($effectiveRuntime -eq 'container') {
    Write-Host "Checking Podman engine..."
    if (-not (Get-Command podman -CommandType Application -ErrorAction SilentlyContinue)) {
        Write-Error 'Container mode requires the Podman CLI on PATH.'
        exit 1
    }
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    podman info > $null 2>&1
    $podmanExit = $LASTEXITCODE
    $ErrorActionPreference = $prevEAP
    if ($podmanExit -ne 0) {
        Write-Error "Podman engine not available. Check the Podman connection; on Windows or macOS start your Podman machine."
        exit 1
    }
    Write-Host "Podman OK."
}

# --- Sandbox pre-flight ---
if ($effectiveRuntime -eq 'sandbox') {
    if (-not (Test-Path 'C:\Windows\System32\WindowsSandbox.exe')) {
        Write-Error "Windows Sandbox not available. Enable it: Enable-WindowsOptionalFeature -Online -FeatureName 'Containers-DisposableClientVM'"
        exit 1
    }
    Write-Host "Windows Sandbox OK."
}

# --- Detect partial state ---
$branchName = "feature/$PlanSlug"
if ($effectiveRuntime -eq 'host') {
    $worktreeRoot = Join-Path (Split-Path $RepoRoot -Parent) "$((Split-Path $RepoRoot -Leaf)).worktrees"
    $worktreePath = Join-Path $worktreeRoot $branchName.Replace('/', '-')
    if (Test-Path $worktreePath) {
        Write-Host ""
        Write-Host "NOTICE: Existing worktree detected at $worktreePath"
        Write-Host "This indicates a previous run. Will resume from current state."
        Write-Host ""
    }
}
else {
    # Check if remote branch exists (container/sandbox mode resume)
    $remoteBranch = git ls-remote --heads origin $branchName 2>$null
    if ($remoteBranch) {
        if ($expectedStartCommitNormalized) {
            Write-Error "Remote work branch '$branchName' already exists; a fresh expected-start launch will not resume it."
            exit 1
        }
        Write-Host ""
        Write-Host "NOTICE: Remote branch '$branchName' already exists."
        Write-Host "Container will resume from that branch state."
        Write-Host ""
    }
}

# --- Sweep stale env files ---
if ($appWorker) {
    Write-Host "Retaining existing session directories for app workers."
}
else {
    Write-Host "Sweeping stale env files..."
    $envSessionDir = Join-Path $env:LOCALAPPDATA 'autopilot-sessions'
    if (Test-Path $envSessionDir) {
        $staleThreshold = (Get-Date).AddHours(-24)
        Get-ChildItem $envSessionDir -Directory | Where-Object { $_.LastWriteTime -lt $staleThreshold } | ForEach-Object {
            Write-Host "  Removing stale session: $($_.Name)"
            Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# --- Get credentials ---
Write-Host "Fetching credentials..."
$credTarget = switch ($Config.copilotAuth) {
    'pat' { 'copilot-autopilot' }
    'oauth' { 'copilot-cli' }
}
$Token = & (Join-Path $ScriptDir 'get-credential.ps1') -Target $credTarget
if (-not $Token) {
    Write-Error "Failed to retrieve token for target '$credTarget'."
    exit 1
}

$AdoToken = $null
if ($Config.gitProvider -eq 'ado') {
    $AdoToken = & (Join-Path $ScriptDir 'get-credential.ps1') -Target 'ado'
    if (-not $AdoToken) {
        Write-Error "Failed to retrieve ADO token."
        exit 1
    }
}

# --- Validate authentication ---
Write-Host "Validating authentication..."
& (Join-Path $ScriptDir 'validate-auth.ps1') -Config $Config -Token $Token
if ($LASTEXITCODE -ne 0) {
    Write-Error "Authentication validation failed. Run validate-auth.ps1 manually for details."
    exit 1
}
Write-Host "Auth OK."

if ($FactoryRepair) {
    $factoryRuntime = Join-Path $NativeSource.Root 'plugins/factory-loop/skills/factory-loop/scripts/FactoryLoop.Runtime.psm1'
    if (-not (Test-Path -LiteralPath $factoryRuntime -PathType Leaf)) {
        Write-Error "Native factory-loop runtime is missing: $factoryRuntime"
        exit 1
    }
    try {
        Import-Module -Name $factoryRuntime -Force -DisableNameChecking
        $factoryRepairInvocation = Start-FactoryLoopRepairInvocation `
            -RepoRoot $RepoRoot -PlanReference $initialBaseline.PlanId
    }
    catch {
        Write-Error "Factory repair admission failed: $_"
        exit 1
    }
}

# --- Dispatch ---
Write-Host ""
Write-Host "=== Launching $effectiveRuntime mode ==="
Write-Host "Plan: $PlanSlug"
Write-Host "Mode: $Mode"
Write-Host ""

$dispatchParams = @{
    PlanSlug = $PlanSlug
    Mode = $Mode
    Config = $Config
    NativeSource = $NativeSource
    Token = $Token
    Branch = "feature/$PlanSlug"
    StartBranch = if ($Branch) { $Branch } else { git branch --show-current }
}
if ($factoryRepairInvocation) {
    $dispatchParams.Branch = [string]$factoryRepairInvocation.branch
    $dispatchParams.FactoryRepair = $true
    $dispatchParams.FactoryRepairPhase = $FactoryRepairPhase
    $dispatchParams.FactoryRepairIncidentId = [string]$factoryRepairInvocation.incidentId
    $dispatchParams.FactoryRepairBuildLineageId = [string]$factoryRepairInvocation.buildLineageId
    $dispatchParams.FactoryRepairAttempt = [int]$factoryRepairInvocation.attempt
    $dispatchParams.FactoryRepairSourceSha = [string]$factoryRepairInvocation.sourceSha
}
if ($expectedStartCommitNormalized) {
    $dispatchParams.ExpectedStartCommit = $expectedStartCommitNormalized
}
if ($appWorker) {
    $dispatchParams.Branch = $WorkerBranch
    if ($Mode -eq 'app-phase') { $dispatchParams.Phase = $Phase }
}
if ($ExpectedPullRequestBase) {
    if ($effectiveRuntime -ne 'container') {
        Write-Error "ExpectedPullRequestBase is supported only by the container runtime."
        exit 1
    }
    $dispatchParams.ExpectedPullRequestBase = $ExpectedPullRequestBase
}
if ($Run) {
    $dispatchParams.Run = $Run
}
# Host mode runs locally and authenticates to git via ambient credentials, so it
# does not accept -AdoToken; only forward the token to container/sandbox runtimes.
if ($AdoToken -and $effectiveRuntime -ne 'host') { $dispatchParams.AdoToken = $AdoToken }

# --- Offline package bundling (container/sandbox only) ---
. (Join-Path $ScriptDir 'autopilot-dispatch.ps1')
$offline = Resolve-OfflinePackagesConfig -Config $Config
$offlineActive = $false
if ($offline.Enabled) {
    if ($effectiveRuntime -eq 'host') {
        Write-Warning "offlinePackages is enabled but runtime is 'host'; offline bundling applies only to container/sandbox. Ignoring."
    }
    else {
        $offlineActive = $true
        Write-Host "Offline package bundling enabled (maxRebundles=$($offline.MaxRebundles))."
    }
}

$orchestratorScript = switch ($effectiveRuntime) {
    'host' { 'launch-host.ps1' }
    'container' { 'launch-container.ps1' }
    'sandbox' { 'launch-sandbox.ps1' }
}
$WorkBranch = if ($appWorker) { $WorkerBranch } else { "feature/$PlanSlug" }
$offlineEcosystems = $offline.Ecosystems

$Launch = {
    param([string]$FeedPath, [int]$Attempt)
    $p = $dispatchParams.Clone()
    if ($FeedPath) { $p.FeedPath = $FeedPath }
    $attemptParameters = Get-AutopilotContainerAttemptParameters `
        -ExpectedStartCommit $expectedStartCommitNormalized -Attempt $Attempt
    if ($attemptParameters.TrustedInternalRetry) {
        $p.TrustedInternalRetry = $true
    }
    # Orchestrators report via Write-Host and signal via exit code; discard the
    # success stream so the dispatch loop receives only the integer exit code.
    & (Join-Path $ScriptDir $orchestratorScript) @p | Out-Null
    return $LASTEXITCODE
}
$PrepareFeed = {
    $prepArgs = @{ RepoRoot = $RepoRoot }
    if ($offlineEcosystems -and $offlineEcosystems.Count -gt 0) { $prepArgs.Ecosystems = $offlineEcosystems }
    $feed = & (Join-Path $ScriptDir 'prepare-packages.ps1') @prepArgs
    return ($feed | Select-Object -Last 1)
}
$Rebundle = {
    # Re-prep MUST regenerate + commit + push the lockfile before the relaunch
    # clones, so the resumed runtime gets a consistent manifest + lock pair.
    $prepArgs = @{ RepoRoot = $RepoRoot; Branch = $WorkBranch }
    if ($offlineEcosystems -and $offlineEcosystems.Count -gt 0) { $prepArgs.Ecosystems = $offlineEcosystems }
    $feed = & (Join-Path $ScriptDir 'prepare-packages.ps1') @prepArgs
    return ($feed | Select-Object -Last 1)
}

$exitCode = Invoke-AutopilotDispatch -Launch $Launch -PrepareFeed $PrepareFeed -Rebundle $Rebundle -MaxRebundles $offline.MaxRebundles -Offline:$offlineActive

Write-Host ""
Write-Host "=== Autopilot finished with exit code: $exitCode ==="
exit $exitCode
}
finally {
    Remove-Item -LiteralPath $NativeSource.Root -Recurse -Force
}
