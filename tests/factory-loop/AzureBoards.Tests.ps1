#requires -Version 7.0
Describe 'Native Azure Boards factory publication' {
    BeforeAll {
        Get-Module FactoryLoop.Runtime -All | Remove-Module -Force
        Import-Module (Join-Path $PSScriptRoot '..\..\plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.Runtime.psm1') -DisableNameChecking
    }
    AfterAll { Remove-Module FactoryLoop.Runtime -Force }
    BeforeEach {
        $actor = [guid]::NewGuid().ToString()
        $call = @{
            RepoRoot = $TestDrive; Repository = 'example/sample%20project/repository'; OwnerActorId = $actor
            OperationId = 'run:create'; Kind = 'issue'; Title = 'Sample'; Body = 'Acceptance & scope'
        }
        $fixture = @{ items = @(); comments = @() }
        Mock Invoke-AzureBoardsRequest -ModuleName FactoryLoop.Runtime {
            if ($Uri.AbsolutePath -like '*/connectionData') { return @{ authenticatedUser = @{ id = $actor } } }
            if ($Method -eq 'POST') {
                $comment = @{ workItemId = 1; commentId = 2; text = $Body.text; createdBy = @{ id = $actor } }
                $fixture.comments += $comment
                return $comment
            }
            if ($Uri.Query -like '*continuationToken=*') { return @{ comments = $fixture.comments } }
            @{ comments = @(); continuationToken = 'next' }
        }
        Mock Find-AzureBoardsItems -ModuleName FactoryLoop.Runtime { $fixture.items }
        Mock Get-AzureBoardsItem -ModuleName FactoryLoop.Runtime { $fixture.items[0] }
        Mock New-AzureBoardsItem -ModuleName FactoryLoop.Runtime {
            $fixture.items += @{ id = 1; fields = @{ 'System.Title' = $Title; 'System.Description' = $Description
                'System.CreatedBy' = @{ id = $actor }; 'System.WorkItemType' = $Type; 'System.Tags' = $Tag } }
            throw 'Lost response'
        }
    }
    It 'recovers a lost create and deduplicates paginated comments for <target>' -ForEach @(
        @{ target = 'default'; project = 'example/sample%20project' }
        @{ target = 'different project'; project = 'example/other%20project' }
        @{ target = 'different organization'; project = 'other/boards' }
    ) {
        $call.RepoRoot = (New-Item -ItemType Directory -Path (Join-Path $TestDrive $target)).FullName
        if ($target -ne 'default') { $call.BoardsProject = $project }
        $preview = Publish-FactoryLoopAzureBoardsIssue @call
        $preview.status | Should -Be preview
        $preview.boardsProject | Should -BeExactly $project
        Test-Path (Join-Path $call.RepoRoot '.factory-loop') | Should -BeFalse
        $null = Get-FactoryLoopAzureBoardsIssue -Repository $call.Repository -BoardsProject $project
        Should -Invoke Find-AzureBoardsItems -ModuleName FactoryLoop.Runtime -Times 1 -Exactly -ParameterFilter {
            $Scope.ProjectUri -ceq "https://dev.azure.com/$project"
        }
        { Publish-FactoryLoopAzureBoardsIssue @call -Publish } | Should -Throw '*Lost response*'
        Should -Invoke New-AzureBoardsItem -ModuleName FactoryLoop.Runtime -Times 1 -Exactly -ParameterFilter {
            $Scope.ProjectUri -ceq "https://dev.azure.com/$project"
        }
        $scope = @{ providerId = 'azure-boards'; repositoryId = $call.Repository; ownerActorId = $actor }
        $issue = @{ providerId = 'azure-boards'; repositoryId = $call.Repository; actorId = $actor
            objectType = 'issue'; objectId = '1'; revision = '1'
            publisherProvenance = @{ kind = 'non-automation'; recordId = 'fixture' } }
        if ($target -ne 'default') {
            $scope.boardsProject = $project
            (Invoke-FactoryLoopPersonalIntake $call.RepoRoot $scope $issue).reason | Should -Be 'issue-outside-scope'
            $issue.boardsProject = $project
        }
        (Invoke-FactoryLoopPersonalIntake $call.RepoRoot $scope $issue).reason | Should -Be 'issue-publication-unverified'
        $changed = $call.Clone()
        $changed.BoardsProject = 'different/project'
        { Publish-FactoryLoopAzureBoardsIssue @changed -Publish } | Should -Throw '*another consumer or owner scope*'
        (Publish-FactoryLoopAzureBoardsIssue @call -Publish).receipt.objectId | Should -Be '1'
        (Invoke-FactoryLoopPersonalIntake $call.RepoRoot $scope $issue).reason | Should -Be 'owner-approval-required'
        $call.Remove('Title')
        $call.Kind = 'comment'; $call.OperationId = 'run:ready'; $call.IssueNumber = 1
        (Publish-FactoryLoopAzureBoardsIssue @call -Publish).receipt.url | Should -BeExactly "https://dev.azure.com/$project/_workitems/edit/1"
        Should -Invoke Invoke-AzureBoardsRequest -ModuleName FactoryLoop.Runtime -Times 1 -Exactly -ParameterFilter {
            $Method -eq 'POST' -and $Uri.AbsolutePath -ceq "/$project/_apis/wit/workItems/1/comments"
        }
        (Publish-FactoryLoopAzureBoardsIssue @call -Publish).receipt.objectId | Should -Be '2'
        $fixture.comments.Count | Should -Be 1
        $fixture.comments[0].text | Should -Match '^GHC: '
        $fixture.items.Count | Should -Be 1
        Get-Content (Join-Path $call.RepoRoot '.factory-loop\boards-issues.json') -Raw | Should -Not -Match "example|Acceptance|$actor|$project"
    }
}
