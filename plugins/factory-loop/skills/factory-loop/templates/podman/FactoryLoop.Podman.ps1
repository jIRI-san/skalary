#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Domain,
    [Parameter(Mandatory)][string]$Action,
    [Parameter(Mandatory)][string]$OperationId,
    [Parameter(Mandatory)][string]$PayloadJson
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$config = Get-Content -LiteralPath (Join-Path $root '.factory-loop/factory-loop.json') -Raw |
    ConvertFrom-Json -AsHashtable
$delivery = $config.testDelivery
$target = $delivery.target
$inputData = ConvertFrom-Json $PayloadJson -AsHashtable

if ($Domain -ceq 'pull-request') {
    if ($Action -cnotin @('reconcile', 'open', 'checks') -and
        ($Action -cne 'read' -or $inputData.environment -cne 'test')) {
        throw 'Podman starter does not dispatch this PR action.'
    }
    & (Join-Path $root $delivery.pullRequestCommand) -Domain $Domain -Action $Action `
        -OperationId $OperationId -PayloadJson $PayloadJson
    return
}
if ($inputData.environment -cne 'test' -or $delivery.environment -cne 'test' -or
    $delivery.runtime -cne 'podman' -or $inputData.runtime -cne 'podman' -or
    $inputData.workload -cne $delivery.workload -or
    "$Domain/$Action" -cnotin @('deployment/trigger', 'deployment/reconcile', 'deployment/read',
        'acceptance/run', 'telemetry/query')) {
    throw 'Podman starter supports only the selected test-delivery actions.'
}
foreach ($key in 'mode', 'connection', 'uri', 'machine', 'host', 'rootless', 'socketPath', 'graphRoot') {
    if (-not $inputData.target.Contains($key) -or $inputData.target[$key] -cne $target[$key]) {
        throw 'Podman target does not match the admitted payload.'
    }
}
if ($inputData.artifactDigest -cnotmatch '^[0-9a-f]{64}$' -or
    $inputData.deploymentOperationId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.:-]{1,199}$') {
    throw 'Podman requires the bound application digest and deployment operation.'
}
[string[]]$runtimeArgs = switch -CaseSensitive ($target.mode) {
    'local' {
        if ($target.connection -or $target.uri -or $target.machine) { throw 'Conflicting local Podman target.' }
        '--remote=false'
    }
    'connection' {
        if ([string]::IsNullOrWhiteSpace($target.connection) -or [string]::IsNullOrWhiteSpace($target.uri)) {
            throw 'Podman requires the explicitly selected connection and URI.'
        }
        '--remote=true'; '--connection'; $target.connection
    }
    default { throw 'No explicit Podman runtime selected.' }
}

function Invoke-Podman {
    param([string[]]$Arguments, [switch]$HostConfiguration)
    $rows = [Collections.Generic.List[string]]::new()
    $oversize = $false
    [string[]]$prefix = if ($HostConfiguration) { '--remote=false' } else { $runtimeArgs }
    podman @prefix @Arguments 2>&1 | ForEach-Object {
        if ($rows.Count -ge 257 -or ([string]$_).Length -gt 32768) { $oversize = $true }
        else { $rows.Add([string]$_) }
    }
    if ($LASTEXITCODE -ne 0 -or $oversize) {
        throw "Podman $($Arguments[0]) failed or returned oversized output; inspect local runtime access or coverage."
    }
    return ,($rows.ToArray())
}

function Assert-PodmanTarget {
    if ($target.mode -ceq 'connection') {
        $connections = (Invoke-Podman @('system', 'connection', 'list', '--format=json') -HostConfiguration) -join "`n" |
            ConvertFrom-Json -AsHashtable
        $selected = @($connections | Where-Object Name -CEQ $target.connection)
        if ($selected.Count -ne 1 -or $selected[0].URI -cne $target.uri) {
            throw 'Podman connection URI changed or is ambiguous.'
        }
        if ($target.machine) {
            $machines = (Invoke-Podman @('machine', 'inspect', $target.machine) -HostConfiguration) -join "`n" |
                ConvertFrom-Json -AsHashtable
            $machine = @($machines)
            $uri = [uri]$target.uri
            if ($machine.Count -ne 1 -or $machine[0].Name -cne $target.machine -or
                $machine[0].State -cne 'running' -or $machine[0].Rootful -isnot [bool] -or
                $machine[0].Rootful -eq $target.rootless -or $uri.Scheme -cne 'ssh' -or
                $uri.Host -cnotin @('127.0.0.1', 'localhost', '[::1]') -or
                $uri.Port -ne $machine[0].SSHConfig.Port -or
                $uri.UserInfo -cne $(if ($target.rootless) { $machine[0].SSHConfig.RemoteUsername } else { 'root' })) {
                throw 'Podman machine is unavailable or does not bind the selected connection/execution identity.'
            }
        }
    }
    $info = (Invoke-Podman @('info', '--format=json')) -join "`n" | ConvertFrom-Json -AsHashtable
    if ($info.host.hostname -cne $target.host -or $info.host.security.rootless -isnot [bool] -or
        $info.host.security.rootless -cne $target.rootless -or
        $info.host.remoteSocket.path -cne $target.socketPath -or $info.store.graphRoot -cne $target.graphRoot) {
        throw 'Podman host, storage, socket or rootless/rootful identity differs from the selected target.'
    }
}

function ConvertTo-PodmanImageId {
    param([string]$Value)
    if ($Value -cmatch '^(?:sha256:)?([0-9a-f]{64})$') { return "sha256:$($Matches[1])" }
    throw 'Podman did not return a full immutable image ID.'
}

function Read-PodmanIdentity {
    param([string]$Kind, [string]$Id)
    $rows = Invoke-Podman @($Kind, 'inspect', '--format', '{{json .}}', $Id)
    if ($rows.Count -ne 1) { throw 'Podman inspection did not identify one exact object.' }
    return ConvertFrom-Json $rows[0] -AsHashtable -Depth 20
}

function Assert-PodmanContainer {
    param([string]$Id)
    if ($Id -cnotmatch '^[0-9a-f]{64}$') { throw 'Podman did not identify a full container ID.' }
    $container = Read-PodmanIdentity container $Id
    if ($container.Id -cne $Id -or $container.Name -cne $delivery.workload -or
        (ConvertTo-PodmanImageId $container.Image) -cne $inputData.imageId -or
        $container.Config.Labels.'factory.operation' -cne $inputData.deploymentOperationId -or
        $container.Config.Labels.'factory.artifact' -cne $inputData.artifactDigest -or
        $container.State.Status -cne 'running' -or $container.RestartCount -ne 0 -or
        -not $container.NetworkSettings.Networks.Contains($delivery.network)) {
        throw 'Podman workload, operation, network or actual running image does not match the test deployment.'
    }
    return $container
}

function Find-PodmanContainer {
    $ids = Invoke-Podman @('container', 'ls', '-aq', '--no-trunc', '--filter',
        "label=factory.operation=$($inputData.deploymentOperationId)")
    $name = [regex]::Escape([string]$delivery.workload)
    $named = Invoke-Podman @('container', 'ls', '-aq', '--no-trunc', '--filter', "name=^$name`$")
    $matches = @(@($ids; $named) | Where-Object { $_ } | Sort-Object -Unique)
    if ($matches.Count -gt 1) { throw 'Podman workload or operation has conflicting resource identities.' }
    if (-not $matches.Count) { return $null }
    return Assert-PodmanContainer $matches[0]
}

function ConvertTo-PodmanUtc {
    param($Value)
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    if ($Value -isnot [string] -or $Value -cnotmatch 'T\d\d:\d\d:\d\d(?:\.\d{1,9})?(?:Z|[+-]\d\d:\d\d)$') {
        throw 'Podman observation timestamp is malformed or lacks its timezone.'
    }
    return [datetimeoffset]::Parse($Value, [cultureinfo]::InvariantCulture).UtcDateTime
}

Assert-PodmanTarget
$binding = @{}
foreach ($key in 'runtime', 'target', 'workload', 'environment', 'sourceSha', 'mergeCommit', 'artifactDigest') {
    $binding[$key] = $inputData[$key]
}
$status = 'ok'
$providerId = 'podman:target'
$data = @{ binding = $binding }

if ($Domain -ceq 'deployment' -and $Action -ceq 'trigger' -and $inputData.phase -ceq 'build') {
    $artifact = Join-Path (Join-Path $root '.factory-loop/artifacts') $inputData.artifactDigest
    $containerfile = Join-Path $artifact 'Containerfile'
    if ([IO.Path]::GetFullPath($artifact) -cne [IO.Path]::GetFullPath($inputData.artifactPath) -or
        -not (Test-Path -LiteralPath $containerfile -PathType Leaf)) {
        throw 'Podman build requires a Containerfile in the verified merge artifact.'
    }
    $iid = [IO.Path]::GetTempFileName()
    try {
        [void](Invoke-Podman @('build', '--quiet', '--pull=never', '--iidfile', $iid, '--file', $containerfile, $artifact))
        $image = ConvertTo-PodmanImageId (Get-Content -LiteralPath $iid -Raw).Trim()
        if ((ConvertTo-PodmanImageId (Read-PodmanIdentity image $image).Id) -cne $image) {
            throw 'Podman build did not yield an inspectable immutable image ID.'
        }
        $providerId = $binding.imageId = $image
    }
    finally { Remove-Item -LiteralPath $iid -Force }
}
else {
    if ($inputData.imageId -cnotmatch '^sha256:[0-9a-f]{64}$') { throw 'Podman requires the immutable build image ID.' }
    $binding.imageId = $inputData.imageId
    $container = if ($Domain -ceq 'deployment' -and $Action -cin @('trigger', 'reconcile')) {
        Find-PodmanContainer
    } else { Assert-PodmanContainer $inputData.deploymentId }
    if ($Domain -ceq 'deployment' -and $Action -ceq 'trigger') {
        if ($OperationId -cne $inputData.deploymentOperationId -or $inputData.phase -cne 'deploy' -or $container) {
            throw 'Podman create requires current absence for the exact deployment operation.'
        }
        Assert-PodmanTarget
        $created = Invoke-Podman @('run', '--detach', '--pull=never', '--restart=no', '--name', $delivery.workload,
            '--network', $delivery.network, '--memory', "$($delivery.memoryMiB)m",
            '--cpus', ([string]::Format([cultureinfo]::InvariantCulture, '{0}', $delivery.cpus)),
            '--pids-limit', [string]$delivery.pidsLimit, '--log-driver=k8s-file', '--log-opt=max-size=-1',
            '--label', "factory.operation=$OperationId", '--label', "factory.artifact=$($inputData.artifactDigest)",
            $inputData.imageId)
        if ($created.Count -ne 1) { throw 'Podman create did not return one container ID.' }
        $container = Assert-PodmanContainer $created[0]
    }
    if ($Action -ceq 'reconcile') {
        $data.authoritative = $true
        if (-not $container) { $status = 'not-found' }
    }
    if ($container) { $providerId = $binding.deploymentId = $container.Id }

    if ($Domain -ceq 'acceptance') {
        $output = @(& (Join-Path $root $delivery.acceptanceCommand) -PayloadJson $PayloadJson)
        if ($output.Count -ne 1 -or $output[0] -isnot [string] -or $output[0].Length -gt 4096) {
            throw 'Podman acceptance must return one bounded functional result.'
        }
        $verdict = ConvertFrom-Json $output[0] -AsHashtable
        if ($verdict.deploymentId -cne $container.Id -or $verdict.imageId -cne $inputData.imageId -or
            (Assert-PodmanContainer $container.Id).State.StartedAt -cne $container.State.StartedAt) {
            throw 'Podman acceptance returned a stale or different container/image.'
        }
        $data.acceptance = @{ scenario = $verdict.scenario; expected = $verdict.expected; actual = $verdict.actual }
    }
    elseif ($Domain -ceq 'telemetry') {
        $from = ConvertTo-PodmanUtc $inputData.fromUtc
        $through = ConvertTo-PodmanUtc $inputData.throughUtc
        $logs = $container.HostConfig.LogConfig
        if ($from -ge $through -or $through -gt [datetime]::UtcNow -or
            (ConvertTo-PodmanUtc $container.State.StartedAt) -gt $from -or
            $logs.Type -cne 'k8s-file' -or $logs.Size -cne '-1B') {
            throw 'Podman observation requires the same continuously running container and unrotated k8s-file history.'
        }
        $rows = Invoke-Podman @('logs', '--timestamps', '--tail', '257', $container.Id)
        if ($rows.Count -lt 2 -or $rows.Count -ge 257 -or
            (Assert-PodmanContainer $container.Id).State.StartedAt -cne $container.State.StartedAt) {
            throw 'Podman logs are missing, capped or no longer identify the same instance.'
        }
        $first = $null
        $last = $null
        $events = [Collections.Generic.List[object]]::new()
        foreach ($row in $rows) {
            if ($row -cnotmatch '^(\S+) ([A-Za-z0-9_.:-]{1,80})$') { throw 'Podman log signal is malformed or unknown.' }
            $timestamp = ConvertTo-PodmanUtc $Matches[1]
            $signal = $delivery.signals[$Matches[2]]
            if ($signal -cnotin @('ok', 'failed', 'error', 'critical') -or ($last -and $timestamp -lt $last)) {
                throw 'Podman log signal is unmapped or history is out of order.'
            }
            if (-not $first) { $first = $timestamp }
            $last = $timestamp
            if ($timestamp -ge $from -and $timestamp -le $through) {
                $events.Add(@{
                    status = if ($signal -ceq 'critical') { 'ok' } else { $signal }
                    severity = if ($signal -ceq 'critical') { 'critical' } else { 'info' }
                })
            }
        }
        if ($first -gt $from -or $last -lt $through -or $last -gt [datetime]::UtcNow) {
            throw 'Podman log history does not bound the requested window.'
        }
        $data.covered = $true
        $data.observedFromUtc = $first.ToString('o')
        $data.observedThroughUtc = $last.ToString('o')
        $data.instances = @($container.Id)
        $data.events = $events.ToArray()
    }
}
Assert-PodmanTarget
@{
    schemaVersion = 1; domain = $Domain; action = $Action; operationId = $OperationId
    status = $status; providerId = $providerId; data = $data
} | ConvertTo-Json -Compress -Depth 14
