#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'WorkHierarchy.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'AzureBoards.psm1')

# Keep the surrounding rich text opaque. Only the marker-delimited text is ours.
function ConvertFrom-BoardsHierarchyItem {
    param($Scope, $Item)
    $html = [string]$Item.fields['System.Description']
    $body = [regex]::Replace($html, '(?s)&lt;!-- skalary:work-hierarchy:.*?:end --&gt;', {
        param($region)
        [Net.WebUtility]::HtmlDecode($region.Value).Replace("`r`n", "`n")
    })
    [pscustomobject]@{
        kind = 'issue'; providerId = [string]$Item.id; number = [int]$Item.id
        title = $Item.fields['System.Title']; body = $body; revision = [int]$Item.rev
        state = $Item.fields['System.State']; url = "$($Scope.ProjectUri)/_workitems/edit/$($Item.id)"
    }
}

function Invoke-AzureBoardsHierarchyRead {
    param($Request)
    $scope = Get-AzureBoardsScope $Request.repository
    if ($Request.kind -eq 'managed-issues') {
        $marker = "<!-- skalary:work-hierarchy:$($Request.itemKind):$($Request.localId):start -->"
        foreach ($item in (Find-AzureBoardsItems $scope)) {
            if ([Net.WebUtility]::HtmlDecode([string]$item.fields['System.Description']).Contains($marker)) {
                ConvertFrom-BoardsHierarchyItem $scope $item
            }
        }
        return
    }
    $item = Get-AzureBoardsItem $scope $Request.number
    $relation = switch ($Request.kind) {
        'issue' { return ConvertFrom-BoardsHierarchyItem $scope $item }
        'sub-issues' { 'System.LinkTypes.Hierarchy-Forward' }
        'blocked-by' { 'System.LinkTypes.Dependency-Reverse' }
        default { throw 'Unsupported Azure Boards hierarchy read.' }
    }
    foreach ($link in $item['relations']) {
        if ($link.rel -ne $relation) { continue }
        if ($link.url -notmatch '/workitems/([1-9][0-9]*)$') { throw 'Invalid Azure Boards relation.' }
        [pscustomobject]@{ providerId = $Matches[1] }
    }
}

function Invoke-AzureBoardsHierarchyWrite {
    param($Operation)
    $scope = Get-AzureBoardsScope $Operation.repository
    $patch = @()
    switch ($Operation.kind) {
        'create-issue' {
            $html = '<pre>' + [Net.WebUtility]::HtmlEncode($Operation.body) + '</pre>'
            $item = New-AzureBoardsItem $scope $Operation.workItemType $Operation.title $html
            return ConvertFrom-BoardsHierarchyItem $scope $item
        }
        'update-issue' {
            $number = [int]$Operation.number
            $revision = [int]$Operation.revision
            $html = [regex]::Replace($Operation.body, '(?s)<!-- skalary:work-hierarchy:.*?:end -->', {
                param($region)
                [Net.WebUtility]::HtmlEncode($region.Value)
            })
            $patch += @{ op = 'add'; path = '/fields/System.Title'; value = $Operation.title }
            $patch += @{ op = 'add'; path = '/fields/System.Description'; value = $html }
        }
        'link-child' {
            $number = [int]$Operation.parentNumber
            $target = [int]$Operation.childProviderId
            $relation = 'System.LinkTypes.Hierarchy-Forward'
        }
        'link-blocked-by' {
            $number = [int]$Operation.blockedNumber
            $target = [int]$Operation.blockingProviderId
            $relation = 'System.LinkTypes.Dependency-Reverse'
        }
        default { throw 'Unsupported Azure Boards hierarchy write.' }
    }
    if ($Operation.kind -like 'link-*') {
        $revision = (Get-AzureBoardsItem $scope $number).rev
        $null = Get-AzureBoardsItem $scope $target
        $patch += @{ op = 'add'; path = '/relations/-'; value = @{
            rel = $relation; url = "$($scope.Organization)/_apis/wit/workItems/$target"
        } }
    }
    if ($revision -lt 1 -or $number -lt 1) { throw 'Missing Azure Boards update precondition.' }
    $patch = @(@{ op = 'test'; path = '/rev'; value = $revision }) + $patch
    $item = Invoke-AzureBoardsRequest "$($scope.ProjectUri)/_apis/wit/workitems/${number}?api-version=7.1" PATCH $patch
    Assert-AzureBoardsItem $scope $item $number
    ConvertFrom-BoardsHierarchyItem $scope $item
}

function New-AzureBoardsWorkHierarchyProvider {
    param(
        [ValidatePattern('^[A-Za-z][A-Za-z0-9 -]{0,99}$')][string]$EpicType = 'Epic',
        [ValidatePattern('^[A-Za-z][A-Za-z0-9 -]{0,99}$')][string]$PlanType = 'Product Backlog Item'
    )
    $provider = New-WorkHierarchyProvider -Name azure-boards -Read {
        param($request)
        Invoke-AzureBoardsHierarchyRead $request
    } -Write {
        param($operation)
        Invoke-AzureBoardsHierarchyWrite $operation
    }
    $provider | Add-Member -NotePropertyName workItemTypes -NotePropertyValue @{ epic = $EpicType; plan = $PlanType }
    $provider
}

Export-ModuleMember -Function New-AzureBoardsWorkHierarchyProvider
