param([string[]]$Arguments)
$ErrorActionPreference = 'Stop'
$global:LASTEXITCODE = 0
$root = $global:FactoryKubernetesFixtureRoot
$path = Join-Path $root '.factory-loop/kubernetes-fixture.json'
$state = Get-Content $path -Raw | ConvertFrom-Json -AsHashtable -Depth 30
$delivery = (Get-Content (Join-Path $root '.factory-loop/factory-loop.json') -Raw | ConvertFrom-Json -AsHashtable).testDelivery
if (($Arguments[0..2] -join ' ') -cne '--context=fixture-context --namespace=fixture-namespace --request-timeout=20s') {
    throw 'Offline fixture requires explicit bounded Kubernetes context and namespace.'
}
$command = $Arguments[3..($Arguments.Count - 1)]
$state.calls += ,$command
function Save-State { $state | ConvertTo-Json -Depth 30 -Compress | Set-Content $path -NoNewline }
Save-State
if ($state.mode -ceq 'denied') { $global:LASTEXITCODE = 1; 'PRIVATE_DIAGNOSTIC forbidden'; return }
$checkpoint = Get-Content (Join-Path $root '.factory-loop/checkpoint.json') -Raw | ConvertFrom-Json -AsHashtable
$image = 'fixture.invalid/app@sha256:' + ('a' * 64)
$uid = '11111111-1111-1111-1111-111111111111'
$rs = '22222222-2222-2222-2222-222222222222'
$operation = "$($checkpoint.chainId):deployment:test:deploy"
$label = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
    [Text.Encoding]::UTF8.GetBytes($operation))).ToLowerInvariant().Substring(0, 40)
function Deployment {
    @{
        kind = 'Deployment'
        metadata = @{
            name = 'fixture-app'; namespace = 'fixture-namespace'; uid = $uid; generation = 1
            labels = @{ 'factory-operation' = $label }
            annotations = @{ 'factory-operation' = $operation; 'factory-artifact' = $checkpoint.artifactDigest }
        }
        spec = @{
            replicas = 2; selector = @{ matchLabels = @{ 'factory-operation' = $label } }
            template = @{
                metadata = @{ labels = @{ 'factory-operation' = $label } }
                spec = @{ containers = @(@{ name = 'app'; image = $image }) }
            }
        }
        status = @{
            observedGeneration = 1; replicas = 2; updatedReplicas = 2; availableReplicas = 2
            readyReplicas = if ($state.mode -ceq 'pending') { 0 } else { 2 }
            conditions = @(@{ type = 'Progressing'; status = if ($state.mode -ceq 'rollout-failed') { 'False' } else { 'True' } })
        }
    }
}
switch ($command[0]) {
    'config' {
        if (($command -join ' ') -cne 'config view --minify -o json') { throw 'Unexpected Kubernetes configuration read.' }
        @{
            contexts = @(@{ name = 'fixture-context'; context = @{ cluster = 'fixture-cluster' } })
            clusters = @(@{ name = 'fixture-cluster'; cluster = @{
                        server = if ($state.mode -ceq 'wrong-server') { 'https://other.invalid' } else { 'https://fixture.invalid' }
                    } })
        } | ConvertTo-Json -Depth 10 -Compress
    }
    'get' {
        switch ($command[1]) {
            'deployments' {
                $items = @()
                if ($state.deployed) {
                    $d = Deployment
                    if ($state.mode -ceq 'wrong-image') { $d.spec.template.spec.containers[0].image = 'fixture.invalid/app:latest' }
                    if ($state.mode -ceq 'wrong-operation') { $d.metadata.annotations.'factory-operation' = 'other' }
                    if ($state.mode -ceq 'changed-generation') { $d.metadata.generation = 2 }
                    if ($state.mode -ceq 'wrong-uid') { $d.metadata.uid = '99999999-9999-9999-9999-999999999999' }
                    $items += $d
                    if ($state.mode -ceq 'ambiguous' -and $command -contains '-l') { $items += $d }
                }
                @{ items = $items } | ConvertTo-Json -Depth 20 -Compress
            }
            'replicasets' {
                @{ items = @(@{
                            metadata = @{ uid = $rs; ownerReferences = @(@{ uid = $uid; controller = $true }) }
                            spec = @{ replicas = 2 }
                        }) } | ConvertTo-Json -Depth 10 -Compress
            }
            'pods' {
                $items = @(1..2 | ForEach-Object {
                        $n = $_
                        $podUid = "33333333-3333-3333-3333-33333333333$n"
                        if ($state.mode -ceq 'replacement' -and $n -eq 2) { $podUid = '44444444-4444-4444-4444-444444444444' }
                        @{
                            metadata = @{
                                name = "fixture-pod-$n"; namespace = 'fixture-namespace'; uid = $podUid
                                creationTimestamp = if ($state.mode -ceq 'young-pod') { [datetime]::UtcNow.ToString('o') } else { $state.startedAt }
                                ownerReferences = @(@{ uid = $rs; controller = $true })
                            }
                            spec = @{ containers = @(@{ name = 'app'; image = $image }) }
                            status = @{
                                phase = 'Running'
                                containerStatuses = @(@{
                                        name = 'app'; ready = $true; imageID = if ($state.mode -ceq 'wrong-pod-image') {
                                            'fixture.invalid/app@sha256:' + ('b' * 64)
                                        } else { "docker-pullable://$image" }
                                        containerID = "containerd://container$n"
                                        restartCount = if ($state.mode -ceq 'previous-container') { 1 } else { 0 }
                                        lastState = @{}; state = @{ running = @{ startedAt = $state.startedAt } }
                                    })
                            }
                        }
                    })
                if ($state.mode -ceq 'missing-replica') { $items = @($items[0]) }
                @{ items = $items } | ConvertTo-Json -Depth 20 -Compress
            }
            default { throw 'Unexpected Kubernetes resource.' }
        }
    }
    'create' {
        if (($command[1,3,4] -join ' ') -cne '-f -o json' -or $state.deployed -or
            $checkpoint.pendingOperation.operationId -cne $operation) { throw 'Duplicate or unrecorded Kubernetes create.' }
        $manifest = Get-Content $command[2] -Raw | ConvertFrom-Json -AsHashtable -Depth 20
        if ($manifest.kind -cne 'Deployment' -or $manifest.apiVersion -cne 'apps/v1' -or
            $manifest.metadata.namespace -cne 'fixture-namespace' -or $manifest.metadata.name -cne 'fixture-app' -or
            $manifest.spec.replicas -ne 2 -or $manifest.spec.template.spec.containers[0].image -cne $image -or
            $manifest.metadata.annotations.'factory-operation' -cne $operation -or
            $manifest.metadata.annotations.'factory-artifact' -cne $checkpoint.artifactDigest -or
            $manifest.metadata.labels.'factory-operation' -cne $label) { throw 'Unbound Kubernetes manifest.' }
        if ($state.mode -ceq 'lose-before-create') { $global:LASTEXITCODE = 1; return }
        $state.deployed = $true
        $state.startedAt = [datetime]::UtcNow.AddMinutes(-2).ToString('o')
        Save-State
        if ($state.mode -ceq 'lose-after-create') { $global:LASTEXITCODE = 1; return }
        Deployment | ConvertTo-Json -Depth 20 -Compress
    }
    'logs' {
        if (($command[2..5] -join ' ') -cne '-c app --timestamps=true --tail=257' -or
            $command[1] -cnotin @('fixture-pod-1', 'fixture-pod-2')) { throw 'Unbounded or wrong-instance Kubernetes logs.' }
        if ($state.mode -ceq 'empty-logs') { return }
        if ($state.mode -ceq 'logs-denied') { $global:LASTEXITCODE = 1; return }
        $from = ([datetime]$checkpoint.telemetryStartedAtUtc).ToUniversalTime()
        $through = $from.AddSeconds(1)
        if ($state.mode -cne 'rotated') { "$($from.AddSeconds(-1).ToString('o')) PULSE" }
        "$($from.AddMilliseconds(100).ToString('o')) PULSE"
        if ($state.mode -ceq 'capped') { 1..257 | ForEach-Object { "$($from.ToString('o')) PULSE" } }
        if ($state.mode -ceq 'unknown-signal') { "$($from.ToString('o')) PRIVATE_DIAGNOSTIC" }
        if ($state.mode -ceq 'malformed') { 'PRIVATE_DIAGNOSTIC malformed log' }
        if ($state.mode -ceq 'unordered') { "$($from.AddSeconds(-2).ToString('o')) PULSE" }
        if ($command[1] -ceq 'fixture-pod-2') {
            if ($state.mode -ceq 'error-event') { "$($from.AddMilliseconds(200).ToString('o')) APP_ERROR" }
            if ($state.mode -ceq 'failed-event') { "$($from.AddMilliseconds(200).ToString('o')) APP_FAILED" }
            if ($state.mode -ceq 'critical-event') { "$($from.AddMilliseconds(200).ToString('o')) APP_CRITICAL" }
        }
        if ($state.mode -cne 'lost-suffix') { "$($through.ToString('o')) PULSE" }
        if ($state.mode -ceq 'replace-during-read') { $state.mode = 'replacement'; Save-State }
    }
    default { throw 'Unexpected Kubernetes fixture command.' }
}
