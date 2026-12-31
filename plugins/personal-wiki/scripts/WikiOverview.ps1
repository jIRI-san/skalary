#requires -Version 7.0

function Get-WikiOverviewVault([string]$Key) {
    $vault = Get-CurrentVault
    if ($Key -and (Get-WikiVaultKey $vault) -cne $Key) {
        throw 'The selected wiki changed. Reopen Wiki Overview for the selected vault.'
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
    $file = if ($Note -cmatch $documentPattern) { Get-VaultItem (Join-Path $directory $Note 'guide.md') }
            else { Find-WikiCaptureFile $directory "$Note.md" }
    if ($file -isnot [IO.FileInfo]) { throw 'The note is no longer in the selected topic or Inbox. Refresh the wiki.' }
    return $file
}

function Get-WikiOverviewDocumentBinding([string]$Root, [IO.FileInfo]$File, [string]$Revision) {
    [pscustomobject]@{
        Path = [IO.Path]::GetRelativePath($Root, $File.FullName).Replace('\', '/')
        Revision = $Revision
    }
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

function Get-WikiOverviewBrowse([string]$Root, $Request) {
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
        $previewSnapshot = Read-WikiTextSnapshot $file.FullName
        if ($selected.Kind -ceq 'note') {
            $canOpenSelection = $true
            $canMoveInboxNote = $topicId -ceq 'inbox'
            $snapshot = $previewSnapshot
        }
        $preview = [ordered]@{
            Title = $selected.Title
            Text = $previewSnapshot.Text
            Binding = Get-WikiOverviewDocumentBinding $Root $file $previewSnapshot.Revision
        }
        if ($selected.Kind -ceq 'document') { $preview.Locations = Get-SavedDocumentLocations $file.FullName }
        [pscustomobject]$preview
    } elseif ($topicId -and $topicId -cne 'inbox') {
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

function Get-WikiOverviewTasks([string]$Root, $Clock) {
    $tasks = Get-WikiTaskProjection $Root $Clock -Editable
    $brief = try {
        $file = Get-WikiMorningBriefFile (Join-Path $Root 'briefs' "$($tasks.AsOf).md")
        $saved = Read-WikiMorningBrief $file $tasks.AsOf $tasks.TimeZone -IncludeText
        $saved | Select-Object Status, AsOf, TimeZone, GeneratedAt, Text
    }
    catch {
        [pscustomobject]@{ Status = 'unavailable'; Error = $_.Exception.Message }
    }
    $data = [ordered]@{ AsOf = $tasks.AsOf; TimeZone = $tasks.TimeZone; Through = $tasks.Through; Brief = $brief }
    $fields = @('Text', 'DueDate', 'Id', 'Revision')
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

function Get-WikiOverviewRuleMatches([string]$Root, [int]$Page) {
    $directory = Get-VaultItem (Join-Path $Root 'tasks')
    if ($directory -and $directory -isnot [IO.DirectoryInfo]) { throw 'The wiki task path is not a directory.' }
    $entries = @(if ($directory) {
        Get-ChildItem -LiteralPath $directory.FullName -Filter 'meeting-rule-*.md' -Force |
            Where-Object Name -CMatch '\Ameeting-rule-[a-f0-9]{64}\.md\z' | Sort-Object Name
    })
    $pageSize = 100
    $pageCount = [int][Math]::Ceiling($entries.Count / $pageSize)
    if (-not $pageCount) { return [pscustomobject]@{ Rows = @(); Invalid = 0; Page = 1; PageCount = 0 } }
    $page = [Math]::Min($Page, $pageCount)
    $headerPattern = [regex]::new(
        '\A# Meeting rule: (?<label>[^\n]+)\n\nRule ID: [a-f0-9]{32}\nMeeting: (?<subject>[^\n]+)\nOccurred: (?<time>[^\n]+)\n\nMatch: (?<reason>[^\n]+)\z')
    $invalid = 0
    $first = ($page - 1) * $pageSize
    $last = [Math]::Min($entries.Count, $first + $pageSize) - 1
    $rows = @(foreach ($entry in $entries[$first..$last]) {
        $file = Get-VaultItem $entry.FullName
        if ($file -isnot [IO.FileInfo] -or $file.Length -gt 64KB) { $invalid++; continue }
        $header = $headerPattern.Match((Get-Content -LiteralPath $file.FullName -Encoding utf8 -TotalCount 7) -join "`n")
        if (-not $header.Success) { $invalid++; continue }
        $label = ConvertFrom-WikiText $header.Groups['label'].Value
        $subject = ConvertFrom-WikiText $header.Groups['subject'].Value
        $reason = ConvertFrom-WikiText $header.Groups['reason'].Value
        $time = $header.Groups['time'].Value
        $instant = [DateTimeOffset]::MinValue
        if (-not $label.Trim() -or $label.Length -gt 80 -or -not $subject.Trim() -or $subject.Length -gt 160 -or
            -not $reason.Trim() -or $reason.Length -gt 280 -or
            -not [DateTimeOffset]::TryParseExact($time, 'o', [Globalization.CultureInfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::None, [ref]$instant)) {
            $invalid++
            continue
        }
        [pscustomobject]@{ RuleLabel = $label; Subject = $subject; Occurred = $time; Context = $reason }
    })
    return [pscustomobject]@{ Rows = $rows; Invalid = $invalid; Page = $page; PageCount = $pageCount }
}

function Save-WikiOverviewDecision($Vault, $Request, [string]$Key) {
    return Invoke-WorkMeetingWrite $Vault {
        $current = Get-WikiOverviewVault $Key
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
        $null = Get-WikiOverviewVault $Key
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
        view = '^(browse|tasks|review|ruleMatches|decide|moveInbox|openEditor|editDocument|editTask|completeTask|verifyQuestionSource)$'
        workVaultKey = $digest; vaultKey = $digest
        topicId = $topicPattern; noteId = '^(ref|meeting|doc)-[a-f0-9]{64}$'
        recordId = $digest; revision = $digest; decision = '^(select|dismiss|topic)$'
        taskId = '\A[a-f0-9]{64}:[1-9][0-9]{0,9}\z'
        taskText = '\A[^\p{Cc}\p{Zl}\p{Zp}]{0,500}\z'; dueDate = '\A(?:[0-9]{4}-[0-9]{2}-[0-9]{2})?\z'
        title = '\A[^\p{Cc}\p{Zl}\p{Zp}]{0,120}\z'
        description = '\A(?:[^\p{Cc}]|[\r\n\t]){0,1000}\z'
        rulePage = '\A[1-9][0-9]{0,8}\z'
    }
    foreach ($key in $request.Keys) {
        if ($request[$key] -isnot [string] -or -not $patterns.ContainsKey($key) -or
            ($request[$key] -cnotmatch $patterns[$key] -and
                -not ($key -ceq 'topicId' -and $request['view'] -cin @('browse', 'openEditor', 'editDocument', 'verifyQuestionSource') -and
                    $request[$key] -ceq 'inbox'))) {
            throw 'Invalid Wiki Overview fields. Use visible selectors and valid edit values only.'
        }
    }
    $legacyKey = $request['workVaultKey']
    if ($legacyKey -and $request['vaultKey'] -and $legacyKey -cne $request['vaultKey']) {
        throw 'The selected wiki changed. Refresh before using this selection.'
    }
    if ($legacyKey) {
        $request['vaultKey'] = $legacyKey
        $request.Remove('workVaultKey')
    }
    if ($request.Contains('rulePage') -and $request['view'] -cne 'ruleMatches') {
        throw 'Page only saved meeting rule matches.'
    }
    $vault = Get-WikiOverviewVault $request['vaultKey']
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
            Get-WikiOverviewBrowse $root $request
        }
        verifyQuestionSource {
            if ($request.Count -ne 4 -or -not ($request['vaultKey'] -and $request['topicId'] -and $request['noteId'])) {
                throw 'Check only the selected wiki note.'
            }
            $file = Get-WikiOverviewFile $root $request['topicId'] $request['noteId']
            if ($file.Length -gt 64KB) { throw 'The note exceeds the 64 KiB overview limit.' }
            Get-WikiOverviewDocumentBinding $root $file ((Get-FileHash -LiteralPath $file.FullName).Hash.ToLowerInvariant())
        }
        moveInbox {
            if ($request.Count -ne 4 -or -not ($request['vaultKey'] -and $request['topicId'] -and $request['noteId'])) {
                throw 'Move only a saved Inbox note to a selected topic.'
            }
            Move-WikiInboxNote $request['vaultKey'] $request['noteId'] $request['topicId'] |
                Select-Object Status, TopicId, NoteId
        }
        openEditor {
            if (-not $request['vaultKey']) { throw 'Open only the selected wiki in VS Code.' }
            if ($request.Count -eq 2) {
                Open-PersonalWikiInCode $request['vaultKey'] | Select-Object Status
            } elseif ($hasSelection -and $request.Count -eq (3 + [int][bool]$request['noteId'])) {
                Open-PersonalWikiInCode $request['vaultKey'] {
                    param($root)
                    Get-WikiOverviewFile $root $request['topicId'] $request['noteId']
                } | Select-Object Status
            } else {
                throw 'Select a topic or reference note to open in VS Code.'
            }
        }
        editDocument {
            if (-not ($hasSelection -and $request['vaultKey'] -and $request['revision']) -or
                -not ($request.Contains('title') -and $request.Contains('description')) -or
                $request.Count -ne (6 + [int][bool]$request['noteId'])) {
                throw 'Edit only a visible topic or reference note in the selected wiki.'
            }
            Save-WikiOverviewDocument $vault $request
        }
        tasks { Get-WikiOverviewTasks $root (Get-WikiTaskClock $AsOf $TimeZone) }
        { $_ -cin @('editTask', 'completeTask') } {
            $complete = $_ -ceq 'completeTask'
            if (-not ($request['vaultKey'] -and $request['taskId'] -and $request['revision']) -or
                ($complete -and $request.Count -ne 4) -or (-not $complete -and
                    ($request.Count -ne 6 -or -not ($request.Contains('taskText') -and $request.Contains('dueDate'))))) {
                throw 'Change only a visible task revision in the selected wiki.'
            }
            Save-WikiPersonalTask $request -Complete:$complete
        }
        review {
            $queue = Read-WorkReview (Join-Path $root 'meeting-review.json')
            $rows = foreach ($id in $queue.Keys) { Get-WikiOverviewReviewRow $root $id $queue[$id] }
            [pscustomobject]@{
                Topics = @(Get-WikiOverviewTopics $root)
                Rows = @($rows | Where-Object { $_ } | Sort-Object Start, Id)
            }
        }
        ruleMatches {
            if ($request.Count -ne 3 -or -not ($request['vaultKey'] -and $request['rulePage'])) {
                throw 'Request one page of saved meeting rule matches in the selected wiki.'
            }
            Get-WikiOverviewRuleMatches $root ([int]$request['rulePage'])
        }
        decide {
            if (-not ($request['vaultKey'] -and $request['recordId'] -and $request['revision'] -and $request['decision']) -or
                ($request['decision'] -ceq 'topic') -ne [bool]$request['topicId']) {
                throw 'Decide only for a visible work meeting revision and include a topic only for topic choice.'
            }
            Save-WikiOverviewDecision $vault $request $key
        }
        default { throw 'Unknown Wiki Overview view.' }
    }
    [pscustomobject]@{ VaultKey = $key; Scope = 'Wiki'; Data = $view } |
        ConvertTo-Json -Depth 8 -Compress -EscapeHandling EscapeNonAscii
}
