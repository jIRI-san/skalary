#requires -Version 7.0
Describe 'Azure Boards hierarchy' {
    BeforeAll {
        $modules = Join-Path $PSScriptRoot '..\..\scripts\skalary'
        Import-Module (Join-Path $modules 'WorkHierarchy.psm1') -DisableNameChecking
        Import-Module (Join-Path $modules 'AzureBoardsWorkHierarchy.psm1')
        $projection = Get-Content (Join-Path $PSScriptRoot 'fixtures\work-hierarchy\projection.golden.json') -Raw | ConvertFrom-Json
    }

    It 'binds work item types to approval and converges with both link directions and guarded rich-text edits' {
        $items = @{}
        Mock Find-AzureBoardsItems -ModuleName AzureBoardsWorkHierarchy { $items.Values }
        Mock New-AzureBoardsItem -ModuleName AzureBoardsWorkHierarchy {
            $id = $items.Count + 1
            $items[$id] = @{
                id = $id; rev = 1; relations = @()
                fields = @{ 'System.TeamProject' = 'project'; 'System.Title' = $Title
                    'System.Description' = "<div>Keep &amp; preserve</div>$Description"; 'System.WorkItemType' = $Type }
            }
            $items[$id]
        }
        Mock Get-AzureBoardsItem -ModuleName AzureBoardsWorkHierarchy { $items[$Number] }
        Mock Invoke-AzureBoardsRequest -ModuleName AzureBoardsWorkHierarchy {
            $Method | Should -Be PATCH
            $item = $items[[int]$Uri.Segments[-1]]
            $Body[0].op | Should -Be test
            $Body[0].value | Should -Be $item.rev
            foreach ($op in ($Body | Select-Object -Skip 1)) {
                if ($op.path -eq '/relations/-') { $item.relations += $op.value }
                else { $item.fields[$op.path.Substring(8)] = $op.value }
            }
            $item.rev++
            $item
        }
        $provider = New-AzureBoardsWorkHierarchyProvider -PlanType 'User Story'
        $repository = 'example/project/repository'
        $path = Join-Path $TestDrive 'mapping.json'
        $mapping = Read-WorkHierarchyMappingFile -Path $path -Repository $repository
        $dry = New-WorkHierarchyDryRun -Projection $projection -Repository $repository -Mapping $mapping.mapping -MappingDigest $mapping.digest -Provider $provider
        $items.Count | Should -Be 0
        $apply = @{ Projection = $projection; Repository = $repository; MappingPath = $path; DisplayedDryRun = $dry; Confirm = { $true } }
        { Invoke-WorkHierarchyApply @apply -Provider (New-AzureBoardsWorkHierarchyProvider) } | Should -Throw '*state changed*'
        $result = Invoke-WorkHierarchyApply @apply -Provider $provider
        $result.after.hasChanges | Should -BeFalse
        $items[1].fields['System.WorkItemType'] | Should -Be Epic
        $items[2].fields['System.WorkItemType'] | Should -Be 'User Story'
        $items[1].relations.rel | Should -Contain 'System.LinkTypes.Hierarchy-Forward'
        $items[3].relations[0].rel | Should -Be 'System.LinkTypes.Dependency-Reverse'
        $projection.epic.managedBody = $projection.epic.managedBody.Replace('Ship the fixture hierarchy.', 'A & B < C')
        $mapping = Read-WorkHierarchyMappingFile -Path $path -Repository $repository
        $apply.DisplayedDryRun = New-WorkHierarchyDryRun -Projection $projection -Repository $repository -Mapping $mapping.mapping -MappingDigest $mapping.digest -Provider $provider
        (Invoke-WorkHierarchyApply @apply -Provider $provider).mutationCount | Should -Be 1
        $items[1].fields['System.Description'] | Should -Match '^<div>Keep &amp; preserve</div><pre>.*'
        $items[1].fields['System.Description'] | Should -Match 'A &amp; B &lt; C'
    }
}

Describe 'Azure Boards REST contracts' {
    BeforeAll {
        # Installed-consumer fixtures load their own copies; Pester mocks resolve by name.
        Get-Module AzureBoards -All | Remove-Module -Force
        Import-Module (Join-Path $PSScriptRoot '..\..\scripts\skalary\AzureBoards.psm1')
    }
    AfterAll { Remove-Module AzureBoards -Force }

    It 'returns only the selected work item description and refuses a different project or ID' {
        $url = 'https://dev.azure.com/example/project/_workitems/edit/1'
        $fixture = @{ id = 1; rev = 1; fields = @{ 'System.Title' = 'Example'; 'System.TeamProject' = 'project'
            'System.Description' = 'plan pointer'; 'System.History' = 'not input' } }
        Mock Invoke-AzureBoardsRequest -ModuleName AzureBoards { $fixture }
        $read = Read-AzureBoardsIssue $url
        $read.Url | Should -BeExactly $url
        $read.Body | Should -BeExactly 'plan pointer'
        $fixture.id = 2
        { Read-AzureBoardsIssue $url } | Should -Throw '*mismatched*'
        $fixture.id = 1
        $fixture.fields['System.TeamProject'] = 'other'
        { Read-AzureBoardsIssue $url } | Should -Throw '*mismatched*'
    }

    It 'uses the escaped work item type and refuses a partial query before creation' {
        $scope = Get-AzureBoardsScope 'example/project/repository'
        Mock Invoke-AzureBoardsRequest -ModuleName AzureBoards {
            if ($Uri.AbsolutePath -like '*/wiql') { return @{ workItems = @(@{ id = 1 }) } }
            if ($Uri.AbsolutePath -like '*/workitemsbatch') { return @{ value = @() } }
            $Uri.AbsolutePath | Should -BeExactly '/example/project/_apis/wit/workitems/$Product%20Backlog%20Item'
            $Body[0].path | Should -Be '/fields/System.Title'
            @{ id = 1; rev = 1; fields = @{ 'System.TeamProject' = 'project'; 'System.Title' = 'title' } }
        }
        { Find-AzureBoardsItems $scope } | Should -Throw '*Incomplete Azure Boards batch*'
        (New-AzureBoardsItem $scope 'Product Backlog Item' 'title' 'body').id | Should -Be 1
    }
}

Describe 'Azure Boards plan admission' {
    BeforeAll { Import-Module (Join-Path $PSScriptRoot '..\..\scripts\skalary\CiIssue.psm1') -DisableNameChecking }

    It 'accepts independent Boards targets while binding the plan to the checkout and redacting both identities' {
        $root = $TestDrive
        $sha = 'a' * 40
        $request = @{
            RevisionSet = @{ Owner = 'owner'; PlanId = 'abc123'; Repositories = @([pscustomobject]@{ Id = 'owner'; Root = $root }) }
            RunId = 'offline'; WriterId = 'owner'; Identity = @{}; PlanCommit = $sha
            SelectedIssue = 'https://dev.azure.com/example/project/_workitems/edit/1'
            Repository = 'example/project/repository'
            Agreement = @{ Decision = 'DEC-1'; Finish = 'local-work'; Delegated = @('local edits')
                HumanOnly = @('merge','deploy','issue-close','human-steps') }
            ReadIssue = { param($url)
                [pscustomobject]@{ Url = $url; Body = "https://dev.azure.com/example/project/_git/repository?path=/docs/implementation-plans/fixture/plan.md&version=GC$sha" }
            }
        }
        Mock Read-CiIssueGit -ModuleName CiIssue { 'git@ssh.dev.azure.com:v3/example/project/repository' }
        Mock Resolve-Plan -ModuleName CiIssue { [pscustomobject]@{ IsArchived = $false; Path = $root } }
        Mock New-PlanConfinementContext -ModuleName CiIssue { @{} }
        Mock Assert-CiIssueSource -ModuleName CiIssue {
            $Admission.Repository | Should -Match '^boards:[a-f0-9]{64}$'
            $Admission.IssueUrl | Should -Match '^boards:[a-f0-9]{64}$'
            ($Admission | ConvertTo-Json -Depth 8) | Should -Not -Match 'example|dev.azure.com|_workitems'
            & (Get-Module CoordinationJournal -All | Select-Object -First 1) { param($record) Assert-CiIssueMetadata -Admission $record } $Admission
            throw 'offline source boundary'
        }
        { Open-CiIssueRun @request } | Should -Throw '*offline source boundary*'
        $request.SelectedIssue = 'https://dev.azure.com/example/other%20project/_workitems/edit/1'
        { Open-CiIssueRun @request } | Should -Throw '*offline source boundary*'
        $request.SelectedIssue = 'https://dev.azure.com/other/boards/_workitems/edit/1'
        { Open-CiIssueRun @request } | Should -Throw '*offline source boundary*'
        $request.Repository = 'example/project/other'
        { Open-CiIssueRun @request } | Should -Throw '*checkout origin*'
        $request.Repository = 'example/other/repository'
        { Open-CiIssueRun @request } | Should -Throw '*checkout origin*'
        $request.SelectedIssue += '?unexpected=1'
        { Open-CiIssueRun @request } | Should -Throw '*canonical Azure Boards*'
    }

    It 'ignores wiki and search references without ignoring competing Git file pointers' {
        InModuleScope CiIssue {
            $sha = 'a' * 40
            $path = 'docs/implementation-plans/fixture/plan.md'
            $git = "https://github.com/example/repository/blob/$sha/$path"
            $azure = "https://dev.azure.com/example/project/_git/repository?version=GC$sha&path=%2F$($path.Replace('/', '%2F'))"
            $references = 'https://github.com/example/repository/wiki/plan.md https://dev.azure.com/example/project/_wiki/wikis/docs/plan.md https://github.com/search?q=plan.md'
            Get-CiIssuePlanPath "$git`n$references" 'example/repository' $sha | Should -BeExactly $path
            Get-CiIssuePlanPath "$references`n$azure" 'example/project/repository' $sha | Should -BeExactly $path
            { Get-CiIssuePlanPath $references 'example/repository' $sha } | Should -Throw '*exactly one*'
            { Get-CiIssuePlanPath "$git`n$($git.Replace($sha,'main'))" 'example/repository' $sha } | Should -Throw '*exactly one*'
            { Get-CiIssuePlanPath "$azure`n$($azure.Replace("GC$sha",'GBmain'))" 'example/project/repository' $sha } | Should -Throw '*exactly one*'
        }
    }

    It 'binds encoded Azure Repos commit links and rejects mutable, foreign or competing pointers' {
        InModuleScope CiIssue {
            $sha = 'a' * 40
            $repo = 'example/sample%20project/repository'
            $path = 'docs/implementation-plans/fixture/plan.md'
            $link = "https://dev.azure.com/example/sample%20project/_git/repository?path=%2F$path&amp;version=GC$sha"
            Get-CiIssuePlanPath "<a href=`"$link`">plan</a>" $repo $sha | Should -BeExactly $path
            Get-CiBoardsOrigin "git@ssh.dev.azure.com:v3/$repo" | Should -BeExactly (Get-CiBoardsBinding $repo)
            { Get-CiIssuePlanPath ($link.Replace("GC$sha",'GBmain')) $repo $sha } | Should -Throw
            { Get-CiIssuePlanPath $link "$repo-other" $sha } | Should -Throw
            { Get-CiIssuePlanPath "$link`nhttps://github.com/example/repository/blob/$sha/$path" $repo $sha } | Should -Throw
        }
    }
}
