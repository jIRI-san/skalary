#requires -Version 7.0

function Test-FactoryLoopPersonalIds {
    param([object]$Fact, [string[]]$Name)

    if ($Fact -isnot [System.Collections.IDictionary]) { return $false }
    foreach ($key in $Name) {
        if ($Fact[$key] -isnot [string] -or $Fact[$key] -cnotmatch '\A[A-Za-z0-9][A-Za-z0-9._:/+=-]{0,199}\z') {
            return $false
        }
    }
    return $true
}

function Get-FactoryLoopPersonalOrigin {
    param([System.Collections.IDictionary]$Fact)

    $provenance = $Fact['publisherProvenance']
    if ((Test-FactoryLoopPersonalIds $provenance @('kind', 'recordId')) -and
        $provenance['kind'] -cin @('non-automation', 'automation')) {
        return $provenance['kind']
    }
    return 'unresolved'
}

function Get-FactoryLoopPersonalKey {
    param([string[]]$Part)

    $json = ConvertTo-Json -InputObject $Part -Compress
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($json))).ToLowerInvariant()
}

function New-FactoryLoopPersonalIntakeResult {
    param([string]$Status, [string]$Outcome, [string]$Reason, $OperationId)

    [pscustomobject]@{
        status = $Status
        outcome = $Outcome
        reason = $Reason
        operationId = $OperationId
    }
}

function Invoke-FactoryLoopPersonalIntake {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Scope,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Issue,
        [System.Collections.IDictionary]$Approval,
        [object]$ApprovalText
    )

    if (-not (Test-FactoryLoopPersonalIds $Scope @('providerId', 'repositoryId', 'ownerActorId'))) {
        throw 'Personal factory intake requires configured provider, repository and owner actor IDs.'
    }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $statePath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/personal-intake.json'

    $factIds = @('providerId', 'repositoryId', 'objectType', 'objectId', 'revision', 'actorId')
    if (-not (Test-FactoryLoopPersonalIds $Issue $factIds) -or $Issue['objectType'] -cne 'issue') {
        return New-FactoryLoopPersonalIntakeResult block blocked 'invalid-issue-facts'
    }
    if ($Issue['providerId'] -cne $Scope['providerId'] -or $Issue['repositoryId'] -cne $Scope['repositoryId']) {
        return New-FactoryLoopPersonalIntakeResult block blocked 'issue-outside-scope'
    }
    $origin = Get-FactoryLoopPersonalOrigin $Issue
    if ($origin -ceq 'unresolved') {
        return New-FactoryLoopPersonalIntakeResult block blocked 'issue-provenance-unresolved'
    }

    $approvalId = $null
    $reason = 'owner-creation'
    if ($PSBoundParameters.ContainsKey('Approval') -or $PSBoundParameters.ContainsKey('ApprovalText')) {
        if (-not (Test-FactoryLoopPersonalIds $Approval ($factIds + @('creationRevision', 'currentRevision'))) -or
            $Approval['objectType'] -cne 'issue-approval' -or
            $ApprovalText -isnot [string] -or
            -not [string]::Equals($ApprovalText, 'Approved for processing', [StringComparison]::Ordinal)) {
            return New-FactoryLoopPersonalIntakeResult block blocked 'invalid-approval-event'
        }
        if ($Approval['providerId'] -cne $Scope['providerId'] -or
            $Approval['repositoryId'] -cne $Scope['repositoryId'] -or
            $Approval['actorId'] -cne $Scope['ownerActorId']) {
            return New-FactoryLoopPersonalIntakeResult block blocked 'approval-outside-owner-scope'
        }
        if ((Get-FactoryLoopPersonalOrigin $Approval) -cne 'non-automation') {
            return New-FactoryLoopPersonalIntakeResult block blocked 'approval-provenance-ineligible'
        }
        $relationship = $Approval['relationship']
        if (-not (Test-FactoryLoopPersonalIds $relationship @('issueId', 'issueRevision')) -or
            $relationship['issueId'] -cne $Issue['objectId'] -or
            $relationship['issueRevision'] -cne $Issue['revision'] -or
            $Approval['revision'] -cne $Approval['creationRevision'] -or
            $Approval['revision'] -cne $Approval['currentRevision']) {
            return New-FactoryLoopPersonalIntakeResult block blocked 'approval-stale-or-unbound'
        }
        $approvalId = 'approval:' + (Get-FactoryLoopPersonalKey @($Approval['objectId']))
        $reason = 'owner-approval'
    }
    elseif ($origin -cne 'non-automation' -or $Issue['actorId'] -cne $Scope['ownerActorId']) {
        return New-FactoryLoopPersonalIntakeResult wait waiting 'owner-approval-required'
    }

    $scopeId = Get-FactoryLoopPersonalKey @($root, $Scope['providerId'], $Scope['repositoryId'], $Scope['ownerActorId'])
    $operationId = 'personal-intake:' + (Get-FactoryLoopPersonalKey @(
        $Scope['providerId'], $Scope['repositoryId'], $Issue['objectId']))
    $lockPath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        if (Test-Path -LiteralPath $statePath) {
            $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable -Depth 8
            if ($state -isnot [System.Collections.IDictionary] -or
                $state['schemaVersion'] -ne 1 -or $state['scopeId'] -isnot [string] -or
                $state['scopeId'] -cne $scopeId -or
                $state['admissions'] -isnot [System.Collections.IDictionary]) {
                throw 'Personal factory intake state is invalid or belongs to another consumer or owner scope.'
            }
        }
        else {
            $state = [ordered]@{ schemaVersion = 1; scopeId = $scopeId; admissions = [ordered]@{} }
        }
        if ($state.admissions.Contains($operationId)) {
            return New-FactoryLoopPersonalIntakeResult block blocked 'issue-already-admitted' $operationId
        }
        if ($approvalId -and $state.admissions.Values -ccontains $approvalId) {
            return New-FactoryLoopPersonalIntakeResult block blocked 'approval-already-used'
        }

        $state.admissions[$operationId] = $approvalId
        $temporary = "$statePath.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            $json = ConvertTo-Json -InputObject $state -Depth 8 -Compress
            [IO.File]::WriteAllText($temporary, $json, [Text.UTF8Encoding]::new($false))
            [IO.File]::Move($temporary, $statePath, $true)
        }
        finally {
            if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
        }
        return New-FactoryLoopPersonalIntakeResult allow admit $reason $operationId
    }
    finally { $lock.Dispose() }
}
