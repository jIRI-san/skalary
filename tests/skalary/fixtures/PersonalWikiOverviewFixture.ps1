#requires -Version 7.0

function New-PersonalWikiOverviewFixture([string]$Root, [string]$Wiki) {
    if (Test-Path -LiteralPath $Root) { throw 'Use an unused disposable directory for Wiki Overview fixtures.' }
    $previous = $env:COPILOT_HOME
    try {
        $env:COPILOT_HOME = Join-Path $Root 'copilot'
        $personal = & $Wiki -Action SetConfig -VaultPath (Join-Path $Root 'personal') -Mode Setup -Confirmed
        $work = $personal
        $workKey = (& $Wiki -Action ShowConfig -Scope Work).VaultKey
        $approval = @{ WorkScopeApproved = $true; ExpectedVaultRoot = $work.VaultRoot; ExpectedVaultId = $work.VaultId }
        $topic = & $Wiki -Action NewTopic -Title 'Coastal water' -Description '<em>personal-only</em>'
        $other = & $Wiki -Action NewTopic -Title 'Separate topic' -Description 'Other topic.'
        $workTopic = & $Wiki -Action NewTopic -Scope Work @approval -Title 'Field review' -Description 'Synthetic meeting notes.'
        foreach ($target in @($topic.Id, $other.Id, 'inbox')) {
            $source = & $Wiki -Action InspectCapture -Url "https://example.org/wiki/$target"
            $captureArgs = if ($target -ne 'inbox') { @{ TopicId = $target } } else { @{} }
            $captured = & $Wiki -Action Capture -Url $source.SourceUrl -ExpectedVaultRoot $personal.VaultRoot `
                -ExpectedVaultId $personal.VaultId -Summary "Reference for $target" @captureArgs
            Add-Content -LiteralPath $captured.Path -Encoding utf8 '<em>Source markup remains text.</em>'
        }

        $taskDir = New-Item -ItemType Directory -Path (Join-Path $personal.VaultRoot 'tasks')
        @(
            '- [ ] Overdue sample (Due: 2025-11-05)',
            '- [ ] Today sample (Due: 2025-11-06)',
            '- [ ] Friday sample (Due: 2025-11-07)',
            '- [ ] Saturday sample (Due: 2025-11-08)',
            '- [ ] Sunday sample (Due: 2025-11-09)',
            '- [ ] Next Monday sample (Due: 2025-11-10)',
            '- [ ] Undated sample',
            '- [x] Completed sample (Due: 2025-11-06)'
        ) | Set-Content -LiteralPath (Join-Path $taskDir.FullName 'sample.md') -Encoding utf8
        $null = & $Wiki -Action WriteMorningBrief -ExpectedVaultRoot $personal.VaultRoot -ExpectedVaultId $personal.VaultId `
            -AsOf '2025-11-06T08:00:00-08:00' -TimeZone 'America/Los_Angeles'
        $null = & $Wiki -Action WriteMorningBrief -ExpectedVaultRoot $personal.VaultRoot -ExpectedVaultId $personal.VaultId `
            -AsOf '2025-11-05T08:00:00-08:00' -TimeZone 'America/Los_Angeles'

        $input = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PersonalWikiWorkIntake.json') -Raw |
            ConvertFrom-Json -AsHashtable
        $meeting = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'PersonalWikiMeetingRecords.json') -Raw |
            ConvertFrom-Json -AsHashtable
        ($input.observations | Where-Object eventId -CEQ 'calendar-confirmed')['sourceUrl'] = $meeting.sourceUrl
        ($input.observations | Where-Object eventId -CEQ 'calendar-series-a')['sourceUrl'] = 'https://example.org/fixture/recap/series-a'
        $receipt = $approval + @{ From = '2025-11-01'; Until = '2025-11-04'; TimeZone = 'America/Los_Angeles' }
        $receipt.ExpectedWindowId = (& $Wiki -Action PrepareWorkIntake @receipt).WindowId
        $receipt.CalendarJson = ConvertTo-Json -InputObject $input.calendar -Depth 10 -Compress
        $receipt.ObservationJson = ConvertTo-Json -InputObject $input.observations -Depth 10 -Compress
        $intake = & $Wiki -Action ReceiveWorkIntake @receipt
        $uncertain = $intake.Candidates | Where-Object EventId -CEQ 'calendar-series-a'
        $denied = $intake.Candidates | Where-Object EventId -CEQ 'calendar-series-b'
        $confirmed = $intake.Candidates | Where-Object EventId -CEQ 'calendar-confirmed'
        $null = & $Wiki -Action WriteMeetingRecords @receipt -CandidateId $confirmed.Id

        [pscustomobject]@{
            Home = $env:COPILOT_HOME; Personal = $personal.VaultRoot; Work = $work.VaultRoot; WorkId = $work.VaultId
            WorkKey = $workKey; TopicId = $topic.Id; OtherTopicId = $other.Id; WorkTopicId = $workTopic.Id
            UncertainId = $uncertain.Id; DeniedId = $denied.Id; ConfirmedId = $confirmed.Id
            Receipt = $receipt; Draft = $meeting.draft
        }
    }
    finally { $env:COPILOT_HOME = $previous }
}

function New-PersonalWikiRuleOverviewFixture([string]$Root, [string]$Wiki) {
    $fixture = New-PersonalWikiOverviewFixture $Root $Wiki
    $previous = $env:COPILOT_HOME
    try {
        $env:COPILOT_HOME = $fixture.Home
        $specs = @(
            @{ name = 'Instrument <reliability>'; reason = 'Recheck the [aperture] in cold conditions.' }
            @{ name = 'Field procedure'; reason = 'Review the revised cold-weather measurement procedure.' }
        )
        $prompt = 'Inspect fixture discussion for review topics.'
        $rules = @(foreach ($spec in $specs) {
            $ruleArgs = @{ VaultKey = $fixture.WorkKey; Title = $spec.name; RulePrompt = $prompt }
            $preview = & $Wiki -Action PreviewMeetingRule @ruleArgs
            $rule = & $Wiki -Action AddMeetingRule @ruleArgs -ExpectedInputId $preview.InputId -Confirmed
            [pscustomobject]@{ RuleId = $rule.RuleId; Name = $spec.name; Reason = $spec.reason }
        })
        $calendar = $fixture.Receipt.CalendarJson | ConvertFrom-Json -AsHashtable
        $calendar.occurrences = @($calendar.occurrences | Where-Object id -CEQ 'calendar-confirmed')
        $observations = @($fixture.Receipt.ObservationJson | ConvertFrom-Json -AsHashtable |
            Where-Object eventId -CEQ 'calendar-confirmed')
        [void]$observations[0].Remove('rawTranscript')
        $job = @{
            WorkScopeApproved = $true; ExpectedVaultRoot = $fixture.Work; ExpectedVaultId = $fixture.WorkId
            ExpectedAccountId = $calendar.accountId; TimeZone = $fixture.Receipt.TimeZone; SyncAt = '2025-11-01T14:00:00-07:00'
            ApprovedArtifactKinds = @('transcript'); MeetingRulesApproved = $true
        }
        $admitted = @{
            ExpectedWindowId = (& $Wiki -Action PrepareScheduledSync @job).WindowId
            CalendarJson = ConvertTo-Json -InputObject $calendar -Depth 10 -Compress
            ObservationJson = ConvertTo-Json -InputObject $observations -Depth 10 -Compress
        }
        $evidence = & $Wiki -Action InspectScheduledEvidence @job @admitted
        $candidate = $evidence.Candidates[0]
        $outcomes = @(foreach ($rule in $rules) {
            @{
                id = $candidate.Id; ruleId = $rule.RuleId; eventId = $candidate.EventId
                onlineMeetingId = $candidate.Artifact.MeetingId; artifactId = $candidate.Artifact.Id
                status = 'match'; reason = $rule.Reason
            }
        })
        $routes = @(@{ id = $candidate.Id; topicId = $fixture.WorkTopicId; draft = $fixture.Draft })
        $result = & $Wiki -Action CompleteScheduledSync @job @admitted -ExpectedInputId $evidence.InputId `
            -RoutingJson (ConvertTo-Json -InputObject $routes -Depth 10 -Compress) `
            -MeetingRuleResultsJson (ConvertTo-Json -InputObject $outcomes -Compress)
        if ($result.Status -cne 'complete' -or $result.RuleTasks.Count -ne 2 -or $result.Records[0].Status -cne 'filed') {
            throw 'The rule fixture did not produce both matches and file the meeting.'
        }

        $edit = @{ VaultKey = $fixture.WorkKey; RuleId = $rules[0].RuleId; Title = 'Renamed rule'; RulePrompt = $prompt }
        $preview = & $Wiki -Action PreviewMeetingRule @edit -RuleChange Edit
        $null = & $Wiki -Action EditMeetingRule @edit -ExpectedInputId $preview.InputId -Confirmed
        $fixture | Add-Member -NotePropertyMembers @{
            ExpectedMatches = @(foreach ($rule in $rules) {
                @{ RuleLabel = $rule.Name; Subject = $candidate.Subject; Occurred = $candidate.Start; Context = $rule.Reason }
            })
            RuleTaskPath = ($result.RuleTasks | Where-Object RuleId -CEQ $rules[0].RuleId).Path
            RuleSettingsPath = $preview.SettingsPath
        }
        return $fixture
    }
    finally { $env:COPILOT_HOME = $previous }
}
