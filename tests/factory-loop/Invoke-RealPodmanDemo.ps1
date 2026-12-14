#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('all')][string]$Scenario,
    [Parameter(Mandatory)][ValidateSet('04acc4-20261211')][string]$ApprovedScope
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$watch = [Diagnostics.Stopwatch]::StartNew()
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$root = Join-Path ([IO.Path]::GetTempPath()) 'skalary-04acc4-podman-demo-20261211'
$cases = @('success', 'wrong-result', 'missing-coverage')
$baseImage = 'sha256:638ba469d588b3cb0f612c751f2442c1d2a4a06cc31cef4ad06a5b8cb9dd193e'
$evidencePath = Join-Path $PSScriptRoot '.real-podman-evidence.json'
$results = [Collections.Generic.List[object]]::new()
$attempts = [Collections.Generic.List[object]]::new()
$cleanup = [Collections.Generic.List[string]]::new()
$timings = [Collections.Generic.List[object]]::new()
$previousScope = $env:SKALARY_REAL_PODMAN_SCOPE
$previousScenario = $env:SKALARY_REAL_PODMAN_SCENARIO
$createdRoot = $false
$failure = $null

function Invoke-DemoPodman([string[]]$Arguments, [switch]$HostConfiguration) {
    [string[]]$prefix = if ($HostConfiguration) { @('--remote=false') }
        else { @('--remote=true', '--connection', 'podman-machine-default-root') }
    $output = @(podman @prefix @Arguments 2>&1 | ForEach-Object { [string]$_ })
    if ($LASTEXITCODE) { throw "Demo Podman $($Arguments[0]) failed: $($output -join "`n")" }
    $output
}
function Assert-Target {
    $connection = @((Invoke-DemoPodman @('system', 'connection', 'list', '--format=json') -HostConfiguration |
        ConvertFrom-Json) | Where-Object Name -CEQ 'podman-machine-default-root')
    if ($connection.Count -ne 1 -or
        $connection[0].URI -cne 'ssh://root@127.0.0.1:55687/run/podman/podman.sock') {
        throw 'Approved connection changed.'
    }
    $machine = @(Invoke-DemoPodman @('machine', 'inspect', 'podman-machine-default') -HostConfiguration | ConvertFrom-Json)
    if ($machine.Count -ne 1 -or $machine[0].State -cne 'running' -or
        -not $machine[0].Rootful -or $machine[0].SSHConfig.Port -ne 55687) {
        throw 'Approved machine is not running with its approved rootful endpoint.'
    }
    $info = Invoke-DemoPodman @('info', '--format=json') | ConvertFrom-Json
    if ($info.host.hostname -cne 'xps15' -or $info.host.security.rootless -ne $false -or
        $info.host.remoteSocket.path -cne 'unix:///run/podman/podman.sock' -or
        $info.store.graphRoot -cne '/var/lib/containers/storage' -or
        $info.version.Version -cne '6.2.1' -or $info.Client.Version -cne '6.2.0') {
        throw 'Approved Podman host/storage/socket/execution identity or version changed.'
    }
}
function Remove-CaseResources([string]$Case) {
    $name = "skalary-04acc4-demo-$Case"
    $ids = @(Invoke-DemoPodman @('container', 'ls', '-aq', '--no-trunc', '--filter', "name=^$name`$"))
    if ($ids.Count -gt 1) { throw "Ambiguous demo container: $name" }
    if ($ids.Count) {
        $checkpoint = Get-Content (Join-Path $root "$Case\.factory-loop\checkpoint.json") -Raw |
            ConvertFrom-Json -AsHashtable
        $container = Invoke-DemoPodman @('container', 'inspect', '--format', '{{json .}}', $ids[0]) |
            ConvertFrom-Json -AsHashtable
        if ($container.Name -cne $name -or
            $container.Config.Labels.'factory.operation' -cne "demo-${Case}:deployment:test:deploy" -or
            $container.Config.Labels.'factory.artifact' -cne $checkpoint.artifactDigest -or
            "sha256:$($container.Image.Replace('sha256:', ''))" -cne $checkpoint.imageId) {
            throw "Cannot prove cleanup ownership of $name."
        }
        Invoke-DemoPodman @('rm', '--force', $ids[0]) | Out-Null
        if (@(Invoke-DemoPodman @('container', 'ls', '-aq', '--no-trunc', '--filter', "name=^$name`$")).Count) {
            throw "Container cleanup did not remove $name."
        }
        $cleanup.Add("removed container $($ids[0])")
    }
    $images = @(Invoke-DemoPodman @('images', '-aq', '--no-trunc', '--filter', "label=skalary.demo.scope=$ApprovedScope",
        '--filter', "label=skalary.demo.scenario=$Case") | Sort-Object -Unique)
    foreach ($image in $images) {
        $id = "sha256:$($image.Replace('sha256:', ''))"
        if ($id -cin $existingImages) { throw "Refusing to remove preexisting image $id." }
        Invoke-DemoPodman @('rmi', '--no-prune', $id) | Out-Null
        $cleanup.Add("removed image $id")
    }
}

if (Test-Path $root) { throw "Approved new root already exists; preserve and inspect it: $root" }
if (Test-Path $evidencePath) { throw "Evidence output already exists: $evidencePath" }
if ((Get-Command podman).CommandType -ne 'Application') { throw 'Real demo requires the native Podman executable.' }
Assert-Target
$existingImages = @(Invoke-DemoPodman @('images', '-aq', '--no-trunc') | ForEach-Object {
    "sha256:$($_.Replace('sha256:', ''))"
} | Sort-Object -Unique)
if ($baseImage -cnotin $existingImages) { throw 'Approved cached base image is unavailable; no pull is authorized.' }
Invoke-DemoPodman @('network', 'inspect', 'podman') | Out-Null
foreach ($case in $cases) {
    if (@(Invoke-DemoPodman @('container', 'ls', '-aq', '--no-trunc', '--filter', "name=^skalary-04acc4-demo-$case`$")).Count) {
        throw "Conflicting demo container for $case."
    }
}
$timings.Add(@{ phase = 'preflight'; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds, 3) })
try {
    $phaseStart = $watch.Elapsed.TotalSeconds
    [void](New-Item $root -ItemType Directory)
    $createdRoot = $true
    $ApprovedScope | Set-Content (Join-Path $root 'scope.txt')
    Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
    Copy-NativePluginFixture -RepoRoot $repo -Destination (Join-Path $root 'native') -Name factory-loop
    $timings.Add(@{ phase = 'native-setup'; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds - $phaseStart, 3) })
    $env:SKALARY_REAL_PODMAN_SCOPE = $ApprovedScope
    foreach ($case in $cases) {
        if ($watch.Elapsed.TotalSeconds -gt 420) { throw 'Demo proof budget exhausted; no further scenario is admitted.' }
        $env:SKALARY_REAL_PODMAN_SCENARIO = $case
        $phaseStart = $watch.Elapsed.TotalSeconds
        try {
            & (Join-Path $repo 'scripts\skalary\Run-UnitTests.ps1') `
                -TestPath 'tests\factory-loop\RealPodmanDemo.Tests.ps1' `
                -TestName '*test:FactoryIntegration.RealPodmanDemo installed public lifecycle returns the actual scenario result' `
                -EvidenceTestId FactoryIntegration.RealPodmanDemo -EvidenceResultPath $evidencePath `
                -FocusedTimeoutSeconds 120
            if ($LASTEXITCODE) { throw "Real $case supervisor failed with exit $LASTEXITCODE." }
            $evidence = Get-Content $evidencePath -Raw | ConvertFrom-Json -AsHashtable
            if ($evidence.results.Count -ne 1 -or $evidence.results[0].status -cne 'passed' -or
                $evidence.results[0].executedCount -ne 1) { throw "Missing current $case proof." }
            $result = Get-Content (Join-Path $root "$case.result.json") -Raw | ConvertFrom-Json -AsHashtable
            $result.evidence = $evidence.results[0]
            $results.Add($result)
        }
        finally {
            $timings.Add(@{ phase = "$case-supervised"; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds - $phaseStart, 3) })
            $phaseStart = $watch.Elapsed.TotalSeconds
            $phasePath = Join-Path $root "$case.timings.json"
            if (Test-Path $phasePath) {
                foreach ($phase in @(Get-Content $phasePath -Raw | ConvertFrom-Json -AsHashtable)) {
                    $timings.Add($phase)
                }
            }
            $checkpointPath = Join-Path $root "$case\.factory-loop\checkpoint.json"
            if (Test-Path $checkpointPath) {
                $checkpoint = Get-Content $checkpointPath -Raw | ConvertFrom-Json -AsHashtable
                $attempts.Add(@{
                    scenario = $case; source = $checkpoint.expectedSourceSha; merge = $checkpoint.mergeCommit
                    artifact = $checkpoint.artifactDigest; image = $checkpoint['imageId']
                    container = $checkpoint.testDeploymentId; stage = $checkpoint.stage
                    outcome = $checkpoint.outcome; reason = $checkpoint.reason
                    observation = $checkpoint['testObservation']
                })
            }
            Assert-Target
            Remove-CaseResources $case
            $timings.Add(@{ phase = "$case-cleanup"; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds - $phaseStart, 3) })
        }
    }
}
catch { $failure = $_ }
finally {
    $phaseStart = $watch.Elapsed.TotalSeconds
    $env:SKALARY_REAL_PODMAN_SCOPE = $previousScope
    $env:SKALARY_REAL_PODMAN_SCENARIO = $previousScenario
    if ($createdRoot) {
        try {
            Assert-Target
            foreach ($case in $cases) { Remove-CaseResources $case }
            $remaining = @(Invoke-DemoPodman @('images', '-aq', '--no-trunc') | ForEach-Object {
                "sha256:$($_.Replace('sha256:', ''))"
            } | Sort-Object -Unique)
            if (@($existingImages | Where-Object { $_ -cnotin $remaining }).Count -or
                @($remaining | Where-Object { $_ -cnotin $existingImages }).Count) {
                throw 'Image inventory differs after cleanup; preserve the root for ownership inspection.'
            }
            if (@(Get-ChildItem $root -Recurse -Force | Where-Object {
                $_.Attributes -band [IO.FileAttributes]::ReparsePoint
            }).Count) { throw 'Demo root contains a link; refusing recursive cleanup.' }
            Remove-Item -LiteralPath $root -Recurse -Force
            $cleanup.Add('removed owned temporary root; preexisting images and running machine preserved')
        }
        catch {
            $cleanup.Add("CLEANUP FAILED: $($_.Exception.Message)")
            if (-not $failure) { $failure = $_ }
        }
    }
    if (Test-Path $evidencePath) { Remove-Item -LiteralPath $evidencePath -Force }
    $timings.Add(@{ phase = 'final-cleanup'; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds - $phaseStart, 3) })
}
[ordered]@{
    scope = $ApprovedScope; elapsedSeconds = [math]::Round($watch.Elapsed.TotalSeconds, 2)
    results = $results.ToArray(); attempts = $attempts.ToArray(); cleanup = $cleanup.ToArray()
    timings = $timings.ToArray()
    complete = (-not $failure -and $results.Count -eq 3)
} | ConvertTo-Json -Depth 20
if ($failure) { throw $failure }
