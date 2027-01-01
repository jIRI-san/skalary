#requires -Version 7.0

function Get-ScheduledWorkContext {
    $vault = Get-ApprovedWorkVault
    if (-not (Test-WorkId $ExpectedAccountId) -or -not $ApprovedArtifactKinds -or -not $TimeZone -or -not $SyncAt) {
        throw 'Scheduled work requires the approved account, artifact capabilities, time zone and exact visit time.'
    }
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById($TimeZone)
    $until = ConvertTo-WikiInstant $SyncAt
    if ($until -gt [DateTimeOffset]::UtcNow) { throw 'A scheduled work visit cannot end in the future.' }
    $kinds = @($ApprovedArtifactKinds | Sort-Object -CaseSensitive -Unique)
    $scope = Get-WikiDigest "$($vault.VaultId)`n$ExpectedAccountId`n$($zone.Id)`n$($kinds -join ',')"
    $path = Join-Path $vault.VaultRoot 'meeting-sync.json'
    $file = Get-VaultItem $path
    $raw = ''
    $state = @{ lastSuccess = $null; lastAttempt = $null; revisions = @{} }
    if ($file) {
        if ($file -isnot [IO.FileInfo]) { throw 'The meeting sync checkpoint is not a regular file.' }
        $raw = [IO.File]::ReadAllText($path, $encoding)
        $saved = $raw | ConvertFrom-Json -AsHashtable -NoEnumerate
        if ($saved -isnot [System.Collections.IDictionary] -or $saved['scope'] -cnotmatch '^[a-f0-9]{64}$' -or
            $saved['revisions'] -isnot [System.Collections.IDictionary] -or -not $saved['lastAttempt']) {
            throw 'The meeting sync checkpoint is invalid.'
        }
        if ($saved.scope -ceq $scope) { $state = $saved }
    }
    if ($state.lastAttempt -and $until -lt (ConvertTo-WikiInstant $state.lastAttempt.until)) {
        throw 'The requested visit predates the last recorded meeting sync attempt.'
    }
    $from = $until.AddHours(-4)
    $priorStart = if ($state.lastSuccess) {
        (ConvertTo-WikiInstant $state.lastSuccess.until).AddHours(-4)
    }
    elseif ($state.lastAttempt -and $state.lastAttempt.status -ceq 'incomplete') {
        ConvertTo-WikiInstant $state.lastAttempt.from
    }
    if ($priorStart -and $priorStart -lt $from) { $from = $priorStart }
    $earliest = $until.AddHours(-24)
    $clipped = $from -lt $earliest
    if ($clipped) { $from = $earliest }
    $window = New-WorkWindow $vault $zone $from $until
    $window.WindowId = Get-WikiDigest "$($window.WindowId)`n$scope`n$(Get-WikiDigest $raw)"
    $ruleSet = if ($MeetingRulesApproved) {
        if ('transcript' -cnotin $kinds) { throw 'Meeting rule approval requires an approved transcript capability.' }
        Read-WikiMeetingRuleSet $vault
    }
    $rules = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    if ($ruleSet) {
        $window.WindowId = Get-WikiDigest "$($window.WindowId)`n$($ruleSet.Revision)"
        foreach ($rule in $ruleSet.Rules) {
            if (-not $rule.paused) { $rules[$rule.id] = $rule }
        }
    }
    return [pscustomobject]@{
        Window = $window; Scope = $scope; Kinds = $kinds; Path = $path; State = $state; CatchUpClipped = $clipped
        MeetingRules = $rules; RuleRevision = if ($rules.Count) { $ruleSet.Revision }
    }
}

function Get-ScheduledReviewRevision($Context, [string]$Disposition, [string]$Revision) {
    if ($Disposition -cne 'pending') {
        # Old eligible review revisions did not prove that a usable source was present.
        $Revision = Get-WikiDigest "source-verified`n$Revision"
        if ($Context.RuleRevision) { return "${Disposition}:${Revision}:$($Context.RuleRevision)" }
    }
    return "${Disposition}:$Revision"
}

function Test-ScheduledReviewRevision($Context, [string]$Disposition, [string]$Revision, $SavedRevision) {
    if ($SavedRevision -isnot [string]) { return $false }
    $expected = Get-ScheduledReviewRevision $Context $Disposition $Revision
    if ([string]::Equals($SavedRevision, $expected, [StringComparison]::Ordinal)) { return $true }
    return -not $Context.RuleRevision -and $Disposition -cne 'pending' -and
        $SavedRevision -cmatch ('\A' + [regex]::Escape($expected) + ':[a-f0-9]{64}\z')
}

function Get-ScheduledCalendar($Context, [string]$Json) {
    $calendar = Read-WorkCalendar $Context.Window $Json -IncludeEvidenceRevision -ExpectedAccountId $ExpectedAccountId
    if ($calendar.Status -notin @('complete', 'incomplete')) {
        return [pscustomobject]@{ Status = 'blocked'; Reason = $calendar.Status; LastSuccess = $Context.State.lastSuccess }
    }
    $root = $Context.Window.VaultRoot
    $queue = Read-WorkReview (Join-Path $root 'meeting-review.json')
    $revisions = @{}
    $retained = @{}
    $alreadyFiled = 0
    $dismissed = 0
    $unchanged = 0
    $deferred = 0
    $unversioned = 0
    $toReadCount = 0
    $toRead = @(foreach ($occurrence in $calendar.Occurrences) {
        $id = Get-WikiDigest "$($calendar.AccountId)`n$($occurrence.EventId)"
        $prior = $queue[$id]
        if ($prior -and $prior['disposition'] -ceq 'dismissed') { $dismissed++; continue }
        if (Get-ExistingMeetingRecords $root $id) { $alreadyFiled++; continue }
        $revision = if ($occurrence.EvidenceRevision) {
            Get-WikiDigest (ConvertTo-Json -InputObject $occurrence -Compress)
        }
        if ($revision) {
            if ($prior -and -not $prior['topicId'] -and $prior['artifactStatus'] -is [string] -and
                [string]::Equals($prior.artifactStatus, 'available', [StringComparison]::Ordinal) -and
                ($prior['disposition'] -ceq 'pending' -or $prior['needsTopic']) -and
                (Test-ScheduledReviewRevision $Context $prior['disposition'] $revision $Context.State.revisions[$id])) {
                $retained[$id] = $Context.State.revisions[$id]
                $unchanged++
                continue
            }
        }
        if ($toReadCount -ge 20) { $deferred++; continue }
        $toReadCount++
        if ($revision) { $revisions[$id] = $revision } else { $unversioned++ }
        $occurrence
    })
    $calendar.Occurrences = $toRead
    return [pscustomobject]@{
        Status = 'ready'; Calendar = $calendar; Revisions = $revisions; Retained = $retained
        Coverage = [pscustomobject]@{
            CalendarStatus = $calendar.Status; Excluded = $calendar.Excluded; Unresolved = $calendar.Unresolved
            AlreadyFiled = $alreadyFiled; Dismissed = $dismissed; UnchangedReview = $unchanged
            ToRead = $toRead.Count; Deferred = $deferred; WithoutEvidenceRevision = $unversioned
            CatchUpClipped = $Context.CatchUpClipped
        }
    }
}

function Get-ScheduledWorkEvidence($Context, $Screen, [string]$Json) {
    $intake = Save-WorkIntake $Context.Window $Screen.Calendar $Json -InspectOnly -ApprovedKinds $Context.Kinds
    $occurrences = ConvertTo-Json -InputObject $Screen.Calendar.Occurrences -Compress
    $evidence = [pscustomobject]@{
        Status = 'ready'; Coverage = $Screen.Coverage; Candidates = $intake.Candidates
        InputId = Get-WikiDigest "$($intake.ReviewId)`n$occurrences`n$(ConvertTo-Json -InputObject $Screen.Coverage -Compress)"
    }
    if ($Context.MeetingRules.Count) {
        $evidence | Add-Member -NotePropertyName MeetingRules -NotePropertyValue @($Context.MeetingRules.Values | Sort-Object Name)
    }
    return $evidence
}

function Save-ScheduledWorkVisit($Context, $Screen, $Evidence, [string]$RoutingJson) {
    if ($ExpectedInputId -cne $Evidence.InputId) { throw 'Scheduled evidence changed. Inspect the current evidence before applying.' }
    $routing = ConvertFrom-WorkMeetingJson $RoutingJson
    if ($routing -isnot [array]) { throw 'Supply scheduled topic outcomes as a JSON array, including when empty.' }
    $eligible = @{}
    foreach ($candidate in $Evidence.Candidates) {
        if ($candidate.State -eq 'eligible') { $eligible[$candidate.Id] = $candidate }
    }
    $ruleResults = Read-ScheduledMeetingRuleResults $Context.MeetingRules $eligible $MeetingRuleResultsJson
    $routes = @{}
    foreach ($route in $routing) {
        if ($route -isnot [System.Collections.IDictionary] -or -not (Test-WorkId $route['id']) -or
            -not $eligible.ContainsKey($route.id) -or $routes.ContainsKey($route.id) -or
            -not $route.Contains('topicId')) {
            throw 'Scheduled topic outcomes must identify unique eligible candidates and an explicit topic or null.'
        }
        $routes[$route.id] = $route
        if (-not $eligible[$route.id].Artifact.SourceUrl) { continue }
        if ($null -ne $route.topicId) {
            if ($route.topicId -isnot [string] -or $route.topicId -cnotmatch $topicPattern -or -not $route['draft']) {
                throw 'A clear work topic requires the exact topic ID and evidenced meeting draft.'
            }
            $null = Get-TopicCatalog $Context.Window.VaultRoot $route.topicId
            $null = Get-MeetingRecordDraft $eligible[$route.id] $ExpectedAccountId (ConvertTo-Json -InputObject $route.draft -Depth 10 -Compress)
        }
        elseif ($null -ne $route['draft']) { throw 'An unresolved topic must not carry a meeting draft.' }
        if ($eligible[$route.id].SelectedTopicId -and $route.topicId -cne $eligible[$route.id].SelectedTopicId) {
            throw 'Use the saved review topic for the eligible occurrence, or omit its route when evidence is unavailable.'
        }
    }

    $intake = Save-WorkIntake $Context.Window $Screen.Calendar $ObservationJson -ApprovedKinds $Context.Kinds
    $blocked = [Collections.Generic.List[object]]::new()
    $ruleGaps = [Collections.Generic.List[object]]::new()
    $ruleTasks = [Collections.Generic.List[object]]::new()
    $unrouted = 0
    $records = @(:occurrence foreach ($candidate in $intake.Candidates) {
        if ($candidate.State -eq 'eligible') {
            if (-not $candidate.Artifact.SourceUrl) {
                $blocked.Add([pscustomobject]@{ Id = $candidate.Id; ArtifactStatus = $candidate.ArtifactStatus; Reason = 'missing-source' })
                continue
            }
            if ($Context.MeetingRules.Count) {
                $outcomes = $ruleResults[$candidate.Id]
                $gap = Get-ScheduledMeetingRuleGap $Context.MeetingRules $candidate $outcomes
                if ($gap) {
                    $ruleGaps.Add([pscustomobject]@{ CandidateId = $candidate.Id; Reason = $gap })
                    continue
                }
                $matchesToApply = @(foreach ($outcome in $outcomes) {
                    $path = Get-MeetingRuleTaskPath $Context.Window.VaultRoot $candidate.Id $outcome.ruleId
                    $item = Get-VaultItem $path
                    if ($item -and -not (Read-MeetingRuleTask $item $outcome.ruleId)) {
                        $ruleGaps.Add([pscustomobject]@{ CandidateId = $candidate.Id; RuleId = $outcome.ruleId; Reason = 'invalid-existing-task' })
                        continue occurrence
                    }
                    if ($outcome.status -ceq 'match') {
                        [pscustomobject]@{ RuleId = $outcome.ruleId; Reason = $outcome.reason; Path = $path; Exists = [bool]$item }
                    }
                })
                foreach ($match in $matchesToApply) {
                    $status = if ($match.Exists) { 'existing' } else {
                        Write-MeetingRuleTask $match.Path $Context.MeetingRules[$match.RuleId] $candidate $match.Reason
                        'created'
                    }
                    $ruleTasks.Add([pscustomobject]@{ Status = $status; CandidateId = $candidate.Id; RuleId = $match.RuleId; Path = $match.Path })
                }
            }
            $route = $routes[$candidate.Id]
            if (-not $route) { $unrouted++; continue }
            $draftJson = if ($null -ne $route['draft']) { ConvertTo-Json -InputObject $route.draft -Depth 10 -Compress }
            $result = Write-WorkMeetingRecords $Context.Window.VaultRoot $candidate $ExpectedAccountId $route.topicId $draftJson
            $result
            if ($result.Status -eq 'needs-topic' -and $Screen.Revisions.ContainsKey($candidate.Id)) {
                $Screen.Retained[$candidate.Id] = Get-ScheduledReviewRevision $Context $candidate.Disposition $Screen.Revisions[$candidate.Id]
            }
        }
        elseif ($candidate.State -eq 'review' -and $Screen.Revisions.ContainsKey($candidate.Id)) {
            $Screen.Retained[$candidate.Id] = Get-ScheduledReviewRevision $Context $candidate.Disposition $Screen.Revisions[$candidate.Id]
        }
        elseif ($candidate.State -eq 'blocked') { $blocked.Add(($candidate | Select-Object Id, ArtifactStatus)) }
    })
    $status = if ($Screen.Calendar.Status -eq 'incomplete' -or $Screen.Coverage.Deferred -or $blocked.Count -or $unrouted -or $ruleGaps.Count) {
        'incomplete'
    }
    else { 'complete' }
    $attempt = @{ from = $Context.Window.From; until = $Context.Window.Until; status = $status }
    $success = if ($status -eq 'complete') { $attempt } else { $Context.State.lastSuccess }
    $state = [ordered]@{ scope = $Context.Scope; lastSuccess = $success; lastAttempt = $attempt; revisions = $Screen.Retained }
    Set-WikiFile $Context.Path (($state | ConvertTo-Json -Depth 6 -Compress) + "`n")
    $result = [pscustomobject]@{
        Status = $status; LastSuccess = $success; Coverage = $Screen.Coverage
        From = $Context.Window.From; Until = $Context.Window.Until
        BlockedArtifacts = $blocked.ToArray(); Unrouted = $unrouted; Records = $records
        PendingAttendance = @($intake.Candidates | Where-Object State -EQ 'review').Count
    }
    if ($Context.MeetingRules.Count) {
        $result | Add-Member -NotePropertyMembers @{ RuleTasks = $ruleTasks.ToArray(); RuleGaps = $ruleGaps.ToArray() }
    }
    return $result
}

function Invoke-ScheduledWorkSync {
    $context = Get-ScheduledWorkContext
    if ($Action -eq 'PrepareScheduledSync') {
        $context.Window | Add-Member -NotePropertyMembers @{
            LastSuccess = $context.State.lastSuccess; CatchUpClipped = $context.CatchUpClipped
        }
        if ($context.MeetingRules.Count) { $context.Window | Add-Member -NotePropertyName UseMeetingRules -NotePropertyValue $true }
        return $context.Window
    }
    if ($ExpectedWindowId -cne $context.Window.WindowId) {
        if ($MeetingRulesApproved) { throw 'Scheduled work window, checkpoint or rule settings changed. Start a newly admitted visit.' }
        throw 'Scheduled work window or checkpoint changed. Start a newly admitted visit.'
    }
    $screen = Get-ScheduledCalendar $context $CalendarJson
    if ($screen.Status -eq 'blocked') { return $screen }
    if ($Action -eq 'ScreenScheduledCalendar') {
        return [pscustomobject]@{
            Status = 'ready'; Occurrences = $screen.Calendar.Occurrences; Coverage = $screen.Coverage
            LastSuccess = $context.State.lastSuccess
        }
    }
    if ($Action -eq 'InspectScheduledEvidence') {
        return Get-ScheduledWorkEvidence $context $screen $ObservationJson
    }

    return Invoke-WorkMeetingWrite $context.Window {
        $current = Get-ScheduledWorkContext
        if ($ExpectedWindowId -cne $current.Window.WindowId) {
            if ($MeetingRulesApproved) { throw 'Scheduled work checkpoint or rule settings changed. Stop without filing.' }
            throw 'Another scheduled visit changed the checkpoint. Stop without filing.'
        }
        $screen = Get-ScheduledCalendar $current $CalendarJson
        $evidence = Get-ScheduledWorkEvidence $current $screen $ObservationJson
        return Save-ScheduledWorkVisit $current $screen $evidence $RoutingJson
    }
}
