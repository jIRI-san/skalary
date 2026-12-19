function Get-FactoryLoopTestDelivery {
    param([string]$RepoRoot, [System.Collections.IDictionary]$Configuration, [object]$Provider)
    $target = Get-FactoryLoopObjectItem $Configuration 'testDelivery'
    if ($target -isnot [System.Collections.IDictionary] -or $target.runtime -cnotin @('podman', 'kubernetes') -or
        $target.environment -cne 'test') {
        throw 'Test delivery requires an explicit Podman or Kubernetes test target.'
    }
    $buildContextPath = Get-FactoryLoopObjectItem $target 'buildContextPath'
    Assert-FactoryLoopBuildContextPath $buildContextPath -AllowRoot
    $runtime = Get-FactoryLoopObjectItem $target 'target'
    if ($target.runtime -ceq 'kubernetes') {
        if ($runtime -isnot [System.Collections.IDictionary] -or $runtime.Count -ne 3 -or
            [string]::IsNullOrWhiteSpace([string]$runtime.context) -or
            $runtime.context.Length -gt 256 -or $runtime.context -match '[\r\n]' -or
            $runtime.namespace -cnotmatch '^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$' -or
            $runtime.server -cnotmatch '^https://[^/\s?#]+(?::[0-9]+)?/?$' -or
            $target.workload -cnotmatch '^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$' -or
            $target.container -cnotmatch '^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$' -or
            $target.replicas -notin (1..16) -or
            $target.imageRepository -cnotmatch '^[a-z0-9][a-z0-9.:-]*/[a-z0-9][a-z0-9._/-]*$') {
            throw 'Kubernetes requires explicit context/server/namespace, Deployment, container, replicas and image repository.'
        }
    }
    else {
        foreach ($key in 'workload', 'network') {
            if ([string]$target[$key] -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$') {
                throw "Podman test delivery requires an explicit $key."
            }
        }
        if ($runtime -isnot [System.Collections.IDictionary] -or
            $runtime.mode -cnotin @('local', 'connection') -or $runtime.rootless -isnot [bool]) {
            throw 'Select an explicit Podman local runtime or connection and rootless/rootful identity.'
        }
        foreach ($key in 'host', 'socketPath', 'graphRoot') {
            if ([string]::IsNullOrWhiteSpace([string]$runtime[$key]) -or
                ([string]$runtime[$key]).Length -gt 512 -or [string]$runtime[$key] -match '[\r\n]') {
                throw "Podman runtime requires a bounded $key."
            }
        }
        if ($runtime.mode -ceq 'connection') {
            $uri = $null
            if ($runtime.connection -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$' -or
                -not [uri]::TryCreate([string]$runtime.uri, [UriKind]::Absolute, [ref]$uri) -or
                $uri.Scheme -cnotin @('ssh', 'unix') -or $uri.Query -or $uri.Fragment -or
                $uri.UserInfo.Contains(':') -or
                ($runtime.machine -and $runtime.machine -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$')) {
                throw 'Select a named Podman SSH/unix connection with its exact URI and optional machine.'
            }
        }
        elseif ($runtime.connection -or $runtime.uri -or $runtime.machine) {
            throw 'A local Podman runtime cannot also select a connection or machine.'
        }
        if ($target.memoryMiB -isnot [long] -and $target.memoryMiB -isnot [int] -or
            $target.memoryMiB -lt 16 -or $target.memoryMiB -gt 65536 -or
            $target.cpus -lt 0.1 -or $target.cpus -gt 64 -or
            $target.pidsLimit -lt 16 -or $target.pidsLimit -gt 65536) {
            throw 'Configure explicit bounded Podman memoryMiB, cpus and pidsLimit.'
        }
    }
    $signals = Get-FactoryLoopObjectItem $target 'signals'
    if ($signals -isnot [System.Collections.IDictionary] -or $signals.Count -notin (1..32) -or
        @($signals.Keys | Where-Object { $_ -cnotmatch '^[A-Za-z0-9_.:-]{1,80}$' -or
                $signals[$_] -cnotin @('ok', 'failed', 'error', 'critical') }).Count) {
        throw 'Configure a bounded application signal mapping before test delivery.'
    }
    $identity = [ordered]@{
        runtime = [string]$target.runtime; environment = 'test'
        target = $runtime; workload = [string]$target.workload; buildContextPath = $buildContextPath
    }
    if ($target.runtime -ceq 'podman') { $identity.network = [string]$target.network }
    $identity.configurationSha256 = (Get-FileHash -LiteralPath (Resolve-FactoryLoopConsumerPath $RepoRoot `
            '.factory-loop/factory-loop.json')).Hash.ToLowerInvariant()
    $commands = @($Provider.command)
    $commandNames = @('pullRequestCommand', 'acceptanceCommand')
    if ($target.runtime -ceq 'kubernetes') { $commandNames += 'buildCommand' }
    foreach ($name in $commandNames) {
        $relative = ([string]$target[$name]).Replace('\', '/')
        if ($relative -cnotmatch '^scripts/factory-loop/(?:[A-Za-z0-9_.-]+/)*[A-Za-z0-9_.-]+\.ps1$' -or
            $relative -iin $commands) {
            throw "Test delivery requires a distinct confined $name."
        }
        $path = Resolve-FactoryLoopConsumerPath $RepoRoot $relative
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required $name is missing." }
        $commands += $relative
        $identity[$name] = $relative
        $identity["${name}Sha256"] = (Get-FileHash -LiteralPath $path).Hash.ToLowerInvariant()
    }
    return $identity
}

function Assert-FactoryLoopTestDeliveryCurrent {
    param([string]$RepoRoot, [System.Collections.IDictionary]$Checkpoint, [switch]$ConfigurationOnly)
    $config = Read-FactoryLoopConfiguration -RepoRoot $RepoRoot
    $provider = Get-FactoryLoopPreMergeProvider $RepoRoot $config
    if ($config.mode -cne 'live' -or
        (ConvertTo-Json $provider -Compress) -cne (ConvertTo-Json $Checkpoint.originalRequest.provider -Compress) -or
        (ConvertTo-Json (Get-FactoryLoopTestDelivery $RepoRoot $config $provider) -Depth 10 -Compress) -cne
        (ConvertTo-Json $Checkpoint.originalRequest.testDelivery -Depth 10 -Compress) -or
        (-not $ConfigurationOnly -and -not (Test-FactoryLoopCriteriaBaselineUnchanged $RepoRoot $Checkpoint))) {
        throw 'Original test configuration, commands or confirmed criteria changed.'
    }
    return $provider
}

function Assert-FactoryLoopTestBinding {
    param($Binding, [hashtable]$Payload, [string[]]$AdditionalKeys = @())
    foreach ($key in @('runtime', 'workload', 'environment', 'sourceSha', 'mergeCommit', 'artifactDigest') + $AdditionalKeys) {
        $value = Get-FactoryLoopObjectItem $Binding $key
        if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value) -or $value -cne $Payload[$key]) {
            throw "Test delivery response did not bind $key."
        }
    }
    $actual = Get-FactoryLoopObjectItem $Binding 'target'
    if ($actual -isnot [System.Collections.IDictionary] -or $actual.Count -ne $Payload.target.Count) {
        throw 'Test delivery response did not bind the runtime target.'
    }
    foreach ($key in $Payload.target.Keys) {
        if (-not $actual.Contains($key) -or $actual[$key] -cne $Payload.target[$key]) {
            throw 'Test delivery response changed the runtime target.'
        }
    }
}

function ConvertTo-FactoryLoopTestTime {
    param($Value)
    if ($Value -is [datetime] -and $Value.Kind -eq [DateTimeKind]::Utc) { return $Value }
    $instant = [datetimeoffset]::MinValue
    if ($Value -isnot [string] -or $Value -cnotmatch 'T\d\d:\d\d:\d\d(?:\.\d{1,9})?(?:Z|\+00:00)$' -or
        -not [datetimeoffset]::TryParse($Value, [cultureinfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::None, [ref]$instant)) {
        throw 'Test delivery requires a valid UTC coverage time.'
    }
    return $instant.UtcDateTime
}

function Invoke-FactoryLoopTestDeliveryTick {
    param([string]$RepoRoot, [System.Collections.IDictionary]$Checkpoint, [scriptblock]$Clock,
        [switch]$ContinueTestDelivery)
    $stage = [string]$Checkpoint.stage
    $reason = 'test-delivery-configuration-or-criteria-changed'
    try {
        $provider = Assert-FactoryLoopTestDeliveryCurrent $RepoRoot $Checkpoint
        if ($stage -ceq 'awaiting-test-merge' -and -not $ContinueTestDelivery) { return }
        $target = $Checkpoint.originalRequest.testDelivery
        $payload = @{
            environment = 'test'; runtime = $target.runtime; target = $target.target; workload = $target.workload
            sourceSha = $Checkpoint.expectedSourceSha; mergeCommit = $Checkpoint.mergeCommit
            artifactDigest = $Checkpoint.artifactDigest; artifactPath = $Checkpoint.artifactPath
            imageId = Get-FactoryLoopObjectItem $Checkpoint 'imageId'; deploymentId = $Checkpoint.testDeploymentId
            deploymentOperationId = "$($Checkpoint.chainId):deployment:test:deploy"
        }
        if ($target.runtime -ceq 'kubernetes') {
            $payload.instances = Get-FactoryLoopObjectItem $Checkpoint 'testInstances'
        }
        $call = {
            param($domain, $action, $operationId, $inputPayload)
            [void](Assert-FactoryLoopTestDeliveryCurrent $RepoRoot $Checkpoint -ConfigurationOnly)
            $response = Invoke-FactoryLoopProjectCommand $RepoRoot $provider $action $operationId $inputPayload `
                -Domain $domain -TestDelivery
            [void](Assert-FactoryLoopTestDeliveryCurrent $RepoRoot $Checkpoint -ConfigurationOnly)
            $response
        }
        $Checkpoint.outcome = 'progressed'
        $Checkpoint.reason = $null
        switch -CaseSensitive ($stage) {
            'awaiting-test-merge' {
                $reason = 'test-human-merge-or-source-unverified'
                $payload.pullRequestId = $Checkpoint.pullRequestId
                $payload.provider = $provider.providerId
                $payload.repositoryId = $provider.repositoryId
                $payload.branch = $Checkpoint.branch
                $result = & $call pull-request read "$($Checkpoint.chainId):pull-request:read:$($Checkpoint.pollCount)" $payload
                $pr = Get-FactoryLoopAdapterDataItem $result 'pullRequest'
                $authoritative = Get-FactoryLoopAdapterDataItem $result 'authoritative'
                if ($result.status -cne 'ok' -or $result.providerId -cne $Checkpoint.pullRequestProviderId -or
                    $authoritative -isnot [bool] -or -not $authoritative -or
                    $pr.id -cne $Checkpoint.pullRequestId -or $pr.provider -cne $provider.providerId -or
                    $pr.repositoryId -cne $provider.repositoryId -or $pr.branch -cne $Checkpoint.branch -or
                    $pr.sourceSha -cne $Checkpoint.expectedSourceSha -or
                    $pr.operationId -cne "$($Checkpoint.chainId):pull-request:open:1" -or
                    $pr.autoMerge -isnot [bool] -or $pr.autoMerge) { throw $reason }
                if ($pr.status -ceq 'open') {
                    $Checkpoint.outcome = 'ready-for-human-merge'
                    break
                }
                if ($pr.status -cne 'merged' -or $pr.mergedByHuman -isnot [bool] -or -not $pr.mergedByHuman -or
                    [string]$pr.mergeCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw $reason }
                $parents = (@(git --no-replace-objects -C $RepoRoot rev-list --parents -n 1 ([string]$pr.mergeCommit) -- 2>$null) -join '') -split ' '
                if ($LASTEXITCODE -ne 0 -or $parents.Count -ne 3 -or $parents[0] -cne $pr.mergeCommit -or
                    $parents[2] -cne $Checkpoint.expectedSourceSha) { throw $reason }
                $Checkpoint.mergeCommit = [string]$pr.mergeCommit
                $Checkpoint.stage = 'test-image'
            }
            'test-image' {
                $reason = 'test-image-build-identity-unverified'
                if ($Checkpoint.pendingOperation) { throw $reason }
                $reason = 'test-build-context-unverified'
                $snapshot = New-FactoryLoopMergedArtifactSnapshot -RepoRoot $RepoRoot `
                    -MergeCommit $Checkpoint.mergeCommit -SourceSha $Checkpoint.expectedSourceSha `
                    -BuildContextPath $target.buildContextPath
                $Checkpoint.artifactDigest = $payload.artifactDigest = $snapshot.artifactDigest
                $Checkpoint.artifactPath = $payload.artifactPath = $snapshot.artifactPath
                $reason = 'test-image-build-identity-unverified'
                $payload.phase = 'build'
                $result = Invoke-FactoryLoopRecordedMutation $RepoRoot $Checkpoint deployment trigger `
                    "$($Checkpoint.chainId):deployment:test:build" $payload $call -Clock $Clock
                $binding = Get-FactoryLoopAdapterDataItem $result 'binding'
                Assert-FactoryLoopTestBinding $binding $payload
                if ($result.status -cne 'ok' -or $binding.imageId -cnotmatch '^sha256:[0-9a-f]{64}$' -or
                    $result.providerId -cne $binding.imageId -or
                    (Get-FactoryLoopApplicationDigest $snapshot.artifactPath) -cne $snapshot.artifactDigest) { throw $reason }
                $Checkpoint.imageId = [string]$binding.imageId
                $Checkpoint.pendingOperation = $null
                $Checkpoint.stage = 'test-container'
            }
            'test-container' {
                $reason = 'test-container-reconciliation-inconclusive'
                $op = $payload.deploymentOperationId
                $result = & $call deployment reconcile $op $payload
                $authoritative = Get-FactoryLoopAdapterDataItem $result 'authoritative'
                if ($authoritative -isnot [bool] -or -not $authoritative) { throw $reason }
                if ($result.status -ceq 'not-found') {
                    if ($Checkpoint.pendingOperation) { throw $reason }
                    $payload.phase = 'deploy'
                    try {
                        $result = Invoke-FactoryLoopRecordedMutation $RepoRoot $Checkpoint deployment trigger `
                            $op $payload $call -Clock $Clock
                    }
                    catch {
                        if (-not $Checkpoint.pendingOperation) { throw }
                        $Checkpoint.outcome = 'inconclusive'
                        $Checkpoint.reason = 'test-container-dispatch-uncertain'
                        break
                    }
                }
                $binding = Get-FactoryLoopAdapterDataItem $result 'binding'
                Assert-FactoryLoopTestBinding $binding $payload imageId
                $idPattern = if ($target.runtime -ceq 'kubernetes') {
                    '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                } else { '^[0-9a-f]{64}$' }
                if ($result.status -cne 'ok' -or $binding.deploymentId -cnotmatch $idPattern -or
                    $result.providerId -cne $binding.deploymentId) { throw $reason }
                $Checkpoint.testDeploymentId = [string]$binding.deploymentId
                $Checkpoint.pendingOperation = $null
                $Checkpoint.stage = 'test-container-read'
            }
            'test-container-read' {
                $reason = 'test-running-container-or-image-mismatch'
                $result = & $call deployment read "$($Checkpoint.chainId):deployment:test:read:$($Checkpoint.pollCount)" $payload
                Assert-FactoryLoopTestBinding (Get-FactoryLoopAdapterDataItem $result 'binding') $payload @('imageId', 'deploymentId')
                if ($target.runtime -ceq 'kubernetes' -and $result.status -ceq 'waiting' -and
                    $result.providerId -ceq $payload.deploymentId) {
                    $Checkpoint.outcome = 'waiting-for-test-rollout'
                    break
                }
                if ($result.status -cne 'ok' -or $result.providerId -cne $payload.deploymentId) { throw $reason }
                if ($target.runtime -ceq 'kubernetes') {
                    $instances = Get-FactoryLoopAdapterDataItem $result 'instances'
                    if ($instances -isnot [array] -or $instances.Count -notin (1..16) -or
                        @($instances | Where-Object { $_ -isnot [string] -or $_ -cnotmatch '^[0-9a-f-]{36}/[A-Za-z0-9._:/-]{1,256}$' }).Count -or
                        @($instances | Sort-Object -Unique).Count -ne $instances.Count) { throw $reason }
                    $Checkpoint.testInstances = $instances
                }
                $Checkpoint.stage = 'test-functional-acceptance'
            }
            'test-functional-acceptance' {
                $reason = 'test-functional-result-inconclusive'
                if ($Checkpoint.pendingOperation) { throw $reason }
                $result = Invoke-FactoryLoopRecordedMutation $RepoRoot $Checkpoint acceptance run `
                    "$($Checkpoint.chainId):acceptance:test:run" $payload $call -Clock $Clock
                Assert-FactoryLoopTestBinding (Get-FactoryLoopAdapterDataItem $result 'binding') $payload @('imageId', 'deploymentId')
                $verdict = Get-FactoryLoopAdapterDataItem $result 'acceptance'
                if ($result.status -cne 'ok' -or $result.providerId -cne $payload.deploymentId -or
                    @('scenario', 'expected', 'actual' | Where-Object {
                            $value = Get-FactoryLoopObjectItem $verdict $_
                            $value -isnot [string] -or $value.Length -gt 256 -or [string]::IsNullOrWhiteSpace($value)
                        }).Count) { throw $reason }
                $Checkpoint.pendingOperation = $null
                if ($verdict.actual -cne $verdict.expected) {
                    $Checkpoint.status = 'failed'
                    $Checkpoint.stage = $Checkpoint.outcome = 'test-failed'
                    $Checkpoint.reason = 'test-functional-result-mismatch'
                    break
                }
                $Checkpoint.telemetryStartedAtUtc = ([datetime](& $Clock)).ToUniversalTime().ToString('o')
                $Checkpoint.stage = 'test-bounded-observation'
            }
            'test-bounded-observation' {
                $reason = 'test-observation-coverage-inconclusive'
                $from = ConvertTo-FactoryLoopTestTime $Checkpoint.telemetryStartedAtUtc
                $through = $from.AddSeconds([int]$Checkpoint.observationSeconds)
                if (([datetime](& $Clock)).ToUniversalTime() -lt $through) {
                    $Checkpoint.outcome = 'waiting-for-test-observation'
                    break
                }
                $payload.fromUtc = $from.ToString('o')
                $payload.throughUtc = $through.ToString('o')
                $payload.cursor = $null
                $result = & $call telemetry query "$($Checkpoint.chainId):telemetry:test:$($Checkpoint.pollCount)" $payload
                Assert-FactoryLoopTestBinding (Get-FactoryLoopAdapterDataItem $result 'binding') $payload @('imageId', 'deploymentId')
                $data = $result.data
                $observedFrom = ConvertTo-FactoryLoopTestTime $data.observedFromUtc
                $observedThrough = ConvertTo-FactoryLoopTestTime $data.observedThroughUtc
                if ($result.status -cne 'ok' -or $result.providerId -cne $payload.deploymentId -or
                    $data.covered -isnot [bool] -or -not $data.covered -or
                    $data.instances -isnot [array] -or $observedFrom -gt $from -or
                    $observedThrough -lt $through -or $observedThrough -gt ([datetime](& $Clock)).ToUniversalTime() -or
                    $data.events -isnot [array] -or $data.events.Count -gt 256) { throw $reason }
                $expectedInstances = if ($target.runtime -ceq 'kubernetes') { @($Checkpoint.testInstances) } else { @($payload.deploymentId) }
                if (($data.instances -join "`n") -cne ($expectedInstances -join "`n")) { throw $reason }
                $failed = 0
                foreach ($event in $data.events) {
                    if ($event.status -cnotin @('ok', 'failed', 'error') -or $event.severity -cnotin @('info', 'critical')) {
                        throw $reason
                    }
                    if ($event.status -cin @('failed', 'error') -or $event.severity -ceq 'critical') { $failed++ }
                }
                $Checkpoint.testObservation = [ordered]@{
                    fromUtc = $payload.fromUtc; throughUtc = $payload.throughUtc
                    observedFromUtc = $observedFrom.ToString('o'); observedThroughUtc = $observedThrough.ToString('o')
                    instanceId = $payload.deploymentId; imageId = $payload.imageId
                    eventCount = $data.events.Count; failureCount = $failed
                }
                if ($target.runtime -ceq 'kubernetes') { $Checkpoint.testObservation.instances = @($data.instances) }
                if ($failed) {
                    $Checkpoint.status = 'failed'
                    $Checkpoint.stage = $Checkpoint.outcome = 'test-failed'
                    $Checkpoint.reason = 'test-observation-failure-events'
                }
                else {
                    $Checkpoint.status = 'completed'
                    $Checkpoint.stage = $Checkpoint.outcome = 'test-accepted'
                }
            }
            default { throw 'Unexpected test-delivery stage.' }
        }
    }
    catch {
        Set-FactoryLoopBlocked $Checkpoint $reason $Clock
    }
    $Checkpoint.updatedAtUtc = ([datetime](& $Clock)).ToUniversalTime().ToString('o')
    Write-FactoryLoopCheckpoint -RepoRoot $RepoRoot -Checkpoint $Checkpoint
}
