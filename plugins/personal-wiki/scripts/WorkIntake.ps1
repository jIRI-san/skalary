#requires -Version 7.0

function ConvertFrom-WorkMeetingToken([Newtonsoft.Json.Linq.JToken]$Token) {
    if ($Token -is [Newtonsoft.Json.Linq.JObject]) {
        $fields = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::Ordinal)
        foreach ($property in $Token.Properties()) {
            $fields.Add($property.Name, (ConvertFrom-WorkMeetingToken $property.Value))
        }
        return ,$fields
    }
    if ($Token -is [Newtonsoft.Json.Linq.JArray]) {
        $items = [Collections.Generic.List[object]]::new($Token.Count)
        foreach ($item in $Token) { $items.Add((ConvertFrom-WorkMeetingToken $item)) }
        return ,$items.ToArray()
    }
    if ($Token -is [Newtonsoft.Json.Linq.JValue]) { return $Token.Value }
    throw 'Expected a JSON object, array, or scalar in work meeting input.'
}

function ConvertFrom-WorkMeetingJson([string]$Json) {
    # Use PowerShell's bundled reader so ISO-looking strings also survive on 7.0-7.4.
    $reader = [Newtonsoft.Json.JsonTextReader]::new([IO.StringReader]::new($Json))
    try {
        $reader.DateParseHandling = 'None'
        $settings = [Newtonsoft.Json.Linq.JsonLoadSettings]@{ DuplicatePropertyNameHandling = 'Error' }
        $value = [Newtonsoft.Json.Linq.JToken]::Load($reader, $settings)
        if ($reader.Read()) { throw 'Expected a single work meeting JSON value.' }
        return ,(ConvertFrom-WorkMeetingToken $value)
    }
    finally { $reader.Close() }
}

function Get-WorkWindow {
    $vault = Get-ApprovedWorkVault
    if (-not $TimeZone) { throw 'Supply the named time zone for the work calendar window.' }
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById($TimeZone)
    $start = ConvertTo-WikiInstant $From $zone
    $end = ConvertTo-WikiInstant $Until $zone
    return New-WorkWindow $vault $zone $start $end
}

function New-WorkWindow($Vault, [TimeZoneInfo]$Zone, [DateTimeOffset]$Start, [DateTimeOffset]$End) {
    if ($Start -ge $End) { throw 'The calendar window end must be after its start.' }
    $startText = [TimeZoneInfo]::ConvertTime($Start, $Zone).ToString('o')
    $endText = [TimeZoneInfo]::ConvertTime($End, $Zone).ToString('o')
    return [pscustomobject]@{
        Status = 'ready'; VaultRoot = $Vault.VaultRoot; VaultId = $Vault.VaultId; TimeZone = $Zone.Id; From = $startText; Until = $endText
        WindowId = Get-WikiDigest "$($Vault.VaultRoot)`n$($Vault.VaultId)`n$($Zone.Id)`n$startText`n$endText"
    }
}

function Test-WorkId($Value) {
    return $Value -is [string] -and -not [string]::IsNullOrWhiteSpace($Value) -and
        $Value.Length -le 4096 -and $Value -notmatch '\p{Cc}'
}

function Test-WorkSourceLink($Value) {
    $uri = $null
    return $Value -is [string] -and $Value.Length -le 4096 -and $Value -notmatch '[\s\p{Cc}<>\\]' -and
        [uri]::TryCreate($Value, [UriKind]::Absolute, [ref]$uri) -and $uri.Scheme -ceq 'https' -and
        -not $uri.UserInfo -and $uri.Query -notmatch '(?:[?&])(?:sig|token|access_token|authkey|x-amz-signature)='
}

function Get-WorkCalendarOccurrence($Event, $Start, $End, $Now, $Zone, [switch]$IncludeEvidenceRevision) {
    if ($Event['isCancelled'] -isnot [bool] -or $Event['isOnlineMeeting'] -isnot [bool]) { return 'unresolved' }
    if ($Event.isCancelled -or -not $Event.isOnlineMeeting) { return 'excluded' }
    if ($Event['type'] -isnot [string] -or $Event.type -cnotmatch '\A(?:singleInstance|occurrence|exception|seriesMaster)\z' -or
        ($Event.Contains('isAllDay') -and $Event['isAllDay'] -isnot [bool])) { return 'unresolved' }
    if ($Event['isAllDay'] -eq $true -or $Event.type -ceq 'seriesMaster') { return 'excluded' }
    $seriesMasterId = $Event['seriesMasterId']
    if (($null -ne $seriesMasterId -or $Event.type -cne 'singleInstance') -and -not (Test-WorkId $seriesMasterId)) {
        return 'unresolved'
    }
    if ($null -ne $Event['subject'] -and $Event['subject'] -isnot [string]) { return 'unresolved' }
    try {
        $started = ConvertTo-WikiInstant $Event['start']
        $ended = ConvertTo-WikiInstant $Event['end']
    }
    catch [FormatException] { return 'unresolved' }
    if ($ended -le $started) { return 'unresolved' }
    if ($started -lt $Start -or $ended -gt $End -or $ended -gt $Now) { return 'excluded' }
    $link = $Event['joinUrl']
    if ($null -ne $link) {
        $uri = $null
        if ($link -isnot [string] -or $link -match '[\s\p{Cc}]' -or
            -not [uri]::TryCreate($link, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -cne 'https' -or $uri.UserInfo) {
            return 'unresolved'
        }
    }
    $subject = ConvertTo-WikiSingleLineText ([string]$Event['subject'])
    if ($subject.Length -gt 160) {
        $limit = if ([char]::IsHighSurrogate($subject[159])) { 159 } else { 160 }
        $subject = $subject.Substring(0, $limit)
    }
    $row = [pscustomobject]@{
        EventId = $Event.id; SeriesMasterId = $seriesMasterId; Subject = $subject; Type = $Event.type
        Start = [TimeZoneInfo]::ConvertTime($started, $Zone).ToString('o')
        End = [TimeZoneInfo]::ConvertTime($ended, $Zone).ToString('o')
        JoinUrl = $link
    }
    if ($IncludeEvidenceRevision) {
        if ($null -ne $Event['evidenceRevision'] -and -not (Test-WorkId $Event['evidenceRevision'])) { return 'unresolved' }
        $row | Add-Member -NotePropertyName EvidenceRevision -NotePropertyValue $Event['evidenceRevision']
    }
    return $row
}

function Read-WorkCalendar($Window, [string]$Json, [switch]$IncludeEvidenceRevision, [string]$ExpectedAccountId) {
    $report = ConvertFrom-WorkMeetingJson $Json
    if ($report -isnot [System.Collections.IDictionary] -or
        $report['status'] -isnot [string] -or $report.status -cnotmatch '\A(?:complete|incomplete|denied|missing|unavailable)\z') {
        throw 'Supply the read-only Work IQ calendar result with its actual coverage or failure status.'
    }
    if ($report.status -notin @('complete', 'incomplete')) {
        return [pscustomobject]@{ Status = $report.status; WindowId = $Window.WindowId; Occurrences = @() }
    }
    if (-not (Test-WorkId $report['accountId'])) {
        return [pscustomobject]@{ Status = 'identity-unavailable'; WindowId = $Window.WindowId; Occurrences = @() }
    }
    if ($ExpectedAccountId -and -not [string]::Equals($report.accountId, $ExpectedAccountId, [StringComparison]::Ordinal)) {
        return [pscustomobject]@{ Status = 'account-mismatch'; WindowId = $Window.WindowId; Occurrences = @() }
    }
    if ($report['occurrences'] -isnot [array]) { throw 'Supply the calendar occurrences as a JSON array, including when empty.' }
    $start = ConvertTo-WikiInstant $Window.From
    $end = ConvertTo-WikiInstant $Window.Until
    $now = [DateTimeOffset]::UtcNow
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById($Window.TimeZone)
    $ids = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    $unresolved = 0
    # Keep excluded and unresolved rows in each exact-ID group until screening is complete.
    foreach ($event in $report.occurrences) {
        if ($event -isnot [System.Collections.IDictionary] -or -not (Test-WorkId $event['id'])) {
            $unresolved++
            continue
        }
        $row = Get-WorkCalendarOccurrence $event $start $end $now $zone -IncludeEvidenceRevision:$IncludeEvidenceRevision
        if (-not $ids.ContainsKey($event.id)) {
            $ids.Add($event.id, $row)
            continue
        }
        $prior = $ids[$event.id]
        if (-not [string]::Equals((ConvertTo-Json -InputObject $prior -Compress), (ConvertTo-Json -InputObject $row -Compress),
                [StringComparison]::Ordinal)) { $ids[$event.id] = 'unresolved' }
    }
    $unresolved += @($ids.Values | Where-Object { $_ -is [string] -and $_ -ceq 'unresolved' }).Count
    return [pscustomobject]@{
        Status = if ($unresolved -or $report.status -eq 'incomplete') { 'incomplete' } else { 'complete' }
        WindowId = $Window.WindowId; AccountId = $report.accountId; Unresolved = $unresolved
        Excluded = @($ids.Values | Where-Object { $_ -is [string] -and $_ -ceq 'excluded' }).Count
        Occurrences = @($ids.Values | Where-Object { $_ -isnot [string] } |
                Sort-Object { ConvertTo-WikiInstant $_.Start }, EventId)
    }
}

function Read-WorkObservations([string]$Json, $Calendar) {
    $reported = ConvertFrom-WorkMeetingJson $Json
    if ($reported -isnot [array]) { throw 'Supply the Work IQ artifact observations as a JSON array, including when empty.' }
    $allowed = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($occurrence in $Calendar.Occurrences) { [void]$allowed.Add($occurrence.EventId) }
    $observations = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    foreach ($entry in $reported) {
        if ($entry -isnot [System.Collections.IDictionary] -or -not (Test-WorkId $entry['eventId']) -or
            -not $allowed.Contains($entry.eventId) -or $observations.ContainsKey($entry.eventId) -or
            $entry['status'] -isnot [string] -or $entry.status -cnotmatch '\A(?:available|missing|denied|incomplete|unavailable)\z') {
            throw 'Artifact observations must identify unique screened occurrences and their actual access status.'
        }
        if ($entry.status -eq 'available' -and
            (-not (Test-WorkId $entry['meetingId']) -or -not (Test-WorkId $entry['artifactId']) -or
                $entry['artifactKind'] -isnot [string] -or $entry.artifactKind -cnotmatch '\A(?:transcript|aiInsight)\z')) {
            throw 'An available artifact requires a resolved online meeting and exact transcript or AI insight identity.'
        }
        if ($null -ne $entry['sourceUrl'] -and ($entry.status -cne 'available' -or -not (Test-WorkSourceLink $entry['sourceUrl']))) {
            throw 'Supply a user-facing HTTPS source link only for an available artifact, without credentials or download tokens.'
        }
        $observations.Add($entry.eventId, $entry)
    }
    return $observations
}

function Read-WorkReview([string]$Path) {
    $file = Get-VaultItem $Path
    if (-not $file) { return [ordered]@{} }
    if ($file -isnot [IO.FileInfo]) { throw 'The work review queue is not a regular file.' }
    $queue = [IO.File]::ReadAllText($file.FullName, $encoding) | ConvertFrom-Json -AsHashtable -NoEnumerate
    if ($queue -isnot [System.Collections.IDictionary]) { throw 'The work review queue is invalid.' }
    foreach ($id in $queue.Keys) {
        if ($id -cnotmatch '^[a-f0-9]{64}$' -or $queue[$id] -isnot [System.Collections.IDictionary] -or
            ($queue[$id]['topicId'] -and ($queue[$id]['topicId'] -isnot [string] -or
                $queue[$id]['topicId'] -cnotmatch $topicPattern -or $queue[$id]['needsTopic'] -ne $true)) -or
            ($queue[$id]['disposition'] -cnotin @('pending', 'selected', 'dismissed') -and
                ($queue[$id]['disposition'] -cne 'none' -or $queue[$id]['needsTopic'] -ne $true))) {
            throw 'The work review queue contains an invalid entry.'
        }
    }
    return $queue
}

function New-WorkReviewEntry($Occurrence, [string]$ArtifactStatus, [string]$Disposition, [bool]$NeedsTopic,
    [string]$TopicChoice, [string]$EvidenceRevision, [string]$Attendance) {
    $entry = [ordered]@{
        eventId = $Occurrence.EventId; subject = $Occurrence.Subject; start = $Occurrence.Start; end = $Occurrence.End
        seriesMasterId = $Occurrence.SeriesMasterId; artifactStatus = $ArtifactStatus; disposition = $Disposition
    }
    if ($NeedsTopic) { $entry['needsTopic'] = $true }
    if ($NeedsTopic -and $TopicChoice) { $entry['topicId'] = $TopicChoice }
    if ($EvidenceRevision) { $entry['evidenceRevision'] = $EvidenceRevision }
    if ($Attendance) { $entry['attendance'] = $Attendance }
    return $entry
}

function Invoke-WorkMeetingWrite($Vault, [scriptblock]$Apply) {
    # All meeting writers share the lock, without creating a file for a rejected decision.
    $mutex = [Threading.Mutex]::new($false, "skalary-personal-wiki-$(Get-WikiVaultKey $Vault)")
    try {
        try { $acquired = $mutex.WaitOne(0) }
        catch [Threading.AbandonedMutexException] {
            $mutex.ReleaseMutex()
            throw 'An earlier meeting write was interrupted. Inspect the work vault before retrying.'
        }
        if (-not $acquired) { throw 'Another meeting write is active. Refresh or inspect intake before retrying.' }
        try { & $Apply }
        finally { $mutex.ReleaseMutex() }
    }
    finally { $mutex.Dispose() }
}

function Set-WorkReviewDisposition($Entry, [string]$Decision) {
    $Entry['disposition'] = $Decision
    if ($Decision -ceq 'dismissed') {
        [void]$Entry.Remove('needsTopic')
        [void]$Entry.Remove('topicId')
    }
}

function Get-WorkAttendance($Observation, [string]$EventId, [string]$AccountId) {
    if (-not $Observation) { return 'unknown' }
    $evidence = $Observation['attendance']
    if ($evidence -isnot [System.Collections.IDictionary] -or $evidence['eventId'] -isnot [string] -or
        $evidence['accountId'] -isnot [string] -or $evidence['kind'] -isnot [string] -or $evidence['joined'] -isnot [bool] -or
        -not [string]::Equals($evidence['eventId'], $EventId, [StringComparison]::Ordinal) -or
        -not [string]::Equals($evidence['accountId'], $AccountId, [StringComparison]::Ordinal)) { return 'unknown' }
    if ([string]::Equals($evidence.kind, 'organizer-report', [StringComparison]::Ordinal)) {
        if ($evidence.joined) { return 'confirmed' }
        return 'not-attended'
    }
    if ([string]::Equals($evidence.kind, 'transcript-participation', [StringComparison]::Ordinal) -and $evidence.joined) { return 'confirmed' }
    return 'unknown'
}

function Save-WorkIntake($Window, $Calendar, [string]$Json, [string[]]$Selection, [string]$ReviewId,
    [switch]$InspectOnly, [string[]]$Dismissal, [string[]]$ApprovedKinds) {
    if ([bool]($Selection -or $Dismissal) -ne [bool]$ReviewId -or ($Selection -and $Dismissal)) {
        throw 'Select or dismiss explicit review IDs against their current review result, not both in one call.'
    }
    $observations = Read-WorkObservations $Json $Calendar
    foreach ($observation in $observations.Values) {
        if ($ApprovedKinds -and $observation.status -ceq 'available' -and $observation.artifactKind -cnotin $ApprovedKinds) {
            throw 'The scheduled evidence uses an artifact capability outside the approved job scope.'
        }
    }
    $queuePath = Join-Path $Window.VaultRoot 'meeting-review.json'
    $queue = Read-WorkReview $queuePath
    $before = $queue | ConvertTo-Json -Depth 6 -Compress
    $records = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    $results = @(foreach ($occurrence in $Calendar.Occurrences) {
        $eventId = $occurrence.EventId
        $id = Get-WikiDigest "$($Calendar.AccountId)`n$eventId"
        $observation = $observations[$eventId]
        $availability = if ($observation) { $observation.status } else { 'unavailable' }
        $attendance = Get-WorkAttendance $observation $eventId $Calendar.AccountId
        $disposition = 'none'
        $prior = $queue[$id]
        $needsTopic = [bool]($prior -and $prior['needsTopic'] -eq $true -and $attendance -ne 'not-attended' -and
            $prior['disposition'] -ne 'dismissed')
        $topicChoice = if ($needsTopic) { $prior['topicId'] }
        $revision = if ($availability -eq 'available') {
            Get-WikiDigest (@($observation.meetingId, $observation.artifactId, $observation.artifactKind, $attendance) |
                    ConvertTo-Json -AsArray -Compress)
        }
        if ($prior -and $prior['disposition'] -in @('selected', 'dismissed')) { $disposition = $prior['disposition'] }
        elseif ($attendance -eq 'unknown') { $disposition = 'pending' }
        if ($disposition -ne 'none' -or $needsTopic) {
            $queue[$id] = New-WorkReviewEntry $occurrence $availability $disposition $needsTopic $topicChoice $revision $attendance
        }
        elseif ($queue.Contains($id)) { [void]$queue.Remove($id) }
        $result = [pscustomobject]@{
            Id = $id; EventId = $eventId; SeriesMasterId = $occurrence.SeriesMasterId
            Subject = $occurrence.Subject; Start = $occurrence.Start; End = $occurrence.End
            Attendance = $attendance; ArtifactStatus = $availability; Disposition = $disposition
            NeedsTopic = $needsTopic; SelectedTopicId = $topicChoice; EvidenceRevision = $revision
            CanSelect = $disposition -eq 'pending' -and $availability -in @('available', 'incomplete')
            CanDismiss = $disposition -eq 'pending' -or $needsTopic
            State = if ($disposition -eq 'dismissed') { 'dismissed' }
                    elseif ($attendance -eq 'not-attended') { 'not-attended' }
                    elseif ($availability -ne 'available') { 'blocked' }
                    elseif ($disposition -eq 'pending') { 'review' } else { 'eligible' }
            Artifact = if ($availability -eq 'available') {
                [pscustomobject]@{
                    MeetingId = $observation.meetingId; Id = $observation.artifactId; Kind = $observation.artifactKind
                    SourceUrl = $observation['sourceUrl']
                }
            }
        }
        $records.Add($id, $result)
        $result
    })
    $current = $queue | ConvertTo-Json -Depth 6 -Compress
    $projection = ConvertTo-Json -InputObject $results -Depth 6 -Compress
    $expected = Get-WikiDigest "$($Window.WindowId)`n$($Calendar.AccountId)`n$current`n$projection"
    if ($Selection -or $Dismissal) {
        if ($ReviewId -cne $expected) { throw 'The meeting review changed. Review the current batch before deciding.' }
        $ids = if ($Selection) { $Selection } else { $Dismissal }
        foreach ($id in $ids) {
            if (-not $records.ContainsKey($id) -or
                ($Selection -and -not $records[$id].CanSelect) -or ($Dismissal -and -not $records[$id].CanDismiss)) {
                if ($Selection) { throw "Candidate '$id' is not selectable in this batch." }
                throw "Candidate '$id' is not dismissible in this batch."
            }
        }
        foreach ($id in $ids) {
            $disposition = if ($Selection) { 'selected' } else { 'dismissed' }
            Set-WorkReviewDisposition $queue[$id] $disposition
            $records[$id].Disposition = $disposition
            $records[$id].CanSelect = $false
            $records[$id].CanDismiss = $false
            if ($Dismissal) {
                $records[$id].NeedsTopic = $false
                $records[$id].SelectedTopicId = $null
                $records[$id].State = 'dismissed'
            }
            elseif ($records[$id].ArtifactStatus -eq 'available') { $records[$id].State = 'eligible' }
        }
    }
    $serialized = $queue | ConvertTo-Json -Depth 6 -Compress
    if (-not $InspectOnly -and $serialized -cne $before) { Set-WikiFile $queuePath "$serialized`n" }
    return [pscustomobject]@{
        Status = $Calendar.Status; WindowId = $Window.WindowId; Excluded = $Calendar.Excluded; Unresolved = $Calendar.Unresolved
        ReviewId = if (-not ($Selection -or $Dismissal)) { $expected }; Candidates = $results
    }
}
