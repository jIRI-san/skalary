param([string[]]$Arguments)

$ErrorActionPreference = 'Stop'
$global:LASTEXITCODE = 0
$root = $global:FactoryPodmanFixtureRoot
$fixture = Join-Path $root '.factory-loop/podman-fixture.json'
$state = Get-Content -LiteralPath $fixture -Raw | ConvertFrom-Json -AsHashtable -Depth 20
$target = (Get-Content (Join-Path $root '.factory-loop/factory-loop.json') -Raw | ConvertFrom-Json).testDelivery.target
if ($Arguments[0] -ceq '--remote=true' -and $Arguments[1] -ceq '--connection' -and
    $Arguments[2] -ceq 'fixture-connection') {
    $command = $Arguments[3..($Arguments.Count - 1)]
}
elseif ($Arguments[0] -ceq '--remote=false') {
    $command = $Arguments[1..($Arguments.Count - 1)]
    if ($target.mode -ceq 'connection' -and $command[0] -cnotin @('system', 'machine')) {
        throw 'Remote fixture refuses an accidental local runtime operation.'
    }
}
else { throw 'Fixture requires actual Podman explicit local/connection flags.' }
$state.calls += ,$command
function Save-State {
    $state | ConvertTo-Json -Depth 20 -Compress | Set-Content -LiteralPath $fixture -NoNewline
}
Save-State
$image = 'sha256:' + ('a' * 64)
$id = 'b' * 64
switch ($command[0]) {
    'system' {
        if (($command -join ' ') -cne 'system connection list --format=json') { throw 'Unexpected system operation.' }
        @(@{ Name = 'fixture-connection'; URI = if ($state.mode -ceq 'wrong-uri') {
                    'ssh://other@127.0.0.1:2222/run/user/1000/podman/podman.sock'
                } else { $target.uri }; Default = $false }) | ConvertTo-Json -AsArray -Compress
    }
    'machine' {
        if (($command -join ' ') -cne 'machine inspect fixture-machine') { throw 'Unexpected machine operation.' }
        @(@{
            Name = 'fixture-machine'; State = if ($state.mode -ceq 'machine-stopped') { 'stopped' } else { 'running' }
            Rootful = -not $target.rootless; SSHConfig = @{ Port = 2222; RemoteUsername = 'core' }
        }) | ConvertTo-Json -AsArray -Compress -Depth 4
    }
    'info' {
        @{
            host = @{
                hostname = if ($state.mode -ceq 'wrong-host') { 'other' } else { 'fixture-host' }
                security = @{ rootless = if ($state.mode -ceq 'wrong-rootless') { -not $target.rootless } else { $target.rootless } }
                remoteSocket = @{ path = $target.socketPath }
            }
            store = @{ graphRoot = if ($state.mode -ceq 'wrong-store') { '/other' } else { $target.graphRoot } }
        } | ConvertTo-Json -Compress -Depth 6
    }
    'build' {
        if ($command[-1] -notlike '*[\\/]artifacts[\\/]*' -or
            (Get-Content -LiteralPath (Join-Path $command[-1] 'image-source.txt') -Raw).Trim() -cne 'merge-owned-content' -or
            $command[$command.IndexOf('--file') + 1] -cne (Join-Path $command[-1] 'Containerfile') -or
            $command -cnotcontains '--pull=never') {
            throw 'Podman build did not use the exact merge snapshot without pulling.'
        }
        Set-Content -LiteralPath $command[$command.IndexOf('--iidfile') + 1] -Value $image -NoNewline
    }
    'image' {
        if ($command[1] -cne 'inspect' -or $command[-1] -cne $image) { throw 'Unexpected image inspect.' }
        @{ Id = if ($state.mode -ceq 'wrong-build-image') { 'c' * 64 } else { 'a' * 64 } } |
            ConvertTo-Json -Compress
    }
    'container' {
        if ($command[1] -ceq 'ls') {
            if ($state.mode -ceq 'denied') { $global:LASTEXITCODE = 1; return }
            if ($state.mode -ceq 'conflict' -and $command[-1] -clike 'name=*') { 'd' * 64; return }
            if ($state.deployed) { $id }
        }
        elseif ($command[1] -ceq 'inspect' -and $command[-1] -ceq $id -and $state.deployed) {
            $checkpoint = Get-Content -LiteralPath (Join-Path $root '.factory-loop/checkpoint.json') -Raw |
                ConvertFrom-Json -AsHashtable
            @{
                Id = $id; Name = 'fixture-app'
                Image = if ($state.mode -ceq 'wrong-running-image') { 'c' * 64 } else { 'a' * 64 }
                Config = @{ Labels = @{ 'factory.operation' = $state.operation; 'factory.artifact' = $checkpoint.artifactDigest } }
                State = @{ Status = 'running'; StartedAt = $state.startedAt }
                RestartCount = if ($state.mode -ceq 'instance-restarted') { 1 } else { 0 }
                HostConfig = @{ LogConfig = @{ Type = 'k8s-file'; Size = if ($state.mode -ceq 'rotated') { '1MB' } else { '-1B' } } }
                NetworkSettings = @{ Networks = @{ 'fixture-network' = @{} } }
            } | ConvertTo-Json -Compress -Depth 9
        }
        else { throw 'Unexpected container inspection.' }
    }
    'run' {
        if ($command[-1] -cne $image -or $command[$command.IndexOf('--name') + 1] -cne 'fixture-app' -or
            $command[$command.IndexOf('--network') + 1] -cne 'fixture-network' -or
            $command -cnotcontains '--pull=never' -or $command -cnotcontains '--log-driver=k8s-file' -or
            $command -ccontains '--log-opt=max-size=-1' -or $state.deployed) { throw 'Invalid, unbound or duplicate Podman run.' }
        $checkpoint = Get-Content -LiteralPath (Join-Path $root '.factory-loop/checkpoint.json') -Raw |
            ConvertFrom-Json -AsHashtable
        $state.operation = $checkpoint.pendingOperation.operationId
        if (-not $state.operation -or $command -cnotcontains "factory.operation=$($state.operation)") {
            throw 'No durable deployment operation before Podman run.'
        }
        if ($state.mode -ceq 'lose-before-create') { $global:LASTEXITCODE = 1; return }
        $state.deployed = $true
        $state.startedAt = ([datetime]::UtcNow).AddMinutes(-2).ToString('o')
        Save-State
        if ($state.mode -ceq 'lose-after-create') { $global:LASTEXITCODE = 1; return }
        $id
    }
    'logs' {
        if ($command -cnotcontains '--tail' -or $command -cnotcontains '257' -or $command[-1] -cne $id) {
            throw 'Podman logs did not select a bounded exact instance.'
        }
        $checkpoint = Get-Content -LiteralPath (Join-Path $root '.factory-loop/checkpoint.json') -Raw |
            ConvertFrom-Json -AsHashtable
        $from = ([datetime]$checkpoint.telemetryStartedAtUtc).ToUniversalTime()
        $through = $from.AddSeconds($checkpoint.observationSeconds)
        if ($state.mode -ceq 'empty-logs') { return }
        if ($state.mode -ceq 'logs-denied') { $global:LASTEXITCODE = 1; return }
        if ($state.mode -cne 'lost-prefix') { "$($from.AddSeconds(-1).ToString('o')) PULSE" }
        if ($state.mode -ceq 'capped-logs') { 1..257 | ForEach-Object { "$($from.ToString('o')) PULSE" } }
        if ($state.mode -ceq 'malformed-logs') { 'PRIVATE_DIAGNOSTIC malformed log' }
        if ($state.mode -ceq 'unknown-signal') { "$($from.ToString('o')) PRIVATE_DIAGNOSTIC" }
        if ($state.mode -ceq 'error-event') { "$($from.ToString('o')) APP_ERROR" }
        if ($state.mode -ceq 'failed-event') { "$($from.ToString('o')) APP_FAILED" }
        if ($state.mode -ceq 'critical-event') { "$($from.ToString('o')) APP_CRITICAL" }
        if ($state.mode -cne 'lost-suffix') { "$($through.ToString('o')) PULSE" }
    }
    default { throw "Unexpected Podman fixture command '$($command[0])'." }
}
