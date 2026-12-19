#requires -Version 7.0

function New-FactoryLoopConflictResult {
    param([string]$Status, [string]$Outcome, [string]$Reason, $OperationId, $Target)

    [pscustomobject]@{
        status = $Status
        outcome = $Outcome
        reason = $Reason
        operationId = $OperationId
        target = $Target
    }
}

function Get-FactoryLoopPendingConflictEffect {
    param([System.Collections.IDictionary]$State, [string[]]$Fields)

    $pending = $null
    foreach ($key in $State.conflicts.Keys) {
        $entry = $State.conflicts[$key]
        if ($entry -isnot [System.Collections.IDictionary] -or -not $entry.Contains('attempt') -or
            (Get-FactoryLoopPersonalFactKey $entry['target'] $Fields) -cne $key -or
            -not (Test-FactoryLoopPersonalIds $entry['alert'] @('operationId')) -or
            -not $entry.alert.Contains('receipt') -or
            ($null -ne $entry.alert.receipt -and
                (-not (Test-FactoryLoopPersonalIds $entry.alert.receipt @('objectId', 'revision', 'status')) -or
                $entry.alert.receipt.status -cne 'published')) -or
            ($null -ne $entry.attempt -and ($null -eq $entry.alert.receipt -or
                -not (Test-FactoryLoopPersonalIds $entry.attempt @('operationId', 'commandId', 'commandRevision')) -or
                -not $entry.attempt.Contains('receipt') -or
                ($null -ne $entry.attempt.receipt -and
                    (-not (Test-FactoryLoopPersonalIds $entry.attempt.receipt @('objectId', 'revision', 'status')) -or
                    $entry.attempt.receipt.status -cnotin @('completed', 'failed')))))) {
            throw 'Personal conflict state has an unreconstructable effect binding.'
        }
        $kind = if ($null -eq $entry.alert.receipt) { 'alert' }
            elseif ($entry.attempt -and $null -eq $entry.attempt.receipt) { 'attempt' }
        if ($kind) {
            if ($pending) { throw 'Personal conflict state has more than one unresolved effect.' }
            $pending = @{ kind = $kind; key = $key; entry = $entry }
        }
    }
    return $pending
}

function Update-FactoryLoopPersonalConflict {
    param(
        [System.Collections.IDictionary]$State, [System.Collections.IDictionary]$Target, [string[]]$Fields,
        [string]$TargetKey, [bool]$Conflicting, [string]$OwnerActorId,
        [bool]$HasCommand, [System.Collections.IDictionary]$Command,
        [bool]$HasEffect, [System.Collections.IDictionary]$Effect
    )

    $pending = Get-FactoryLoopPendingConflictEffect $State $Fields
    if (-not $Conflicting -or $State.activeKey -cne $TargetKey) { $State.activeKey = $null }

    if ($pending) {
        $operation = $pending.entry[$pending.kind]
        $originalTarget = $pending.entry.target
        if (-not $HasEffect) {
            return New-FactoryLoopConflictResult block 'conflict-blocked' "$($pending.kind)-reconciliation-required" `
                $operation.operationId $originalTarget
        }
        $matches = -not $HasCommand -and
            (Test-FactoryLoopPersonalIds $Effect @('kind', 'operationId', 'status', 'objectId', 'revision')) -and
            $Effect['kind'] -ceq $pending.kind -and $Effect['operationId'] -ceq $operation.operationId -and
            (Get-FactoryLoopPersonalFactKey $Effect['target'] $Fields) -ceq $pending.key
        if ($matches) {
            $matches = if ($pending.kind -ceq 'alert') {
                $Effect['status'] -ceq 'published' -and (Get-FactoryLoopPersonalOrigin $Effect) -ceq 'automation'
            }
            else { $Effect['status'] -cin @('completed', 'failed') }
        }
        if (-not $matches) {
            return New-FactoryLoopConflictResult block 'conflict-blocked' 'effect-reconciliation-unverified' `
                $operation.operationId $originalTarget
        }
        $operation.receipt = [ordered]@{
            objectId = $Effect['objectId']; revision = $Effect['revision']; status = $Effect['status']
        }
        $status = if ($Effect['status'] -ceq 'failed') { 'block' } else { 'wait' }
        return New-FactoryLoopConflictResult $status 'conflict-effect-observed' $Effect['status'] `
            $operation.operationId $originalTarget
    }
    if ($HasEffect) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'no-effect-awaiting-reconciliation'
    }
    if (-not $Conflicting) {
        if ($HasCommand) { return New-FactoryLoopConflictResult block 'conflict-blocked' 'no-active-conflict' }
        return New-FactoryLoopConflictResult wait 'validation-required' 'no-current-conflict'
    }

    $entry = $State.conflicts[$TargetKey]
    if (-not $entry) {
        if ($HasCommand) { return New-FactoryLoopConflictResult block 'conflict-blocked' 'active-alert-required' }
        $alertId = 'personal-conflict-alert:' + (Get-FactoryLoopPersonalKey @($State.pinKey, $TargetKey))
        $State.activeKey = $TargetKey
        $State.conflicts[$TargetKey] = [ordered]@{
            target = $Target; alert = [ordered]@{ operationId = $alertId; receipt = $null }; attempt = $null
        }
        return New-FactoryLoopConflictResult allow 'conflict-alert-requested' 'new-pinned-conflict' $alertId $Target
    }
    if ($State.activeKey -cne $TargetKey) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'prior-alert-no-longer-active'
    }
    if ($entry.attempt) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'resolution-attempt-already-used' `
            $entry.attempt.operationId $Target
    }
    if (-not $HasCommand) {
        return New-FactoryLoopConflictResult wait 'owner-resolution-required' 'current-alert-awaits-owner'
    }

    $commandFields = @('providerId', 'repositoryId', 'objectType', 'objectId', 'actorId',
        'revision', 'creationRevision', 'currentRevision', 'command')
    if (-not (Test-FactoryLoopPersonalIds $Command $commandFields) -or
        $Command['objectType'] -cne 'conflict-command' -or $Command['command'] -cne 'resolve-and-resume' -or
        $Command['providerId'] -cne $Target['providerId'] -or $Command['repositoryId'] -cne $Target['repositoryId'] -or
        $Command['actorId'] -cne $OwnerActorId -or (Get-FactoryLoopPersonalOrigin $Command) -cne 'non-automation') {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'resolution-command-ineligible'
    }
    $link = $Command['relationship']
    $alert = $entry.alert.receipt
    $tuple = @('pullRequestId', 'headSha', 'baseSha')
    if (-not (Test-FactoryLoopPersonalIds $link ($tuple + @('alertId', 'alertRevision'))) -or
        $link['alertId'] -cne $alert.objectId -or $link['alertRevision'] -cne $alert.revision -or
        @($tuple | Where-Object { $link[$_] -cne $Target[$_] }).Count -or
        $Command['revision'] -cne $Command['creationRevision'] -or $Command['revision'] -cne $Command['currentRevision']) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'resolution-command-stale-or-unbound'
    }
    if (@($State.conflicts.Values | Where-Object { $_.attempt -and
                $_.attempt.commandId -ceq $Command['objectId'] }).Count) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'resolution-command-already-used'
    }

    $attemptId = 'personal-conflict-attempt:' + (Get-FactoryLoopPersonalKey @($State.pinKey, $TargetKey))
    $entry.attempt = [ordered]@{
        operationId = $attemptId; commandId = $Command['objectId']
        commandRevision = $Command['revision']; receipt = $null
    }
    return New-FactoryLoopConflictResult allow 'resolution-attempt-requested' 'current-owner-resolution-command' `
        $attemptId $Target
}

function Invoke-FactoryLoopPersonalConflict {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Scope,
        [Parameter(Mandatory)][System.Collections.IDictionary]$PinnedPullRequest,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Current,
        [System.Collections.IDictionary]$Command,
        [System.Collections.IDictionary]$Effect
    )

    $pinFields = @('pullRequestId', 'branch', 'criteriaCommit', 'criteriaMarker')
    $gitId = '\A(?:[a-f0-9]{40}|[a-f0-9]{64})\z'
    if (-not (Test-FactoryLoopPersonalIds $Scope @('providerId', 'repositoryId', 'ownerActorId')) -or
        -not (Test-FactoryLoopPersonalIds $PinnedPullRequest ($pinFields + 'headSha')) -or
        $PinnedPullRequest['criteriaCommit'] -cnotmatch $gitId -or $PinnedPullRequest['headSha'] -cnotmatch $gitId -or
        $PinnedPullRequest['criteriaMarker'] -cnotmatch '\Asha256:[a-f0-9]{64}\z') {
        throw 'Personal conflict policy requires configured owner scope and a pinned PR, branch, criteria and accepted head.'
    }
    $fields = @('providerId', 'repositoryId') + $pinFields + @('headSha', 'baseSha')
    $targetKey = Get-FactoryLoopPersonalFactKey $Current $fields
    if (-not $targetKey -or $Current['baseSha'] -cnotmatch $gitId -or
        $Current['pullRequestState'] -isnot [string] -or $Current['pullRequestState'] -cne 'open' -or
        $Current['conflictState'] -isnot [string] -or $Current['conflictState'] -cnotin @('conflicting', 'clear')) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'current-conflict-target-unverified'
    }
    if ($Current['providerId'] -cne $Scope['providerId'] -or $Current['repositoryId'] -cne $Scope['repositoryId'] -or
        @($pinFields + 'headSha' | Where-Object { $Current[$_] -cne $PinnedPullRequest[$_] }).Count) {
        return New-FactoryLoopConflictResult block 'conflict-blocked' 'current-target-outside-pinned-pr'
    }

    $target = [ordered]@{}
    foreach ($field in $fields) { $target[$field] = $Current[$field] }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $statePath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/personal-conflict.json'
    $lockPath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/loop.lock'
    $pinKey = Get-FactoryLoopPersonalKey (@($root, $Scope['providerId'], $Scope['repositoryId'], $Scope['ownerActorId']) +
        @($pinFields | ForEach-Object { $PinnedPullRequest[$_] }))
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        if (Test-Path -LiteralPath $statePath) {
            $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable -Depth 8
            if ($state -isnot [System.Collections.IDictionary] -or $state['schemaVersion'] -ne 1 -or
                $state['pinKey'] -isnot [string] -or $state['pinKey'] -cne $pinKey -or
                $state['conflicts'] -isnot [System.Collections.IDictionary] -or
                -not $state.Contains('activeKey') -or ($null -ne $state.activeKey -and
                    ($state.activeKey -isnot [string] -or -not $state.conflicts.Contains($state.activeKey)))) {
                throw 'Personal conflict state is invalid or belongs to another consumer or pinned PR.'
            }
        }
        else {
            $state = [ordered]@{ schemaVersion = 1; pinKey = $pinKey; activeKey = $null; conflicts = [ordered]@{} }
        }
        $decision = Update-FactoryLoopPersonalConflict $state $target $fields $targetKey `
            ($Current['conflictState'] -ceq 'conflicting') $Scope['ownerActorId'] `
            ($PSBoundParameters.ContainsKey('Command')) $Command ($PSBoundParameters.ContainsKey('Effect')) $Effect
        Write-FactoryLoopPersonalState $statePath $state
        return $decision
    }
    finally { $lock.Dispose() }
}
