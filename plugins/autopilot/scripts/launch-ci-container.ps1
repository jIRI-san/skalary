#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][object]$NativeSource,
    [Parameter(Mandatory)][object]$Declaration,
    [Parameter(Mandatory)][object]$Capabilities,
    [Parameter(Mandatory)][string]$Token,
    [string]$FeedPath,
    [string]$ResumeContainer
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ciScripts = Join-Path $NativeSource.Root 'plugins/continue-implementation/skills/ci/scripts'
Import-Module (Join-Path $ciScripts 'CiContainer.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ciScripts 'DirectWorkflow.psm1') -Force -DisableNameChecking
try {
    Assert-CiContainerCapabilities -Capabilities $Capabilities -Token $Token -Identity $Declaration.Identity
}
catch {
    Write-Error "Whole-container capability admission failed: $($_.Exception.Message)" -ErrorAction Continue
    exit 42
}
$set = $Declaration.RevisionSet
$owner = @($set.Repositories | Where-Object Id -CEQ $set.Owner)[0]
$baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $set.PlanId
if ($baseline.BaselineCommit -cne $set.CriteriaCommit -or $baseline.Marker -cne $set.Marker -or
    $Declaration.Identity.NativeRevision -cne $NativeSource.Revision -or
    ($Declaration.Identity.NativeCompanions -join ',') -cne ($NativeSource.Companions -join ',') -or
    $Declaration.RunId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
    [string]::IsNullOrWhiteSpace($Declaration.ImageNativeSourceRoot)) {
    Write-Error 'Whole-container admission changed criteria or native identity.' -ErrorAction Continue
    exit 42
}
foreach ($repo in $set.Repositories) {
    if ($repo.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or
        (& git -C $repo.Root rev-parse HEAD) -cne $repo.Base -or
        (& git -C $repo.Root symbolic-ref --short HEAD) -cne $repo.Branch -or
        (& git -C $repo.Root status --porcelain --untracked-files=all)) {
        Write-Error 'Whole-container dispatch/resume requires exact clean declared bases and branches.' -ErrorAction Continue
        exit 42
    }
}

function Invoke-CiDocker([string[]]$Argument) {
    $output = @(& docker @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Whole-container transport failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}
$image = $Declaration.Identity.DockerImageId
if ($image -cnotmatch '^sha256:[0-9a-f]{64}$' -or
    (Invoke-CiDocker @('image', 'inspect', '--format', '{{.Id}}', $image)) -cne $image) {
    Write-Error 'Exact qualified container image is unavailable; no rebuild or runtime fallback.' -ErrorAction Continue
    exit 42
}
$attempt = [guid]::NewGuid().ToString('D')
$container = if ($ResumeContainer) { $ResumeContainer } else { "skalary-ci-$attempt" }
$staging = Join-Path ([IO.Path]::GetTempPath()) "skalary-ci-$attempt"
[void](New-Item -ItemType Directory -Path $staging)
$envFile = $null
$oldGlobalConfig = $env:GIT_CONFIG_GLOBAL
$oldNoSystem = $env:GIT_CONFIG_NOSYSTEM
$oldConfigCount = $env:GIT_CONFIG_COUNT
$oldConfigParameters = $env:GIT_CONFIG_PARAMETERS
try {
    if ($ResumeContainer) {
        $inspection = Invoke-CiDocker @('inspect', $container) | ConvertFrom-Json
        if ($inspection.Image -cne $image -or $inspection.State.Running -or
            $inspection.Config.Labels.'skalary.ci.run' -cne $Declaration.RunId -or
            $inspection.Config.Labels.'skalary.ci.declaration' -cne
                (ConvertTo-Json $Declaration -Depth 40 -Compress) -or
            $inspection.Config.Labels.'skalary.ci.credential' -cne $Capabilities.TokenSha256 -or
            $inspection.State.ExitCode -notin @(42, 43, 143)) {
            Write-Error 'Retained container identity or resumable outcome changed; preserve it without relaunch.' -ErrorAction Continue
            exit 42
        }
        $attempt = $inspection.Config.Labels.'skalary.ci.attempt'
        # Resume the existing process environment and Copilot session; never clone accepted work again.
        & docker start --attach $container
        $exitCode = $LASTEXITCODE
    }
    else {
        $inputDir = Join-Path $staging 'input'
        [void](New-Item -ItemType Directory -Path $inputDir)
        foreach ($repo in $set.Repositories) {
            & git -C $repo.Root bundle create (Join-Path $inputDir "$($repo.Id).bundle") --all
            if ($LASTEXITCODE -ne 0) { throw 'Unable to preserve declared Git source for container.' }
        }
        $input = [pscustomobject]@{ Declaration = $Declaration; AttemptId = $attempt
            NativePublisher = $NativeSource.Publisher; MaterializedSourceRoot = $Declaration.ImageNativeSourceRoot }
        $input | ConvertTo-Json -Depth 40 | Set-Content (Join-Path $inputDir 'run.json') -Encoding utf8NoBOM
        $envFile = & (Join-Path $PSScriptRoot 'prepare-env-file.ps1') -Token $Token `
            -Config ([pscustomobject]@{}) -WholeContainer
        $args = @('create', '--name', $container, '--env-file', $envFile,
            '--label', "skalary.ci.run=$($Declaration.RunId)",
            '--label', "skalary.ci.attempt=$attempt",
            '--label', "skalary.ci.credential=$($Capabilities.TokenSha256)",
            '--label', "skalary.ci.declaration=$(ConvertTo-Json $Declaration -Depth 40 -Compress)",
            '--cap-drop=ALL', '--security-opt=no-new-privileges',
            '--mount', "type=bind,src=$inputDir,dst=/input,readonly")
        if ($FeedPath) {
            $feed = (Resolve-Path -LiteralPath $FeedPath).Path
            $args += @('--mount', "type=bind,src=$feed,dst=/feed,readonly")
        }
        $args += @($image, 'bash', '/opt/skalary/plugins/autopilot/scripts/ci-container-entrypoint.sh')
        Invoke-CiDocker $args | Out-Null
        & docker start --attach $container
        $exitCode = $LASTEXITCODE
    }
    if ($exitCode -ne 0) {
        Write-Host "Run stopped with $exitCode. Retained container: $container. Input/recovery: $staging"
        exit $exitCode
    }
    # Only this blocking, observed invocation may consume the live completion transport.
    Invoke-CiDocker @('cp', "${container}:/tmp/ci-result.json", (Join-Path $staging 'result.json')) | Out-Null
    $result = Get-Content (Join-Path $staging 'result.json') -Raw | ConvertFrom-Json
    $env:GIT_CONFIG_GLOBAL = if ($IsWindows) { 'NUL' } else { '/dev/null' }
    $env:GIT_CONFIG_NOSYSTEM = '1'
    $env:GIT_CONFIG_COUNT = '0'
    $env:GIT_CONFIG_PARAMETERS = $null
    $roots = @{}
    foreach ($repo in $set.Repositories) {
        $bundle = Join-Path $staging "$($repo.Id)-result.bundle"
        Invoke-CiDocker @('cp', "${container}:/tmp/ci-return/$($repo.Id).bundle", $bundle) | Out-Null
        $root = Join-Path $staging $repo.Id
        # Git plumbing only: disable hooks, submodules and external filters. Never execute consumer checks.
        & git -c core.hooksPath=NUL clone --quiet --no-checkout $bundle $root
        if ($LASTEXITCODE -ne 0) { throw 'Container result bundle cannot be inspected.' }
        $head = @($result.Results | Where-Object Repo -CEQ $repo.Id)[0].Commit
        if ($head -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Invalid returned source identity.' }
        & git -C $root -c core.hooksPath=NUL checkout --quiet -B $repo.Branch $head
        if ($LASTEXITCODE -ne 0) { throw 'Container returned source cannot be checked out.' }
        $roots[$repo.Id] = $root
    }
    $accepted = Test-CiContainerResult -Declaration $Declaration -Result $result -AttemptId $attempt `
        -ReturnedRoot $roots -ExitCode $exitCode
    Write-Host "Verified whole-container result. Retained container: $container. Returned roots: $staging"
    $accepted
}
finally {
    $env:GIT_CONFIG_GLOBAL = $oldGlobalConfig
    $env:GIT_CONFIG_NOSYSTEM = $oldNoSystem
    $env:GIT_CONFIG_COUNT = $oldConfigCount
    $env:GIT_CONFIG_PARAMETERS = $oldConfigParameters
    if ($envFile -and (Test-Path -LiteralPath $envFile)) {
        Remove-Item -LiteralPath $envFile -Force
        Remove-Item -LiteralPath (Split-Path $envFile -Parent) -Force
    }
}
