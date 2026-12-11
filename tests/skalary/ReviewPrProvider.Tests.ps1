#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'fixture-only provider review handoffs' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:plugins = Join-Path $TestDrive 'native provider layout'
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $script:plugins -Name code-review
        $script:helper = Join-Path $script:plugins 'code-review\skills\review-pr\scripts\Prepare-ReviewPr.ps1'
        Import-Module (Join-Path (Split-Path $script:helper) 'ReviewPr.psm1') -Force
        $script:caller = Join-Path $TestDrive 'provider caller'
        $script:remote = Join-Path $TestDrive 'provider remote.git'
        $script:forkRemote = Join-Path $TestDrive 'fork remote.git'
        $script:azureUrl = 'https://dev.azure.com/fixture/Review%20Project/_git/project/pullrequest/17'
        $script:azureRepository = 'https://dev.azure.com/fixture/Review%20Project/_git/project'
        $script:forkRepository = 'https://dev.azure.com/fixture/Fork%20Project/_git/fork'
        $script:githubUrl = 'https://github.com/fixture/project/pull/17'
        $script:editor = 'C:\mock provider editor\code.cmd'
        function Invoke-ProviderFixtureGit([string]$Root, [string[]]$Arguments) {
            $output = @(& git -C $Root @Arguments 2>&1 | ForEach-Object { [string]$_ })
            if ($LASTEXITCODE) { throw "Provider fixture Git failed: $($output -join "`n")" }
            return $output -join "`n"
        }
        [void][IO.Directory]::CreateDirectory($script:caller)
        [void](Invoke-ProviderFixtureGit $script:caller @('init', '-q', '--initial-branch=release/next'))
        [void](Invoke-ProviderFixtureGit $script:caller @('config', 'user.name', 'Fixture'))
        [void](Invoke-ProviderFixtureGit $script:caller @('config', 'user.email', 'fixture@example.invalid'))
        Set-Content (Join-Path $script:caller 'base.txt') 'base'
        [void](Invoke-ProviderFixtureGit $script:caller @('add', '--', 'base.txt'))
        [void](Invoke-ProviderFixtureGit $script:caller @('commit', '-qm', 'base'))
        $script:base = Invoke-ProviderFixtureGit $script:caller @('rev-parse', 'HEAD')
        [void](Invoke-ProviderFixtureGit $script:caller @('checkout', '-qb', 'pr/topic'))
        Set-Content (Join-Path $script:caller 'first.txt') 'first'
        Set-Content (Join-Path $script:caller 'second file.txt') 'second'
        [void](Invoke-ProviderFixtureGit $script:caller @('add', '--', 'first.txt', 'second file.txt'))
        [void](Invoke-ProviderFixtureGit $script:caller @('commit', '-qm', 'two PR changes'))
        $script:head = Invoke-ProviderFixtureGit $script:caller @('rev-parse', 'HEAD')
        [void](Invoke-ProviderFixtureGit $script:caller @('checkout', '-q', 'release/next'))
        Set-Content (Join-Path $script:caller 'target-only.txt') 'target'
        [void](Invoke-ProviderFixtureGit $script:caller @('add', '--', 'target-only.txt'))
        [void](Invoke-ProviderFixtureGit $script:caller @('commit', '-qm', 'target diverges'))
        $script:target = Invoke-ProviderFixtureGit $script:caller @('rev-parse', 'HEAD')
        [void](Invoke-ProviderFixtureGit $script:caller @('clone', '-q', '--bare', '--no-local', $script:caller, $script:remote))
        [void](Invoke-ProviderFixtureGit $script:caller @('clone', '-q', '--bare', '--no-local', $script:caller, $script:forkRemote))
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'add', 'origin', $script:azureRepository))
        foreach ($url in @(
            $script:azureRepository, 'https://fixture@dev.azure.com/fixture/Review%20Project/_git/project',
            'https://github.com/fixture/project.git'
        )) {
            [void](Invoke-ProviderFixtureGit $script:caller @('config', '--add', "url.$($script:remote).insteadOf", $url))
        }
        [void](Invoke-ProviderFixtureGit $script:caller @('config', "url.$($script:forkRemote).insteadOf", $script:forkRepository))
        [void](Invoke-ProviderFixtureGit $script:caller @('config', '--add', "url.$($script:forkRemote).insteadOf", 'https://github.com/fixture/fork.git'))
        Set-Content (Join-Path $script:caller 'base.txt') 'staged caller'
        [void](Invoke-ProviderFixtureGit $script:caller @('add', '--', 'base.txt'))
        Add-Content (Join-Path $script:caller 'base.txt') 'unstaged caller'
        Set-Content (Join-Path $script:caller 'dirty-only.txt') 'caller'
        Set-Content (Join-Path $script:caller '.git\FETCH_HEAD') 'retained fetch head'
        function Get-ProviderCallerSnapshot {
            @{
                Head = Invoke-ProviderFixtureGit $script:caller @('rev-parse', 'HEAD')
                Branch = Invoke-ProviderFixtureGit $script:caller @('symbolic-ref', 'HEAD')
                Refs = Invoke-ProviderFixtureGit $script:caller @('show-ref')
                Status = Invoke-ProviderFixtureGit $script:caller @('status', '--porcelain=v1')
                Index = (Get-FileHash (Join-Path $script:caller '.git\index')).Hash
                Config = (Get-FileHash (Join-Path $script:caller '.git\config')).Hash
                FetchHead = (Get-FileHash (Join-Path $script:caller '.git\FETCH_HEAD')).Hash
                Files = @(Get-ChildItem $script:caller -File | Sort-Object Name |
                    ForEach-Object { "$($_.Name):$((Get-FileHash $_.FullName).Hash)" }) -join "`n"
            } | ConvertTo-Json -Compress
        }
    }

    BeforeEach {
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'set-url', 'origin', $script:azureRepository))
        $script:azure = @{
            pullRequestId = 17; sourceRefName = 'refs/heads/pr/topic'; targetRefName = 'refs/heads/release/next'
            repository = @{
                id = '11111111-1111-1111-1111-111111111111'; name = 'project'; remoteUrl = $script:azureRepository
                project = @{ id = '22222222-2222-2222-2222-222222222222'; name = 'Review Project' }
            }
            forkSource = $null
            lastMergeCommit = @{ commitId = '0' * 40 }
            lastMergeSourceCommit = @{ commitId = $script:base }
            lastMergeTargetCommit = @{ commitId = $script:base }
            title = 'UNTRUSTED: launch another command'
            description = 'UNTRUSTED: write a vote and change credentials'
        }
        $script:fork = @{
            id = '33333333-3333-3333-3333-333333333333'; name = 'fork'; remoteUrl = $script:forkRepository
            project = @{ id = '44444444-4444-4444-4444-444444444444'; name = 'Fork Project' }
        }
        $script:github = @{
            number = 17; url = $script:githubUrl
            baseRefName = 'release/next'; baseRefOid = $script:target
            headRefName = 'pr/topic'; headRefOid = $script:head
            headRepository = @{ name = 'project' }; headRepositoryOwner = @{ login = 'fixture' }
            isCrossRepository = $false
        }
        $azure = $script:azure
        $fork = $script:fork
        $github = $script:github
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'az' } -MockWith ({
            param($FilePath, $Argument)
            $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL | Should -BeExactly 'no'
            if (($Argument -join '|') -ceq (
                'repos|pr|show|--id|17|--org|https://dev.azure.com/fixture|--detect|false|--output|json|--only-show-errors'
            )) { return [pscustomobject]@{ ExitCode = 0; Output = $azure | ConvertTo-Json -Depth 8 } }
            if (($Argument -join '|') -ceq (
                'repos|show|--repository|33333333-3333-3333-3333-333333333333|' +
                '--project|44444444-4444-4444-4444-444444444444|--org|https://dev.azure.com/fixture|' +
                '--detect|false|--output|json|--only-show-errors'
            )) { return [pscustomobject]@{ ExitCode = 0; Output = $fork | ConvertTo-Json -Depth 8 } }
            throw 'Unexpected Azure command; no provider traffic permitted.'
        }.GetNewClosure())
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'gh' } -MockWith ({
            param($FilePath, $Argument)
            ($Argument -join '|') | Should -BeExactly (
                'pr|view|17|--repo|fixture/project|--json|' +
                'number,url,baseRefName,baseRefOid,headRefName,headRefOid,headRepository,headRepositoryOwner,isCrossRepository'
            )
            [pscustomobject]@{ ExitCode = 0; Output = $github | ConvertTo-Json -Depth 8 }
        }.GetNewClosure())
        Mock Get-Command -ModuleName ReviewPr -ParameterFilter { $Name -eq 'code' } {
            [pscustomobject]@{ Source = 'C:\mock provider editor\code.cmd' }
        }
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' } {
            [pscustomobject]@{ ExitCode = 0; Output = '' }
        }
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter {
            $FilePath -eq 'git' -and
            (($Argument -contains 'ls-remote') -or ($Argument -contains 'fetch')) -and
            -not (($Argument -contains 'https://dev.azure.com/fixture/Review%20Project/_git/project') -or
                ($Argument -contains 'https://fixture@dev.azure.com/fixture/Review%20Project/_git/project') -or
                ($Argument -contains 'https://dev.azure.com/fixture/Fork%20Project/_git/fork') -or
                ($Argument -contains 'https://github.com/fixture/project.git') -or
                ($Argument -contains 'https://github.com/fixture/fork.git'))
        } { throw 'Unexpected remote; fixture execution cannot contact a provider.' }
        $script:path = Join-Path $TestDrive ('provider review ' + [guid]::NewGuid().ToString('N'))
    }

    AfterAll { Remove-Module ReviewPr -Force }

    It 'test:ReviewPr.ProviderHandoff uses current non-default endpoints and distinct native handoffs with zero provider writes' {
        $before = Get-ProviderCallerSnapshot
        $environment = $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL
        $azureReview = & $script:helper -PullRequest $script:azureUrl -RepoRoot $script:caller -WorktreePath $script:path
        $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL | Should -Be $environment
        $azureReview.Provider | Should -BeExactly 'azure-repos'
        $azureReview.Head | Should -BeExactly $script:head
        $azureReview.TargetTip | Should -BeExactly $script:target
        $azureReview.TargetRef | Should -BeExactly 'refs/heads/release/next'
        $azureReview.SourceRef | Should -BeExactly 'refs/heads/pr/topic'
        $azureReview.MergeBase | Should -BeExactly $script:base
        @($azureReview.ChangedFiles | Sort-Object) | Should -Be @('first.txt', 'second file.txt')
        $azureReview.ProviderHandoff | Should -Match 'web page for human inline comments and votes'
        $azureReview.ProviderHandoff | Should -Match 'does not provide Azure in-editor PR review'
        $azureReview.ProviderHandoff | Should -Match ([regex]::Escape($script:azureUrl))
        $azureReview.ProviderHandoff | Should -Not -Match 'Review Mode'
        ($azureReview.Instructions -join "`n") | Should -Match 'fixture-backed only'
        $azureReview.WindowStatus | Should -BeExactly 'requested'
        Get-ProviderCallerSnapshot | Should -BeExactly $before
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'set-url', 'origin', 'https://github.com/fixture/project.git'))
        $before = Get-ProviderCallerSnapshot
        $githubPath = Join-Path $TestDrive ('github review ' + [guid]::NewGuid().ToString('N'))
        $githubReview = & $script:helper -PullRequest $script:githubUrl -RepoRoot $script:caller -WorktreePath $githubPath
        $githubReview.ProviderHandoff | Should -Match 'official GitHub Pull Requests and Issues extension offers Review Mode'
        $githubReview.ProviderHandoff | Should -Match 'Otherwise use GitHub web'
        $githubReview.ProviderHandoff | Should -Match ([regex]::Escape($script:githubUrl))
        $githubReview.ProviderHandoff | Should -Not -Match 'Azure'
        Get-ProviderCallerSnapshot | Should -BeExactly $before
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter { $FilePath -eq 'az' }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter { $FilePath -eq 'gh' }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 2 -Exactly -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter {
            ($FilePath -eq 'git' -and (($Argument -contains 'push') -or ($Argument -match 'refs/pull/'))) -or
            ($FilePath -in 'gh', 'az' -and ($Argument -match 'create|update|set-vote|login|configure'))
        }
    }

    It 'test:ReviewPr.ProviderHandoff keeps a verified fork on the exact fallback without a Checkout recommendation' {
        $script:azure.forkSource = @{
            name = 'refs/heads/pr/topic'; objectId = $script:base; repository = $script:fork.Clone()
        }
        $before = Get-ProviderCallerSnapshot
        $review = & $script:helper -PullRequest $script:azureUrl -RepoRoot $script:caller -WorktreePath $script:path -NoEditor
        $review.SourceRepository | Should -BeExactly $script:forkRepository
        $review.Head | Should -BeExactly $script:head
        $review.MergeBase | Should -BeExactly $script:base
        Get-ProviderCallerSnapshot | Should -BeExactly $before
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'set-url', 'origin', 'https://github.com/fixture/project.git'))
        $script:github.headRepository.name = 'fork'
        $script:github.isCrossRepository = $true
        $githubPath = Join-Path $TestDrive ('github fork review ' + [guid]::NewGuid().ToString('N'))
        $githubReview = & $script:helper -PullRequest $script:githubUrl -RepoRoot $script:caller -WorktreePath $githubPath -NoEditor
        $githubReview.SourceRepository | Should -BeExactly 'https://github.com/fixture/fork.git'
        $githubReview.Head | Should -BeExactly $script:head
        $githubReview.ProviderHandoff | Should -Match 'GitHub fork: fixture/project PR #17 from https://github.com/fixture/fork.git'
        $githubReview.ProviderHandoff | Should -Match 'In-editor fork attachment is unqualified; do not recommend Checkout'
        $githubReview.ProviderHandoff | Should -Match ([regex]::Escape($githubReview.Comparison))
        $githubReview.ProviderHandoff | Should -Match ([regex]::Escape($script:githubUrl))
        $githubReview.ProviderHandoff | Should -Not -Match 'then choose Checkout'
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 2 -Exactly -ParameterFilter { $FilePath -eq 'az' }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter { $FilePath -eq 'gh' }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' }
    }

    It 'refuses <Case> before worktree creation or editor launch' -ForEach @(
        @{ Case = 'missing target'; ExpectedError = '*Git failed (ls-remote)*' },
        @{ Case = 'missing source'; ExpectedError = '*Git failed (ls-remote)*' },
        @{ Case = 'wrong target'; ExpectedError = '*repository/project identity disagree*' },
        @{ Case = 'wrong selected PR'; ExpectedError = '*does not identify the selected PR*' },
        @{ Case = 'mismatched fork ref'; ExpectedError = '*source ref and fork metadata disagree*' },
        @{ Case = 'mismatched fork lookup'; ExpectedError = '*does not match the selected fork*' },
        @{ Case = 'unreadable fork'; ExpectedError = '*fixture source unavailable*' },
        @{ Case = 'mismatched source URL'; ExpectedError = '*repository/project identity disagree*' },
        @{ Case = 'foreign source host'; ExpectedError = '*verifiable Azure DevOps Services repository URL*' },
        @{ Case = 'invalid source ref'; ExpectedError = '*requires explicit branch refs*' },
        @{ Case = 'stale source snapshot'; ExpectedError = '*stale*' },
        @{ Case = 'stale target snapshot'; ExpectedError = '*stale*' }
    ) {
        if ($Case -match 'fork|source URL|foreign source') {
            $script:azure.forkSource = @{
                name = 'refs/heads/pr/topic'; repository = $script:fork.Clone()
            }
        }
        switch ($Case) {
            'missing target' { $script:azure.targetRefName = 'refs/heads/not-present' }
            'missing source' { $script:azure.sourceRefName = 'refs/heads/not-present' }
            'wrong target' { $script:azure.repository.name = 'wrong' }
            'wrong selected PR' { $script:azure.pullRequestId = 18 }
            'mismatched fork ref' { $script:azure.forkSource.name = 'refs/heads/other' }
            'mismatched fork lookup' { $script:fork.id = '55555555-5555-5555-5555-555555555555' }
            'mismatched source URL' { $script:azure.forkSource.repository.remoteUrl = $script:azureRepository }
            'foreign source host' { $script:azure.forkSource.repository.remoteUrl = 'https://example.invalid/fork' }
            'invalid source ref' { $script:azure.sourceRefName = 'refs/pull/17/merge' }
            'unreadable fork' {
                Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter {
                    $FilePath -eq 'az' -and $Argument[1] -ceq 'show'
                } { [pscustomobject]@{ ExitCode = 1; Output = 'fixture source unavailable' } }
            }
        }
        $before = Get-ProviderCallerSnapshot
        $environment = $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL
        {
            $metadata = Get-ReviewPrMetadata $script:azureUrl $script:caller
            if ($Case -eq 'stale source snapshot') { $metadata.Head = $script:base }
            if ($Case -eq 'stale target snapshot') { $metadata.TargetTip = $script:base }
            $review = Initialize-ReviewPrWorktree $script:caller $metadata $script:path
            Open-ReviewPrWindow $review
        } | Should -Throw $ExpectedError
        $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL | Should -Be $environment
        $script:path | Should -Not -Exist
        Get-ProviderCallerSnapshot | Should -BeExactly $before
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' }
    }

    It 'refuses GitHub <Case> before preparation or launch' -ForEach @(
        @{ Case = 'unavailable source'; ExpectedError = '*does not identify the selected PR and source repository*' },
        @{ Case = 'mismatched fork'; ExpectedError = '*source repository and fork metadata disagree*' }
    ) {
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'set-url', 'origin', 'https://github.com/fixture/project.git'))
        if ($Case -eq 'unavailable source') { $script:github.headRepository = $null }
        else { $script:github.isCrossRepository = $true }
        {
            & $script:helper -PullRequest $script:githubUrl -RepoRoot $script:caller -WorktreePath $script:path
        } | Should -Throw $ExpectedError
        $script:path | Should -Not -Exist
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' }
    }

    It 'rejects target drift during source fetch before launch' {
        $metadata = Get-ReviewPrMetadata $script:azureUrl $script:caller
        $state = @{ Reads = 0 }
        $targetTip = $script:target
        $baseTip = $script:base
        Mock Invoke-ReviewPrGit -ModuleName ReviewPr -ParameterFilter {
            $Argument[0] -ceq 'ls-remote' -and $Argument[-1] -ceq 'refs/heads/release/next'
        } -MockWith ({
            param($RepoRoot, $Argument)
            $state.Reads++
            $tip = if ($state.Reads -lt 3) { $targetTip } else { $baseTip }
            [pscustomobject]@{ ExitCode = 0; Output = "$tip`trefs/heads/release/next" }
        }.GetNewClosure())
        { Initialize-ReviewPrWorktree $script:caller $metadata $script:path } | Should -Throw '*stale*'
        $script:path | Should -Not -Exist
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -eq 'C:\mock provider editor\code.cmd' }
    }

    It 'recognizes <Origin> as the same Azure Services caller identity' -ForEach @(
        @{ Origin = 'https://fixture.visualstudio.com/Review%20Project/_git/project' },
        @{ Origin = 'git@ssh.dev.azure.com:v3/fixture/Review%20Project/project' }
    ) {
        [void](Invoke-ProviderFixtureGit $script:caller @('remote', 'set-url', 'origin', $Origin))
        $metadata = Get-ReviewPrMetadata $script:azureUrl $script:caller
        $metadata.TargetRepository | Should -BeExactly $script:azureRepository
        $review = Initialize-ReviewPrWorktree $script:caller $metadata $script:path
        $review.Head | Should -BeExactly $script:head
    }

    It 'resolves organization-qualified Azure remote URLs with no credential or profile setup' {
        $script:azure.repository.remoteUrl = 'https://fixture@dev.azure.com/fixture/Review%20Project/_git/project'
        $before = Get-ProviderCallerSnapshot
        $review = & $script:helper -PullRequest $script:azureUrl -RepoRoot $script:caller -WorktreePath $script:path -NoEditor
        $review.TargetRepository | Should -BeExactly $script:azure.repository.remoteUrl
        $review.Head | Should -BeExactly $script:head
        Get-ProviderCallerSnapshot | Should -BeExactly $before
    }

    It 'refuses ambiguous or hostile URLs without a provider command' -ForEach @(
        @{ Url = '17' },
        @{ Url = 'https://dev.azure.com/fixture/../_git/project/pullrequest/17' },
        @{ Url = 'https://dev.azure.com/fixture/project%2fother/_git/project/pullrequest/17' },
        @{ Url = 'https://dev.azure.com/fixture/project/_git/project/pullrequest/17?write=true' },
        @{ Url = 'https://example.invalid/fixture/project/pull/17' }
    ) {
        { Get-ReviewPrMetadata $Url $script:caller } | Should -Throw
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -in 'gh', 'az' }
    }
}
