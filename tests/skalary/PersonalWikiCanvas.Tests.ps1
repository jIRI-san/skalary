#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

BeforeAll {
    $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
    Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
    $native = Join-Path $TestDrive 'native'
    Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $native -Name 'personal-wiki'
    $package = Join-Path $native 'personal-wiki'
    $wiki = Join-Path $package 'scripts\Invoke-PersonalWiki.ps1'
}

Describe 'Native Wiki Overview' {
    BeforeAll {
        . (Join-Path $PSScriptRoot 'fixtures\PersonalWikiOverviewFixture.ps1')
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

    It 'test:PersonalWiki.OverviewCanvas browses scoped rendered notes and source text and switches day and week with the exact dated brief' {
        Invoke-OverviewFixture 'browse' (New-PersonalWikiOverviewFixture $root $wiki)
    }

    It 'test:PersonalWiki.DocumentQuestion sends filed and Inbox contextual requests with compact display in the owning conversation' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        $vault = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed
        $topic = & $wiki -Action NewTopic -Title 'Question topic' -Description 'Not part of the selected note.'
        $binding = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $filed = & $wiki -Action Capture @binding -TopicId $topic.Id -Url 'https://example.org/filed' -Summary 'Filed example.'
        $inbox = & $wiki -Action Capture @binding -Url 'https://example.org/inbox' -Summary 'Inbox example.'
        Add-Content -LiteralPath $filed.Path -Value 'Selected filed passage <as text>.'
        Add-Content -LiteralPath $inbox.Path -Value 'Selected Inbox passage <as text>.'
        Invoke-OverviewFixture 'documentQuestion' @{
            Home = $env:COPILOT_HOME; Personal = $vault.VaultRoot
            FiledPath = $filed.Path; InboxPath = $inbox.Path; InboxId = [IO.Path]::GetFileNameWithoutExtension($inbox.Path)
        }
    }

    It 'test:PersonalWiki.OverviewCanvas retains decisions across rehydrate for approved normal intake, without provider or record writes from the canvas' {
        $fixture = New-PersonalWikiOverviewFixture $root $wiki
        Invoke-OverviewFixture 'decide' $fixture
        $receipt = $fixture.Receipt
        $intake = & $wiki -Action ReceiveWorkIntake @receipt
        ($intake.Candidates | Where-Object Id -CEQ $fixture.UncertainId).State | Should -BeExactly 'eligible'
        ($intake.Candidates | Where-Object Id -CEQ $fixture.DeniedId).State | Should -BeExactly 'dismissed'
        ($intake.Candidates | Where-Object Id -CEQ $fixture.ConfirmedId).SelectedTopicId | Should -BeExactly $fixture.WorkTopicId
        @(Get-ChildItem -LiteralPath (Join-Path $fixture.Work 'tasks') -Filter 'meeting-*.md').Count | Should -Be 0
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

    It 'test:PersonalWiki.MeetingRuleOverview shows saved rule attribution after filing, rename and task completion' {
        Invoke-OverviewFixture 'ruleMatches' (New-PersonalWikiRuleOverviewFixture $root $wiki)
    }

    It 'test:PersonalWiki.MeetingRuleLockedOverview keeps readable matches when another file is locked' {
        $fixture = New-PersonalWikiRuleOverviewFixture $root $wiki
        $before = [Convert]::ToBase64String([IO.File]::ReadAllBytes($fixture.RuleTaskPath))
        $fixture | Add-Member -NotePropertyName LockHeld -NotePropertyValue $true
        $lock = [IO.File]::Open($fixture.RuleTaskPath, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        try { Invoke-OverviewFixture 'lockedRuleMatch' $fixture }
        finally { $lock.Dispose() }

        $fixture.LockHeld = $false
        Invoke-OverviewFixture 'lockedRuleMatch' $fixture
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($fixture.RuleTaskPath)) | Should -BeExactly $before
    }

    It 'test:PersonalWiki.TaskEditing changes only the selected Markdown row across legacy scope entry points and refuses stale writes' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        $personal = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed
        $work = $personal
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

    It 'test:PersonalWiki.DocumentEditing updates selected wiki topic and reference headers without overwriting other Markdown' {
        $env:COPILOT_HOME = Join-Path $root 'copilot'
        $personal = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'personal') -Mode Setup -Confirmed
        $work = $personal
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
        $guide = & $wiki -Action SaveDocument @binding -TopicId $capture.TopicId -Title 'Atlas guide' `
            -Summary 'Atlas reference guide.' -Markdown 'Keep this supported explanation.'
        $guide.Status | Should -BeExactly saved
        Add-Content -LiteralPath $guide.Path -Value '[Source](<https://example.org/inert-guide-link>)'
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
            GuidePath = $guide.Document.Path
            PersonalKey = (& $wiki -Action ShowConfig).VaultKey
        }
    }
}

Describe 'Saved guides in Wiki Overview' {
    BeforeEach {
        $previousHome = $env:COPILOT_HOME
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $env:COPILOT_HOME = Join-Path $root 'copilot'
    }

    AfterEach { $env:COPILOT_HOME = $previousHome }

    It 'test:PersonalWiki.OverviewDocuments browses topic and Inbox guides with inert bounded previews and no file route' {
        $null = & $wiki -Action SetConfig -VaultPath (Join-Path $root 'vault') -Mode Setup -Confirmed
        $selection = & $wiki -Action ShowConfig
        $binding = @{ ExpectedVaultRoot = $selection.VaultRoot; ExpectedVaultId = $selection.VaultId }
        $topicId = (& $wiki -Action NewTopic -Title 'Coastal guides').Id
        $otherTopicId = (& $wiki -Action NewTopic -Title 'Unrelated topic').Id
        $file = Join-Path $root 'original.bin'
        $attachment = Join-Path $root 'figure.png'
        Set-Content -LiteralPath $file -Value 'Never preview binary payloads.'
        Set-Content -LiteralPath $attachment -Value 'Never preview attachment payloads.'
        $topic = & $wiki -Action SaveDocument @binding -TopicId $topicId -Title 'Coastal guide' `
            -Summary 'Guide summary.' -DocumentPath $file -AttachmentPath $attachment
        $inbox = & $wiki -Action SaveDocument @binding -Inbox -Title 'Inbox walkthrough' -Summary 'Inbox notes.' `
            -Markdown 'The vault owns this explanation.'
        [IO.File]::Delete($file)
        [IO.File]::Delete($attachment)
        Add-Content -LiteralPath $topic.Path -Value '<img src="https://example.org/not-a-resource">'
        $fixturePath = Join-Path $root 'documents.json'
        @{
            TopicId = $topicId; OtherTopicId = $otherTopicId; VaultKey = $selection.VaultKey
            TopicGuide = $topic; InboxGuide = $inbox
        } | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $fixturePath -Encoding utf8

        $exercise = @'
import assert from "node:assert/strict";
import { appendFile, readFile, stat } from "node:fs/promises";
import { basename, dirname, join } from "node:path";
import { pathToFileURL } from "node:url";
const [root, fixturePath] = process.argv.slice(1);
const fixture = JSON.parse(await readFile(fixturePath, "utf8"));
const extension = join(root, "com.github.copilot", "extensions", "wiki-overview", "provider.mjs");
const { createWikiCanvas } = await import(pathToFileURL(extension));
const canvas = createWikiCanvas(definition => definition);
const context = { instanceId: "document-fixture", input: {} };
const { url } = await canvas.open(context);
async function browse(body, expected = 200) {
    const response = await fetch(new URL("request", url), {
        method: "POST", headers: { "content-type": "application/json", "x-skalary-wiki": "1" },
        body: JSON.stringify({ view: "browse", ...body }),
    });
    const result = await response.json();
    assert.equal(response.status, expected, JSON.stringify(result));
    return result;
}
try {
    const vaultKey = fixture.VaultKey;
    const guideSelector = { vaultKey, topicId: fixture.TopicId, noteId: basename(dirname(fixture.TopicGuide.Path)) };
    const inboxSelector = { vaultKey, topicId: "inbox", noteId: basename(dirname(fixture.InboxGuide.Path)) };
    const [{ Data: topic }, { Data: inbox }, wrongTopic] = await Promise.all([
        browse(guideSelector), browse(inboxSelector), browse({ ...guideSelector, topicId: fixture.OtherTopicId }, 503),
    ]);
    assert.equal(topic.Notes.find(note => note.Kind === "document").Title, "Coastal guide");
    const preview = topic.Document;
    assert.match(preview.Text, /<img src="https:\/\/example.org\/not-a-resource">/);
    assert.doesNotMatch(preview.Text, /Never preview/);
    assert.equal(preview.Locations.Document, fixture.TopicGuide.Document.Path);
    assert.deepEqual(preview.Locations.Attachments, [fixture.TopicGuide.Attachments[0].Path]);
    assert.ok((await stat(preview.Locations.Document)).isFile());
    assert.ok((await stat(preview.Locations.Attachments[0])).isFile());

    assert.equal(inbox.Notes.find(note => note.Kind === "document").Title, "Inbox walkthrough");
    assert.equal(inbox.Document.Locations.Document, fixture.InboxGuide.Document.Path);
    assert.match(wrongTopic.error, /not in the selected topic/);
    await browse({ ...guideSelector, path: preview.Locations.Document }, 400);
    assert.equal((await fetch(new URL("original.bin", url))).status, 404);
    await appendFile(fixture.TopicGuide.Path, "x".repeat(65537 - (await stat(fixture.TopicGuide.Path)).size));
    assert.match((await browse(guideSelector, 503)).error, /64 KiB overview limit/);
} finally {
    await canvas.onClose(context);
}
'@
        $result = & node --input-type=module -e $exercise -- $package $fixturePath 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($result -join "`n")
    }
}
