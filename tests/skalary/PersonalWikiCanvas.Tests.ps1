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
