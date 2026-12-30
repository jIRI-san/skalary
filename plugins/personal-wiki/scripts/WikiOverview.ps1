#requires -Version 7.0

function Get-WikiOverviewVault([string]$WorkVaultKey) {
    if (-not $WorkVaultKey) { return Get-CurrentVault }
    $vault = Get-CurrentVault 'Work'
    if ((Get-WikiVaultKey $vault) -cne $WorkVaultKey) {
        throw 'The approved work vault changed. Reopen Wiki Overview with approval for the selected work vault.'
    }
    return $vault
}

function Get-WikiOverviewTopics([string]$Root) {
    foreach ($topic in Get-TopicCatalog $Root) {
        [pscustomobject]@{
            Id = $topic.Id; ParentId = $topic.ParentId
            Title = ConvertFrom-WikiText $topic.Title; Description = ConvertFrom-WikiText $topic.Description
        }
    }
}

function Get-WikiOverviewNotes([string]$Root, [string]$Topic) {
    if ($Topic -ceq 'inbox') {
        Get-SearchRecords $Root -InboxOnly
        return
    }
    $topicPage = Get-TopicCatalog $Root $Topic
    Get-SearchRecords $Root $Topic | Where-Object { $_.Kind -cin @('note', 'document') }
    $directory = [IO.Path]::GetDirectoryName($topicPage.Path)
    foreach ($entry in Get-ChildItem -LiteralPath $directory -Force -Filter 'meeting-*.md' | Sort-Object Name) {
        if ($entry.Name -cnotmatch '^meeting-[a-f0-9]{64}\.md$') { continue }
        $file = Get-VaultItem $entry.FullName
        if ($file -isnot [IO.FileInfo]) { throw 'The scoped meeting note is not a regular file.' }
        $heading = Get-Content -LiteralPath $file.FullName -Encoding utf8 -TotalCount 1
        if ($heading -cnotlike '# *') { throw 'The scoped meeting note has an invalid heading.' }
        [pscustomobject]@{ Kind = 'meeting'; Key = $file.BaseName; Title = ConvertFrom-WikiText $heading.Substring(2); Path = $file.FullName }
    }
}

function Get-WikiOverviewFile([string]$Root, [string]$Topic, [string]$Note) {
    if ($Topic -ceq 'inbox') {
        $directory = Join-Path $Root 'inbox'
    } else {
        $page = Get-TopicCatalog $Root $Topic
        if (-not $Note) { return Get-VaultItem $page.Path }
        $directory = [IO.Path]::GetDirectoryName($page.Path)
    }
    $file = Find-WikiCaptureFile $directory "$Note.md"
    if (-not $file) { throw 'The note is no longer in the selected topic or Inbox. Refresh the wiki.' }
    return $file
}

function Get-WikiOverviewEditFields($Snapshot, [int]$DetailLimit, [switch]$Reference) {
    if (-not $Snapshot -or -not $Snapshot.CanRewrite) { return }
    $reader = [IO.StringReader]::new($Snapshot.Text)
    try { $header = Read-WikiPageHeader $reader -Reference:$Reference }
    finally { $reader.Dispose() }
    if (-not $header) { return }
    $title = ConvertFrom-WikiText $header.Title
    $description = ConvertFrom-WikiText $header.Detail
    if ($title.Length -gt 120 -or $description.Length -gt $DetailLimit) { return }
    [pscustomobject]@{
        Title = $title; Description = $description; Revision = $Snapshot.Revision; DetailLineCount = $header.DetailLineCount
    }
}

function Save-WikiOverviewDocument($Vault, $Request) {
    $key = $Request['vaultKey']
    $topicId = $Request['topicId']
    $noteId = $Request['noteId']
    $revision = $Request['revision']
    $stale = 'The Markdown file changed. Refresh before editing it again.'
    $title = ConvertTo-WikiText $Request['title'] 120
    $detailLimit = if ($noteId) { 1000 } else { 300 }
    $description = $Request['description'] -replace '\r\n?|\p{Zl}|\p{Zp}', "`n"
    if ($description.Length -gt $detailLimit) { throw "Wiki text must be at most $detailLimit characters." }
    $lines = foreach ($line in ($description -csplit '\n')) { ConvertTo-WikiText $line $detailLimit }
    if (-not $noteId) { $lines = $lines -replace '^(Aliases):', '$1&#58;' }
    if (-not $title -or ($noteId -and -not ($lines -join '').Trim())) {
        throw 'Enter a title and, for a reference note, a summary.'
    }
    return Invoke-PersonalWikiWrite $Vault {
        $current = Get-BoundPersonalVault $key
        $file = Get-WikiOverviewFile $current.VaultRoot $topicId $noteId
        if ($file.Length -gt 64KB) { throw 'This file exceeds the 64 KiB inline edit limit. Edit it in VS Code.' }
        $snapshot = Read-WikiTextSnapshot $file.FullName
        if ($snapshot.Revision -cne $revision) { throw $stale }
        $fields = Get-WikiOverviewEditFields $snapshot $detailLimit -Reference:([bool]$noteId)
        if (-not $fields) { throw 'This file cannot be safely edited in place. Edit it in VS Code.' }
        if (-not $noteId -and $Request['title'] -cne $fields.Title) {
            $topics = Get-WikiTopicIndex $current.VaultRoot
            $topic = @(Get-TopicLineage $topics $topicId)[-1]
            $duplicates = Find-WikiTopicChild $topics $topic.ParentId (ConvertFrom-WikiText $title) |
                Where-Object Id -CNE $topicId
            if ($duplicates) { throw 'A sibling topic already uses that title or alias.' }
        }
        # Keep the exact separators and trailing Markdown outside the edited field.
        $parts = $snapshot.Text -csplit '(\r\n|\n|\r)', (3 + $fields.DetailLineCount)
        if ($Request['title'] -cne $fields.Title) { $parts[0] = "# $title" }
        if ($description -cne $fields.Description) {
            $parts[4] = $lines -join $parts[3]
            $parts = $parts[0..4] + $parts[-2..-1]
        }
        $text = $parts -join ''
        if ($snapshot.Encoding.GetPreamble().Length + $snapshot.Encoding.GetByteCount($text) -gt 64KB) {
            throw 'This edit would exceed the 64 KiB inline edit limit. Edit it in VS Code.'
        }
        if ($text -cne $snapshot.Text) {
            Set-WikiFile $file.FullName $text $snapshot.Encoding -BeforeReplace {
                $null = Get-BoundPersonalVault $key
                if ((Get-VaultItem $file.FullName) -isnot [IO.FileInfo] -or
                    (Get-FileHash -LiteralPath $file.FullName).Hash -ine $revision) { throw $stale }
            }
        }
        [pscustomobject]@{ Status = 'saved'; TopicId = $topicId; NoteId = $noteId }
    }
}

function Get-WikiOverviewBrowse([string]$Root, $Request, [switch]$Personal) {
    $topicId = $Request['topicId']
    $noteId = $Request['noteId']
    $topics = @(Get-WikiOverviewTopics $Root)
    $topicsById = @{}
    foreach ($topic in $topics) { $topicsById[$topic.Id] = $topic }
    $breadcrumb = @()
    foreach ($topic in $topics) {
        if ($topic.ParentId -or $topic.Id -ceq $topicId) {
            $lineage = @(Get-TopicLineage $topicsById $topic.Id)
            if ($topic.Id -ceq $topicId) { $breadcrumb = @($lineage | Select-Object Id, Title) }
        }
    }
    $notes = @(if ($topicId) { Get-WikiOverviewNotes $Root $topicId })
    $canOpenSelection = $false
    $canMoveInboxNote = $false
    $snapshot = $null
    $document = if ($noteId) {
        $selected = $notes | Where-Object Key -CEQ $noteId
        if (-not $selected) { throw 'The note is not in the selected topic or inbox. Refresh the wiki.' }
        $file = Get-VaultItem $selected.Path
        if ($file -isnot [IO.FileInfo]) { throw 'The selected note is no longer available. Refresh the wiki.' }
        if ($file.Length -gt 65536) { throw 'The note exceeds the 64 KiB overview limit. Read it in the vault instead.' }
        if ($Personal -and $selected.Kind -ceq 'note') {
            $canOpenSelection = $true
            $canMoveInboxNote = $topicId -ceq 'inbox'
            $snapshot = Read-WikiTextSnapshot $file.FullName
        }
        $preview = [ordered]@{
            Title = $selected.Title
            Text = if ($snapshot) { $snapshot.Text } else { [IO.File]::ReadAllText($file.FullName, $encoding) }
        }
        if ($selected.Kind -ceq 'document') { $preview.Locations = Get-SavedDocumentLocations $file.FullName }
        [pscustomobject]$preview
    } elseif ($Personal -and $topicId -and $topicId -cne 'inbox') {
        $file = Get-WikiOverviewFile $Root $topicId
        $canOpenSelection = $true
        if ($file.Length -le 64KB) { $snapshot = Read-WikiTextSnapshot $file.FullName }
    }
    $editor = if ($snapshot) {
        $detailLimit = if ($noteId) { 1000 } else { 300 }
        Get-WikiOverviewEditFields $snapshot $detailLimit -Reference:([bool]$noteId) |
            Select-Object Title, Description, Revision
    }
    [pscustomobject]@{
        Topics = $topics
        Breadcrumb = $breadcrumb
        Notes = @($notes | Select-Object @{n='Id';e={$_.Key}}, Title, Kind)
        Document = $document
        CanOpenSelection = $canOpenSelection
        Editor = $editor
        CanMoveInboxNote = $canMoveInboxNote
    }
}

function Get-WikiOverviewTasks([string]$Root, $Clock, [switch]$Personal) {
    $tasks = Get-WikiTaskProjection $Root $Clock -Editable:$Personal
    $brief = try {
        $file = Get-WikiMorningBriefFile (Join-Path $Root 'briefs' "$($tasks.AsOf).md")
        $saved = Read-WikiMorningBrief $file $tasks.AsOf $tasks.TimeZone -IncludeText
        $saved | Select-Object Status, AsOf, TimeZone, GeneratedAt, Text
    }
    catch {
        [pscustomobject]@{ Status = 'unavailable'; Error = $_.Exception.Message }
    }
    $data = [ordered]@{ AsOf = $tasks.AsOf; TimeZone = $tasks.TimeZone; Through = $tasks.Through; Brief = $brief }
    $fields = if ($Personal) { @('Text', 'DueDate', 'Id', 'Revision') } else { @('Text', 'DueDate') }
    foreach ($group in 'Overdue', 'Today', 'LaterThisWeek', 'Undated') {
        $data[$group] = @($tasks.$group | Select-Object -Property $fields)
    }
    [pscustomobject]$data
}

function Get-WikiOverviewReviewRow([string]$Root, [string]$Id, $Entry) {
    $filed = $Entry['disposition'] -ceq 'selected' -and [bool](Get-ExistingMeetingRecords $Root $Id)
    $available = -not $filed -and $Entry['artifactStatus'] -ceq 'available' -and $Entry['attendance'] -cne 'not-attended'
    $needsTopic = [bool]$Entry['needsTopic']
    [pscustomobject]@{
        Id = $Id; Revision = Get-WikiDigest (ConvertTo-Json -InputObject $Entry -Depth 6 -Compress)
        Subject = $Entry['subject']; Start = $Entry['start']; End = $Entry['end']; ArtifactStatus = $Entry['artifactStatus']
        Disposition = $Entry['disposition']; Attendance = $Entry['attendance']; TopicId = $Entry['topicId']
        Filed = $filed; NeedsTopic = $needsTopic
        CanSelect = $available -and $Entry['disposition'] -ceq 'pending'
        CanDismiss = -not $filed -and ($Entry['disposition'] -ceq 'pending' -or $needsTopic)
        CanChooseTopic = $available -and $needsTopic -and $Entry['disposition'] -cin @('none', 'selected')
    }
}

function Save-WikiOverviewDecision($Vault, $Request, [string]$WorkVaultKey) {
    return Invoke-WorkMeetingWrite $Vault {
        $current = Get-WikiOverviewVault $WorkVaultKey
        $path = Join-Path $current.VaultRoot 'meeting-review.json'
        $queue = Read-WorkReview $path
        $id = $Request['recordId']
        $entry = $queue[$id]
        if (-not $entry) { throw 'The meeting review changed. Refresh before deciding.' }
        $row = Get-WikiOverviewReviewRow $current.VaultRoot $id $entry
        if ($row.Revision -cne $Request['revision']) { throw 'The meeting review changed. Refresh before deciding.' }
        switch -CaseSensitive ($Request['decision']) {
            select {
                if (-not $row.CanSelect) { throw 'Only pending attendance with an available artifact can be selected. Refresh review.' }
                Set-WorkReviewDisposition $entry 'selected'
            }
            dismiss {
                if (-not $row.CanDismiss) { throw 'The meeting is no longer dismissible. Refresh review.' }
                Set-WorkReviewDisposition $entry 'dismissed'
            }
            topic {
                if (-not $row.CanChooseTopic) { throw 'The meeting is no longer awaiting a topic choice. Refresh review.' }
                $null = Get-TopicCatalog $current.VaultRoot $Request['topicId']
                $entry['topicId'] = $Request['topicId']
            }
        }
        # A vault switch between rendering and applying cannot retarget the write.
        $null = Get-WikiOverviewVault $WorkVaultKey
        Set-WikiFile $path ((ConvertTo-Json -InputObject $queue -Depth 6 -Compress) + "`n")
        [pscustomobject]@{ Status = 'saved'; Id = $id; Decision = $Request['decision'] }
    }
}

function Invoke-WikiOverview {
    [Console]::InputEncoding = $encoding
    $request = [Console]::In.ReadToEnd() | ConvertFrom-Json -AsHashtable -NoEnumerate
    if ($request -isnot [System.Collections.IDictionary]) { throw 'Expected a Wiki Overview request object.' }
    $digest = '^[a-f0-9]{64}$'
    $patterns = @{
        view = '^(browse|tasks|review|decide|moveInbox|openEditor|editDocument|editTask|completeTask)$'; workVaultKey = $digest; vaultKey = $digest
        topicId = $topicPattern; noteId = '^(ref|meeting|doc)-[a-f0-9]{64}$'
        recordId = $digest; revision = $digest; decision = '^(select|dismiss|topic)$'
        taskId = '\A[a-f0-9]{64}:[1-9][0-9]{0,9}\z'
        taskText = '\A[^\p{Cc}\p{Zl}\p{Zp}]{0,500}\z'; dueDate = '\A(?:[0-9]{4}-[0-9]{2}-[0-9]{2})?\z'
        title = '\A[^\p{Cc}\p{Zl}\p{Zp}]{0,120}\z'
        description = '\A(?:[^\p{Cc}]|[\r\n\t]){0,1000}\z'
    }
    foreach ($key in $request.Keys) {
        if ($request[$key] -isnot [string] -or -not $patterns.ContainsKey($key) -or
            ($request[$key] -cnotmatch $patterns[$key] -and
                -not ($key -ceq 'topicId' -and $request['view'] -cin @('browse', 'openEditor', 'editDocument') -and
                    $request[$key] -ceq 'inbox'))) {
            throw 'Invalid Wiki Overview fields. Use visible selectors and valid edit values only.'
        }
    }
    $workVaultKey = $request['workVaultKey']
    $vault = Get-WikiOverviewVault $workVaultKey
    $key = Get-WikiVaultKey $vault
    if ($request['vaultKey'] -and $request['vaultKey'] -cne $key) {
        throw 'The selected wiki changed. Refresh before using this selection.'
    }
    $root = $vault.VaultRoot
    $hasSelection = $request['topicId'] -and
        $(if ($request['noteId']) { $request['noteId'] -clike 'ref-*' } else { $request['topicId'] -cne 'inbox' })
    $view = switch -CaseSensitive ($request['view']) {
        browse {
            if (($request['topicId'] -or $request['noteId']) -and -not $request['vaultKey']) {
                throw 'Refresh the selected vault before opening a topic or note.'
            }
            Get-WikiOverviewBrowse $root $request -Personal:(-not $workVaultKey)
        }
        moveInbox {
            if ($workVaultKey -or $request.Count -ne 4 -or -not ($request['vaultKey'] -and $request['topicId'] -and $request['noteId'])) {
                throw 'Move only a saved personal Inbox note to a selected topic.'
            }
            Move-WikiInboxNote $request['vaultKey'] $request['noteId'] $request['topicId'] |
                Select-Object Status, TopicId, NoteId
        }
        openEditor {
            if ($workVaultKey -or -not $request['vaultKey']) { throw 'Open only the selected personal vault in VS Code.' }
            if ($request.Count -eq 2) {
                Open-PersonalWikiInCode $request['vaultKey'] | Select-Object Status
            } elseif ($hasSelection -and $request.Count -eq (3 + [int][bool]$request['noteId'])) {
                Open-PersonalWikiInCode $request['vaultKey'] {
                    param($root)
                    Get-WikiOverviewFile $root $request['topicId'] $request['noteId']
                } | Select-Object Status
            } else {
                throw 'Select a personal topic or reference note to open in VS Code.'
            }
        }
        editDocument {
            if ($workVaultKey -or -not ($hasSelection -and $request['vaultKey'] -and $request['revision']) -or
                -not ($request.Contains('title') -and $request.Contains('description')) -or
                $request.Count -ne (6 + [int][bool]$request['noteId'])) {
                throw 'Edit only a visible topic or reference note in the selected personal vault.'
            }
            Save-WikiOverviewDocument $vault $request
        }
        tasks { Get-WikiOverviewTasks $root (Get-WikiTaskClock $AsOf $TimeZone) -Personal:(-not $workVaultKey) }
        { $_ -cin @('editTask', 'completeTask') } {
            $complete = $_ -ceq 'completeTask'
            if ($workVaultKey -or -not ($request['vaultKey'] -and $request['taskId'] -and $request['revision']) -or
                ($complete -and $request.Count -ne 4) -or (-not $complete -and
                    ($request.Count -ne 6 -or -not ($request.Contains('taskText') -and $request.Contains('dueDate'))))) {
                throw 'Change only a visible task revision in the selected personal vault.'
            }
            Save-WikiPersonalTask $request -Complete:$complete
        }
        review {
            if (-not $workVaultKey) { throw 'Reopen Wiki Overview for an explicitly approved work vault to see meeting review.' }
            $queue = Read-WorkReview (Join-Path $root 'meeting-review.json')
            $rows = foreach ($id in $queue.Keys) { Get-WikiOverviewReviewRow $root $id $queue[$id] }
            [pscustomobject]@{
                Topics = @(Get-WikiOverviewTopics $root)
                Rows = @($rows | Where-Object { $_ } | Sort-Object Start, Id)
            }
        }
        decide {
            if (-not ($workVaultKey -and $request['vaultKey'] -and $request['recordId'] -and $request['revision'] -and $request['decision']) -or
                ($request['decision'] -ceq 'topic') -ne [bool]$request['topicId']) {
                throw 'Decide only for a visible work meeting revision and include a topic only for topic choice.'
            }
            Save-WikiOverviewDecision $vault $request $workVaultKey
        }
        default { throw 'Unknown Wiki Overview view.' }
    }
    [pscustomobject]@{ VaultKey = $key; Scope = $(if ($workVaultKey) { 'Work' } else { 'Personal' }); Data = $view } |
        ConvertTo-Json -Depth 8 -Compress -EscapeHandling EscapeNonAscii
}
