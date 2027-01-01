#requires -Version 7.0

function Set-MeetingTopicReview([string]$Root, $Candidate, [bool]$NeedsTopic) {
    $path = Join-Path $Root 'meeting-review.json'
    $queue = Read-WorkReview $path
    $prior = $queue[$Candidate.Id]
    if (-not $NeedsTopic -and (-not $prior -or -not $prior['needsTopic'])) { return }
    $before = $queue | ConvertTo-Json -Depth 6 -Compress
    if ($NeedsTopic) {
        $queue[$Candidate.Id] = New-WorkReviewEntry $Candidate $Candidate.ArtifactStatus $Candidate.Disposition $true `
            $Candidate.SelectedTopicId $Candidate.EvidenceRevision $Candidate.Attendance
    }
    elseif ($prior['disposition'] -eq 'none') { [void]$queue.Remove($Candidate.Id) }
    else {
        [void]$prior.Remove('needsTopic')
        [void]$prior.Remove('topicId')
    }
    $after = $queue | ConvertTo-Json -Depth 6 -Compress
    if ($after -cne $before) { Set-WikiFile $path "$after`n" }
}

function Get-MeetingRecordDraft($Candidate, [string]$AccountId, [string]$Json) {
    $draft = ConvertFrom-WorkMeetingJson $Json
    if ($draft -isnot [System.Collections.IDictionary]) { throw 'Supply a meeting record draft object.' }
    $identity = @{
        eventId = $Candidate.EventId; onlineMeetingId = $Candidate.Artifact.MeetingId
        artifactId = $Candidate.Artifact.Id; artifactKind = $Candidate.Artifact.Kind
    }
    foreach ($key in $identity.Keys) {
        if ($draft[$key] -isnot [string] -or -not [string]::Equals($draft[$key], $identity[$key], [StringComparison]::Ordinal)) {
            throw 'The draft does not match the eligible occurrence and available artifact.'
        }
    }
    if ($draft['summary'] -isnot [string] -or $draft['actions'] -isnot [array] -or $draft['ideas'] -isnot [array]) {
        throw 'Supply a concise meeting summary and explicit action and idea arrays.'
    }
    $summary = ConvertTo-WikiText $draft.summary 1000
    if (-not $summary) { throw 'Supply a readable, evidenced meeting summary.' }
    $excluded = 0
    $taskSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $tasks = @(foreach ($action in $draft.actions) {
        if ($action -isnot [System.Collections.IDictionary] -or $action['text'] -isnot [string] -or
            $action['ownerEvidence'] -isnot [string] -or $action.ownerEvidence -cnotmatch '\A(?:explicit|uncertain)\z' -or
            $action['dateEvidence'] -isnot [string] -or $action.dateEvidence -cnotmatch '\A(?:supported|unknown)\z') {
            throw 'Each action needs text and explicit ownership and date evidence statuses.'
        }
        if ($action.ownerEvidence -cne 'explicit' -or $action['ownerId'] -isnot [string] -or
            -not [string]::Equals($AccountId, $action.ownerId, [StringComparison]::Ordinal)) {
            $excluded++
            continue
        }
        $text = ConvertTo-WikiText $action.text 320
        if (-not $text) { throw 'An owned action needs a readable description.' }
        if ($action.dateEvidence -eq 'supported') {
            $date = [datetime]::MinValue
            if ($action['dueDate'] -isnot [string] -or -not [datetime]::TryParseExact($action.dueDate, 'yyyy-MM-dd',
                    [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$date)) {
                throw 'A supported due date must be an exact calendar date (YYYY-MM-DD).'
            }
            $text += " (Due: $($action.dueDate))"
        }
        if ($taskSet.Add($text)) { $text }
    })
    $ideaSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $ideas = @(foreach ($idea in $draft.ideas) {
        if ($idea -isnot [string]) { throw 'Each idea must be a short, source-supported statement.' }
        $text = ConvertTo-WikiText $idea 320
        if (-not $text) { throw 'An idea needs a readable description.' }
        if ($ideaSet.Add($text)) { $text }
    })
    return [pscustomobject]@{ Summary = $summary; Tasks = $tasks; Ideas = $ideas; ExcludedActions = $excluded }
}

function Get-ExistingMeetingRecords([string]$Root, [string]$Id) {
    $fileName = "meeting-$Id.md"
    $tasksPath = Join-Path $Root 'tasks' $fileName
    $ideasPath = Join-Path $Root 'ideas' $fileName
    $existing = Get-ExistingCapture $Root $fileName
    $tasks = Get-VaultItem $tasksPath
    $ideas = Get-VaultItem $ideasPath
    if ($existing) {
        $page = Get-VaultItem (Join-Path ([IO.Path]::GetDirectoryName($existing.Path)) 'index.md')
        if ($tasks -isnot [IO.FileInfo] -or $ideas -isnot [IO.FileInfo] -or $page -isnot [IO.FileInfo] -or
            -not [IO.File]::ReadAllText($page.FullName, $encoding).Contains("](<$fileName>)")) {
            throw "Meeting records are incomplete at '$($existing.Path)'. Existing files were not overwritten."
        }
        return [pscustomobject]@{ Status = 'duplicate'; NotePath = $existing.Path; TasksPath = $tasksPath; IdeasPath = $ideasPath }
    }
    if ($tasks -or $ideas) { throw "Partial meeting records exist for '$Id'. Existing files were not overwritten." }
}

function Write-WorkMeetingRecords([string]$Root, $Candidate, [string]$AccountId, [string]$Topic, [string]$Json,
    [string[]]$TopicNames, [scriptblock]$CheckBinding) {
    $existing = Get-ExistingMeetingRecords $Root $Candidate.Id
    if ($existing) {
        Set-MeetingTopicReview $Root $Candidate $false
        return $existing
    }
    if ($Candidate.SelectedTopicId) {
        if (($Topic -and $Topic -cne $Candidate.SelectedTopicId) -or -not $Json) {
            throw "Use the saved review topic '$($Candidate.SelectedTopicId)' and supply an evidenced draft."
        }
        $Topic = $Candidate.SelectedTopicId
    }
    if (-not ($Topic -or $TopicNames)) {
        if ($Json) { throw 'Defer topic routing without passing a meeting draft.' }
        Set-MeetingTopicReview $Root $Candidate $true
        return [pscustomobject]@{ Status = 'needs-topic'; CandidateId = $Candidate.Id }
    }

    $catalog = if (-not $TopicNames) { Get-TopicCatalog $Root $Topic }
    if ($TopicNames -and -not $Json) { throw 'An explicit meeting topic path requires an evidenced draft.' }
    if (-not $Candidate.Artifact.SourceUrl) { throw 'No exact, usable source link was returned for the eligible occurrence.' }
    $draft = Get-MeetingRecordDraft $Candidate $AccountId $Json
    $heading = if ($Candidate.Subject) { ConvertTo-WikiText $Candidate.Subject 160 } else { 'Meeting' }
    if ($TopicNames) {
        $vault = & $CheckBinding
        $catalog = Get-OrCreateWikiTopicPath $vault (Get-WikiTopicIndex $Root) $TopicNames $CheckBinding `
            -RequiredTopicId $Candidate.SelectedTopicId
    }
    $pageText = [IO.File]::ReadAllText($catalog.Path, $encoding)
    $folder = [IO.Path]::GetDirectoryName($catalog.Path)
    $fileName = "meeting-$($Candidate.Id).md"
    $notePath = Join-Path $folder $fileName
    $tasksPath = Join-Path $Root 'tasks' $fileName
    $ideasPath = Join-Path $Root 'ideas' $fileName
    $source = $Candidate.Artifact.SourceUrl.Replace('&', '&amp;')
    $toTasks = [IO.Path]::GetRelativePath($folder, $tasksPath).Replace('\', '/')
    $toIdeas = [IO.Path]::GetRelativePath($folder, $ideasPath).Replace('\', '/')
    $toNote = [IO.Path]::GetRelativePath((Split-Path -Parent $tasksPath), $notePath).Replace('\', '/')
    $meetingLink = "[Meeting](<$toNote>)"
    $taskLines = @($draft.Tasks | ForEach-Object { "- [ ] $_ $meetingLink" }) -join "`n"
    $ideaLines = @($draft.Ideas | ForEach-Object { "- $_ $meetingLink" }) -join "`n"
    if ($TopicNames) { $null = & $CheckBinding }
    foreach ($path in @($tasksPath, $ideasPath)) { [void][IO.Directory]::CreateDirectory((Split-Path -Parent $path)) }
    Write-NewWikiFile $tasksPath "# Tasks: $heading`n`n$meetingLink`n`n$taskLines`n"
    Write-NewWikiFile $ideasPath "# Ideas: $heading`n`n$meetingLink`n`n$ideaLines`n"
    Write-NewWikiFile $notePath "# $heading`n`nOccurred: $($Candidate.Start)`n`n$($draft.Summary)`n`n[Source](<$source>)`n`n[Topic](<index.md>) | [Tasks](<$toTasks>) | [Ideas](<$toIdeas>)`n"
    Set-WikiFile $catalog.Path ($pageText.TrimEnd("`r", "`n") + "`n`n- [$heading](<$fileName>)`n")
    Set-MeetingTopicReview $Root $Candidate $false
    return [pscustomobject]@{
        Status = 'filed'; NotePath = $notePath; TasksPath = $tasksPath; IdeasPath = $ideasPath
        TaskCount = $draft.Tasks.Count; IdeaCount = $draft.Ideas.Count; ExcludedActions = $draft.ExcludedActions
    }
}
