#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'shared native factory GitHub issue workflow' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'tests\NativePluginFixture.psm1') -Force
        $script:native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $script:native -Name factory-loop
        $script:publisher = Join-Path $script:native 'factory-loop\skills\factory-loop\scripts\Publish-FactoryLoopGitHubIssue.ps1'
        if (Test-Path Function:\gh) { throw 'Fixture refuses to replace an existing gh function.' }
        function global:gh {
            $arguments = @($args)
            $f = $global:FactoryGitHubIssueFixture
            $global:LASTEXITCODE = 0
            if ($arguments.Count -lt 4 -or $arguments[0] -cne 'api' -or
                $arguments[1] -cne '--hostname' -or $arguments[2] -cne 'github.com') {
                throw "Unexpected fixture GitHub command: $arguments"
            }
            $endpoint = $arguments[3]
            $f.calls.Add($endpoint)
            if ($endpoint -ceq 'user') { return '{"id":' + $f.actorId + '}' }
            if ($endpoint -ceq 'repos/owner/project/issues/6') {
                return ConvertTo-Json -InputObject $f.issue -Compress
            }
            if ($arguments -contains '--input') {
                $f.posts++
                if ($arguments -notcontains 'POST') { throw 'Publication did not select POST.' }
                $path = $arguments[[array]::IndexOf($arguments, '--input') + 1]
                $request = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
                if ($f.mode -ceq 'fail-before') { $global:LASTEXITCODE = 1; return '' }
                $item = @{
                    id = 100 + $f.posts; user = @{ id = 42 }; body = $request.body
                    html_url = 'https://github.com/Owner/Project/issues/6'
                }
                if ($endpoint -ceq 'repos/owner/project/issues') {
                    $item.number = 6; $item.title = $request.title
                    $f.issues.Add($item)
                }
                elseif ($endpoint -ceq 'repos/owner/project/issues/6/comments') {
                    $item.html_url += "#issuecomment-$($item.id)"
                    $f.comments.Add($item)
                }
                else { throw "Unexpected fixture publication endpoint: $endpoint" }
                if ($f.mode -ceq 'lost-response') { $global:LASTEXITCODE = 1; return '' }
                return ConvertTo-Json -InputObject $item -Depth 8 -Compress
            }
            if ($arguments -notcontains '--paginate' -or $arguments -notcontains '--slurp') {
                throw 'Reconciliation did not request all pages.'
            }
            if ($f.mode -ceq 'incomplete-pages') { return '{}' }
            $items = switch -CaseSensitive ($endpoint) {
                'repos/owner/project/issues?state=all&per_page=100' { $f.issues.ToArray(); break }
                'repos/owner/project/issues/6/comments?per_page=100' { $f.comments.ToArray(); break }
                default { throw "Unexpected fixture read endpoint: $endpoint" }
            }
            $pages = [object[]]::new(2)
            $pages[0] = @()
            $pages[1] = @($items | Where-Object { $null -ne $_ })
            return ConvertTo-Json -InputObject $pages -Depth 8 -Compress
        }
    }

    BeforeEach {
        $script:consumer = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($script:consumer)
        $script:call = @{
            RepoRoot = $script:consumer; Repository = 'Owner/Project'; OwnerActorId = '42'
            OperationId = 'run:work:issue'; Kind = 'issue'; Title = 'Fix the observed defect'
            Body = "## Goal`nFix the observed defect.`n`n## Acceptance`nThe reported scenario passes."
        }
        $global:FactoryGitHubIssueFixture = @{
            mode = 'ok'; posts = 0; actorId = 42
            calls = [Collections.Generic.List[string]]::new()
            issues = [Collections.Generic.List[object]]::new()
            comments = [Collections.Generic.List[object]]::new()
            issue = @{ number = 6; body = 'Operator-owned body' }
        }
    }

    AfterAll {
        Remove-Item Function:\gh
        Remove-Variable FactoryGitHubIssueFixture -Scope Global
    }

    It 'previews populated content without local or GitHub effects' {
        $result = & $script:publisher @script:call | ConvertFrom-Json
        $result.status | Should -BeExactly preview
        $result.request.body | Should -Match '## Acceptance'
        $global:FactoryGitHubIssueFixture.calls.Count | Should -Be 0
        Test-Path (Join-Path $script:consumer '.factory-loop') | Should -BeFalse
    }

    It 'publishes once from the native payload and reconciles across reloads and pages' {
        $first = & $script:publisher @script:call -Publish | ConvertFrom-Json
        $replay = & $script:publisher @script:call -Publish | ConvertFrom-Json
        $first.receipt.objectId | Should -BeExactly '101'
        $replay.receipt.url | Should -BeExactly $first.receipt.url
        $first.publisherProvenance.kind | Should -BeExactly automation
        $global:FactoryGitHubIssueFixture.posts | Should -Be 1
        Test-Path (Join-Path $script:consumer '.factory-loop\checkpoint.json') | Should -BeFalse
    }

    It 'appends one GHC comment per transition without rewriting the issue body' {
        $script:call.Remove('Title')
        $script:call.Kind = 'comment'; $script:call.IssueNumber = 6
        $script:call.OperationId = 'run:6:picked-up:admission-1'
        $script:call.Body = 'Picked up. Confirmed plan abc123; run run.'
        & $script:publisher @script:call -Publish | Out-Null
        & $script:publisher @script:call -Publish | Out-Null
        $script:call.OperationId = 'run:6:pr-ready:validation-1'
        $script:call.Body = 'GHC: PR ready. Validated current head/base; awaiting human merge.'
        & $script:publisher @script:call -Publish | Out-Null
        $f = $global:FactoryGitHubIssueFixture
        $f.posts | Should -Be 2
        $f.comments[0].body | Should -Match '\AGHC: Picked up'
        $f.comments[1].body | Should -Match '\AGHC: PR ready'
        $f.comments[1].body | Should -Not -Match 'GHC: GHC:'
        $f.issue.body | Should -BeExactly 'Operator-owned body'
    }

    It 'adopts the same issue after a lost response and removes the request file' {
        $global:FactoryGitHubIssueFixture.mode = 'lost-response'
        { & $script:publisher @script:call -Publish } | Should -Throw '*Reconcile*'
        @(Get-ChildItem (Join-Path $script:consumer '.factory-loop') -Filter 'github-*.json').Count |
            Should -Be 1
        $global:FactoryGitHubIssueFixture.mode = 'ok'
        $result = & $script:publisher @script:call -Publish | ConvertFrom-Json
        $result.status | Should -BeExactly published
        $global:FactoryGitHubIssueFixture.posts | Should -Be 1
    }

    It 'stops rather than repeating an uncertain write with no recoverable object' {
        $global:FactoryGitHubIssueFixture.mode = 'fail-before'
        { & $script:publisher @script:call -Publish } | Should -Throw '*Reconcile*'
        $global:FactoryGitHubIssueFixture.mode = 'ok'
        { & $script:publisher @script:call -Publish } | Should -Throw '*inconclusive*'
        $global:FactoryGitHubIssueFixture.posts | Should -Be 1
    }

    It 'rejects changed requests, edited content and duplicate operation markers' {
        & $script:publisher @script:call -Publish | Out-Null
        $original = $script:call.Body
        $script:call.Body = 'Different goal'
        { & $script:publisher @script:call -Publish } | Should -Throw '*different content*'
        $script:call.Body = $original
        $f = $global:FactoryGitHubIssueFixture
        $originalPublished = $f.issues[0].body
        $f.issues[0].body += ' Edited'
        { & $script:publisher @script:call -Publish } | Should -Throw '*could not be verified*'
        $f.issues[0].body = $originalPublished
        $f.issues.Add($f.issues[0].Clone())
        { & $script:publisher @script:call -Publish } | Should -Throw '*Multiple GitHub objects*'
        $f.posts | Should -Be 1
    }

    It 'rejects copied consumer state and a changed owner scope' {
        & $script:publisher @script:call -Publish | Out-Null
        $other = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($other)
        Copy-Item (Join-Path $script:consumer '.factory-loop') $other -Recurse
        $script:call.RepoRoot = $other
        { & $script:publisher @script:call -Publish } | Should -Throw '*another consumer or owner scope*'
        $script:call.RepoRoot = $script:consumer; $script:call.OwnerActorId = '43'
        { & $script:publisher @script:call -Publish } | Should -Throw '*another consumer or owner scope*'
        $global:FactoryGitHubIssueFixture.posts | Should -Be 1
    }

    It 'refuses a PR as an issue-comment target' {
        $script:call.Remove('Title')
        $script:call.Kind = 'comment'; $script:call.IssueNumber = 6
        $global:FactoryGitHubIssueFixture.issue.pull_request = @{}
        { & $script:publisher @script:call -Publish } | Should -Throw '*not a pull request*'
        $global:FactoryGitHubIssueFixture.posts | Should -Be 0
    }

    It 'stops on incomplete pagination or a changed publisher without another write' {
        $f = $global:FactoryGitHubIssueFixture
        $f.mode = 'incomplete-pages'
        { & $script:publisher @script:call -Publish } | Should -Throw '*page arrays*'
        $f.posts | Should -Be 0
        $f.mode = 'ok'
        & $script:publisher @script:call -Publish | Out-Null
        $f.actorId = 43
        { & $script:publisher @script:call -Publish } | Should -Throw '*publisher changed*'
        $f.posts | Should -Be 1
    }

    It 'preserves automation origin and admits an unedited owner approval with <Case> intake scope' -TestCases @(
        @{ Case = 'publication'; Provider = 'github'; RepositoryId = 'Owner/Project' }
        @{ Case = 'numeric'; Provider = 'github.com'; RepositoryId = '12345' }
    ) {
        param($Provider, $RepositoryId)

        & $script:publisher @script:call -Publish | Out-Null
        $ledger = Join-Path $script:consumer '.factory-loop\github-issues.json'
        $originalLedger = Get-Content -LiteralPath $ledger -Raw
        $scope = @{ providerId = $Provider; repositoryId = $RepositoryId; ownerActorId = '42' }
        if ($Provider -ceq 'github.com') {
            $scope.repositoryFullName = 'Owner/Project'
            $wrongScope = $scope.Clone()
            $wrongScope.repositoryFullName = 'Owner/Other'
        }
        $issue = @{
            providerId = $Provider; repositoryId = $RepositoryId; objectType = 'issue'
            objectId = '101'; revision = 'content-1'; actorId = '42'
            publisherProvenance = @{ kind = 'non-automation'; recordId = 'mistaken-caller-record' }
        }
        if ($Provider -ceq 'github.com') {
            { Invoke-FactoryLoopPersonalIntake -RepoRoot $script:consumer -Scope $wrongScope -Issue $issue } |
                Should -Throw '*another consumer or owner scope*'
        }
        (Invoke-FactoryLoopPersonalIntake -RepoRoot $script:consumer -Scope $scope -Issue $issue).reason |
            Should -BeExactly owner-approval-required
        $approval = @{
            providerId = $Provider; repositoryId = $RepositoryId; objectType = 'issue-approval'
            objectId = '201'; revision = '1'; creationRevision = '1'; currentRevision = '1'; actorId = '42'
            publisherProvenance = @{ kind = 'non-automation'; recordId = 'verified-owner-event' }
            relationship = @{ issueId = '101'; issueRevision = 'content-1' }
        }
        $intake = @{
            RepoRoot = $script:consumer; Scope = $scope; Issue = $issue
            Approval = $approval; ApprovalText = 'Approved for processing'
        }
        $approval.currentRevision = '2'
        (Invoke-FactoryLoopPersonalIntake @intake).reason | Should -BeExactly approval-stale-or-unbound
        $approval.currentRevision = '1'
        $admission = Invoke-FactoryLoopPersonalIntake @intake
        $admission.status | Should -BeExactly allow
        $admission.outcome | Should -BeExactly admit
        $admission.reason | Should -BeExactly owner-approval
        (Invoke-FactoryLoopPersonalIntake @intake).reason | Should -BeExactly issue-already-admitted
        (Get-Content -LiteralPath $ledger -Raw) | Should -BeExactly $originalLedger
    }

    It 'blocks intake while another issue creation is unresolved' {
        & $script:publisher @script:call -Publish | Out-Null
        $script:call.OperationId = 'run:another-work-item:issue'
        $global:FactoryGitHubIssueFixture.mode = 'fail-before'
        { & $script:publisher @script:call -Publish } | Should -Throw
        $scope = @{
            providerId = 'github.com'; repositoryId = '12345'; ownerActorId = '42'
            repositoryFullName = 'Owner/Project'
        }
        $issue = @{
            providerId = 'github.com'; repositoryId = '12345'; objectType = 'issue'
            objectId = '101'; revision = '1'; actorId = '42'
            publisherProvenance = @{ kind = 'non-automation'; recordId = 'unreconciled-caller-record' }
        }
        (Invoke-FactoryLoopPersonalIntake -RepoRoot $script:consumer -Scope $scope -Issue $issue).reason |
            Should -BeExactly issue-publication-unverified
    }
}
