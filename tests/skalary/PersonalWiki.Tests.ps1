#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native personal wiki' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        $native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $native -Name 'personal-wiki'
        $wiki = Join-Path $native 'personal-wiki' 'scripts' 'Invoke-PersonalWiki.ps1'
        $fixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiCapture.json') -Raw |
            ConvertFrom-Json

        function Select-Wiki([string]$Path) {
            $preview = & $wiki -Action PreviewConfig -VaultPath $Path
            & $wiki -Action SetConfig -VaultPath $preview.VaultRoot -Mode $preview.Mode `
                -ExpectedVaultId $preview.VaultId -Confirmed
        }

        function Save-FixtureCapture($Inspection, [string]$Summary, [string]$TopicId, [switch]$Unreadable) {
            & $wiki -Action Capture -Url $Inspection.SourceUrl -ExpectedVaultRoot $Inspection.VaultRoot `
                -ExpectedVaultId $Inspection.VaultId -Summary $Summary -TopicId $TopicId -Unreadable:$Unreadable
        }
    }

    BeforeEach {
        $savedProfile = $env:USERPROFILE
        $savedHome = $env:HOME
        $savedCopilot = $env:COPILOT_HOME
        $profile = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $env:USERPROFILE = $profile
        $env:HOME = $profile
        $env:COPILOT_HOME = Join-Path $profile 'copilot-config'
    }

    AfterEach {
        $env:USERPROFILE = $savedProfile
        $env:HOME = $savedHome
        $env:COPILOT_HOME = $savedCopilot
    }

    It 'test:PersonalWiki.VaultConfig inspects and previews the default without writing, then uses it only after confirmation' {
        $unconfigured = & $wiki -Action ShowConfig
        $default = Join-Path $profile 'PersonalWiki'
        $unconfigured.Status | Should -BeExactly unconfigured
        $unconfigured.ProposedRoot | Should -BeExactly $default
        $proposal = & $wiki -Action PreviewConfig
        $proposal.VaultRoot | Should -BeExactly $default
        $proposal.Mode | Should -BeExactly Setup
        { & $wiki -Action SetConfig -VaultPath $default -Mode Setup } | Should -Throw '*confirm*'
        Test-Path -LiteralPath $profile | Should -BeFalse

        $selected = & $wiki -Action SetConfig -VaultPath $proposal.VaultRoot -Mode Setup -Confirmed
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        $original = Get-Content -LiteralPath $settings -Raw
        $current = & $wiki -Action ShowConfig
        $current.VaultRoot | Should -BeExactly $default
        $current.VaultId | Should -BeExactly $selected.VaultId
        Get-Content -LiteralPath $settings -Raw | Should -BeExactly $original
    }

    It 'test:PersonalWiki.VaultConfig sets up an empty custom root, switches without migration, and attaches it again' {
        $first = Join-Path $profile 'first vault'
        $second = Join-Path $profile 'second vault'
        [void][IO.Directory]::CreateDirectory($first)
        $original = Select-Wiki $first
        $oldTopic = & $wiki -Action NewTopic -Title 'Original topic'
        $oldText = Get-Content -LiteralPath $oldTopic.Path -Raw
        $pending = & $wiki -Action InspectCapture -Url $fixture.clear.url

        $switched = Select-Wiki $second
        $switched.VaultId | Should -Not -Be $original.VaultId
        { Save-FixtureCapture $pending $fixture.clear.summary $oldTopic.Id } | Should -Throw '*vault changed*'
        @(& $wiki -Action ListTopics).Count | Should -Be 0
        $newTopic = & $wiki -Action NewTopic -Title $fixture.topic
        $newTopic.Path | Should -BeLike "$second*"
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        $note = Save-FixtureCapture $inspection $fixture.clear.summary $newTopic.Id
        $note.Path | Should -BeLike "$second*"
        Get-Content -LiteralPath $oldTopic.Path -Raw | Should -BeExactly $oldText

        $preview = & $wiki -Action PreviewConfig -VaultPath $first
        $preview.Mode | Should -BeExactly Attach
        $preview.VaultId | Should -BeExactly $original.VaultId
        { & $wiki -Action SetConfig -VaultPath $first -Mode Attach -ExpectedVaultId $switched.VaultId -Confirmed } |
            Should -Throw '*no longer matches*'
        (& $wiki -Action ShowConfig).VaultRoot | Should -BeExactly $second
        (Select-Wiki $first).VaultId | Should -BeExactly $original.VaultId
        (& $wiki -Action ListTopics).Path | Should -BeExactly $oldTopic.Path
        Test-Path -LiteralPath $note.Path | Should -BeTrue
    }

    It 'test:PersonalWiki.VaultConfig rejects unrecognized, overlapping and unavailable roots without changing selection' {
        $root = Join-Path $profile 'selected'
        $other = Join-Path $profile 'unrecognized'
        Select-Wiki $root | Out-Null
        [void][IO.Directory]::CreateDirectory($other)
        Set-Content -LiteralPath (Join-Path $other 'existing.md') -Value 'Keep this file.'
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        $original = Get-Content -LiteralPath $settings -Raw

        { & $wiki -Action SetConfig -VaultPath $other -Mode Setup -Confirmed } | Should -Throw '*unrecognized*'
        foreach ($overlap in @($profile, (Join-Path $root 'nested'), (Join-Path $env:COPILOT_HOME 'vault'))) {
            { & $wiki -Action SetConfig -VaultPath $overlap -Mode Setup -Confirmed } | Should -Throw '*overlaps*'
        }
        Test-Path -LiteralPath (Join-Path $other '.personal-wiki') | Should -BeFalse
        Rename-Item -LiteralPath $root -NewName 'moved'
        { & $wiki -Action ShowConfig } | Should -Throw '*selected wiki vault is missing*'
        { & $wiki -Action NewTopic -Title 'Do not write' } | Should -Throw '*selected wiki vault is missing*'
        Test-Path -LiteralPath (Join-Path $profile 'PersonalWiki') | Should -BeFalse
        Get-Content -LiteralPath $settings -Raw | Should -BeExactly $original
    }

    It 'test:PersonalWiki.CaptureLocal files a readable, linked note through the native payload and preserves it on a repeat' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $fixture.topic -Description $fixture.description -Aliases $fixture.aliases
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        $inspection.Topics.Title | Should -BeExactly $fixture.topic
        $inspection.Topics.Description | Should -BeExactly $fixture.description
        $inspection.Topics.Aliases | Should -BeExactly ($fixture.aliases -join ', ')
        $note = Save-FixtureCapture $inspection $fixture.clear.summary $topic.Id
        $note.Status | Should -BeExactly filed
        Split-Path -Parent $note.Path | Should -BeExactly (Split-Path -Parent $topic.Path)
        $text = Get-Content -LiteralPath $note.Path -Raw
        $text | Should -Match ([regex]::Escape($fixture.clear.summary))
        $text | Should -Match ([regex]::Escape('[Source](<https://example.org/fixtures/fieldwork?view=night&amp;lang=en>)'))
        Get-Content -LiteralPath $topic.Path -Raw | Should -Match ([regex]::Escape((Split-Path -Leaf $note.Path)))

        Add-Content -LiteralPath $note.Path -Value 'Hand-edited observation.'
        $edited = Get-Content -LiteralPath $note.Path -Raw
        $repeatUrl = 'HTTPS://EXAMPLE.ORG:443/fixtures/fieldwork?view=night&lang=en#section'
        $repeat = & $wiki -Action InspectCapture -Url $repeatUrl
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $note.Path
        $duplicate = Save-FixtureCapture $inspection 'A replacement summary.'
        $duplicate.Path | Should -BeExactly $note.Path
        Get-Content -LiteralPath $note.Path -Raw | Should -BeExactly $edited
        @(Get-ChildItem -LiteralPath $root -File -Recurse -Filter 'ref-*.md').Count | Should -Be 1
    }

    It 'test:PersonalWiki.CaptureLocal retains ambiguous captures in the inbox and writes nothing for unreadable evidence' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $fixture.topic
        & $wiki -Action NewTopic -Title 'Image calibration' | Out-Null
        $ambiguous = & $wiki -Action InspectCapture -Url $fixture.ambiguous.url
        $ambiguous.Topics.Count | Should -Be 2
        $inboxNote = Save-FixtureCapture $ambiguous $fixture.ambiguous.summary
        $inboxNote.Status | Should -BeExactly inbox
        Split-Path -Parent $inboxNote.Path | Should -BeExactly (Join-Path $root 'inbox')
        Get-Content -LiteralPath $inboxNote.Path -Raw | Should -Match ([regex]::Escape($fixture.ambiguous.summary))
        (Save-FixtureCapture $ambiguous $fixture.ambiguous.summary $topic.Id).Status | Should -BeExactly duplicate

        $missing = & $wiki -Action InspectCapture -Url $fixture.unreadable
        $result = Save-FixtureCapture $missing -Unreadable
        $result.Status | Should -BeExactly unreadable
        $result.Reason | Should -Match 'no note was saved'
        @(Get-ChildItem -LiteralPath $root -File -Recurse -Filter 'ref-*.md').Count | Should -Be 1
    }

    It 'test:PersonalWiki.CaptureLocal rejects unsafe inputs and linked destinations, and renders supplied text as text' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        { & $wiki -Action InspectCapture -Url 'https://localhost/fixtures' } | Should -Throw '*public HTTPS*'
        { & $wiki -Action InspectCapture -Url 'https://user@example.org/fixtures' } | Should -Throw '*without credentials*'
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        { Save-FixtureCapture $inspection $fixture.clear.summary '..\outside' } | Should -Throw '*invalid wiki topic ID*'

        $target = Join-Path $profile 'outside'
        [void][IO.Directory]::CreateDirectory($target)
        $inbox = Join-Path $root 'inbox'
        Rename-Item -LiteralPath $inbox -NewName 'original-inbox'
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        $link = New-Item -Path $inbox -ItemType $linkType -Target $target
        try {
            { Save-FixtureCapture $inspection $fixture.clear.summary } | Should -Throw '*linked wiki path*'
            @(Get-ChildItem -LiteralPath $target -Force).Count | Should -Be 0
        }
        finally {
            $link.Delete()
            Rename-Item -LiteralPath (Join-Path $root 'original-inbox') -NewName 'inbox'
        }
        $note = Save-FixtureCapture $inspection '1. Read [the diagram] and <figure> as text.'
        $text = Get-Content -LiteralPath $note.Path -Raw
        $text | Should -Match ([regex]::Escape('1\. Read'))
        $text | Should -Match ([regex]::Escape('\[the diagram\]'))
        $text | Should -Match '&lt;figure&gt;'
    }
}
