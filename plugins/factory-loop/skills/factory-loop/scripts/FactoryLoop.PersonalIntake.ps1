#requires -Version 7.0

function Test-FactoryLoopPersonalIds {
    param([object]$Fact, [string[]]$Name)

    if ($Fact -isnot [System.Collections.IDictionary]) { return $false }
    foreach ($key in $Name) {
        if ($key -eq 'repositoryId' -and $Fact['providerId'] -ceq 'azure-boards') {
            if ($Fact[$key] -isnot [string] -or $Fact[$key].Length -gt 200 -or
                $Fact[$key] -cnotmatch '\A[a-z0-9-]+(?:/[a-z0-9_-](?:[a-z0-9_.-]|%20)*){2}\z') { return $false }
            continue
        }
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

function Get-FactoryLoopPersonalFactKey {
    param($Fact, [string[]]$Fields)

    if (Test-FactoryLoopPersonalIds $Fact $Fields) {
        return Get-FactoryLoopPersonalKey @($Fields | ForEach-Object { $Fact[$_] })
    }
}

function Get-FactoryLoopPersonalScopeId {
    param([string]$RepoRoot, [System.Collections.IDictionary]$Scope)

    $parts = @($RepoRoot, $Scope['providerId'], $Scope['repositoryId'], $Scope['ownerActorId'])
    if ($Scope['providerId'] -ceq 'azure-boards' -and $Scope.Contains('boardsProject')) {
        $project = $Scope['boardsProject']
        if ($project -isnot [string] -or $project -cnotmatch '\A[a-z0-9-]+/[a-z0-9_-](?:[a-z0-9_.-]|%20)*\z') {
            throw 'Supply the lowercase Azure Boards organization/project.'
        }
        if (-not $Scope['repositoryId'].StartsWith("$project/", [StringComparison]::Ordinal)) {
            $parts += $project
        }
    }
    return Get-FactoryLoopPersonalKey $parts
}

function New-FactoryLoopPersonalResult {
    param([string]$Status, [string]$Outcome, [string]$Reason, $OperationId)

    [pscustomobject]@{
        status = $Status
        outcome = $Outcome
        reason = $Reason
        operationId = $OperationId
    }
}

function Write-FactoryLoopPersonalState {
    param([string]$Path, [System.Collections.IDictionary]$State)

    $temporary = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $json = ConvertTo-Json -InputObject $State -Depth 8 -Compress
        [IO.File]::WriteAllText($temporary, $json, [Text.UTF8Encoding]::new($false))
        [IO.File]::Move($temporary, $Path, $true)
    }
    finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
    }
}

function Save-FactoryLoopPersonalDecision {
    param(
        [string]$RepoRoot, [System.Collections.IDictionary]$Scope, [string]$StatePath,
        [string]$StateLabel, [string]$DecisionId, $AuthorityId, [string]$IssueId
    )

    $scopeId = Get-FactoryLoopPersonalScopeId $RepoRoot $Scope
    $lockPath = Resolve-FactoryLoopConsumerPath -RepoRoot $RepoRoot -RelativePath '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        if ($IssueId) {
            $publicationScopeId = $scopeId
            if ($Scope.Contains('repositoryFullName')) {
                if ($Scope['providerId'] -cne 'github.com' -or $Scope['repositoryId'] -cnotmatch '\A[1-9][0-9]*\z' -or
                    $Scope['repositoryFullName'] -isnot [string] -or
                    $Scope['repositoryFullName'] -cnotmatch '\A[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_][A-Za-z0-9._-]*\z') {
                    throw 'Supply repositoryFullName as the verified GitHub publication name for a github.com numeric repository scope.'
                }
                $publicationScopeId = Get-FactoryLoopPersonalScopeId $RepoRoot @{
                    providerId = 'github'; repositoryId = $Scope['repositoryFullName']; ownerActorId = $Scope['ownerActorId']
                }
            }
            $origin = Get-FactoryLoopIssueOrigin $RepoRoot $publicationScopeId $IssueId -Boards:($Scope.providerId -ceq 'azure-boards')
            if ($origin -ceq 'unresolved') { return 'issue-publication-unverified' }
            if ($origin -ceq 'automation' -and -not $AuthorityId) { return 'owner-approval-required' }
            $factoryOrigin = Get-FactoryLoopPersonalIncidentOrigin $RepoRoot $scopeId $IssueId
            if ($factoryOrigin -ceq 'unresolved') { return 'incident-publication-unverified' }
            if ($factoryOrigin -ceq 'automation' -and -not $AuthorityId) { return 'owner-approval-required' }
        }
        if (Test-Path -LiteralPath $StatePath) {
            $state = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json -AsHashtable -Depth 8
            if ($state -isnot [System.Collections.IDictionary] -or
                $state['schemaVersion'] -ne 1 -or $state['scopeId'] -isnot [string] -or
                $state['scopeId'] -cne $scopeId -or
                $state['admissions'] -isnot [System.Collections.IDictionary]) {
                throw "$StateLabel state is invalid or belongs to another consumer or owner scope."
            }
        }
        else {
            $state = [ordered]@{ schemaVersion = 1; scopeId = $scopeId; admissions = [ordered]@{} }
        }
        if ($state.admissions.Contains($DecisionId)) { return 'duplicate-decision' }
        if ($AuthorityId -and $state.admissions.Values -ccontains $AuthorityId) { return 'duplicate-authority' }

        $state.admissions[$DecisionId] = $AuthorityId
        Write-FactoryLoopPersonalState $StatePath $state
        return 'recorded'
    }
    finally { $lock.Dispose() }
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
        return New-FactoryLoopPersonalResult block blocked 'invalid-issue-facts'
    }
    if ($Issue['providerId'] -cne $Scope['providerId'] -or $Issue['repositoryId'] -cne $Scope['repositoryId'] -or
        ($Scope['providerId'] -ceq 'azure-boards' -and $Issue['boardsProject'] -cne $Scope['boardsProject'])) {
        return New-FactoryLoopPersonalResult block blocked 'issue-outside-scope'
    }
    $origin = Get-FactoryLoopPersonalOrigin $Issue
    if ($origin -ceq 'unresolved') {
        return New-FactoryLoopPersonalResult block blocked 'issue-provenance-unresolved'
    }

    $approvalId = $null
    $reason = 'owner-creation'
    if ($PSBoundParameters.ContainsKey('Approval') -or $PSBoundParameters.ContainsKey('ApprovalText')) {
        if (-not (Test-FactoryLoopPersonalIds $Approval ($factIds + @('creationRevision', 'currentRevision'))) -or
            $Approval['objectType'] -cne 'issue-approval' -or
            $ApprovalText -isnot [string] -or
            -not [string]::Equals($ApprovalText, 'Approved for processing', [StringComparison]::Ordinal)) {
            return New-FactoryLoopPersonalResult block blocked 'invalid-approval-event'
        }
        if ($Approval['providerId'] -cne $Scope['providerId'] -or
            $Approval['repositoryId'] -cne $Scope['repositoryId'] -or
            ($Scope['providerId'] -ceq 'azure-boards' -and $Approval['boardsProject'] -cne $Scope['boardsProject']) -or
            $Approval['actorId'] -cne $Scope['ownerActorId']) {
            return New-FactoryLoopPersonalResult block blocked 'approval-outside-owner-scope'
        }
        if ((Get-FactoryLoopPersonalOrigin $Approval) -cne 'non-automation') {
            return New-FactoryLoopPersonalResult block blocked 'approval-provenance-ineligible'
        }
        $relationship = $Approval['relationship']
        if (-not (Test-FactoryLoopPersonalIds $relationship @('issueId', 'issueRevision')) -or
            $relationship['issueId'] -cne $Issue['objectId'] -or
            $relationship['issueRevision'] -cne $Issue['revision'] -or
            $Approval['revision'] -cne $Approval['creationRevision'] -or
            $Approval['revision'] -cne $Approval['currentRevision']) {
            return New-FactoryLoopPersonalResult block blocked 'approval-stale-or-unbound'
        }
        $approvalId = 'approval:' + (Get-FactoryLoopPersonalKey @($Approval['objectId']))
        $reason = 'owner-approval'
    }
    elseif ($origin -cne 'non-automation' -or $Issue['actorId'] -cne $Scope['ownerActorId']) {
        return New-FactoryLoopPersonalResult wait waiting 'owner-approval-required'
    }

    $operationId = 'personal-intake:' + (Get-FactoryLoopPersonalKey @(
        $Scope['providerId'], $Scope['repositoryId'], $Issue['objectId']))
    switch -CaseSensitive (Save-FactoryLoopPersonalDecision $root $Scope $statePath 'Personal factory intake' `
            $operationId $approvalId -IssueId $Issue['objectId']) {
        'recorded' { return New-FactoryLoopPersonalResult allow admit $reason $operationId }
        'incident-publication-unverified' {
            return New-FactoryLoopPersonalResult block blocked 'incident-publication-unverified'
        }
        'issue-publication-unverified' {
            return New-FactoryLoopPersonalResult block blocked 'issue-publication-unverified'
        }
        'owner-approval-required' { return New-FactoryLoopPersonalResult wait waiting 'owner-approval-required' }
        'duplicate-decision' { return New-FactoryLoopPersonalResult block blocked 'issue-already-admitted' $operationId }
        'duplicate-authority' { return New-FactoryLoopPersonalResult block blocked 'approval-already-used' }
        default { throw 'Unexpected personal factory intake state result.' }
    }
}
