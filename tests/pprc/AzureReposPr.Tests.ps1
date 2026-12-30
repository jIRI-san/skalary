#requires -Version 7.0

Import-Module (Join-Path $PSScriptRoot '..\..\plugins\process-pr-comments\skills\process-pr-comments\scripts\PullRequests.psm1')

InModuleScope PullRequests {
    Describe 'Azure Repos review workflow' {
        BeforeEach {
            $script:repositoryId = [guid]::NewGuid()
            $script:projectId = [guid]::NewGuid()
            $script:viewerId = [guid]::NewGuid()
            $script:headSha = 'a' * 40
            $script:pr = @{
                status = 'active'
                sourceRefName = 'refs/heads/topic'
                targetRefName = 'refs/heads/main'
                pullRequestId = 42
                repository = @{ id = "$script:repositoryId"; name = 'repository'; project = @{ id = "$script:projectId"; name = 'Example Project' } }
            }
            $script:thread = @{
                id = 23; status = 'active'
                threadContext = @{ filePath = '/src/file.ps1'; rightFileStart = @{ line = 8 } }
                comments = @(@{ id = 1; parentCommentId = 0; commentType = 'text'; content = 'Feedback' })
            }
            $script:origin = 'https://dev.azure.com/example/Example%20Project/_git/repository'
            Mock Get-PprcOriginUrl { $script:origin }
            Mock Get-PprcCurrentBranchName { 'topic' }
            Mock Get-PprcAzureToken { 'mock-token' }
            Mock Get-GitHubToken { throw 'GitHub token lookup is not allowed for Azure Repos.' }
            Mock Invoke-PprcAzureRequest { throw 'Unexpected provider request.' }
            Mock Invoke-PprcAzureRequest { @{ value = @($script:pr) } } -ParameterFilter {
                "$Uri" -clike '*/pullrequests?searchCriteria.status=active&searchCriteria.sourceRefName=refs%2Fheads%2Ftopic&$top=2&api-version=7.1'
            }
            Mock Invoke-PprcAzureRequest {
                @{ value = @(@{ name = 'refs/heads/topic-extra'; objectId = 'c' * 40 }, @{ name = 'refs/heads/topic'; objectId = $script:headSha }) }
            } -ParameterFilter { "$Uri" -clike '*/refs?filter=heads%2Ftopic&api-version=7.1' }
            Mock Invoke-PprcAzureRequest { @{ value = @($script:thread) } } -ParameterFilter { "$Uri" -like '*/threads?api-version=7.1' }
        }

        It 'selects Azure PR feedback and refuses release after either a reply edit or head drift' {
            $target = Resolve-TargetPr
            $target.Url | Should -BeExactly "$script:origin/pullrequest/42"
            $target.HeadSha | Should -BeExactly $script:headSha
            $preview = Get-PrReviewThreads -TargetPr $target
            $preview['23'].line | Should -Be 8
            $chosen = Select-PrReviewFeedback -TargetPr $target -SelectedRevisions @{ '23' = $preview['23'].revision }
            $chosen['23'].body | Should -BeExactly 'Feedback'
            $script:thread.comments += @{ id = 2; parentCommentId = 1; commentType = 'text'; content = 'New reply' }
            { Assert-PrPublicationSnapshot -TargetPr $target -PreviewThreads $preview -ThreadKeys '23' } |
                Should -Throw '*no longer matches the preview*'
            $script:headSha = 'b' * 40
            { Assert-PrPublicationSnapshot -TargetPr $target -PreviewThreads $preview -ThreadKeys '23' } |
                Should -Throw '*remote head changed*'
            Should -Invoke Get-GitHubToken -Times 0
        }

        It 'refuses a fork or a push to any destination other than the one pinned origin' {
            $target = Resolve-TargetPr
            Mock Invoke-PprcNativeCommand { "$script:origin`nhttps://dev.azure.com/example/Example%20Project/_git/other" } -ParameterFilter {
                $Arguments -contains '--push'
            }
            { Invoke-PrPush -TargetPr $target } | Should -Throw '*single origin push target*'
            Should -Invoke Invoke-PprcNativeCommand -Times 0 -ParameterFilter { $Arguments[0] -eq 'push' }
            $script:pr.forkSource = @{ name = 'refs/heads/topic' }
            { Resolve-TargetPr } | Should -Throw '*Cross-repository*'
        }

        It 'posts to the original root and deduplicates only replies by the authenticated identity' {
            $target = Resolve-TargetPr
            $thread = (Get-PrReviewThreads -TargetPr $target)['23']
            $reply = Format-PrReplyBody 'Approved response'
            $script:thread.comments += @{
                id = 2; parentCommentId = 1; content = "$reply`n`n<!-- pprc:thread:23 -->"; author = @{ id = [guid]::NewGuid() }
            }
            Mock Invoke-PprcAzureRequest { @{ authenticatedUser = @{ id = "$script:viewerId" } } } -ParameterFilter {
                "$Uri" -like '*/_apis/connectionData'
            }
            Mock Invoke-PprcAzureRequest { $script:thread } -ParameterFilter { "$Uri" -like '*/threads/23?api-version=7.1' }
            Mock Invoke-PprcAzureRequest {
                $created = @{ id = 3; parentCommentId = $Body.parentCommentId; content = $Body.content; author = @{ id = "$script:viewerId" } }
                $script:thread.comments += $created
                $created
            } -ParameterFilter { "$Uri" -like '*/threads/23/comments?api-version=7.1' -and $Method -eq 'POST' }
            (Add-PrReply -TargetPr $target -Thread $thread -Body $reply).Posted | Should -BeTrue
            (Add-PrReply -TargetPr $target -Thread $thread -Body $reply).AlreadyHandled | Should -BeTrue
            Should -Invoke Invoke-PprcAzureRequest -Times 1 -Exactly -ParameterFilter { $Method -eq 'POST' -and $Body.parentCommentId -eq 1 }
        }
    }

    Describe 'Azure Repos transport' {
        It 'stops after one failed write without exposing provider diagnostics' {
            Mock Invoke-WebRequest {
                @{ StatusCode = 403; Headers = @{}; Content = '{"message":"response must stay private"}' }
            }
            { Invoke-PprcAzureRequest -Uri 'https://dev.azure.com/example/_apis/git' -Token 'mock-token' -Method POST -Body @{} } |
                Should -Throw -ExpectedMessage 'Azure DevOps POST request failed (HTTP 403). Refresh provider state before retrying.'
            Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
                $Authentication -eq 'Bearer' -and $MaximumRedirection -eq 0
            }
        }

        It 'rejects a paginated response rather than passing incomplete feedback to selection' {
            Mock Invoke-WebRequest { @{ StatusCode = 200; Headers = @{ 'x-ms-continuationtoken' = 'next' }; Content = '{"value":[]}' } }
            { Invoke-PprcAzureRequest -Uri 'https://dev.azure.com/example/_apis/git' -Token 'mock-token' } |
                Should -Throw '*incomplete result*'
        }
    }
}
