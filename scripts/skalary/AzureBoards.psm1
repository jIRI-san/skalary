#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-AzureBoardsScope {
    param([Parameter(Mandatory)][string]$Repository, [string]$BoardsProject)

    $part = '[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*'
    if ($Repository -cnotmatch "\A(?<org>[A-Za-z0-9-]+)/(?<project>$part)/(?<repo>$part)\z") {
        throw 'Azure Repos requires organization/project/repository with spaces encoded as %20.'
    }
    if ($PSBoundParameters.ContainsKey('BoardsProject') -and
        $BoardsProject -cnotmatch "\A(?<org>[A-Za-z0-9-]+)/(?<project>$part)\z") {
        throw 'Azure Boards requires organization/project with spaces encoded as %20.'
    }
    $org = "https://dev.azure.com/$($Matches.org)"
    [pscustomobject]@{
        Organization = $org
        Project = [uri]::UnescapeDataString($Matches.project)
        ProjectUri = "$org/$($Matches.project)"
    }
}

function Invoke-AzureBoardsRequest {
    param([uri]$Uri, [ValidateSet('GET','POST','PATCH')][string]$Method = 'GET', $Body)

    if ($Uri.Scheme -cne 'https' -or $Uri.Host -cne 'dev.azure.com' -or
        $Uri.UserInfo -or -not $Uri.IsDefaultPort -or $Uri.Fragment) {
        throw 'Invalid Azure Boards endpoint.'
    }
    try {
        $token = & az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 --query accessToken --output tsv --only-show-errors 2>$null
        if ($LASTEXITCODE -ne 0 -or $token -isnot [string] -or -not $token) { throw 'No token.' }
        $secure = ConvertTo-SecureString $token -AsPlainText -Force
    } catch { throw 'Azure Boards requires Azure CLI sign-in in the target tenant.' }
    $params = @{
        Uri = $Uri; Method = $Method; Authentication = 'Bearer'; Token = $secure
        MaximumRedirection = 0; TimeoutSec = 30; SkipHttpErrorCheck = $true
        Verbose = $false; Debug = $false; ErrorAction = 'Stop'
    }
    if ($null -ne $Body) {
        $params.ContentType = if ($Body -is [array]) { 'application/json-patch+json' } else { 'application/json' }
        $params.Body = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $Body -Depth 12 -Compress))
    }
    try { $response = Invoke-WebRequest @params }
    catch { throw 'Azure Boards request failed. Reconcile before retrying.' }
    if ($response.StatusCode -notin 200,201 -or $response.RawContentLength -gt 8MB) {
        throw "Azure Boards request failed or exceeded its limit (HTTP $($response.StatusCode)). Reconcile before retrying."
    }
    try { $data = $response.Content | ConvertFrom-Json -AsHashtable -Depth 40 -NoEnumerate }
    catch { throw 'Invalid Azure Boards response.' }
    if ($data -isnot [Collections.IDictionary] -or
        ($response.Headers['x-ms-continuationtoken'] -and -not $data['continuationToken'])) {
        throw 'Incomplete Azure Boards response.'
    }
    $data
}

function Assert-AzureBoardsItem {
    param($Scope, $Item, [int]$Number)
    if ($Item -isnot [Collections.IDictionary] -or [string]$Item['id'] -cnotmatch '^[1-9][0-9]*$' -or
        ($Number -and $Item.id -ne $Number) -or [int]$Item['rev'] -lt 1 -or
        $Item['fields'] -isnot [Collections.IDictionary] -or
        $Item.fields['System.TeamProject'] -ine $Scope.Project -or -not $Item.fields['System.Title']) {
        throw 'Azure Boards returned a missing or mismatched work item.'
    }
}

function Get-AzureBoardsItem {
    param($Scope, [ValidateRange(1,2147483647)][int]$Number)
    $item = Invoke-AzureBoardsRequest "$($Scope.ProjectUri)/_apis/wit/workitems/${Number}?`$expand=relations&api-version=7.1"
    Assert-AzureBoardsItem $Scope $item $Number
    $item
}

function Read-AzureBoardsIssue {
    param([Parameter(Mandatory)][string]$Url)

    if ($Url -cnotmatch '\Ahttps://dev\.azure\.com/(?<org>[A-Za-z0-9-]+)/(?<project>[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*)/_workitems/edit/(?<id>[1-9][0-9]*)\z') {
        throw 'Select one canonical Azure Boards work item URL.'
    }
    $scope = [pscustomobject]@{
        ProjectUri = "https://dev.azure.com/$($Matches.org)/$($Matches.project)"
        Project = [uri]::UnescapeDataString($Matches.project)
    }
    $item = Get-AzureBoardsItem $scope ([int]$Matches.id)
    [pscustomobject]@{ Url = $Url; Body = $item.fields['System.Description'] }
}

function Find-AzureBoardsItems {
    param($Scope, [ValidatePattern('^skalary-[a-f0-9]{64}$')][string]$Tag)
    $base = "$($Scope.ProjectUri)/_apis/wit"
    $query = 'SELECT [System.Id] FROM WorkItems WHERE [System.TeamProject] = @project'
    if ($Tag) { $query += " AND [System.Tags] CONTAINS '$Tag'" }
    $result = Invoke-AzureBoardsRequest "$base/wiql?`$top=1001&api-version=7.1" POST @{ query = $query }
    if ($result['workItems'] -isnot [array] -or $result.workItems.Count -gt 1000) {
        throw 'Azure Boards lookup incomplete or over 1000 items. No write allowed.'
    }
    $ids = @($result.workItems | ForEach-Object {
        if ([string]$_['id'] -cnotmatch '^[1-9][0-9]*$') { throw 'Invalid Azure Boards query result.' }
        [int]$_['id']
    })
    for ($i = 0; $i -lt $ids.Count; $i += 200) {
        $batch = $ids[$i..([Math]::Min($i + 199, $ids.Count - 1))]
        $items = Invoke-AzureBoardsRequest "$base/workitemsbatch?api-version=7.1" POST @{
            ids = @($batch); errorPolicy = 'Fail'
            fields = @('System.Id','System.Rev','System.TeamProject','System.Title','System.Description','System.CreatedBy','System.WorkItemType','System.State','System.Tags')
        }
        if ($items['value'] -isnot [array] -or $items.value.Count -ne $batch.Count) { throw 'Incomplete Azure Boards batch.' }
        $seen = @{}
        foreach ($item in $items.value) {
            Assert-AzureBoardsItem $Scope $item
            if ($item.id -notin $batch -or $seen.ContainsKey([int]$item.id)) { throw 'Mismatched Azure Boards batch.' }
            $seen[[int]$item.id] = $true
            $item
        }
    }
}

function New-AzureBoardsItem {
    param($Scope, [string]$Type, [string]$Title, [string]$Description, [string]$Tag)
    if ($Type -notmatch '^[A-Za-z][A-Za-z0-9 -]{0,99}$') { throw 'Invalid Azure Boards work item type.' }
    $patch = @(
        @{ op = 'add'; path = '/fields/System.Title'; value = $Title }
        @{ op = 'add'; path = '/fields/System.Description'; value = $Description }
        if ($Tag) { @{ op = 'add'; path = '/fields/System.Tags'; value = $Tag } }
    )
    $item = Invoke-AzureBoardsRequest "$($Scope.ProjectUri)/_apis/wit/workitems/`$$([uri]::EscapeDataString($Type))?api-version=7.1" POST $patch
    Assert-AzureBoardsItem $Scope $item
    $item
}

Export-ModuleMember -Function Get-AzureBoardsScope, Invoke-AzureBoardsRequest, Assert-AzureBoardsItem,
    Get-AzureBoardsItem, Read-AzureBoardsIssue, Find-AzureBoardsItems, New-AzureBoardsItem
