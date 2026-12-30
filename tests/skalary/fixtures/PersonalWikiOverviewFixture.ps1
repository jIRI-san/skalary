#requires -Version 7.0

function New-PersonalWikiOverviewFixture([string]$Root, [string]$Wiki) {
    if (Test-Path -LiteralPath $Root) { throw 'Use an unused disposable directory for Wiki Overview fixtures.' }
    $previous = $env:COPILOT_HOME
    try {
        $env:COPILOT_HOME = Join-Path $Root 'copilot'
        $personal = & $Wiki -Action SetConfig -VaultPath (Join-Path $Root 'personal') -Mode Setup -Confirmed
        $work = & $Wiki -Action SetConfig -Scope Work -VaultPath (Join-Path $Root 'work') -Mode Setup -Confirmed -WorkScopeApproved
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
