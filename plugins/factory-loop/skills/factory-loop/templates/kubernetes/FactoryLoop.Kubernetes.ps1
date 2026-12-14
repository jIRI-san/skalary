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
$delivery = (Get-Content (Join-Path $root '.factory-loop/factory-loop.json') -Raw |
    ConvertFrom-Json -AsHashtable).testDelivery
$inputData = ConvertFrom-Json $PayloadJson -AsHashtable
$target = $delivery.target
if ($Domain -ceq 'pull-request') {
    if ($Action -cnotin @('reconcile', 'open', 'checks') -and
        ($Action -cne 'read' -or $inputData.environment -cne 'test')) {
        throw 'Kubernetes starter does not dispatch this PR action.'
    }
    & (Join-Path $root $delivery.pullRequestCommand) -Domain $Domain -Action $Action `
        -OperationId $OperationId -PayloadJson $PayloadJson
    return
}
if ($delivery.runtime -cne 'kubernetes' -or $inputData.runtime -cne 'kubernetes' -or
    $delivery.environment -cne 'test' -or $inputData.environment -cne 'test' -or
    $inputData.workload -cne $delivery.workload -or
    "$Domain/$Action" -cnotin @('deployment/trigger', 'deployment/reconcile', 'deployment/read',
        'acceptance/run', 'telemetry/query')) {
    throw 'Kubernetes starter supports only the selected test-delivery actions.'
}
foreach ($key in 'context', 'namespace', 'server') {
    if (-not $inputData.target.Contains($key) -or [string]::IsNullOrWhiteSpace($target[$key]) -or
        $inputData.target[$key] -cne $target[$key]) { throw 'Kubernetes target differs from the admitted payload.' }
}
if ($inputData.artifactDigest -cnotmatch '^[0-9a-f]{64}$' -or
    $inputData.deploymentOperationId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.:-]{1,199}$') {
    throw 'Kubernetes requires the bound artifact and deployment operation.'
}
$operationLabel = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
    [Text.Encoding]::UTF8.GetBytes($inputData.deploymentOperationId))).ToLowerInvariant().Substring(0, 40)
$selector = "factory-operation=$operationLabel"
$image = "$($delivery.imageRepository)@$($inputData.imageId)"

function Invoke-Kubernetes {
    param([string[]]$Arguments)
    $rows = [Collections.Generic.List[string]]::new()
    $size = 0
    $oversize = $false
    kubectl "--context=$($target.context)" "--namespace=$($target.namespace)" '--request-timeout=20s' @Arguments 2>&1 |
        ForEach-Object {
            $size += ([string]$_).Length
            if ($rows.Count -ge 257 -or $size -gt 262144) { $oversize = $true }
            else { $rows.Add([string]$_) }
        }
    if ($LASTEXITCODE -ne 0 -or $oversize) {
        throw "Kubernetes $($Arguments[0]) failed or returned oversized output; check target access and coverage locally."
    }
    return ,($rows.ToArray())
}
function Read-Kubernetes {
    param([string[]]$Arguments)
    (Invoke-Kubernetes ($Arguments + @('-o', 'json'))) -join "`n" | ConvertFrom-Json -AsHashtable -Depth 40
}
function Assert-KubernetesTarget {
    $view = Read-Kubernetes @('config', 'view', '--minify')
    if (@($view.contexts).Count -ne 1 -or $view.contexts[0].name -cne $target.context -or
        @($view.clusters).Count -ne 1 -or $view.clusters[0].name -cne $view.contexts[0].context.cluster -or
        $view.clusters[0].cluster.server -cne $target.server) {
        throw 'Kubernetes context no longer resolves to the selected API server.'
    }
}
function ConvertTo-KubernetesTime {
    param($Value)
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    if ($Value -isnot [string] -or $Value -cnotmatch 'T\d\d:\d\d:\d\d(?:\.\d{1,9})?(?:Z|[+-]\d\d:\d\d)$') {
        throw 'Kubernetes timestamp is malformed or lacks its timezone.'
    }
    [datetimeoffset]::Parse($Value, [cultureinfo]::InvariantCulture).UtcDateTime
}
function Assert-Deployment {
    param($Deployment)
    $m = $Deployment.metadata
    $spec = $Deployment.spec
    if ($Deployment.kind -cne 'Deployment' -or $m.namespace -cne $target.namespace -or
        $m.name -cne $delivery.workload -or $m.uid -cnotmatch '^[0-9a-f-]{36}$' -or
        $m.generation -ne 1 -or $m['deletionTimestamp'] -or
        $m.annotations.'factory-operation' -cne $inputData.deploymentOperationId -or
        $m.annotations.'factory-artifact' -cne $inputData.artifactDigest -or
        $m.labels.'factory-operation' -cne $operationLabel -or
        $spec.replicas -ne $delivery.replicas -or
        $spec.selector.matchLabels.'factory-operation' -cne $operationLabel -or
        $spec.template.metadata.labels.'factory-operation' -cne $operationLabel -or
        @($spec.template.spec.containers).Count -ne 1 -or
        $spec.template.spec.containers[0].name -cne $delivery.container -or
        $spec.template.spec.containers[0].image -cne $image) {
        throw 'Kubernetes Deployment ownership, generation, replicas or immutable image differs.'
    }
    if ($inputData.deploymentId -and $inputData.deploymentId -cne $m.uid) {
        throw 'Kubernetes Deployment UID changed.'
    }
    $Deployment
}
function Find-Deployment {
    $named = Read-Kubernetes @('get', 'deployments', "--field-selector=metadata.name=$($delivery.workload)")
    $owned = Read-Kubernetes @('get', 'deployments', '-l', $selector)
    if ($named.items.Count -gt 1 -or $owned.items.Count -gt 1 -or
        $named.items.Count -ne $owned.items.Count -or
        ($named.items.Count -eq 1 -and $named.items[0].metadata.uid -cne $owned.items[0].metadata.uid)) {
        throw 'Kubernetes Deployment name or operation has conflicting ownership.'
    }
    if ($named.items.Count -eq 1) { Assert-Deployment $named.items[0] }
}
function Get-ReadyPods {
    param($Deployment)
    if (-not $Deployment['status']) { return }
    $conditions = @($Deployment.status['conditions'] | Where-Object { $null -ne $_ })
    if (@($conditions | Where-Object {
                ($_.type -ceq 'Progressing' -and $_.status -ceq 'False') -or
                ($_.type -ceq 'ReplicaFailure' -and $_.status -ceq 'True')
            }).Count) { throw 'Kubernetes Deployment rollout failed.' }
    $ready = $Deployment.status['observedGeneration'] -eq $Deployment.metadata.generation
    foreach ($key in 'replicas', 'updatedReplicas', 'readyReplicas', 'availableReplicas') {
        $ready = $ready -and $Deployment.status[$key] -eq $delivery.replicas
    }
    if (-not $ready) { return }
    $sets = (Read-Kubernetes @('get', 'replicasets', '-l', $selector)).items
    if ($sets.Count -ne 1 -or @($sets[0].metadata.ownerReferences).Count -ne 1 -or
        $sets[0].metadata.ownerReferences[0].uid -cne $Deployment.metadata.uid -or
        $sets[0].metadata.ownerReferences[0].controller -ne $true -or
        $sets[0].spec.replicas -ne $delivery.replicas) {
        throw 'Kubernetes ReplicaSet history or ownership is ambiguous.'
    }
    $pods = @((Read-Kubernetes @('get', 'pods', '-l', $selector)).items | Sort-Object { $_.metadata.uid })
    if ($pods.Count -ne $delivery.replicas) { throw 'Kubernetes pod coverage differs from selected replicas.' }
    foreach ($pod in $pods) {
        $owners = @($pod.metadata.ownerReferences)
        $containers = @($pod.status.containerStatuses)
        if ($pod.metadata.namespace -cne $target.namespace -or $pod.metadata['deletionTimestamp'] -or
            $owners.Count -ne 1 -or $owners[0].uid -cne $sets[0].metadata.uid -or
            $owners[0].controller -ne $true -or $pod.status.phase -cne 'Running' -or
            @($pod.spec.containers).Count -ne 1 -or $pod.spec['initContainers'] -or $pod.spec['ephemeralContainers'] -or
            $containers.Count -ne 1 -or $containers[0].name -cne $delivery.container -or
            $containers[0].ready -ne $true -or $containers[0].restartCount -ne 0 -or
            $containers[0].lastState.Count -ne 0 -or -not $containers[0].state.running -or
            $pod.spec.containers[0].image -cne $image -or
            $containers[0].imageID -cnotmatch '^(?:docker-pullable://)?([^@\s]+)@(sha256:[0-9a-f]{64})$' -or
            $Matches[1] -cne $delivery.imageRepository -or $Matches[2] -cne $inputData.imageId -or
            $containers[0].containerID -cnotmatch '^[A-Za-z0-9._-]+://[A-Za-z0-9._-]+$') {
            throw 'Kubernetes actual pod image, running instance or previous-container history is unverified.'
        }
    }
    $pods
}
function Get-Instances {
    param([object[]]$Pods)
    @($Pods | ForEach-Object { "$($_.metadata.uid)/$($_.status.containerStatuses[0].containerID)" })
}
function Assert-Instances {
    param([object[]]$Pods)
    if (((Get-Instances $Pods) -join "`n") -cne ($inputData.instances -join "`n")) {
        throw 'Kubernetes selected pod/container instances changed.'
    }
}

$binding = @{}
foreach ($key in 'runtime', 'target', 'workload', 'environment', 'sourceSha', 'mergeCommit', 'artifactDigest') {
    $binding[$key] = $inputData[$key]
}
$data = @{ binding = $binding }
$status = 'ok'
$providerId = 'kubernetes:target'
Assert-KubernetesTarget
if ($Domain -ceq 'deployment' -and $Action -ceq 'trigger' -and $inputData.phase -ceq 'build') {
    $artifact = Join-Path (Join-Path $root '.factory-loop/artifacts') $inputData.artifactDigest
    if ([IO.Path]::GetFullPath($artifact) -cne [IO.Path]::GetFullPath($inputData.artifactPath) -or
        -not (Test-Path -LiteralPath $artifact -PathType Container)) {
        throw 'Kubernetes image build requires the verified merge snapshot.'
    }
    # The pinned consumer builder owns registry access and must build this snapshot, not resolve a tag or label.
    $output = @(& (Join-Path $root $delivery.buildCommand) -PayloadJson $PayloadJson)
    if ($output.Count -ne 1 -or $output[0] -isnot [string] -or $output[0].Length -gt 4096) {
        throw 'Kubernetes builder must return one bounded immutable image binding.'
    }
    $built = ConvertFrom-Json $output[0] -AsHashtable
    if ($built.artifactDigest -cne $inputData.artifactDigest -or $built.mergeCommit -cne $inputData.mergeCommit -or
        $built.imageRepository -cne $delivery.imageRepository -or $built.imageId -cnotmatch '^sha256:[0-9a-f]{64}$') {
        throw 'Kubernetes builder did not bind the merge snapshot and immutable registry image.'
    }
    $providerId = $binding.imageId = $built.imageId
}
else {
    if ($inputData.imageId -cnotmatch '^sha256:[0-9a-f]{64}$') { throw 'Kubernetes requires an immutable image digest.' }
    $binding.imageId = $inputData.imageId
    $deployment = Find-Deployment
    if ($Domain -ceq 'deployment' -and $Action -ceq 'trigger') {
        if ($OperationId -cne $inputData.deploymentOperationId -or $inputData.phase -cne 'deploy' -or $deployment) {
            throw 'Kubernetes create requires current absence for the exact operation.'
        }
        $manifest = @{
            apiVersion = 'apps/v1'; kind = 'Deployment'
            metadata = @{
                name = $delivery.workload; namespace = $target.namespace
                labels = @{ 'factory-operation' = $operationLabel }
                annotations = @{ 'factory-operation' = $OperationId; 'factory-artifact' = $inputData.artifactDigest }
            }
            spec = @{
                replicas = $delivery.replicas; progressDeadlineSeconds = 120
                selector = @{ matchLabels = @{ 'factory-operation' = $operationLabel } }
                template = @{
                    metadata = @{ labels = @{ 'factory-operation' = $operationLabel } }
                    spec = @{ containers = @(@{ name = $delivery.container; image = $image; imagePullPolicy = 'IfNotPresent' }) }
                }
            }
        }
        $file = [IO.Path]::GetTempFileName()
        try {
            $manifest | ConvertTo-Json -Depth 16 -Compress | Set-Content -LiteralPath $file
            Assert-KubernetesTarget
            $deployment = Assert-Deployment (Read-Kubernetes @('create', '-f', $file))
        }
        finally { Remove-Item -LiteralPath $file -Force }
    }
    if ($Action -ceq 'reconcile') {
        $data.authoritative = $true
        if (-not $deployment) { $status = 'not-found' }
    }
    elseif (-not $deployment) { throw 'Kubernetes Deployment is missing.' }
    if ($deployment) { $providerId = $binding.deploymentId = $deployment.metadata.uid }
    if ($Action -ceq 'read' -or $Domain -cin @('acceptance', 'telemetry')) {
        $pods = @(Get-ReadyPods $deployment)
        if (-not $pods.Count) {
            if ($Action -cne 'read') { throw 'Kubernetes rollout no longer ready.' }
            $status = 'waiting'
        }
        else {
            $data.instances = @(Get-Instances $pods)
            if ($Domain -cin @('acceptance', 'telemetry')) { Assert-Instances $pods }
            if ($Domain -ceq 'acceptance') {
                $output = @(& (Join-Path $root $delivery.acceptanceCommand) -PayloadJson $PayloadJson)
                if ($output.Count -ne 1 -or $output[0] -isnot [string] -or $output[0].Length -gt 4096) {
                    throw 'Kubernetes acceptance must return one bounded functional result.'
                }
                $verdict = ConvertFrom-Json $output[0] -AsHashtable
                if ($verdict.deploymentId -cne $inputData.deploymentId -or $verdict.imageId -cne $inputData.imageId) {
                    throw 'Kubernetes acceptance returned a different Deployment or image.'
                }
                $data.acceptance = @{ scenario = $verdict.scenario; expected = $verdict.expected; actual = $verdict.actual }
            }
            elseif ($Domain -ceq 'telemetry') {
                $from = ConvertTo-KubernetesTime $inputData.fromUtc
                $through = ConvertTo-KubernetesTime $inputData.throughUtc
                if ($from -ge $through -or $through -gt [datetime]::UtcNow) { throw 'Invalid Kubernetes observation window.' }
                $events = [Collections.Generic.List[object]]::new()
                $observedFrom = [datetime]::MinValue
                $observedThrough = [datetime]::MaxValue
                foreach ($pod in $pods) {
                    if ((ConvertTo-KubernetesTime $pod.status.containerStatuses[0].state.running.startedAt) -gt $from -or
                        (ConvertTo-KubernetesTime $pod.metadata.creationTimestamp) -gt $from) {
                        throw 'Kubernetes replacement pod does not cover the observation window.'
                    }
                    $rows = Invoke-Kubernetes @('logs', $pod.metadata.name, '-c', $delivery.container, '--timestamps=true', '--tail=257')
                    if ($rows.Count -lt 2 -or $rows.Count -ge 257) { throw 'Kubernetes log history is empty or capped.' }
                    $first = $null
                    $last = $null
                    foreach ($row in $rows) {
                        if ($row -cnotmatch '^(\S+) ([A-Za-z0-9_.:-]{1,80})$') { throw 'Kubernetes log signal is malformed.' }
                        $timestamp = ConvertTo-KubernetesTime $Matches[1]
                        $signal = $delivery.signals[$Matches[2]]
                        if ($signal -cnotin @('ok', 'failed', 'error', 'critical') -or ($last -and $timestamp -lt $last)) {
                            throw 'Kubernetes log signal is unmapped or history is unordered.'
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
                    if ($first -gt $from -or $last -lt $through -or $last -gt [datetime]::UtcNow -or $events.Count -gt 256) {
                        throw 'Kubernetes current log file cannot establish the complete bounded window.'
                    }
                    if ($first -gt $observedFrom) { $observedFrom = $first }
                    if ($last -lt $observedThrough) { $observedThrough = $last }
                }
                $data.covered = $true
                $data.observedFromUtc = $observedFrom.ToString('o')
                $data.observedThroughUtc = $observedThrough.ToString('o')
                $data.events = $events.ToArray()
            }
            if ($Domain -cin @('acceptance', 'telemetry')) {
                Assert-Instances @(Get-ReadyPods (Find-Deployment))
            }
        }
    }
}
Assert-KubernetesTarget
@{
    schemaVersion = 1; domain = $Domain; action = $Action; operationId = $OperationId
    status = $status; providerId = $providerId; data = $data
} | ConvertTo-Json -Depth 16 -Compress
