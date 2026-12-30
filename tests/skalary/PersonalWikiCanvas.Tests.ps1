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
        function Invoke-OverviewFixture([string]$Mode) {
            $result = & node $nodeFixture $Mode $package $sdkRoot $fixturePath 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($result -join "`n")
        }
    }

    BeforeEach {
        $original = $env:COPILOT_HOME
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $fixture = New-PersonalWikiOverviewFixture $root $wiki
        $env:COPILOT_HOME = $fixture.Home
        $fixturePath = Join-Path $root 'input.json'
        $fixture | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $fixturePath -Encoding utf8
    }

    AfterEach { $env:COPILOT_HOME = $original }

    It 'test:PersonalWiki.OverviewCanvas browses scoped references as inert text and switches day and week with the exact dated brief' {
        Invoke-OverviewFixture 'browse'
    }

    It 'test:PersonalWiki.OverviewCanvas retains decisions across rehydrate for approved normal intake, without provider or record writes from the canvas' {
        Invoke-OverviewFixture 'decide'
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
        Invoke-OverviewFixture 'filed'
    }

    It 'test:PersonalWiki.OverviewCanvas blocks stale evidence and switched or replaced vaults without writes' {
        Invoke-OverviewFixture 'stale'
    }
}
