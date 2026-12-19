#requires -Version 7.0

function New-FactoryLoopReadinessResult {
    param([string]$Status, [string]$Outcome, [string]$Reason, $OperationId, $Target)

    [pscustomobject]@{
        status = $Status
        outcome = $Outcome
        reason = $Reason
        operationId = $OperationId
        target = $Target
    }
}

function Update-FactoryLoopPersonalReadiness {
    param(
        [System.Collections.IDictionary]$State,
        [System.Collections.IDictionary]$Target,
        [string]$TargetKey,
        [bool]$HasProof,
        [bool]$ProofMatches,
        [System.Collections.IDictionary]$Proof
    )

    if ($State.latestKey -cne $TargetKey) {
        $State.latestKey = $TargetKey
        $State.latestOperationId = $null
    }
    $active = $State.active
    if ($HasProof) {
        if (-not $ProofMatches -or (-not $active -and $Proof['operationId'] -cne $State.latestOperationId)) {
            return New-FactoryLoopReadinessResult block 'readiness-blocked' 'validation-proof-mismatch'
        }

        if ($active) {
            $State.lastProof = [ordered]@{
                operationId = $active.operationId; targetKey = $active.targetKey; status = $Proof['status']
            }
            $State.active = $null
        }
        if ($Proof['operationId'] -ceq $State.latestOperationId) {
            if ($Proof['status'] -ceq 'passed') {
                return New-FactoryLoopReadinessResult ready 'ready-for-human-merge' 'current-validation-passed' `
                    $Proof['operationId'] $Target
            }
            return New-FactoryLoopReadinessResult block 'readiness-blocked' 'current-validation-failed' `
                $Proof['operationId']
        }
        # The finished operation is historical; reserve only the latest target below.
    }
    elseif ($active) {
        return New-FactoryLoopReadinessResult wait 'validation-in-flight' 'active-validation-unfinished' `
            $active.operationId
    }
    elseif ($State.latestOperationId) {
        return New-FactoryLoopReadinessResult wait 'current-proof-required' 'refresh-validation-proof' `
            $State.latestOperationId
    }

    $State.sequence = [long]$State.sequence + 1
    $operationId = 'personal-validation:' + (Get-FactoryLoopPersonalKey @(
        $State.pinKey, $TargetKey, ([long]$State.sequence).ToString([Globalization.CultureInfo]::InvariantCulture)))
    $State.active = [ordered]@{ operationId = $operationId; targetKey = $TargetKey }
    $State.latestOperationId = $operationId
    return New-FactoryLoopReadinessResult wait 'validation-requested' 'current-validation-required' $operationId $Target
}

function Invoke-FactoryLoopPersonalReadiness {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Scope,
        [Parameter(Mandatory)][System.Collections.IDictionary]$PinnedPullRequest,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Current,
        [System.Collections.IDictionary]$Proof
    )

    $pinFields = @('pullRequestId', 'branch', 'criteriaCommit', 'criteriaMarker')
    $gitId = '\A(?:[a-f0-9]{40}|[a-f0-9]{64})\z'
    if (-not (Test-FactoryLoopPersonalIds $Scope @('providerId', 'repositoryId', 'ownerActorId')) -or
        -not (Test-FactoryLoopPersonalIds $PinnedPullRequest ($pinFields + 'headSha')) -or
        $PinnedPullRequest['criteriaCommit'] -cnotmatch $gitId -or
        $PinnedPullRequest['headSha'] -cnotmatch $gitId -or
        $PinnedPullRequest['criteriaMarker'] -cnotmatch '\Asha256:[a-f0-9]{64}\z') {
        throw 'Personal readiness requires configured owner scope and a pinned PR, branch, criteria and accepted head.'
    }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $statePath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/personal-readiness.json'
    $refFields = @('headSha', 'baseSha')
    $observationFields = @('providerId', 'repositoryId') + $pinFields + $refFields
    if (-not (Test-FactoryLoopPersonalIds $Current $observationFields) -or
        $Current['headSha'] -cnotmatch $gitId -or $Current['baseSha'] -cnotmatch $gitId) {
        return New-FactoryLoopReadinessResult block 'readiness-blocked' 'current-validation-target-unverified'
    }
    if ($Current['pullRequestState'] -isnot [string] -or $Current['pullRequestState'] -cne 'open') {
        return New-FactoryLoopReadinessResult block 'readiness-blocked' 'current-pr-not-confirmed-open'
    }
    if ($Current['providerId'] -cne $Scope['providerId'] -or $Current['repositoryId'] -cne $Scope['repositoryId'] -or
        @($pinFields | Where-Object { $Current[$_] -cne $PinnedPullRequest[$_] }).Count) {
        return New-FactoryLoopReadinessResult block 'readiness-blocked' 'current-target-outside-pinned-pr'
    }

    $validationFields = @('testedTree', 'validationInputId', 'checkId')
    $fields = $observationFields + $validationFields
    $targetKey = Get-FactoryLoopPersonalFactKey $Current $fields
    $blockReason = if (-not $targetKey -or $Current['testedTree'] -cnotmatch $gitId) {
        'current-validation-target-unverified'
    } elseif ($Current['headSha'] -cne $PinnedPullRequest['headSha']) {
        'current-target-outside-pinned-pr'
    }
    $refKey = Get-FactoryLoopPersonalFactKey $Current $refFields
    $pinKey = Get-FactoryLoopPersonalKey (@($root, $Scope['providerId'], $Scope['repositoryId'], $Scope['ownerActorId']) +
        @($pinFields | ForEach-Object { $PinnedPullRequest[$_] }))

    $lockPath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        if (Test-Path -LiteralPath $statePath) {
            $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable -Depth 8
            if ($state -isnot [System.Collections.IDictionary] -or $state['schemaVersion'] -ne 1 -or
                $state['pinKey'] -isnot [string] -or $state['pinKey'] -cne $pinKey -or
                ($state['sequence'] -isnot [long] -and $state['sequence'] -isnot [int]) -or
                $state['sequence'] -lt 0 -or
                ($state.Contains('latestRefKey') -and
                    ($state['latestRefKey'] -isnot [string] -or $state['latestRefKey'] -cnotmatch '\A[a-f0-9]{64}\z')) -or
                ($state.Contains('latestValidation') -and
                    (-not (Test-FactoryLoopPersonalIds $state['latestValidation'] $validationFields) -or
                        $state['latestValidation']['testedTree'] -cnotmatch $gitId)) -or
                @('sequence', 'latestKey', 'latestOperationId', 'active', 'lastProof' |
                    Where-Object { -not $state.Contains($_) }).Count) {
                throw 'Personal readiness state is invalid or belongs to another consumer or pinned PR.'
            }
        }
        else {
            $state = [ordered]@{
                schemaVersion = 1; pinKey = $pinKey; sequence = 0
                latestKey = $null; latestOperationId = $null; active = $null; lastProof = $null
            }
        }

        $hasProof = $PSBoundParameters.ContainsKey('Proof')
        $expected = if ($state.active) { $state.active } else { $state.lastProof }
        $proofTargetKey = if ($hasProof -and $expected -and
            (Test-FactoryLoopPersonalIds $Proof @('operationId', 'status')) -and $Proof['status'] -cin @('passed', 'failed')) {
            Get-FactoryLoopPersonalFactKey $Proof['target'] $fields
        }
        $proofMatches = $proofTargetKey -and $Proof['operationId'] -ceq $expected.operationId -and
            $proofTargetKey -ceq $expected.targetKey
        $contradictsCompletion = $proofMatches -and -not $state.active -and
            $Proof['operationId'] -ceq $state.latestOperationId -and $proofTargetKey -ceq $state.latestKey -and
            $Proof['status'] -cne $expected.status
        if ($contradictsCompletion) { $state.latestOperationId = $null }

        if ($blockReason) {
            $previous = $state['latestValidation']
            # Missing current facts do not invalidate readiness; known facts must match the saved binding.
            $validationDrift = @($validationFields | Where-Object {
                (Test-FactoryLoopPersonalIds $Current @($_)) -and
                ($_ -cne 'testedTree' -or $Current[$_] -cmatch $gitId) -and
                ($null -eq $previous -or $Current[$_] -cne $previous[$_])
            }).Count -gt 0
            $retireTarget = $state['latestKey'] -and ($state['latestRefKey'] -cne $refKey -or $validationDrift)
            if ($retireTarget) {
                $state['latestRefKey'] = $refKey
                $state['latestKey'] = $null
                $state['latestOperationId'] = $null
            }
            if ($retireTarget -or $contradictsCompletion) { Write-FactoryLoopPersonalState $statePath $state }
            return New-FactoryLoopReadinessResult block 'readiness-blocked' $blockReason
        }

        $state['latestRefKey'] = $refKey
        $validation = [ordered]@{}
        foreach ($field in $validationFields) { $validation[$field] = $Current[$field] }
        $state['latestValidation'] = $validation
        $target = [ordered]@{}
        foreach ($field in $fields) { $target[$field] = $Current[$field] }
        $decision = Update-FactoryLoopPersonalReadiness $state $target $targetKey $hasProof $proofMatches $Proof
        Write-FactoryLoopPersonalState $statePath $state
        return $decision
    }
    finally { $lock.Dispose() }
}
