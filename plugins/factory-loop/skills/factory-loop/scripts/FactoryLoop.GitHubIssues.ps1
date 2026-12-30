#requires -Version 7.0

function Invoke-FactoryLoopGitHubApi {
    param([string]$Hostname, [string]$Endpoint, [string]$InputPath, [switch]$Paginate)

    $arguments = @('api', '--hostname', $Hostname, $Endpoint)
    if ($Paginate) { $arguments += @('--paginate', '--slurp') }
    if ($InputPath) { $arguments += @('--method', 'POST', '--input', $InputPath) }
    $PSNativeCommandUseErrorActionPreference = $false
    $output = @(& gh @arguments)
    if ($LASTEXITCODE -ne 0) {
        throw "GitHub request failed for $Endpoint (exit $LASTEXITCODE). Reconcile any pending publication before retrying."
    }
    $result = ($output -join "`n") | ConvertFrom-Json -AsHashtable -Depth 30 -NoEnumerate
    return ,$result
}

function Read-FactoryLoopIssueState {
    param([string]$RepoRoot, [string]$ScopeId, [switch]$Boards)

    $file = if ($Boards) { '.factory-loop/boards-issues.json' } else { '.factory-loop/github-issues.json' }
    $path = Resolve-FactoryLoopConsumerPath $RepoRoot $file
    if (-not (Test-Path -LiteralPath $path)) { return }
    $state = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable -Depth 8
    if ($state -isnot [System.Collections.IDictionary] -or $state['schemaVersion'] -ne 1 -or
        $state['scopeId'] -cne $ScopeId -or $state['operations'] -isnot [System.Collections.IDictionary]) {
        throw 'Issue publication state is invalid or belongs to another consumer or owner scope.'
    }
    return $state
}

function Get-FactoryLoopIssueOrigin {
    param([string]$RepoRoot, [string]$ScopeId, [string]$IssueId, [switch]$Boards)

    $state = Read-FactoryLoopIssueState $RepoRoot $ScopeId -Boards:$Boards
    if ($Boards) { $IssueId = Get-FactoryLoopPersonalKey @($IssueId) }
    $origin = 'unknown-to-factory'
    if ($state) {
        foreach ($entry in $state.operations.Values) {
            if ($entry.kind -cne 'issue') { continue }
            if ($null -eq $entry.receipt) { return 'unresolved' }
            if ($entry.receipt.objectId -ceq $IssueId) { $origin = 'automation' }
        }
    }
    return $origin
}

function Publish-FactoryLoopGitHubIssue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_][A-Za-z0-9._-]*\z')]
        [string]$Repository,
        [Parameter(Mandatory)][ValidatePattern('\A[1-9][0-9]*\z')][string]$OwnerActorId,
        [ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9.-]*\z')][string]$Hostname = 'github.com',
        [Parameter(Mandatory)][ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9._:/+=-]{0,199}\z')][string]$OperationId,
        [Parameter(Mandatory)][ValidateSet('issue', 'comment')][string]$Kind,
        [string]$Title,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Body,
        [ValidateRange(1, [int]::MaxValue)][int]$IssueNumber,
        [switch]$Publish
    )

    if ([string]::IsNullOrWhiteSpace($Body) -or $Body.Contains('<!-- factory-loop:')) {
        throw 'Supply nonempty issue content without a factory-loop operation marker.'
    }
    if (($Kind -ceq 'issue' -and ([string]::IsNullOrWhiteSpace($Title) -or $IssueNumber)) -or
        ($Kind -ceq 'comment' -and (-not $IssueNumber -or $Title))) {
        throw 'Issue creation requires Title and no IssueNumber; a comment requires IssueNumber and no Title.'
    }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $Hostname = $Hostname.ToLowerInvariant()
    $scope = @{
        providerId = if ($Hostname -ceq 'github.com') { 'github' } else { "github:$Hostname" }
        repositoryId = $Repository; ownerActorId = $OwnerActorId
    }
    $scopeId = Get-FactoryLoopPersonalScopeId $root $scope
    $statePath = Resolve-FactoryLoopConsumerPath $root '.factory-loop/github-issues.json'
    $key = Get-FactoryLoopPersonalKey @($Hostname, $Repository.ToLowerInvariant(), $OperationId)
    $marker = "<!-- factory-loop:$key -->"
    $text = if ($Kind -ceq 'comment') { Format-FactoryLoopPersonalReplyBody $Body } else { $Body }
    $text = "$text`n`n$marker"
    $requestId = Get-FactoryLoopPersonalKey @($Kind, [string]$IssueNumber, $Title, $text)
    $request = [ordered]@{ body = $text }
    if ($Kind -ceq 'issue') { $request.title = $Title }
    if (-not $Publish) {
        return [pscustomobject]@{
            status = 'preview'; operationId = $OperationId; hostname = $Hostname
            repository = $Repository; kind = $Kind; issueNumber = $IssueNumber; request = $request
        }
    }

    $lockPath = Resolve-FactoryLoopConsumerPath $root '.factory-loop/loop.lock'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $lockPath))
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $state = Read-FactoryLoopIssueState $root $scopeId
        if (-not $state) {
            $state = [ordered]@{ schemaVersion = 1; scopeId = $scopeId; operations = [ordered]@{} }
        }
        $entry = $state.operations[$key]
        if ($entry -and ($entry.requestId -cne $requestId -or $entry.kind -cne $Kind)) {
            throw 'The publication operation already exists with different content or target. Restore the original request.'
        }
        $actor = Invoke-FactoryLoopGitHubApi $Hostname 'user'
        if ($actor -isnot [System.Collections.IDictionary] -or
            [string]$actor['id'] -cnotmatch '\A[1-9][0-9]*\z') {
            throw 'GitHub did not identify the authenticated publisher.'
        }
        $actorId = [string]$actor.id
        if ($entry -and $entry.actorId -cne $actorId) {
            throw 'The authenticated GitHub publisher changed. Reconcile under the original account.'
        }
        $endpoint = "repos/$($Repository.ToLowerInvariant())/issues"
        $readEndpoint = "${endpoint}?state=all&per_page=100"
        if ($Kind -ceq 'comment') {
            $issue = Invoke-FactoryLoopGitHubApi $Hostname "$endpoint/$IssueNumber"
            if ($issue.Contains('pull_request') -or $issue['number'] -ne $IssueNumber) {
                throw 'Lifecycle comments must target the selected issue, not a pull request.'
            }
            $endpoint = "$endpoint/$IssueNumber/comments"
            $readEndpoint = "${endpoint}?per_page=100"
        }
        $pages = Invoke-FactoryLoopGitHubApi $Hostname $readEndpoint -Paginate
        if ($pages -isnot [array]) { throw 'GitHub issue reconciliation did not return page arrays.' }
        $matches = @(foreach ($page in $pages) {
            if ($page -isnot [array]) { throw 'GitHub issue reconciliation returned an incomplete page.' }
            foreach ($item in $page) {
                if ($item -isnot [System.Collections.IDictionary]) {
                    throw 'GitHub issue reconciliation did not return complete page arrays.'
                }
                if ([string]$item['body'] -and $item['body'].Contains($marker)) { $item }
            }
        })
        if ($matches.Count -gt 1) { throw 'Multiple GitHub objects match this publication operation. No write performed.' }
        if ($matches.Count -eq 1) {
            $published = $matches[0]
        }
        elseif ($entry) {
            throw 'The prior publication has no recoverable GitHub object. Outcome is inconclusive; no repeat write performed.'
        }
        else {
            $entry = [ordered]@{ kind = $Kind; requestId = $requestId; actorId = $actorId; receipt = $null }
            $state.operations[$key] = $entry
            Write-FactoryLoopPersonalState $statePath $state
            $inputPath = Resolve-FactoryLoopConsumerPath $root ".factory-loop/github-$key.json"
            try {
                [IO.File]::WriteAllText($inputPath, (ConvertTo-Json $request -Compress), [Text.UTF8Encoding]::new($false))
                $published = Invoke-FactoryLoopGitHubApi $Hostname $endpoint -InputPath $inputPath
            }
            finally {
                if (Test-Path -LiteralPath $inputPath) { Remove-Item -LiteralPath $inputPath -Force }
            }
        }
        if ($published -isnot [System.Collections.IDictionary] -or
            [string]$published['id'] -cnotmatch '\A[1-9][0-9]*\z' -or
            $published['body'] -cne $text -or [string]$published['user']['id'] -cne $actorId -or
            ($Kind -ceq 'issue' -and ($published.Contains('pull_request') -or
                $published['title'] -cne $Title -or [string]$published['number'] -cnotmatch '\A[1-9][0-9]*\z'))) {
            throw 'GitHub publication identity or content could not be verified. No repeat write is allowed.'
        }
        $expectedUrl = "https://$Hostname/$Repository/issues/" + $(if ($Kind -ceq 'comment') {
                "$IssueNumber#issuecomment-$($published.id)"
            } else { [string]$published.number })
        if (-not [string]::Equals($published['html_url'], $expectedUrl, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'GitHub publication URL does not identify the returned issue or comment.'
        }
        if ($entry -and $entry.receipt -and $entry.receipt.objectId -cne [string]$published.id) {
            throw 'The published GitHub object identity changed. No replacement is adopted.'
        }
        if (-not $entry) {
            $entry = [ordered]@{ kind = $Kind; requestId = $requestId; actorId = $actorId; receipt = $null }
            $state.operations[$key] = $entry
        }
        $entry.receipt = [ordered]@{
            objectId = [string]$published.id; url = $published.html_url
            issueNumber = if ($Kind -ceq 'issue') { [int]$published.number } else { $IssueNumber }
        }
        Write-FactoryLoopPersonalState $statePath $state
        return [pscustomobject]@{
            status = 'published'; operationId = $OperationId; receipt = $entry.receipt
            publisherProvenance = @{ kind = 'automation'; recordId = $key }
        }
    }
    finally { $lock.Dispose() }
}
