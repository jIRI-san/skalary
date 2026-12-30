function Get-PprcOriginUrl {
    try {
        Invoke-PprcNativeCommand -Command git -Arguments @('remote', 'get-url', 'origin') -FailureMessage 'Cannot read origin.'
    }
    catch {
        throw 'Cannot read the origin remote.'
    }
}

function ConvertFrom-PprcAzureRemote {
    param([string]$Url)

    $segment = '(?:[A-Za-z0-9_.-]|%20)+'
    if ($Url -match "^https://(?:[A-Za-z0-9_.-]+@)?dev\.azure\.com/(?<org>[A-Za-z0-9-]+)/(?<project>$segment)/_git/(?<repo>$segment)/?$" -or
        $Url -match "^https://(?<org>[A-Za-z0-9-]+)\.visualstudio\.com/(?<project>$segment)/_git/(?<repo>$segment)/?$" -or
        $Url -match "^(?:git@ssh\.dev\.azure\.com:v3/|ssh://git@ssh\.dev\.azure\.com/v3/)(?<org>[A-Za-z0-9-]+)/(?<project>$segment)/(?<repo>$segment)$") {
        $organization = $Matches.org
        $project = [uri]::UnescapeDataString($Matches.project)
        $repository = [uri]::UnescapeDataString($Matches.repo)
        if ($project -notin '.', '..' -and $repository -notin '.', '..' -and
            -not [string]::IsNullOrWhiteSpace($project) -and -not [string]::IsNullOrWhiteSpace($repository)) {
            return [pscustomobject]@{
                Identity = "$organization/$project/$repository"
                Organization = "https://dev.azure.com/$organization"
                Project = $project
                Name = $repository
                ProjectUri = "https://dev.azure.com/$organization/$([uri]::EscapeDataString($project))"
            }
        }
    }
    if ($Url -match '^(?:(?:https?|ssh)://(?:[^/@]+@)?|git@)(?:[A-Za-z0-9.-]+\.)?(?:dev\.azure\.com|visualstudio\.com)(?:[:/]|$)') {
        throw 'Unsupported Azure Repos origin format.'
    }
}

function Test-PprcAzureTarget {
    param([psobject]$TargetPr)
    return ($TargetPr.PSObject.Properties['Provider'])?.Value -ceq 'azure-repos'
}

function Get-PprcAzureToken {
    try {
        $token = Invoke-PprcNativeCommand -Command az -Arguments @(
            'account', 'get-access-token', '--resource', '499b84ac-1321-427f-aa17-267ca6975798',
            '--query', 'accessToken', '--output', 'tsv', '--only-show-errors'
        ) -FailureMessage 'Cannot acquire an Azure DevOps access token.'
    }
    catch {
        throw 'Cannot acquire an Azure DevOps access token. Sign in with az login for the target tenant.'
    }
    if ($token -cnotmatch '^[A-Za-z0-9._~-]+$') {
        throw 'Azure CLI did not return a usable Azure DevOps access token.'
    }
    return $token
}

function Invoke-PprcAzureRequest {
    param([uri]$Uri, [string]$Token, [string]$Method = 'GET', [hashtable]$Body)

    if ($Uri.Scheme -cne 'https' -or $Uri.Host -cne 'dev.azure.com' -or
        -not $Uri.IsDefaultPort -or $Uri.UserInfo) {
        throw 'Refusing to send Azure DevOps credentials to an unexpected endpoint.'
    }
    $parameters = @{
        Uri = $Uri
        Method = $Method
        Authentication = 'Bearer'
        Token = ConvertTo-SecureString -String $Token -AsPlainText -Force
        Headers = @{ Accept = 'application/json' }
        MaximumRedirection = 0
        TimeoutSec = 30
        SkipHttpErrorCheck = $true
        Verbose = $false
        Debug = $false
    }
    if ($null -ne $Body) {
        $parameters.ContentType = 'application/json; charset=utf-8'
        $parameters.Body = ConvertTo-Json -InputObject $Body -Compress
    }
    try {
        $response = Invoke-WebRequest @parameters
    }
    catch {
        throw "Azure DevOps $Method request failed. Refresh provider state before retrying."
    }
    if ($response.StatusCode -notin 200, 201) {
        throw "Azure DevOps $Method request failed (HTTP $($response.StatusCode)). Refresh provider state before retrying."
    }
    if ($response.Headers.ContainsKey('x-ms-continuationtoken')) {
        throw 'Azure DevOps returned an incomplete result. No publication can proceed.'
    }
    try {
        return ConvertFrom-Json -InputObject $response.Content -AsHashtable
    }
    catch {
        throw "Azure DevOps $Method returned invalid JSON. Refresh provider state before retrying."
    }
}

function Resolve-PprcAzureTarget {
    param([psobject]$Repository, [string]$Branch)

    $token = Get-PprcAzureToken
    $repo = [uri]::EscapeDataString($Repository.Name)
    $base = "$($Repository.ProjectUri)/_apis/git/repositories"
    $sourceRef = "refs/heads/$Branch"
    $encodedRef = [uri]::EscapeDataString($sourceRef)
    $found = Invoke-PprcAzureRequest -Uri "$base/$repo/pullrequests?searchCriteria.status=active&searchCriteria.sourceRefName=$encodedRef&`$top=2&api-version=7.1" -Token $token
    if ($found['value'] -isnot [array] -or $found['value'].Count -ne 1 -or $null -eq $found['value'][0]) {
        throw 'Azure Repos requires exactly one active pull request for the current branch.'
    }
    $pr = $found['value'][0]
    $repoId = [guid]::Empty
    $projectId = [guid]::Empty
    if ($pr['status'] -cne 'active' -or $pr['sourceRefName'] -cne $sourceRef -or
        [string]$pr['targetRefName'] -cnotmatch '^refs/heads/.+$' -or
        [string]$pr['pullRequestId'] -cnotmatch '^[1-9][0-9]*$' -or
        $null -eq $pr['repository'] -or $null -eq $pr['repository']['project'] -or
        $pr['repository']['name'] -ine $Repository.Name -or
        $pr['repository']['project']['name'] -ine $Repository.Project -or
        -not [guid]::TryParse([string]$pr['repository']['id'], [ref]$repoId) -or $repoId -eq [guid]::Empty -or
        -not [guid]::TryParse([string]$pr['repository']['project']['id'], [ref]$projectId) -or $projectId -eq [guid]::Empty) {
        throw 'Azure Repos returned incomplete or mismatched pull request metadata.'
    }
    if ($null -ne $pr['forkSource']) {
        throw 'Cross-repository Azure Repos pull requests are not supported by this workflow.'
    }

    $filter = [uri]::EscapeDataString("heads/$Branch")
    $gitBase = "$($Repository.Organization)/$projectId/_apis/git/repositories/$repoId"
    $refs = Invoke-PprcAzureRequest -Uri "$gitBase/refs?filter=$filter&api-version=7.1" -Token $token
    $tip = @($refs['value'] | Where-Object { $null -ne $_ -and $_['name'] -ceq $sourceRef })
    if ($tip.Count -ne 1 -or $tip[0]['objectId'] -cnotmatch '^[0-9a-f]{40}$') {
        throw 'Azure Repos did not return one verified head for the pull request branch.'
    }

    $number = [int]$pr['pullRequestId']
    [pscustomobject]@{
        PSTypeName = 'Pprc.TargetPr'
        Provider = 'azure-repos'
        AzureRepositoryId = $repoId
        AzureProjectId = $projectId
        Number = $number
        Url = "$($Repository.ProjectUri)/_git/$repo/pullrequest/$number"
        BaseFullName = $Repository.Identity
        BaseRefName = ([string]$pr['targetRefName']).Substring('refs/heads/'.Length)
        HeadFullName = $Repository.Identity
        HeadRefName = $Branch
        HeadSha = [string]$tip[0]['objectId']
        IsCrossRepository = $false
        CurrentBranch = $Branch
    }
}

function Get-PprcAzureThreadUri {
    param([psobject]$TargetPr)

    $organization = ([string]$TargetPr.BaseFullName).Split('/')[0]
    if ($organization -cnotmatch '^[A-Za-z0-9-]+$' -or $TargetPr.AzureProjectId -isnot [guid] -or
        $TargetPr.AzureRepositoryId -isnot [guid] -or [string]$TargetPr.Number -cnotmatch '^[1-9][0-9]*$') {
        throw 'Invalid Azure Repos pull request target.'
    }
    "https://dev.azure.com/$organization/$($TargetPr.AzureProjectId)/_apis/git/repositories/$($TargetPr.AzureRepositoryId)/pullRequests/$($TargetPr.Number)/threads"
}

function Get-PprcAzureReviewThreads {
    param([psobject]$TargetPr)

    $uri = Get-PprcAzureThreadUri $TargetPr
    $response = Invoke-PprcAzureRequest -Uri "${uri}?api-version=7.1" -Token (Get-PprcAzureToken)
    $result = [ordered]@{}
    if ($response['value'] -isnot [array]) { throw 'Azure Repos did not return a thread list.' }
    foreach ($thread in $response['value']) {
        if ($thread['isDeleted'] -or $thread['status'] -in 'fixed', 'wontFix', 'closed', 'byDesign') { continue }
        # System-generated threads have no actionable status.
        if ($thread['status'] -notin 'active', 'pending') { continue }
        $root = @($thread['comments'] | Where-Object { $_['parentCommentId'] -eq 0 -and $_['commentType'] -eq 'text' })
        if ($root.Count -eq 0) { continue }
        $key = [string]$thread['id']
        if ($root.Count -ne 1 -or $key -cnotmatch '^[1-9][0-9]*$' -or $result.Contains($key)) {
            throw 'Azure Repos returned ambiguous review thread metadata.'
        }
        if ($root[0]['isDeleted']) { continue }
        $context = $thread['threadContext']
        $item = [pscustomobject]@{
            rootId = $key
            kind = if ($null -ne $context) { 'inline' } else { 'summary' }
            path = if ($null -ne $context) { $context['filePath'] }
            line = if ($null -ne $context -and $null -ne $context['rightFileStart']) { $context['rightFileStart']['line'] }
            author = if ($null -ne $root[0]['author']) { $root[0]['author']['displayName'] }
            body = [string]$root[0]['content']
            threadResolved = $false
            AzureRootCommentId = $root[0]['id']
        }
        $state = [ordered]@{
            repository = $TargetPr.AzureRepositoryId
            status = $thread['status']
            comments = @($thread['comments'] | Sort-Object { [int]$_['id'] } | ForEach-Object {
                [ordered]@{
                    id = $_['id']
                    parent = $_['parentCommentId']
                    type = $_['commentType']
                    body = $_['content']
                    edited = $_['lastContentUpdatedDate']
                    deleted = $_['isDeleted']
                    author = if ($null -ne $_['author']) { $_['author']['id'] }
                }
            })
        }
        $item | Add-Member -NotePropertyName revision -NotePropertyValue (Get-PprcReviewRevision $TargetPr $item $state)
        $result[$key] = $item
    }
    return $result
}

function Get-PprcAzurePushRemote {
    param([psobject]$TargetPr)

    try {
        $pushUrls = Invoke-PprcNativeCommand -Command git -Arguments @('remote', 'get-url', '--push', '--all', 'origin') -FailureMessage 'Cannot read origin push URLs.'
        $resolved = @($pushUrls -split '\r?\n' | ForEach-Object { ConvertFrom-PprcAzureRemote $_ })
        $fetch = ConvertFrom-PprcAzureRemote (Get-PprcOriginUrl)
    }
    catch {
        throw 'Cannot verify the Azure Repos push target.'
    }
    if (($pushUrls -split '\r?\n').Count -ne 1 -or $resolved.Count -ne 1 -or
        $null -eq $fetch -or $fetch.Identity -ine $TargetPr.BaseFullName -or
        $resolved[0].Identity -ine $TargetPr.BaseFullName) {
        throw 'Azure Repos pull request repository does not match the single origin push target.'
    }
    return 'origin'
}

function Add-PprcAzureReply {
    param([psobject]$TargetPr, [psobject]$Thread, [string]$Body)

    $key = [string]$Thread.rootId
    $rootId = [int]$Thread.AzureRootCommentId
    if ($key -cnotmatch '^[1-9][0-9]*$' -or $rootId -lt 1) {
        throw 'Invalid Azure Repos review thread identity.'
    }
    $threadUri = "$(Get-PprcAzureThreadUri $TargetPr)/$key"
    $token = Get-PprcAzureToken
    $organization = ([uri]$threadUri).Segments[1].TrimEnd('/')
    $connection = Invoke-PprcAzureRequest -Uri "https://dev.azure.com/$organization/_apis/connectionData" -Token $token
    $userId = [guid]::Empty
    if ($null -eq $connection['authenticatedUser'] -or
        -not [guid]::TryParse([string]$connection['authenticatedUser']['id'], [ref]$userId) -or $userId -eq [guid]::Empty) {
        throw 'Cannot verify the authenticated Azure DevOps identity for reply deduplication.'
    }
    $live = Invoke-PprcAzureRequest -Uri "${threadUri}?api-version=7.1" -Token $token
    if ([string]$live['id'] -cne $key -or $live['isDeleted'] -or $live['status'] -notin 'active', 'pending' -or
        $live['comments'] -isnot [array] -or
        @($live['comments'] | Where-Object { $_['id'] -eq $rootId -and $_['parentCommentId'] -eq 0 -and -not $_['isDeleted'] }).Count -ne 1) {
        throw 'The Azure Repos review thread changed. Refresh the review snapshot before publishing.'
    }
    $marker = Get-PprcThreadMarker -ThreadKey $key
    $match = $live['comments'] | Where-Object {
        -not $_['isDeleted'] -and $_['parentCommentId'] -eq $rootId -and $null -ne $_['author'] -and
        $_['author']['id'] -ieq [string]$userId -and (Test-PprcMarkerMatch -Body $_['content'] -Marker $marker)
    } | Select-Object -First 1
    $posted = $null -eq $match
    if ($posted) {
        $match = Invoke-PprcAzureRequest -Uri "$threadUri/comments?api-version=7.1" -Token $token -Method POST -Body @{
            commentType = 'text'
            parentCommentId = $rootId
            content = Add-PprcMarker -Body $Body -Marker $marker
        }
    }
    if ([string]$match['id'] -cnotmatch '^[1-9][0-9]*$' -or $match['parentCommentId'] -ne $rootId -or
        $null -eq $match['author'] -or $match['author']['id'] -ine [string]$userId -or
        ($posted -and $match['content'] -cne (Add-PprcMarker -Body $Body -Marker $marker))) {
        throw 'Azure Repos did not confirm the reply identity. Refresh provider state before retrying.'
    }
    [pscustomobject]@{
        ThreadKey = $key
        Kind = [string]$Thread.kind
        Posted = $posted
        AlreadyHandled = -not $posted
        CommentId = [long]$match['id']
        Marker = $marker
    }
}
