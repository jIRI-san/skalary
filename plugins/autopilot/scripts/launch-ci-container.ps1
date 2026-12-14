#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][object]$NativeSource,
    [Parameter(Mandatory)][object]$Declaration,
    [Parameter(Mandatory)][object]$Capabilities,
    [Parameter(Mandatory)][string]$Token,
    [object]$CurrentIdentity,
    [string]$AwarenessResponse,
    [object]$PilotGrant,
    [string]$FeedPath,
    [string]$ResumeContainer,
    [object]$ResumeDecision
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not $ResumeContainer -and $AwarenessResponse -cne 'Acknowledge and proceed (Recommended)') {
    Write-Error 'Whole-container environment awareness needs explicit acknowledgment; no version match or update is required.' -ErrorAction Continue
    exit 42
}
$ciScripts = Join-Path $NativeSource.Root 'plugins/continue-implementation/skills/ci/scripts'
Import-Module (Join-Path $ciScripts 'CiContainer.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ciScripts 'CoordinationJournal.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ciScripts 'DirectWorkflow.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ciScripts 'SecretGuard.psm1') -Force -DisableNameChecking
try {
    Assert-CiContainerCapabilities -Capabilities $Capabilities -Token $Token -Identity $Declaration.Identity `
        -Declaration $Declaration -PilotGrant $PilotGrant
}
catch {
    Write-Error "Whole-container capability admission failed: $($_.Exception.Message)" -ErrorAction Continue
    exit 42
}
$set = $Declaration.RevisionSet
$owner = @($set.Repositories | Where-Object Id -CEQ $set.Owner)[0]
if ($Declaration.PSObject.Properties.Name -notcontains 'JournalFinalization' -or
    $Declaration.JournalFinalization -isnot [bool] -or -not $Declaration.JournalFinalization) {
    Write-Error 'Whole-container CI requires reviewed-source journal finalization.' -ErrorAction Continue
    exit 42
}
$approvalCommit = if ($null -ne $ResumeDecision -and
    $ResumeDecision.PSObject.Properties.Name -contains 'ApprovalCommit') { [string]$ResumeDecision.ApprovalCommit } else { '' }
if (-not $ResumeContainer -and ($null -ne $ResumeDecision -or $approvalCommit)) {
    throw 'Operator responses belong only to an explicitly retained stopped container.'
}
try {
    $approval = Get-CiContainerHostApproval $set -Commit $approvalCommit
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $set.PlanId
}
catch {
    Write-Error "Whole-container criteria/approval admission failed: $($_.Exception.Message)" -ErrorAction Continue
    exit 42
}
if ($baseline.BaselineCommit -cne $set.CriteriaCommit -or $baseline.Marker -cne $set.Marker -or
    ($Declaration.Identity.NativeCompanions -join ',') -cne ($NativeSource.Companions -join ',') -or
    $Declaration.RunId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
    [string]::IsNullOrWhiteSpace($Declaration.ImageNativeSourceRoot)) {
    Write-Error 'Whole-container admission changed criteria or native identity.' -ErrorAction Continue
    exit 42
}
if ($Declaration.Identity.NativeRevision -cne $NativeSource.Revision) {
    Write-Warning 'Current native revision differs; the original container declaration remains authoritative.'
}
if ($null -ne $CurrentIdentity) {
    Compare-CiRuntimeIdentity -Original $Declaration.Identity -Current $CurrentIdentity
    if ($CurrentIdentity.DockerImageId -cne $Declaration.Identity.DockerImageId) {
        Write-Warning 'Current image selection differs; only the original declared image or retained container will run.'
    }
}
$hostAutoCrlf = @{}
foreach ($repo in $set.Repositories) {
    $expectedHost = if ($repo.Id -ceq $set.Owner -and $approvalCommit) { $approvalCommit } else { $repo.Base }
    if ($repo.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or
        (& git -C $repo.Root rev-parse HEAD) -cne $expectedHost -or
        (& git -C $repo.Root symbolic-ref --short HEAD) -cne $repo.Branch -or
        (& git -c core.fsmonitor=false -C $repo.Root status --porcelain --untracked-files=all)) {
        Write-Error 'Whole-container dispatch/resume requires exact clean declared bases and branches.' -ErrorAction Continue
        exit 42
    }
    # Keep only Git's built-in text normalization for this existing checkout. The
    # returned bundle is inspected without host system/global config or filters.
    $autoCrlf = & git -C $repo.Root config --type=bool-or-str --default=false --get core.autocrlf
    if ($LASTEXITCODE -ne 0 -or $autoCrlf -notin @('true', 'false', 'input')) {
        throw "Cannot determine host checkout line-ending policy for '$($repo.Id)'."
    }
    $hostAutoCrlf[$repo.Id] = $autoCrlf.ToLowerInvariant()
}

function Invoke-CiPodman([string[]]$Argument) {
    $output = @(& podman @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Whole-container transport failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}
function Copy-CiRecovery([string]$Name, [string]$Directory, [string]$Attempt, [int]$Code) {
    [void](New-Item -ItemType Directory -Path $Directory -Force)
    Invoke-CiPodman @('cp', "${Name}:/tmp/ci-return/.", $Directory) | Out-Null
    Read-CiContainerRecovery -Declaration $Declaration -AttemptId $Attempt -Directory $Directory -ExitCode $Code
}
$image = $Declaration.Identity.DockerImageId
if ($image -cnotmatch '^sha256:[0-9a-f]{64}$') {
    Write-Error 'Expected a full sha256 container image ID.' -ErrorAction Continue
    exit 42
}
if (-not $ResumeContainer) {
    try { $observedImage = Invoke-CiPodman @('image', 'inspect', '--format', '{{.Id}}', $image) }
    catch {
        Write-Error "Unable to inspect the declared image on this Podman connection: $_" -ErrorAction Continue
        exit 42
    }
    if ($observedImage -cne $image.Substring(7)) {
        Write-Error 'Declared container image is unavailable; no rebuild or runtime fallback.' -ErrorAction Continue
        exit 42
    }
}
$attempt = [guid]::NewGuid().ToString('D')
$pilotContainer = if ($null -ne $PilotGrant) { "skalary-ci-qz-$($Declaration.RunId)" } else { '' }
if ($pilotContainer -and $ResumeContainer -and $ResumeContainer -cne $pilotContainer) {
    Write-Error 'QZ pilot resume must name the original run-owned container; no alternate owner.' -ErrorAction Continue
    exit 42
}
$container = if ($ResumeContainer) { $ResumeContainer } elseif ($pilotContainer) { $pilotContainer } else { "skalary-ci-$attempt" }
$staging = Join-Path ([IO.Path]::GetTempPath()) "skalary-ci-$attempt"
$envFile = $null
$oldGlobalConfig = $env:GIT_CONFIG_GLOBAL
$oldNoSystem = $env:GIT_CONFIG_NOSYSTEM
$oldConfigCount = $env:GIT_CONFIG_COUNT
$oldConfigParameters = $env:GIT_CONFIG_PARAMETERS
try {
    if ($ResumeContainer) {
        try { $inspection = Invoke-CiPodman @('inspect', $container) | ConvertFrom-Json }
        catch {
            Write-Error "Retained container unavailable; previous host recovery is not acceptance. No replacement was created. $($_.Exception.Message)" -ErrorAction Continue
            exit 42
        }
        $requiredLabels = @('skalary.ci.run', 'skalary.ci.attempt', 'skalary.ci.declaration',
            'skalary.ci.credential', 'skalary.ci.capabilities', 'skalary.ci.pilot')
        if (@($requiredLabels | Where-Object { $_ -cnotin $inspection.Config.Labels.PSObject.Properties.Name }).Count -or
            $inspection.Image -cne $image.Substring(7) -or $inspection.State.Running -or
            $inspection.Config.Labels.'skalary.ci.run' -cne $Declaration.RunId -or
            $inspection.Config.Labels.'skalary.ci.declaration' -cne
                (ConvertTo-Json $Declaration -Depth 40 -Compress) -or
            $inspection.Config.Labels.'skalary.ci.credential' -cne $Capabilities.TokenSha256 -or
            $inspection.Config.Labels.'skalary.ci.capabilities' -cne
                (ConvertTo-Json $Capabilities -Depth 20 -Compress) -or
            $inspection.Config.Labels.'skalary.ci.pilot' -cne
                (ConvertTo-Json $PilotGrant -Depth 40 -Compress) -or
            $inspection.State.ExitCode -notin @(42, 43, 143)) {
            Write-Error 'Retained container identity or resumable outcome changed; preserve it without relaunch.' -ErrorAction Continue
            exit 42
        }
        $attempt = $inspection.Config.Labels.'skalary.ci.attempt'
        [void](New-Item -ItemType Directory -Path $staging)
        $recovery = Copy-CiRecovery $container (Join-Path $staging 'previous-recovery') $attempt $inspection.State.ExitCode
        if ($null -eq $ResumeDecision -or -not $recovery.JournalAvailable -or $null -eq $recovery.Blocker -or
            $ResumeDecision.EventId -cne $recovery.Blocker.EventId -or
            [string]::IsNullOrWhiteSpace($ResumeDecision.Reason) -or $ResumeDecision.Reason.Length -gt 240 -or
            $ResumeDecision.Reason -match '[\r\n`{}<>]' -or
            @(Find-HighConfidenceSecret $ResumeDecision.Reason).Count) {
            Write-Error 'Resume requires the operator response to the exact exported blocker; recovery grants no approval.' -ErrorAction Continue
            exit 42
        }
        if ($approvalCommit) {
            $bundle = Join-Path $staging 'approval.bundle'
            New-CiContainerBundle $owner -Path $bundle -ExpectedCommit $approvalCommit | Out-Null
            Invoke-CiPodman @('cp', $bundle, "${container}:/tmp/ci-control/approval.bundle") | Out-Null
        }
        $feedDirectory = ''
        if ($ResumeDecision.PSObject.Properties.Name -contains 'FeedPath' -and $ResumeDecision.FeedPath) {
            $feed = Get-Item -LiteralPath $ResumeDecision.FeedPath
            if (-not $feed.PSIsContainer -or
                @(@($feed) + @(Get-ChildItem -LiteralPath $feed.FullName -Recurse -Force) |
                    Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count) {
                throw 'Resume feed must be an explicitly supplied regular directory, not links.'
            }
            $feedDirectory = "/tmp/ci-resume-feed-$($recovery.Sha256)"
            Invoke-CiPodman @('cp', (Join-Path $feed.FullName '.'), "${container}:$feedDirectory") | Out-Null
        }
        $control = [pscustomobject]@{ RunId = $Declaration.RunId; AttemptId = $attempt
            EventId = $ResumeDecision.EventId; Reason = $ResumeDecision.Reason
            RecoverySha256 = $recovery.Sha256; ApprovalCommit = $approvalCommit; FeedDirectory = $feedDirectory }
        if ($ResumeDecision.PSObject.Properties.Name -contains 'AwarenessResponse') {
            $control | Add-Member -NotePropertyName AwarenessResponse -NotePropertyValue $ResumeDecision.AwarenessResponse
        }
        if ($null -ne $CurrentIdentity) {
            $control | Add-Member -NotePropertyName RuntimeObservation -NotePropertyValue $CurrentIdentity
        }
        $controlPath = Join-Path $staging 'resume.json'
        $control | ConvertTo-Json -Depth 20 | Set-Content $controlPath -Encoding utf8NoBOM
        Invoke-CiPodman @('cp', $controlPath, "${container}:/tmp/ci-control/resume.json") | Out-Null
        # Resume the existing process environment and Copilot session; never clone accepted work again.
        & podman start --attach $container
        $exitCode = $LASTEXITCODE
    }
    else {
        [void](New-Item -ItemType Directory -Path $staging)
        $inputDir = Join-Path $staging 'input'
        [void](New-Item -ItemType Directory -Path $inputDir)
        foreach ($repo in $set.Repositories) {
            New-CiContainerBundle $repo -Path (Join-Path $inputDir "$($repo.Id).bundle") | Out-Null
        }
        $input = [pscustomobject]@{ Declaration = $Declaration; AttemptId = $attempt
            NativePublisher = $NativeSource.Publisher; MaterializedSourceRoot = $Declaration.ImageNativeSourceRoot
            Capabilities = $Capabilities; AwarenessResponse = $AwarenessResponse }
        if ($null -ne $CurrentIdentity) {
            $input | Add-Member -NotePropertyName RuntimeObservation -NotePropertyValue $CurrentIdentity
        }
        $input | ConvertTo-Json -Depth 40 | Set-Content (Join-Path $inputDir 'run.json') -Encoding utf8NoBOM
        $envFile = & (Join-Path $PSScriptRoot 'prepare-env-file.ps1') -Token $Token `
            -Config ([pscustomobject]@{}) -WholeContainer
        $args = @('create', '--pull=never', '--http-proxy=false', '--name', $container, '--env-file', $envFile,
            '--label', "skalary.ci.run=$($Declaration.RunId)",
            '--label', "skalary.ci.attempt=$attempt",
            '--label', "skalary.ci.credential=$($Capabilities.TokenSha256)",
            '--label', "skalary.ci.capabilities=$(ConvertTo-Json $Capabilities -Depth 20 -Compress)",
            '--label', "skalary.ci.pilot=$(ConvertTo-Json $PilotGrant -Depth 40 -Compress)",
            '--label', "skalary.ci.declaration=$(ConvertTo-Json $Declaration -Depth 40 -Compress)",
            '--cap-drop=ALL', '--security-opt=no-new-privileges',
            '--mount', "type=bind,src=$inputDir,dst=/input,readonly")
        if ($FeedPath) {
            $feed = (Resolve-Path -LiteralPath $FeedPath).Path
            $args += @('--mount', "type=bind,src=$feed,dst=/feed,readonly")
        }
        $args += @($image, 'bash', '/opt/skalary/plugins/autopilot/scripts/ci-container-entrypoint.sh')
        try { Invoke-CiPodman $args | Out-Null }
        catch {
            if (-not $pilotContainer) { throw }
            Write-Error "QZ pilot container creation refused for '$container'; preserve any existing owner and use explicit verified resume. $($_.Exception.Message)" -ErrorAction Continue
            exit 42
        }
        & podman start --attach $container
        $exitCode = $LASTEXITCODE
    }
    $recoveryDirectory = Join-Path $staging 'recovery'
    try { $recovery = Copy-CiRecovery $container $recoveryDirectory $attempt $exitCode }
    catch {
        Write-Error "Recovery export failed after container exit $exitCode; retain $container. $($_.Exception.Message)" -ErrorAction Continue
        exit 70
    }
    if ($exitCode -ne 0) {
        $reason = if ($null -ne $recovery.Blocker) { $recovery.Blocker.Reason } else { 'Specific blocker unavailable; preserve and inspect the retained run.' }
        Write-Host "Run stopped with $exitCode. Blocker: $reason. Retained container: $container. Host recovery (not acceptance): $recoveryDirectory"
        [pscustomobject]@{ Accepted = $false; ExitCode = $exitCode; Container = $container
            RecoveryPath = $recoveryDirectory; Blocker = $recovery.Blocker; Usage = $recovery.Usage
            FeedbackTerminal = $(if ($exitCode -notin @(42, 43, 143) -and $recovery.JournalAvailable -and
                $null -ne $recovery.Blocker -and $recovery.Blocker.Kind -ceq 'terminal' -and
                $recovery.Blocker.Outcome -ceq 'failure') {
                [pscustomobject]@{ Terminal = 'terminal-failure'; CallerStage = 'implementation'; RunId = $Declaration.RunId
                    Sources = @($recovery.Blocker.References | Where-Object Kind -CEQ commit |
                        Select-Object @{ Name = 'Repo'; Expression = { $_.Repo } }, @{ Name = 'Commit'; Expression = { $_.Value } })
                    Artifacts = @($recovery.Repositories | Select-Object Repo, Commit)
                    RecoveryPath = $recoveryDirectory; Accepted = $false }
            } else { $null }) }
        exit $exitCode
    }
    # Only this blocking, observed invocation may consume the live completion transport.
    Invoke-CiPodman @('cp', "${container}:/tmp/ci-state/ci-result.json", (Join-Path $staging 'result.json')) | Out-Null
    $result = Get-Content (Join-Path $staging 'result.json') -Raw | ConvertFrom-Json
    $env:GIT_CONFIG_GLOBAL = if ($IsWindows) { 'NUL' } else { '/dev/null' }
    $env:GIT_CONFIG_NOSYSTEM = '1'
    $env:GIT_CONFIG_COUNT = '0'
    $env:GIT_CONFIG_PARAMETERS = $null
    $nullDevice = if ($IsWindows) { 'NUL' } else { '/dev/null' }
    $roots = @{}
    foreach ($repo in $set.Repositories) {
        $bundle = Join-Path $recoveryDirectory "$($repo.Id).bundle"
        $root = Join-Path $staging $repo.Id
        # Git plumbing only: disable hooks, submodules and external filters. Never execute consumer checks.
        & git -c "core.hooksPath=$nullDevice" clone --quiet --no-checkout $bundle $root
        if ($LASTEXITCODE -ne 0) { throw 'Container result bundle cannot be inspected.' }
        $head = @($result.Results | Where-Object Repo -CEQ $repo.Id)[0].Commit
        if ($head -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Invalid returned source identity.' }
        & git -C $root -c "core.hooksPath=$nullDevice" -c core.fsmonitor=false checkout --quiet -B $repo.Branch $head
        if ($LASTEXITCODE -ne 0) { throw 'Container returned source cannot be checked out.' }
        $roots[$repo.Id] = $root
    }
    $accepted = Test-CiContainerResult -Declaration $Declaration -Result $result -AttemptId $attempt `
        -ReturnedRoot $roots -ExitCode $exitCode -HostApprovalCommit $approvalCommit -HostAutoCrlf $hostAutoCrlf
    $accepted | Add-Member -NotePropertyName ReturnedRoot -NotePropertyValue $roots
    $accepted | Add-Member -NotePropertyName FeedbackTerminal -NotePropertyValue ([pscustomobject]@{
        Terminal = 'complete'; CallerStage = 'implementation'; RunId = $Declaration.RunId; Sources = $result.Sources
        Artifacts = $result.Results; ReturnedRoot = $roots; Accepted = $true
    })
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
