#requires -Version 7.0

function New-FactoryLoopPersonalTestResult {
    param([string]$Status, [string]$Outcome, [string]$Reason, $OperationId, $Data)

    [pscustomobject]@{ status = $Status; outcome = $Outcome; reason = $Reason; operationId = $OperationId; data = $Data }
}

function Read-FactoryLoopPersonalTestState {
    param([string]$Path, [string]$ScopeId)

    if (-not (Test-Path -LiteralPath $Path)) { return }
    $state = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable -Depth 8
    if ($state -isnot [System.Collections.IDictionary] -or $state['schemaVersion'] -ne 1 -or
        $state['scopeId'] -isnot [string] -or $state['scopeId'] -cne $ScopeId -or
        -not (Test-FactoryLoopPersonalIds $state['handoff'] @('operationId', 'mergeCommit', 'mergeTree')) -or
        @('deployment', 'verdict', 'incident' | Where-Object { -not $state.Contains($_) }).Count) {
        throw 'Personal test handoff state is invalid or belongs to another consumer or owner scope.'
    }
    $incident = $state.incident
    $verdict = $state.verdict
    if (($null -ne $state.deployment -and -not (Test-FactoryLoopPersonalIds $state.deployment @('key'))) -or
        ($null -ne $verdict -and (-not $state.deployment -or
            -not (Test-FactoryLoopPersonalIds $verdict @('status', 'evidenceId')) -or
            $verdict['status'] -cnotin @('accepted', 'regression') -or
            ($verdict['status'] -ceq 'regression') -ne ($null -ne $incident))) -or
        ($null -ne $incident -and (-not $verdict -or
            -not (Test-FactoryLoopPersonalIds $incident @('operationId', 'deploymentOperationId', 'regressionId')) -or
            $incident['deploymentOperationId'] -cne $state.handoff.operationId -or
            $incident['regressionId'] -cne $verdict['regressionId'] -or -not $incident.Contains('publication') -or
            ($null -ne $incident.publication -and
                -not (Test-FactoryLoopPersonalIds $incident.publication @('objectId', 'revision', 'recordId')))))) {
        throw 'Personal test handoff has an unreconstructable incident binding.'
    }
    return $state
}

function Get-FactoryLoopPersonalIncidentOrigin {
    param([string]$RepoRoot, [string]$ScopeId, [string]$IssueId)

    $path = Resolve-FactoryLoopConsumerPath $RepoRoot '.factory-loop/personal-test-handoff.json'
    $state = Read-FactoryLoopPersonalTestState $path $ScopeId
    if ($state -and $state.incident) {
        if ($null -eq $state.incident.publication) { return 'unresolved' }
        if ($state.incident.publication.objectId -ceq $IssueId) { return 'automation' }
    }
    return 'unknown-to-factory'
}

function Test-FactoryLoopPersonalMergeObject {
    param([string]$RepoRoot, [string]$Commit, [System.Collections.IDictionary]$Target)

    $PSNativeCommandUseErrorActionPreference = $false
    $resolved = @(git --no-replace-objects --no-lazy-fetch -C $RepoRoot rev-parse --verify --end-of-options "$Commit^{commit}" 2>$null)
    if ($LASTEXITCODE -ne 0 -or $resolved.Count -ne 1 -or $resolved[0] -cne $Commit) { return $false }
    $lines = @(git --no-replace-objects --no-lazy-fetch -C $RepoRoot cat-file commit $Commit 2>$null)
    if ($LASTEXITCODE -ne 0 -or $lines.Count -lt 4 -or $lines[0] -cne "tree $($Target.testedTree)") { return $false }
    $parents = @(foreach ($line in $lines) {
            if ($line -ceq '') { break }
            if ($line.StartsWith('parent ', [StringComparison]::Ordinal)) { $line.Substring(7) }
        })
    if ($parents.Count -ne 2 -or $parents[0] -cne $Target.baseSha -or $parents[1] -cne $Target.headSha) {
        return $false
    }
    $type = git --no-replace-objects --no-lazy-fetch -C $RepoRoot cat-file -t $Target.testedTree 2>$null
    return $LASTEXITCODE -eq 0 -and $type -ceq 'tree'
}

function Select-FactoryLoopPersonalTestHandoff {
    param(
        [string]$RepoRoot, [System.Collections.IDictionary]$State, [System.Collections.IDictionary]$Scope,
        [System.Collections.IDictionary]$Pin, $Readiness, [System.Collections.IDictionary]$Merge,
        [System.Collections.IDictionary]$TestTarget
    )

    $pins = @('pullRequestId', 'branch', 'criteriaCommit', 'criteriaMarker')
    $gitId = '\A(?:[a-f0-9]{40}|[a-f0-9]{64})\z'
    $fields = @('providerId', 'repositoryId') + $pins + @('headSha', 'baseSha', 'testedTree', 'validationInputId', 'checkId')
    $target = Get-FactoryLoopObjectItem $Readiness 'target'
    $readinessId = Get-FactoryLoopObjectItem $Readiness 'operationId'
    $targetKey = Get-FactoryLoopPersonalFactKey $target $fields
    if (-not (Test-FactoryLoopPersonalIds $Pin ($pins + 'headSha')) -or
        -not $targetKey -or $readinessId -isnot [string] -or
        $readinessId -cnotmatch '\Apersonal-validation:[a-f0-9]{64}\z' -or
        (Get-FactoryLoopObjectItem $Readiness 'outcome') -cne 'ready-for-human-merge' -or
        $target['providerId'] -cne $Scope['providerId'] -or $target['repositoryId'] -cne $Scope['repositoryId'] -or
        @($pins + 'headSha' | Where-Object { $target[$_] -cne $Pin[$_] }).Count -or
        @('criteriaCommit', 'headSha', 'baseSha', 'testedTree' | Where-Object { $target[$_] -cnotmatch $gitId }).Count -or
        $target['criteriaMarker'] -cnotmatch '\Asha256:[a-f0-9]{64}\z') {
        return New-FactoryLoopPersonalTestResult block blocked 'readiness-snapshot-unverified'
    }
    $mergeBinding = @('providerId', 'repositoryId', 'pullRequestId', 'branch', 'headSha', 'baseSha')
    if (-not (Test-FactoryLoopPersonalIds $Merge ($mergeBinding + @('status', 'actorId', 'mergeCommit'))) -or
        $Merge['status'] -cne 'merged' -or $Merge['actorId'] -cne $Scope['ownerActorId'] -or
        (Get-FactoryLoopPersonalOrigin $Merge) -cne 'non-automation' -or $Merge['mergeCommit'] -cnotmatch $gitId -or
        @($mergeBinding | Where-Object { $Merge[$_] -cne $target[$_] }).Count) {
        return New-FactoryLoopPersonalTestResult block blocked 'owner-merge-unverified'
    }
    $testFields = @('environment', 'targetId', 'workloadId', 'runtimeId')
    $testKey = Get-FactoryLoopPersonalFactKey $TestTarget $testFields
    if (-not $testKey -or $TestTarget['environment'] -cne 'test') {
        return New-FactoryLoopPersonalTestResult block blocked 'test-target-unverified'
    }
    $operationId = 'personal-test-deployment:' + (Get-FactoryLoopPersonalKey @(
        $State.scopeId, $targetKey, $readinessId, $Merge['mergeCommit'], $testKey))
    if ($State.handoff) {
        if ($State.handoff.operationId -cne $operationId) {
            return New-FactoryLoopPersonalTestResult block blocked 'different-test-handoff-already-reserved'
        }
        return New-FactoryLoopPersonalTestResult wait 'test-handoff-already-reserved' 'reconcile-original-deployment' `
            $operationId $State.handoff
    }

    $path = Resolve-FactoryLoopConsumerPath $RepoRoot '.factory-loop/personal-readiness.json'
    if (-not (Test-Path -LiteralPath $path)) {
        return New-FactoryLoopPersonalTestResult block blocked 'current-readiness-proof-unavailable'
    }
    $saved = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable -Depth 8
    $pinKey = Get-FactoryLoopPersonalKey (@($RepoRoot, $Scope['providerId'], $Scope['repositoryId'], $Scope['ownerActorId']) +
        @($pins | ForEach-Object { $Pin[$_] }))
    if ($saved -isnot [System.Collections.IDictionary] -or $saved['schemaVersion'] -ne 1 -or
        -not (Test-FactoryLoopPersonalIds $saved @('pinKey', 'latestKey', 'latestOperationId')) -or
        $saved['pinKey'] -cne $pinKey -or -not $saved.Contains('active') -or $null -ne $saved['active'] -or
        $saved['latestKey'] -cne $targetKey -or $saved['latestOperationId'] -cne $readinessId -or
        -not (Test-FactoryLoopPersonalIds $saved['lastProof'] @('operationId', 'targetKey', 'status')) -or
        $saved.lastProof.targetKey -cne $targetKey -or $saved.lastProof.operationId -cne $readinessId -or
        $saved.lastProof.status -cne 'passed') {
        return New-FactoryLoopPersonalTestResult block blocked 'current-readiness-proof-unavailable'
    }
    if (-not (Test-FactoryLoopPersonalMergeObject $RepoRoot $Merge['mergeCommit'] $target)) {
        return New-FactoryLoopPersonalTestResult block blocked 'merge-object-does-not-match-reviewed-parents-or-tree'
    }
    $handoff = [ordered]@{}
    foreach ($field in $fields) { $handoff[$field] = $target[$field] }
    foreach ($field in $testFields) { $handoff[$field] = $TestTarget[$field] }
    $handoff.mergeCommit = $Merge['mergeCommit']
    $handoff.mergeTree = $target.testedTree
    $handoff.readinessOperationId = $readinessId
    $handoff.operationId = $operationId
    $State.handoff = $handoff
    return New-FactoryLoopPersonalTestResult allow 'test-handoff-requested' 'verified-owner-merge' $operationId $handoff
}

function Update-FactoryLoopPersonalTestObservation {
    param(
        [System.Collections.IDictionary]$State,
        [System.Collections.IDictionary]$Deployment,
        [System.Collections.IDictionary]$Observation
    )

    $handoff = $State.handoff
    if (-not $handoff) { return New-FactoryLoopPersonalTestResult block blocked 'test-handoff-not-reserved' }
    $pinned = @('operationId', 'mergeCommit', 'mergeTree', 'environment', 'targetId', 'workloadId', 'runtimeId')
    $identifiers = $pinned + @('artifactDigest', 'deploymentId')
    $identity = Get-FactoryLoopPersonalFactKey $Deployment $identifiers
    if (-not $identity -or $Deployment['artifactDigest'] -cnotmatch '\Asha256:[a-f0-9]{64}\z' -or
        $Deployment['verified'] -isnot [bool] -or -not $Deployment['verified'] -or
        @($pinned | Where-Object { $Deployment[$_] -cne $handoff[$_] }).Count) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-deployment-binding-unverified'
    }
    try {
        $from = ConvertTo-FactoryLoopTestTime $Deployment['fromUtc']
        $through = ConvertTo-FactoryLoopTestTime $Deployment['throughUtc']
    }
    catch {
        if ($_.Exception.Message -cne 'Test delivery requires a valid UTC coverage time.') { throw }
        return New-FactoryLoopPersonalTestResult block blocked 'test-observation-window-unverified'
    }
    if ($from -ge $through) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-observation-window-unverified'
    }
    $deploymentKey = Get-FactoryLoopPersonalKey @($identity, $from.ToString('o'), $through.ToString('o'))
    if ($State.deployment -and $State.deployment.key -cne $deploymentKey) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-deployment-binding-changed'
    }
    if (-not $State.deployment) {
        $State.deployment = [ordered]@{ key = $deploymentKey; fromUtc = $from.ToString('o'); throughUtc = $through.ToString('o') }
        foreach ($field in $identifiers) { $State.deployment[$field] = $Deployment[$field] }
    }
    if ((Get-FactoryLoopPersonalFactKey $Observation $identifiers) -cne $identity -or
        -not (Test-FactoryLoopPersonalIds $Observation @('verdict', 'evidenceId')) -or
        $Observation['verdict'] -cnotin @('accepted', 'regression') -or
        $Observation['covered'] -isnot [bool] -or -not $Observation['covered']) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-observation-identity-or-coverage-unverified'
    }
    try {
        $observedFrom = ConvertTo-FactoryLoopTestTime $Observation['observedFromUtc']
        $observedThrough = ConvertTo-FactoryLoopTestTime $Observation['observedThroughUtc']
    }
    catch {
        if ($_.Exception.Message -cne 'Test delivery requires a valid UTC coverage time.') { throw }
        return New-FactoryLoopPersonalTestResult block blocked 'test-observation-window-unverified'
    }
    if ($observedFrom -gt $from -or $observedThrough -lt $through -or $observedThrough -gt [datetime]::UtcNow) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-observation-window-incomplete'
    }
    $verdict = $Observation['verdict']
    $regressionId = $null
    if ($verdict -ceq 'regression') {
        if (-not (Test-FactoryLoopPersonalIds $Observation @('regressionId'))) {
            return New-FactoryLoopPersonalTestResult block blocked 'stable-regression-identity-required'
        }
        $regressionId = $Observation['regressionId']
    }
    if ($State.verdict -and ($State.verdict.status -cne $verdict -or $State.verdict.regressionId -cne $regressionId)) {
        return New-FactoryLoopPersonalTestResult block blocked 'test-terminal-verdict-changed'
    }
    if (-not $State.verdict) {
        $State.verdict = [ordered]@{ status = $verdict; evidenceId = $Observation['evidenceId']; regressionId = $regressionId }
    }
    if ($verdict -ceq 'accepted') {
        return New-FactoryLoopPersonalTestResult accepted accepted 'bound-test-observation-accepted' $handoff.operationId
    }
    if ($State.incident) {
        return New-FactoryLoopPersonalTestResult wait 'incident-already-published' 'stable-regression-already-recorded' `
            $State.incident.operationId $State.incident.publication
    }
    $incidentId = 'personal-test-incident:' + (Get-FactoryLoopPersonalKey @(
        $handoff.providerId, $handoff.repositoryId, $handoff.operationId, $regressionId))
    $State.incident = [ordered]@{
        operationId = $incidentId; deploymentOperationId = $handoff.operationId
        providerId = $handoff.providerId; repositoryId = $handoff.repositoryId
        regressionId = $regressionId; publication = $null
    }
    return New-FactoryLoopPersonalTestResult allow 'incident-requested' 'verified-test-regression' $incidentId $State.incident
}

function Complete-FactoryLoopPersonalTestIncident {
    param([System.Collections.IDictionary]$State, [System.Collections.IDictionary]$Effect)

    $incident = $State.incident
    if (-not $incident -or $incident.publication) {
        return New-FactoryLoopPersonalTestResult block blocked 'no-incident-awaiting-reconciliation'
    }
    $binding = @('providerId', 'repositoryId', 'operationId', 'deploymentOperationId', 'regressionId')
    if (-not (Test-FactoryLoopPersonalIds $Effect ($binding + @('objectType', 'objectId', 'revision', 'status'))) -or
        $Effect['objectType'] -cne 'issue' -or $Effect['status'] -cne 'published' -or
        (Get-FactoryLoopPersonalOrigin $Effect) -cne 'automation' -or
        @($binding | Where-Object { $Effect[$_] -cne $incident[$_] }).Count) {
        return New-FactoryLoopPersonalTestResult block blocked 'incident-publication-unverified' $incident.operationId
    }
    $incident.publication = [ordered]@{
        objectId = $Effect['objectId']; revision = $Effect['revision']; recordId = $Effect['publisherProvenance']['recordId']
    }
    return New-FactoryLoopPersonalTestResult wait 'incident-observed' 'separate-owner-approval-required' `
        $incident.operationId $incident.publication
}

function Invoke-FactoryLoopPersonalTestHandoff {
    [CmdletBinding(DefaultParameterSetName = 'Handoff')]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Scope,
        [Parameter(Mandatory, ParameterSetName = 'Handoff')][System.Collections.IDictionary]$PinnedPullRequest,
        [Parameter(Mandatory, ParameterSetName = 'Handoff')][object]$Readiness,
        [Parameter(Mandatory, ParameterSetName = 'Handoff')][System.Collections.IDictionary]$Merge,
        [Parameter(Mandatory, ParameterSetName = 'Handoff')][System.Collections.IDictionary]$TestTarget,
        [Parameter(Mandatory, ParameterSetName = 'Observe')][System.Collections.IDictionary]$Deployment,
        [Parameter(Mandatory, ParameterSetName = 'Observe')][System.Collections.IDictionary]$Observation,
        [Parameter(Mandatory, ParameterSetName = 'Reconcile')][System.Collections.IDictionary]$IncidentEffect
    )

    if (-not (Test-FactoryLoopPersonalIds $Scope @('providerId', 'repositoryId', 'ownerActorId'))) {
        throw 'Personal test handoff requires configured provider, repository and owner scope.'
    }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $path = Resolve-FactoryLoopConsumerPath $root '.factory-loop/personal-test-handoff.json'
    $scopeId = Get-FactoryLoopPersonalScopeId $root $Scope
    $lockPath = Resolve-FactoryLoopConsumerPath $root '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $state = Read-FactoryLoopPersonalTestState $path $scopeId
        if (-not $state) {
            $state = [ordered]@{
                schemaVersion = 1; scopeId = $scopeId; handoff = $null; deployment = $null; verdict = $null; incident = $null
            }
        }
        $mode = $PSCmdlet.ParameterSetName
        if ($mode -cne 'Reconcile' -and $state.incident -and $null -eq $state.incident.publication) {
            return New-FactoryLoopPersonalTestResult block blocked 'incident-publication-reconciliation-required' `
                $state.incident.operationId $state.incident
        }
        $decision = switch -CaseSensitive ($mode) {
            'Handoff' { Select-FactoryLoopPersonalTestHandoff $root $state $Scope $PinnedPullRequest $Readiness $Merge $TestTarget }
            'Observe' { Update-FactoryLoopPersonalTestObservation $state $Deployment $Observation }
            'Reconcile' { Complete-FactoryLoopPersonalTestIncident $state $IncidentEffect }
        }
        if ($state.handoff) { Write-FactoryLoopPersonalState $path $state }
        return $decision
    }
    finally { $lock.Dispose() }
}
