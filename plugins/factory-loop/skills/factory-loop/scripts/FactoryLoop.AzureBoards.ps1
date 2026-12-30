#requires -Version 7.0
Import-Module (Join-Path (Get-FactoryLoopBaselineRoot) 'AzureBoards.psm1')

function Get-FactoryLoopBoardsCommentId {
    param($Comment, [int]$Number)
    $id = $Comment['commentId'] ?? $Comment['id']
    if ($Comment['workItemId'] -ne $Number -or [string]$id -cnotmatch '^[1-9][0-9]*$' -or
        ($Comment['id'] -and $Comment['id'] -ne $id)) {
        throw 'Mismatched Azure Boards comment.'
    }
    [string]$id
}

function Get-FactoryLoopBoardsComments {
    param($Scope, [int]$Number)
    $base = "$($Scope.ProjectUri)/_apis/wit/workItems/$Number/comments?api-version=7.1-preview.4"
    $uri = $base
    $seen = @{}
    $ids = @{}
    do {
        $page = Invoke-AzureBoardsRequest $uri
        if ($page['comments'] -isnot [array] -or ($page.Contains('count') -and $page['count'] -ne $page.comments.Count)) {
            throw 'Incomplete Azure Boards comment list.'
        }
        foreach ($comment in $page.comments) {
            $id = Get-FactoryLoopBoardsCommentId $comment $Number
            if ($ids.ContainsKey($id)) { throw 'Repeated Azure Boards comment.' }
            $ids[$id] = $true
            $comment
        }
        $next = [string]$page['continuationToken']
        if ($next) {
            if ($seen.ContainsKey($next)) { throw 'Repeated Azure Boards continuation.' }
            $seen[$next] = $true
            $uri = "$base&continuationToken=$([uri]::EscapeDataString($next))"
        }
    } while ($next)
    if ($page.Contains('totalCount') -and $page.totalCount -ne $ids.Count) { throw 'Incomplete Azure Boards comment list.' }
}

function Get-FactoryLoopAzureBoardsIssue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Repository,
        [ValidateRange(1,2147483647)][int]$IssueNumber,
        [string]$BoardsProject = ($Repository -replace '/[^/]+$', '')
    )
    $scope = Get-AzureBoardsScope $Repository -BoardsProject $BoardsProject
    if ($IssueNumber) {
        $item = Get-AzureBoardsItem $scope $IssueNumber
        [pscustomobject]@{ item = $item; comments = @(Get-FactoryLoopBoardsComments $scope $IssueNumber) }
    } else {
        Find-AzureBoardsItems $scope
    }
}

function Publish-FactoryLoopAzureBoardsIssue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][string]$Repository,
        [Parameter(Mandatory)][guid]$OwnerActorId,
        [Parameter(Mandatory)][ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9._:/+=-]{0,199}\z')][string]$OperationId,
        [Parameter(Mandatory)][ValidateSet('issue','comment')][string]$Kind,
        [ValidatePattern('^[A-Za-z][A-Za-z0-9 -]{0,99}$')][string]$WorkItemType = 'Product Backlog Item',
        [string]$Title,
        [Parameter(Mandatory)][string]$Body,
        [ValidateRange(1,2147483647)][int]$IssueNumber,
        [switch]$Publish,
        [string]$BoardsProject = ($Repository -replace '/[^/]+$', '')
    )
    $scope = Get-AzureBoardsScope $Repository -BoardsProject $BoardsProject
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $Kind = $Kind.ToLowerInvariant()
    if ($OwnerActorId -eq [guid]::Empty -or [string]::IsNullOrWhiteSpace($Body) -or $Body.Contains('<!-- factory-loop:') -or
        ($Kind -eq 'issue' -and ($IssueNumber -or [string]::IsNullOrWhiteSpace($Title))) -or
        ($Kind -eq 'comment' -and (-not $IssueNumber -or $Title))) {
        throw 'Supply an owner, body and either a work item title or a comment target.'
    }
    $binding = @{
        providerId = 'azure-boards'; repositoryId = $Repository.ToLowerInvariant(); ownerActorId = $OwnerActorId.ToString()
    }
    if (-not (Test-FactoryLoopPersonalIds $binding @('repositoryId'))) { throw 'Unsupported factory repository identity.' }
    $keyParts = @('azure-boards', $binding.repositoryId, $OperationId)
    if (-not $Repository.StartsWith("$BoardsProject/", [StringComparison]::OrdinalIgnoreCase)) {
        $binding.boardsProject = $BoardsProject.ToLowerInvariant()
        $keyParts += $binding.boardsProject
    }
    $scopeId = Get-FactoryLoopPersonalScopeId $root $binding
    $key = Get-FactoryLoopPersonalKey $keyParts
    $marker = "<!-- factory-loop:$key -->"
    $tag = "skalary-$key"
    if ($Kind -eq 'comment') {
        $text = "$(Format-FactoryLoopPersonalReplyBody $Body)`n`n$marker"
        $request = @{ text = $text }
    } else {
        $text = '<pre>' + [Net.WebUtility]::HtmlEncode($Body) + '</pre>'
        $request = @{ title = $Title; description = $text; type = $WorkItemType; tag = $tag }
    }
    if (-not $Publish) {
        return [pscustomobject]@{ status = 'preview'; operationId = $OperationId; kind = $Kind
            repository = $Repository; boardsProject = $BoardsProject; issueNumber = $IssueNumber; request = $request }
    }
    $requestId = Get-FactoryLoopPersonalKey @($Kind, [string]$IssueNumber, $WorkItemType, $Title, $text)
    $path = Resolve-FactoryLoopConsumerPath $root '.factory-loop/boards-issues.json'
    $lockPath = Resolve-FactoryLoopConsumerPath $root '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $state = Read-FactoryLoopIssueState $root $scopeId -Boards
        if (-not $state) { $state = @{ schemaVersion = 1; scopeId = $scopeId; operations = @{} } }
        $entry = $state.operations[$key]
        if ($entry -and ($entry.requestId -cne $requestId -or $entry.kind -cne $Kind)) {
            throw 'The publication operation already exists with different content or target.'
        }
        $connection = Invoke-AzureBoardsRequest "$($scope.Organization)/_apis/connectionData"
        $actor = [guid]$connection.authenticatedUser.id
        if ($actor -eq [guid]::Empty) { throw 'Azure Boards publisher not identified.' }
        $actorKey = Get-FactoryLoopPersonalKey @($actor.ToString())
        if ($entry -and $entry.actorId -cne $actorKey) { throw 'The authenticated publisher changed.' }
        if ($Kind -eq 'issue') {
            $found = @(Find-AzureBoardsItems $scope -Tag $tag)
        } else {
            $null = Get-AzureBoardsItem $scope $IssueNumber
            $found = @(Get-FactoryLoopBoardsComments $scope $IssueNumber | Where-Object { ([string]$_.text).Contains($marker) })
        }
        if ($found.Count -gt 1) { throw 'Multiple Azure Boards objects match this operation.' }
        if ($found.Count) { $item = $found[0] }
        elseif ($entry) { throw 'Publication outcome is inconclusive. No repeat write performed.' }
        else {
            $state.operations[$key] = @{ kind = $Kind; requestId = $requestId; actorId = $actorKey; receipt = $null }
            Write-FactoryLoopPersonalState $path $state
            if ($Kind -eq 'issue') {
                $item = New-AzureBoardsItem $scope $WorkItemType $Title $text $tag
            } else {
                $item = Invoke-AzureBoardsRequest "$($scope.ProjectUri)/_apis/wit/workItems/$IssueNumber/comments?format=markdown&api-version=7.1-preview.4" POST $request
            }
        }
        if ($Kind -eq 'issue') {
            $IssueNumber = [int]$item.id
            $objectId = [string]$item.id
            $verified = $item.fields['System.CreatedBy'].id -eq $actor.ToString() -and
                $item.fields['System.Title'] -ceq $Title -and $item.fields['System.Description'] -ceq $text -and
                ($item.fields['System.Tags'] -split '\s*;\s*') -ccontains $tag -and
                $item.fields['System.WorkItemType'] -ceq $WorkItemType
        } else {
            $objectId = Get-FactoryLoopBoardsCommentId $item $IssueNumber
            $verified = $item.createdBy.id -eq $actor.ToString() -and $item.text -ceq $text
        }
        if (-not $verified -or $objectId -notmatch '^[1-9][0-9]*$') { throw 'Azure Boards publication could not be verified.' }
        $objectKey = Get-FactoryLoopPersonalKey @($objectId)
        if ($entry -and $entry.receipt -and $entry.receipt.objectId -cne $objectKey) { throw 'Published object identity changed.' }
        $state.operations[$key] = @{ kind = $Kind; requestId = $requestId; actorId = $actorKey; receipt = @{ objectId = $objectKey } }
        Write-FactoryLoopPersonalState $path $state
        [pscustomobject]@{
            status = 'published'; operationId = $OperationId
            receipt = @{ objectId = $objectId; issueNumber = $IssueNumber; url = "$($scope.ProjectUri)/_workitems/edit/$IssueNumber" }
            publisherProvenance = @{ kind = 'automation'; recordId = $key }
        }
    } finally { $lock.Dispose() }
}
