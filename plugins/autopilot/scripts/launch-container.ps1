<#
.SYNOPSIS
    Container-mode orchestrator for autonomous plan execution.
.DESCRIPTION
    Builds the Podman image, runs the blocking container process, and extracts
    transcripts on completion.
.PARAMETER PlanSlug
    The plan folder name (e.g. '002-persistent-storage-for-job-data').
.PARAMETER Mode
    Execution scope: 'whole-plan' or 'next-phase'.
.PARAMETER Config
    Parsed .autopilot.json object.
.PARAMETER Token
    GitHub token for Copilot CLI.
.PARAMETER AdoToken
    Optional ADO access token.
.PARAMETER StartBranch
    Validated branch from which a new target branch is created.
#>
param(
    [Parameter(Mandatory)]
    [string]$PlanSlug,

    [Parameter(Mandatory)]
    [ValidateSet('whole-plan', 'next-phase', 'app-phase', 'app-finalization', 'ci-plan')]
    [string]$Mode,

    [ValidateRange(0, 999)]
    [int]$Phase,

    [Parameter(Mandatory)]
    [PSCustomObject]$Config,

    [Parameter(Mandatory)][PSCustomObject]$NativeSource,

    [Parameter(Mandatory)]
    [string]$Token,

    [string]$AdoToken,

    [string]$Branch = "feature/$PlanSlug",

    [string]$StartBranch = (git branch --show-current),

    [string]$ExpectedStartCommit,

    [string]$ExpectedPullRequestBase,

    [string]$Run,

    [object]$ContainerDeclaration,
    [object]$ContainerCapabilities,
    [object]$ContainerCurrentIdentity,
    [string]$ContainerAwarenessResponse,
    [string]$ResumeContainer,
    [object]$ResumeDecision,

    [switch]$TrustedInternalRetry,

    # When set, mount this host package-feed read-only at /feed and run the
    # container fully offline (see prepare-packages.ps1).
    [string]$FeedPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'autopilot-dispatch.ps1')

if ($Mode -ceq 'ci-plan') {
    & (Join-Path $PSScriptRoot 'launch-ci-container.ps1') -NativeSource $NativeSource `
        -Declaration $ContainerDeclaration -Capabilities $ContainerCapabilities -Token $Token `
        -CurrentIdentity $ContainerCurrentIdentity -AwarenessResponse $ContainerAwarenessResponse -FeedPath $FeedPath `
        -ResumeContainer $ResumeContainer -ResumeDecision $ResumeDecision
    exit $LASTEXITCODE
}

$RepoRoot = git rev-parse --show-toplevel
if ($Mode -in @('app-phase', 'app-finalization')) {
    $policy = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot '../skills/autopilot/assets/model-aliases.psd1')
    $retainedModel = [string]$policy['RetainedCliModel']
    $fusionTier = if ($Config.PSObject.Properties.Name -contains 'fusionTier') { [string]$Config.fusionTier } else { '' }
    $admittedModel = ($Config.model -ceq 'fusion' -and $fusionTier -ceq 'high') -or
        ($retainedModel -cmatch '^gpt-6\.[12]-sol$' -and $Config.model -ceq $retainedModel -and -not $fusionTier)
    if (-not $ExpectedStartCommit -or -not $admittedModel -or
        $Config.context -cne 'default' -or $Config.reasoningEffort -cne 'high' -or
        ($Mode -eq 'app-phase' -and -not $PSBoundParameters.ContainsKey('Phase')) -or
        ($Mode -eq 'app-finalization' -and $PSBoundParameters.ContainsKey('Phase'))) {
        throw 'App container worker requires explicit source and Fusion High (or retained Sol) high/default target.'
    }
}
$ImageName = ("autopilot-$(Split-Path $RepoRoot -Leaf)".ToLowerInvariant() -replace '[^a-z0-9]+', '-').TrimEnd('-')
$ContainerName = Get-AutopilotContainerName -Run $Run
if ($Mode -in @('app-phase', 'app-finalization')) {
    $ContainerName += '-' + [guid]::NewGuid().ToString('N')
}
$PlanFolder = Join-Path $RepoRoot "docs/implementation-plans/$PlanSlug"
$TranscriptsDir = Join-Path $PlanFolder 'transcripts'
$planContent = Get-Content -LiteralPath (Join-Path $PlanFolder 'plan.md') -Raw
$phaseNumbers = @(
    [regex]::Matches($planContent, '## Phase (\d+)') |
        ForEach-Object { [int]$_.Groups[1].Value }
)
$UsageStagingDir = Join-Path ([System.IO.Path]::GetTempPath()) (
    "autopilot-usage-$([guid]::NewGuid().ToString('N'))"
)
[void](New-Item -ItemType Directory -Path $UsageStagingDir)
if ($Mode -in @('app-phase', 'app-finalization')) {
    $TranscriptsDir = Join-Path $UsageStagingDir 'transcripts'
}
$EnvFilePath = $null
# Default to failure so any early throw or unread exit code surfaces as non-zero.
$exitCode = 1

try {
    # --- Build image ---
    Write-Host "Building Podman image: $ImageName"
    $bundleRoot = Join-Path $NativeSource.Root 'plugins/autopilot'
    $dockerfilePath = Join-Path $bundleRoot 'devcontainer/Dockerfile'

    # Handle dockerfileExtensions - generate extended Dockerfile if needed
    $buildContext = $NativeSource.Root
    $actualDockerfile = $dockerfilePath

    if ($Config.PSObject.Properties.Name -contains 'dockerfileExtensions' -and $Config.dockerfileExtensions -and $Config.dockerfileExtensions.Count -gt 0) {
        Write-Host "Appending dockerfileExtensions to Dockerfile..."
        $tempDockerfile = Join-Path $env:TEMP "autopilot-Dockerfile-extended"
        $baseContent = Get-Content $dockerfilePath -Raw
        $extensions = ($Config.dockerfileExtensions | ForEach-Object { "RUN $_" }) -join "`n"
        # Insert extensions before the USER directive
        $extendedContent = $baseContent -replace '(# Non-root user)', "$extensions`n`n`$1"
        Set-Content -Path $tempDockerfile -Value $extendedContent -Encoding UTF8
        $actualDockerfile = $tempDockerfile
    }

    # Resolve the latest published Copilot CLI version so each build picks up new
    # releases automatically. Passed as a build-arg; Podman only busts the npm
    # install layer when the version actually changes. Falls back to the
    # Dockerfile's pinned default if the npm registry is unreachable.
    # npm writes notices to stderr, which would abort under $ErrorActionPreference
    # 'Stop'; run the probe with a local 'Continue' preference and stderr muted.
    $buildArgs = @()
    $latestCli = $null
    try {
        $latestCli = & {
            $ErrorActionPreference = 'Continue'
            npm view '@github/copilot' version 2>$null
        }
    }
    catch {
        $latestCli = $null
    }
    if ($LASTEXITCODE -eq 0 -and $latestCli) {
        $latestCli = ($latestCli | Select-Object -Last 1).Trim()
        Write-Host "Latest Copilot CLI version: $latestCli"
        $buildArgs += @('--build-arg', "COPILOT_CLI_VERSION=$latestCli")
    }
    else {
        Write-Warning "Could not resolve latest Copilot CLI version from npm; using Dockerfile default."
    }

    # Buildah honors the Dockerfile's Bash SHELL instruction in Docker image format, not OCI.
    podman build --format=docker --http-proxy=false --layers @buildArgs -t $ImageName -f $actualDockerfile $buildContext
    if ($LASTEXITCODE -ne 0) { throw "Podman build failed." }

    # --- Prepare env file ---
    Write-Host "Preparing environment file..."
    $envParams = @{ Config = $Config; Token = $Token; AdoToken = $AdoToken; Branch = $StartBranch }
    if ($ExpectedStartCommit) {
        $envParams.ExpectedStartCommit = $ExpectedStartCommit
    }
    if ($ExpectedPullRequestBase) {
        $envParams.ExpectedPullRequestBase = $ExpectedPullRequestBase
    }
    if ($TrustedInternalRetry) {
        $envParams.TrustedInternalRetry = $true
    }
    if ($FeedPath) { $envParams.Offline = $true }
    $EnvFilePath = & (Join-Path $PSScriptRoot 'prepare-env-file.ps1') @envParams

    # --- Run container ---
    Write-Host "Starting container: $ContainerName"
    $podmanArgs = @(
        'run', '--pull=never', '--http-proxy=false', '-t'
        '--name', $ContainerName
        '--env-file', $EnvFilePath
    )
    if ($Mode -in @('app-phase', 'app-finalization')) {
        $podmanArgs += @('-e', "AUTOPILOT_WORK_BRANCH=$Branch", '-e', 'APP_CI_WORKER=true')
        if ($Mode -eq 'app-phase') { $podmanArgs += @('-e', "APP_CI_PHASE=$Phase") }
    }
    if ($FeedPath) {
        # Read-only mount: the entrypoint copies /feed to a writable cache, so the
        # mounted feed itself is never mutated by the disposable runtime.
        $podmanArgs += @('-v', "${FeedPath}:/feed:ro")
    }
    $podmanArgs += @(
        $ImageName
        '/usr/local/bin/container-entrypoint.sh', $PlanSlug, $Mode
    )

    # The container call is the synchronous host/operator interruption boundary.
    & podman @podmanArgs
    $exitCode = $LASTEXITCODE
    Write-Host "Container exited with code: $exitCode"

    # --- Extract transcripts ---
    if (-not (Test-Path $TranscriptsDir)) {
        New-Item -ItemType Directory -Path $TranscriptsDir -Force | Out-Null
    }

    Write-Host "Extracting transcripts..."
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    # Copy all transcript files (ignore errors for missing files)
    foreach ($i in $phaseNumbers) {
        podman cp "${ContainerName}:/work/session-transcript-phase${i}.md" $TranscriptsDir 2>$null
        podman cp "${ContainerName}:/work/session-transcript-phase${i}-completion.md" $TranscriptsDir 2>$null
    }
    podman cp "${ContainerName}:/work/session-transcript-completion.md" $TranscriptsDir 2>$null
    if ($Mode -in @('app-phase', 'app-finalization')) {
        podman cp "${ContainerName}:/tmp/autopilot-transcripts/." $TranscriptsDir 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "App transcripts unavailable; retaining '$ContainerName' for inspection."
        }
    }
    $ErrorActionPreference = $prevEAP

    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    podman cp "${ContainerName}:/tmp/autopilot-usage/." $UsageStagingDir 2>$null
    $usageCopyExit = $LASTEXITCODE
    $ErrorActionPreference = $prevEAP
    if ($usageCopyExit -ne 0) {
        if ($exitCode -eq 0) {
            throw "Container completed but AI-credit usage extraction failed; retaining '$ContainerName'."
        }
        Write-Warning "AI-credit usage extraction failed after container exit $exitCode; retaining '$ContainerName'."
    }

    # --- Cleanup container ---
    $preservationMarker = Join-Path ([System.IO.Path]::GetTempPath()) (
        'autopilot-preservation-' + [guid]::NewGuid().ToString('N')
    )
    $ErrorActionPreference = 'Continue'
    podman cp "${ContainerName}:/tmp/autopilot-preservation-failed" $preservationMarker 2>$null
    $preservationFailed = Test-Path -LiteralPath $preservationMarker -PathType Leaf
    Remove-Item -LiteralPath $preservationMarker -Force -ErrorAction SilentlyContinue
    if ($preservationFailed -or $usageCopyExit -ne 0 -or $Mode -in @('app-phase', 'app-finalization')) {
        Write-Warning "Retaining container '$ContainerName' for recovery or app-local acceptance."
    }
    else {
        Write-Host "Removing container: $ContainerName"
        podman rm $ContainerName 2>$null
    }
    $ErrorActionPreference = $prevEAP

    if ($Mode -in @('app-phase', 'app-finalization')) {
        if ($exitCode -eq 0 -and
            @(Get-ChildItem -LiteralPath $UsageStagingDir -Filter 'session-usage-*.json').Count -eq 0) {
            throw "App worker completed without usage output; retaining '$ContainerName'."
        }
        Write-Host "App usage sidecars: $UsageStagingDir (import after checking out the verified worker head)."
    }
    else { try {
        foreach ($usageFile in @(Get-ChildItem -LiteralPath $UsageStagingDir -Filter 'session-usage-*.json')) {
            $target = $usageFile.BaseName.Substring('session-usage-'.Length)
            $ledger = & (Join-Path $PSScriptRoot 'Record-AiCreditUsage.ps1') `
                -PlanFolder $PlanFolder `
                -UsagePath $usageFile.FullName `
                -Target $target `
                -Runtime container `
                -ModelAlias $Config.modelAlias `
                -ContextTier $Config.context
            Remove-Item -LiteralPath $usageFile.FullName -Force
            Write-Host "AI credits recorded: $($ledger.totalAiCredits) plan total."
        }
    }
    catch {
        if ($exitCode -eq 0) {
            throw "AI-credit recording failed; usage sidecars retained at '$UsageStagingDir': $_"
        }
        Write-Warning "AI-credit recording failed after container exit ${exitCode}: $_"
        Write-Warning "Usage sidecars retained at: $UsageStagingDir"
    } }

    Write-Host ""
    Write-Host "=== Container-mode execution complete ==="
    Write-Host "Exit code: $exitCode"
    Write-Host "Transcripts: $TranscriptsDir"

    if ($exitCode -ne 0) {
        Write-Warning "Container execution ended with non-zero exit code."
    }
}
finally {
    # Always clean up env file (contains tokens)
    if ($EnvFilePath -and (Test-Path $EnvFilePath)) {
        $envDir = Split-Path $EnvFilePath -Parent
        Remove-Item $EnvFilePath -Force -ErrorAction SilentlyContinue
        Remove-Item $envDir -Force -ErrorAction SilentlyContinue
        Write-Host "Env file cleaned up."
    }
    if ((Test-Path -LiteralPath $UsageStagingDir -PathType Container) -and
        @(Get-ChildItem -LiteralPath $UsageStagingDir -Force).Count -eq 0) {
        Remove-Item -LiteralPath $UsageStagingDir -Force
    }
}

# Propagate the container exit code to the caller (launch.ps1).
exit $exitCode
