#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native Wiki Overview' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        . (Join-Path $PSScriptRoot 'fixtures\PersonalWikiOverviewFixture.ps1')
        $native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $native -Name 'personal-wiki'
        $package = Join-Path $native 'personal-wiki'
        $wiki = Join-Path $package 'scripts\Invoke-PersonalWiki.ps1'
        $nodeFixture = Join-Path $PSScriptRoot 'fixtures\PersonalWikiOverviewFixture.mjs'
        $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
            Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
        }
        function Invoke-OverviewFixture([string]$Mode, $Fixture) {
            $env:COPILOT_HOME = $Fixture.Home
            $Fixture | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $fixturePath -Encoding utf8
            $result = & node $nodeFixture $Mode $package $sdkRoot $fixturePath 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($result -join "`n")
        }
    }

    BeforeEach {
        $original = $env:COPILOT_HOME
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $fixturePath = Join-Path $root 'input.json'
    }

    AfterEach { $env:COPILOT_HOME = $original }

    It 'test:PersonalWiki.OverviewCanvas browses scoped references as inert text and switches day and week with the exact dated brief' {
        Invoke-OverviewFixture 'browse' (New-PersonalWikiOverviewFixture $root $wiki)
    }

    It 'test:PersonalWiki.OverviewCanvas retains decisions across rehydrate for approved normal intake, without provider or record writes from the canvas' {
        $fixture = New-PersonalWikiOverviewFixture $root $wiki
        Invoke-OverviewFixture 'decide' $fixture
        $receipt = $fixture.Receipt
        $intake = & $wiki -Action ReceiveWorkIntake @receipt
        ($intake.Candidates | Where-Object Id -CEQ $fixture.UncertainId).State | Should -BeExactly 'eligible'
        ($intake.Candidates | Where-Object Id -CEQ $fixture.DeniedId).State | Should -BeExactly 'dismissed'
        ($intake.Candidates | Where-Object Id -CEQ $fixture.ConfirmedId).SelectedTopicId | Should -BeExactly $fixture.WorkTopicId
        Test-Path -LiteralPath (Join-Path $fixture.Work 'tasks') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $fixture.Work 'ideas') | Should -BeFalse
        @(Get-ChildItem (Join-Path $fixture.Work 'topics') -Recurse -Filter 'meeting-*.md').Count | Should -Be 0
        { & $wiki -Action WriteMeetingRecords @receipt -CandidateId $fixture.UncertainId -TopicId $fixture.WorkTopicId `
                -RecordJson (ConvertTo-Json -InputObject $fixture.Draft -Depth 10) } | Should -Throw '*does not match*'
        $filed = & $wiki -Action WriteMeetingRecords @receipt -CandidateId $fixture.ConfirmedId `
            -RecordJson (ConvertTo-Json -InputObject $fixture.Draft -Depth 10)
        $filed.Status | Should -BeExactly 'filed'
        Split-Path -Leaf (Split-Path -Parent $filed.NotePath) | Should -BeExactly $fixture.WorkTopicId
        Get-Content -LiteralPath $filed.NotePath -Raw | Should -Match '\[Source\]'
        Invoke-OverviewFixture 'filed' $fixture
    }

    It 'test:PersonalWiki.OverviewCanvas blocks stale evidence and switched or replaced vaults without writes' {
        Invoke-OverviewFixture 'stale' (New-PersonalWikiOverviewFixture $root $wiki)
    }

    It 'test:PersonalWiki.TaskEditing changes only the selected Markdown row and refuses stale or work-scope writes' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        $personal = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed
        $work = & $wiki -Action SetConfig -Scope Work -WorkScopeApproved -VaultPath (Join-Path $root 'work') -Mode Setup -Confirmed
        $markdown = "# Test task list`r`n- [ ] First task (Due: 2025-11-06)`n- [ ] Second task`r`n- [x] Existing done"
        foreach ($vault in @($personal, $work)) {
            $dir = Join-Path $vault.VaultRoot 'tasks'
            [void][IO.Directory]::CreateDirectory($dir)
            [IO.File]::WriteAllText((Join-Path $dir 'my tasks.md'), $markdown, [Text.UTF8Encoding]::new($true))
        }
        Invoke-OverviewFixture 'taskEdits' @{
            Home = $env:COPILOT_HOME; WorkKey = (& $wiki -Action ShowConfig -Scope Work).VaultKey
            TaskPath = Join-Path $personal.VaultRoot 'tasks' 'my tasks.md'
            WorkTaskPath = Join-Path $work.VaultRoot 'tasks' 'my tasks.md'
        }
    }

    It 'test:PersonalWiki.DocumentEditing updates selected personal topic and reference headers without overwriting other Markdown' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        $personal = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed
        $work = & $wiki -Action SetConfig -Scope Work -WorkScopeApproved -VaultPath (Join-Path $root 'work') -Mode Setup -Confirmed
        $workMatch = @{ Scope = 'Work'; WorkScopeApproved = $true; ExpectedVaultRoot = $work.VaultRoot; ExpectedVaultId = $work.VaultId }
        $workTopic = & $wiki -Action NewTopic @workMatch -Title 'Work topic'
        $project = & $wiki -Action NewTopic -Title 'Project' -Aliases 'Taken'
        $other = & $wiki -Action NewTopic -Title 'Other project'
        $note = & $wiki -Action Capture -ExpectedVaultRoot $personal.VaultRoot -ExpectedVaultId $personal.VaultId `
            -Url 'https://example.org/guide?view=full&sort=recent' -Summary 'Original summary' -ProjectId $project.Id -TopicPath 'Guides'
        $topicPath = Join-Path (Split-Path -Parent $note.Path) 'index.md'
        $body = [IO.File]::ReadAllText($note.Path).Replace("`n", "`r`n") + "`n## Extra Markdown`nKeep this."
        [IO.File]::WriteAllText($note.Path, $body, [Text.UTF8Encoding]::new($true))
        Invoke-OverviewFixture 'documentEdits' @{
            Home = $env:COPILOT_HOME; OtherTopicId = $other.Id; TopicId = $note.TopicId
            TopicPath = $topicPath; NotePath = $note.Path
            NoteId = 'ref-' + ((Split-Path -LeafBase $note.Path) -split '-')[-1]
            PersonalKey = (& $wiki -Action ShowConfig).VaultKey
            WorkKey = (& $wiki -Action ShowConfig -Scope Work).VaultKey
            WorkTopicId = $workTopic.Id; WorkTopicPath = $workTopic.Path
        }
    }

    It 'test:PersonalWiki.ProjectTree files an explicit four-level path and opens its note without crossing projects' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed | Out-Null
        $atlas = & $wiki -Action NewTopic -Title 'Atlas' -Description 'Portal engineering.'
        $borealis = & $wiki -Action NewTopic -Title 'Borealis'
        & $wiki -Action NewTopic -Title 'Cygnus' | Out-Null
        $path = @('API', 'Authentication', 'Tokens')
        $inspection = & $wiki -Action InspectCapture -Url 'https://example.org/atlas/tokens'
        $binding = @{ ExpectedVaultRoot = $inspection.VaultRoot; ExpectedVaultId = $inspection.VaultId }
        $other = & $wiki -Action Capture @binding -Url 'https://example.net/borealis/tokens' -Summary 'Borealis reference' `
            -ProjectId $borealis.Id -TopicPath $path
        $capture = & $wiki -Action Capture @binding -Url $inspection.SourceUrl -Summary 'Atlas reference' `
            -ProjectId $atlas.Id -TopicPath $path
        $capture.Status | Should -BeExactly 'filed'
        $capture.TopicId | Should -Not -Be $other.TopicId
        Split-Path -Parent $capture.Path | Should -BeExactly (Join-Path $inspection.VaultRoot 'topics' $capture.TopicId)
        $reused = & $wiki -Action Capture @binding -Url 'https://example.org/atlas/api' -Summary 'Atlas API reference' `
            -ProjectId $atlas.Id -TopicPath 'api'
        $catalog = @(& $wiki -Action ListTopics)
        $atlasApi = $catalog | Where-Object ParentId -CEQ $atlas.Id
        $reused.TopicId | Should -BeExactly $atlasApi.Id
        $catalog.Count | Should -Be 9

        $duplicate = & $wiki -Action Capture @binding -Url $inspection.SourceUrl -Summary 'Do not rewrite' `
            -ProjectId $atlas.Id -TopicPath 'Do not create'
        $duplicate.Status | Should -BeExactly 'duplicate'
        $duplicate.Path | Should -BeExactly $capture.Path
        $guard = $binding + @{ Url = 'https://example.org/guard'; Summary = 'Must not be filed' }
        { & $wiki -Action Capture @guard -ProjectId $atlas.Id -TopicPath 'Missing','Too','Many','Levels' } |
            Should -Throw '*first topic level*'
        { & $wiki -Action Capture @guard -ProjectId $atlas.Id -TopicPath 'Missing',' ' } |
            Should -Throw '*must have a name*'
        { & $wiki -Action Capture @guard -ProjectId $atlasApi.Id -TopicPath 'Missing' } |
            Should -Throw '*existing project root*'
        { & $wiki -Action Capture @guard -ProjectId 'topic-missing-00000000' -TopicPath 'Missing' } |
            Should -Throw '*was not found*'
        { & $wiki -Action Capture -ExpectedVaultRoot $inspection.VaultRoot -ExpectedVaultId ('a' * 32) `
                -Url $guard.Url -Summary $guard.Summary -ProjectId $atlas.Id -TopicPath 'Missing' } |
            Should -Throw '*vault changed*'
        (& $wiki -Action Capture @binding -Url $guard.Url -Unreadable -ProjectId $atlas.Id -TopicPath 'Missing').Status |
            Should -BeExactly 'unreadable'
        @(& $wiki -Action ListTopics).Count | Should -Be $catalog.Count
        @(Get-ChildItem -LiteralPath $inspection.VaultRoot -Recurse -File -Filter 'ref-*.md').Count | Should -Be 3
        (& $wiki -Action Capture @binding -Url 'https://example.com/inbox' -Summary 'Unfiled reference').Status |
            Should -BeExactly 'inbox'
        Invoke-OverviewFixture 'tree' @{
            Home = $env:COPILOT_HOME; AtlasTopicId = $capture.TopicId
            BorealisTopicId = $other.TopicId
            PersonalKey = (& $wiki -Action ShowConfig).VaultKey
        }
    }
}
