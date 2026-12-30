#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$modulePath = (Resolve-Path (Join-Path $PSScriptRoot '..' '..' 'plugins' 'process-pr-comments' 'skills' 'process-pr-comments' 'scripts' 'PullRequests.psm1')).Path
$moduleName = (Import-Module $modulePath -Force -PassThru).Name

Describe 'pprc PullRequests module' {
    It 'test:PersonalFactory.InteractiveReview keeps selection, edit approval and exact release approval separate in the skill' {
        $skillPath = Join-Path $PSScriptRoot '..' '..' 'plugins' 'process-pr-comments' 'skills' 'process-pr-comments' 'SKILL.md'
        $skill = Get-Content -LiteralPath $skillPath -Raw
        $skill | Should -Match '(?s)Without explicit selection, stop before classification\..*?Select-PrReviewFeedback .*?For every `\$thread` in `\$selectedThreads\.Values`'
        $skill | Should -Match '(?s)explicit approval of the named fixes before editing.*?After edit approval and before any edits.*?Assert-PrPublicationSnapshot.*?Apply only approved fixes'
        $skill | Should -Match '(?s)Format-PrReplyBody.*?full proposed body.*?No interactive\s+approval, no commit, push or reply\..*?After explicit release approval.*?Assert-PrPublicationSnapshot.*?Commit only the approved groups.*?Invoke-PrPush.*?If commit or push fails or is uncertain, stop before posting.*?Add-PrReply.*?Only reply `Fixed` after\s+the related commits were pushed successfully'
    }

    InModuleScope $moduleName {
        BeforeEach {
            $script:PprcCachedUserToken = $null
            $script:PprcCachedUserLogin = $null
        }

        Context 'Get-GitHubToken' {
            It 'throws actionable error when gh is unauthenticated' {
                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq '--version') {
                        return 'gh 2.0.0'
                    }

                    if ($Arguments[0] -eq 'auth' -and $Arguments[1] -eq 'status') {
                        throw "GitHub CLI is not authenticated for this user. Run 'gh auth login' and retry."
                    }

                    return ''
                }

                { Get-GitHubToken } | Should -Throw -ExpectedMessage "*Run 'gh auth login'*"
            }

            It 'throws when gh returns an empty token' {
                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq '--version') { return 'gh 2.0.0' }
                    if ($Arguments[0] -eq 'auth' -and $Arguments[1] -eq 'status') { return 'ok' }
                    if ($Arguments[0] -eq 'auth' -and $Arguments[1] -eq 'token') { return '   ' }
                    throw "unexpected args: $($Arguments -join ' ')"
                }

                { Get-GitHubToken } | Should -Throw -ExpectedMessage '*empty token*'
            }

            It 'writes only redacted verbose output' {
                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq '--version') { return 'gh 2.0.0' }
                    if ($Arguments[0] -eq 'auth' -and $Arguments[1] -eq 'status') { return 'ok' }
                    if ($Arguments[0] -eq 'auth' -and $Arguments[1] -eq 'token') { return 'super-secret-token' }
                    throw "unexpected args: $($Arguments -join ' ')"
                }

                Mock Write-Verbose {}

                $token = Get-GitHubToken -Verbose
                $token | Should -Be 'super-secret-token'

                Should -Invoke Write-Verbose -Times 1 -Exactly -ParameterFilter {
                    $Message -match '\[REDACTED\]' -and $Message -notmatch 'super-secret-token'
                }
            }
        }

        Context 'Get-RepoSlug parsing' {
            It 'parses SSH URLs and keeps dotted repository names' {
                $slug = Get-RepoSlug -RemoteUrl 'git@github.com:octo-org/my.repo.git'
                $slug.Owner | Should -Be 'octo-org'
                $slug.Repo | Should -Be 'my.repo'
            }

            It 'parses HTTPS URLs' {
                $slug = Get-RepoSlug -RemoteUrl 'https://github.com/octo-org/repo-name'
                $slug.Owner | Should -Be 'octo-org'
                $slug.Repo | Should -Be 'repo-name'
            }
        }

        Context 'Invoke-GitHubRest pagination and rate limits' {
            It 'sends encoded query parameters on the first REST request' {
                Mock Invoke-PprcApiRequest { [pscustomobject]@{ Body = @(); Headers = @{} } }

                Invoke-GitHubRest -Path '/repos/o/r/pulls' -Query @{ state = 'open'; head = 'o:topic/branch' } `
                    -Paginate -Token 't' | Out-Null

                Should -Invoke Invoke-PprcApiRequest -Times 1 -Exactly -ParameterFilter {
                    [string]$Uri -ceq 'https://api.github.com/repos/o/r/pulls?head=o%3Atopic%2Fbranch&state=open'
                }
            }

            It 'follows Link rel=next pages' {
                Mock Invoke-PprcApiRequest {
                    if ([string]$Uri -match 'page=2') {
                        return [pscustomobject]@{
                            Body = @([pscustomobject]@{ id = 2 })
                            Headers = @{}
                        }
                    }

                    return [pscustomobject]@{
                        Body = @([pscustomobject]@{ id = 1 })
                        Headers = @{ Link = '<https://api.github.com/repos/o/r/pulls?page=2>; rel="next"' }
                    }
                }

                $result = Invoke-GitHubRest -Path '/repos/o/r/pulls' -Paginate -Token 't'
                @($result).Count | Should -Be 2
                @($result | ForEach-Object { [int]$_.id }) | Should -Be @(1, 2)
                Should -Invoke Invoke-PprcApiRequest -Times 2 -Exactly
            }

            It 'captures response headers via ResponseHeadersVariable in API wrapper' {
                Mock Invoke-RestMethod {
                    Set-Variable -Name 'responseHeaders' -Value @{ Link = '<https://example.test/next>; rel="next"' } -Scope 1 -ErrorAction SilentlyContinue
                    Set-Variable -Name 'responseHeaders' -Value @{ Link = '<https://example.test/next>; rel="next"' } -Scope 2 -ErrorAction SilentlyContinue
                    return [pscustomobject]@{ ok = $true }
                }

                $response = Invoke-PprcApiRequest -Method 'GET' -Uri 'https://api.github.com/repos/o/r/pulls' -Headers @{ Authorization = 'Bearer t' } -Body $null
                [bool]$response.Body.ok | Should -BeTrue
                Should -Invoke Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    $ResponseHeadersVariable -eq 'responseHeaders'
                }
            }

            It 'aborts on primary rate limit from thrown 403 headers' {
                Mock Invoke-RestMethod {
                    $ex = [System.Exception]::new('forbidden')
                    Add-Member -InputObject $ex -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{
                            StatusCode = 403
                            Headers = @{
                                'X-RateLimit-Remaining' = '0'
                                'X-RateLimit-Reset' = '1718000000'
                            }
                        }) -Force
                    throw $ex
                }

                { Invoke-GitHubRest -Path '/repos/o/r/pulls' -Token 't' } | Should -Throw -ExpectedMessage '*rate limit reached*'
            }

            It 'aborts on secondary rate limit using Retry-After header' {
                Mock Invoke-RestMethod {
                    $ex = [System.Exception]::new('too many requests')
                    Add-Member -InputObject $ex -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{
                            StatusCode = 429
                            Headers = @{
                                'Retry-After' = '120'
                            }
                        }) -Force
                    throw $ex
                }

                { Invoke-GitHubRest -Path '/repos/o/r/pulls' -Token 't' } | Should -Throw -ExpectedMessage '*Retry after*'
            }
        }

        Context 'Invoke-GitHubGraphQL pagination' {
            It 'paginates reviewThreads and drains nested thread comments' {
                $requests = [System.Collections.Generic.List[object]]::new()
                Mock Invoke-PprcApiRequest {
                    $requests.Add($Body)
                    if ($Body.query -match 'query \(\$owner: String!, \$repo: String!, \$number: Int!, \$first: Int!, \$after: String\)') {
                        if ($Body.variables.after) {
                            return [pscustomobject]@{
                                Body = @{
                                    data = @{
                                        repository = @{
                                            pullRequest = @{
                                                reviewThreads = @{
                                                    nodes = @(
                                                        @{
                                                            id = 'T2'
                                                            isResolved = $true
                                                            comments = @{
                                                                nodes = @(@{ databaseId = 201 })
                                                                pageInfo = @{ hasNextPage = $false; endCursor = $null }
                                                            }
                                                        }
                                                    )
                                                    pageInfo = @{ hasNextPage = $false; endCursor = $null }
                                                }
                                            }
                                        }
                                    }
                                }
                                Headers = @{}
                            }
                        }

                        return [pscustomobject]@{
                            Body = [pscustomobject]@{
                                data = @{
                                    repository = @{
                                        pullRequest = @{
                                            reviewThreads = @{
                                                nodes = @(
                                                    @{
                                                        id = 'T1'
                                                        isResolved = $false
                                                        comments = @{
                                                            nodes = @(@{ databaseId = 101 })
                                                            pageInfo = @{ hasNextPage = $true; endCursor = 'c1' }
                                                        }
                                                    }
                                                )
                                                pageInfo = @{ hasNextPage = $true; endCursor = 't2' }
                                            }
                                        }
                                    }
                                }
                            }
                            Headers = @{}
                        }
                    }

                    if ($Body.query -match 'query \(\$threadId: ID!, \$first: Int!, \$after: String\)') {
                        return [pscustomobject]@{
                            Body = @{
                                data = @{
                                    node = @{
                                        comments = @{
                                            nodes = @(@{ databaseId = 102 })
                                            pageInfo = @{ hasNextPage = $false; endCursor = $null }
                                        }
                                    }
                                }
                            }
                            Headers = @{}
                        }
                    }

                    throw "Unexpected query: $($Body.query)"
                }

                $data = Invoke-GitHubGraphQL -Query @'
query ($owner: String!, $repo: String!, $number: Int!, $first: Int!, $after: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      reviewThreads(first: $first, after: $after) {
        nodes {
          id
          isResolved
          comments(first: $first) {
            nodes {
              databaseId
            }
            pageInfo {
              hasNextPage
              endCursor
            }
          }
        }
        pageInfo {
          hasNextPage
          endCursor
        }
      }
    }
  }
}
'@ -Variables @{ owner = 'o'; repo = 'r'; number = 1 } -PaginateReviewThreads -DrainThreadComments -Token 't'

                @($data.reviewThreads).Count | Should -Be 2
                @($data.reviewThreads[0].comments.nodes | ForEach-Object { [int]$_.databaseId }) | Should -Be @(101, 102)
                @($data.reviewThreads[1].comments.nodes | ForEach-Object { [int]$_.databaseId }) | Should -Be @(201)
            }

            It 'reports GraphQL errors even when the response has no data' {
                Mock Invoke-PprcApiRequest {
                    [pscustomobject]@{ Body = [pscustomobject]@{ errors = @([pscustomobject]@{ message = 'Query rejected' }) } }
                }

                { Invoke-GitHubGraphQL -Query 'query { viewer { login } }' -Token 't' } |
                    Should -Throw -ExpectedMessage '*GitHub GraphQL request failed: Query rejected*'
            }
        }

        Context 'Resolve-TargetPr and branch safety' {
            It 'throws detached HEAD error' {
                Mock Get-PprcCurrentBranchName { throw 'detached HEAD; check out the PR branch first' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }
                Mock Invoke-GitHubRest { @() }

                { Resolve-TargetPr -Token 't' } | Should -Throw -ExpectedMessage '*detached HEAD*'
            }

            It 'throws when no PR matches branch' {
                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }
                Mock Invoke-GitHubRest {
                    @(
                        [pscustomobject]@{
                            number = 10
                            head = [pscustomobject]@{
                                ref = 'other'
                                repo = [pscustomobject]@{ full_name = 'o/r' }
                            }
                            base = [pscustomobject]@{ repo = [pscustomobject]@{ full_name = 'o/r' } }
                            html_url = 'https://example/10'
                        }
                    )
                }

                { Resolve-TargetPr -Token 't' } | Should -Throw -ExpectedMessage '*No open pull request*'
            }

            It 'throws when branch has multiple open PRs' {
                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }
                Mock Invoke-GitHubRest {
                    @(
                        [pscustomobject]@{
                            number = 10
                            head = [pscustomobject]@{ ref = 'feature/a'; repo = [pscustomobject]@{ full_name = 'o/r' } }
                            base = [pscustomobject]@{ repo = [pscustomobject]@{ full_name = 'o/r' } }
                            html_url = 'https://example/10'
                        },
                        [pscustomobject]@{
                            number = 11
                            head = [pscustomobject]@{ ref = 'feature/a'; repo = [pscustomobject]@{ full_name = 'o/r' } }
                            base = [pscustomobject]@{ repo = [pscustomobject]@{ full_name = 'o/r' } }
                            html_url = 'https://example/11'
                        }
                    )
                }

                { Resolve-TargetPr -Token 't' } | Should -Throw -ExpectedMessage '*Multiple open pull requests*'
            }

            It 'marks fork PRs as cross repository and handles null head.repo' {
                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }

                Mock Invoke-GitHubRest {
                    @(
                        [pscustomobject]@{
                            number = 10
                            head = [pscustomobject]@{
                                ref = 'feature/a'
                                repo = [pscustomobject]@{ full_name = 'contrib/r' }
                                sha = 'a' * 40
                            }
                            base = [pscustomobject]@{ repo = [pscustomobject]@{ full_name = 'o/r' } }
                            html_url = 'https://example/10'
                        }
                    )
                }
                $target = Resolve-TargetPr -Token 't'
                $target.IsCrossRepository | Should -BeTrue
                $target.HeadSha | Should -Be ('a' * 40)

                Mock Invoke-GitHubRest {
                    @(
                        [pscustomobject]@{
                            number = 10
                            head = [pscustomobject]@{ ref = 'feature/a'; repo = $null }
                            base = [pscustomobject]@{ repo = [pscustomobject]@{ full_name = 'o/r' } }
                            html_url = 'https://example/10'
                        }
                    )
                }
                { Resolve-TargetPr -Token 't' } | Should -Throw -ExpectedMessage '*no head repository metadata*'
            }

            It 'refuses a target without a valid remote head SHA' {
                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }
                Mock Invoke-GitHubRest {
                    [pscustomobject]@{
                        number = 10
                        head = [pscustomobject]@{ ref = 'feature/a'; repo = [pscustomobject]@{ full_name = 'o/r' } }
                    }
                }

                { Resolve-TargetPr -Token 't' } | Should -Throw -ExpectedMessage '*no valid remote head SHA*'
            }

            It 'refuses branch mismatch and passes when branch matches' {
                $targetPr = [pscustomobject]@{
                    Number = 20
                    HeadFullName = 'o/r'
                    BaseFullName = 'o/r'
                    IsCrossRepository = $false
                    HeadRefName = 'feature/a'
                }

                Mock Get-PprcCurrentBranchName { 'feature/b' }
                { Test-BranchSafety -TargetPr $targetPr } | Should -Throw -ExpectedMessage '*does not match PR head*'

                Mock Get-PprcCurrentBranchName { 'feature/a' }
                (Test-BranchSafety -TargetPr $targetPr) | Should -BeTrue
            }

            It 'refuses automated changes when pre-existing dirty worktree entries exist' {
                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq '--no-pager' -and $Arguments[1] -eq 'status' -and $Arguments[2] -eq '--porcelain') {
                        return "M src/file.ps1`n?? tests/new.ps1"
                    }

                    throw "Unexpected native call: $($Arguments -join ' ')"
                }

                { Assert-PprcCleanWorktree } | Should -Throw -ExpectedMessage '*pre-existing uncommitted changes*'

                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq '--no-pager' -and $Arguments[1] -eq 'status' -and $Arguments[2] -eq '--porcelain') {
                        return ''
                    }

                    throw "Unexpected native call: $($Arguments -join ' ')"
                }
                (Assert-PprcCleanWorktree) | Should -BeTrue
            }
        }

        Context 'Get-PrReviewThreads joins unresolved threads by root comment' {
            It 'returns unresolved thread roots and summary comments and handles reply items' {
                $targetPr = [pscustomobject]@{ Number = 3; BaseFullName = 'o/r' }
                Mock Invoke-GitHubGraphQL {
                    [pscustomobject]@{
                        reviewThreads = @(
                            [pscustomobject]@{
                                id = 'thread-a'
                                isResolved = $false
                                comments = [pscustomobject]@{
                                    nodes = @(
                                        [pscustomobject]@{ databaseId = 5000001001L },
                                        [pscustomobject]@{ databaseId = 1002 }
                                    )
                                }
                            },
                            [pscustomobject]@{
                                id = 'thread-b'
                                isResolved = $true
                                comments = [pscustomobject]@{
                                    nodes = @(
                                        [pscustomobject]@{ databaseId = 2001 }
                                    )
                                }
                            }
                        )
                    }
                }

                Mock Invoke-GitHubRest {
                    if ($Path -like '*/comments') {
                        return @(
                            [pscustomobject]@{
                                id = 5000001001L
                                path = 'src/a.ps1'
                                line = 10
                                body = 'root'
                                user = [pscustomobject]@{ login = 'reviewer' }
                            },
                            [pscustomobject]@{
                                id = 1002
                                in_reply_to_id = 5000001001L
                                path = 'src/a.ps1'
                                line = 11
                                body = 'reply'
                                user = [pscustomobject]@{ login = 'reviewer' }
                            },
                            [pscustomobject]@{
                                id = 2001
                                in_reply_to_id = $null
                                path = 'src/b.ps1'
                                line = 2
                                body = 'resolved root'
                                user = [pscustomobject]@{ login = 'reviewer' }
                            }
                        )
                    }

                    return @(
                        [pscustomobject]@{
                            id = 55
                            state = 'COMMENTED'
                            body = 'summary text'
                            user = [pscustomobject]@{ login = 'reviewer' }
                        }
                    )
                }

                $result = Get-PrReviewThreads -TargetPr $targetPr -Token 't'
                $result.Keys | Should -Contain '5000001001'
                $result.Keys | Should -Contain 'summary-55'
                $result.Keys | Should -Not -Contain '2001'
                $result['5000001001'].rootId | Should -Be 5000001001L
                $result['5000001001'].kind | Should -Be 'inline'
                $result['summary-55'].kind | Should -Be 'summary'
            }

            It 'returns clean no-op shape when there are no threads or summaries' {
                $targetPr = [pscustomobject]@{ Number = 4; BaseFullName = 'o/r' }
                Mock Invoke-GitHubGraphQL { [pscustomobject]@{ reviewThreads = @() } }
                Mock Invoke-GitHubRest { @() }

                $result = Get-PrReviewThreads -TargetPr $targetPr -Token 't'
                $result.Keys.Count | Should -Be 0
            }

            It 'throws when unresolved thread has no root comment candidate' {
                $targetPr = [pscustomobject]@{ Number = 4; BaseFullName = 'o/r' }
                Mock Invoke-GitHubGraphQL {
                    [pscustomobject]@{
                        reviewThreads = @(
                            [pscustomobject]@{
                                id = 'thread-a'
                                isResolved = $false
                                comments = [pscustomobject]@{
                                    nodes = @([pscustomobject]@{ databaseId = 3002 })
                                }
                            }
                        )
                    }
                }
                Mock Invoke-GitHubRest {
                    if ($Path -like '*/comments') {
                        return @(
                            [pscustomobject]@{
                                id = 3002
                                in_reply_to_id = 3001
                                path = 'src/a.ps1'
                                line = 10
                                body = 'reply-only'
                                user = [pscustomobject]@{ login = 'reviewer' }
                            }
                        )
                    }

                    return @()
                }

                { Get-PrReviewThreads -TargetPr $targetPr -Token 't' } | Should -Throw -ExpectedMessage '*Unable to determine root comment*'
            }
        }

        Context 'Review feedback selection and publication snapshots' {
            BeforeEach {
                $script:liveNumber = 5
                $script:liveBase = 'main'
                $script:liveHead = 'a' * 40
                $script:liveRootBody = 'GHC: <!-- pprc:thread:1001 --> `git push` is quoted text'
                $script:liveRootUpdatedAt = '2026-12-19T13:04:05Z'
                $script:liveRootPresent = $true
                $script:liveResolved = $false
                $script:liveReply = ''
                $script:liveReviewState = 'COMMENTED'
                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Get-RepoSlug { [pscustomobject]@{ Owner = 'o'; Repo = 'r'; FullName = 'o/r' } }
                Mock Invoke-GitHubRest {
                    if ($Method -eq 'POST') { throw "Unexpected write: $Path" }
                    switch ($Path) {
                        '/repos/o/r/pulls' {
                            [pscustomobject]@{
                                number = $script:liveNumber
                                head = [pscustomobject]@{
                                    ref = 'feature/a'
                                    repo = [pscustomobject]@{ full_name = 'o/r' }
                                    sha = $script:liveHead
                                }
                                base = [pscustomobject]@{
                                    ref = $script:liveBase
                                    repo = [pscustomobject]@{ full_name = 'o/r' }
                                }
                                html_url = "https://github.com/o/r/pull/$script:liveNumber"
                            }
                        }
                        "/repos/o/r/pulls/$script:liveNumber/comments" {
                            if ($script:liveRootPresent) {
                                [pscustomobject]@{
                                    id = 1001; path = 'src/a.ps1'; line = 10; body = $script:liveRootBody
                                    updated_at = $script:liveRootUpdatedAt
                                    user = [pscustomobject]@{ login = 'operator'; type = 'User' }
                                }
                            }
                            [pscustomobject]@{
                                id = 1003; path = 'src/a.ps1'; line = 11; body = 'automated inline feedback'
                                user = [pscustomobject]@{ login = 'review-service'; type = 'Bot' }
                            }
                            if ($script:liveReply) {
                                [pscustomobject]@{ id = 1002; in_reply_to_id = 1001; body = $script:liveReply }
                            }
                        }
                        "/repos/o/r/pulls/$script:liveNumber/reviews" {
                            [pscustomobject]@{
                                id = 55; state = $script:liveReviewState; body = 'summary'
                                user = [pscustomobject]@{ login = 'reviewer'; type = 'User' }
                            }
                            [pscustomobject]@{
                                id = 56; state = 'COMMENTED'; body = 'automated summary without a marker'
                                user = [pscustomobject]@{ login = 'operator'; type = 'User' }
                                performed_via_github_app = [pscustomobject]@{ id = 42 }
                            }
                        }
                        "/repos/o/r/issues/$script:liveNumber/comments" { @() }
                        default { throw "Unexpected provider path: $Path" }
                    }
                }
                Mock Invoke-GitHubGraphQL {
                    $nodes = @()
                    if ($script:liveRootPresent) { $nodes += [pscustomobject]@{ databaseId = 1001 } }
                    if ($script:liveReply) { $nodes += [pscustomobject]@{ databaseId = 1002 } }
                    [pscustomobject]@{
                        reviewThreads = @(
                            [pscustomobject]@{
                                id = 'thread-a'
                                isResolved = $script:liveResolved
                                comments = [pscustomobject]@{ nodes = $nodes }
                            },
                            [pscustomobject]@{
                                id = 'thread-b'
                                isResolved = $false
                                comments = [pscustomobject]@{ nodes = @([pscustomobject]@{ databaseId = 1003 }) }
                            }
                        )
                    }
                }
                $script:previewTarget = Resolve-TargetPr -Token 't'
                $script:previewThreads = Get-PrReviewThreads -TargetPr $script:previewTarget -Token 't'
            }

            It 'test:Pprc.DefaultFeedbackSelection only admits explicitly selected unknown or third-party feedback on a mixed PR' {
                $choices = $script:previewThreads.Values | Select-Object rootId, kind, path, line, author, revision
                ($choices.rootId -join ',') | Should -Be '1001,summary-55'
                $choices[0].PSObject.Properties.Name | Should -Not -Contain 'body'
                $choices[0].author | Should -Be 'operator'
                $choices[1].author | Should -Be 'reviewer'

                $none = Select-PrReviewFeedback -TargetPr $script:previewTarget -SelectedRevisions @{} -Token 't'
                $none.Count | Should -Be 0
                $selected = Select-PrReviewFeedback -TargetPr $script:previewTarget `
                    -SelectedRevisions @{ '1001' = $choices[0].revision } -Token 't'
                ($selected.Keys -join ',') | Should -Be '1001'
                $selected['1001'].body | Should -BeExactly $script:liveRootBody
                {
                    Select-PrReviewFeedback -TargetPr $script:previewTarget `
                        -SelectedRevisions @{ '1003' = $choices[0].revision } -Token 't'
                } | Should -Throw -ExpectedMessage '*no longer matches the preview*'
                Should -Invoke Invoke-GitHubRest -Times 0 -Exactly -ParameterFilter { $Method -eq 'POST' }
            }

            It 'test:Pprc.DefaultFeedbackSelection refuses selection after <Change>' -TestCases @(
                @{ Change = 'an edit'; Key = '1001' }
                @{ Change = 'an edit with the same visible body'; Key = '1001' }
                @{ Change = 'resolution'; Key = '1001' }
                @{ Change = 'removal'; Key = '1001' }
                @{ Change = 'summary dismissal'; Key = 'summary-55' }
            ) {
                param($Change, $Key)
                switch ($Change) {
                    'an edit' { $script:liveRootBody = 'edited feedback' }
                    'an edit with the same visible body' { $script:liveRootUpdatedAt = '2026-12-19T13:05:00Z' }
                    'resolution' { $script:liveResolved = $true }
                    'removal' { $script:liveRootPresent = $false }
                    'summary dismissal' { $script:liveReviewState = 'DISMISSED' }
                }
                $revisions = @{ $Key = $script:previewThreads[$Key].revision }
                { Select-PrReviewFeedback -TargetPr $script:previewTarget -SelectedRevisions $revisions -Token 't' } |
                    Should -Throw -ExpectedMessage '*no longer matches the preview*'
            }

            It 'test:Pprc.DefaultFeedbackSelection cannot replay a displayed revision against another PR' {
                $script:liveNumber = 6
                $otherTarget = Resolve-TargetPr -Token 't'
                $revisions = @{ '1001' = $script:previewThreads['1001'].revision }
                { Select-PrReviewFeedback -TargetPr $otherTarget -SelectedRevisions $revisions -Token 't' } |
                    Should -Throw -ExpectedMessage '*no longer matches the preview*'
            }

            It 'passes an unchanged approved item despite an unrelated review change' {
                $script:liveReviewState = 'DISMISSED'
                { Assert-PrPublicationSnapshot -TargetPr $script:previewTarget -PreviewThreads $script:previewThreads `
                        -ThreadKeys '1001' -Token 't' } | Should -Not -Throw
            }

            It 'test:PersonalFactory.InteractiveReview refuses <Change> even for a reply-only batch' -TestCases @(
                @{ Change = 'a moved remote head' }
                @{ Change = 'a retargeted base branch' }
            ) {
                param($Change)
                if ($Change -eq 'a moved remote head') { $script:liveHead = 'b' * 40 }
                else { $script:liveBase = 'release' }
                { Assert-PrPublicationSnapshot -TargetPr $script:previewTarget -PreviewThreads $script:previewThreads `
                        -ThreadKeys 'summary-55' -Token 't' } | Should -Throw -ExpectedMessage '*target or remote head changed*'
            }

            It 'test:PersonalFactory.InteractiveReview refuses publication after an approved item is <Change>' -TestCases @(
                @{ Change = 'resolved'; Key = '1001' }
                @{ Change = 'replied to'; Key = '1001' }
                @{ Change = 'dismissed'; Key = 'summary-55' }
            ) {
                param($Change, $Key)
                switch ($Change) {
                    'resolved' { $script:liveResolved = $true }
                    'replied to' { $script:liveReply = 'Another agent posted this after preview.' }
                    'dismissed' { $script:liveReviewState = 'DISMISSED' }
                }
                { Assert-PrPublicationSnapshot -TargetPr $script:previewTarget -PreviewThreads $script:previewThreads `
                        -ThreadKeys $Key -Token 't' } | Should -Throw -ExpectedMessage '*no longer matches the preview*'
            }

            It 'test:PersonalFactory.InteractiveReview stops when current thread state is unavailable' {
                Mock Invoke-GitHubGraphQL { throw 'GitHub GraphQL rate limit reached.' }
                { Assert-PrPublicationSnapshot -TargetPr $script:previewTarget -PreviewThreads $script:previewThreads `
                        -ThreadKeys '1001' -Token 't' } | Should -Throw -ExpectedMessage '*rate limit reached*'
            }

            It 'test:PersonalFactory.InteractiveReview posts the exact prefixed and approved <Draft> preview from the mixed PR' -TestCases @(
                @{ Draft = 'inline'; Key = '1001'; Route = 'pulls'; DraftPrefix = '' }
                @{ Draft = 'already-prefixed summary'; Key = 'summary-55'; Route = 'issues'; DraftPrefix = 'GHC: ' }
                @{ Draft = 'twice-prefixed summary'; Key = 'summary-55'; Route = 'issues'; DraftPrefix = 'GHC: GHC: ' }
            ) {
                param($Draft, $Key, $Route, $DraftPrefix)
                $selected = Select-PrReviewFeedback -TargetPr $script:previewTarget `
                    -SelectedRevisions @{ $Key = $script:previewThreads[$Key].revision } -Token 't'
                $posts = [System.Collections.Generic.List[hashtable]]::new()
                Mock Invoke-GitHubRest {
                    $posts.Add(@{ Path = $Path; Body = $Body })
                    return [pscustomobject]@{ id = 567 }
                } -ParameterFilter { $Method -eq 'POST' }

                $preview = Format-PrReplyBody -Body "${DraftPrefix}Reviewed in {fix-a}.  `nSecond line.  "
                $preview | Should -BeExactly "GHC: Reviewed in {fix-a}.  `nSecond line.  "
                $posts.Count | Should -Be 0
                Assert-PrPublicationSnapshot -TargetPr $script:previewTarget -PreviewThreads $selected `
                    -ThreadKeys $Key -Token 't'
                $sha = 'a' * 40
                $approvedBody = $preview.Replace('{fix-a}', $sha)
                $reply = Add-PrReply -TargetPr $script:previewTarget -Thread $selected[$Key] `
                    -Body $approvedBody -Token 't' -UserLogin 'me'
                $reply.Posted | Should -BeTrue
                $posts[0].Path | Should -Be "/repos/o/r/$Route/5/comments"
                $posts[0].Body.body | Should -BeExactly "$approvedBody`n`n<!-- pprc:thread:$Key -->"
            }
        }

        Context 'Invoke-PrPush and Add-PrReply behavior' {
            It 'test:PersonalFactory.InteractiveReview surfaces push failure instead of claiming success' {
                $targetPr = [pscustomobject]@{
                    Number = 5
                    BaseFullName = 'o/r'
                    HeadRefName = 'feature/a'
                    HeadFullName = 'o/r'
                    IsCrossRepository = $false
                }

                Mock Get-PprcCurrentBranchName { 'feature/a' }
                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq 'remote' -and $Arguments.Count -eq 1) {
                        return "origin`nupstream"
                    }
                    if ($Arguments[0] -eq 'remote' -and $Arguments[1] -eq 'get-url') {
                        if ($Arguments[-1] -eq 'origin') { return 'https://github.com/o/r.git' }
                        if ($Arguments[-1] -eq 'upstream') { return 'https://github.com/other/repo.git' }
                    }
                    if ($Arguments[0] -eq 'push') {
                        return 'ok'
                    }
                    throw "Unexpected native call: $($Arguments -join ' ')"
                }

                $push = Invoke-PrPush -TargetPr $targetPr
                $push.RefSpec | Should -Be 'HEAD:refs/heads/feature/a'
                Should -Invoke Invoke-PprcNativeCommand -Times 1 -ParameterFilter {
                    $Arguments[0] -eq 'push' -and $Arguments[1] -eq 'origin' -and $Arguments[2] -eq 'HEAD:refs/heads/feature/a'
                }

                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq 'remote' -and $Arguments.Count -eq 1) { return 'origin' }
                    if ($Arguments[0] -eq 'remote' -and $Arguments[1] -eq 'get-url') { return 'https://github.com/o/r.git' }
                    if ($Arguments[0] -eq 'push') { throw 'non-fast-forward update rejected' }
                    throw "Unexpected native call: $($Arguments -join ' ')"
                }
                { Invoke-PrPush -TargetPr $targetPr } | Should -Throw -ExpectedMessage '*Refresh the preview and obtain approval*'
            }

            It 'errors for zero and multiple matching push remotes' {
                $targetPr = [pscustomobject]@{
                    Number = 5
                    BaseFullName = 'o/r'
                    HeadRefName = 'feature/a'
                    HeadFullName = 'o/r'
                    IsCrossRepository = $false
                }
                Mock Get-PprcCurrentBranchName { 'feature/a' }

                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq 'remote' -and $Arguments.Count -eq 1) { return "origin`nbackup" }
                    if ($Arguments[0] -eq 'remote' -and $Arguments[1] -eq 'get-url') { return 'https://github.com/x/y.git' }
                    throw "Unexpected native call: $($Arguments -join ' ')"
                }
                { Invoke-PrPush -TargetPr $targetPr } | Should -Throw -ExpectedMessage "*No remote points at 'o/r'*"

                Mock Invoke-PprcNativeCommand {
                    if ($Arguments[0] -eq 'remote' -and $Arguments.Count -eq 1) { return "first`nsecond" }
                    if ($Arguments[0] -eq 'remote' -and $Arguments[1] -eq 'get-url') { return 'https://github.com/o/r.git' }
                    throw "Unexpected native call: $($Arguments -join ' ')"
                }
                { Invoke-PrPush -TargetPr $targetPr } | Should -Throw -ExpectedMessage '*Ambiguous remotes*'
            }

            It 'posts inline replies with in_reply_to and dedups by marker only for matching thread key' {
                $targetPr = [pscustomobject]@{ Number = 9; BaseFullName = 'o/r' }
                $thread = [pscustomobject]@{ rootId = '5000000321'; kind = 'inline' }
                $calls = [System.Collections.Generic.List[hashtable]]::new()

                Mock Invoke-GitHubRest {
                    $record = @{
                        Path = $Path
                        Method = $Method
                        Query = $Query
                        Body = $Body
                    }
                    $calls.Add($record)

                    if ($Method -eq 'POST') {
                        return [pscustomobject]@{ id = 5000009991L }
                    }

                    return @(
                        [pscustomobject]@{
                            id = 88
                            body = "quoted reviewer text <!-- pprc:thread:999 -->"
                            user = [pscustomobject]@{ login = 'me' }
                        }
                    )
                }

                $reply = Add-PrReply -TargetPr $targetPr -Thread $thread -Body 'GHC: Done' -Token 't' -UserLogin 'me'
                $reply.Posted | Should -BeTrue
                $reply.AlreadyHandled | Should -BeFalse
                $reply.CommentId | Should -Be 5000009991L
                $postCall = $calls | Where-Object { $_.Method -eq 'POST' } | Select-Object -First 1
                $postCall.Body.in_reply_to | Should -Be 5000000321L
                [string]$postCall.Body.body | Should -Match '<!-- pprc:thread:5000000321 -->'
            }

            It 'test:PersonalFactory.InteractiveReview dedups existing inline replies by marker and authenticated author' {
                $targetPr = [pscustomobject]@{ Number = 9; BaseFullName = 'o/r' }
                $thread = [pscustomobject]@{ rootId = '321'; kind = 'inline' }

                Mock Invoke-GitHubRest {
                    $resolvedMethod = if ([string]::IsNullOrWhiteSpace([string]$Method)) { 'GET' } else { [string]$Method }
                    if ($resolvedMethod -eq 'GET') {
                        return @(
                            [pscustomobject]@{
                                id = 912
                                body = "already handled`n`n<!-- pprc:thread:321 -->"
                                user = [pscustomobject]@{ login = 'me' }
                            }
                        )
                    }

                    throw "Unexpected POST for dedup case: $Path"
                }

                $reply = Add-PrReply -TargetPr $targetPr -Thread $thread -Body 'GHC: Done' -Token 't' -UserLogin 'me'
                $reply.Posted | Should -BeFalse
                $reply.AlreadyHandled | Should -BeTrue
                $reply.CommentId | Should -Be 912
            }

            It 'test:PersonalFactory.InteractiveReview dedups summary replies in the PR conversation' {
                $targetPr = [pscustomobject]@{ Number = 10; BaseFullName = 'o/r' }
                $thread = [pscustomobject]@{ rootId = 'summary-44'; kind = 'summary' }

                Mock Invoke-GitHubRest {
                    $resolvedMethod = if ([string]::IsNullOrWhiteSpace([string]$Method)) { 'GET' } else { [string]$Method }
                    if ($Path -like '*/issues/*/comments' -and $resolvedMethod -eq 'GET') {
                        return @(
                            [pscustomobject]@{
                                id = 501
                                body = "Already done`n`n<!-- pprc:thread:summary-44 -->"
                                user = [pscustomobject]@{ login = 'me' }
                            }
                        )
                    }

                    throw "Unexpected call for dedup scenario: $resolvedMethod $Path"
                }

                $dedup = Add-PrReply -TargetPr $targetPr -Thread $thread -Body 'GHC: Body' -Token 't' -UserLogin 'me'
                $dedup.Posted | Should -BeFalse
                $dedup.AlreadyHandled | Should -BeTrue
                $dedup.CommentId | Should -Be 501

                Mock Invoke-GitHubRest {
                    $resolvedMethod = if ([string]::IsNullOrWhiteSpace([string]$Method)) { 'GET' } else { [string]$Method }
                    if ($Path -like '*/issues/*/comments' -and $resolvedMethod -eq 'GET') {
                        return @()
                    }
                    if ($Path -like '*/issues/*/comments' -and $resolvedMethod -eq 'POST') {
                        return [pscustomobject]@{ id = 777 }
                    }
                    throw "Unexpected call for post scenario: $resolvedMethod $Path"
                }

                $posted = Add-PrReply -TargetPr $targetPr -Thread $thread -Body 'GHC: Summary body' -Token 't' -UserLogin 'me'
                $posted.Posted | Should -BeTrue
                $posted.CommentId | Should -Be 777
            }

            It 'test:PersonalFactory.InteractiveReview refuses to prefix a reply at post time' {
                $targetPr = [pscustomobject]@{ Number = 10; BaseFullName = 'o/r' }
                $thread = [pscustomobject]@{ rootId = 'summary-44'; kind = 'summary' }
                Mock Invoke-GitHubRest { throw 'Unexpected provider call' }
                { Add-PrReply -TargetPr $targetPr -Thread $thread -Body 'Not previewed' -Token 't' -UserLogin 'me' } |
                    Should -Throw -ExpectedMessage '*before showing it for release approval*'
                Should -Invoke Invoke-GitHubRest -Times 0 -Exactly
            }
        }
    }
}
