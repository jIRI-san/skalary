#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'exact local PR comparison' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $script:repoRoot 'scripts\skalary\ReviewPr.psm1') -Force
        $script:source = Join-Path $TestDrive 'source'
        $script:remote = Join-Path $TestDrive 'local remote.git'
        $script:caller = Join-Path $TestDrive 'dirty caller'
        function Invoke-FixtureGit([string]$Root, [string[]]$Arguments) {
            $output = @(& git -C $Root @Arguments 2>&1 | ForEach-Object { [string]$_ })
            if ($LASTEXITCODE) { throw "Fixture Git failed: $($output -join "`n")" }
            return $output -join "`n"
        }
        [void][IO.Directory]::CreateDirectory($script:source)
        [void](Invoke-FixtureGit $script:source @('init', '-q', '--initial-branch=main'))
        [void](Invoke-FixtureGit $script:source @('config', 'user.name', 'Fixture'))
        [void](Invoke-FixtureGit $script:source @('config', 'user.email', 'fixture@example.invalid'))
        [void](Invoke-FixtureGit $script:source @('config', 'core.autocrlf', 'false'))
        Set-Content (Join-Path $script:source 'common.txt') 'common'
        Set-Content (Join-Path $script:source '.gitattributes') '*.txt filter=inert'
        [void](Invoke-FixtureGit $script:source @('add', '--', 'common.txt', '.gitattributes'))
        [void](Invoke-FixtureGit $script:source @('commit', '-qm', 'common'))
        $script:base = Invoke-FixtureGit $script:source @('rev-parse', 'HEAD')
        [void](Invoke-FixtureGit $script:source @('branch', 'release/next'))
        [void](Invoke-FixtureGit $script:source @('checkout', '-qb', 'pr/topic'))
        Set-Content (Join-Path $script:source 'first PR file.txt') 'first'
        Set-Content (Join-Path $script:source 'second.txt') 'second'
        [void](Invoke-FixtureGit $script:source @('add', '--', 'first PR file.txt', 'second.txt'))
        [void](Invoke-FixtureGit $script:source @('commit', '-qm', 'two PR files'))
        $script:head = Invoke-FixtureGit $script:source @('rev-parse', 'HEAD')
        [void](Invoke-FixtureGit $script:source @('checkout', '-q', 'release/next'))
        Set-Content (Join-Path $script:source 'target-only.txt') 'target only'
        [void](Invoke-FixtureGit $script:source @('add', '--', 'target-only.txt'))
        [void](Invoke-FixtureGit $script:source @('commit', '-qm', 'target diverges'))
        $script:target = Invoke-FixtureGit $script:source @('rev-parse', 'HEAD')
        [void](Invoke-FixtureGit $script:source @('clone', '-q', '--bare', '--no-local', $script:source, $script:remote))
        [void](Invoke-FixtureGit $script:source @(
            'clone', '-q', '--single-branch', '--branch', 'release/next', $script:remote, $script:caller
        ))
        [void](Invoke-FixtureGit $script:caller @('remote', 'set-url', 'origin', 'https://github.com/fixture/project.git'))
        [void](Invoke-FixtureGit $script:caller @(
            'config', "url.$($script:remote).insteadOf", 'https://github.com/fixture/project.git'
        ))
        Set-Content (Join-Path $script:caller 'common.txt') 'staged caller'
        [void](Invoke-FixtureGit $script:caller @('add', '--', 'common.txt'))
        Add-Content (Join-Path $script:caller 'common.txt') 'unstaged caller'
        Set-Content (Join-Path $script:caller 'untracked.txt') 'caller only'
        $script:fetchHead = Join-Path $script:caller '.git\FETCH_HEAD'
        Set-Content $script:fetchHead 'preserve FETCH_HEAD'
        $script:metadataJson = @{
            number = 17; url = 'https://github.com/fixture/project/pull/17'
            baseRefName = 'release/next'; baseRefOid = $script:target
            headRefName = 'pr/topic'; headRefOid = $script:head
            headRepository = @{ name = 'project' }; headRepositoryOwner = @{ login = 'fixture' }
            isCrossRepository = $false
        } | ConvertTo-Json -Depth 4
        function Get-CallerSnapshot {
            @{
                Head = Invoke-FixtureGit $script:caller @('rev-parse', 'HEAD')
                Branch = Invoke-FixtureGit $script:caller @('symbolic-ref', 'HEAD')
                Refs = Invoke-FixtureGit $script:caller @('show-ref')
                Status = Invoke-FixtureGit $script:caller @(
                    '-c', 'filter.inert.process=', '-c', 'filter.inert.required=false',
                    'status', '--porcelain=v1', '--untracked-files=all'
                )
                Index = (Get-FileHash (Join-Path $script:caller '.git\index')).Hash
                Config = (Get-FileHash (Join-Path $script:caller '.git\config')).Hash
                Files = @(Get-ChildItem $script:caller -File | Sort-Object Name |
                    ForEach-Object { "$($_.Name):$((Get-FileHash $_.FullName).Hash)" }) -join "`n"
                FetchHead = (Get-FileHash $script:fetchHead).Hash
            } | ConvertTo-Json -Compress
        }
    }

    BeforeEach {
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'gh' } {
            [pscustomobject]@{ ExitCode = 0; Output = $script:metadataJson }
        }
        $script:metadata = Get-ReviewPrGitHubMetadata 'https://github.com/fixture/project/pull/17'
        $script:path = Join-Path $TestDrive ('review folder ' + [guid]::NewGuid().ToString('N'))
    }

    AfterAll { Remove-Module ReviewPr -Force }

    It 'test:ReviewPr.ExactLocalComparison isolates the two-file PR delta from a diverged non-main target and dirty caller' {
        $before = Get-CallerSnapshot
        $review = Initialize-ReviewPrWorktree $script:caller $script:metadata $script:path
        $review.Head | Should -BeExactly $script:head
        $review.TargetRef | Should -BeExactly 'refs/heads/release/next'
        $review.TargetTip | Should -BeExactly $script:target
        $review.MergeBase | Should -BeExactly $script:base
        $review.MergeBase | Should -Not -Be $review.TargetTip
        @($review.ChangedFiles | Sort-Object) | Should -Be @('first PR file.txt', 'second.txt')
        (Invoke-FixtureGit $script:path @('rev-parse', 'HEAD')) | Should -BeExactly $script:head
        @(& git -C $script:path symbolic-ref -q HEAD) | Should -BeNullOrEmpty
        $LASTEXITCODE | Should -Be 1
        (Invoke-FixtureGit $script:path @('status', '--porcelain=v1')) | Should -BeNullOrEmpty
        Join-Path $script:path 'target-only.txt' | Should -Not -Exist
        Join-Path $script:path 'untracked.txt' | Should -Not -Exist
        $explicit = Invoke-FixtureGit $script:path @('diff', '--name-only', $review.MergeBase, $review.Head, '--')
        $triple = Invoke-FixtureGit $script:path @('diff', '--name-only', "$($review.TargetTip)...$($review.Head)", '--')
        $explicit | Should -BeExactly $triple
        (Invoke-FixtureGit $script:path @('diff', '--name-only', $review.TargetTip, $review.Head, '--')) |
            Should -Match 'target-only.txt'
        $review.Comparison | Should -BeExactly (
            "git -C '$($script:path)' diff --no-ext-diff --no-textconv $($script:base) $($script:head) --"
        )
        $review.ThreeDotComparison | Should -BeExactly (
            "git -C '$($script:path)' diff --no-ext-diff --no-textconv $($script:target)...$($script:head) --"
        )
        ($review.Instructions -join "`n") | Should -Match 'inferred endpoints match'
        ($review.Instructions -join "`n") | Should -Match 'plain target-tip diff is different'
        Get-CallerSnapshot | Should -BeExactly $before
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter {
            $FilePath -eq 'gh' -and ($Argument -join '|') -eq (
                'pr|view|17|--repo|fixture/project|--json|' +
                'number,url,baseRefName,baseRefOid,headRefName,headRefOid,headRepository,headRepositoryOwner,isCrossRepository'
            )
        }
    }

    It 'refuses <Case> before creating a worktree' -ForEach @(
        @{ Case = 'stale head' }, @{ Case = 'missing target' }, @{ Case = 'wrong repository' },
        @{ Case = 'path collision' }, @{ Case = 'ambiguous merge base' }
    ) {
        switch ($Case) {
            'stale head' { $script:metadata.Head = '0' * 40 }
            'missing target' { $script:metadata.TargetRef = 'refs/heads/not-present' }
            'wrong repository' { $script:metadata.TargetRepository = 'https://github.com/other/project.git' }
            'path collision' {
                [void][IO.Directory]::CreateDirectory($script:path)
                Set-Content (Join-Path $script:path 'keep.txt') 'keep'
            }
            'ambiguous merge base' {
                Mock Invoke-ReviewPrGit -ModuleName ReviewPr -ParameterFilter { $Argument[0] -eq 'merge-base' } {
                    [pscustomobject]@{ ExitCode = 0; Output = "$($script:base)`n$('1' * 40)" }
                }
            }
        }
        $before = Get-CallerSnapshot
        { Initialize-ReviewPrWorktree $script:caller $script:metadata $script:path } | Should -Throw
        Get-CallerSnapshot | Should -BeExactly $before
        if ($Case -eq 'path collision') {
            Get-Content (Join-Path $script:path 'keep.txt') | Should -BeExactly 'keep'
        } else { $script:path | Should -Not -Exist }
    }

    It 'checks out committed bytes without executing configured hooks or required filters' {
        $hooks = Join-Path $TestDrive 'inert hooks'
        [void][IO.Directory]::CreateDirectory($hooks)
        Set-Content (Join-Path $hooks 'post-checkout') "#!/bin/sh`nexit 99"
        [void](Invoke-FixtureGit $script:caller @('config', 'core.hooksPath', $hooks))
        [void](Invoke-FixtureGit $script:caller @('config', 'filter.inert.smudge', 'must-not-run'))
        [void](Invoke-FixtureGit $script:caller @('config', 'filter.inert.process', 'must-not-run'))
        [void](Invoke-FixtureGit $script:caller @('config', 'filter.inert.required', 'true'))
        try {
            $before = Get-CallerSnapshot
            $review = Initialize-ReviewPrWorktree $script:caller $script:metadata $script:path
            Get-Content (Join-Path $review.WorktreePath 'first PR file.txt') | Should -BeExactly 'first'
            Get-CallerSnapshot | Should -BeExactly $before
            ($review.Instructions -join "`n") | Should -Match 'remain their committed bytes'
        } finally {
            [void](Invoke-FixtureGit $script:caller @('config', '--unset', 'core.hooksPath'))
            [void](Invoke-FixtureGit $script:caller @('config', '--remove-section', 'filter.inert'))
        }
    }

    It 'refuses ambiguous selection without reading provider metadata' {
        { Get-ReviewPrGitHubMetadata '17' } | Should -Throw '*explicit GitHub PR URL*'
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter { $FilePath -eq 'gh' }
    }
}
