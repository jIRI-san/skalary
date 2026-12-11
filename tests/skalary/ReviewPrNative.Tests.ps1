#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native review-pr local launch' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:plugins = Join-Path $TestDrive 'native source layout'
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $script:plugins -Name code-review
        $catalog = Get-Content (Join-Path $script:repoRoot '.github\plugin\marketplace.json') -Raw | ConvertFrom-Json
        $entry = @($catalog.plugins | Where-Object name -CEQ 'code-review')
        $entry.Count | Should -Be 1
        $entry[0].source | Should -BeExactly 'plugins/code-review'
        $manifest = Get-Content (Join-Path $script:plugins 'code-review\plugin.json') -Raw | ConvertFrom-Json
        $manifest.files.src | Should -Contain 'skills/review-pr/SKILL.md'
        $script:helper = Join-Path $script:plugins 'code-review\skills\review-pr\scripts\Prepare-ReviewPr.ps1'
        Import-Module (Join-Path (Split-Path $script:helper) 'ReviewPr.psm1') -Force
        $script:caller = Join-Path $TestDrive 'native consumer'
        $script:remote = Join-Path $TestDrive 'native remote.git'
        [void][IO.Directory]::CreateDirectory($script:caller)
        git -C $script:caller init -q --initial-branch=release/next
        git -C $script:caller config user.name Fixture
        git -C $script:caller config user.email fixture@example.invalid
        Set-Content (Join-Path $script:caller 'base.txt') 'base'
        git -C $script:caller add -- base.txt
        git -C $script:caller commit -qm base
        $script:base = git -C $script:caller rev-parse HEAD
        git -C $script:caller checkout -qb pr/topic
        Set-Content (Join-Path $script:caller 'change.txt') 'change'
        Set-Content (Join-Path $script:caller 'second change.txt') 'second change'
        git -C $script:caller add -- change.txt 'second change.txt'
        git -C $script:caller commit -qm change
        $script:head = git -C $script:caller rev-parse HEAD
        git -C $script:caller checkout -q release/next
        Set-Content (Join-Path $script:caller 'target-only.txt') 'target'
        git -C $script:caller add -- target-only.txt
        git -C $script:caller commit -qm 'target diverges'
        $script:target = git -C $script:caller rev-parse HEAD
        git -C $script:caller clone -q --bare --no-local $script:caller $script:remote
        git -C $script:caller remote add origin https://github.com/fixture/project.git
        git -C $script:caller config "url.$($script:remote).insteadOf" https://github.com/fixture/project.git
        if ($LASTEXITCODE) { throw 'Native Git fixture setup failed.' }
        Set-Content (Join-Path $script:caller 'caller-only.txt') 'dirty caller'
        $script:metadataJson = @{
            number = 17; url = 'https://github.com/fixture/project/pull/17'
            baseRefName = 'release/next'; baseRefOid = $script:target
            headRefName = 'pr/topic'; headRefOid = $script:head
            headRepository = @{ name = 'project' }; headRepositoryOwner = @{ login = 'fixture' }
            isCrossRepository = $false
        } | ConvertTo-Json -Depth 4
    }

    BeforeEach {
        $response = $script:metadataJson
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'gh' } -MockWith ({
            [pscustomobject]@{ ExitCode = 0; Output = $response }
        }.GetNewClosure())
        $script:path = Join-Path $TestDrive ('review with spaces ' + [guid]::NewGuid().ToString('N'))
    }

    AfterAll { Remove-Module ReviewPr -Force }

    It 'test:ReviewPr.NativeLaunch selects one discovered application and binds a fresh folder as one new-window argument' {
        Mock Get-Command -ModuleName ReviewPr -ParameterFilter { $Name -eq 'code' } {
            [pscustomobject]@{ Source = 'C:\mock editor with spaces\code.cmd' }
            [pscustomobject]@{ Source = 'C:\mock editor with spaces\code' }
        }
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter {
            $FilePath -eq 'C:\mock editor with spaces\code.cmd'
        } { [pscustomobject]@{ ExitCode = 0; Output = '' } }
        $skill = Get-Content (Join-Path $script:plugins 'code-review\skills\review-pr\SKILL.md') -Raw
        $skill | Should -Match 'name: review-pr'
        $skill | Should -Match 'source layout'
        $skill | Should -Match 'not a consumer path'
        $review = & $script:helper -PullRequest 'https://github.com/fixture/project/pull/17' `
            -RepoRoot $script:caller -WorktreePath $script:path
        $review.WorktreePath | Should -BeExactly $script:path
        $review.Head | Should -BeExactly $script:head
        $review.TargetTip | Should -BeExactly $script:target
        $review.MergeBase | Should -BeExactly $script:base
        @($review.ChangedFiles | Sort-Object) | Should -Be @('change.txt', 'second change.txt')
        Join-Path $review.WorktreePath 'target-only.txt' | Should -Not -Exist
        Join-Path $review.WorktreePath 'caller-only.txt' | Should -Not -Exist
        Get-Content (Join-Path $script:caller 'caller-only.txt') | Should -BeExactly 'dirty caller'
        $review.WindowStatus | Should -BeExactly 'requested'
        $review.WindowDetail | Should -Match 'requires a human desktop check'
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter {
            $FilePath -eq 'C:\mock editor with spaces\code.cmd' -and
            $Argument.Count -eq 2 -and $Argument[0] -ceq '--new-window' -and $Argument[1] -ceq $script:path
        }
        Join-Path $script:caller '.github\skills' | Should -Not -Exist
        (Get-Module ReviewPr).Path | Should -BeExactly (Join-Path (Split-Path $script:helper) 'ReviewPr.psm1')
    }

    It 'test:ReviewPr.InEditorHandoff supplies gated Checkout and pinned identity without claiming attachment' {
        Mock Get-Command -ModuleName ReviewPr -ParameterFilter { $Name -eq 'code' } {
            [pscustomobject]@{ Source = 'mock-editor' }
        }
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'mock-editor' } {
            [pscustomobject]@{ ExitCode = 0; Output = '' }
        }
        $refs = git -C $script:caller show-ref
        $config = (Get-FileHash (Join-Path $script:caller '.git\config')).Hash
        $review = & $script:helper -PullRequest 'https://github.com/fixture/project/pull/17' `
            -RepoRoot $script:caller -WorktreePath $script:path
        $review.WindowStatus | Should -BeExactly 'requested'
        $review.ProviderHandoff | Should -Match 'fixture/project PR #17'
        $review.ProviderHandoff | Should -Match "pinned head: $($script:head)"
        $review.ProviderHandoff | Should -Match 'Attachment and authentication are unverified, independently of WindowStatus'
        $review.ProviderHandoff | Should -Match 'open same-repository PR'
        $review.ProviderHandoff | Should -Match 'Before Checkout.*extension version.*shared refs/config and hooks/filters'
        $review.ProviderHandoff | Should -Match 'per-command and are not inherited by the extension'
        $review.ProviderHandoff | Should -Match 'If effects are unknown.*do not try Checkout against caller-shared state'
        $review.ProviderHandoff | Should -Match 'Only if desktop evidence proves a local ref necessary.*fresh review-owned branch'
        $review.ProviderHandoff | Should -Match 'Only after those preconditions hold.*Pull Requests view, then choose Checkout'
        $review.ProviderHandoff | Should -Match ([regex]::Escape("git -C '$($script:path)' rev-parse HEAD and require $($script:head)"))
        $review.ProviderHandoff | Should -Match 'Only after identity matches.*inline comment editor.*review submission controls'
        $review.ProviderHandoff | Should -Match 'Missing editor/extension/authentication, failed Checkout, wrong head, unrecognized repository or missing controls leaves attachment unqualified'
        $review.ProviderHandoff | Should -Match 'Otherwise use GitHub web: https://github.com/fixture/project/pull/17'
        $review.ProviderHandoff | Should -Match ([regex]::Escape($review.Comparison))
        ($review.Instructions -join "`n") | Should -Match ([regex]::Escape($review.ProviderHandoff))
        (git -C $script:path rev-parse HEAD) | Should -BeExactly $script:head
        @(& git -C $script:path symbolic-ref -q HEAD) | Should -BeNullOrEmpty
        $LASTEXITCODE | Should -Be 1
        (git -C $script:caller show-ref) | Should -Be $refs
        (Get-FileHash (Join-Path $script:caller '.git\config')).Hash | Should -BeExactly $config
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter {
            $FilePath -eq 'mock-editor' -and $Argument.Count -eq 2 -and
            $Argument[0] -ceq '--new-window' -and $Argument[1] -ceq $script:path
        }
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter {
            ($FilePath -eq 'gh' -and $Argument[1] -cne 'view') -or
            ($FilePath -eq 'git' -and ($Argument -contains 'checkout' -or $Argument -contains 'branch' -or $Argument -contains 'push'))
        }
    }

    It 'test:ReviewPr.InEditorHandoff retains the fallback when no editor is available' {
        Mock Get-Command -ModuleName ReviewPr -ParameterFilter { $Name -eq 'code' } { $null }
        $review = & $script:helper -PullRequest 'https://github.com/fixture/project/pull/17' `
            -RepoRoot $script:caller -WorktreePath $script:path
        $review.WorktreePath | Should -Exist
        $review.WindowStatus | Should -BeExactly 'unavailable'
        $review.WindowDetail | Should -Match 'no window opened'
        $review.Comparison | Should -Match "$($script:base) $($script:head)"
        $review.ThreeDotComparison | Should -Match "$($script:target)\.\.\.$($script:head)"
        $review.ProviderHandoff | Should -Match 'Attachment and authentication are unverified'
        $review.ProviderHandoff | Should -Match ([regex]::Escape($review.Comparison))
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 0 -Exactly -ParameterFilter { $FilePath -ne 'gh' -and $FilePath -ne 'git' }
    }

    It 'test:ReviewPr.InEditorHandoff reports a failed or explicitly headless handoff without claiming attachment' {
        Mock Get-Command -ModuleName ReviewPr -ParameterFilter { $Name -eq 'code' } {
            [pscustomobject]@{ Source = 'mock-editor' }
        }
        Mock Invoke-ReviewPrCommand -ModuleName ReviewPr -ParameterFilter { $FilePath -eq 'mock-editor' } {
            [pscustomobject]@{ ExitCode = 9; Output = 'fixture launch failure' }
        }
        $review = & $script:helper -PullRequest 'https://github.com/fixture/project/pull/17' `
            -RepoRoot $script:caller -WorktreePath $script:path
        $review.WindowStatus | Should -BeExactly 'failed'
        $review.WindowDetail | Should -Match 'fixture launch failure'
        $review.WorktreePath | Should -Exist
        $review.ProviderHandoff | Should -Match 'Attachment and authentication are unverified'
        $review.ProviderHandoff | Should -Match ([regex]::Escape($review.Comparison))
        $headless = Open-ReviewPrWindow -Review $review -NoEditor
        $headless.WindowStatus | Should -BeExactly 'not-requested'
        $headless.WindowDetail | Should -Match 'headless'
        $headless.ProviderHandoff | Should -Match 'Attachment and authentication are unverified'
        Should -Invoke Invoke-ReviewPrCommand -ModuleName ReviewPr -Times 1 -Exactly -ParameterFilter { $FilePath -eq 'mock-editor' }
    }
}
