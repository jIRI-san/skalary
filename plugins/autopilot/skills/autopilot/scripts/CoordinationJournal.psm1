#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
$script:utf8 = [Text.UTF8Encoding]::new($false, $true)

function ConvertFrom-CiCliVersion {
    param([string[]]$Output, [int]$ExitCode)
    if ($ExitCode -ne 0 -or -not $Output.Count -or $Output.Count -gt 8 -or
        ($Output -join "`n").Length -gt 1024) {
        throw 'Journal CLI version could not be identified.'
    }
    $versionPattern = '\d+\.\d+\.\d+(?:[-+][0-9A-Za-z]+(?:[.-][0-9A-Za-z]+)*)?'
    $versions = @()
    foreach ($line in $Output) {
        if ([string]::IsNullOrWhiteSpace($line) -or
            $line -ceq "Run 'copilot update' to check for updates.") { continue }
        if ($line -cmatch "^(?:GitHub Copilot CLI )?(?<version>$versionPattern)\.?$") {
            $versions += $Matches.version
        }
        else { throw 'Journal CLI version output is not a bounded version response.' }
    }
    if ($versions.Count -ne 1 -or $versions[0].Length -gt 160) { throw 'Journal CLI version is missing or ambiguous.' }
    return $versions[0]
}

function Get-CiAppRuntimeHash {
    param([IO.FileInfo]$Cli, $Process)
    while ($null -ne $Process -and $Process.Path -ine $Cli.FullName) { $Process = $Process.Parent }
    if ($null -eq $Process) {
        Write-Warning 'App runtime host was not observed in the executing process ancestry.'
        return [pscustomobject]@{ HostObserved = $false; Hash = $null }
    }
    $modulePath = Join-Path $Cli.DirectoryName 'runtime.node'
    $loaded = @($Process.Modules | Where-Object { $_.ModuleName -ieq 'runtime.node' })
    if ($loaded.Count -ne 1 -or $loaded[0].FileName -ine $modulePath) {
        throw 'Journal App runtime requires its actual loaded runtime.node beside the host executable.'
    }
    $component = Get-Item -LiteralPath $modulePath -ErrorAction Stop
    if ($component -isnot [IO.FileInfo] -or ($component.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Journal App runtime component must be a regular file.'
    }
    try {
        $hashes = foreach ($file in $Cli, $component) {
            (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
        }
    } catch {
        Write-Warning 'App runtime fingerprint could not be read.'
        return [pscustomobject]@{ HostObserved = $true; Hash = $null }
    }
    [pscustomobject]@{
        HostObserved = $true
        Hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($script:utf8.GetBytes($hashes -join ':'))).ToLowerInvariant()
    }
}

function Get-CiRuntimeIdentity {
    [CmdletBinding(DefaultParameterSetName = 'Snapshot')]
    param(
        [Parameter(Mandatory)][ValidateSet('app', 'container', 'sandbox')][string]$Runtime,
        [Parameter(Mandatory)][AllowEmptyString()][string]$HostVersion,
        [Parameter(Mandatory)][string]$CliPath,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][string]$NativeRoot,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][AllowEmptyString()][string]$NativePublisher,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][AllowEmptyString()][string]$NativeRevision,
        [Parameter(Mandatory)][string[]]$NativeCompanions,
        [Parameter(ParameterSetName = 'Snapshot')][string]$MaterializedSourceRoot = '',
        [Parameter(ParameterSetName = 'Snapshot')][string]$DockerImageId = '',
        [Parameter(Mandatory, ParameterSetName = 'AppInstall')][string]$AppPluginRoot,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][object]$RunContext,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][object]$ExpectedBenchmarkSource,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string]$ProjectRoot,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string]$ExpectedHead,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string[]]$RequiredOrigin,
        [Parameter(ParameterSetName = 'BenchmarkProject')][object[]]$ObservedOrigin = @(),
        [Parameter(ParameterSetName = 'BenchmarkProject')][object[]]$CanaryEvidence = @(),
        [Parameter(ParameterSetName = 'BenchmarkProject')][object[]]$ObservationalEvidence = @(),
        [Parameter(ParameterSetName = 'BenchmarkProject')][object]$ActiveContext
    )
    $unavailable = [ordered]@{}
    $appInstall = $PSCmdlet.ParameterSetName -ceq 'AppInstall'
    $project = $PSCmdlet.ParameterSetName -ceq 'BenchmarkProject'
    if ($project) {
        if ($Runtime -cne 'app') { throw 'Benchmark project identity is only supported for App runs.' }
        $projection = Test-CiBenchmarkSource -RunContext $RunContext -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
            -ProjectRoot $ProjectRoot -ExpectedHead $ExpectedHead -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin `
            -CanaryEvidence $CanaryEvidence -ObservationalEvidence $ObservationalEvidence -ActiveContext $ActiveContext
        if ($null -eq $projection -or ($NativeCompanions -join ',') -cne ($projection.Companions -join ',')) {
            throw 'Benchmark project identity requires the admitted companion set.'
        }
        $observedRevision = $projection.Revision
    } elseif ($appInstall) {
        if ($Runtime -cne 'app') { throw 'Installed plugin identity is only supported for in-context App runs.' }
        $observedRevision = ''
        $payloadRoot = $AppPluginRoot
    } else {
        $payloadRoot = $NativeRoot
        $expectedRoot = if ($MaterializedSourceRoot) {
            if ($Runtime -cne 'container' -or $NativeRoot -cne '/opt/skalary') {
                throw 'Native source path mapping is only allowed at the fixed container image root.'
            }
            $MaterializedSourceRoot
        } else { $NativeRoot }
        $manifest = Join-Path $NativeRoot 'native-source.json'
        $source = $null
        if (Test-Path -LiteralPath $manifest) {
            $metadata = Get-Item -LiteralPath $manifest
            if ($metadata -isnot [IO.FileInfo] -or ($metadata.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'Journal native source metadata must be a regular file.'
            }
            try { $source = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json }
            catch { $unavailable.NativeRevision = 'Native provenance metadata could not be read.' }
        }
        $sourceFields = if ($null -ne $source) { @($source.PSObject.Properties | ForEach-Object Name) } else { @() }
        if ($null -ne $source) {
            if (($sourceFields -contains 'Root' -and $source.Root -cne $expectedRoot) -or
                ($sourceFields -contains 'Companions' -and
                    ($source.Companions -join ',') -cne ($NativeCompanions -join ','))) {
                throw 'Journal native source root or declared companions changed.'
            }
            if ($sourceFields -contains 'Publisher' -and $source.Publisher -cne $NativePublisher) {
                Write-Warning 'Native publisher provenance differs from the requested observation.'
            }
        }
        $observedRevision = if ($sourceFields -contains 'Revision') {
            [string]$source.Revision
        } else { '' }
        if ($observedRevision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            $observedRevision = $null
            $unavailable.NativeRevision = 'Native revision provenance is unavailable.'
        } elseif ($observedRevision -cne $NativeRevision) {
            Write-Warning 'Native revision differs from the requested observation; resource checks still apply.'
        }
    }
    if ([string]::IsNullOrWhiteSpace($HostVersion) -or $HostVersion -cnotmatch '^[^\r\n`{}<>]{1,160}$') {
        $HostVersion = $null
        $unavailable.HostVersion = 'Host version is unavailable.'
    }
    if ($Runtime -ne 'container' -and $DockerImageId) {
        throw 'Non-container runtime cannot declare a container image.'
    }
    if ($Runtime -eq 'container' -and $DockerImageId -cnotmatch '^sha256:[0-9a-f]{64}$') {
        $DockerImageId = $null
        $unavailable.DockerImageId = 'Container image observation is unavailable.'
    }
    $cli = Get-Item -LiteralPath $CliPath -ErrorAction Stop
    if ($cli -isnot [IO.FileInfo] -or ($cli.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Journal CLI identity requires a regular executable file.'
    }
    if ($Runtime -ceq 'app' -and $IsWindows -and $cli.Name -ieq 'copilot-runtime.exe') {
        # The SDK host loads its engine in-process and does not implement --version.
        $observation = Get-CiAppRuntimeHash -Cli $cli -Process (Get-Process -Id $PID)
        $cliHash = $observation.Hash
        if ($observation.HostObserved) {
            if ($null -eq $cliHash) { $unavailable.CliSha256 = 'App runtime fingerprint could not be read.' }
            $output = @($cli.VersionInfo.ProductVersion)
            $versionExit = 0
        } else {
            $unavailable.CliSha256 = 'App runtime host was not observed in the executing process ancestry.'
            $unavailable.CliVersion = 'App runtime host was not observed in the executing process ancestry.'
            $output = @()
            $versionExit = 1
        }
    } else {
        try {
            $output = @(& $cli.FullName --version 2>&1 | ForEach-Object { [string]$_ })
            $versionExit = $LASTEXITCODE
        } catch {
            $output = @()
            $versionExit = 1
        }
        try { $cliHash = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToLowerInvariant() }
        catch {
            $cliHash = $null
            $unavailable.CliSha256 = 'CLI fingerprint could not be read.'
        }
    }
    try { $version = ConvertFrom-CiCliVersion -Output $output -ExitCode $versionExit }
    catch {
        $version = $null
        if (-not $unavailable.Contains('CliVersion')) {
            $unavailable.CliVersion = 'CLI version response failed, was missing, ambiguous or unfamiliar.'
        }
    }
    $payload = foreach ($companion in $(if ($project) { @() } else { $NativeCompanions })) {
        if ($companion -cnotmatch '^[a-z0-9][a-z0-9-]*$') { throw 'Invalid native companion identity.' }
        $root = if ($appInstall) { Join-Path $payloadRoot $companion } else { Join-Path $payloadRoot "plugins\$companion" }
        $directories = @((Get-Item -LiteralPath $payloadRoot), (Get-Item -LiteralPath $root)) +
            @(Get-ChildItem -LiteralPath $root -Recurse -Force -Directory)
        if (@($directories | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count) {
            throw 'Journal native resource directories must not be links.'
        }
        $files = @(Get-ChildItem -LiteralPath $root -Recurse -Force -File | Sort-Object FullName)
        if (-not $files.Count) { throw 'Journal native companion has no payload.' }
        foreach ($file in $files) {
            if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw 'Journal native payload must use regular resources.'
            }
            if (-not $appInstall -and -not ($file.Attributes -band [IO.FileAttributes]::ReadOnly)) {
                throw 'Journal native payload must use read-only resources.'
            }
            try {
                [IO.Path]::GetRelativePath($payloadRoot, $file.FullName).Replace('\', '/') + ':' +
                    (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            } catch { $unavailable.NativePayloadSha256 = 'Native payload fingerprint could not be read.' }
        }
        if ($appInstall) {
            $manifest = Get-Content -LiteralPath (Join-Path $root 'plugin.json') -Raw | ConvertFrom-Json
            if ($manifest.name -cne $companion) { throw "Installed companion manifest does not match '$companion'." }
            foreach ($dependency in $manifest.dependencies) {
                if ($dependency -cnotin $NativeCompanions) { throw "Missing installed companion '$dependency' required by '$companion'." }
            }
            $relativeFiles = @($files | ForEach-Object { [IO.Path]::GetRelativePath($root, $_.FullName).Replace('\', '/') })
            foreach ($file in $manifest.files) {
                if ($file.src -cnotin $relativeFiles) { throw "Missing installed resource '$companion/$($file.src)'." }
            }
        }
    }
    $identity = [pscustomobject][ordered]@{
        Runtime = $Runtime; HostVersion = $(if (-not $unavailable.Contains('HostVersion')) { $HostVersion }); CliVersion = $version
        CliSha256 = $cliHash
        NativeRevision = $observedRevision; NativeCompanions = @($NativeCompanions)
        NativePayloadSha256 = $(if ($project) { $projection.PayloadSha256 }
            elseif (-not $unavailable.Contains('NativePayloadSha256')) { [Convert]::ToHexString(
            [Security.Cryptography.SHA256]::HashData($script:utf8.GetBytes($payload -join "`n"))).ToLowerInvariant() })
        DockerImageId = $(if (-not $unavailable.Contains('DockerImageId')) { $DockerImageId })
    }
    if ($unavailable.Count) {
        $identity | Add-Member -NotePropertyName UnavailableReasons -NotePropertyValue ([pscustomobject]$unavailable)
        Write-Warning "Runtime observations unavailable: $($unavailable.Keys -join ', '). Functional checks still apply."
    }
    return $identity
}

function ConvertTo-CiJournalJson {
    param([object]$Value)
    ConvertTo-Json -InputObject $Value -Depth 40 -Compress
}

function Assert-CiRuntimeIdentity {
    param([Parameter(Mandatory)][object]$Identity)
    $fields = @('Runtime', 'HostVersion', 'CliVersion', 'CliSha256', 'NativeRevision',
        'NativeCompanions', 'NativePayloadSha256', 'DockerImageId')
    $observations = @('HostVersion', 'CliVersion', 'CliSha256', 'NativeRevision', 'NativePayloadSha256', 'DockerImageId')
    if (@($Identity.PSObject.Properties.Name | Where-Object { $_ -cnotin ($fields + 'UnavailableReasons') }).Count -or
        @($fields | Where-Object { $_ -cnotin $Identity.PSObject.Properties.Name }).Count -or
        $Identity.Runtime -cnotin @('app', 'container', 'sandbox') -or
        -not $Identity.NativeCompanions.Count -or
        @($Identity.NativeCompanions | Where-Object { $_ -cnotmatch '^[a-z0-9][a-z0-9-]*$' }).Count -or
        @($Identity.NativeCompanions | Select-Object -Unique).Count -ne $Identity.NativeCompanions.Count) {
        throw 'Journal runtime identity or declared companions are malformed.'
    }
    $reasons = if ($Identity.PSObject.Properties.Name -contains 'UnavailableReasons') { $Identity.UnavailableReasons } else { [pscustomobject]@{} }
    if ($null -eq $reasons) { throw 'Invalid unavailable observation reasons.' }
    $reasonFields = @($reasons.PSObject.Properties | ForEach-Object Name)
    if (@($reasonFields | Where-Object { $_ -cnotin $observations }).Count) {
        throw 'Invalid unavailable observation reasons.'
    }
    foreach ($field in $observations) {
        $value = $Identity.$field
        if ($field -ceq 'NativeRevision' -and $Identity.Runtime -ceq 'app' -and
            $value -is [string] -and $value -ceq '' -and $reasonFields -notcontains $field) {
            continue
        }
        if ($field -ceq 'DockerImageId' -and $Identity.Runtime -cne 'container') {
            if ($value -cne '' -or $reasonFields -contains $field) {
                throw 'Non-container runtime cannot declare a container image.'
            }
            continue
        }
        if ($reasonFields -contains $field) {
            $reason = $reasons.$field
            if ($null -ne $value -or $reason -isnot [string] -or [string]::IsNullOrWhiteSpace($reason) -or
                $reason.Length -gt 160 -or $reason -match '[\r\n`{}<>]' -or @(Find-HighConfidenceSecret $reason).Count) {
                throw 'Unavailable observations require null values and bounded metadata reasons.'
            }
            continue
        }
        $pattern = switch ($field) {
            NativeRevision { '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' }
            DockerImageId { '^sha256:[0-9a-f]{64}$' }
            { $_ -in @('CliSha256', 'NativePayloadSha256') } { '^[0-9a-f]{64}$' }
            default { '^[^\r\n`{}<>]{1,160}$' }
        }
        if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value) -or $value -cnotmatch $pattern) {
            throw "Journal observation '$field' requires a known value or explicit unavailable reason."
        }
    }
}

function Compare-CiRuntimeIdentity {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Original, [Parameter(Mandatory)][object]$Current)
    Assert-CiRuntimeIdentity $Original
    Assert-CiRuntimeIdentity $Current
    if ($Original.Runtime -cne $Current.Runtime -or
        ($Original.NativeCompanions -join ',') -cne ($Current.NativeCompanions -join ',')) {
        throw 'Runtime identity mode or declared native companions changed.'
    }
    if ((ConvertTo-CiJournalJson $Original) -cne (ConvertTo-CiJournalJson $Current)) {
        Write-Warning 'Runtime version/provenance/fingerprint observations changed; original run authority is retained.'
    }
}

function Assert-CiIssueMetadata {
    param($Admission, $Decision)
    if ($null -ne $Admission) {
        $fields = @('IssueUrl', 'Repository', 'PlanCommit', 'PlanPath', 'Agreement')
        $agreementFields = @('Decision', 'Finish', 'Delegated', 'HumanOnly')
        if (@($Admission.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            @($fields | Where-Object { $_ -cnotin $Admission.PSObject.Properties.Name }).Count -or
            -not (($Admission.Repository -cmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -and
                $Admission.IssueUrl -cmatch ('^https://github\.com/' + [regex]::Escape($Admission.Repository) + '/issues/[1-9][0-9]*$')) -or
                ($Admission.Repository -cmatch '\Aboards:[a-f0-9]{64}\z' -and $Admission.IssueUrl -cmatch '\Aboards:[a-f0-9]{64}\z')) -or
            $Admission.PlanCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            $Admission.PlanPath -cnotmatch '^docs/implementation-plans/[A-Za-z0-9_./-]+/plan\.md$' -or
            $Admission.PlanPath.Split('/') -contains '..' -or
            @($Admission.Agreement.PSObject.Properties.Name | Where-Object { $_ -cnotin $agreementFields }).Count -or
            @($agreementFields | Where-Object { $_ -cnotin $Admission.Agreement.PSObject.Properties.Name }).Count -or
            $Admission.Agreement.Decision -cnotmatch '^DEC-[1-9][0-9]*$' -or
            $Admission.Agreement.Finish -cnotin @('local-work', 'unmerged-pr') -or
            -not @($Admission.Agreement.Delegated).Count -or
            @(@('merge', 'deploy', 'issue-close', 'human-steps') | Where-Object {
                $_ -cnotin $Admission.Agreement.HumanOnly
            }).Count) {
            throw 'Issue admission requires an exact issue/plan and explicit bounded unattended agreement.'
        }
        $values = @($Admission.Agreement.Delegated) + @($Admission.Agreement.HumanOnly)
        $metadata = $Admission
    }
    elseif ($null -ne $Decision) {
        $fields = @('Criterion', 'Choice', 'Assumption', 'Rationale', 'Consequence', 'Disposition')
        if (@($Decision.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            @($fields | Where-Object { $_ -cnotin $Decision.PSObject.Properties.Name }).Count -or
            $Decision.Criterion -cnotmatch '^(?:REQ|DEC|RISK)-[1-9][0-9]*$' -or
            $Decision.Disposition -cnotin @('delegated', 'needs-human')) {
            throw 'Unattended decisions require a criterion, disposition and meaningful handback.'
        }
        $values = @($Decision.Choice, $Decision.Assumption, $Decision.Rationale, $Decision.Consequence)
        $metadata = $Decision
    }
    else { throw 'Missing issue metadata.' }
    foreach ($value in $values) {
        if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value) -or
            $value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
            throw 'Unattended agreement and decisions must be bounded metadata, not source or logs.'
        }
    }
    $json = ConvertTo-CiJournalJson $metadata
    if ($json.Length -gt 8192 -or @(Find-HighConfidenceSecret $json).Count) {
        throw 'Invalid or sensitive unattended metadata.'
    }
}

function Assert-CiIntentCheckpoint {
    param($Checkpoint)
    $fields = @('StartCommit', 'IntegrationCommit', 'NextProof', 'Accepted', 'Gate', 'Runner', 'Phase', 'ActionId')
    $gateFields = @('LastObservation', 'LastDecision', 'BestRemaining', 'ProofPassed', 'Unchanged', 'Redirected',
        'CorrectionPending', 'CorrectionRan', 'Paused')
    $runnerFields = @('CommandDigest', 'Index', 'Correcting', 'CorrectionUsed', 'Trigger', 'Tools', 'Head', 'SourceDigest')
    $json = ConvertTo-CiJournalJson $Checkpoint
    if ($json.Length -gt 16384 -or @(Find-HighConfidenceSecret $json).Count -or
        @($Checkpoint.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
        @($fields | Where-Object { $_ -cnotin $Checkpoint.PSObject.Properties.Name }).Count -or
        @($Checkpoint.Gate.PSObject.Properties.Name | Where-Object { $_ -cnotin $gateFields }).Count -or
        @($gateFields | Where-Object { $_ -cnotin $Checkpoint.Gate.PSObject.Properties.Name }).Count -or
        @($Checkpoint.Runner.PSObject.Properties.Name | Where-Object { $_ -cnotin $runnerFields }).Count -or
        @($runnerFields | Where-Object { $_ -cnotin $Checkpoint.Runner.PSObject.Properties.Name }).Count -or
        $Checkpoint.Phase -cnotin @('started', 'completed', 'decision') -or
        $Checkpoint.ActionId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        $Checkpoint.StartCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.IntegrationCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.Runner.Head -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.Runner.SourceDigest -cnotmatch '^[0-9a-f]{64}$' -or
        $Checkpoint.Runner.CommandDigest -cnotmatch '^[0-9a-f]{64}$' -or
        $Checkpoint.Runner.Trigger -cnotin @('start', 'first-commit', 'ten-tool-completions',
            'direction-change', 'bounded-correction', 'correction-effect') -or
        $Checkpoint.Runner.Index -lt 0 -or $Checkpoint.Runner.Tools -lt 0 -or $Checkpoint.Gate.Unchanged -lt 0) {
        throw 'Invalid or sensitive intent checkpoint metadata; preserve the journal and reconcile.'
    }
    foreach ($value in @($Checkpoint.NextProof)) {
        if ([string]::IsNullOrWhiteSpace($value) -or $value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
            throw 'Intent checkpoint proof must be bounded metadata.'
        }
    }
    foreach ($value in @($Checkpoint.Runner.Correcting, $Checkpoint.Runner.CorrectionUsed,
        $Checkpoint.Gate.ProofPassed, $Checkpoint.Gate.Redirected, $Checkpoint.Gate.CorrectionPending,
        $Checkpoint.Gate.CorrectionRan, $Checkpoint.Gate.Paused)) {
        if ($value -isnot [bool]) { throw 'Intent checkpoint requires explicit boolean state.' }
    }
    $decision = $Checkpoint.Gate.LastDecision
    if (@($decision.PSObject.Properties.Name | Where-Object {
        $_ -cnotin @('Actor', 'ActionId', 'Decision', 'Reason', 'Progress', 'Activity', 'Resolved',
            'ReopensDecision', 'MaterialChange')
    }).Count -or $decision.Actor -cnotin @('coordinator', 'worker') -or
        $decision.ActionId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        $decision.Decision -cnotin @('continue', 'redirect', 'needs-operator', 'insufficient-evidence') -or
        $decision.Reason.Length -gt 240 -or $decision.Reason -match '[\r\n`{}<>]' -or
        $decision.Progress -isnot [bool] -or $decision.Activity -isnot [bool] -or
        $decision.MaterialChange -isnot [bool]) {
        throw 'Intent checkpoint decision is malformed.'
    }
    foreach ($item in @($decision.Resolved) + @($decision.ReopensDecision)) {
        if ($item -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') { throw 'Invalid intent checkpoint decision reference.' }
    }
    foreach ($accepted in $Checkpoint.Accepted) {
        if (@($accepted.PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('SliceId', 'Repo', 'ResultCommit')
        }).Count -or -not $accepted.SliceId -or -not $accepted.Repo -or
            $accepted.ResultCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            throw 'Intent checkpoint accepted source is malformed.'
        }
    }
    $observation = $Checkpoint.Gate.LastObservation
    if (@($observation.PSObject.Properties.Name | Where-Object {
        $_ -cnotin @('SourceCommit', 'SourceDigest', 'Check', 'Measured', 'Remaining', 'ChangedPath')
    }).Count -or $observation.SourceCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $observation.SourceDigest -cnotmatch '^[0-9a-f]{64}$' -or $observation.Measured -isnot [bool]) {
        throw 'Intent checkpoint observation is malformed.'
    }
    foreach ($item in @($Checkpoint.Gate.BestRemaining) + @($observation.Remaining)) {
        if ($null -ne $item -and $item -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') {
            throw 'Intent checkpoint obligations must be metadata identifiers.'
        }
    }
    foreach ($path in $observation.ChangedPath) {
        if ($path -notmatch '^[A-Za-z0-9_.-]+(?:[/\\][A-Za-z0-9_.-]+)*$' -or
            $path.Split(@('/', '\')) -contains '..') { throw 'Invalid intent checkpoint changed path.' }
    }
    if ($null -ne $observation.Check) {
        $check = $observation.Check
        if (@($check.PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('Proof', 'Status', 'Blocker', 'Reference', 'Remaining')
        }).Count -or $check.Proof -cne $Checkpoint.NextProof -or
            $check.Status -cnotin @('passed', 'failed', 'running', 'unknown')) {
            throw 'Intent checkpoint check is not proof-bound metadata.'
        }
        foreach ($value in @([string]$check.Blocker, [string]$check.Reference)) {
            if ($value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
                throw 'Intent checkpoint check must not contain logs or source.'
            }
        }
    }
}

function Get-CiJournalRecords {
    param([IO.Stream]$Stream)
    $Stream.Position = 0
    $reader = [IO.StreamReader]::new($Stream, $script:utf8, $false, 4096, $true)
    try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
    if (-not $text.EndsWith("`n", [StringComparison]::Ordinal)) {
        throw 'Coordination journal has an interrupted tail; preserve it and request repair before resume.'
    }
    $records = @()
    foreach ($line in $text.TrimEnd("`n").Split("`n")) {
        try { $record = ConvertFrom-Json -InputObject $line -ErrorAction Stop }
        catch [ArgumentException] { throw 'Coordination journal contains malformed JSON; resume refused.' }
        $records += $record
    }
    if (-not $records.Count -or $records[0].Schema -cne 'skalary/coordination-journal@1') {
        throw 'Unknown coordination journal format.'
    }
    Get-CiBenchmarkModel -RunContext $records[0] | Out-Null
    Get-CiBenchmarkSource -RunContext $records[0] | Out-Null
    if ($records[0].PSObject.Properties.Name -contains 'IssueAdmission') {
        Assert-CiIssueMetadata -Admission $records[0].IssueAdmission
    }
    $finalization = $records[0].PSObject.Properties.Name -contains 'FinalizationOnly'
    if ($finalization -and ($records[0].FinalizationOnly -isnot [bool] -or -not $records[0].FinalizationOnly -or
        $records[0].Repositories.Count -ne 1 -or $records[0].Slices.Count -or
        $records[0].PSObject.Properties.Name -contains 'IssueAdmission')) {
        throw 'Invalid finalization-only journal declaration.'
    }
    $seen = @()
    for ($i = 1; $i -lt $records.Count; $i++) {
        $entry = $records[$i]
        if ($finalization -and ($entry.SliceId -or $entry.Kind -cin @('dispatch', 'integrate', 'checkpoint'))) {
            throw 'Finalization-only journal cannot contain implementation events.'
        }
        $fields = @('RunId', 'WriterId', 'EventId', 'Kind', 'Outcome', 'SliceId', 'Reason',
            'References', 'Withheld', 'Sequence', 'TimeUtc', 'IntentCheckpoint', 'UnattendedDecision', 'RequirementDisposition',
            'RuntimeObservation')
        if (@($entry.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            $entry.EventId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
            $entry.Kind -cnotin @('dispatch', 'wait', 'redirect', 'decision', 'integrate', 'review',
                'terminal', 'interrupted', 'restart', 'refused', 'verification', 'feedback', 'checkpoint') -or
            $entry.Outcome -cnotin @('started', 'success', 'failure', 'waiting', 'needs-human', 'offline-rebundle', 'refused') -or
            $entry.Reason.Length -gt 240 -or $entry.Reason -match '[\r\n`{}<>]' -or
            @(Find-HighConfidenceSecret (ConvertTo-CiJournalJson $entry)).Count) {
            throw 'Journal event contains invalid or sensitive non-metadata content.'
        }
        if ($entry.Sequence -ne $i -or $entry.EventId -cin $seen -or
            $entry.RunId -cne $records[0].RunId -or $entry.WriterId -cne $records[0].WriterId) {
            throw 'Coordination journal ordering, event identity or writer changed.'
        }
        $seen += $entry.EventId
        if ($entry.PSObject.Properties.Name -contains 'RuntimeObservation') {
            if ($entry.Kind -cne 'verification' -or $entry.Outcome -cne 'started' -or $entry.SliceId) {
                throw 'Runtime observations are metadata, not successful evidence or slice authority.'
            }
            Assert-CiRuntimeIdentity $entry.RuntimeObservation
            if ($entry.RuntimeObservation.Runtime -cne $records[0].Identity.Runtime -or
                ($entry.RuntimeObservation.NativeCompanions -join ',') -cne ($records[0].Identity.NativeCompanions -join ',')) {
                throw 'Journal runtime observation changed execution mode or companions.'
            }
        }
        if ($entry.PSObject.Properties.Name -contains 'IntentCheckpoint') {
            if ($entry.Kind -cne 'checkpoint' -or $entry.SliceId -cnotin $records[0].Slices.Id) {
                throw 'Intent checkpoint must name a declared slice.'
            }
            Assert-CiIntentCheckpoint $entry.IntentCheckpoint
        }
        elseif ($entry.Kind -ceq 'checkpoint') { throw 'Missing intent checkpoint metadata.' }
        if ($entry.PSObject.Properties.Name -contains 'UnattendedDecision') {
            if ($records[0].PSObject.Properties.Name -cnotcontains 'IssueAdmission' -or
                $entry.Kind -cne 'decision' -or $entry.SliceId -cnotin $records[0].Slices.Id -or
                $entry.Outcome -cne $(if ($entry.UnattendedDecision.Disposition -ceq 'needs-human') { 'needs-human' } else { 'success' })) {
                throw 'Unattended decision must belong to its issue run and affected slice.'
            }
            Assert-CiIssueMetadata -Decision $entry.UnattendedDecision
        }
        if ($entry.PSObject.Properties.Name -contains 'RequirementDisposition' -and
            ($entry.Kind -cne 'decision' -or $entry.Outcome -cne 'success' -or
                $entry.SliceId -cnotin $records[0].Slices.Id)) {
            throw 'Requirement disposition must belong to its declared decision slice.'
        }
        foreach ($reference in $entry.References) {
            $referenceFields = @('Kind', 'Repo', 'Value', 'Available')
            $valid = switch ($reference.Kind) {
                commit { $reference.Value -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -and [bool]$reference.Repo }
                evidence { $reference.Value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' }
                session { $reference.Value -cmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' }
                'pull-request' { $reference.Value -cmatch '^(?:azure:[a-f0-9]{64}|https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/pull/[1-9][0-9]*)$' }
                check { $reference.Value -cmatch '^(?:azure:[a-f0-9]{64}|https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(?:actions/runs|runs)/[1-9][0-9]*)$' }
                default { $reference.Value -cmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$' }
            }
            $withheld = $reference.Value -ceq '[WITHHELD:invalid-or-sensitive-reference]' -and
                $reference.Available -is [bool] -and -not $reference.Available
            if (@($reference.PSObject.Properties.Name | Where-Object { $_ -cnotin $referenceFields }).Count -or
                $reference.Kind -cnotin @('commit', 'evidence', 'artifact', 'usage', 'session', 'decision', 'review', 'pull-request', 'check') -or
                $reference.Available -isnot [bool] -or (-not $valid -and -not $withheld) -or
                ($reference.Repo -and $reference.Repo -cnotin $records[0].Repositories.Id)) {
                throw 'Journal contains an invalid metadata reference.'
            }
        }
    }
    return $records
}

function Open-CiJournalStream {
    param([object]$Journal, [switch]$Create)
    Resolve-ConfinedPlanPath -Context $Journal.Context -Path (Split-Path -Parent $Journal.Path) -PathType Container | Out-Null
    if (Test-Path -LiteralPath $Journal.Path) {
        $checked = Open-ConfinedPlanFile -Context $Journal.Context -Path $Journal.Path
        $checked.Dispose()
    }
    $mode = if ($Create) { [IO.FileMode]::CreateNew } else { [IO.FileMode]::Open }
    [IO.File]::Open($Journal.Path, $mode, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
}

function Open-CiCoordinationJournal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [object]$Feedback,
        [object]$IssueAdmission,
        [switch]$Resume,
        [switch]$DeclarationOnly,
        [AllowEmptyString()][string]$ExpectedBenchmarkModel = '',
        [AllowNull()][object]$ExpectedBenchmarkCandidate,
        [object]$ExpectedBenchmarkSource,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object[]]$ObservationalEvidence = @(),
        [AllowNull()][object]$ExpectedObservationalPilot,
        [object]$ActiveContext
    )
    Assert-CiRuntimeIdentity $Identity
    $benchmarkModel = Get-CiBenchmarkModel -RunContext $RevisionSet
    if ($benchmarkModel -cne $ExpectedBenchmarkModel) {
        throw 'Benchmark model context is missing or contradicts the admitted selection.'
    }
    $candidate = Test-CiBenchmarkCandidate -RunContext $RevisionSet `
        -ExpectedBenchmarkCandidate $ExpectedBenchmarkCandidate
    $revisionMode = $RevisionSet.PSObject.Properties.Name -contains 'ObservationalPilot' -and
        $RevisionSet.ObservationalPilot -is [bool] -and $RevisionSet.ObservationalPilot
    if ($PSBoundParameters.ContainsKey('ExpectedObservationalPilot')) {
        if ($ExpectedObservationalPilot -isnot [bool]) {
            throw 'ExpectedObservationalPilot must be Boolean.'
        }
        if ([bool]$ExpectedObservationalPilot -ne [bool]$revisionMode) {
            throw 'ObservationalPilot context is missing or contradicts the admitted selection.'
        }
    } elseif ($revisionMode) {
        throw 'ObservationalPilot resume requires an independently retained expected selection.'
    }
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $sourceArguments = @{ RequiredOrigin = $RequiredOrigin; ObservedOrigin = $ObservedOrigin }
    if ($null -ne (Get-CiBenchmarkSource $RevisionSet) -or $null -ne $ExpectedBenchmarkSource) {
        $sourceArguments = @{
            ProjectRoot = $owner.Root
            ExpectedHead = (& git -C $owner.Root rev-parse HEAD)
            RequiredOrigin = $RequiredOrigin
            ObservedOrigin = $ObservedOrigin
        }
        if ($LASTEXITCODE -ne 0) { throw 'Cannot identify benchmark journal worktree HEAD.' }
    }
    $source = Test-CiBenchmarkSource -RunContext $RevisionSet -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -CanaryEvidence $CanaryEvidence -ObservationalEvidence $ObservationalEvidence -ActiveContext $ActiveContext @sourceArguments
    if ($source -and ($Identity.Runtime -cne 'app' -or $Identity.NativeRevision -cne $source.Revision -or
        $Identity.NativePayloadSha256 -cne $source.PayloadSha256 -or
        ($Identity.NativeCompanions -join ',') -cne ($source.Companions -join ','))) {
        throw 'Benchmark journal runtime identity does not match the projected source.'
    }
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId
    if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
        throw 'Journal criteria authority changed.'
    }
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $owner.Root
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $header = [pscustomobject][ordered]@{
        Schema = 'skalary/coordination-journal@1'; RunId = $RunId; WriterId = $WriterId
        PlanId = $RevisionSet.PlanId; CriteriaCommit = $RevisionSet.CriteriaCommit; Marker = $RevisionSet.Marker
        Identity = $Identity; Owner = $RevisionSet.Owner
        Repositories = @($RevisionSet.Repositories | Select-Object Id, Branch, Base)
        Slices = @($RevisionSet.Slices); Verification = @($RevisionSet.Verification)
    }
    if ($benchmarkModel) {
        $header | Add-Member -NotePropertyName BenchmarkModel -NotePropertyValue $benchmarkModel
    }
    if ($candidate) { $header | Add-Member -NotePropertyName BenchmarkCandidate -NotePropertyValue $candidate }
    if ($source) { $header | Add-Member -NotePropertyName BenchmarkSource -NotePropertyValue $source }
    if ($RevisionSet.PSObject.Properties.Name -contains 'ObservationalPilot' -and $RevisionSet.ObservationalPilot) {
        $header | Add-Member -NotePropertyName ObservationalPilot -NotePropertyValue $true
    }
    if ($RevisionSet.PSObject.Properties.Name -contains 'FinalizationOnly' -and $RevisionSet.FinalizationOnly) {
        if ($RunId -cne $RevisionSet.RunId -or $RevisionSet.Repositories.Count -ne 1 -or
            $RevisionSet.Slices.Count -or $RevisionSet.Accepted.Count -or $null -ne $IssueAdmission) {
            throw 'Finalization-only journal requires its new run, sole owner and no implementation or issue admission.'
        }
        if (-not $Resume) {
            if (Test-Path -LiteralPath $path) { throw 'Finalization-only admission requires a new journal.' }
            $head = @(& git -C $owner.Root status --porcelain=v2 --branch --no-ahead-behind --untracked-files=all)
            if ($LASTEXITCODE -ne 0 -or $plan.IsArchived -or
                -not (Get-PlanProgress -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root).IsComplete -or
                "# branch.oid $($owner.Base)" -cnotin $head -or "# branch.head $($owner.Branch)" -cnotin $head -or
                @($head | Where-Object { -not $_.StartsWith('# ', [StringComparison]::Ordinal) }).Count) {
                throw 'Finalization-only admission source moved or is not clean, complete and active.'
            }
        }
        $header | Add-Member -NotePropertyName FinalizationOnly -NotePropertyValue $true
    }
    if ($null -ne $Feedback) {
        if ($Feedback.Enabled -isnot [bool] -or $Feedback.ReadOnly -isnot [bool] -or
            -not $Feedback.ReadOnly -or $Feedback.Owner -cne $WriterId -or
            $Feedback.TerminalOwner -cnotin @('implementation', 'factory') -or
            $Feedback.Destination -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
            -not $Feedback.Artifacts.Count -or
            @($Feedback.PSObject.Properties.Name | Where-Object {
                $_ -cnotin @('Enabled', 'ReadOnly', 'Owner', 'TerminalOwner', 'Destination', 'Artifacts')
            }).Count) {
            throw 'Feedback requires explicit opt-in, owner, read-only artifacts and authorized session destination.'
        }
        foreach ($artifact in $Feedback.Artifacts) {
            if ($artifact.Repo -cne $RevisionSet.Owner -or
                $artifact.Path -cnotmatch ('^(?:plan\.md|assets/(?:intent|design|requirements|risks|decisions)\.md|assets/coordination-' +
                    [regex]::Escape($RunId) + '\.jsonl)$') -or
                @($artifact.PSObject.Properties.Name | Where-Object { $_ -cnotin @('Repo', 'Path') }).Count) {
                throw 'Feedback artifact is not an authorized owner plan or coordination journal reference.'
            }
        }
        if (@($Feedback.Artifacts.Path | Sort-Object -Unique).Count -ne $Feedback.Artifacts.Count -or
            'plan.md' -cnotin $Feedback.Artifacts.Path -or
            "assets/coordination-$RunId.jsonl" -cnotin $Feedback.Artifacts.Path) {
            throw 'Feedback requires unique plan and journal references.'
        }
        $header | Add-Member -NotePropertyName Feedback -NotePropertyValue $Feedback
    }
    if ($null -ne $IssueAdmission) {
        Assert-CiIssueMetadata -Admission $IssueAdmission
        $header | Add-Member -NotePropertyName IssueAdmission -NotePropertyValue $IssueAdmission
    }
    $json = ConvertTo-CiJournalJson $header
    if (@(Find-HighConfidenceSecret $json).Count -or $json -match '(?i)"(?:prompt|transcript|source|token|password)"\s*:') {
        throw 'Journal declaration contains sensitive or non-metadata content.'
    }
    $journal = [pscustomobject]@{ Path = $path; Context = $context; Header = $header; RevisionSet = $RevisionSet }
    $exists = Test-Path -LiteralPath $path
    if ($Resume -and -not $exists) { throw 'Missing coordination journal; resume refused.' }
    $stream = Open-CiJournalStream $journal -Create:(-not $exists)
    try {
        if ($stream.Length -eq 0) {
            if ($exists) { throw 'Empty interrupted coordination journal; resume refused.' }
            $bytes = $script:utf8.GetBytes($json + "`n")
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush($true)
        }
        else {
            $records = @(Get-CiJournalRecords $stream)
            if ($DeclarationOnly -and
                (ConvertTo-CiJournalJson $records[0].Identity) -cne (ConvertTo-CiJournalJson $Identity)) {
                throw 'Journal original identity declaration changed.'
            }
            Compare-CiRuntimeIdentity -Original $records[0].Identity -Current $Identity
            $header.Identity = $records[0].Identity
            if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $header)) {
                throw 'Journal writer or declared revision set changed; resume refused.'
            }
            $journal.Header = $records[0]
        }
    }
    finally { $stream.Dispose() }
    if (-not $DeclarationOnly) {
        Add-CiRuntimeObservation -Journal $journal -Identity $Identity
    }
    if ($Resume) { Get-CiRequirementDisposition -Journal $journal | Out-Null }
    return $journal
}

function Add-CiRuntimeObservation {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [Parameter(Mandatory)][object]$Identity, [switch]$HostSelection)
    Compare-CiRuntimeIdentity -Original $Journal.Header.Identity -Current $Identity -WarningAction SilentlyContinue
    $records = @(Read-CiCoordinationJournal $Journal)
    $reason = if ($HostSelection) { 'Advisory host selection; retained container is unchanged, not compatibility or passing evidence.' } else {
        'Advisory environment observation; not compatibility or passing evidence.'
    }
    $previous = @($records | Where-Object {
        $_.PSObject.Properties.Name -contains 'RuntimeObservation' -and $_.Reason -ceq $reason
    } |
        Select-Object -Last 1)
    $last = if ($previous.Count) { $previous[0].RuntimeObservation } else { $Journal.Header.Identity }
    if ((ConvertTo-CiJournalJson $last) -ceq (ConvertTo-CiJournalJson $Identity)) { return }
    Add-CiJournalEvent -Journal $Journal -EventId "runtime-observation-$($records.Count)" `
        -Kind verification -Outcome started -Reason $reason `
        -RuntimeObservation $Identity | Out-Null
}

function Read-CiCoordinationJournal {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [switch]$ReadOnly)
    $stream = if ($ReadOnly) { Open-ConfinedPlanFile -Context $Journal.Context -Path $Journal.Path } else { Open-CiJournalStream $Journal }
    try {
        $records = @(Get-CiJournalRecords $stream)
        if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $Journal.Header)) {
            throw 'Journal header changed; resume refused.'
        }
        return $records
    }
    finally { $stream.Dispose() }
}

function Confirm-CiRuntimeAwareness {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Journal,
        [AllowNull()][AllowEmptyString()][string]$Response
    )
    $records = @(Read-CiCoordinationJournal -Journal $Journal -ReadOnly)
    $eventId = 'runtime-awareness'
    $reason = 'Operator acknowledged advisory environment observations for this run; not compatibility, evidence or effect permission.'
    $prior = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $eventId)
    if ($prior.Count -and ($prior[0].Kind -cne 'decision' -or $prior[0].Outcome -cne 'success' -or
        $prior[0].SliceId -or $prior[0].Reason -cne $reason -or $prior[0].References.Count -or
        $prior[0].Withheld.Count -or @($prior[0].PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('RunId', 'WriterId', 'EventId', 'Kind', 'Outcome', 'SliceId', 'Reason',
                'References', 'Withheld', 'Sequence', 'TimeUtc')
        }).Count)) {
        throw 'Run awareness event has conflicting content; reconcile with the existing owner.'
    }
    Write-Warning 'Environment versions, fingerprints and unavailable provenance are advisory; actual resource, capability, criteria and source checks still apply.'
    if (-not $prior.Count) {
        if ($Response -cne 'Acknowledge and proceed (Recommended)') {
            Write-Warning 'Run awareness admission is pending explicit acknowledgment; no version match or update is required.'
            return [pscustomobject]@{ Status = 'needs-human'; RunId = $Journal.Header.RunId }
        }
        $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
        $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $Journal.Header.PlanId
        if ($baseline.BaselineCommit -cne $Journal.Header.CriteriaCommit -or $baseline.Marker -cne $Journal.Header.Marker) {
            throw 'Run awareness criteria authority changed.'
        }
        $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot $owner.Root
        if ($plan.IsArchived) { throw 'Archived runs are history, not awareness admission.' }
        Add-CiJournalEvent -Journal $Journal -EventId $eventId -Kind decision -Outcome success `
            -Reason $reason | Out-Null
    }
    return [pscustomobject]@{ Status = 'ready'; RunId = $Journal.Header.RunId }
}

function Read-CiJournalTransport {
    param([Parameter(Mandatory)][byte[]]$Content)
    if (-not $Content.Length -or $Content.Length -gt 8MB) { throw 'Journal transport must be bounded metadata.' }
    $stream = [IO.MemoryStream]::new($Content, $false)
    try { Get-CiJournalRecords $stream } finally { $stream.Dispose() }
}

function Add-CiJournalEvent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Journal,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$EventId,
        [Parameter(Mandatory)][ValidateSet('dispatch', 'wait', 'redirect', 'decision', 'integrate', 'review',
            'terminal', 'interrupted', 'restart', 'refused', 'verification', 'feedback', 'checkpoint')][string]$Kind,
        [Parameter(Mandatory)][ValidateSet('started', 'success', 'failure', 'waiting', 'needs-human',
            'offline-rebundle', 'refused')][string]$Outcome,
        [Parameter(Mandatory)][string]$Reason,
        [string]$SliceId = '',
        [hashtable[]]$Reference = @(),
        [object]$IntentCheckpoint,
        [object]$UnattendedDecision,
        [object]$RequirementDisposition,
        [object]$RuntimeObservation,
        [switch]$IfNew
    )
    if ($Journal.Header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $Journal.Header.FinalizationOnly -and
        ($SliceId -or $Kind -cin @('dispatch', 'integrate', 'checkpoint'))) {
        throw 'Finalization-only journal does not authorize implementation events.'
    }
    if ($SliceId -and $SliceId -cnotin $Journal.Header.Slices.Id) { throw 'Undeclared journal slice.' }
    $withheld = @()
    if ($Reason.Length -gt 240 -or $Reason -match '[\r\n`{}<>]' -or
        @(Find-HighConfidenceSecret $Reason).Count -or
        $Reason -match '(?i)\b(password|token|secret|api[-_]?key|authorization)\s*[:=]') {
        $Reason = '[WITHHELD:non-metadata-or-sensitive]'
        $withheld += 'reason'
    }
    $refs = foreach ($ref in $Reference) {
        if ($ref.Kind -cnotin @('commit', 'evidence', 'artifact', 'usage', 'session', 'decision', 'review', 'pull-request', 'check')) {
            throw 'Journal accepts metadata references, never source, prompts or transcripts.'
        }
        $repo = if ($ref.ContainsKey('Repo')) { [string]$ref.Repo } else { '' }
        if ($repo -and $repo -cnotin $Journal.Header.Repositories.Id) { throw 'Undeclared journal repository.' }
        $value = [string]$ref.Value
        $available = $true
        $azureProject = '^https://dev\.azure\.com/[A-Za-z0-9-]+/[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*'
        $azureRef = ($ref.Kind -ceq 'pull-request' -and $value -cmatch ($azureProject + '/_git/[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*/pullrequest/[1-9][0-9]*$')) -or
            ($ref.Kind -ceq 'check' -and $value -cmatch ($azureProject + '/_build/results\?buildId=[1-9][0-9]*(?:&view=results)?$'))
        $valid = switch ($ref.Kind) {
            commit { $value -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -and [bool]$repo }
            evidence { $value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' }
            session { $value -cmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' }
            'pull-request' { $value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/pull/[1-9][0-9]*$' }
            check { $value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(?:actions/runs|runs)/[1-9][0-9]*$' }
            default { $value -cmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$' }
        }
        if ($azureRef) {
            $value = 'azure:' + [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
                [Text.Encoding]::UTF8.GetBytes($value))).ToLowerInvariant()
        }
        elseif (-not $valid -or @(Find-HighConfidenceSecret $value).Count) {
            $value = '[WITHHELD:invalid-or-sensitive-reference]'
            $available = $false
            $withheld += "reference:$($ref.Kind)"
        }
        elseif ($ref.Kind -cin @('artifact', 'usage', 'decision', 'review')) {
            $target = Join-Path $Journal.Context.PlanPath $value
            $available = Test-Path -LiteralPath $target -PathType Leaf
            if ($available) { Resolve-ConfinedPlanPath -Context $Journal.Context -Path $target | Out-Null }
        }
        [pscustomobject][ordered]@{ Kind = $ref.Kind; Repo = $repo; Value = $value; Available = [bool]$available }
    }
    $body = [pscustomobject][ordered]@{
        RunId = $Journal.Header.RunId; WriterId = $Journal.Header.WriterId; EventId = $EventId
        Kind = $Kind; Outcome = $Outcome; SliceId = $SliceId; Reason = $Reason
        References = @($refs); Withheld = @($withheld)
    }
    if ($null -ne $RuntimeObservation) {
        if ($Kind -cne 'verification' -or $Outcome -cne 'started' -or $SliceId -or
            $null -ne $IntentCheckpoint -or $null -ne $UnattendedDecision -or $null -ne $RequirementDisposition) {
            throw 'Runtime observations require a separate non-evidence verification event.'
        }
        Compare-CiRuntimeIdentity -Original $Journal.Header.Identity -Current $RuntimeObservation -WarningAction SilentlyContinue
        $body | Add-Member -NotePropertyName RuntimeObservation -NotePropertyValue $RuntimeObservation
    }
    if ($null -ne $IntentCheckpoint) {
        if ($Kind -cne 'checkpoint' -or -not $SliceId) { throw 'Checkpoint requires its slice and event kind.' }
        Assert-CiIntentCheckpoint $IntentCheckpoint
        $body | Add-Member -NotePropertyName IntentCheckpoint -NotePropertyValue $IntentCheckpoint
    }
    elseif ($Kind -ceq 'checkpoint') { throw 'Missing intent checkpoint metadata.' }
    if ($null -ne $UnattendedDecision) {
        if ($Journal.Header.PSObject.Properties.Name -cnotcontains 'IssueAdmission' -or
            $Kind -cne 'decision' -or -not $SliceId -or
            $Outcome -cne $(if ($UnattendedDecision.Disposition -ceq 'needs-human') { 'needs-human' } else { 'success' })) {
            throw 'Unattended decision must belong to its issue run and affected slice.'
        }
        Assert-CiIssueMetadata -Decision $UnattendedDecision
        $body | Add-Member -NotePropertyName UnattendedDecision -NotePropertyValue $UnattendedDecision
    }
    if ($null -ne $RequirementDisposition) {
        if ($Journal.Header.Identity.Runtime -ceq 'app' -and
            $Journal.Header.PSObject.Properties.Name -cnotcontains 'IssueAdmission') {
            throw 'Ordinary App decisions belong in assets/unattended-decissions.md, not the journal.'
        }
        if ($Kind -cne 'decision' -or $Outcome -cne 'success' -or -not $SliceId -or
            $null -ne $UnattendedDecision -or $null -ne $IntentCheckpoint) {
            throw 'Requirement disposition requires its own successful decision event.'
        }
        Assert-CiRequirementDisposition -Journal $Journal -SliceId $SliceId -Disposition $RequirementDisposition
        $body | Add-Member -NotePropertyName RequirementDisposition -NotePropertyValue $RequirementDisposition
    }
    $stream = Open-CiJournalStream $Journal
    try {
        $records = @(Get-CiJournalRecords $stream)
        if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $Journal.Header)) {
            throw 'Journal header changed; append refused.'
        }
        $prior = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $EventId)
        if ($prior.Count) {
            $oldBody = $prior[0] | Select-Object RunId, WriterId, EventId, Kind, Outcome, SliceId, Reason, References, Withheld
            if ($prior[0].PSObject.Properties.Name -contains 'IntentCheckpoint') {
                $oldBody | Add-Member -NotePropertyName IntentCheckpoint -NotePropertyValue $prior[0].IntentCheckpoint
            }
            if ($prior[0].PSObject.Properties.Name -contains 'UnattendedDecision') {
                $oldBody | Add-Member -NotePropertyName UnattendedDecision -NotePropertyValue $prior[0].UnattendedDecision
            }
            if ($prior[0].PSObject.Properties.Name -contains 'RequirementDisposition') {
                $oldBody | Add-Member -NotePropertyName RequirementDisposition -NotePropertyValue $prior[0].RequirementDisposition
            }
            if ((ConvertTo-CiJournalJson $oldBody) -cne (ConvertTo-CiJournalJson $body)) {
                throw 'Journal event identity reused with different content.'
            }
            if ($IfNew) { return $null }
            return $prior[0]
        }
        $body | Add-Member -NotePropertyName Sequence -NotePropertyValue $records.Count
        $body | Add-Member -NotePropertyName TimeUtc -NotePropertyValue ([DateTime]::UtcNow.ToString('o'))
        $stream.Position = $stream.Length
        $bytes = $script:utf8.GetBytes((ConvertTo-CiJournalJson $body) + "`n")
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Flush($true)
        if ($SliceId -and $Kind -eq 'dispatch') {
            $Journal.RevisionSet.ActiveSlices = @(@($Journal.RevisionSet.ActiveSlices) + $SliceId | Select-Object -Unique)
        }
        elseif ($SliceId -and $Kind -cin @('integrate', 'refused')) {
            $Journal.RevisionSet.ActiveSlices = @($Journal.RevisionSet.ActiveSlices | Where-Object { $_ -cne $SliceId })
        }
        if ($null -ne $UnattendedDecision -and $Outcome -ceq 'needs-human') {
            $Journal.RevisionSet.BlockedSlices = @(@($Journal.RevisionSet.BlockedSlices) + $SliceId | Select-Object -Unique)
        }
        return $body
    }
    finally { $stream.Dispose() }
}

function Get-CiRequirementMetadata {
    param([object]$Journal)
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $Journal.Header.PlanId
    if ($baseline.BaselineCommit -cne $Journal.Header.CriteriaCommit -or $baseline.Marker -cne $Journal.Header.Marker) {
        throw 'Requirement disposition criteria authority changed.'
    }
    $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot $owner.Root
    Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
}

function Assert-CiRequirementDisposition {
    param([object]$Journal, [string]$SliceId, [object]$Disposition, [object]$Metadata)
    $slice = @($Journal.Header.Slices | Where-Object Id -CEQ $SliceId)
    if ($slice.Count -ne 1 -or $slice[0].StepId -cne $Disposition.StepId) {
        throw 'Requirement disposition does not match the declared slice step.'
    }
    if ($null -eq $Metadata) { $Metadata = Get-CiRequirementMetadata -Journal $Journal }
    Test-PlanRequirementDisposition -Metadata $Metadata -Disposition $Disposition | Out-Null
}

function Get-CiRequirementDisposition {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal)
    $stream = Open-ConfinedPlanFile -Context $Journal.Context -Path $Journal.Path
    try { $records = @(Get-CiJournalRecords $stream) } finally { $stream.Dispose() }
    if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $Journal.Header)) {
        throw 'Requirement disposition journal identity changed.'
    }
    $decisions = @($records | Where-Object { $_.PSObject.Properties.Name -contains 'RequirementDisposition' })
    $ordinaryApp = $Journal.Header.Identity.Runtime -ceq 'app' -and
        $Journal.Header.PSObject.Properties.Name -cnotcontains 'IssueAdmission'
    if ($ordinaryApp) {
        if ($decisions.Count) { throw 'Ordinary App has a competing journal disposition record.' }
        $path = Join-Path $Journal.Context.PlanPath 'assets\unattended-decissions.md'
        if (Test-Path -LiteralPath $path) {
            $stream = Open-ConfinedPlanFile -Context $Journal.Context -Path $path
            try {
                if ($stream.Length -gt 65536) { throw 'App decision record exceeds the bounded metadata limit.' }
                $reader = [IO.StreamReader]::new($stream, $script:utf8)
                try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
            } finally { $stream.Dispose() }
            foreach ($block in [regex]::Matches($text, '(?ms)^```requirement-disposition[ \t]*\r?\n(?<json>.*?)^```[ \t]*\r?$')) {
                $item = $block.Groups['json'].Value | ConvertFrom-Json
                $decisions += [pscustomobject]@{ RequirementDisposition = $item }
            }
            if ([regex]::Matches($text, '(?m)^```requirement-disposition\b').Count -ne $decisions.Count) {
                throw 'App disposition record contains an incomplete block.'
            }
        }
    }
    $latest = @{}
    if ($decisions.Count) { $metadata = Get-CiRequirementMetadata -Journal $Journal }
    foreach ($entry in $decisions) {
        if ($ordinaryApp) {
            Test-PlanRequirementDisposition -Metadata $metadata -Disposition $entry.RequirementDisposition | Out-Null
        }
        else {
            Assert-CiRequirementDisposition -Journal $Journal -SliceId $entry.SliceId -Disposition $entry.RequirementDisposition -Metadata $metadata
        }
        $item = $entry.RequirementDisposition
        $latest["$($item.RequirementId)/$($item.StepId)"] = $item
    }
    return @($latest.Values | Sort-Object StepId, RequirementId)
}

function Get-CiRequirementCompletion {
    [CmdletBinding()]
    param(
        [object]$Journal,
        [hashtable]$TestResult = @{},
        [AllowNull()][object]$ActiveReviewResult,
        [string]$CurrentSource,
        [string[]]$RequestedScope = @(),
        [string]$RepoRoot,
        [string]$PlanReference,
        [object[]]$Disposition = @()
    )
    if (-not $RepoRoot -or -not $PlanReference) {
        if ($null -eq $Journal) { throw 'Requirement completion needs the current repository and plan reference.' }
        $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
        if (-not $RepoRoot) { $RepoRoot = $owner.Root }
        if (-not $PlanReference) { $PlanReference = $Journal.Header.PlanId }
    }
    if ($null -ne $Journal -and -not $PSBoundParameters.ContainsKey('Disposition')) {
        try {
            $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $RepoRoot
            if ($Journal.Header.PlanId -cne $plan.Id -or $Journal.Context.PlanPath -ne $plan.Path) {
                throw 'Journal does not describe the selected current plan.'
            }
            $Disposition = @(Get-CiRequirementDisposition -Journal $Journal)
        }
        catch {
            Write-Warning "Journal choices unavailable: $($_.Exception.Message) Supply current dispositions and evidence; journal history is not authority."
        }
    }
    Get-DirectPlanCompletion -RepoRoot $RepoRoot -PlanReference $PlanReference `
        -Disposition $Disposition -TestResult $TestResult `
        -ActiveReviewResult $ActiveReviewResult -CurrentSource $CurrentSource -RequestedScope $RequestedScope
}

function Add-CiJournalIntegration {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [Parameter(Mandatory)][object]$Result,
        [Parameter(Mandatory)][string]$IntegrationCommit, [Parameter(Mandatory)][string]$EventId,
        [Parameter(Mandatory)][hashtable[]]$EvidenceReference)
    if (-not @($EvidenceReference | Where-Object {
        $_.Kind -ceq 'evidence' -and $_.Value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' -and
        -not @(Find-HighConfidenceSecret $_.Value).Count
    }).Count) {
        throw 'Journal integration is missing current evidence references.'
    }
    Add-CiAcceptedSlice -RevisionSet $Journal.RevisionSet -Result $Result -IntegrationCommit $IntegrationCommit
    try {
        Add-CiJournalEvent -Journal $Journal -EventId $EventId -Kind integrate -Outcome success `
            -SliceId $Result.SliceId -Reason 'Exact checked slice integrated; references are not reusable approval.' `
            -Reference (@(
                @{ Kind = 'commit'; Repo = $Result.Repo; Value = $Result.StartCommit }
                @{ Kind = 'commit'; Repo = $Result.Repo; Value = $Result.ResultCommit }
                @{ Kind = 'commit'; Repo = $Result.Repo; Value = $IntegrationCommit }
            ) + $EvidenceReference)
    }
    catch {
        Write-Warning "Source accepted, but journal append failed: $($_.Exception.Message) Preserve the log and continue from current accepted source and evidence."
    }
}

function Get-CiValidatedJournalIntegrations {
    param([object]$Journal, [object[]]$Records, [switch]$ReadOnly)
    $integrations = @()
    foreach ($entry in @($Records | Select-Object -Skip 1 | Where-Object Kind -CEQ integrate)) {
        $commits = @($entry.References | Where-Object Kind -CEQ commit)
        if ($entry.Outcome -cne 'success' -or $commits.Count -ne 3 -or
            @($commits | Where-Object { -not $_.Available }).Count -or
            -not @($entry.References | Where-Object { $_.Kind -ceq 'evidence' -and $_.Available }).Count) {
            throw 'Journal integration is incomplete or missing evidence; resume refused.'
        }
        $result = [pscustomobject]@{
            SliceId = $entry.SliceId; Repo = $commits[0].Repo; StartCommit = $commits[0].Value
            ResultCommit = $commits[1].Value; IntegrationCommit = $commits[2].Value
        }
        if ($result.Repo -cnotin $Journal.RevisionSet.Repositories.Id -or
            $result.SliceId -cnotin $Journal.RevisionSet.Slices.Id) { throw 'Undeclared journal integration.' }
        if (@($commits | Where-Object Repo -CNE $result.Repo).Count) { throw 'Journal integration repository changed.' }
        $repo = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $result.Repo)[0]
        $slice = @($Journal.RevisionSet.Slices | Where-Object Id -CEQ $result.SliceId)[0]
        $changed = @(& git -C $repo.Root -c core.quotepath=false diff --name-only --no-renames `
            $result.StartCommit $result.ResultCommit)
        if ($LASTEXITCODE -ne 0 -or -not $changed.Count) { throw 'Cannot recover journal slice source scope.' }
        $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot `
            @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0].Root
        $planPath = [IO.Path]::GetRelativePath(
            @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0].Root,
            (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
        if ($result.Repo -ceq $Journal.Header.Owner) {
            if ($plan.IsArchived) {
                $candidates = @($planPath, "docs/implementation-plans/$($plan.FolderName)/plan.md")
                $historicalPaths = @(foreach ($commit in @($result.StartCommit, $result.ResultCommit)) {
                    $tree = @(& git -C $repo.Root -c core.quotepath=false ls-tree $commit -- @candidates)
                    if ($LASTEXITCODE -ne 0 -or $tree.Count -ne 1) {
                        throw "Missing or ambiguous journal plan revision at '$commit'."
                    }
                    if ($tree[0] -cnotmatch '^100(?:644|755) blob (?:[0-9a-f]{40}|[0-9a-f]{64})\t(?<path>.+)$' -or
                        $Matches.path -cnotin $candidates) {
                        throw 'Journal plan revision is not a regular canonical plan file.'
                    }
                    $Matches.path
                })
                if ($historicalPaths[0] -cne $historicalPaths[1]) {
                    throw 'Recovered journal slice moved its plan path.'
                }
                $planPath = $historicalPaths[0]
                if ($ReadOnly -and $Journal.Header.PSObject.Properties.Name -contains 'IssueAdmission' -and
                    $planPath -cne $Journal.Header.IssueAdmission.PlanPath) {
                    throw 'Recovered journal plan path differs from issue admission.'
                }
            }
            $oldText = @(& git -C $repo.Root show "$($result.StartCommit):$planPath")
            if ($LASTEXITCODE -ne 0) { throw 'Missing journal dispatch plan revision.' }
            $newText = @(& git -C $repo.Root show "$($result.ResultCommit):$planPath")
            if ($LASTEXITCODE -ne 0) { throw 'Missing journal result plan revision.' }
            if ($plan.IsArchived) {
                foreach ($text in @(($oldText -join "`n"), ($newText -join "`n"))) {
                    $markers = Get-PlanHeaderMarkers -Content $text
                    $id = if ($markers.PlanId) { $markers.PlanId.ToLowerInvariant() } else { $plan.FolderId }
                    if ($id -cne $Journal.Header.PlanId -or $markers.PlanningConfirmed -cne $Journal.Header.Marker) {
                        throw 'Recovered journal plan identity or criteria marker changed.'
                    }
                }
            }
            $old = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent ($oldText -join "`n")
            $new = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent ($newText -join "`n")
            if (($old.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]') -cne
                ($new.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]')) {
                throw 'Recovered journal slice changed plan content.'
            }
            $completed = @($new.Steps | Where-Object { $_.Id -ceq $slice.StepId -and $_.Status -eq 'x' })
            if ($completed.Count -ne 1 -or
                @($completed[0].After | Where-Object {
                    $dependency = $_
                    -not @($new.Steps | Where-Object { $_.Id -ceq $dependency -and $_.Status -eq 'x' }).Count
                }).Count) {
                throw 'Recovered journal slice has no completed dependency-ready step.'
            }
            for ($i = 0; $i -lt $old.Steps.Count; $i++) {
                if ($old.Steps[$i].Status -ceq $new.Steps[$i].Status) { continue }
                if ($old.Steps[$i].Id -cne $slice.StepId -or $old.Steps[$i].Role -eq 'human' -or
                    $old.Steps[$i].Status -eq 'x' -or $new.Steps[$i].Status -ne 'x') {
                    throw 'Recovered journal slice changed unauthorized checklist progress.'
                }
            }
        }
        foreach ($path in $changed) {
            if ($result.Repo -ceq $Journal.Header.Owner -and $path -ceq $planPath) { continue }
            if (-not @($slice.WritePath | Where-Object {
                $allowed = $_.Replace('\', '/').TrimEnd('/')
                $path -ieq $allowed -or $path.StartsWith("$allowed/", [StringComparison]::OrdinalIgnoreCase)
            }).Count -or ($result.Repo -cne $Journal.Header.Owner -and
                $path.StartsWith('docs/implementation-plans/', [StringComparison]::OrdinalIgnoreCase))) {
                throw 'Recovered journal slice is outside declared source scope.'
            }
        }
        foreach ($reference in @($entry.References | Where-Object Kind -CIn @('artifact', 'usage', 'review'))) {
            if (-not $reference.Available -or
                -not (Test-Path -LiteralPath (Join-Path $Journal.Context.PlanPath $reference.Value))) {
                throw 'Recovered journal integration has missing evidence artifacts.'
            }
            Resolve-ConfinedPlanPath -Context $Journal.Context `
                -Path (Join-Path $Journal.Context.PlanPath $reference.Value) | Out-Null
        }
        $head = @(& git -C $repo.Root rev-parse HEAD)
        if ($LASTEXITCODE -ne 0 -or $head.Count -ne 1) { throw 'Cannot identify journal integration HEAD.' }
        foreach ($pair in @(
            @($repo.Base, $result.StartCommit), @($result.StartCommit, $result.ResultCommit),
            @($result.ResultCommit, $head[0]), @($result.IntegrationCommit, $head[0])
        )) {
            & git -C $repo.Root merge-base --is-ancestor $pair[0] $pair[1]
            if ($LASTEXITCODE -ne 0) { throw 'Journal integration commit ancestry changed.' }
        }
        if (@($slice.Dependencies | Where-Object { $_ -cnotin @($integrations.SliceId) }).Count) {
            throw 'Slice result has a wrong base or missing accepted dependency.'
        }
        $prior = @($integrations | Where-Object SliceId -CEQ $result.SliceId)
        if ($prior.Count -and $prior[0].ResultCommit -cne $result.ResultCommit) {
            throw 'Accepted slice revision changed.'
        }
        if (-not $prior.Count) { $integrations += $result }
    }
    return $integrations
}

function Restore-CiJournalAcceptance {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [switch]$ReadOnly)
    if ($Journal.Header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $Journal.Header.FinalizationOnly) {
        throw 'Finalization-only admission has no accepted slices to restore or live review authority to reconstruct.'
    }
    $Journal.RevisionSet.RequiresJournalReconciliation = $true
    $Journal.RevisionSet.Accepted = @()
    $records = @(Read-CiCoordinationJournal $Journal -ReadOnly:$ReadOnly)
    $active = @()
    foreach ($entry in @($records | Select-Object -Skip 1)) {
        if (-not $entry.SliceId) { continue }
        if ($entry.Kind -ceq 'dispatch') { $active = @($active + $entry.SliceId | Select-Object -Unique) }
        elseif ($entry.Kind -cin @('integrate', 'refused')) {
            $active = @($active | Where-Object { $_ -cne $entry.SliceId })
        }
    }
    $integrations = @(Get-CiValidatedJournalIntegrations -Journal $Journal -Records $records -ReadOnly:$ReadOnly)
    foreach ($result in $integrations) {
        $repo = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $result.Repo)[0]
        $head = @(& git -C $repo.Root rev-parse HEAD)
        if ($LASTEXITCODE -ne 0 -or $head.Count -ne 1) { throw 'Cannot identify journal integration HEAD.' }
        Add-CiAcceptedSlice -RevisionSet $Journal.RevisionSet -Result $result -IntegrationCommit $head[0]
    }
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
    $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot $owner.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    foreach ($slice in $Journal.RevisionSet.Slices) {
        if ($slice.Id -cnotin @($Journal.RevisionSet.Accepted | ForEach-Object SliceId) -and
            @($metadata.Steps | Where-Object { $_.Id -ceq $slice.StepId -and $_.Status -eq 'x' }).Count) {
            throw 'Completed plan step has no accepted journal reference; resume refused.'
        }
    }
    $Journal.RevisionSet.RequiresJournalReconciliation = $false
    $Journal.RevisionSet.ActiveSlices = $active
    $Journal.RevisionSet.BlockedSlices = @($records | Where-Object {
        $_.PSObject.Properties.Name -contains 'UnattendedDecision' -and $_.Outcome -ceq 'needs-human'
    } | ForEach-Object SliceId | Select-Object -Unique)
    [pscustomobject]@{
        Status = 'reconciled'; Accepted = @($Journal.RevisionSet.Accepted); ActiveSlice = $active
        RequiresCurrentEvidenceAndScopeReview = $true
        PendingSlice = @($Journal.Header.Slices.Id | Where-Object {
            $_ -cnotin @($Journal.RevisionSet.Accepted | ForEach-Object SliceId)
        })
    }
}

function Resume-CiCoordinationJournal {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$OwnerRoot, [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][string]$WriterId, [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][hashtable]$RepositoryRoot, [object]$Feedback,
        [AllowEmptyString()][string]$ExpectedBenchmarkModel = '',
        [AllowNull()][object]$ExpectedBenchmarkCandidate,
        [object]$ExpectedBenchmarkSource,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object[]]$ObservationalEvidence = @(),
        [AllowNull()][object]$ExpectedObservationalPilot,
        [object]$ActiveContext)
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $OwnerRoot
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $OwnerRoot
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $stream = Open-ConfinedPlanFile -Context $context -Path $path
    try { $records = @(Get-CiJournalRecords $stream) } finally { $stream.Dispose() }
    $header = $records[0]
    $headerMode = $header.PSObject.Properties.Name -contains 'ObservationalPilot' -and
        $header.ObservationalPilot -is [bool] -and $header.ObservationalPilot
    if ($PSBoundParameters.ContainsKey('ExpectedObservationalPilot')) {
        if ($ExpectedObservationalPilot -isnot [bool]) {
            throw 'ExpectedObservationalPilot must be Boolean.'
        }
        if ([bool]$ExpectedObservationalPilot -ne [bool]$headerMode) {
            throw 'ObservationalPilot context is missing or contradicts the admitted selection.'
        }
    } elseif ($headerMode) {
        throw 'ObservationalPilot resume requires an independently retained expected selection.'
    }
    $benchmarkModel = Get-CiBenchmarkModel -RunContext $header
    if ($benchmarkModel -cne $ExpectedBenchmarkModel) {
        throw 'Benchmark model context is missing or contradicts the admitted selection.'
    }
    $candidate = Test-CiBenchmarkCandidate -RunContext $header `
        -ExpectedBenchmarkCandidate $ExpectedBenchmarkCandidate
    $sourceArguments = @{ RequiredOrigin = $RequiredOrigin; ObservedOrigin = $ObservedOrigin }
    if ($null -ne (Get-CiBenchmarkSource $header) -or $null -ne $ExpectedBenchmarkSource) {
        $sourceArguments = @{
            ProjectRoot = $OwnerRoot
            ExpectedHead = (& git -C $OwnerRoot rev-parse HEAD)
            RequiredOrigin = $RequiredOrigin
            ObservedOrigin = $ObservedOrigin
        }
        if ($LASTEXITCODE -ne 0) { throw 'Cannot identify benchmark resume worktree HEAD.' }
    }
    $source = Test-CiBenchmarkSource -RunContext $header -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -CanaryEvidence $CanaryEvidence -ObservationalEvidence $ObservationalEvidence -ActiveContext $ActiveContext @sourceArguments
    if ($header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $header.FinalizationOnly) {
        throw 'Finalization-only admission cannot resume from journal history or reconstruct live review authority.'
    }
    if ($RepositoryRoot.Count -ne $header.Repositories.Count -or
        @($RepositoryRoot.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        (Resolve-Path -LiteralPath $RepositoryRoot[$header.Owner]).Path -ne (Resolve-Path -LiteralPath $OwnerRoot).Path) {
        throw 'Resume requires the exact declared repository roots and criteria owner.'
    }
    $repositories = @($header.Repositories | ForEach-Object {
        @{ Id = $_.Id; Root = $RepositoryRoot[$_.Id]; Branch = $_.Branch; Base = $_.Base }
    })
    $slices = @($header.Slices | ForEach-Object {
        @{ Id = $_.Id; StepId = $_.StepId; Repo = $_.Repo; Dependencies = @($_.Dependencies)
            WritePath = @($_.WritePath); InterfaceOwner = $_.InterfaceOwner; Verification = @($_.Verification) }
    })
    $modelArgument = @{}
    if ($benchmarkModel) { $modelArgument.BenchmarkModel = $benchmarkModel }
    if ($candidate) { $modelArgument.BenchmarkCandidate = $candidate }
    if ($source) {
        $modelArgument.BenchmarkSource = $source
        $modelArgument.RequiredOrigin = $RequiredOrigin
        $modelArgument.ObservedOrigin = $ObservedOrigin
        $modelArgument.CanaryEvidence = $CanaryEvidence
        $modelArgument.ObservationalEvidence = $ObservationalEvidence
        $modelArgument.ActiveContext = $ActiveContext
        if ($header.PSObject.Properties.Name -contains 'ObservationalPilot' -and $header.ObservationalPilot) {
            $modelArgument.ObservationalPilot = $true
        }
    }
    $set = New-CiRevisionSet -Owner $header.Owner -PlanReference $PlanReference -Repository $repositories `
        -Slice $slices -Verification $header.Verification -Resume @modelArgument
    Compare-CiRuntimeIdentity -Original $header.Identity -Current $Identity
    if ($source -and ($Identity.NativeRevision -cne $source.Revision -or
        $Identity.NativePayloadSha256 -cne $source.PayloadSha256)) {
        throw 'Benchmark journal runtime identity does not match the projected source.'
    }
    $journal = Open-CiCoordinationJournal -RevisionSet $set -RunId $RunId -WriterId $WriterId -Identity $header.Identity `
        -Feedback $Feedback -ExpectedBenchmarkModel $ExpectedBenchmarkModel `
        -ExpectedBenchmarkCandidate $ExpectedBenchmarkCandidate `
        -ExpectedBenchmarkSource $ExpectedBenchmarkSource -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin `
        -CanaryEvidence $CanaryEvidence -ObservationalEvidence $ObservationalEvidence `
        -ExpectedObservationalPilot $(if ($headerMode) { $true } elseif ($PSBoundParameters.ContainsKey('ExpectedObservationalPilot')) { [bool]$ExpectedObservationalPilot } else { $false }) `
        -ActiveContext $ActiveContext -Resume -DeclarationOnly
    Restore-CiJournalAcceptance $journal | Out-Null
    if (-not $plan.IsArchived) { Add-CiRuntimeObservation -Journal $journal -Identity $Identity }
    else { Compare-CiRuntimeIdentity -Original $header.Identity -Current $Identity }
    return $journal
}

function Close-CiJournalHistory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$OwnerRoot,
        [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][hashtable]$RepositoryRoot,
        [Parameter(Mandatory)][string]$SliceId,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$EventId,
        [Parameter(Mandatory)][string]$Reason,
        [Parameter(Mandatory)][ValidatePattern('^(?:[0-9a-f]{40}|[0-9a-f]{64})$')][string]$SourceCommit,
        [Parameter(Mandatory)][ValidatePattern('^(?:[0-9a-f]{40}|[0-9a-f]{64})$')][string]$CompletionCommit,
        [hashtable[]]$Reference = @()
    )
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $OwnerRoot
    if ($plan.IsArchived) { throw 'Archived journals are read-only.' }
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $OwnerRoot
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $stream = Open-ConfinedPlanFile -Context $context -Path $path
    try { $records = @(Get-CiJournalRecords $stream) } finally { $stream.Dispose() }
    $header = $records[0]
    if ($header.RunId -cne $RunId -or $header.WriterId -cne $WriterId -or
        $header.PlanId -cne $plan.Id -or $header.Identity.Runtime -cne 'app' -or
        @($header.PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('Schema', 'RunId', 'WriterId', 'PlanId', 'CriteriaCommit', 'Marker',
                'Identity', 'Owner', 'Repositories', 'Slices', 'Verification', 'Feedback')
        }).Count) {
        throw 'History closeout requires the original ordinary App run and writer.'
    }
    Compare-CiRuntimeIdentity -Original $header.Identity -Current $Identity
    $prior = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $EventId)
    if (@($records | Select-Object -Skip 1 | Where-Object {
        $_.Kind -ceq 'terminal' -and $_.Outcome -ceq 'refused' -and
        $_.SliceId -ceq $SliceId -and $_.EventId -cne $EventId
    }).Count) {
        throw 'A different terminal refusal already exists for this slice.'
    }
    if ($prior.Count -and ($prior[0].Kind -cne 'terminal' -or $prior[0].Outcome -cne 'refused' -or
        $prior[0].SliceId -cne $SliceId -or $prior[0].Reason -cne $Reason -or
        $prior[0].References.Count -lt 2 -or $prior[0].References[0].Value -cne $SourceCommit -or
        $prior[0].References[1].Value -cne $CompletionCommit)) {
        throw 'Journal event identity reused with different content.'
    }
    $relative = [IO.Path]::GetRelativePath((Resolve-Path -LiteralPath $OwnerRoot).Path, $path).Replace('\', '/')
    $ownerStatus = @(& git -C $OwnerRoot status --porcelain=v1 --untracked-files=all)
    if ($LASTEXITCODE -ne 0 -or ($ownerStatus.Count -and
        ($prior.Count -ne 1 -or $ownerStatus.Count -ne 1 -or $ownerStatus[0] -cne " M $relative"))) {
        throw 'History closeout requires clean source and index.'
    }
    foreach ($commit in @($SourceCommit, $CompletionCommit)) {
        & git -C $OwnerRoot cat-file -e "${commit}^{commit}" 2>$null
        if ($LASTEXITCODE -ne 0) { throw 'Closeout commit reference is unavailable or unrelated.' }
    }
    foreach ($ref in $Reference) {
        if ($ref.Kind -cin @('artifact', 'usage', 'review', 'decision')) {
            if ($ref.Value -cnotmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$') {
                throw 'Invalid closeout artifact reference.'
            }
            Resolve-ConfinedPlanPath -Context $context -Path (Join-Path $plan.Path $ref.Value) -PathType Leaf | Out-Null
        }
    }
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $OwnerRoot -PlanReference $PlanReference
    if ($baseline.BaselineCommit -cne $header.CriteriaCommit -or $baseline.Marker -cne $header.Marker) {
        throw 'Journal criteria authority changed.'
    }
    if (-not $header.Repositories.Count -or -not $header.Slices.Count -or -not $header.Verification.Count -or
        $RepositoryRoot.Count -ne $header.Repositories.Count -or
        @($RepositoryRoot.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        $header.Owner -cnotin $header.Repositories.Id -or
        @($header.Repositories.Id | Select-Object -Unique).Count -ne $header.Repositories.Count) {
        throw 'History closeout requires the exact declared repository roots.'
    }
    $repositories = @(foreach ($entry in $header.Repositories) {
        if ($entry.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or
            $entry.Base -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or -not $entry.Branch) {
            throw 'Invalid journal repository declaration.'
        }
        $root = (Resolve-Path -LiteralPath $RepositoryRoot[$entry.Id]).Path
        $top = @(& git -C $root rev-parse --show-toplevel)
        if ($LASTEXITCODE -ne 0 -or $top.Count -ne 1 -or (Resolve-Path -LiteralPath $top[0]).Path -ne $root) {
            throw 'History closeout requires repository worktree roots.'
        }
        $branch = @(& git -C $root symbolic-ref --short HEAD)
        if ($LASTEXITCODE -ne 0 -or $branch.Count -ne 1 -or $branch[0] -cne $entry.Branch) {
            throw 'Coordination integration branch changed.'
        }
        & git -C $root merge-base --is-ancestor $entry.Base HEAD
        if ($LASTEXITCODE -ne 0) { throw 'Journal repository base is unrelated to HEAD.' }
        [pscustomobject]@{ Id = $entry.Id; Root = $root; Branch = $entry.Branch; Base = $entry.Base }
    })
    if (@($repositories.Root | Select-Object -Unique).Count -ne $repositories.Count -or
        (Resolve-Path -LiteralPath $OwnerRoot).Path -ne @($repositories | Where-Object Id -CEQ $header.Owner)[0].Root) {
        throw 'History closeout requires unique roots and the declared owner.'
    }
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $OwnerRoot
    if (@($header.Slices.Id | Select-Object -Unique).Count -ne $header.Slices.Count -or
        @($header.Slices.StepId | Select-Object -Unique).Count -ne $header.Slices.Count -or
        @($header.Verification | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count) {
        throw 'Invalid journal slice declaration.'
    }
    foreach ($slice in $header.Slices) {
        $steps = @($metadata.Steps | Where-Object Id -CEQ $slice.StepId)
        if ($slice.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or
            $slice.Repo -cnotin $repositories.Id -or $slice.InterfaceOwner -cnotin $repositories.Id -or
            $steps.Count -ne 1 -or $steps[0].Role -eq 'human' -or -not $slice.WritePath.Count -or
            -not $slice.Verification.Count -or
            @($slice.Verification | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count) {
            throw 'Invalid journal slice declaration.'
        }
        foreach ($item in $slice.WritePath) {
            if ($item -notmatch '^[A-Za-z0-9_.-]+(?:[/\\][A-Za-z0-9_.-]+)*$' -or
                $item.Split(@('/', '\')) -contains '..' -or $item -eq '.') {
                throw 'Invalid journal write path.'
            }
        }
        foreach ($dependency in $slice.Dependencies) {
            if ($dependency -ceq $slice.Id -or $dependency -cnotin $header.Slices.Id) {
                throw 'Invalid journal slice dependency.'
            }
        }
        foreach ($dependency in $steps[0].After) {
            $prerequisite = @($metadata.Steps | Where-Object Id -CEQ $dependency)
            if ($prerequisite.Count -ne 1 -or ($prerequisite[0].Status -ne 'x' -and
                $prerequisite[0].Role -ne 'human' -and
                -not @($header.Slices | Where-Object { $_.StepId -ceq $dependency -and $_.Id -cin $slice.Dependencies }).Count)) {
                throw 'Slice omits an unfinished plan prerequisite.'
            }
        }
    }
    $remaining = @($header.Slices)
    $ordered = @()
    while ($remaining.Count) {
        $ready = @($remaining | Where-Object { -not @($_.Dependencies | Where-Object { $_ -cnotin $ordered }).Count })
        if (-not $ready.Count) { throw 'Coordination slice dependencies contain a cycle.' }
        $ordered += $ready.Id
        $remaining = @($remaining | Where-Object Id -CNotIn $ordered)
    }
    $target = @($header.Slices | Where-Object Id -CEQ $SliceId)
    if ($target.Count -ne 1 -or $target[0].Repo -cne $header.Owner -or
        -not @($metadata.Steps | Where-Object { $_.Id -ceq $target[0].StepId -and $_.Status -eq 'x' }).Count) {
        throw 'History closeout requires an owner-completed declared slice.'
    }
    $targetStep = @($metadata.Steps | Where-Object Id -CEQ $target[0].StepId)[0]
    foreach ($dependency in $targetStep.After) {
        if (-not @($metadata.Steps | Where-Object { $_.Id -ceq $dependency -and $_.Status -eq 'x' }).Count) {
            throw 'History closeout cannot bypass an unfinished prerequisite.'
        }
    }
    if ([string]::IsNullOrWhiteSpace($Reason) -or $Reason.Length -gt 240 -or $Reason -match '[\r\n`{}<>]' -or
        @(Find-HighConfidenceSecret $Reason).Count -or
        $Reason -match '(?i)\b(password|token|secret|api[-_]?key|authorization)\s*[:=]') {
        throw 'History closeout requires a bounded non-sensitive reason.'
    }
    foreach ($repo in $repositories) {
        $status = @(& git -C $repo.Root status --porcelain=v1 --untracked-files=all)
        if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect history closeout worktree.' }
        if ($status.Count) {
            if ($repo.Id -cne $header.Owner -or $prior.Count -ne 1 -or
                $status.Count -ne 1 -or $status[0] -cne " M $relative" -or
                $records[-1].EventId -cne $EventId) {
                throw 'History closeout requires clean source and index.'
            }
            $committed = @(& git -C $repo.Root show "HEAD:$relative")
            if ($LASTEXITCODE -ne 0) { throw 'Missing committed journal prefix.' }
            $committedText = ($committed -join "`n") + "`n"
            $currentText = [IO.File]::ReadAllText($path, $script:utf8)
            if (-not $currentText.StartsWith($committedText, [StringComparison]::Ordinal)) {
                throw 'Uncommitted journal differs from the exact closeout append.'
            }
            $tail = $currentText.Substring($committedText.Length)
            if (-not $tail.EndsWith("`n", [StringComparison]::Ordinal) -or
                $tail.Substring(0, $tail.Length - 1).Contains("`n")) {
                throw 'Uncommitted journal differs from the exact closeout append.'
            }
        }
    }
    $history = [pscustomobject]@{ Repositories = $repositories; Slices = @($header.Slices) }
    $journal = [pscustomobject]@{ Path = $path; Context = $context; Header = $header; RevisionSet = $history }
    $integrations = @(Get-CiValidatedJournalIntegrations -Journal $journal -Records $records)
    if ($SliceId -cin @($integrations | ForEach-Object SliceId) -or
        @($target[0].Dependencies | Where-Object { $_ -cnotin @($integrations | ForEach-Object SliceId) }).Count) {
        throw 'History closeout requires an unaccepted slice with accepted prerequisites.'
    }
    foreach ($slice in $header.Slices) {
        if ($slice.Id -cne $SliceId -and $slice.Id -cnotin @($integrations | ForEach-Object SliceId) -and
            @($metadata.Steps | Where-Object { $_.Id -ceq $slice.StepId -and $_.Status -eq 'x' }).Count) {
            throw 'Another completed plan step has no accepted journal reference.'
        }
    }
    $repo = @($repositories | Where-Object Id -CEQ $target[0].Repo)[0]
    foreach ($pair in @(@($repo.Base, $SourceCommit), @($SourceCommit, $CompletionCommit), @($CompletionCommit, 'HEAD'))) {
        & git -C $repo.Root merge-base --is-ancestor $pair[0] $pair[1]
        if ($LASTEXITCODE -ne 0) { throw 'Closeout commit reference is unavailable or unrelated.' }
    }
    & git -C $repo.Root diff --quiet $SourceCommit HEAD -- @($target[0].WritePath)
    if ($LASTEXITCODE -ne 0) { throw 'Closeout product source changed after the declared source commit.' }
    $planPath = [IO.Path]::GetRelativePath($repo.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
    $completedText = @(& git -C $repo.Root show "${CompletionCommit}:$planPath")
    if ($LASTEXITCODE -ne 0) { throw 'Completion commit lacks the owner plan.' }
    $completed = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent ($completedText -join "`n")
    if (-not @($completed.Steps | Where-Object { $_.Id -ceq $target[0].StepId -and $_.Status -eq 'x' }).Count) {
        throw 'Completion commit does not contain the completed owner step.'
    }
    foreach ($ref in $Reference) {
        if ($ref.Kind -ceq 'commit') {
            if ($ref.Repo -cnotin $repositories.Id -or $ref.Value -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
                throw 'Invalid closeout commit reference.'
            }
            $refRepo = @($repositories | Where-Object Id -CEQ $ref.Repo)[0]
            & git -C $refRepo.Root merge-base --is-ancestor $refRepo.Base $ref.Value
            if ($LASTEXITCODE -ne 0) { throw 'Closeout commit reference is unavailable or unrelated.' }
            & git -C $refRepo.Root merge-base --is-ancestor $ref.Value HEAD
            if ($LASTEXITCODE -ne 0) { throw 'Closeout commit reference is unavailable or unrelated.' }
        }
        elseif ($ref.Kind -cin @('artifact', 'usage', 'review', 'decision')) {
            if ($ref.Value -cnotmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$') {
                throw 'Invalid closeout artifact reference.'
            }
            Resolve-ConfinedPlanPath -Context $context -Path (Join-Path $plan.Path $ref.Value) -PathType Leaf | Out-Null
        }
        else { throw 'History closeout accepts only commit and plan artifact references.' }
    }
    $refs = @(
        @{ Kind = 'commit'; Repo = $repo.Id; Value = $SourceCommit }
        @{ Kind = 'commit'; Repo = $repo.Id; Value = $CompletionCommit }
    ) + $Reference
    Add-CiJournalEvent -Journal $journal -EventId $EventId -Kind terminal -Outcome refused `
        -SliceId $SliceId -Reason $Reason -Reference $refs | Out-Null
    [pscustomobject]@{ Status = 'closed-history-only'; RunId = $RunId; EventId = $EventId }
}

Export-ModuleMember -Function Get-CiRuntimeIdentity, Open-CiCoordinationJournal, Read-CiCoordinationJournal,
    Add-CiJournalEvent, Add-CiJournalIntegration, Restore-CiJournalAcceptance, Resume-CiCoordinationJournal,
    Read-CiJournalTransport, Get-CiRequirementDisposition, Get-CiRequirementCompletion,
    Compare-CiRuntimeIdentity, Add-CiRuntimeObservation, Confirm-CiRuntimeAwareness, Close-CiJournalHistory
