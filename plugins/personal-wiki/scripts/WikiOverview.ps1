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
    Get-SearchRecords $Root $Topic | Where-Object Kind -CEQ 'note'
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
    $document = if ($noteId) {
        $selected = $notes | Where-Object Key -CEQ $noteId
        if (-not $selected) { throw 'The note is not in the selected topic or inbox. Refresh the wiki.' }
        $file = Get-VaultItem $selected.Path
        if ($file -isnot [IO.FileInfo]) { throw 'The selected note is no longer available. Refresh the wiki.' }
        if ($file.Length -gt 65536) { throw 'The note exceeds the 64 KiB overview limit. Read it in the vault instead.' }
        [pscustomobject]@{ Title = $selected.Title; Text = [IO.File]::ReadAllText($file.FullName, $encoding) }
    }
    [pscustomobject]@{
        Topics = $topics
        Breadcrumb = $breadcrumb
        Notes = @($notes | Select-Object @{n='Id';e={$_.Key}}, Title, Kind)
        Document = $document
    }
}

function Get-WikiOverviewTasks([string]$Root, $Clock) {
    $tasks = Get-WikiTaskProjection $Root $Clock
    $brief = try {
        $file = Get-WikiMorningBriefFile (Join-Path $Root 'briefs' "$($tasks.AsOf).md")
        $saved = Read-WikiMorningBrief $file $tasks.AsOf $tasks.TimeZone -IncludeText
        $saved | Select-Object Status, AsOf, TimeZone, GeneratedAt, Text
    }
    catch {
        [pscustomobject]@{ Status = 'unavailable'; Error = $_.Exception.Message }
    }
    $data = [ordered]@{ AsOf = $tasks.AsOf; TimeZone = $tasks.TimeZone; Through = $tasks.Through; Brief = $brief }
    foreach ($group in 'Overdue', 'Today', 'LaterThisWeek', 'Undated') {
        $data[$group] = @($tasks.$group | Select-Object Text, DueDate)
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
        view = '^(browse|tasks|review|decide)$'; workVaultKey = $digest; vaultKey = $digest
        topicId = $topicPattern; noteId = '^(ref|meeting)-[a-f0-9]{64}$'
        recordId = $digest; revision = $digest; decision = '^(select|dismiss|topic)$'
    }
    foreach ($key in $request.Keys) {
        if ($request[$key] -isnot [string] -or -not $patterns.ContainsKey($key) -or
            ($request[$key] -cnotmatch $patterns[$key] -and
                -not ($key -ceq 'topicId' -and $request['view'] -ceq 'browse' -and $request[$key] -ceq 'inbox'))) {
            throw 'Invalid Wiki Overview selector. Use visible vault, topic and record IDs only.'
        }
    }
    $workVaultKey = $request['workVaultKey']
    $vault = Get-WikiOverviewVault $workVaultKey
    $key = Get-WikiVaultKey $vault
    if ($request['vaultKey'] -and $request['vaultKey'] -cne $key) {
        throw 'The selected wiki changed. Refresh before opening a topic or deciding.'
    }
    $root = $vault.VaultRoot
    $view = switch -CaseSensitive ($request['view']) {
        browse {
            if (($request['topicId'] -or $request['noteId']) -and -not $request['vaultKey']) {
                throw 'Refresh the selected vault before opening a topic or note.'
            }
            Get-WikiOverviewBrowse $root $request
        }
        tasks { Get-WikiOverviewTasks $root (Get-WikiTaskClock $AsOf $TimeZone) }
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
