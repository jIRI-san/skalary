#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native personal wiki' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        $native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $native -Name 'personal-wiki'
        $wiki = Join-Path $native 'personal-wiki' 'scripts' 'Invoke-PersonalWiki.ps1'
        $searchNode = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $fixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiCapture.json') -Raw |
            ConvertFrom-Json
        $searchFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiSearch.json') -Raw |
            ConvertFrom-Json
        $workFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiWorkIntake.json') -Raw |
            ConvertFrom-Json
        $meetingFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiMeetingRecords.json') -Raw |
            ConvertFrom-Json
        $scheduleFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiScheduledSync.json') -Raw |
            ConvertFrom-Json -AsHashtable
        $ruleFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiMeetingRules.json') -Raw |
            ConvertFrom-Json
        $teamsFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiTeamsIntake.json') -Raw |
            ConvertFrom-Json -AsHashtable

        function Select-Wiki([string]$Path) {
            $preview = & $wiki -Action PreviewConfig -VaultPath $Path
            & $wiki -Action SetConfig -VaultPath $preview.VaultRoot -Mode $preview.Mode `
                -ExpectedVaultId $preview.VaultId -Confirmed
        }

        function Save-FixtureCapture($Inspection, [string]$Summary, [string]$TopicId, [switch]$Unreadable) {
            & $wiki -Action Capture -Url $Inspection.SourceUrl -ExpectedVaultRoot $Inspection.VaultRoot `
                -ExpectedVaultId $Inspection.VaultId -Summary $Summary -TopicId $TopicId -Unreadable:$Unreadable
        }

        function Invoke-FixtureGit([string]$Root, [string[]]$Arguments) {
            git -C $Root @Arguments
            if ($LASTEXITCODE -ne 0) { throw "Fixture Git command failed: $($Arguments[0])." }
        }

        function New-ProjectCheckout([string]$Root, [string]$Origin) {
            [void][IO.Directory]::CreateDirectory($Root)
            Invoke-FixtureGit $Root @('init', '-q')
            if ($Origin) { Invoke-FixtureGit $Root @('config', '--local', 'remote.origin.url', $Origin) }
        }

        function New-ProjectRoutingFixture([string]$Root) {
            $vault = Select-Wiki $Root
            $atlas = & $wiki -Action NewTopic -Title 'Atlas'
            $borealis = & $wiki -Action NewTopic -Title 'Borealis'
            $binding = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
            $prior = & $wiki -Action Capture @binding -Url 'https://example.org/atlas/prior' `
                -Summary 'Atlas API signing keys rotate by deployment.' -ProjectId $atlas.Id -TopicPath 'API'
            $deep = & $wiki -Action Capture @binding -Url 'https://example.org/atlas/tokens' `
                -Summary 'Atlas API authentication exchanges scoped tokens.' -ProjectId $atlas.Id `
                -TopicPath 'API','Authentication','Tokens'
            $other = & $wiki -Action Capture @binding -Url 'https://example.org/borealis/prior' `
                -Summary 'Borealis routing is out of project.' -ProjectId $borealis.Id -TopicPath 'API'
            $null = & $wiki -Action Capture @binding -Url 'https://example.org/inbox/prior' -Summary 'Inbox is out of project.'
            [pscustomobject]@{
                Atlas = $atlas.Id; Borealis = $borealis.Id; Prior = $prior; Deep = $deep; Other = $other
            }
        }

        function New-SearchFixtureNote([string]$Directory, [int]$Number, [string]$Text) {
            $name = 'ref-{0:x64}.md' -f $Number
            Set-Content -LiteralPath (Join-Path $Directory $name) -Encoding utf8 -Value @(
                '# example.org', '', $Text, '', "[Source](<https://example.org/fixtures/$Number>)"
            )
        }

        function Select-WorkWiki([string]$Path) {
            $preview = & $wiki -Action PreviewConfig -Scope Work -VaultPath $Path
            & $wiki -Action SetConfig -Scope Work -VaultPath $preview.VaultRoot -Mode $preview.Mode `
                -ExpectedVaultId $preview.VaultId -Confirmed -WorkScopeApproved
        }

        function New-WorkArguments($Selection) {
            return @{
                WorkScopeApproved = $true; ExpectedVaultRoot = $Selection.VaultRoot; ExpectedVaultId = $Selection.VaultId
                From = '2025-11-01'; Until = '2025-11-04'; TimeZone = 'America/Los_Angeles'
            }
        }

        function New-TeamsTaskFixtureRequest($Selection, [string]$Source, [string[]]$Items) {
            $request = (New-WorkArguments $Selection) + @{
                Scope = 'Work'; TeamsSource = $Source; ExpectedAccountId = $teamsFixture.accountId
                MessageLinks = @($Items | ForEach-Object { $teamsFixture[$_].link })
            }
            $batch = & $wiki -Action PrepareTeamsLinks @request
            $request.ExpectedInputId = $batch.InputId
            $request.ObservationJson = @{
                accountId = $teamsFixture.accountId
                results = @(for ($i = 0; $i -lt $Items.Count; $i++) {
                    @{ targetId = $batch.Targets[$i].Id; status = 'available' } + $teamsFixture[$Items[$i]].message
                })
            } | ConvertTo-Json -Depth 6 -Compress
            return $request
        }

        function Read-FixtureCalendar($Approval, [scriptblock]$Provider) {
            $window = & $wiki -Action PrepareWorkIntake @Approval
            $calendar = & $Provider
            return & $wiki -Action ScreenWorkCalendar @Approval -ExpectedWindowId $window.WindowId -CalendarJson $calendar
        }

        function New-MeetingArguments($Selection, [switch]$WithoutSource) {
            $approval = New-WorkArguments $Selection
            $window = & $wiki -Action PrepareWorkIntake @approval
            $observations = ConvertTo-Json -InputObject $workFixture.observations -Depth 8 -Compress |
                ConvertFrom-Json -AsHashtable -NoEnumerate
            if (-not $WithoutSource) {
                ($observations | Where-Object eventId -EQ 'calendar-confirmed')['sourceUrl'] = $meetingFixture.sourceUrl
                ($observations | Where-Object eventId -EQ 'calendar-series-a')['sourceUrl'] = 'https://example.org/fixtures/recaps/first-occurrence'
            }
            return $approval + @{
                ExpectedWindowId = $window.WindowId
                CalendarJson = ConvertTo-Json -InputObject $workFixture.calendar -Depth 8 -Compress
                ObservationJson = ConvertTo-Json -InputObject $observations -Depth 8 -Compress
            }
        }

        function New-SyncArguments($Selection, [string]$At) {
            return @{
                WorkScopeApproved = $true; ExpectedVaultRoot = $Selection.VaultRoot; ExpectedVaultId = $Selection.VaultId
                TimeZone = 'America/Los_Angeles'; SyncAt = $At; ExpectedAccountId = 'fixture-user'
                ApprovedArtifactKinds = @('transcript', 'aiInsight')
            }
        }

        function Invoke-FixtureSync($Job, [scriptblock]$CalendarProvider, [scriptblock]$ArtifactProvider, [scriptblock]$Route) {
            $prepared = & $wiki -Action PrepareScheduledSync @Job
            $calendar = & $CalendarProvider $prepared
            $receipt = @{
                ExpectedWindowId = $prepared.WindowId
                CalendarJson = ConvertTo-Json -InputObject $calendar -Depth 10 -Compress
            }
            $screen = & $wiki -Action ScreenScheduledCalendar @Job @receipt
            if ($screen.Status -eq 'blocked') { return $screen }
            $observations = @(foreach ($occurrence in $screen.Occurrences) { & $ArtifactProvider $occurrence })
            $receipt.ObservationJson = ConvertTo-Json -InputObject $observations -Depth 10 -Compress
            $evidence = & $wiki -Action InspectScheduledEvidence @Job @receipt
            $routes = @(foreach ($candidate in $evidence.Candidates) {
                if ($candidate.State -eq 'eligible') { & $Route $candidate }
            })
            return & $wiki -Action CompleteScheduledSync @Job @receipt -ExpectedInputId $evidence.InputId `
                -RoutingJson (ConvertTo-Json -InputObject $routes -Depth 10 -Compress)
        }

        function New-SyncObservation($Occurrence) {
            if ($Occurrence.EventId -eq 'calendar-confirmed') {
                return @{
                    eventId = $Occurrence.EventId; status = 'available'; meetingId = 'online-field'
                    artifactId = 'transcript-field'; artifactKind = 'transcript'; sourceUrl = $meetingFixture.sourceUrl
                    attendance = @{
                        kind = 'organizer-report'; eventId = $Occurrence.EventId; accountId = 'fixture-user'; joined = $true
                    }
                }
            }
            return @{
                eventId = $Occurrence.EventId; status = 'available'; meetingId = "online-$($Occurrence.EventId)"
                artifactId = "artifact-$($Occurrence.EventId)"; artifactKind = 'aiInsight'
                sourceUrl = "https://example.org/fixtures/recaps/$($Occurrence.EventId)"
            }
        }

        function Add-FixtureMeetingRule($Key, [string]$Name, [string]$Prompt = $ruleFixture.prompt) {
            $rule = @{ VaultKey = $Key; Title = $Name; RulePrompt = $Prompt }
            $preview = & $wiki -Action PreviewMeetingRule @rule
            return & $wiki -Action AddMeetingRule @rule -ExpectedInputId $preview.InputId -Confirmed
        }

        function New-RuleFixtureObservation($Occurrence) {
            $observation = New-SyncObservation $Occurrence
            if ($Occurrence.EventId -ceq $ruleFixture.eventId) {
                $observation.sourceUrl = $ruleFixture.sourceUrl
            }
            else {
                $observation.artifactKind = 'transcript'
                $observation.sourceUrl = "https://example.org/fixtures/meetings/$($Occurrence.EventId)"
                $observation.attendance = @{
                    kind = 'organizer-report'; eventId = $Occurrence.EventId; accountId = 'fixture-user'; joined = $true
                }
            }
            return $observation
        }

        function New-MeetingRuleVisit($Job, [object[]]$Occurrences, [scriptblock]$Observe) {
            $prepared = & $wiki -Action PrepareScheduledSync @Job
            if (-not $Occurrences) { $Occurrences = @($scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId) }
            $calendar = @{
                status = 'complete'; accountId = $Job.ExpectedAccountId
                occurrences = $Occurrences
            }
            $receipt = @{
                ExpectedWindowId = $prepared.WindowId
                CalendarJson = ConvertTo-Json -InputObject $calendar -Depth 10 -Compress
            }
            $screen = & $wiki -Action ScreenScheduledCalendar @Job @receipt
            $observations = @(foreach ($occurrence in $screen.Occurrences) {
                if ($Observe) { & $Observe $occurrence } else { New-RuleFixtureObservation $occurrence }
            })
            $receipt.ObservationJson = ConvertTo-Json -InputObject $observations -Depth 10 -Compress
            $evidence = & $wiki -Action InspectScheduledEvidence @Job @receipt
            $receipt.ExpectedInputId = $evidence.InputId
            return [pscustomobject]@{ Prepared = $prepared; Receipt = $receipt; Evidence = $evidence }
        }

        function New-FixtureRuleOutcome($Candidate, $Rule, [string]$Reason) {
            $outcome = @{
                id = $Candidate.Id; ruleId = $Rule.RuleId; eventId = $Candidate.EventId
                onlineMeetingId = $Candidate.Artifact.MeetingId; artifactId = $Candidate.Artifact.Id; status = 'no-match'
            }
            if ($Reason) {
                $outcome.status = 'match'
                $outcome.reason = $Reason
            }
            return $outcome
        }

        function Complete-FixtureRuleVisit($Job, $Visit, [object[]]$Outcomes, [object[]]$Routes) {
            $receipt = $Visit.Receipt
            if (-not $Routes) {
                $Routes = @(foreach ($candidate in $Visit.Evidence.Candidates) {
                    if ($candidate.State -eq 'eligible') { @{ id = $candidate.Id; topicId = $null } }
                })
            }
            $resultJson = if ($null -ne $Outcomes) { ConvertTo-Json -InputObject $Outcomes -Depth 6 -Compress }
            return & $wiki -Action CompleteScheduledSync @Job @receipt -MeetingRuleResultsJson $resultJson `
                -RoutingJson (ConvertTo-Json -InputObject $Routes -Depth 10 -Compress)
        }
    }

    BeforeEach {
        $savedProfile = $env:USERPROFILE
        $savedHome = $env:HOME
        $savedCopilot = $env:COPILOT_HOME
        $profile = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $env:USERPROFILE = $profile
        $env:HOME = $profile
        $env:COPILOT_HOME = Join-Path $profile 'copilot-config'
    }

    AfterEach {
        $env:USERPROFILE = $savedProfile
        $env:HOME = $savedHome
        $env:COPILOT_HOME = $savedCopilot
    }

    It 'test:PersonalWiki.VaultConfig inspects and previews the default without writing, then uses it only after confirmation' {
        $unconfigured = & $wiki -Action ShowConfig
        $default = Join-Path $profile 'PersonalWiki'
        $unconfigured.Status | Should -BeExactly unconfigured
        $unconfigured.ProposedRoot | Should -BeExactly $default
        $proposal = & $wiki -Action PreviewConfig
        $proposal.VaultRoot | Should -BeExactly $default
        $proposal.Mode | Should -BeExactly Setup
        { & $wiki -Action SetConfig -VaultPath $default -Mode Setup } | Should -Throw '*confirm*'
        Test-Path -LiteralPath $profile | Should -BeFalse

        $selected = & $wiki -Action SetConfig -VaultPath $proposal.VaultRoot -Mode Setup -Confirmed
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        $original = Get-Content -LiteralPath $settings -Raw
        $current = & $wiki -Action ShowConfig
        $current.VaultRoot | Should -BeExactly $default
        $current.VaultId | Should -BeExactly $selected.VaultId
        Get-Content -LiteralPath $settings -Raw | Should -BeExactly $original
    }

    It 'test:PersonalWiki.VaultConfig sets up an empty custom root, switches without migration, and attaches it again' {
        $first = Join-Path $profile 'first vault'
        $second = Join-Path $profile 'second vault'
        [void][IO.Directory]::CreateDirectory($first)
        $original = Select-Wiki $first
        $oldTopic = & $wiki -Action NewTopic -Title 'Original topic'
        $oldText = Get-Content -LiteralPath $oldTopic.Path -Raw
        $pending = & $wiki -Action InspectCapture -Url $fixture.clear.url

        $switched = Select-Wiki $second
        $switched.VaultId | Should -Not -Be $original.VaultId
        { Save-FixtureCapture $pending $fixture.clear.summary $oldTopic.Id } | Should -Throw '*vault changed*'
        @(& $wiki -Action ListTopics).Count | Should -Be 0
        $newTopic = & $wiki -Action NewTopic -Title $fixture.topic
        $newTopic.Path | Should -BeLike "$second*"
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        $note = Save-FixtureCapture $inspection $fixture.clear.summary $newTopic.Id
        $note.Path | Should -BeLike "$second*"
        Get-Content -LiteralPath $oldTopic.Path -Raw | Should -BeExactly $oldText

        $preview = & $wiki -Action PreviewConfig -VaultPath $first
        $preview.Mode | Should -BeExactly Attach
        $preview.VaultId | Should -BeExactly $original.VaultId
        { & $wiki -Action SetConfig -VaultPath $first -Mode Attach -ExpectedVaultId $switched.VaultId -Confirmed } |
            Should -Throw '*no longer matches*'
        (& $wiki -Action ShowConfig).VaultRoot | Should -BeExactly $second
        (Select-Wiki $first).VaultId | Should -BeExactly $original.VaultId
        (& $wiki -Action ListTopics).Path | Should -BeExactly $oldTopic.Path
        Test-Path -LiteralPath $note.Path | Should -BeTrue
    }

    It 'test:PersonalWiki.VaultConfig rejects unrecognized, overlapping and unavailable roots without changing selection' {
        $root = Join-Path $profile 'selected'
        $other = Join-Path $profile 'unrecognized'
        Select-Wiki $root | Out-Null
        [void][IO.Directory]::CreateDirectory($other)
        Set-Content -LiteralPath (Join-Path $other 'existing.md') -Value 'Keep this file.'
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        $original = Get-Content -LiteralPath $settings -Raw

        { & $wiki -Action SetConfig -VaultPath $other -Mode Setup -Confirmed } | Should -Throw '*unrecognized*'
        foreach ($overlap in @($profile, (Join-Path $root 'nested'), (Join-Path $env:COPILOT_HOME 'vault'))) {
            { & $wiki -Action SetConfig -VaultPath $overlap -Mode Setup -Confirmed } | Should -Throw '*overlaps*'
        }
        Test-Path -LiteralPath (Join-Path $other '.personal-wiki') | Should -BeFalse
        Rename-Item -LiteralPath $root -NewName 'moved'
        { & $wiki -Action ShowConfig } | Should -Throw '*selected wiki vault is missing*'
        { & $wiki -Action NewTopic -Title 'Do not write' } | Should -Throw '*selected wiki vault is missing*'
        Test-Path -LiteralPath (Join-Path $profile 'PersonalWiki') | Should -BeFalse
        Get-Content -LiteralPath $settings -Raw | Should -BeExactly $original
    }

    It 'test:PersonalWiki.VaultConfig accepts Cloud Files parents and markers but rejects unrelated reparse points' -Skip:(-not $IsWindows) {
        $syncParent = Join-Path $profile 'Synced'
        $vault = Select-Wiki (Join-Path $syncParent 'existing')
        $newVault = Join-Path $syncParent 'new'
        $marker = Join-Path $vault.VaultRoot '.wiki'
        $unsupported = Join-Path $profile 'projected'
        [void][IO.Directory]::CreateDirectory($unsupported)
        . $wiki -Action ShowConfig | Out-Null

        Mock Get-Item {
            $item = if ($LiteralPath -eq $marker) { [IO.FileInfo]::new($LiteralPath) }
                else { [IO.DirectoryInfo]::new($LiteralPath) }
            $item | Add-Member -NotePropertyName Attributes -NotePropertyValue (
                $item.Attributes -bor [IO.FileAttributes]::ReparsePoint
            ) -Force -PassThru
        } -ParameterFilter { $LiteralPath -in @($syncParent, $marker, $unsupported) }
        Mock Get-WindowsWikiReparseTag {
            if ($Path -eq $syncParent) { return 0x9000701Au }
            if ($Path -eq $marker) { return 0x9000001Au }
            return 0x9000001Cu
        }

        $proposal = Get-VaultProposal $newVault (Get-Settings)
        $proposal.Mode | Should -BeExactly Setup
        Test-Path -LiteralPath $newVault | Should -BeFalse
        $attachment = Get-VaultProposal $vault.VaultRoot (Get-Settings)
        $attachment.Mode | Should -BeExactly Attach
        $attachment.VaultId | Should -BeExactly $vault.VaultId
        (Get-CurrentVault).VaultId | Should -BeExactly $vault.VaultId
        { Get-VaultProposal (Join-Path $unsupported 'wiki') (Get-Settings) } | Should -Throw '*linked wiki path*'
    }

    It 'test:PersonalWiki.UnifiedWiki reads a single legacy selection and attaches either old marker without migrating content' {
        foreach ($kind in 'personal', 'work') {
            $vault = Select-Wiki (Join-Path $profile $kind)
            $topic = & $wiki -Action NewTopic -Title "$kind topic"
            $original = [IO.File]::ReadAllText($topic.Path)
            Rename-Item -LiteralPath (Join-Path $vault.VaultRoot '.wiki') -NewName ".$kind-wiki"
            $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
            @{ "${kind}Root" = $vault.VaultRoot; "${kind}VaultId" = $vault.VaultId } |
                ConvertTo-Json | Set-Content -LiteralPath $settings
            $before = [IO.File]::ReadAllText($settings)
            (& $wiki -Action ShowConfig).VaultId | Should -BeExactly $vault.VaultId
            (& $wiki -Action ShowConfig -Scope Work).VaultRoot | Should -BeExactly $vault.VaultRoot
            [IO.File]::ReadAllText($settings) | Should -BeExactly $before
            (Select-Wiki $vault.VaultRoot).VaultId | Should -BeExactly $vault.VaultId
            $saved = Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json
            $saved.vaultRoot | Should -BeExactly $vault.VaultRoot
            $saved.PSObject.Properties.Name | Should -Not -Contain "${kind}Root"
            [IO.File]::ReadAllText($topic.Path) | Should -BeExactly $original
            Test-Path -LiteralPath (Join-Path $vault.VaultRoot '.wiki') | Should -BeFalse
        }
    }

    It 'test:PersonalWiki.UnifiedWiki requires an explicit attachment when both legacy vaults exist' {
        $first = Select-Wiki (Join-Path $profile 'first')
        $note = & $wiki -Action NewTopic -Title 'Keep me'
        $before = [IO.File]::ReadAllText($note.Path)
        $second = Select-Wiki (Join-Path $profile 'second')
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        @{
            personalRoot = $first.VaultRoot; personalVaultId = $first.VaultId
            workRoot = $second.VaultRoot; workVaultId = $second.VaultId
        } | ConvertTo-Json | Set-Content -LiteralPath $settings
        { & $wiki -Action ShowConfig } | Should -Throw '*Two legacy wiki vaults*'
        { & $wiki -Action ListTopics -Scope Work } | Should -Throw '*Two legacy wiki vaults*'
        (Select-Wiki $second.VaultRoot).VaultId | Should -BeExactly $second.VaultId
        (& $wiki -Action ShowConfig -Scope Personal).VaultRoot | Should -BeExactly $second.VaultRoot
        [IO.File]::ReadAllText($note.Path) | Should -BeExactly $before
        @(& $wiki -Action ListTopics).Count | Should -Be 0
    }

    It 'test:PersonalWiki.UnifiedWiki rejects conflicting markers and does not recreate a missing legacy selection' {
        $vault = Select-Wiki (Join-Path $profile 'wiki')
        $legacy = Join-Path $vault.VaultRoot '.work-wiki'
        Set-Content -LiteralPath $legacy -Value ('f' * 32)
        { & $wiki -Action ShowConfig } | Should -Throw '*conflicting wiki vault markers*'
        Remove-Item -LiteralPath $legacy
        $settings = Join-Path $env:COPILOT_HOME 'skalary-personal-wiki.json'
        @{ workRoot = $vault.VaultRoot; workVaultId = $vault.VaultId } |
            ConvertTo-Json | Set-Content -LiteralPath $settings
        Rename-Item -LiteralPath $vault.VaultRoot -NewName 'moved'
        { & $wiki -Action PreviewConfig -VaultPath $vault.VaultRoot } | Should -Throw '*selected vault is missing or empty*'
        Test-Path -LiteralPath $vault.VaultRoot | Should -BeFalse
    }

    It 'test:PersonalWiki.UnifiedWiki captures references and files meeting tasks in the same default wiki' {
        $vault = Select-Wiki (Join-Path $profile 'wiki')
        $topic = & $wiki -Action NewTopic -Title 'Shared project'
        $binding = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $capture = & $wiki -Action Capture @binding -Url $fixture.clear.url -Summary $fixture.clear.summary -TopicId $topic.Id
        $arguments = New-MeetingArguments $vault
        $review = & $wiki -Action ReceiveWorkIntake @arguments
        $candidate = $review.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        $filed = & $wiki -Action WriteMeetingRecords @arguments -CandidateId $candidate.Id -TopicId $topic.Id `
            -RecordJson ($meetingFixture.draft | ConvertTo-Json -Depth 10)
        $capture.Path | Should -BeLike "$($vault.VaultRoot)*"
        $filed.NotePath | Should -BeLike "$($vault.VaultRoot)*"
        (& $wiki -Action ListTasks -AsOf '2025-11-06' -TimeZone UTC).Undated.Count | Should -BeGreaterThan 0
        (& $wiki -Action InspectCapture -Url $fixture.clear.url).Path | Should -BeExactly $capture.Path
    }

    It 'test:PersonalWiki.CaptureLocal files a readable, linked note through the native payload and preserves it on a repeat' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $fixture.topic -Description $fixture.description -Aliases $fixture.aliases
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        $inspection.Topics.Title | Should -BeExactly $fixture.topic
        $inspection.Topics.Description | Should -BeExactly $fixture.description
        $inspection.Topics.Aliases | Should -BeExactly ($fixture.aliases -join ', ')
        $note = Save-FixtureCapture $inspection $fixture.clear.summary $topic.Id
        $note.Status | Should -BeExactly filed
        Split-Path -Parent $note.Path | Should -BeExactly (Split-Path -Parent $topic.Path)
        $fileName = Split-Path -Leaf $note.Path
        $fileName | Should -MatchExactly '^ref-lunar-fieldwork-[a-f0-9]{64}\.md$'
        $text = Get-Content -LiteralPath $note.Path -Raw
        $text | Should -Match ([regex]::Escape($fixture.clear.summary))
        $text | Should -Match ([regex]::Escape('[Source](<https://example.org/fixtures/fieldwork?view=night&amp;lang=en>)'))
        Get-Content -LiteralPath $topic.Path -Raw | Should -Match ([regex]::Escape((Split-Path -Leaf $note.Path)))

        Add-Content -LiteralPath $note.Path -Value 'Hand-edited observation.'
        $edited = Get-Content -LiteralPath $note.Path -Raw
        $repeatUrl = 'HTTPS://EXAMPLE.ORG:443/fixtures/fieldwork?view=night&lang=en#section'
        $repeat = & $wiki -Action InspectCapture -Url $repeatUrl
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $note.Path
        $duplicate = Save-FixtureCapture $inspection 'A replacement summary.'
        $duplicate.Path | Should -BeExactly $note.Path
        Get-Content -LiteralPath $note.Path -Raw | Should -BeExactly $edited

        $legacyName = $fileName -creplace '^ref-lunar-fieldwork-', 'ref-'
        Rename-Item -LiteralPath $note.Path -NewName $legacyName
        $index = Get-Content -LiteralPath $topic.Path -Raw
        Set-Content -LiteralPath $topic.Path -NoNewline -Value ($index.Replace($fileName, $legacyName))
        $legacy = Save-FixtureCapture $inspection 'Leave older files alone.' $topic.Id
        $legacy.Status | Should -BeExactly duplicate
        $legacy.Path | Should -BeExactly (Join-Path (Split-Path -Parent $topic.Path) $legacyName)
        Get-Content -LiteralPath $legacy.Path -Raw | Should -BeExactly $edited
        @(Get-ChildItem -LiteralPath $root -File -Recurse -Filter 'ref-*.md').Count | Should -Be 1
    }

    It 'test:PersonalWiki.CaptureLocal retains ambiguous captures in the inbox and writes nothing for unreadable evidence' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $fixture.topic
        & $wiki -Action NewTopic -Title 'Image calibration' | Out-Null
        $ambiguous = & $wiki -Action InspectCapture -Url $fixture.ambiguous.url
        $ambiguous.Topics.Count | Should -Be 2
        $inboxNote = Save-FixtureCapture $ambiguous $fixture.ambiguous.summary
        $inboxNote.Status | Should -BeExactly inbox
        Split-Path -Parent $inboxNote.Path | Should -BeExactly (Join-Path $root 'inbox')
        Split-Path -Leaf $inboxNote.Path | Should -MatchExactly '^ref-[a-f0-9]{64}\.md$'
        Get-Content -LiteralPath $inboxNote.Path -Raw | Should -Match ([regex]::Escape($fixture.ambiguous.summary))
        (Save-FixtureCapture $ambiguous $fixture.ambiguous.summary $topic.Id).Status | Should -BeExactly duplicate

        $missing = & $wiki -Action InspectCapture -Url $fixture.unreadable
        $result = Save-FixtureCapture $missing -Unreadable
        $result.Status | Should -BeExactly unreadable
        $result.Reason | Should -Match 'no note was saved'
        @(Get-ChildItem -LiteralPath $root -File -Recurse -Filter 'ref-*.md').Count | Should -Be 1
    }

    It 'test:PersonalWiki.ProjectRouting prepares only the chosen project and files selected destinations without moving evidence' {
        $root = Join-Path $profile 'vault'
        $routing = New-ProjectRoutingFixture $root
        Add-Content -LiteralPath $routing.Prior.Path -Value 'PRIVATE BODY SENTINEL'
        $prior = Get-Content -LiteralPath $routing.Prior.Path -Raw
        $inspection = & $wiki -Action InspectCapture -Url 'https://example.org/atlas/signing'
        $capture = @{
            ExpectedVaultRoot = $inspection.VaultRoot; ExpectedVaultId = $inspection.VaultId; Url = $inspection.SourceUrl
            Summary = 'Atlas API signing key rollout requires overlap between deployments.'
        }

        $roots = @($inspection.Topics | Where-Object { -not $_.ParentId } | Sort-Object Title)
        $roots.Title | Should -Be @('Atlas', 'Borealis')
        $prepared = & $wiki -Action PrepareCaptureRouting @capture -ProjectId $routing.Atlas
        $prepared.Status | Should -BeExactly 'ready'
        $prepared.Topics.Count | Should -Be 4
        $prepared.Topics.Id | Should -Contain $routing.Deep.TopicId
        $prepared.Topics.Id | Should -Not -Contain $routing.Other.TopicId
        $prepared.Summaries.Count | Should -Be 2
        $prepared.SummariesCapped | Should -BeFalse
        ($prepared | ConvertTo-Json -Depth 6) | Should -Not -Match 'Borealis|Inbox|PRIVATE BODY|https://|"Path"'
        $evidence = $prepared.Summaries | Where-Object Summary -Like '*signing keys*'
        $evidence.TopicId | Should -BeExactly $routing.Prior.TopicId

        $deep = & $wiki -Action Capture -ExpectedVaultRoot $inspection.VaultRoot -ExpectedVaultId $inspection.VaultId `
            -Url 'https://example.org/atlas/token-refresh' -Summary 'Atlas token refresh behavior.' `
            -ProjectId $prepared.ProjectId -TopicId $routing.Deep.TopicId
        $deep.TopicId | Should -BeExactly $routing.Deep.TopicId
        $filed = & $wiki -Action Capture @capture -ProjectId $prepared.ProjectId -TopicId $routing.Prior.TopicId `
            -NewTopicTitle 'Signing keys' -EvidenceId $evidence.Id
        $filed.Status | Should -BeExactly 'filed'
        $child = & $wiki -Action ListTopics | Where-Object Id -CEQ $filed.TopicId
        $child.ParentId | Should -BeExactly $routing.Prior.TopicId
        $child.Title | Should -BeExactly 'Signing keys'
        Get-Content -LiteralPath $filed.Path -Raw | Should -Match 'key rollout'
        Get-Content -LiteralPath $routing.Prior.Path -Raw | Should -BeExactly $prior
        $topicCount = @(& $wiki -Action ListTopics).Count

        $unsupported = $capture.Clone()
        $unsupported.Url = 'https://example.org/atlas/one-off'
        $unsupported.Summary = 'One-off observation for Atlas API only.'
        (& $wiki -Action Capture @unsupported -ProjectId $prepared.ProjectId -TopicId $routing.Prior.TopicId).TopicId |
            Should -BeExactly $routing.Prior.TopicId
        $unclear = $capture.Clone()
        $unclear.Url = 'https://example.org/unclear'
        $unclear.Summary = 'No project is identifiable.'
        (& $wiki -Action Capture @unclear).Status | Should -BeExactly 'inbox'
        @(& $wiki -Action ListTopics).Count | Should -Be $topicCount

        $filler = $capture.Clone()
        foreach ($number in 1..9) {
            $filler.Url = "https://example.org/atlas/recent/$number"
            $null = & $wiki -Action Capture @filler -ProjectId $prepared.ProjectId -TopicId $routing.Prior.TopicId
        }
        $filler.Url = 'https://example.org/atlas/next'
        $limited = & $wiki -Action PrepareCaptureRouting @filler -ProjectId $routing.Atlas
        $limited.Summaries.Count | Should -Be 12
        $limited.SummariesCapped | Should -BeTrue

        $skill = Get-Content -LiteralPath (Join-Path $native 'personal-wiki' 'skills' 'pw-capture' 'SKILL.md') -Raw
        $skill | Should -Match '(?m)^<plugin-root>/scripts/Invoke-PersonalWiki\.ps1 -Action PrepareCaptureRouting .* -Summary .+ -ProjectId '
        $skill | Should -Match "(?m)^<plugin-root>/scripts/Invoke-PersonalWiki\.ps1 -Action Capture .* -ProjectId .+ -TopicId '<existing topic or ancestor Id>'\r?$"
        $skill | Should -Match '(?m)^<plugin-root>/scripts/Invoke-PersonalWiki\.ps1 -Action Capture .* -ProjectId .+ -TopicId .+ -NewTopicTitle .+ -EvidenceId '
    }

    It 'test:PersonalWiki.InboxMove moves only the selected reference and preserves edits and source deduplication' {
        $root = Join-Path $profile 'vault'
        $routing = New-ProjectRoutingFixture $root
        $selection = & $wiki -Action ShowConfig
        $guide = & $wiki -Action SaveDocument -ExpectedVaultRoot $root -ExpectedVaultId $selection.VaultId `
            -Inbox -Title 'Saved guide' -Summary 'Not an Inbox reference.' -Markdown 'Keep this in Inbox.'
        $guide.Status | Should -BeExactly saved
        $inbox = & $wiki -Action InspectInbox
        $inbox.Notes.Source | Should -BeExactly 'https://example.org/inbox/prior'
        $inbox.Topics.Id | Should -Contain $routing.Deep.TopicId
        $noteId = $inbox.Notes[0].Id
        $original = Join-Path $root 'inbox' "$noteId.md"
        Add-Content -LiteralPath $original -Value 'Keep my edits.'
        $bytes = (Get-FileHash -LiteralPath $original).Hash
        $topic = & $wiki -Action ListTopics | Where-Object Id -CEQ $routing.Deep.TopicId
        $directory = Split-Path -Parent $topic.Path
        $destinationName = $noteId -creplace '^ref-', 'ref-tokens-'
        $destination = Join-Path $directory "$destinationName.md"
        $move = @{ VaultKey = $inbox.VaultKey; NoteId = $noteId; TopicId = $topic.Id }
        { & $wiki -Action MoveInboxNote @move -VaultKey ('0' * 64) } | Should -Throw '*vault changed*'
        { & $wiki -Action MoveInboxNote @move -TopicId 'topic-missing-00000000' } | Should -Throw '*was not found*'
        foreach ($collision in @($destination, (Join-Path $directory "$noteId.md"))) {
            Set-Content -LiteralPath $collision -Value 'Existing file'
            { & $wiki -Action MoveInboxNote @move } | Should -Throw '*already exists*'
            (Get-FileHash -LiteralPath $original).Hash | Should -BeExactly $bytes
            (Get-Content -LiteralPath $collision) | Should -BeExactly 'Existing file'
            Remove-Item -LiteralPath $collision
        }

        $result = & $wiki -Action MoveInboxNote @move
        $result.Status | Should -BeExactly 'moved'
        $result.NoteId | Should -BeExactly $noteId
        $result.Path | Should -BeExactly $destination
        (Get-FileHash -LiteralPath $destination).Hash | Should -BeExactly $bytes
        Test-Path -LiteralPath $original | Should -BeFalse
        Get-Content -LiteralPath $topic.Path -Raw | Should -Match ([regex]::Escape("](<$destinationName.md>)"))
        @((& $wiki -Action InspectInbox).Notes).Count | Should -Be 0
        { & $wiki -Action MoveInboxNote @move } | Should -Throw '*no longer in Inbox*'
        $repeat = & $wiki -Action InspectCapture -Url 'https://example.org/inbox/prior#again'
        $repeat.Status | Should -BeExactly 'duplicate'
        $repeat.Path | Should -BeExactly $destination
    }

    It 'test:PersonalWiki.OpenEditor requires the bound wiki and reports an unavailable launcher' {
        $null = Select-Wiki (Join-Path $profile 'vault with spaces')
        $key = (& $wiki -Action ShowConfig).VaultKey
        { & $wiki -Action OpenPersonalWiki -VaultKey ('0' * 64) } | Should -Throw '*vault changed*'
        $previousPath = $env:PATH
        try {
            $env:PATH = $profile
            { & $wiki -Action OpenPersonalWiki -VaultKey $key } | Should -Throw '*launcher is unavailable*'
            { & $wiki -Action OpenPersonalWiki -VaultKey $key -Scope Work } | Should -Throw '*launcher is unavailable*'
        }
        finally { $env:PATH = $previousPath }
    }

    It 'test:PersonalWiki.ProjectRoutingGuards rejects invalid or stale inferred routing without creating a note or topic' {
        $root = Join-Path $profile 'vault'
        $routing = New-ProjectRoutingFixture $root
        $inspection = & $wiki -Action InspectCapture -Url 'https://example.org/atlas/guard'
        $capture = @{
            ExpectedVaultRoot = $inspection.VaultRoot; ExpectedVaultId = $inspection.VaultId; Url = $inspection.SourceUrl
            Summary = 'Atlas API signing guard.'
        }
        $prepared = & $wiki -Action PrepareCaptureRouting @capture -ProjectId $routing.Atlas
        $evidenceId = ($prepared.Summaries | Where-Object TopicId -CEQ $routing.Prior.TopicId).Id
        $otherEvidenceId = (& $wiki -Action PrepareCaptureRouting @capture -ProjectId $routing.Borealis).Summaries[0].Id
        $branch = @{ ProjectId = $routing.Atlas; TopicId = $routing.Prior.TopicId; NewTopicTitle = 'New area'; EvidenceId = $evidenceId }
        $authentication = & $wiki -Action ListTopics | Where-Object ParentId -CEQ $routing.Prior.TopicId
        $page = Get-Content -LiteralPath $authentication.Path -Raw
        Set-Content -LiteralPath $authentication.Path -NoNewline -Value ($page.Replace('Aliases: ', 'Aliases: Auth'))
        $topics = @(Get-ChildItem -LiteralPath (Join-Path $root 'topics') -Directory).Count
        $original = @(Get-ChildItem -LiteralPath $root -Recurse -File | Get-FileHash)

        { & $wiki -Action Capture @capture @branch -TopicPath 'Explicit' } | Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @capture -ProjectId $routing.Atlas } | Should -Throw '*requires a project root ID and a destination*'
        { & $wiki -Action Capture @capture -ProjectId $routing.Atlas -TopicId $routing.Other.TopicId } |
            Should -Throw '*destination topic is outside*'
        { & $wiki -Action Capture @capture @branch -TopicId 'topic-missing-00000000' } | Should -Throw '*was not found*'
        { & $wiki -Action Capture @capture @branch -TopicId $routing.Other.TopicId } | Should -Throw '*parent is outside*'
        { & $wiki -Action Capture @capture @branch -ProjectId $routing.Prior.TopicId } | Should -Throw '*existing project root*'
        { & $wiki -Action Capture @capture @branch -NewTopicTitle 'AUTHENTICATION' } | Should -Throw '*already exists*'
        { & $wiki -Action Capture @capture @branch -NewTopicTitle 'auth' } | Should -Throw '*already exists*'
        { & $wiki -Action Capture @capture @branch -TopicId $routing.Deep.TopicId } | Should -Throw '*4 levels*'
        { & $wiki -Action Capture @capture @branch -EvidenceId $otherEvidenceId } | Should -Throw '*outside the prepared project*'
        { & $wiki -Action Capture @capture @branch -ExpectedVaultId ('8' * 32) } | Should -Throw '*vault changed*'
        { & $wiki -Action Capture @capture @branch -Summary 'Changed current evidence.' } | Should -Throw '*evidence is stale*'
        { & $wiki -Action Capture @capture @branch -Url 'https://example.org/atlas/another-draft' } | Should -Throw '*evidence is stale*'
        { & $wiki -Action Capture @capture @branch -Url 'http://example.org/unreadable' } | Should -Throw '*public HTTPS*'
        (& $wiki -Action Capture @capture @branch -Url 'https://example.org/atlas/prior#repeat').Status | Should -BeExactly 'duplicate'
        (& $wiki -Action Capture @capture @branch -Summary '' -Unreadable).Status | Should -BeExactly 'unreadable'
        $after = @(Get-ChildItem -LiteralPath $root -Recurse -File | Get-FileHash)
        Compare-Object $original $after -Property Path, Hash | Should -BeNullOrEmpty

        $prior = Get-Content -LiteralPath $routing.Prior.Path -Raw
        Set-Content -LiteralPath $routing.Prior.Path -NoNewline -Value ($prior.Replace('rotate by deployment', 'are retired'))
        $stale = @(Get-ChildItem -LiteralPath $root -Recurse -File | Get-FileHash)
        { & $wiki -Action Capture @capture @branch } | Should -Throw '*evidence is stale*'
        $after = @(Get-ChildItem -LiteralPath $root -Recurse -File | Get-FileHash)
        Compare-Object $stale $after -Property Path, Hash | Should -BeNullOrEmpty
        @(Get-ChildItem -LiteralPath (Join-Path $root 'topics') -Directory).Count | Should -Be $topics
    }

    It 'test:PersonalWiki.CaptureLocal rejects unsafe inputs and linked destinations, and renders supplied text as text' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        { & $wiki -Action InspectCapture -Url 'https://localhost/fixtures' } | Should -Throw '*public HTTPS*'
        { & $wiki -Action InspectCapture -Url 'https://user@example.org/fixtures' } | Should -Throw '*without credentials*'
        $inspection = & $wiki -Action InspectCapture -Url $fixture.clear.url
        { Save-FixtureCapture $inspection $fixture.clear.summary '..\outside' } | Should -Throw '*invalid wiki topic ID*'

        $target = Join-Path $profile 'outside'
        [void][IO.Directory]::CreateDirectory($target)
        $inbox = Join-Path $root 'inbox'
        Rename-Item -LiteralPath $inbox -NewName 'original-inbox'
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        $link = New-Item -Path $inbox -ItemType $linkType -Target $target
        try {
            { Save-FixtureCapture $inspection $fixture.clear.summary } | Should -Throw '*linked wiki path*'
            @(Get-ChildItem -LiteralPath $target -Force).Count | Should -Be 0
        }
        finally {
            $link.Delete()
            Rename-Item -LiteralPath (Join-Path $root 'original-inbox') -NewName 'inbox'
        }
        $note = Save-FixtureCapture $inspection '1. Read [the diagram] and <figure> as text.'
        $text = Get-Content -LiteralPath $note.Path -Raw
        $text | Should -Match ([regex]::Escape('1\. Read'))
        $text | Should -Match ([regex]::Escape('\[the diagram\]'))
        $text | Should -Match '&lt;figure&gt;'
    }

    It 'test:PersonalWiki.DocumentCapture keeps selected original bytes and working topic and attachment links' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Field guides'
        $source = Join-Path $profile 'session'
        [void][IO.Directory]::CreateDirectory($source)
        $original = Join-Path $source 'Generated Guide.bin'
        $image = Join-Path $source 'Figure (1).png'
        $bytes = [byte[]]@(0, 255, 13, 10, 17)
        $imageBytes = [byte[]]@(137, 80, 78, 71, 13, 10, 0)
        [IO.File]::WriteAllBytes($original, $bytes)
        [IO.File]::WriteAllBytes($image, $imageBytes)
        Set-Content -LiteralPath (Join-Path $source 'not selected.txt') -Value 'Do not copy me.'

        $arguments = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Field guide'; Summary = 'Notes on a field setup.'; TopicId = $topic.Id
            DocumentPath = $original; AttachmentPath = @($image)
        }
        $note = & $wiki -Action SaveDocument @arguments
        $note.Status | Should -BeExactly saved
        [IO.File]::Delete($original)
        [IO.File]::Delete($image)

        $directory = Split-Path -Parent $note.Path
        $guide = Get-Content -LiteralPath $note.Path -Raw
        $guide | Should -Match 'Notes on a field setup\.'
        $links = @([regex]::Matches($guide, '\]\(<([^>]+)>\)') | ForEach-Object { $_.Groups[1].Value })
        $links | Should -Contain $note.Document.Link
        $links | Should -Contain $note.Attachments[0].Link
        foreach ($link in $links) {
            [IO.File]::Exists((Join-Path $directory ([uri]::UnescapeDataString($link)))) | Should -BeTrue
        }
        [Convert]::ToHexString([IO.File]::ReadAllBytes($note.Document.Path)) | Should -BeExactly ([Convert]::ToHexString($bytes))
        [Convert]::ToHexString([IO.File]::ReadAllBytes($note.Attachments[0].Path)) | Should -BeExactly ([Convert]::ToHexString($imageBytes))
        @(Get-ChildItem -LiteralPath $directory -File -Recurse).Count | Should -Be 3
        $topicLink = [IO.Path]::GetRelativePath((Split-Path -Parent $topic.Path), $note.Path).Replace('\', '/')
        Get-Content -LiteralPath $topic.Path -Raw | Should -Match ([regex]::Escape("- [Field guide](<$topicLink>)"))
    }

    It 'test:PersonalWiki.DocumentCapture saves just the selected Markdown explanation in Inbox and keeps its inline image readable' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $image = Join-Path $profile 'diagram.png'
        [IO.File]::WriteAllBytes($image, [byte[]]@(1, 2, 3))
        $explanation = "Select **Preview** before applying the change.`n`n![Preview](attachments/1/diagram.png)"
        $note = & $wiki -Action SaveDocument -ExpectedVaultRoot $vault.VaultRoot -ExpectedVaultId $vault.VaultId `
            -Title 'Preview walkthrough' -Summary 'Using the preview' -Markdown $explanation -AttachmentPath $image -Inbox
        [IO.File]::Delete($image)

        $note.Status | Should -BeExactly saved
        Split-Path -Parent (Split-Path -Parent $note.Path) | Should -BeExactly (Join-Path $vault.VaultRoot 'inbox')
        $saved = Get-Content -LiteralPath $note.Document.Path -Raw
        $saved | Should -BeExactly $explanation
        $inlineLink = [regex]::Match($saved, '!\[Preview\]\(([^)]+)\)').Groups[1].Value
        Join-Path (Split-Path -Parent $note.Document.Path) $inlineLink | Should -BeExactly $note.Attachments[0].Path
        Get-FileHash -LiteralPath $note.Attachments[0].Path | Select-Object -ExpandProperty Hash |
            Should -BeExactly ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([byte[]]@(1, 2, 3))))
    }

    It 'test:PersonalWiki.DocumentCapture returns an unchanged bundle across destinations and preserves edits when an attachment changes' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Research'
        $source = Join-Path $profile 'temporary'
        [void][IO.Directory]::CreateDirectory($source)
        $image = Join-Path $source 'image.png'
        [IO.File]::WriteAllBytes($image, [byte[]]@(1))
        $arguments = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Analysis'; Summary = 'Image analysis'; Markdown = 'Selected text.'; AttachmentPath = @($image)
        }
        $first = & $wiki -Action SaveDocument @arguments -TopicId $topic.Id
        Add-Content -LiteralPath $first.Path -Value 'Keep my edits.'
        Add-Content -LiteralPath $first.Document.Path -Value 'My explanation notes.'
        $edited = Get-Content -LiteralPath $first.Path -Raw
        $topicIndex = Get-Content -LiteralPath $topic.Path -Raw

        $relocated = Join-Path $profile 'image.png'
        Move-Item -LiteralPath $image -Destination $relocated
        $arguments.AttachmentPath = @($relocated)
        $arguments.Summary = 'Another summary, not a different capture.'
        $repeat = & $wiki -Action SaveDocument @arguments -Inbox
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $first.Path
        $repeat.Document.Path | Should -BeExactly $first.Document.Path
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'inbox') -Force).Count | Should -Be 0

        [IO.File]::WriteAllBytes($relocated, [byte[]]@(2))
        $changed = & $wiki -Action SaveDocument @arguments -Inbox
        $changed.Status | Should -BeExactly saved
        $changed.Path | Should -Not -Be $first.Path
        [IO.File]::ReadAllBytes($first.Attachments[0].Path)[0] | Should -Be 1
        [IO.File]::ReadAllBytes($changed.Attachments[0].Path)[0] | Should -Be 2
        Get-Content -LiteralPath $first.Path -Raw | Should -BeExactly $edited
        Get-Content -LiteralPath $first.Document.Path -Raw | Should -Match 'My explanation notes\.'
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $topicIndex
    }

    It 'test:PersonalWiki.DocumentCapture repairs only the owning topic link after index replacement fails' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $owner = & $wiki -Action NewTopic -Title 'Owning topic'
        $other = & $wiki -Action NewTopic -Title 'Other topic'
        $ownerDirectory = Split-Path -Parent $owner.Path
        $backupIndex = Join-Path $profile 'index-before-replace.md'
        $originalIndex = Get-Content -LiteralPath $owner.Path -Raw
        $otherIndex = Get-Content -LiteralPath $other.Path -Raw
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Saved guide'; Summary = 'Disposable synthetic guide.'; Markdown = 'Selected text.'
        }

        Mock Join-Path {
            $index = [IO.Path]::Combine($ownerDirectory, 'index.md')
            [IO.File]::Move($index, $backupIndex)
            [void][IO.Directory]::CreateDirectory($index)
            [IO.Path]::Combine($ownerDirectory, $ChildPath)
        } -ParameterFilter {
            $Path -eq $ownerDirectory -and $ChildPath -like '.pw-*.tmp' -and
                (Get-ChildItem -LiteralPath $ownerDirectory -Directory -Filter 'doc-*') -and
                -not [IO.File]::Exists($backupIndex)
        }
        try {
            { & $wiki -Action SaveDocument @request -TopicId $owner.Id } | Should -Throw '*Move*'
            Test-Path -LiteralPath $backupIndex -PathType Leaf | Should -BeTrue
        }
        finally {
            if ([IO.File]::Exists($backupIndex)) {
                [IO.Directory]::Delete($owner.Path)
                [IO.File]::Move($backupIndex, $owner.Path)
            }
        }

        $guide = Get-ChildItem -LiteralPath $ownerDirectory -File -Recurse -Filter 'guide.md'
        @($guide).Count | Should -Be 1
        $relative = [IO.Path]::GetRelativePath($ownerDirectory, $guide.FullName).Replace('\', '/')
        Get-Content -LiteralPath $owner.Path -Raw | Should -BeExactly $originalIndex
        $indexEdit = $originalIndex.Replace("`n", "`r`n") + "`r`nKeep this index edit.`r`n"
        [IO.File]::WriteAllText($owner.Path, $indexEdit, [Text.UTF8Encoding]::new($true))
        $guideEdit = (Get-Content -LiteralPath $guide.FullName -Raw).Replace('# Saved guide', '# Hand-edited title') + "`nKeep this guide edit.`n"
        [IO.File]::WriteAllText($guide.FullName, $guideEdit)

        # Leave the backup path present to disable the fault for the retry.
        [IO.File]::WriteAllText($backupIndex, 'Replacement is available now.')
        $request.Title = 'Retry title does not rename the guide'
        $repeat = & $wiki -Action SaveDocument @request -TopicId $other.Id
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $guide.FullName
        Get-Content -LiteralPath $repeat.Document.Path -Raw | Should -BeExactly $request.Markdown
        Get-Content -LiteralPath $guide.FullName -Raw | Should -BeExactly $guideEdit
        $index = Get-Content -LiteralPath $owner.Path -Raw
        $index | Should -BeExactly "$indexEdit`r`n- [Hand-edited title](<$relative>)`r`n"
        [IO.File]::ReadAllBytes($owner.Path)[0..2] | Should -Be @(239, 187, 191)
        Get-Content -LiteralPath $other.Path -Raw | Should -BeExactly $otherIndex

        $customIndex = $index.Replace("[Hand-edited title](<$relative>)", "[My link](./$relative)")
        [IO.File]::WriteAllText($owner.Path, $customIndex, [Text.UTF8Encoding]::new($true))
        (& $wiki -Action SaveDocument @request -Inbox).Path | Should -BeExactly $guide.FullName
        Get-Content -LiteralPath $owner.Path -Raw | Should -BeExactly $customIndex
        @(Get-ChildItem -LiteralPath $vault.VaultRoot -Recurse -File -Filter 'guide.md').Count | Should -Be 1
    }

    It 'test:PersonalWiki.DocumentCapture reports inputs that disappear after hashing without leaving a bundle or stage' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Unchanged'
        $topicDirectory = Split-Path -Parent $topic.Path
        $before = Get-Content -LiteralPath $topic.Path -Raw
        $original = Join-Path $profile 'original.txt'
        $fileGone = Join-Path $profile 'missing.png'
        $goneDirectory = Join-Path $profile 'vanishing-directory'
        [void][IO.Directory]::CreateDirectory($goneDirectory)
        $folderGone = Join-Path $goneDirectory 'attachment.txt'
        foreach ($file in $original, $fileGone, $folderGone) { Set-Content -LiteralPath $file -Value 'Selected bytes.' }
        Mock Join-Path {
            if ($ChildPath -ceq 'attachments/1/missing.png') { [IO.File]::Delete($fileGone) }
            else {
                [IO.File]::Delete($folderGone)
                [IO.Directory]::Delete($goneDirectory)
            }
            [IO.Path]::Combine([string]$Path[0], $ChildPath)
        } -ParameterFilter {
            $Path -like '*.pw-*.tmp' -and $ChildPath -cin @('attachments/1/missing.png', 'attachments/2/attachment.txt')
        }

        $result = & $wiki -Action SaveDocument -ExpectedVaultRoot $vault.VaultRoot -ExpectedVaultId $vault.VaultId `
            -Title 'Disappearing inputs' -Summary 'Only complete bundles are published.' -TopicId $topic.Id `
            -DocumentPath $original -AttachmentPath $fileGone, $folderGone
        $result.Status | Should -BeExactly incomplete
        $result.MissingInputs.Role | Should -Be @('attachment', 'attachment')
        $result.MissingInputs.Path | Should -Be @($fileGone, $folderGone)
        Test-Path -LiteralPath $fileGone | Should -BeFalse
        Test-Path -LiteralPath $goneDirectory | Should -BeFalse
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $before
        (Get-ChildItem -LiteralPath $topicDirectory -Force).Name | Should -BeExactly 'index.md'
    }

    It 'test:PersonalWiki.DocumentCapture reports an exclusively locked source after hashing but surfaces a destination write failure' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Unchanged'
        $topicDirectory = Split-Path -Parent $topic.Path
        $before = Get-Content -LiteralPath $topic.Path -Raw
        $original = Join-Path $profile 'original.txt'
        $attachment = Join-Path $profile 'selected.txt'
        foreach ($file in $original, $attachment) { Set-Content -LiteralPath $file -Value 'Selected bytes.' }
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Locked input'; Summary = 'Disposable synthetic guide.'; TopicId = $topic.Id
            DocumentPath = $original; AttachmentPath = $attachment
        }
        $fault = @{ Handle = $null; BlockDestination = $false; DestinationCreated = $false }
        Mock Join-Path {
            $copy = [IO.Path]::Combine([string]$Path[0], $ChildPath)
            if ($fault.BlockDestination) {
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($copy))
                [IO.File]::WriteAllText($copy, 'The destination file already exists.')
                $fault.DestinationCreated = $true
            }
            else { $fault.Handle = [IO.File]::Open($attachment, 'Open', 'ReadWrite', 'None') }
            $copy
        } -ParameterFilter { $Path -like '*.pw-*.tmp' -and $ChildPath -ceq 'attachments/1/selected.txt' }
        try {
            $result = & $wiki -Action SaveDocument @request
            $fault.Handle | Should -Not -BeNullOrEmpty
        }
        finally { if ($fault.Handle) { $fault.Handle.Dispose() } }
        $result.Status | Should -BeExactly incomplete
        $result.MissingInputs.Count | Should -Be 1
        $result.MissingInputs[0].Role | Should -BeExactly attachment
        $result.MissingInputs[0].Path | Should -BeExactly $attachment
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $before
        (Get-ChildItem -LiteralPath $topicDirectory -Force).Name | Should -BeExactly 'index.md'

        $fault.BlockDestination = $true
        { & $wiki -Action SaveDocument @request } | Should -Throw '*already exists*'
        $fault.DestinationCreated | Should -BeTrue
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $before
        (Get-ChildItem -LiteralPath $topicDirectory -Force).Name | Should -BeExactly 'index.md'
    }

    It 'test:PersonalWiki.DocumentCapture preserves existing exact links with Markdown titles on retry' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Owning topic'
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Saved guide'; Summary = 'Disposable synthetic guide.'; Markdown = 'Selected text.'
        }
        $saved = & $wiki -Action SaveDocument @request -TopicId $topic.Id
        $directory = Split-Path -Parent $topic.Path
        $link = [IO.Path]::GetRelativePath($directory, $saved.Path).Replace('\', '/')
        $index = Get-Content -LiteralPath $topic.Path -Raw
        $titled = @(
            ('[Manual label](<{0}> "Double \"quoted\" title")' -f $link)
            ('[Manual label](./{0} "Bare destination")' -f $link)
            ('[Manual label](<./{0}> ''Single quoted title'')' -f $link)
            ('[Manual label]({0} ''A title with an escaped \''quote'')' -f $link)
            ('[Manual label](<{0}> (Parenthesized \(title\)))' -f $link)
            ("[Manual label]({0}`n  (Title on`n another line))" -f $link)
        )
        foreach ($reference in $titled) {
            $edited = $index.Replace("[Saved guide](<$link>)", $reference) + "`n- [Elsewhere](<other/guide.md>)`n"
            [IO.File]::WriteAllText($topic.Path, $edited)
            $repeat = & $wiki -Action SaveDocument @request -Inbox
            $repeat.Status | Should -BeExactly duplicate
            $repeat.Path | Should -BeExactly $saved.Path
            Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $edited -Because $reference
        }
        $unrelated = '- [Other](<{0}.bak> "Backup")' -f $link
        $malformed = '- [Not a link](<{0}> "Title" extra)' -f $link
        $unlinked = $index.Replace("- [Saved guide](<$link>)", "$unrelated`n$malformed")
        [IO.File]::WriteAllText($topic.Path, $unlinked)
        (& $wiki -Action SaveDocument @request -Inbox).Path | Should -BeExactly $saved.Path
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly "$unlinked`n- [Saved guide](<$link>)`n"
    }

    It 'test:PersonalWiki.DocumentCapture rejects ambiguous selections and writes nothing for missing or unreadable declared inputs' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Unchanged'
        $before = Get-Content -LiteralPath $topic.Path -Raw
        $original = Join-Path $profile 'original.txt'
        $missing = Join-Path $profile 'missing.png'
        $arguments = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Missing inputs'; Summary = 'Nothing to save'
        }
        { & $wiki -Action SaveDocument @arguments -Inbox -TopicId $topic.Id -Markdown 'One explanation' } |
            Should -Throw '*choose exactly one*'
        { & $wiki -Action SaveDocument @arguments -Inbox -DocumentPath $original -Markdown 'Another selection' } |
            Should -Throw '*select exactly one*'
        { & $wiki -Action SaveDocument @arguments -TopicId 'topic-gone-1234abcd' -Markdown 'No topic' } |
            Should -Throw '*was not found*'

        $result = & $wiki -Action SaveDocument @arguments -TopicId $topic.Id -DocumentPath $original -AttachmentPath $missing
        $result.Status | Should -BeExactly incomplete
        $result.MissingInputs.Role | Should -Be @('original', 'attachment')
        $result.MissingInputs.Path | Should -Be @($original, $missing)
        Set-Content -LiteralPath $original -Value 'Readable original'
        $locked = [IO.File]::Open($original, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        try {
            $denied = & $wiki -Action SaveDocument @arguments -TopicId $topic.Id -DocumentPath $original
            $denied.Status | Should -BeExactly incomplete
            $denied.MissingInputs[0].Path | Should -BeExactly $original
        }
        finally { $locked.Dispose() }
        $missingAttachment = & $wiki -Action SaveDocument @arguments -TopicId $topic.Id -DocumentPath $original -AttachmentPath $missing
        $missingAttachment.Status | Should -BeExactly incomplete
        $missingAttachment.MissingInputs[0].Path | Should -BeExactly $missing
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $before
        @(Get-ChildItem -LiteralPath (Split-Path -Parent $topic.Path) -Force).Count | Should -Be 1

        (& $wiki -Action SaveDocument @arguments -TopicId $topic.Id -DocumentPath $original).Status | Should -BeExactly saved
    }

    It 'test:PersonalWiki.DocumentCapture reports an attachment below a regular file as incomplete without weakening path checks' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $file = Join-Path $profile 'not-a-folder'
        Set-Content -LiteralPath $file -Value 'Regular file'
        $attachment = Join-Path $file 'nested' 'attachment.txt'
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Blocked attachment'; Summary = 'Disposable synthetic guide'; Markdown = 'Selected text'; Inbox = $true
        }
        $result = & $wiki -Action SaveDocument @request -AttachmentPath $attachment
        $result.Status | Should -BeExactly incomplete
        $result.MissingInputs.Count | Should -Be 1
        $result.MissingInputs[0].Role | Should -BeExactly attachment
        $result.MissingInputs[0].Path | Should -BeExactly $attachment
        { & $wiki -Action SaveDocument @request -AttachmentPath 'relative.txt' } | Should -Throw '*absolute local path*'

        $directory = Join-Path $profile 'source-directory'
        [void][IO.Directory]::CreateDirectory($directory)
        $link = Join-Path $profile 'linked-source'
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        New-Item -ItemType $linkType -Path $link -Target $directory | Out-Null
        { & $wiki -Action SaveDocument @request -AttachmentPath (Join-Path $link 'missing.txt') } |
            Should -Throw '*linked wiki path*'
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'inbox') -Force).Count | Should -Be 0
    }

    It 'test:PersonalWiki.DocumentCapture shares the scoped writer lock and preserves current index links and edits' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $topic = & $wiki -Action NewTopic -Title 'Guides'
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            TopicId = $topic.Id; Title = 'First guide'; Summary = 'Disposable synthetic guide.'
        }
        $first = & $wiki -Action SaveDocument @request -Markdown 'First explanation.'
        $first.Status | Should -BeExactly saved
        $request.Title = 'Second guide'
        $ready = [Threading.ManualResetEventSlim]::new()
        $release = [Threading.ManualResetEventSlim]::new()
        $writer = [powershell]::Create()
        try {
            $hold = {
                param($Name, $Page, $Ready, $Release)
                $mutex = [Threading.Mutex]::new($false, $Name)
                try {
                    if (-not $mutex.WaitOne(0)) { throw 'Fixture could not acquire the writer lock.' }
                    try {
                        Add-Content -LiteralPath $Page -Value 'Keep the latest topic edit.' -ErrorAction Stop
                        $Ready.Set()
                        if (-not $Release.Wait(10000)) { throw 'Fixture did not release the writer lock.' }
                    }
                    finally { $mutex.ReleaseMutex() }
                }
                finally { $mutex.Dispose() }
            }
            $null = $writer.AddScript($hold.ToString()).AddArgument("skalary-personal-wiki-capture-$key").
                AddArgument($topic.Path).AddArgument($ready).AddArgument($release)
            $running = $writer.BeginInvoke()
            try {
                $ready.Wait(10000) | Should -BeTrue
                $edited = Get-Content -LiteralPath $topic.Path -Raw
                { & $wiki -Action SaveDocument @request -Markdown 'Second explanation.' } |
                    Should -Throw '*another wiki write is active*'
                Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $edited
                @(Get-ChildItem -LiteralPath (Split-Path -Parent $topic.Path) -Directory).Count | Should -Be 1
            }
            finally {
                $release.Set()
                $null = $writer.EndInvoke($running)
            }
        }
        finally {
            $writer.Dispose()
            $release.Dispose()
            $ready.Dispose()
        }

        $second = & $wiki -Action SaveDocument @request -Markdown 'Second explanation.'
        $second.Status | Should -BeExactly saved
        $firstBundle = Split-Path -Leaf (Split-Path -Parent $first.Path)
        $secondBundle = Split-Path -Leaf (Split-Path -Parent $second.Path)
        $index = Get-Content -LiteralPath $topic.Path -Raw
        $index | Should -Match 'Keep the latest topic edit\.'
        $index | Should -Match ([regex]::Escape("- [First guide](<$firstBundle/guide.md>)"))
        $index | Should -Match ([regex]::Escape("- [Second guide](<$secondBundle/guide.md>)"))
        Test-Path -LiteralPath $first.Document.Path -PathType Leaf | Should -BeTrue
        Test-Path -LiteralPath $second.Document.Path -PathType Leaf | Should -BeTrue
        $repeat = & $wiki -Action SaveDocument @request -Markdown 'Second explanation.'
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $second.Path
        Get-Content -LiteralPath $topic.Path -Raw | Should -BeExactly $index
    }

    It 'test:PersonalWiki.DocumentCapture uses one wiki without a work gate and keeps the selected root and ID bound' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $arguments = @{
            ExpectedVaultRoot = $work.VaultRoot; ExpectedVaultId = $work.VaultId
            Title = 'Work guide'; Summary = 'Selected work explanation'; Markdown = 'Only in work.'; Inbox = $true
        }
        $arguments.ExpectedVaultId = $personal.VaultId
        { & $wiki -Action SaveDocument @arguments -Scope Work } | Should -Throw '*vault changed*'
        $arguments.ExpectedVaultId = $work.VaultId
        $note = & $wiki -Action SaveDocument @arguments
        $note.Path | Should -BeLike "$($work.VaultRoot)*"
        (& $wiki -Action SaveDocument @arguments -Scope Work).Path | Should -BeExactly $note.Path

        $other = Select-WorkWiki (Join-Path $profile 'other work')
        { & $wiki -Action SaveDocument @arguments -Scope Work -WorkScopeApproved } | Should -Throw '*vault changed*'
        @(Get-ChildItem -LiteralPath (Join-Path $other.VaultRoot 'inbox') -Force).Count | Should -Be 0
        @(Get-ChildItem -LiteralPath (Join-Path $personal.VaultRoot 'inbox') -Force).Count | Should -Be 0
    }

    It 'test:PersonalWiki.ExplicitHierarchySave creates a flat chain, links byte-identical payloads, and reuses the leaf for explanations' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $other = & $wiki -Action NewTopic -Title 'section B'
        $checkout = Join-Path $profile 'checkout'
        $origin = 'https://example.org/guides/demo.git'
        New-ProjectCheckout $checkout $origin
        $null = & $wiki -Action SetTopicRepositories @bound -TopicId $other.Id -Repository $origin

        $original = Join-Path $profile 'Original guide.bin'
        $attachment = Join-Path $profile 'Figure (1).png'
        [IO.File]::WriteAllBytes($original, [byte[]]@(0, 255, 13, 10))
        [IO.File]::WriteAllBytes($attachment, [byte[]]@(137, 80, 78, 71))
        $saved = & $wiki -Action SaveDocument @bound -SourceCheckout $checkout `
            -Title 'Generated guide' -Summary 'Selected guide and figure.' -DocumentPath $original `
            -AttachmentPath $attachment -TopicPath 'topicA','section B','subsection X'
        $saved.Status | Should -BeExactly saved

        $topics = @(& $wiki -Action ListTopics)
        $topics.Count | Should -Be 4
        $root = $topics | Where-Object Title -CEQ 'topicA'
        $root.ParentId | Should -BeNullOrEmpty
        $section = $topics | Where-Object ParentId -CEQ $root.Id
        $section.Title | Should -BeExactly 'section B'
        $leaf = $topics | Where-Object ParentId -CEQ $section.Id
        $leaf.Title | Should -BeExactly 'subsection X'
        foreach ($topic in @($root, $section, $leaf)) {
            $topic.Path | Should -BeExactly (Join-Path $vault.VaultRoot 'topics' $topic.Id 'index.md')
        }

        $leafFolder = Split-Path -Parent $leaf.Path
        $bundle = Split-Path -Parent $saved.Path
        Split-Path -Parent $bundle | Should -BeExactly $leafFolder
        $guideLink = [IO.Path]::GetRelativePath($leafFolder, $saved.Path).Replace('\', '/')
        Get-Content -LiteralPath $leaf.Path -Raw | Should -Match ([regex]::Escape("- [Generated guide](<$guideLink>)"))
        $guide = Get-Content -LiteralPath $saved.Path -Raw
        $guide | Should -Match ([regex]::Escape('[Topic](<../index.md>)'))
        foreach ($payload in @($saved.Document) + $saved.Attachments) {
            $guide | Should -Match ([regex]::Escape("](<$($payload.Link)>)"))
            [IO.Path]::GetFullPath((Join-Path $bundle ([uri]::UnescapeDataString($payload.Link)))) |
                Should -BeExactly $payload.Path
        }
        (Get-FileHash -LiteralPath $saved.Document.Path).Hash | Should -BeExactly (Get-FileHash -LiteralPath $original).Hash
        (Get-FileHash -LiteralPath $saved.Attachments[0].Path).Hash | Should -BeExactly (Get-FileHash -LiteralPath $attachment).Hash

        $page = Get-Content -LiteralPath $section.Path -Raw
        Set-Content -LiteralPath $section.Path -NoNewline -Value ($page.Replace('Aliases: ', 'Aliases: Detail'))
        $explanation = 'Selected **explanation**.'
        $second = & $wiki -Action SaveDocument @bound -Title 'Walkthrough' -Summary 'Selected explanation.' `
            -Markdown $explanation -TopicPath 'TOPICA','detail','Subsection X'
        $second.Status | Should -BeExactly saved
        Split-Path -Parent (Split-Path -Parent $second.Path) | Should -BeExactly $leafFolder
        Get-Content -LiteralPath $second.Document.Path -Raw | Should -BeExactly $explanation
        @(& $wiki -Action ListTopics).Count | Should -Be 4
    }

    It 'test:PersonalWiki.ExplicitHierarchyGuards creates no topics or bundles for invalid paths, selections, inputs or vault binding' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Blocked guide'; Summary = 'Disposable synthetic guide.'
        }
        $path = @('Unwritten','Child')
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath @() } |
            Should -Throw '*one to 4 names*'
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath 'Unwritten',' ' } |
            Should -Throw '*every topic path segment must have a name*'
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath 'Unwritten','B','C','D','E' } |
            Should -Throw '*one to 4 names*'
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath $path -TopicId 'topic-gone-1234abcd' } |
            Should -Throw '*cannot be combined*'
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath $path -Inbox } |
            Should -Throw '*cannot be combined*'
        { & $wiki -Action SaveDocument @request -TopicPath $path } | Should -Throw '*select exactly one*'

        $missing = Join-Path $profile 'missing.png'
        $result = & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath $path -AttachmentPath $missing
        $result.Status | Should -BeExactly incomplete
        $result.MissingInputs[0].Path | Should -BeExactly $missing
        { & $wiki -Action SaveDocument @request -DocumentPath 'relative.txt' -TopicPath $path } |
            Should -Throw '*absolute local path*'
        $request.ExpectedVaultId = '0' * 32
        { & $wiki -Action SaveDocument @request -Markdown 'Text' -TopicPath $path } | Should -Throw '*vault changed*'
        @(Get-ChildItem -LiteralPath @((Join-Path $vault.VaultRoot 'topics'), (Join-Path $vault.VaultRoot 'inbox')) -Force).Count |
            Should -Be 0
    }

    It 'test:PersonalWiki.ExplicitHierarchyGuards rejects ambiguous siblings and returns a duplicate without an unused branch' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Duplicate guide'; Summary = 'Disposable synthetic guide.'
        }
        $null = & $wiki -Action NewTopic -Title 'Shared'
        $null = & $wiki -Action NewTopic -Title 'Other' -Aliases 'Shared'
        { & $wiki -Action SaveDocument @request -Markdown 'New text' -TopicPath 'Shared','Unwritten' } |
            Should -Throw "*ambiguous topic path segment 'Shared'*"

        $first = & $wiki -Action SaveDocument @request -Markdown 'Existing text' -Inbox
        $first.Status | Should -BeExactly saved
        Add-Content -LiteralPath $first.Path -Value 'Keep my edits.'
        $edited = Get-Content -LiteralPath $first.Path -Raw
        $repeat = & $wiki -Action SaveDocument @request -Markdown 'Existing text' -TopicPath 'Unwritten','Child'
        $repeat.Status | Should -BeExactly duplicate
        $repeat.Path | Should -BeExactly $first.Path
        Get-Content -LiteralPath $first.Path -Raw | Should -BeExactly $edited
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'topics') -Recurse -Force).Count | Should -Be 4
    }

    It 'test:PersonalWiki.ExplicitHierarchyGuards surfaces a real staging write failure after topic creation without publishing a bundle' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $fault = @{ Collision = $null }
        Mock Join-Path {
            $guide = [IO.Path]::Combine([string]$Path[0], $ChildPath)
            [IO.File]::WriteAllText($guide, 'A competing file occupies the staged guide path.')
            $fault.Collision = $guide
            return $guide
        } -ParameterFilter { $Path -like '*.pw-*.tmp' -and $ChildPath -ceq 'guide.md' }

        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Interrupted guide'; Summary = 'Disposable synthetic guide.'; Markdown = 'Selected text.'
            TopicPath = @('Atlas','API')
        }
        $output = [Collections.Generic.List[object]]::new()
        { & $wiki -Action SaveDocument @request | ForEach-Object { $output.Add($_) } } | Should -Throw '*already exists*'
        $fault.Collision | Should -Not -BeNullOrEmpty
        $output.Count | Should -Be 0
        $topics = @(& $wiki -Action ListTopics)
        $topics.Count | Should -Be 2
        $root = $topics | Where-Object Title -CEQ 'Atlas'
        $leaf = $topics | Where-Object ParentId -CEQ $root.Id
        $leaf.Title | Should -BeExactly API
        $leafDirectory = Split-Path -Parent $leaf.Path
        (Split-Path -Parent (Split-Path -Parent $fault.Collision)) | Should -BeExactly $leafDirectory
        (Get-ChildItem -LiteralPath $leafDirectory -Force).Name | Should -BeExactly 'index.md'
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'inbox') -Force).Count | Should -Be 0
    }

    It 'test:PersonalWiki.ExplicitHierarchyContracts ships explicit path guidance for all five writers without granting automatic creation' {
        $automaticGuards = @{
            'pw-capture' = 'Never pass inferred names via `-TopicPath`'
            'pw-save' = 'do not infer a new hierarchy'
            'pw-file' = 'do not infer\s+a destination'
            'pw-topic' = 'never create topics to satisfy `open`'
            'pw-meetings' = 'Scheduled visits and inferred routing still use existing topic IDs\s+only'
        }
        foreach ($skill in $automaticGuards.Keys) {
            $guidance = Get-Content -LiteralPath (Join-Path $native 'personal-wiki' 'skills' $skill 'SKILL.md') -Raw
            $guidance | Should -Match '-TopicPath\s+@\(' -Because "$skill ships a literal named-path example"
            $guidance | Should -Match '\bcreat(?:e|es|ing) missing levels\b' -Because "$skill describes named-path creation"
            $guidance | Should -Match $automaticGuards[$skill] -Because "$skill retains its automatic routing limit"
        }

        $vault = Select-Wiki (Join-Path $profile 'vault')
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $request = $bound + @{ Title = 'Review guide'; Summary = 'Guide for Atlas / Reviews.'; Markdown = 'Selected text.' }
        (& $wiki -Action SaveDocument @request).Status | Should -BeExactly needs-destination
        (& $wiki -Action Capture @bound -Url 'https://example.org/guides/review' -Summary $request.Summary).Status |
            Should -BeExactly inbox
        @(& $wiki -Action ListTopics).Count | Should -Be 0

        (& $wiki -Action SaveDocument @request -TopicPath @('Atlas', 'Reviews')).Status | Should -BeExactly saved
        @(& $wiki -Action ListTopics).Count | Should -Be 2
    }

    It 'test:PersonalWiki.ExplicitHierarchyCommands creates or reuses named destinations for topic creation, capture and Inbox filing' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $topic = & $wiki -Action NewTopic @bound -TopicPath 'Atlas','API'
        $topic.Status | Should -BeExactly created
        $same = & $wiki -Action NewTopic @bound -TopicPath 'atlas','api'
        $same.Status | Should -BeExactly existing
        $same.Id | Should -BeExactly $topic.Id
        $same.Path | Should -BeExactly $topic.Path

        $filed = & $wiki -Action Capture @bound -Url 'https://example.org/fieldwork/survey' `
            -Summary 'Readable survey evidence.' -TopicPath 'Fieldwork','Survey / Tools','Meters'
        $filed.Status | Should -BeExactly filed
        $topics = @(& $wiki -Action ListTopics)
        $topics.Count | Should -Be 5
        $fieldwork = $topics | Where-Object Title -CEQ 'Fieldwork'
        $survey = $topics | Where-Object ParentId -CEQ $fieldwork.Id
        $survey.Title | Should -BeExactly 'Survey / Tools'
        $meters = $topics | Where-Object Id -CEQ $filed.TopicId
        $meters.Title | Should -BeExactly Meters
        $meters.ParentId | Should -BeExactly $survey.Id
        (Split-Path -Parent $filed.Path) | Should -BeExactly (Split-Path -Parent $meters.Path)
        $filedName = Split-Path -Leaf $filed.Path
        Get-Content -LiteralPath $meters.Path -Raw | Should -Match ([regex]::Escape("](<$filedName>)"))

        $source = 'https://example.org/atlas/signing'
        $unfiled = & $wiki -Action Capture @bound -Url $source -Summary 'Readable signing evidence.'
        $unfiled.Status | Should -BeExactly inbox
        Add-Content -LiteralPath $unfiled.Path -Value 'Keep my edits.'
        $hash = (Get-FileHash -LiteralPath $unfiled.Path).Hash
        $inspection = & $wiki -Action InspectInbox
        $noteId = $inspection.Notes[0].Id
        $move = @{ VaultKey = $inspection.VaultKey; NoteId = $noteId }
        $moved = & $wiki -Action MoveInboxNote @move -TopicPath 'ATLAS','api','Signing','Keys'
        $moved.Status | Should -BeExactly moved
        $moved.NoteId | Should -BeExactly $noteId
        (Get-FileHash -LiteralPath $moved.Path).Hash | Should -BeExactly $hash
        Test-Path -LiteralPath $unfiled.Path | Should -BeFalse
        $topics = @(& $wiki -Action ListTopics)
        $topics.Count | Should -Be 7
        $signing = $topics | Where-Object ParentId -CEQ $topic.Id
        $signing.Title | Should -BeExactly Signing
        $keys = $topics | Where-Object Id -CEQ $moved.TopicId
        $keys.Title | Should -BeExactly Keys
        $keys.ParentId | Should -BeExactly $signing.Id
        (Split-Path -Parent $moved.Path) | Should -BeExactly (Split-Path -Parent $keys.Path)
        $movedName = Split-Path -Leaf $moved.Path
        Get-Content -LiteralPath $keys.Path -Raw | Should -Match ([regex]::Escape("](<$movedName>)"))
        (& $wiki -Action InspectCapture -Url "$source#repeat").Path | Should -BeExactly $moved.Path

        { & $wiki -Action MoveInboxNote @move -TopicPath 'Unwritten','Child' } | Should -Throw '*no longer in Inbox*'
        $duplicate = & $wiki -Action Capture @bound -Url $source -Summary 'A repeat.' -TopicPath 'Unwritten','Child'
        $duplicate.Status | Should -BeExactly duplicate
        $duplicate.Path | Should -BeExactly $moved.Path
        @(& $wiki -Action ListTopics).Count | Should -Be 7
    }

    It 'test:PersonalWiki.ExplicitHierarchyGuards rejects mixed paths, invalid capture evidence and mismatched Inbox sources without creating topics' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $first = & $wiki -Action NewTopic -Title 'Shared'
        $null = & $wiki -Action NewTopic -Title 'Other' -Aliases 'Shared'
        $path = @('Unwritten','Child')
        $capture = $bound + @{ Url = 'https://example.org/native/path'; TopicPath = $path }
        { & $wiki -Action Capture @capture -Summary 'Readable evidence' -TopicId $first.Id } |
            Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @capture -Summary 'Readable evidence' -Inbox } | Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @capture -Summary 'Readable evidence' -TopicPath @() } |
            Should -Throw '*one to 4 names*'
        { & $wiki -Action Capture @capture -Summary 'Readable evidence' -ProjectId $first.Id -TopicPath 'A','B','C','D' } |
            Should -Throw '*one to 3 child names*'
        { & $wiki -Action Capture @capture -Summary 'Readable evidence' -Url 'http://example.org/unsafe' } |
            Should -Throw '*public HTTPS*'
        { & $wiki -Action Capture @capture -Summary ' ' } | Should -Throw '*short evidenced summary*'
        (& $wiki -Action Capture @capture -Unreadable).Status | Should -BeExactly unreadable

        { & $wiki -Action NewTopic @bound -TopicPath $path -Title 'Mixed' } | Should -Throw '*cannot be combined*'
        { & $wiki -Action NewTopic @bound -TopicPath 'Shared','Unwritten' } | Should -Throw '*ambiguous topic path segment*'
        { & $wiki -Action NewTopic @bound -ExpectedVaultId ('0' * 32) -TopicPath $path } | Should -Throw '*vault changed*'
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'inbox') -Force).Count | Should -Be 0

        $inboxUrl = 'https://example.org/native/inbox'
        $inbox = & $wiki -Action Capture @bound -Url $inboxUrl -Summary 'Saved before filing.'
        $text = Get-Content -LiteralPath $inbox.Path -Raw
        $repeat = $bound + @{ Url = $inboxUrl; TopicPath = $path; Summary = 'Repeat evidence.' }
        { & $wiki -Action Capture @repeat -TopicId $first.Id } | Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @repeat -Inbox } | Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @repeat -NewTopicTitle 'Inferred' } | Should -Throw '*cannot be combined*'
        { & $wiki -Action Capture @repeat -EvidenceId 'saved-evidence' } | Should -Throw '*cannot be combined*'
        $duplicate = & $wiki -Action Capture @repeat
        $duplicate.Status | Should -BeExactly duplicate
        $duplicate.Path | Should -BeExactly $inbox.Path
        Get-Content -LiteralPath $inbox.Path -Raw | Should -BeExactly $text
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'inbox') -Force).Count | Should -Be 1

        $inspection = & $wiki -Action InspectInbox
        $move = @{ VaultKey = $inspection.VaultKey; NoteId = $inspection.Notes[0].Id; TopicPath = $path }
        { & $wiki -Action MoveInboxNote @move -TopicId $first.Id } | Should -Throw '*cannot be combined*'
        { & $wiki -Action MoveInboxNote @move -TopicPath 'Unwritten',' ' } | Should -Throw '*every topic path segment*'
        { & $wiki -Action MoveInboxNote @move -VaultKey ('0' * 64) } | Should -Throw '*vault changed*'
        Set-Content -LiteralPath $inbox.Path -NoNewline -Value ($text.Replace('/native/inbox', '/native/changed'))
        { & $wiki -Action MoveInboxNote @move } | Should -Throw '*does not match its saved source*'
        Test-Path -LiteralPath $inbox.Path -PathType Leaf | Should -BeTrue
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'topics') -Recurse -Force).Count | Should -Be 4
    }

    It 'test:PersonalWiki.ProjectRouting binds two repositories and resolves equivalent origins from real linked worktrees' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $project = & $wiki -Action NewTopic -Title 'Project'
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $binding = & $wiki -Action SetTopicRepositories @bound -TopicId $project.Id -Repository @(
            'https://fixture-user:not-a-credential@EXAMPLE.org/team/Guide.git', 'git@example.org:team/demo.git'
        )
        $binding.Repositories | Should -Be @('example.org/team/Guide', 'example.org/team/demo')
        (& $wiki -Action GetTopicRepositories @bound -TopicId $project.Id).Repositories | Should -Be $binding.Repositories
        $projectFolder = Split-Path -Parent $project.Path
        Get-Content -LiteralPath (Join-Path $projectFolder 'repositories.txt') -Raw |
            Should -Not -Match 'fixture-user|not-a-credential|://'

        $repositories = @(
            @{ Origin = 'git@example.org:team/Guide.git'; Branch = 'one' }
            @{ Origin = 'https://example.org:443/team/demo'; Branch = 'two' }
        )
        foreach ($repository in $repositories) {
            $checkout = Join-Path $profile "checkout-$($repository.Branch)"
            $linked = Join-Path $profile "unrelated-worktree-name-$($repository.Branch)"
            New-ProjectCheckout $checkout $repository.Origin
            Invoke-FixtureGit $checkout @('-c','user.name=Test','-c','user.email=fixture@example.invalid',
                '-c','commit.gpgSign=false','commit','--allow-empty','-qm','fixture')
            Invoke-FixtureGit $checkout @('worktree','add','-q','--detach',$linked)
            foreach ($source in @($checkout, $linked)) {
                $note = & $wiki -Action SaveDocument @bound -SourceCheckout $source `
                    -Title 'Repository guide' -Summary 'Local documentation' -Markdown "Selected explanation for $source."
                $note.Status | Should -BeExactly saved
                Split-Path -Parent (Split-Path -Parent $note.Path) | Should -BeExactly $projectFolder
            }
        }
    }

    It 'test:PersonalWiki.ProjectRouting offers every top-level topic and Inbox when there is no unique match' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $project = & $wiki -Action NewTopic -Title 'Bound topic'
        $legacy = & $wiki -Action NewTopic -Title 'Unbound legacy topic'
        $legacyHeader = Get-Content -LiteralPath $legacy.Path -Raw
        $bound = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $nested = & $wiki -Action Capture @bound -ProjectId $legacy.Id -TopicPath 'Nested area' `
            -Url 'https://example.org/nested-reference' -Summary 'A capture filed in a nested topic.'
        $nested.Status | Should -BeExactly filed
        $binding = @{ TopicId = $project.Id; Repository = @('https://example.org/team/guide') }
        & $wiki -Action SetTopicRepositories @bound @binding | Out-Null
        $projectBindings = Join-Path (Split-Path -Parent $project.Path) 'repositories.txt'
        $before = Get-Content -LiteralPath $projectBindings -Raw
        { & $wiki -Action SetTopicRepositories @bound -TopicId $project.Id -Repository @('https://example.org/team/replacement', '../local') } |
            Should -Throw '*no bindings were changed*'
        Get-Content -LiteralPath $projectBindings -Raw | Should -BeExactly $before
        $checkout = Join-Path $profile 'source'
        New-ProjectCheckout $checkout
        $save = @{ Title = 'Guide'; Summary = 'Notes'; Markdown = 'Selected text.' }

        $routes = @(
            & $wiki -Action SaveDocument @bound @save
            & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
            Invoke-FixtureGit $checkout @('config','--local','remote.origin.url','file:///not-a-network-origin')
            & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
            Invoke-FixtureGit $checkout @('config','--local','remote.origin.url','https://example.org/team/unmatched')
            & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
        )
        $routes.Reason | Should -Be @('no-source-checkout', 'origin-unavailable', 'origin-unsupported', 'no-match')
        foreach ($choice in $routes) {
            $choice.Status | Should -BeExactly 'needs-destination'
            $choice.Destinations.Count | Should -Be 3
            $choice.Destinations.Title | Should -Contain 'Unbound legacy topic'
            $choice.Destinations.TopicId | Should -Contain $project.Id
            $choice.Destinations.TopicId | Should -Not -Contain $nested.TopicId
            ($choice.Destinations | Where-Object Kind -EQ 'inbox').Title | Should -BeExactly Inbox
        }
        Get-Content -LiteralPath $legacy.Path -Raw | Should -BeExactly $legacyHeader
        @(Get-ChildItem -LiteralPath $vault.VaultRoot -Recurse -Filter 'guide.md').Count | Should -Be 0

        Invoke-FixtureGit $checkout @('config','--local','remote.origin.url','ssh://git@example.org:22/team/guide.git')
        $explicit = & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout -TopicId $legacy.Id
        $explicit.Status | Should -BeExactly saved
        Split-Path -Parent (Split-Path -Parent $explicit.Path) | Should -BeExactly (Split-Path -Parent $legacy.Path)
        @((& $wiki -Action GetTopicRepositories @bound -TopicId $legacy.Id).Repositories).Count | Should -Be 0
        Get-Content -LiteralPath $projectBindings -Raw | Should -BeExactly $before

        $other = & $wiki -Action NewTopic -Title 'Another bound topic'
        & $wiki -Action SetTopicRepositories @bound -TopicId $other.Id -Repository @('git@example.org:team/guide.git') | Out-Null
        $save.Markdown = 'New selected text.'
        $choice = & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
        $choice.Reason | Should -BeExactly 'ambiguous-match'
        $choice.Destinations.Count | Should -Be 4
        $choice.Destinations.TopicId | Should -Contain $legacy.Id
        $inbox = & $wiki -Action SaveDocument @bound @save -Inbox
        Split-Path -Parent (Split-Path -Parent $inbox.Path) | Should -BeExactly (Join-Path $vault.VaultRoot 'inbox')
        Get-Content -LiteralPath $projectBindings -Raw | Should -BeExactly $before
        (& $wiki -Action GetTopicRepositories @bound -TopicId $other.Id).Repositories | Should -Be @('example.org/team/guide')

        $cleared = & $wiki -Action SetTopicRepositories @bound -TopicId $other.Id -Repository @()
        $cleared.Repositories.Count | Should -Be 0
        $save.Markdown = 'Selected text once the conflicting binding was removed.'
        $unique = & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
        Split-Path -Parent (Split-Path -Parent $unique.Path) | Should -BeExactly (Split-Path -Parent $project.Path)

        $nestedOrigin = 'https://example.org/team/nested'
        & $wiki -Action SetTopicRepositories @bound -TopicId $nested.TopicId -Repository @($nestedOrigin) | Out-Null
        Invoke-FixtureGit $checkout @('config','--local','remote.origin.url',$nestedOrigin)
        $save.Markdown = 'Selected text for a repository bound directly to the nested topic.'
        $nestedSave = & $wiki -Action SaveDocument @bound @save -SourceCheckout $checkout
        $nestedSave.Status | Should -BeExactly saved
        Split-Path -Parent (Split-Path -Parent $nestedSave.Path) | Should -BeExactly (Split-Path -Parent $nested.Path)
    }

    It 'test:PersonalWiki.ProjectRouting offers destinations for a checkout below a regular file but rejects linked and unsafe paths' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Unbound project'
        $file = Join-Path $profile 'not-a-folder'
        Set-Content -LiteralPath $file -Value 'Regular file'
        $request = @{
            ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId
            Title = 'Unrouted guide'; Summary = 'Disposable synthetic guide'; Markdown = 'Selected text.'
        }
        $result = & $wiki -Action SaveDocument @request -SourceCheckout (Join-Path $file 'nested' 'checkout')
        $result.Status | Should -BeExactly needs-destination
        $result.Reason | Should -BeExactly origin-unavailable
        $result.Destinations.Title | Should -Be @('Unbound project', 'Inbox')
        $result.Destinations[0].TopicId | Should -BeExactly $topic.Id
        { & $wiki -Action SaveDocument @request -SourceCheckout 'relative-checkout' } | Should -Throw '*absolute local path*'
        $link = Join-Path $profile 'linked-source'
        $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        New-Item -ItemType $linkType -Path $link -Target $vault.VaultRoot | Out-Null
        { & $wiki -Action SaveDocument @request -SourceCheckout (Join-Path $link 'unavailable') } |
            Should -Throw '*linked wiki path*'
        @(Get-ChildItem -LiteralPath $vault.VaultRoot -Recurse -Filter 'guide.md').Count | Should -Be 0
    }

    It 'test:PersonalWiki.ProjectRouting confines origin detection and pending choices to the originally selected scope and vault' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $personalTopic = & $wiki -Action NewTopic -Title 'Personal topic'
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $workArgs = @{ Scope = 'Work'; WorkScopeApproved = $true; ExpectedVaultRoot = $work.VaultRoot; ExpectedVaultId = $work.VaultId }
        $personalArgs = @{ ExpectedVaultRoot = $personal.VaultRoot; ExpectedVaultId = $personal.VaultId }
        $workTopic = & $wiki -Action NewTopic @workArgs -Title 'Private work topic'
        $origin = 'https://example.org/team/guide'
        & $wiki -Action SetTopicRepositories @workArgs -TopicId $workTopic.Id -Repository $origin | Out-Null
        $checkout = Join-Path $profile 'source'
        New-ProjectCheckout $checkout $origin
        $save = @{ Title = 'Guide'; Summary = 'Notes'; Markdown = 'Selected explanation.' }
        Select-Wiki $personal.VaultRoot | Out-Null
        $result = & $wiki -Action SaveDocument @personalArgs @save -SourceCheckout $checkout
        $result.Reason | Should -BeExactly 'no-match'
        $result.Destinations.Title | Should -Be @('Personal topic','Inbox')

        { & $wiki -Action SaveDocument @personalArgs @save -Scope Work -WorkScopeApproved -TopicId $personalTopic.Id } |
            Should -Not -Throw
        $new = Select-Wiki (Join-Path $profile 'different personal')
        { & $wiki -Action SaveDocument @personalArgs @save -Inbox } | Should -Throw '*vault changed*'
        @(Get-ChildItem -LiteralPath (Join-Path $new.VaultRoot 'inbox') -Force).Count | Should -Be 0
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -Filter 'guide.md').Count | Should -Be 0
    }

    It 'test:PersonalWiki.DocumentDiscovery finds guides by title and summary in the selected topic and Inbox, not their payloads' {
        $vault = Select-Wiki (Join-Path $profile 'vault')
        $topic = & $wiki -Action NewTopic -Title 'Fieldwork'
        $original = Join-Path $profile 'generated.bin'
        $image = Join-Path $profile 'figure.png'
        [IO.File]::WriteAllBytes($original, [Text.Encoding]::UTF8.GetBytes('original-only-keyword'))
        [IO.File]::WriteAllBytes($image, [Text.Encoding]::UTF8.GetBytes('attachment-only-keyword'))
        $binding = @{ ExpectedVaultRoot = $vault.VaultRoot; ExpectedVaultId = $vault.VaultId }
        $filed = & $wiki -Action SaveDocument @binding -TopicId $topic.Id -Title 'Water & Reef Guide' `
            -Summary 'Observing benthic currents' -DocumentPath $original -AttachmentPath $image
        $inbox = & $wiki -Action SaveDocument @binding -Inbox -Title 'Acrylic calibration' `
            -Summary 'Observing benthic currents later' -Markdown 'explanation-only-keyword'
        [IO.File]::Delete($original)
        [IO.File]::Delete($image)
        Add-Content -LiteralPath $filed.Path -Value '[Not an attachment](<https://example.org/guide-body-only-keyword>)'

        $title = & $wiki -Action Search -Query 'water & reef guide'
        $title.Results.Count | Should -Be 1
        $match = $title.Results[0]
        $match.Kind | Should -BeExactly document
        $match.Match | Should -BeExactly phrase
        $match.Title | Should -BeExactly 'Water & Reef Guide'
        $match.Link | Should -BeExactly ([uri]$filed.Path).AbsoluteUri
        $match.Locations.Document | Should -BeExactly $filed.Document.Path
        $match.Locations.Attachments | Should -Be @($filed.Attachments[0].Path)
        $summary = & $wiki -Action Search -Query 'benthic currents'
        $summary.Results.Link | Should -Contain ([uri]$inbox.Path).AbsoluteUri
        ($summary.Results | Where-Object Title -CEQ 'Acrylic calibration').Locations.Document | Should -BeExactly $inbox.Document.Path
        $scoped = & $wiki -Action Search -TopicId $topic.Id -Query 'benthic currents'
        $scoped.Results.Link | Should -Be @(([uri]$filed.Path).AbsoluteUri)
        foreach ($notIndexed in 'original-only-keyword', 'attachment-only-keyword', 'explanation-only-keyword', 'guide-body-only-keyword') {
            (& $wiki -Action Search -Query $notIndexed).Status | Should -BeExactly 'no-match'
        }
    }

    It 'test:PersonalWiki.SearchModes returns local exact and partial links and keeps a miss in plain mode' {
        Mock Get-Command { $null } -ParameterFilter { $Name -eq 'node' }
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $searchFixture.topic -Description $searchFixture.description
        $inspection = & $wiki -Action InspectCapture -Url $searchFixture.url
        $note = Save-FixtureCapture $inspection $searchFixture.summary $topic.Id
        New-SearchFixtureNote (Join-Path $root 'inbox') 1 "An unrelated use of $($searchFixture.exact)."
        Add-Content -LiteralPath $note.Path -Value $searchFixture.bodyOnly

        $exact = & $wiki -Action Search -Query $searchFixture.exact -TopicId $topic.Id
        $exact.Mode | Should -BeExactly plain
        $exact.PlainReason | Should -BeExactly node-unavailable
        $exact.MatchCount | Should -Be 1
        $exact.Results[0].Match | Should -BeExactly phrase
        ([uri]$exact.Results[0].Link).LocalPath | Should -BeExactly $note.Path
        $exact.Coverage.NotesChecked | Should -Be 1
        $plain = & $wiki -Action Search -Query $searchFixture.partial
        $plain.Results[0].Match | Should -BeExactly partial
        $plain.Coverage.NotesChecked | Should -Be 2
        foreach ($query in @($searchFixture.paraphrase, $searchFixture.bodyOnly)) {
            $miss = & $wiki -Action Search -Query $query
            $miss.Mode | Should -BeExactly plain
            $miss.Status | Should -BeExactly no-match
            $miss.Results.Count | Should -Be 0
            $miss.Coverage.Complete | Should -BeTrue
            $miss.PSObject.Properties.Name | Should -Not -Contain 'ModelInput'
        }
        $plain.PSObject.Properties.Name | Should -Not -Contain 'ModelInput'
    }

    It 'test:PersonalWiki.SearchModes appends typo matches after literal hits with native bundled Fuse and preserves scope and UTF-8' {
        if (-not $searchNode) { Set-ItResult -Skipped -Because 'Node.js is required to exercise the optional fuzzy runner.'; return }
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title 'Gardening' -Description 'Growing plants' -Aliases @('Horticulture')
        $directory = Split-Path -Parent $topic.Path
        New-SearchFixtureNote $directory 1 'Orchids grow near the window.'
        New-SearchFixtureNote $directory 2 'Orchdis is the literal query.'
        New-SearchFixtureNote (Join-Path $root 'inbox') 3 'Orchids in the inbox.'
        Add-Content -LiteralPath (Join-Path $directory ('ref-{0:x64}.md' -f 1)) -Value 'xylophone body-only evidence'

        $result = & $wiki -Action Search -Query 'orchdis' -TopicId $topic.Id
        $result.Mode | Should -BeExactly fuzzy
        $result.PlainReason | Should -BeNullOrEmpty
        $result.MatchCount | Should -Be 2
        $result.Results.Match | Should -Be @('phrase', 'fuzzy')
        ([uri]$result.Results[1].Link).LocalPath | Should -BeExactly (Join-Path $directory ('ref-{0:x64}.md' -f 1))
        $result.Coverage.NotesChecked | Should -Be 2
        (& $wiki -Action Search -Query 'orchdis').MatchCount | Should -Be 3
        (& $wiki -Action Search -Query 'horticultre').Results[0].Match | Should -BeExactly fuzzy
        (& $wiki -Action Search -Query 'xylophone').Status | Should -BeExactly no-match

        $unicode = -join ([char[]]@(0x017D, 0x6C, 0x75, 0x165, 0x6F, 0x75, 0x10D, 0x6B, 0xFD))
        New-SearchFixtureNote $directory 4 "$unicode flowers."
        (& $wiki -Action Search -Query ($unicode.Substring(0, $unicode.Length - 1) + 'x')).Results[0].Match |
            Should -BeExactly fuzzy
        $empty = & $wiki -Action NewTopic -Title 'Unrelated'
        (& $wiki -Action Search -Query 'orchdis' -TopicId $empty.Id).Status | Should -BeExactly no-match
        Select-Wiki (Join-Path $profile 'empty') | Out-Null
        $noRecords = & $wiki -Action Search -Query 'orchdis'
        $noRecords.Mode | Should -BeExactly fuzzy
        $noRecords.MatchCount | Should -Be 0
        $noRecords.Results.Count | Should -Be 0
    }

    It 'test:PersonalWiki.SearchModes reports the total while capping fuzzy results at twenty links' {
        if (-not $searchNode) { Set-ItResult -Skipped -Because 'Node.js is required to exercise the optional fuzzy runner.'; return }
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        foreach ($number in 1..22) {
            New-SearchFixtureNote (Join-Path $root 'inbox') $number 'Orchids grow here.'
        }
        $result = & $wiki -Action Search -Query 'orchdis'
        $result.Mode | Should -BeExactly fuzzy
        $result.MatchCount | Should -Be 22
        $result.Results.Count | Should -Be 20
        @($result.Results | Where-Object Match -NE fuzzy).Count | Should -Be 0
    }

    It 'test:PersonalWiki.SearchModes ranks only the selected vault guide metadata in the fuzzy runner' {
        if (-not $searchNode) { Set-ItResult -Skipped -Because 'Node.js is required to exercise the optional fuzzy runner.'; return }
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $personalBinding = @{ ExpectedVaultRoot = $personal.VaultRoot; ExpectedVaultId = $personal.VaultId }
        $personalGuide = & $wiki -Action SaveDocument @personalBinding -Inbox -Title 'Orchdis' `
            -Summary 'Only personal.' -Markdown 'Personal explanation.'
        $personalResult = & $wiki -Action Search -Query 'orchdis'
        $personalResult.Results.Match | Should -BeExactly phrase
        $personalResult.Results.Link | Should -BeExactly ([uri]$personalGuide.Path).AbsoluteUri
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $workBinding = New-WorkArguments $work
        $workGuide = & $wiki -Action SaveDocument @workBinding -Scope Work -Inbox -Title 'Work guide' `
            -Summary 'Orchids near the window.' -Markdown 'Astronomy payload.'

        (& $wiki -Action Search -Query 'orchdis').Results.Link | Should -BeExactly ([uri]$workGuide.Path).AbsoluteUri
        $workResult = & $wiki -Action Search @workBinding -Scope Work -Query 'orchdis'
        $workResult.Mode | Should -BeExactly fuzzy
        $workResult.Results.Match | Should -BeExactly fuzzy
        $workResult.Results.Link | Should -BeExactly ([uri]$workGuide.Path).AbsoluteUri
        $workResult.Results[0].Locations.Document | Should -BeExactly $workGuide.Document.Path
        $workResult.PSObject.Properties.Name | Should -Not -Contain 'ModelInput'
        (& $wiki -Action Search @workBinding -Scope Work -Query 'astrnomy').Status | Should -BeExactly no-match
        $bundleId = Split-Path -Leaf (Split-Path -Parent $workGuide.Path)
        $keySearch = & $wiki -Action Search @workBinding -Scope Work -Query $bundleId
        $keySearch.Mode | Should -BeExactly fuzzy
        $keySearch.Status | Should -BeExactly no-match
    }

    It 'test:PersonalWiki.SearchModes falls back for unsupported Node but surfaces version and runner failures' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        New-SearchFixtureNote (Join-Path $root 'inbox') 1 'Orchids grow here.'
        $stub = Join-Path $TestDrive 'search-node.ps1'
        Mock Get-Command { [pscustomobject]@{ Source = $stub } } -ParameterFilter { $Name -eq 'node' }
        Set-Content -LiteralPath $stub -Value '$global:LASTEXITCODE = 0; "v16.20.2"'
        $plain = & $wiki -Action Search -Query 'orchids'
        $plain.Mode | Should -BeExactly plain
        $plain.PlainReason | Should -BeExactly node-unsupported
        $plain.Results[0].Match | Should -BeExactly phrase

        Set-Content -LiteralPath $stub -Value '$global:LASTEXITCODE = 1'
        { & $wiki -Action Search -Query 'orchdis' } | Should -Throw '*determine the Node.js version*'
        Set-Content -LiteralPath $stub -Value @'
param([string]$Argument)
if ($Argument -eq '--version') { $global:LASTEXITCODE = 0; 'v22.16.0' }
else { $global:LASTEXITCODE = 1 }
'@
        { & $wiki -Action Search -Query 'orchdis' } | Should -Throw '*No plain-search fallback*'
        Set-Content -LiteralPath $stub -Value @'
param([string]$Argument)
$global:LASTEXITCODE = 0
if ($Argument -eq '--version') { 'v22.16.0' }
else { '[999]' }
'@
        { & $wiki -Action Search -Query 'orchdis' } | Should -Throw '*Invalid fuzzy wiki search result index*'
    }

    It 'test:PersonalWiki.SearchModes resolves only bounded synthetic Copilot selections and reports an unrelated no-match' {
        Mock Get-Command { throw 'Deeper search must not invoke Node.' } -ParameterFilter { $Name -eq 'node' }
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $topic = & $wiki -Action NewTopic -Title $searchFixture.topic -Description $searchFixture.description
        $note = Save-FixtureCapture (& $wiki -Action InspectCapture -Url $searchFixture.url) $searchFixture.summary $topic.Id
        Add-Content -LiteralPath $note.Path -Value $searchFixture.bodyOnly

        $prepared = & $wiki -Action PrepareDeeperSearch -Query $searchFixture.paraphrase
        $prepared.Status | Should -BeExactly ready
        $prepared.ModelInput | Should -Not -Match ([regex]::Escape($searchFixture.bodyOnly))
        $prepared.ModelInput | Should -Not -Match ([regex]::Escape($searchFixture.url))
        $prepared.ModelInput | Should -Not -Match 'file:|"path":'
        $packet = $prepared.ModelInput | ConvertFrom-Json
        $packet.query | Should -BeExactly $searchFixture.paraphrase
        # Feed the intended result ID from the delivered packet, not an actual model call.
        $selected = @($packet.candidates | Where-Object { $_.kind -eq 'note' -and $_.summary -ceq $searchFixture.summary })
        $selected.Count | Should -Be 1
        $result = & $wiki -Action ResolveDeeperSearch -Query $searchFixture.paraphrase -ExpectedInputId $prepared.InputId `
            -MatchIds $selected[0].id
        $result.Status | Should -BeExactly matched
        ([uri]$result.Results[0].Link).LocalPath | Should -BeExactly $note.Path
        $result.Coverage.NotesChecked | Should -Be 1
        { & $wiki -Action ResolveDeeperSearch -Query $searchFixture.paraphrase -ExpectedInputId $prepared.InputId -MatchIds 'r999' } |
            Should -Throw '*not a prepared candidate*'

        $unrelated = & $wiki -Action PrepareDeeperSearch -Query $searchFixture.unrelated
        $miss = & $wiki -Action ResolveDeeperSearch -Query $searchFixture.unrelated -ExpectedInputId $unrelated.InputId `
            -MatchIds $searchFixture.unrelatedMatchIds
        $miss.Status | Should -BeExactly no-match
        $miss.Results.Count | Should -Be 0
        $miss.Coverage.TopicsChecked | Should -Be 1
        $miss.Coverage.NotesChecked | Should -Be 1
        $miss.Coverage.Complete | Should -BeTrue

        Select-Wiki (Join-Path $profile 'other') | Out-Null
        { & $wiki -Action ResolveDeeperSearch -Query $searchFixture.unrelated -ExpectedInputId $unrelated.InputId -MatchIds @() } |
            Should -Throw '*input changed*'
    }

    It 'test:PersonalWiki.SearchModes binds plain and deeper search to one wiki across legacy scope arguments' {
        Mock Get-Command { $null } -ParameterFilter { $Name -eq 'node' }
        $personal = Select-Wiki (Join-Path $profile 'personal')
        New-SearchFixtureNote (Join-Path $personal.VaultRoot 'inbox') 1 'Shared phrase, personal content.'
        $query = 'Shared phrase'
        $personalResult = & $wiki -Action Search -Query $query
        $personalResult.MatchCount | Should -Be 1
        ([uri]$personalResult.Results[0].Link).LocalPath | Should -BeLike "$($personal.VaultRoot)*"
        $work = Select-WorkWiki (Join-Path $profile 'work')
        New-SearchFixtureNote (Join-Path $work.VaultRoot 'inbox') 1 'Shared phrase, work content.'
        $binding = New-WorkArguments $work
        $result = & $wiki -Action Search @binding -Scope Work -Query $query
        $result.PlainReason | Should -BeExactly node-unavailable
        $result.MatchCount | Should -Be 1
        ([uri]$result.Results[0].Link).LocalPath | Should -BeLike "$($work.VaultRoot)*"
        $prepared = & $wiki -Action PrepareDeeperSearch @binding -Scope Work -Query $query
        $prepared.ModelInput | Should -Not -Match 'personal content'
        $candidate = ($prepared.ModelInput | ConvertFrom-Json).candidates[0]
        $candidate.summary | Should -BeExactly 'Shared phrase, work content.'
        $resolve = @{ Query = $query; ExpectedInputId = $prepared.InputId; MatchIds = @($candidate.id) }
        $resolved = & $wiki -Action ResolveDeeperSearch @binding @resolve -Scope Work
        $resolved.Results[0].Link | Should -BeExactly $result.Results[0].Link
        (& $wiki -Action ResolveDeeperSearch @resolve).Results[0].Link | Should -BeExactly $result.Results[0].Link
        $binding.ExpectedVaultId = $personal.VaultId
        { & $wiki -Action Search @binding -Scope Work -Query $query } | Should -Throw '*vault changed*'
        $binding.ExpectedVaultId = $work.VaultId
        Select-WorkWiki (Join-Path $profile 'other work') | Out-Null
        { & $wiki -Action ResolveDeeperSearch @binding @resolve -Scope Work } | Should -Throw '*vault changed*'
    }

    It 'test:PersonalWiki.SearchModes caps candidate counts and reports incomplete coverage for additional topics and notes' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        foreach ($number in 1..21) {
            $folder = Join-Path $root 'topics' "topic-budget-$number-00000000"
            [void][IO.Directory]::CreateDirectory($folder)
            Set-Content -LiteralPath (Join-Path $folder 'index.md') -Encoding utf8 -Value @(
                "# Inventory $number", '', 'An inventory entry.', '', 'Aliases: catalog', '', '## References'
            )
        }
        foreach ($number in 1..13) {
            New-SearchFixtureNote (Join-Path $root 'inbox') $number "A short source summary $number."
        }

        $prepared = & $wiki -Action PrepareDeeperSearch -Query 'inventory'
        $candidates = ($prepared.ModelInput | ConvertFrom-Json).candidates
        @($candidates | Where-Object kind -EQ topic).Count | Should -Be 20
        @($candidates | Where-Object kind -EQ note).Count | Should -Be 12
        $prepared.Coverage.TopicsChecked | Should -Be 20
        $prepared.Coverage.TopicsAvailable | Should -Be 21
        $prepared.Coverage.NotesChecked | Should -Be 12
        $prepared.Coverage.NotesAvailable | Should -Be 13
        $prepared.Coverage.Complete | Should -BeFalse
    }

    It 'test:PersonalWiki.SearchModes caps the complete UTF-8 packet even below the candidate count limits' {
        $root = Join-Path $profile 'vault'
        Select-Wiki $root | Out-Null
        $summary = [string][char]0x754C * 1000
        foreach ($number in 1..3) { New-SearchFixtureNote (Join-Path $root 'inbox') $number $summary }
        $prepared = & $wiki -Action PrepareDeeperSearch -Query 'snow'
        $packet = $prepared.ModelInput | ConvertFrom-Json
        $packet.candidates.Count | Should -Be 2
        $packet.candidates[0].summary | Should -BeExactly $summary
        [Text.Encoding]::UTF8.GetByteCount($prepared.ModelInput) | Should -BeLessOrEqual 6144
        $prepared.Coverage.NotesChecked | Should -Be 2
        $prepared.Coverage.NotesAvailable | Should -Be 3
        $prepared.Coverage.Complete | Should -BeFalse
    }

    It 'test:PersonalWiki.TeamsIntake offers choices only for unsupported sources in the approved work scope' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        (& $wiki -Action PrepareTeamsIntake @approval).Sources.Count | Should -Be 2
        { & $wiki -Action PrepareTeamsIntake -Scope Work } | Should -Throw '*explicit approved processing and retention*'
        $coverage = & $wiki -Action PrepareTeamsIntake -Scope Work @approval -DeniedTeamsSource saved
        $coverage.Sources.Count | Should -Be 2
        $saved = $coverage.Sources | Where-Object Source -EQ saved
        $saved.Status | Should -BeExactly denied
        $saved.Choices.Count | Should -Be 0
        $reminders = $coverage.Sources | Where-Object Source -EQ reminders
        $reminders.Status | Should -BeExactly unsupported
        ($reminders.Choices -join ',') | Should -BeExactly 'exact-links,retry-later,cancel'
        (& $wiki -Action PrepareTeamsLinks -Scope Work @approval -TeamsSource saved -DeniedTeamsSource saved `
            -ExpectedAccountId $teamsFixture.accountId -MessageLinks $teamsFixture.chat.link).Status | Should -BeExactly denied
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -File -Force).Name -join ',' | Should -BeExactly '.wiki'
    }

    It 'test:PersonalWiki.TeamsIntake preserves verified messages while distinguishing denied, unavailable and confirmed empty reads' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $request = @{
            Scope = 'Work'; TeamsSource = 'reminders'; DeniedTeamsSource = @('saved'); ExpectedAccountId = $teamsFixture.accountId
            MessageLinks = @($teamsFixture.chat.link, $teamsFixture.channel.link, $teamsFixture.otherChatLink)
        }
        $batch = & $wiki -Action PrepareTeamsLinks @approval @request
        $outcomes = @(
            @{ targetId = $batch.Targets[0].Id; status = 'available' } + $teamsFixture.chat.message
            @{ targetId = $batch.Targets[1].Id; status = 'denied' }
        )
        $report = @{ accountId = $teamsFixture.accountId; results = $outcomes }
        $result = & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $batch.InputId `
            -ObservationJson (ConvertTo-Json -InputObject $report -Depth 6 -Compress)
        $result.Status | Should -BeExactly partial
        $result.Source | Should -BeExactly reminders
        ($result.Outcomes.Status -join ',') | Should -BeExactly 'available,denied,unavailable'
        $result.Outcomes[0].Message.SourceUrl | Should -BeExactly $teamsFixture.chat.message.webUrl
        $result.Outcomes[1].Message | Should -BeNullOrEmpty
        $result.Outcomes[2].Message | Should -BeNullOrEmpty

        $request.MessageLinks = @($teamsFixture.chat.link)
        $single = & $wiki -Action PrepareTeamsLinks @approval @request
        foreach ($status in 'empty', 'unsupported', 'denied') {
            $report.results = @(@{ targetId = $single.Targets[0].Id; status = $status })
            $result = & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $single.InputId `
                -ObservationJson (ConvertTo-Json -InputObject $report -Depth 6 -Compress)
            $result.Status | Should -BeExactly $status
            $result.Outcomes[0].Message | Should -BeNullOrEmpty
        }
        $report.results = @()
        (& $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $single.InputId `
            -ObservationJson (ConvertTo-Json -InputObject $report -Depth 6 -Compress)).Status | Should -BeExactly unavailable
    }

    It 'test:PersonalWiki.TeamsLinkFallback prepares only operator-selected exact reads and keeps the returned links and distinct identities' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $coverage = & $wiki -Action PrepareTeamsIntake @approval -Scope Work
        $source = $coverage.Sources | Where-Object Source -EQ saved
        $source.Choices | Should -Contain 'exact-links'
        { & $wiki -Action PrepareTeamsLinks @approval -Scope Work -TeamsSource saved -ExpectedAccountId $teamsFixture.accountId } |
            Should -Throw '*explicitly selected Teams message link*'

        # Simulate the operator selecting exact links and the host reading only prepared paths.
        $request = @{
            Scope = 'Work'; TeamsSource = $source.Source; ExpectedAccountId = $teamsFixture.accountId
            MessageLinks = @($teamsFixture.chat.link, $teamsFixture.channel.link, $teamsFixture.chat.message.webUrl)
        }
        $batch = & $wiki -Action PrepareTeamsLinks @approval @request
        ($batch.Targets.Path -join ',') | Should -BeExactly ($teamsFixture.chat.path, $teamsFixture.channel.path -join ',')
        $available = @{ $teamsFixture.chat.path = $teamsFixture.chat.message; $teamsFixture.channel.path = $teamsFixture.channel.message }
        $report = @{
            accountId = $teamsFixture.accountId
            results = @(foreach ($target in $batch.Targets) {
                @{ targetId = $target.Id; status = 'available' } + $available[$target.Path]
            })
        }
        $json = ConvertTo-Json -InputObject $report -Depth 6 -Compress
        $result = & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $batch.InputId -ObservationJson $json
        $result.Status | Should -BeExactly complete
        $result.Mode | Should -BeExactly 'exact-links'
        $messages = $result.Outcomes.Message
        $messages.Count | Should -Be 2
        $messages[0].MessageId | Should -BeExactly $messages[1].MessageId
        $messages[0].Id | Should -Not -BeExactly $messages[1].Id
        $messages[0].SourceUrl | Should -BeExactly $teamsFixture.chat.message.webUrl
        $messages[1].SourceUrl | Should -BeExactly $teamsFixture.channel.message.webUrl
        foreach ($message in $messages) {
            $message.AccountId | Should -BeExactly $teamsFixture.accountId
            $message.SavedMembership | Should -BeExactly unknown
            $message.ReminderAt | Should -BeNullOrEmpty
        }
        $request.TeamsSource = 'reminders'
        { & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $batch.InputId -ObservationJson $json } |
            Should -Throw '*selected Teams links changed*'
        $reminderBatch = & $wiki -Action PrepareTeamsLinks @approval @request
        $sameMessages = & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $reminderBatch.InputId -ObservationJson $json
        ($sameMessages.Outcomes.Message.Id -join ',') | Should -BeExactly ($messages.Id -join ',')
        Select-WorkWiki (Join-Path $profile 'other work') | Out-Null
        { & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $reminderBatch.InputId -ObservationJson $json } |
            Should -Throw '*not the approved destination*'
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -File -Force).Name -join ',' | Should -BeExactly '.wiki'
    }

    It 'test:PersonalWiki.TeamsLinkFallback rejects unsupported links and does not admit unverifiable message evidence' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $request = @{ Scope = 'Work'; TeamsSource = 'saved'; ExpectedAccountId = $teamsFixture.accountId }
        foreach ($link in @('https://teams.microsoft.com/l/chat/0/0', $teamsFixture.channel.link.Split('?')[0],
                "$($teamsFixture.channel.link)&parentMessageId=1730000000000",
                ($teamsFixture.chat.link -replace 'teams\.microsoft\.com', 'example.org'))) {
            { & $wiki -Action PrepareTeamsLinks @approval @request -MessageLinks $link } |
                Should -Throw '*not a supported exact Teams*'
        }
        $request.MessageLinks = @($teamsFixture.chat.link)
        $batch = & $wiki -Action PrepareTeamsLinks @approval @request
        $observation = @{ targetId = $batch.Targets[0].Id; status = 'available' } + $teamsFixture.chat.message
        $report = @{ accountId = 'other-account'; results = @($observation) }
        { & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $batch.InputId `
                -ObservationJson (ConvertTo-Json -InputObject $report -Depth 6 -Compress) } |
            Should -Throw '*approved authenticated account*'
        $report.accountId = $teamsFixture.accountId
        foreach ($patch in @(@{ webUrl = $null }, @{ webUrl = $teamsFixture.otherChatLink },
                @{ chatId = '19:other-fixture-chat@thread.v2' }, @{ id = '1730000000000' }, @{ replyToId = '1730000000000' })) {
            $resultEntry = $observation.Clone()
            foreach ($key in $patch.Keys) { $resultEntry[$key] = $patch[$key] }
            $report.results = @($resultEntry)
            $result = & $wiki -Action ReceiveTeamsLinks @approval @request -ExpectedInputId $batch.InputId `
                -ObservationJson (ConvertTo-Json -InputObject $report -Depth 6 -Compress)
            $result.Status | Should -BeExactly unverified
            $result.Outcomes[0].Message | Should -BeNullOrEmpty
        }
    }

    It 'test:PersonalWiki.TeamsLinkFallback binds explicit tenants and rejects conflicting returned tenant IDs without losing other targets' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $chat = $teamsFixture.chat.link
        $channel = "$($teamsFixture.channel.link)&tenantId=$($teamsFixture.channelTenantId)"
        $request = (New-WorkArguments $work) + @{
            Scope = 'Work'; TeamsSource = 'saved'; ExpectedAccountId = $teamsFixture.accountId; MessageLinks = @($chat, $channel)
        }
        $batch = & $wiki -Action PrepareTeamsLinks @request
        $equivalent = $request.Clone()
        $equivalent.MessageLinks = @($chat, $channel.Replace($teamsFixture.channelTenantId, $teamsFixture.channelTenantId.ToUpperInvariant()))
        (& $wiki -Action PrepareTeamsLinks @equivalent).InputId | Should -BeExactly $batch.InputId
        $withoutTenant = $request.Clone()
        $withoutTenant.MessageLinks = @($chat, $teamsFixture.channel.link)
        (& $wiki -Action PrepareTeamsLinks @withoutTenant).InputId | Should -Not -BeExactly $batch.InputId
        $other = $request.Clone()
        $other.MessageLinks = @($chat, $channel.Replace($teamsFixture.channelTenantId, $teamsFixture.otherTenantId))
        $otherBatch = & $wiki -Action PrepareTeamsLinks @other
        $otherBatch.Targets[1].Path | Should -BeExactly $batch.Targets[1].Path
        $otherBatch.InputId | Should -Not -BeExactly $batch.InputId
        $otherBatch.Targets[1].Id | Should -Not -BeExactly $batch.Targets[1].Id
        $report = @{
            accountId = $teamsFixture.accountId
            results = @(
                @{ targetId = $batch.Targets[0].Id; status = 'available' } + $teamsFixture.chat.message
                @{ targetId = $batch.Targets[1].Id; status = 'available' } + $teamsFixture.channel.message
            )
        }
        $json = $report | ConvertTo-Json -Depth 6 -Compress
        { & $wiki -Action ReceiveTeamsLinks @other -ExpectedInputId $batch.InputId -ObservationJson $json } |
            Should -Throw '*selected Teams links changed*'
        (& $wiki -Action ReceiveTeamsLinks @request -ExpectedInputId $batch.InputId -ObservationJson $json).Status |
            Should -BeExactly complete
        $returnedLink = $report.results[1].webUrl
        $report.results[1].webUrl = $returnedLink.Replace("&tenantId=$($teamsFixture.channelTenantId)", '')
        (& $wiki -Action ReceiveTeamsLinks @request -ExpectedInputId $batch.InputId `
            -ObservationJson ($report | ConvertTo-Json -Depth 6 -Compress)).Status | Should -BeExactly complete
        $report.results[1].webUrl = $returnedLink.Replace($teamsFixture.channelTenantId, $teamsFixture.otherTenantId)
        $json = $report | ConvertTo-Json -Depth 6 -Compress
        $partial = & $wiki -Action ReceiveTeamsLinks @request -ExpectedInputId $batch.InputId -ObservationJson $json
        $partial.Status | Should -BeExactly partial
        ($partial.Outcomes.Status -join ',') | Should -BeExactly 'available,unverified'
        $partial.Outcomes[1].Message | Should -BeNullOrEmpty
        $import = & $wiki -Action WriteTeamsTasks @request -ExpectedInputId $batch.InputId -ObservationJson $json
        $import.Tasks.Count | Should -Be 1
        $import.Tasks[0].Id | Should -BeExactly $partial.Outcomes[0].Message.Id
    }

    It 'test:PersonalWiki.TeamsLinkFallback withholds conflicting tenant selections while admitting other exact paths' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $chat = $teamsFixture.chat.link
        $channel = $teamsFixture.channel.link
        $tenantA = "$channel&tenantId=$($teamsFixture.channelTenantId)"
        $tenantB = "$channel&tenantId=$($teamsFixture.otherTenantId)"
        $request = (New-WorkArguments $work) + @{
            Scope = 'Work'; TeamsSource = 'saved'; ExpectedAccountId = $teamsFixture.accountId
            MessageLinks = @($chat, $tenantA, $tenantA, $channel, $tenantB)
        }
        $batch = & $wiki -Action PrepareTeamsLinks @request
        $batch.Status | Should -BeExactly ready
        $batch.Targets.Count | Should -Be 1
        $batch.Targets[0].Path | Should -BeExactly $teamsFixture.chat.path
        $batch.Unresolved.Count | Should -Be 3
        @($batch.Unresolved | Where-Object Status -CEQ unverified).Count | Should -Be 3
        @($batch.Unresolved | Where-Object Reason -CEQ 'conflicting-tenant-ids').Count | Should -Be 3
        @($batch.Unresolved | Where-Object Path -CEQ $teamsFixture.channel.path).Count | Should -Be 3

        $withoutConflict = $request.Clone()
        $withoutConflict.MessageLinks = @($chat, $tenantA, $channel)
        (& $wiki -Action PrepareTeamsLinks @withoutConflict).InputId | Should -Not -BeExactly $batch.InputId
        $deduped = $request.Clone()
        $deduped.MessageLinks = @($chat, $tenantA, $channel, $tenantB)
        (& $wiki -Action PrepareTeamsLinks @deduped).InputId | Should -BeExactly $batch.InputId

        $report = @{
            accountId = $teamsFixture.accountId
            results = @(@{ targetId = $batch.Targets[0].Id; status = 'available' } + $teamsFixture.chat.message)
        }
        $json = $report | ConvertTo-Json -Depth 6 -Compress
        $receipt = & $wiki -Action ReceiveTeamsLinks @request -ExpectedInputId $batch.InputId -ObservationJson $json
        $receipt.Status | Should -BeExactly partial
        ($receipt.Outcomes.Status -join ',') | Should -BeExactly 'available,unverified,unverified,unverified'
        @($receipt.Outcomes | Where-Object Message).Count | Should -Be 1
        { & $wiki -Action WriteTeamsTasks @request -ExpectedInputId $batch.InputId -ObservationJson $json -DueDate '2026-12-30' } |
            Should -Throw '*one exact selected Teams message*'
        $import = & $wiki -Action WriteTeamsTasks @request -ExpectedInputId $batch.InputId -ObservationJson $json
        $import.Tasks.Count | Should -Be 1
        $import.Tasks[0].Id | Should -BeExactly $receipt.Outcomes[0].Message.Id
        $forged = @{ targetId = $batch.Unresolved[0].TargetId; status = 'available' } + $teamsFixture.channel.message
        $forged.webUrl = $channel
        $report.results += $forged
        $badJson = $report | ConvertTo-Json -Depth 6 -Compress
        { & $wiki -Action WriteTeamsTasks @request -ExpectedInputId $batch.InputId -ObservationJson $badJson } |
            Should -Throw '*one outcome per exact selected target*'
        @(Get-ChildItem -LiteralPath (Join-Path $work.VaultRoot 'tasks') -Filter 'teams-*.md').Count | Should -Be 1

        $blocked = $request.Clone()
        $blocked.MessageLinks = @($tenantA, $tenantB)
        $blockedBatch = & $wiki -Action PrepareTeamsLinks @blocked
        $blockedBatch.Status | Should -BeExactly unverified
        $blockedBatch.Targets.Count | Should -Be 0
        $empty = @{ accountId = $teamsFixture.accountId; results = @() } | ConvertTo-Json -Compress
        $noTasks = & $wiki -Action WriteTeamsTasks @blocked -ExpectedInputId $blockedBatch.InputId -ObservationJson $empty
        $noTasks.Status | Should -BeExactly unverified
        $noTasks.Outcomes.Count | Should -Be 2
        $noTasks.Tasks.Count | Should -Be 0
    }

    It 'test:PersonalWiki.TeamsTasks files only verified links, deduplicates across sources, and preserves edits on repeat and removal' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $request = New-TeamsTaskFixtureRequest $work saved @('chat', 'channel')
        $report = $request.ObservationJson | ConvertFrom-Json -AsHashtable
        $report.results[0]['reminderAt'] = '2025-11-07T16:00:00Z'
        $report.results[1] = @{ targetId = $report.results[1].targetId; status = 'denied' }
        $request.ObservationJson = $report | ConvertTo-Json -Depth 6 -Compress
        { & $wiki -Action WriteTeamsTasks @request -DueDate '2025-11-07' } | Should -Throw '*one exact selected Teams message*'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        $import = & $wiki -Action WriteTeamsTasks @request
        $import.Status | Should -BeExactly partial
        $import.Tasks.Count | Should -Be 1
        $task = $import.Tasks[0]
        $task.Status | Should -BeExactly created
        $original = Get-Content -LiteralPath $task.Path -Raw
        $original | Should -Match ([regex]::Escape("[Source](<$($teamsFixture.chat.message.webUrl)>)"))
        $original | Should -Not -Match 'Due:|Reminder timestamp'
        $approval = New-WorkArguments $work
        (& $wiki -Action ListTasks @approval -Scope Work -AsOf '2025-11-07').Undated[0].Path |
            Should -BeExactly $task.Path

        $edited = $original.Replace('- [ ] Review Teams message', '- [x] Reviewed with team (Due: 2025-11-06)')
        Set-Content -LiteralPath $task.Path -Value $edited -NoNewline
        $retry = New-TeamsTaskFixtureRequest $work reminders @('chat')
        $existing = & $wiki -Action WriteTeamsTasks @retry -DueDate '2025-11-08'
        $existing.Tasks[0].Status | Should -BeExactly existing
        $existing.Tasks[0].Path | Should -BeExactly $task.Path
        $absence = $retry.ObservationJson | ConvertFrom-Json -AsHashtable
        $absence.results[0] = @{ targetId = $absence.results[0].targetId; status = 'empty' }
        $retry.ObservationJson = $absence | ConvertTo-Json -Depth 6 -Compress
        $removed = & $wiki -Action WriteTeamsTasks @retry
        $removed.Status | Should -BeExactly empty
        $removed.Tasks.Count | Should -Be 0
        Get-Content -LiteralPath $task.Path -Raw | Should -BeExactly $edited
        $view = & $wiki -Action ListTasks @approval -Scope Work -AsOf '2025-11-07'
        ($view.Overdue + $view.Today + $view.LaterThisWeek + $view.Undated).Count | Should -Be 0
        @(Get-ChildItem -LiteralPath (Split-Path -Parent $task.Path) -Filter '*.md').Count | Should -Be 1
        Select-WorkWiki (Join-Path $profile 'other work') | Out-Null
        { & $wiki -Action WriteTeamsTasks @request } | Should -Throw '*not the approved destination*'
    }

    It 'test:PersonalWiki.TeamsTasks projects a supported reminder and an explicit date through tasks, brief and Overview' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $request = New-TeamsTaskFixtureRequest $work reminders @('chat')
        $verified = (& $wiki -Action ReceiveTeamsLinks @request).Outcomes[0].Message
        # Inject a synthetic supported reminder after the exact message identity has been verified.
        $timestamp = '2025-11-08T01:00:00.1234567+00:00'
        $verified.ReminderAt = $timestamp
        $reminder = & {
            . $wiki -Action ShowConfig @approval -Scope Work | Out-Null
            . (Join-Path (Split-Path -Parent $wiki) 'TeamsIntake.ps1')
            { Write-TeamsReviewTask (Get-ApprovedWorkVault) $verified '' 'America/Los_Angeles' } |
                Should -Throw '*verified native-reminder evidence*'
            $verified.Source = 'native-reminder'
            Write-TeamsReviewTask (Get-ApprovedWorkVault) $verified '' 'America/Los_Angeles'
        }
        $reminder.Status | Should -BeExactly created
        (Get-Content -LiteralPath $reminder.Path -Raw) | Should -Match ([regex]::Escape("Reminder timestamp: $timestamp"))
        $link = New-TeamsTaskFixtureRequest $work saved @('channel')
        { & $wiki -Action WriteTeamsTasks @link -DueDate '2025-02-30' } | Should -Throw '*chosen Teams task due date*'
        $explicit = (& $wiki -Action WriteTeamsTasks @link -DueDate '2025-11-06').Tasks[0]
        $explicit.Status | Should -BeExactly created
        $explicit.Path | Should -Not -BeExactly $reminder.Path
        $view = & $wiki -Action ListTasks @approval -Scope Work -AsOf '2025-11-07'
        $view.Today[0].DueDate | Should -BeExactly '2025-11-07'
        $view.Today[0].Path | Should -BeExactly $reminder.Path
        $view.Overdue[0].Path | Should -BeExactly $explicit.Path
        $brief = & $wiki -Action WriteMorningBrief @approval -Scope Work -AsOf '2025-11-07T16:00:00Z'
        (& $wiki -Action ShowMorningBrief @approval -Scope Work -AsOf '2025-11-07').Path | Should -BeExactly $brief.Path
        $briefText = Get-Content -LiteralPath $brief.Path -Raw
        foreach ($file in $reminder, $explicit) {
            $briefText | Should -Match ([regex]::Escape("[Task list](<../tasks/$(Split-Path -Leaf $file.Path)>)"))
        }
        $selection = & $wiki -Action ShowConfig -Scope Work
        $overviewRequest = @{ view = 'tasks'; workVaultKey = $selection.VaultKey } | ConvertTo-Json -Compress
        $output = $overviewRequest | & (Get-Process -Id $PID).Path -NoProfile -File $wiki -Action WikiOverview `
            -TimeZone 'America/Los_Angeles' -AsOf '2025-11-07'
        $LASTEXITCODE | Should -Be 0
        $overview = $output | ConvertFrom-Json
        $overview.Scope | Should -BeExactly Wiki
        $overview.Data.Today[0].Text | Should -BeExactly 'Review Teams message'
        $overview.Data.Today[0].DueDate | Should -BeExactly '2025-11-07'
        $overview.Data.Overdue[0].DueDate | Should -BeExactly '2025-11-06'
        $overview.Data.Brief.Status | Should -BeExactly found
    }

    It 'test:PersonalWiki.TeamsSyncFallback reports only separately approved sources without questions, work reads or checkpoint changes' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $job = New-SyncArguments $work '2025-11-07T16:00:00Z'
        $empty = { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @() } }
        $never = { throw 'Unexpected meeting read.' }
        (Invoke-FixtureSync $job $empty $never $never).Status | Should -BeExactly complete
        $checkpoint = Join-Path $work.VaultRoot 'meeting-sync.json'
        $before = Get-Content -LiteralPath $checkpoint -Raw
        $files = @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -File -Force).FullName -join "`n"

        { & $wiki -Action ReportScheduledTeamsCoverage @job -Scope Work } | Should -Throw '*separately approved sources*'
        $savedOnly = & $wiki -Action ReportScheduledTeamsCoverage @job -Scope Work -ApprovedTeamsSources saved
        $savedOnly.Sources.Count | Should -Be 1
        $savedOnly.Sources[0].Source | Should -BeExactly saved
        $savedOnly.Sources[0].Status | Should -BeExactly unsupported
        $both = & $wiki -Action ReportScheduledTeamsCoverage @job -Scope Work -ApprovedTeamsSources saved,reminders -DeniedTeamsSource reminders
        $both.Status | Should -BeExactly blocked
        $both.CheckpointAdvanced | Should -BeFalse
        ($both.Sources.Status -join ',') | Should -BeExactly 'unsupported,denied'
        ($both | ConvertTo-Json -Depth 4) | Should -Not -Match 'Choices|exact-links|AwaitingInput'
        Get-Content -LiteralPath $checkpoint -Raw | Should -BeExactly $before
        (@(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -File -Force).FullName -join "`n") | Should -BeExactly $files
        $interactive = & $wiki -Action PrepareTeamsIntake @job -Scope Work -DeniedTeamsSource reminders
        $interactive.Sources[0].Choices | Should -Contain 'exact-links'
        $interactive.Sources[1].Choices.Count | Should -Be 0
    }

    It 'test:PersonalWiki.WorkIntake uses the same wiki but still requires provider processing and retention approval' {
        (& $wiki -Action ShowConfig -Scope Work).ProposedRoot | Should -BeExactly (Join-Path $profile 'PersonalWiki')
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $work = Join-Path $profile 'work'
        $fake = [pscustomobject]@{ VaultRoot = $work; VaultId = $personal.VaultId }
        $approval = New-WorkArguments $fake
        $reads = @{ Count = 0 }
        $provider = { $reads.Count++; '{"status":"denied"}' }
        { Read-FixtureCalendar $approval $provider } | Should -Throw '*not the approved destination*'
        { Select-WorkWiki (Join-Path $personal.VaultRoot 'work') } | Should -Throw '*overlaps*'
        $checkout = Join-Path $profile 'checkout'
        [void][IO.Directory]::CreateDirectory((Join-Path $checkout '.git'))
        (Select-WorkWiki (Join-Path $checkout 'work')).Status | Should -BeExactly configured
        Test-Path -LiteralPath $work | Should -BeFalse
        $reads.Count | Should -Be 0

        $approved = New-WorkArguments (Select-WorkWiki $work)
        $window = & $wiki -Action PrepareWorkIntake @approved
        $unapproved = $approved.Clone()
        $unapproved.WorkScopeApproved = $false
        { Read-FixtureCalendar $unapproved $provider } | Should -Throw '*explicit approved processing and retention*'
        { & $wiki -Action ReceiveWorkIntake @unapproved -ExpectedWindowId $window.WindowId -CalendarJson '{}' -ObservationJson '[]' } |
            Should -Throw '*explicit approved processing and retention*'
        $newWork = Select-WorkWiki (Join-Path $profile 'other work')
        { Read-FixtureCalendar $approved $provider } | Should -Throw '*not the approved destination*'
        $reads.Count | Should -Be 0
        foreach ($root in @($personal.VaultRoot, $work, $newWork.VaultRoot)) {
            Test-Path -LiteralPath (Join-Path $root 'meeting-review.json') | Should -BeFalse
        }
        (& $wiki -Action ShowConfig).VaultRoot | Should -BeExactly $newWork.VaultRoot
    }

    It 'test:PersonalWiki.WorkIntake screens the named-zone window and keeps distinct recurring occurrences' {
        $selection = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $selection
        $window = & $wiki -Action PrepareWorkIntake @approval
        $window.From | Should -BeLike '2025-11-01T00:00:00*-07:00'
        $window.Until | Should -BeLike '2025-11-04T00:00:00*-08:00'
        $ambiguous = $approval.Clone()
        $ambiguous.From = '2025-11-02T01:30'
        { & $wiki -Action PrepareWorkIntake @ambiguous } | Should -Throw '*ambiguous time*'

        $calendarJson = $workFixture.calendar | ConvertTo-Json -Depth 8 -Compress
        $screen = & $wiki -Action ScreenWorkCalendar @approval -ExpectedWindowId $window.WindowId -CalendarJson $calendarJson
        $screen.Status | Should -BeExactly complete
        $screen.Excluded | Should -Be 3
        $screen.Occurrences.EventId | Should -Not -Contain 'calendar-outside'
        $screen.Occurrences.EventId | Should -Not -Contain 'calendar-cancelled'
        $screen.Occurrences.EventId | Should -Not -Contain 'calendar-non-teams'
        $recurring = @($screen.Occurrences | Where-Object SeriesMasterId -EQ 'calendar-series')
        ($recurring.EventId -join ',') | Should -BeExactly 'calendar-series-a,calendar-series-b'
        $recurring[0].JoinUrl | Should -BeExactly $recurring[1].JoinUrl
        Test-Path -LiteralPath (Join-Path $selection.VaultRoot 'meeting-review.json') | Should -BeFalse
    }

    It 'test:PersonalWiki.WorkIntake persists pending and explicit selections without treating an invite or denial as evidence' {
        $selection = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $selection
        $window = & $wiki -Action PrepareWorkIntake @approval
        $argsForReceipt = @{
            ExpectedWindowId = $window.WindowId
            CalendarJson = ConvertTo-Json -InputObject $workFixture.calendar -Depth 8 -Compress
            ObservationJson = ConvertTo-Json -InputObject $workFixture.observations -Depth 8 -Compress
        }
        $batch = & $wiki -Action ReceiveWorkIntake @approval @argsForReceipt
        $confirmed = $batch.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        $confirmed.State | Should -BeExactly eligible
        $confirmed.Attendance | Should -BeExactly confirmed
        $confirmed.Artifact.Id | Should -BeExactly 'transcript-field'
        $invited = $batch.Candidates | Where-Object EventId -EQ 'calendar-series-a'
        $denied = $batch.Candidates | Where-Object EventId -EQ 'calendar-series-b'
        $denied.Attendance | Should -BeExactly unknown
        $invited.Id | Should -Not -Be $denied.Id
        $invited.State | Should -BeExactly review
        $invited.Attendance | Should -BeExactly unknown
        foreach ($state in @('denied', 'missing', 'incomplete', 'unavailable')) {
            $blocked = $batch.Candidates | Where-Object ArtifactStatus -EQ $state
            $blocked.State | Should -BeExactly blocked
        }
        $queuePath = Join-Path $selection.VaultRoot 'meeting-review.json'
        $pending = Get-Content -LiteralPath $queuePath -Raw
        ($pending | ConvertFrom-Json -AsHashtable)[$invited.Id].disposition | Should -BeExactly pending
        $pending | Should -Not -Match 'FIXTURE-BODY-MUST-NOT-BE-PERSISTED|transcript-field|https://'
        { & $wiki -Action ReceiveWorkIntake @approval @argsForReceipt -SelectIds $denied.Id -ExpectedReviewId $batch.ReviewId } |
            Should -Throw '*not selectable*'
        Get-Content -LiteralPath $queuePath -Raw | Should -BeExactly $pending

        $incomplete = $batch.Candidates | Where-Object EventId -EQ 'calendar-incomplete'
        $selected = & $wiki -Action ReceiveWorkIntake @approval @argsForReceipt `
            -SelectIds $invited.Id,$incomplete.Id -ExpectedReviewId $batch.ReviewId
        $accepted = $selected.Candidates | Where-Object Id -EQ $invited.Id
        $accepted.State | Should -BeExactly eligible
        $accepted.Disposition | Should -BeExactly selected
        $accepted.Attendance | Should -BeExactly unknown
        $stillBlocked = $selected.Candidates | Where-Object Id -EQ $incomplete.Id
        $stillBlocked.Disposition | Should -BeExactly selected
        $stillBlocked.State | Should -BeExactly blocked
        $reviewed = Get-Content -LiteralPath $queuePath -Raw
        ($reviewed | ConvertFrom-Json -AsHashtable)[$invited.Id].disposition | Should -BeExactly selected
        $repeated = & $wiki -Action ReceiveWorkIntake @approval @argsForReceipt
        ($repeated.Candidates | Where-Object Id -EQ $invited.Id).Disposition | Should -BeExactly selected
        Get-Content -LiteralPath $queuePath -Raw | Should -BeExactly $reviewed
        { & $wiki -Action ReceiveWorkIntake @approval @argsForReceipt -SelectIds $invited.Id -ExpectedReviewId $batch.ReviewId } |
            Should -Throw '*review changed*'
    }

    It 'test:PersonalWiki.WorkIntake distinguishes blocked calendar reads from incomplete coverage and refuses unscreened artifacts' {
        $selection = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $selection
        $window = & $wiki -Action PrepareWorkIntake @approval
        foreach ($status in @('denied', 'missing', 'unavailable', 'incomplete')) {
            $report = @{ status = $status; accountId = 'fixture-user'; occurrences = @() } | ConvertTo-Json -Compress
            $result = & $wiki -Action ReceiveWorkIntake @approval -ExpectedWindowId $window.WindowId `
                -CalendarJson $report -ObservationJson '[]'
            $result.Status | Should -BeExactly $status
        }
        $noIdentity = '{"status":"complete","occurrences":[]}'
        (& $wiki -Action ScreenWorkCalendar @approval -ExpectedWindowId $window.WindowId -CalendarJson $noIdentity).Status |
            Should -BeExactly identity-unavailable
        $calendarJson = ConvertTo-Json -InputObject $workFixture.calendar -Depth 8 -Compress
        $outside = '[{"eventId":"calendar-outside","status":"missing"}]'
        { & $wiki -Action ReceiveWorkIntake @approval -ExpectedWindowId $window.WindowId `
                -CalendarJson $calendarJson -ObservationJson $outside } | Should -Throw '*unique screened occurrences*'
        Test-Path -LiteralPath (Join-Path $selection.VaultRoot 'meeting-review.json') | Should -BeFalse
    }

    It 'test:PersonalWiki.MeetingRecords files one linked summary, supported editable tasks, and separate ideas without overwriting on repeat' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $personalTopic = & $wiki -Action NewTopic -Title 'Private reference'
        $personalBefore = Get-Content -LiteralPath $personalTopic.Path -Raw
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title $meetingFixture.topic
        $secondTopic = & $wiki -Action NewTopic -Scope Work @approval -Title 'Different work topic'
        $arguments = New-MeetingArguments $work
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $confirmed = $batch.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        $recordJson = ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress

        $result = & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $recordJson
        $result.Status | Should -BeExactly filed
        $result.TaskCount | Should -Be 2
        $result.IdeaCount | Should -Be 1
        $result.ExcludedActions | Should -Be 2
        Split-Path -Parent $result.NotePath | Should -BeExactly (Split-Path -Parent $topic.Path)
        $note = Get-Content -LiteralPath $result.NotePath -Raw
        $tasks = Get-Content -LiteralPath $result.TasksPath -Raw
        $ideas = Get-Content -LiteralPath $result.IdeasPath -Raw
        $name = Split-Path -Leaf $result.NotePath
        $note | Should -Match ([regex]::Escape($meetingFixture.draft.summary))
        $note | Should -Match ([regex]::Escape("[Source](<$($meetingFixture.sourceUrl.Replace('&', '&amp;'))>)"))
        $note | Should -Match ([regex]::Escape("[Tasks](<../../tasks/$name>) | [Ideas](<../../ideas/$name>)"))
        Get-Content -LiteralPath $topic.Path -Raw | Should -Match ([regex]::Escape("](<$name>)"))
        $tasks | Should -Match '(?m)^- \[ \] Send the observation log \(Due: 2025-11-07\) \[Meeting\]'
        $tasks | Should -Match '(?m)^- \[ \] Verify sensor alignment \[Meeting\]'
        $tasks | Should -Match ([regex]::Escape("[Meeting](<../topics/$($topic.Id)/$name>)"))
        $tasks | Should -Not -Match '2099-12-31|camera rental|travel budget'
        $ideas | Should -Match '(?m)^- Try a reusable calibration checklist\. \[Meeting\]'
        ($note + $tasks + $ideas) | Should -Not -Match 'FIXTURE-(RAW-MEETING-BODY|BODY-MUST-NOT-BE-PERSISTED)'
        $edited = $tasks.Replace('- [ ] Send the observation log', '- [x] Send the observation log')
        Set-Content -LiteralPath $result.TasksPath -Value $edited -NoNewline
        $duplicate = & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $secondTopic.Id -RecordJson $recordJson
        $duplicate.Status | Should -BeExactly duplicate
        $duplicate.NotePath | Should -BeExactly $result.NotePath
        Get-Content -LiteralPath $result.TasksPath -Raw | Should -BeExactly $edited
        Get-Content -LiteralPath $result.NotePath -Raw | Should -BeExactly $note
        Get-Content -LiteralPath $result.IdeasPath -Raw | Should -BeExactly $ideas
        @(Get-ChildItem -LiteralPath $work.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 3
        Get-Content -LiteralPath $secondTopic.Path -Raw | Should -Not -Match ([regex]::Escape($name))
        Get-Content -LiteralPath $personalTopic.Path -Raw | Should -BeExactly $personalBefore
        @(Get-ChildItem -LiteralPath $personal.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 0
    }

    It 'test:PersonalWiki.MeetingRecords keeps ambiguous routing in review and clears it after an explicit work-topic choice' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $arguments = New-MeetingArguments $work
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $pending = $batch.Candidates | Where-Object EventId -EQ 'calendar-series-a'
        $confirmed = $batch.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        & $wiki -Action ReceiveWorkIntake @arguments -SelectIds $pending.Id -ExpectedReviewId $batch.ReviewId | Out-Null
        (& $wiki -Action WriteMeetingRecords @arguments -CandidateId $pending.Id).Status | Should -BeExactly needs-topic
        (& $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id).Status | Should -BeExactly needs-topic
        $queuePath = Join-Path $work.VaultRoot 'meeting-review.json'
        (Get-Content -LiteralPath $queuePath -Raw | ConvertFrom-Json -AsHashtable)[$pending.Id].needsTopic | Should -BeTrue
        @(Get-ChildItem -LiteralPath $work.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 0

        $review = & $wiki -Action ReceiveWorkIntake @arguments
        ($review.Candidates | Where-Object Id -EQ $confirmed.Id).NeedsTopic | Should -BeTrue
        $eligible = $review.Candidates | Where-Object Id -EQ $pending.Id
        $eligible.NeedsTopic | Should -BeTrue
        $eligible.Disposition | Should -BeExactly selected
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title 'Recurring review'
        $draft = @{
            eventId = $eligible.EventId; onlineMeetingId = $eligible.Artifact.MeetingId
            artifactId = $eligible.Artifact.Id; artifactKind = $eligible.Artifact.Kind
            summary = 'The first recurring review checked the instrument mount.'; actions = @(); ideas = @()
        } | ConvertTo-Json -Compress
        (& $wiki -Action WriteMeetingRecords @arguments -CandidateId $pending.Id -TopicId $topic.Id -RecordJson $draft).Status |
            Should -BeExactly filed
        $stored = (Get-Content -LiteralPath $queuePath -Raw | ConvertFrom-Json -AsHashtable)[$pending.Id]
        $stored.disposition | Should -BeExactly selected
        $stored.Contains('needsTopic') | Should -BeFalse
    }

    It 'test:PersonalWiki.MeetingRecords refuses pending attendance, mismatched artifacts, and an unavailable source before writing' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title $meetingFixture.topic
        $arguments = New-MeetingArguments $work
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $invited = $batch.Candidates | Where-Object EventId -EQ 'calendar-series-a'
        $confirmed = $batch.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        $recordJson = ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress
        $wrongArtifact = $recordJson.Replace('"transcript-field"', '"for-a-different-occurrence"')
        $ambiguousArtifact = $recordJson.Replace('"transcript-field"', '["transcript-field"]')
        $nearArtifact = $recordJson.Replace('"transcript-field"', '"transcript-field\u00ad"')
        $noSource = New-MeetingArguments $work -WithoutSource
        $unsafeSource = $arguments + @{}
        $unsafeSource.ObservationJson = $arguments.ObservationJson.Replace($meetingFixture.sourceUrl, 'https://example.org/download?sig=fixture-token')
        $queuePath = Join-Path $work.VaultRoot 'meeting-review.json'
        $before = Get-Content -LiteralPath $queuePath -Raw

        { & $wiki -Action WriteMeetingRecords @arguments -CandidateId $invited.Id -TopicId $topic.Id -RecordJson $recordJson } |
            Should -Throw '*only an eligible occurrence*'
        { & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $wrongArtifact } |
            Should -Throw '*does not match the eligible occurrence and available artifact*'
        { & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $ambiguousArtifact } |
            Should -Throw '*does not match the eligible occurrence and available artifact*'
        { & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $nearArtifact } |
            Should -Throw '*does not match the eligible occurrence and available artifact*'
        { & $wiki -Action WriteMeetingRecords @noSource -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $recordJson } |
            Should -Throw '*no exact, usable source link*'
        { & $wiki -Action WriteMeetingRecords @unsafeSource -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $recordJson } |
            Should -Throw '*user-facing HTTPS source link*'
        Get-Content -LiteralPath $queuePath -Raw | Should -BeExactly $before
        @(Get-ChildItem -LiteralPath $work.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 0

        $newWork = Select-WorkWiki (Join-Path $profile 'other-work')
        { & $wiki -Action WriteMeetingRecords @arguments -CandidateId $confirmed.Id -TopicId $topic.Id -RecordJson $recordJson } |
            Should -Throw '*not the approved destination*'
        Test-Path -LiteralPath (Join-Path $newWork.VaultRoot 'meeting-review.json') | Should -BeFalse
    }

    It 'test:PersonalWiki.MeetingRecords binds opted-in filing drafts and action evidence before any writes' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $approval = New-WorkArguments $work
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $candidate = $visit.Evidence.Candidates[0]
        $outcomes = @((New-FixtureRuleOutcome $candidate $rule $ruleFixture.matchReason))
        $draft = $meetingFixture.draft | ConvertTo-Json -Depth 10 | ConvertFrom-Json -AsHashtable
        $routes = @(@{ id = $candidate.Id; topicId = $topic.Id; draft = $draft })
        foreach ($field in 'eventId', 'onlineMeetingId', 'artifactId', 'artifactKind') {
            $value = $draft[$field]
            $draft[$field] = $value + [char]0x00AD
            { Complete-FixtureRuleVisit $job $visit $outcomes $routes } |
                Should -Throw '*does not match the eligible occurrence and available artifact*' -Because $field
            $draft[$field] = $value
        }
        foreach ($field in 'ownerEvidence', 'dateEvidence') {
            $value = $draft.actions[0][$field]
            $draft.actions[0][$field] = @($value)
            { Complete-FixtureRuleVisit $job $visit $outcomes $routes } |
                Should -Throw '*explicit ownership and date evidence statuses*' -Because $field
            $draft.actions[0][$field] = $value
        }
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') | Should -BeFalse
        @(Get-ChildItem -LiteralPath $work.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 0

        $nearOwner = @{ text = 'Near-owner action'; ownerId = $job.ExpectedAccountId + [char]0x00AD
            ownerEvidence = 'explicit'; dateEvidence = 'unknown' }
        $draft.actions += $nearOwner
        $result = Complete-FixtureRuleVisit $job $visit $outcomes $routes
        $result.Status | Should -BeExactly complete
        $result.RuleTasks[0].Status | Should -BeExactly created
        $result.Records[0].TaskCount | Should -Be 2
        $result.Records[0].ExcludedActions | Should -Be 3
        Get-Content -LiteralPath $result.Records[0].TasksPath -Raw | Should -Not -Match 'Near-owner action'
    }

    It 'test:PersonalWiki.ExplicitHierarchyMeetings files a manual hierarchy with linked records and makes no new topics on repeat' {
        $vault = Select-WorkWiki (Join-Path $profile 'work')
        $arguments = New-MeetingArguments $vault
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $eligible = $batch.Candidates | Where-Object EventId -CEQ 'calendar-confirmed'
        $request = $arguments + @{
            CandidateId = $eligible.Id
            RecordJson = ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress
        }
        $result = & $wiki -Action WriteMeetingRecords @request -TopicPath 'Atlas','Reviews','Fieldwork'
        $result.Status | Should -BeExactly filed
        $result.TaskCount | Should -Be 2
        $result.IdeaCount | Should -Be 1
        $topics = @(& $wiki -Action ListTopics)
        $topics.Count | Should -Be 3
        $root = $topics | Where-Object Title -CEQ 'Atlas'
        $root.ParentId | Should -BeNullOrEmpty
        $reviews = $topics | Where-Object ParentId -CEQ $root.Id
        $reviews.Title | Should -BeExactly Reviews
        $leaf = $topics | Where-Object ParentId -CEQ $reviews.Id
        $leaf.Title | Should -BeExactly Fieldwork
        $folder = Join-Path $vault.VaultRoot 'topics' $leaf.Id
        $name = "meeting-$($eligible.Id).md"
        $result.NotePath | Should -BeExactly (Join-Path $folder $name)
        $result.TasksPath | Should -BeExactly (Join-Path $vault.VaultRoot 'tasks' $name)
        $result.IdeasPath | Should -BeExactly (Join-Path $vault.VaultRoot 'ideas' $name)
        Get-Content -LiteralPath $leaf.Path -Raw | Should -Match ([regex]::Escape("](<$name>)"))
        Get-Content -LiteralPath $result.NotePath -Raw |
            Should -Match ([regex]::Escape("[Topic](<index.md>) | [Tasks](<../../tasks/$name>) | [Ideas](<../../ideas/$name>)"))
        foreach ($file in @($result.TasksPath, $result.IdeasPath)) {
            Get-Content -LiteralPath $file -Raw | Should -Match ([regex]::Escape("[Meeting](<../topics/$($leaf.Id)/$name>)"))
        }

        Add-Content -LiteralPath $result.TasksPath -Value 'Keep my edits.'
        $before = @(Get-FileHash -LiteralPath @($result.NotePath, $result.TasksPath, $result.IdeasPath))
        $repeat = & $wiki -Action WriteMeetingRecords @request -TopicPath 'Unwritten','Child'
        $repeat.Status | Should -BeExactly duplicate
        $repeat.NotePath | Should -BeExactly $result.NotePath
        $after = @(Get-FileHash -LiteralPath @($repeat.NotePath, $repeat.TasksPath, $repeat.IdeasPath))
        Compare-Object -ReferenceObject $before -DifferenceObject $after -Property Path, Hash | Should -BeNullOrEmpty
        @(& $wiki -Action ListTopics).Count | Should -Be 3
    }

    It 'test:PersonalWiki.ExplicitHierarchyGuards validates meeting admission, selectors, source and draft before creating topics' {
        $vault = Select-WorkWiki (Join-Path $profile 'work')
        $arguments = New-MeetingArguments $vault
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $first = & $wiki -Action NewTopic -Title 'Shared'
        $null = & $wiki -Action NewTopic -Title 'Other' -Aliases 'Shared'
        $eligible = $batch.Candidates | Where-Object EventId -CEQ 'calendar-confirmed'
        $request = $arguments + @{
            CandidateId = $eligible.Id
            RecordJson = ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress
            TopicPath = @('Unwritten','Child')
        }
        $queuePath = Join-Path $vault.VaultRoot 'meeting-review.json'
        $queueBefore = Get-Content -LiteralPath $queuePath -Raw
        foreach ($eventId in 'calendar-series-a','calendar-series-b') {
            $rejected = $batch.Candidates | Where-Object EventId -CEQ $eventId
            { & $wiki -Action WriteMeetingRecords @request -CandidateId $rejected.Id } | Should -Throw '*only an eligible occurrence*'
        }
        { & $wiki -Action WriteMeetingRecords @request -ExpectedWindowId ('0' * 64) } | Should -Throw '*work window or approved destination changed*'
        { & $wiki -Action WriteMeetingRecords @request -TopicId $first.Id } | Should -Throw '*cannot be combined*'
        { & $wiki -Action WriteMeetingRecords @request -TopicPath 'A','B','C','D','E' } | Should -Throw '*one to 4 names*'
        { & $wiki -Action WriteMeetingRecords @request -TopicPath 'Shared','Child' } | Should -Throw '*ambiguous topic path segment*'
        { & $wiki -Action WriteMeetingRecords @request -RecordJson '' } | Should -Throw '*requires an evidenced draft*'
        $wrongArtifact = $request.RecordJson.Replace('"transcript-field"', '"different-occurrence"')
        { & $wiki -Action WriteMeetingRecords @request -RecordJson $wrongArtifact } | Should -Throw '*does not match the eligible occurrence*'
        $noSource = New-MeetingArguments $vault -WithoutSource
        { & $wiki -Action WriteMeetingRecords @request -ObservationJson $noSource.ObservationJson } |
            Should -Throw '*no exact, usable source link*'
        { & $wiki -Action CompleteScheduledSync -TopicPath $request.TopicPath } | Should -Throw '*only for manual meeting filing*'

        Get-Content -LiteralPath $queuePath -Raw | Should -BeExactly $queueBefore
        @(Get-ChildItem -LiteralPath (Join-Path $vault.VaultRoot 'topics') -Recurse -Force).Count | Should -Be 4
        Test-Path -LiteralPath (Join-Path $vault.VaultRoot 'tasks') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $vault.VaultRoot 'ideas') | Should -BeFalse
    }

    It 'test:PersonalWiki.ExplicitHierarchyMeetings preserves the saved review topic and rejects a path that would change it' {
        $vault = Select-WorkWiki (Join-Path $profile 'work')
        $arguments = New-MeetingArguments $vault
        $batch = & $wiki -Action ReceiveWorkIntake @arguments
        $eligible = $batch.Candidates | Where-Object EventId -CEQ 'calendar-confirmed'
        (& $wiki -Action WriteMeetingRecords @arguments -CandidateId $eligible.Id).Status | Should -BeExactly needs-topic
        $topic = & $wiki -Action NewTopic -Title 'Saved' -Aliases 'Chosen'
        $other = & $wiki -Action NewTopic -Title 'Different'
        $queuePath = Join-Path $vault.VaultRoot 'meeting-review.json'
        $queue = Get-Content -LiteralPath $queuePath -Raw | ConvertFrom-Json -AsHashtable
        $queue[$eligible.Id]['topicId'] = $topic.Id
        Set-Content -LiteralPath $queuePath -Value (ConvertTo-Json -InputObject $queue -Depth 6 -Compress)
        $before = Get-Content -LiteralPath $queuePath -Raw
        $request = $arguments + @{
            CandidateId = $eligible.Id
            RecordJson = ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress
        }

        { & $wiki -Action WriteMeetingRecords @request -TopicPath 'Chosen','Unwritten' } | Should -Throw '*conflicts with the saved review topic*'
        { & $wiki -Action WriteMeetingRecords @request -TopicPath 'Different' } | Should -Throw '*conflicts with the saved review topic*'
        Get-Content -LiteralPath $queuePath -Raw | Should -BeExactly $before
        @(& $wiki -Action ListTopics).Count | Should -Be 2
        @(Get-ChildItem -LiteralPath $vault.VaultRoot -Recurse -File -Filter 'meeting-*.md').Count | Should -Be 0

        $result = & $wiki -Action WriteMeetingRecords @request -TopicPath 'Chosen'
        $result.Status | Should -BeExactly filed
        Split-Path -Parent $result.NotePath | Should -BeExactly (Split-Path -Parent $topic.Path)
        @(Get-ChildItem -LiteralPath (Split-Path -Parent $other.Path) -File).Count | Should -Be 1
        $updated = Get-Content -LiteralPath $queuePath -Raw | ConvertFrom-Json -AsHashtable
        $updated.Contains($eligible.Id) | Should -BeFalse
    }

    It 'test:PersonalWiki.ScheduledSync files a clear meeting once, queues uncertain routing, and skips settled or reliably unchanged work' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title $meetingFixture.topic
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $calls = @{ calendar = 0; artifacts = [Collections.Generic.List[string]]::new(); routes = [Collections.Generic.List[string]]::new() }
        $calendarProvider = {
            param($Window)
            $calls.calendar++
            return @{ status = 'complete'; accountId = 'fixture-user'; occurrences = $scheduleFixture.occurrences }
        }
        $artifactProvider = {
            param($Occurrence)
            $calls.artifacts.Add($Occurrence.EventId)
            return New-SyncObservation $Occurrence
        }
        $classifier = {
            param($Candidate)
            $calls.routes.Add($Candidate.EventId)
            if ($Candidate.EventId -eq 'calendar-confirmed') {
                return @{ id = $Candidate.Id; topicId = $topic.Id; draft = $meetingFixture.draft }
            }
            return @{ id = $Candidate.Id; topicId = $null }
        }

        $first = Invoke-FixtureSync $job $calendarProvider $artifactProvider $classifier
        $first.Status | Should -BeExactly complete
        ([DateTimeOffset]$first.Until - [DateTimeOffset]$first.From).TotalHours | Should -Be 4
        $first.Records.Count | Should -Be 1
        $first.Records[0].Status | Should -BeExactly filed
        $first.PendingAttendance | Should -Be 4
        $calls.artifacts.Count | Should -Be 5
        ($calls.routes -join ',') | Should -BeExactly 'calendar-confirmed'
        $tasksPath = $first.Records[0].TasksPath
        $edited = (Get-Content -LiteralPath $tasksPath -Raw).Replace('- [ ] Send the observation log', '- [x] Send the observation log')
        Set-Content -LiteralPath $tasksPath -Value $edited -NoNewline

        $manual = $approval.Clone()
        $manual.From = $first.From
        $manual.Until = $first.Until
        $receipt = @{
            ExpectedWindowId = (& $wiki -Action PrepareWorkIntake @manual).WindowId
            CalendarJson = ConvertTo-Json -InputObject (& $calendarProvider $null) -Depth 10 -Compress
            ObservationJson = ConvertTo-Json -InputObject @(
                foreach ($row in $scheduleFixture.occurrences) { New-SyncObservation ([pscustomobject]@{ EventId = $row.id }) }
            ) -Depth 10 -Compress
        }
        $review = & $wiki -Action ReceiveWorkIntake @manual @receipt
        $dismiss = ($review.Candidates | Where-Object EventId -EQ 'sync-dismissed').Id
        $select = ($review.Candidates | Where-Object EventId -EQ 'sync-selected').Id
        & $wiki -Action ReceiveWorkIntake @manual @receipt -DismissIds $dismiss -ExpectedReviewId $review.ReviewId | Out-Null
        { & $wiki -Action ReceiveWorkIntake @manual @receipt -SelectIds $select -ExpectedReviewId $review.ReviewId } |
            Should -Throw '*review changed*'
        $current = & $wiki -Action ReceiveWorkIntake @manual @receipt
        & $wiki -Action ReceiveWorkIntake @manual @receipt -SelectIds $select -ExpectedReviewId $current.ReviewId | Out-Null

        $calls.artifacts.Clear()
        $calls.routes.Clear()
        $job.SyncAt = '2025-11-01T18:00:00-07:00'
        $second = Invoke-FixtureSync $job $calendarProvider $artifactProvider $classifier
        $second.Status | Should -BeExactly complete
        $second.Coverage.AlreadyFiled | Should -Be 1
        $second.Coverage.Dismissed | Should -Be 1
        $second.Coverage.UnchangedReview | Should -Be 1
        $second.Coverage.WithoutEvidenceRevision | Should -Be 2
        ($calls.artifacts -join ',') | Should -BeExactly 'sync-selected,sync-unversioned'
        ($calls.routes -join ',') | Should -BeExactly 'sync-selected'
        $second.Records[0].Status | Should -BeExactly needs-topic
        $queue = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') -Raw | ConvertFrom-Json -AsHashtable
        $queue[$dismiss].disposition | Should -BeExactly dismissed
        $queue[$select].disposition | Should -BeExactly selected
        $queue[$select].needsTopic | Should -BeTrue
        ($queue.Values | Where-Object eventId -EQ 'sync-pending').disposition | Should -BeExactly pending
        Get-Content -LiteralPath $tasksPath -Raw | Should -BeExactly $edited
        @(Get-ChildItem -LiteralPath $work.VaultRoot -File -Recurse -Filter 'meeting-*.md').Count | Should -Be 3
    }

    It 'test:PersonalWiki.ScheduledSync catches up one bounded window and preserves last success on denied and incomplete visits' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $never = { throw 'Scheduled visit called a forbidden artifact reader or classifier.' }
        $empty = { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @() } }
        $initial = Invoke-FixtureSync $job $empty $never $never
        $initial.Status | Should -BeExactly complete
        $job.SyncAt = '2025-11-05T14:00:00-08:00'
        $visits = [Collections.Generic.List[object]]::new()
        $blocked = Invoke-FixtureSync $job {
            param($Window)
            $visits.Add($Window)
            @{ status = 'denied' }
        } $never $never
        $blocked.Status | Should -BeExactly blocked
        $blocked.Reason | Should -BeExactly denied
        ([DateTimeOffset]$blocked.LastSuccess.until) | Should -Be ([DateTimeOffset]$initial.Until)
        $visits.Count | Should -Be 1
        $visits[0].CatchUpClipped | Should -BeTrue
        ([DateTimeOffset]$visits[0].Until - [DateTimeOffset]$visits[0].From).TotalHours | Should -Be 24

        $incomplete = Invoke-FixtureSync $job {
            param($Window)
            $visits.Add($Window)
            @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @(
                    @{ id = 'in-window'; type = 'singleInstance'; start = '2025-11-05T11:00:00-08:00'; end = '2025-11-05T12:00:00-08:00'
                        isCancelled = $false; isOnlineMeeting = $true }
                    $scheduleFixture.occurrences[0]
                )
            }
        } {
            param($Occurrence)
            if ($Occurrence.EventId -ne 'in-window') { throw 'Read outside the bounded catch-up window.' }
            @{ eventId = 'in-window'; status = 'unavailable' }
        } $never
        $visits.Count | Should -Be 2
        $incomplete.Status | Should -BeExactly incomplete
        $incomplete.Coverage.Excluded | Should -Be 1
        $incomplete.BlockedArtifacts[0].ArtifactStatus | Should -BeExactly unavailable
        ([DateTimeOffset]$incomplete.LastSuccess.until) | Should -Be ([DateTimeOffset]$initial.Until)
    }

    It 'test:PersonalWiki.ScheduledSync carries the first incomplete interval into the next visit within the catch-up bound' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $provider = { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @($scheduleFixture.occurrences[0]) } }
        $first = Invoke-FixtureSync $job $provider {
            param($Occurrence)
            @{ eventId = $Occurrence.EventId; status = 'unavailable' }
        } { throw 'Unavailable evidence must not dispatch classification.' }
        $first.Status | Should -BeExactly incomplete
        $first.LastSuccess | Should -BeNullOrEmpty
        ([DateTimeOffset]$first.Until - [DateTimeOffset]$first.From).TotalHours | Should -Be 4
        $first.BlockedArtifacts.Count | Should -Be 1

        $delayedJob = $job.Clone()
        $delayedJob.SyncAt = '2025-11-02T18:00:00-08:00'
        $delayed = & $wiki -Action PrepareScheduledSync @delayedJob
        $delayed.CatchUpClipped | Should -BeTrue
        ([DateTimeOffset]$delayed.Until - [DateTimeOffset]$delayed.From).TotalHours | Should -Be 24
        $delayed.LastSuccess | Should -BeNullOrEmpty

        $job.SyncAt = '2025-11-01T18:00:00-07:00'
        $read = [Collections.Generic.List[string]]::new()
        $next = Invoke-FixtureSync $job $provider {
            param($Occurrence)
            $read.Add($Occurrence.EventId)
            New-SyncObservation $Occurrence
        } { param($Candidate) @{ id = $Candidate.Id; topicId = $null } }
        $next.Status | Should -BeExactly complete
        $next.Coverage.CatchUpClipped | Should -BeFalse
        ([DateTimeOffset]$next.From) | Should -Be ([DateTimeOffset]$first.From)
        ($read -join ',') | Should -BeExactly 'calendar-confirmed'
        $next.Records[0].Status | Should -BeExactly needs-topic
        ([DateTimeOffset]$next.LastSuccess.until) | Should -Be ([DateTimeOffset]$next.Until)
    }

    It 'test:PersonalWiki.ScheduledSync marks overflow as incomplete and never reads artifacts beyond the visit cap' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $read = [Collections.Generic.List[string]]::new()
        $visit = Invoke-FixtureSync $job {
            @{
                status = 'complete'; accountId = 'fixture-user'
                occurrences = @(foreach ($number in 1..21) {
                    $row = $scheduleFixture.occurrences[0].Clone()
                    $row.id = 'overflow-{0:00}' -f $number
                    $row
                })
            }
        } {
            param($Occurrence)
            $read.Add($Occurrence.EventId)
            New-SyncObservation $Occurrence
        } { throw 'Uncertain attendance must not dispatch classification.' }
        $visit.Status | Should -BeExactly incomplete
        $visit.Coverage.Deferred | Should -Be 1
        $read.Count | Should -Be 20
        $read | Should -Not -Contain 'overflow-21'
        $visit.LastSuccess | Should -BeNullOrEmpty
    }

    It 'test:PersonalWiki.ScheduledSync refuses an unapproved account, artifact capability, stale visit, or changed work root' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $never = { throw 'Scheduled visit called a forbidden provider or classifier.' }
        $wrongAccount = Invoke-FixtureSync $job {
            @{ status = 'complete'; accountId = 'fixture-other'; occurrences = $scheduleFixture.occurrences }
        } $never $never
        $wrongAccount.Reason | Should -BeExactly account-mismatch
        { Invoke-FixtureSync $job {
                @{ status = @('complete'); accountId = $job.ExpectedAccountId; occurrences = @() }
            } $never $never } | Should -Throw '*actual coverage or failure status*'
        foreach ($occurrences in @($scheduleFixture.occurrences, 'not an occurrence array')) {
            $nearAccount = Invoke-FixtureSync $job {
                @{ status = 'complete'; accountId = $job.ExpectedAccountId + [char]0x00AD; occurrences = $occurrences }
            } $never $never
            $nearAccount.Reason | Should -BeExactly account-mismatch
        }
        $job.ApprovedArtifactKinds = 'aiInsight'
        { Invoke-FixtureSync $job {
                @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @($scheduleFixture.occurrences[0]) }
            } { param($Occurrence) New-SyncObservation $Occurrence } $never } |
            Should -Throw '*artifact capability outside the approved job scope*'
        $checkpoint = Join-Path $work.VaultRoot 'meeting-sync.json'
        Test-Path -LiteralPath $checkpoint | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') | Should -BeFalse

        $empty = { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @() } }
        $prepared = & $wiki -Action PrepareScheduledSync @job
        $null = Invoke-FixtureSync $job $empty $never $never
        { & $wiki -Action ScreenScheduledCalendar @job -ExpectedWindowId $prepared.WindowId -CalendarJson '{}' } |
            Should -Throw '*checkpoint changed*'
        $old = Get-Content -LiteralPath $checkpoint -Raw
        $destination = Select-WorkWiki (Join-Path $profile 'new-work')
        { Invoke-FixtureSync $job $never $never $never } | Should -Throw '*not the approved destination*'
        Get-Content -LiteralPath $checkpoint -Raw | Should -BeExactly $old
        @(Get-ChildItem -LiteralPath $destination.VaultRoot -File -Recurse -Force).Name | Should -BeExactly '.wiki'
    }

    It 'test:PersonalWiki.ScheduledSync rejects malformed calendar discriminators and ordinally conflicting duplicates' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $exact = ($scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId).Clone()
        $single = $exact.Clone()
        $single.type = @('singleInstance')
        $series = $exact.Clone()
        $series.id = 'array-series'
        $series.type = @('occurrence')
        $series.seriesMasterId = 'series-fixture'
        $allDay = $exact.Clone()
        $allDay.id = 'untyped-all-day'
        $allDay.isAllDay = 'false'
        $first = $exact.Clone()
        $first.id = 'conflicting-occurrence'
        $first.evidenceRevision = 'fixture-revision'
        $second = $first.Clone()
        $second.evidenceRevision += [char]0x00AD
        $bad = New-MeetingRuleVisit $job @($single, $series, $allDay, $first, $second, $exact) -Observe {
            throw 'Malformed or conflicting calendar evidence must not dispatch an artifact read.'
        }
        $bad.Evidence.Coverage.CalendarStatus | Should -BeExactly incomplete
        $bad.Evidence.Coverage.Unresolved | Should -Be 4
        $bad.Evidence.Candidates.Count | Should -Be 0
        $receipt = $bad.Receipt.Clone()
        $receipt.ObservationJson = '[{"eventId":"calendar-confirmed","status":"missing"}]'
        { & $wiki -Action CompleteScheduledSync @job @receipt -RoutingJson '[]' } | Should -Throw '*screened occurrences*'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        $checkpoint = Join-Path $work.VaultRoot 'meeting-sync.json'
        Test-Path -LiteralPath $checkpoint | Should -BeFalse
        $incomplete = Complete-FixtureRuleVisit $job $bad @()
        $incomplete.Status | Should -BeExactly incomplete
        $incomplete.RuleTasks.Count | Should -Be 0
        $incomplete.Records.Count | Should -Be 0
        $incomplete.LastSuccess | Should -BeNullOrEmpty
        $state = Get-Content -LiteralPath $checkpoint -Raw | ConvertFrom-Json
        $state.lastSuccess | Should -BeNullOrEmpty
        $state.lastAttempt.status | Should -BeExactly incomplete

        $valid = New-MeetingRuleVisit $job @($exact, $exact.Clone())
        $valid.Evidence.Coverage.CalendarStatus | Should -BeExactly complete
        $valid.Evidence.Coverage.ToRead | Should -Be 1
        $candidate = $valid.Evidence.Candidates[0]
        $candidate.State | Should -BeExactly eligible
        (Complete-FixtureRuleVisit $job $valid @((New-FixtureRuleOutcome $candidate $rule))).Status | Should -BeExactly complete
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
    }

    It 'test:PersonalWiki.ScheduledCalendar quarantines mixed same-ID rows in either order and keeps independent visits' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $exact = ($scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId).Clone()
        $exact.subject = 'Synthetic'
        $variants = @(
            @{ isCancelled = $true }, @{ isOnlineMeeting = $false }, @{ isAllDay = $true },
            @{ type = 'seriesMaster' }, @{ start = '2025-11-01T09:00:00-07:00' },
            @{ isCancelled = @($false) }, @{ isOnlineMeeting = 'true' },
            @{ start = @($exact.start) }, @{ end = 'not-a-time' }, @{ end = $exact.start },
            @{ joinUrl = 'http://example.org/fixtures/meeting' }, @{ type = 'occurrence' },
            @{ evidenceRevision = @('untyped-revision') }, @{ subject = @('Synthetic') }
        )
        $pairs = @(for ($i = 0; $i -lt $variants.Count; $i++) {
            foreach ($reverse in $false, $true) {
                $good = $exact.Clone()
                $good.id = "conflict-$i-$reverse"
                $bad = $good.Clone()
                foreach ($key in $variants[$i].Keys) { $bad[$key] = $variants[$i][$key] }
                if ($reverse) { $bad; $good } else { $good; $bad }
            }
        })
        $excluded = $exact.Clone()
        $excluded.id = 'lone-excluded'
        $excluded.isCancelled = $true
        $pending = $exact.Clone()
        $pending.id = 'lone-pending'
        $pending.subject = $null
        $pending.seriesMasterId = $null
        $nested = @(foreach ($entry in @(
                @{ id = 'nested-object'; seriesMasterId = @{ nested = 'object' } }
                @{ id = 'nested-array'; seriesMasterId = @('array') }
            )) {
            $bad = $pending.Clone()
            $bad.id = $entry.id
            $bad.seriesMasterId = $entry.seriesMasterId
            $bad
        })
        $visit = New-MeetingRuleVisit $job ($pairs + $nested + @($excluded, $excluded.Clone(), $exact, $exact.Clone(), $pending)) {
            param($Occurrence)
            if ($Occurrence.EventId -ceq $pending.id) { return New-SyncObservation $Occurrence }
            if ($Occurrence.EventId -cne $exact.id) { throw 'A contradictory or excluded event reached the artifact reader.' }
            return New-RuleFixtureObservation $Occurrence
        }
        $visit.Evidence.Coverage.CalendarStatus | Should -BeExactly incomplete
        $visit.Evidence.Coverage.Unresolved | Should -Be ($variants.Count * 2 + $nested.Count)
        $visit.Evidence.Coverage.Excluded | Should -Be 1
        $visit.Evidence.Coverage.ToRead | Should -Be 2
        $valid = $visit.Evidence.Candidates | Where-Object EventId -CEQ $exact.id
        $pendingCandidate = $visit.Evidence.Candidates | Where-Object EventId -CEQ $pending.id
        $pendingCandidate.State | Should -BeExactly review
        $pendingCandidate.Subject | Should -BeExactly ''
        $pendingCandidate.SeriesMasterId | Should -BeNullOrEmpty
        $result = Complete-FixtureRuleVisit $job $visit @((New-FixtureRuleOutcome $valid $rule $ruleFixture.matchReason))
        $result.Status | Should -BeExactly incomplete
        $result.RuleTasks.CandidateId | Should -BeExactly $valid.Id
        $result.Records.CandidateId | Should -BeExactly $valid.Id
        $result.LastSuccess | Should -BeNullOrEmpty
        $state = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') -Raw | ConvertFrom-Json -AsHashtable
        @($state.revisions.Keys | Sort-Object) | Should -Be (@($valid.Id, $pendingCandidate.Id) | Sort-Object)
        $queue = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') -Raw | ConvertFrom-Json -AsHashtable
        @($queue.Values.eventId | Sort-Object) | Should -Be (@($exact.id, $pending.id) | Sort-Object)
    }

    It 'test:PersonalWiki.ScheduledRuleIsolation refuses excess for one occurrence without discarding a valid sibling' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $preview = & $wiki -Action PreviewMeetingRule -VaultKey $key -Title $ruleFixture.name -RulePrompt $ruleFixture.prompt
        $rules = @(1..10 | ForEach-Object { @{ id = '{0:x32}' -f $_; name = "Fixture rule $_"; prompt = $ruleFixture.prompt } })
        [IO.File]::WriteAllText($preview.SettingsPath, (ConvertTo-Json -InputObject $rules -Compress))
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T09:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $initial = Invoke-FixtureSync $job { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @() } } {
            throw 'Unexpected artifact read for empty calendar.'
        } { throw 'Unexpected route for empty calendar.' }
        $job.SyncAt = '2025-11-01T14:00:00-07:00'
        $visit = New-MeetingRuleVisit $job @($scheduleFixture.occurrences[0], $scheduleFixture.occurrences[1])
        $valid, $excess = $visit.Evidence.Candidates
        $valid.EventId | Should -BeExactly $ruleFixture.eventId
        $outcomes = @(foreach ($candidate in $valid, $excess) {
            foreach ($rule in $rules) {
                $reason = if ($rule.id -ceq $rules[0].id) { $ruleFixture.matchReason }
                New-FixtureRuleOutcome $candidate @{ RuleId = $rule.id } $reason
            }
            if ($candidate.Id -ceq $excess.Id) { New-FixtureRuleOutcome $candidate @{ RuleId = $rules[0].id } }
        })
        $outcomes.Count | Should -Be 21
        $routes = @(
            @{ id = $valid.Id; topicId = $topic.Id; draft = $meetingFixture.draft }
            @{ id = $excess.Id; topicId = $null }
        )
        $checkpoint = Join-Path $work.VaultRoot 'meeting-sync.json'
        $before = Get-Content -LiteralPath $checkpoint -Raw
        $unbound = $outcomes[-1].Clone()
        $unbound.id = 'a' * 64
        { Complete-FixtureRuleVisit $job $visit ($outcomes + @($unbound)) $routes } |
            Should -Throw '*identify eligible occurrences*'
        Get-Content -LiteralPath $checkpoint -Raw | Should -BeExactly $before
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse

        $result = Complete-FixtureRuleVisit $job $visit $outcomes $routes
        $result.Status | Should -BeExactly incomplete
        ([DateTimeOffset]$result.LastSuccess.until) | Should -Be ([DateTimeOffset]$initial.LastSuccess.until)
        $result.RuleGaps.CandidateId | Should -BeExactly $excess.Id
        $result.RuleGaps.Reason | Should -BeExactly 'duplicate-result'
        $result.RuleTasks.CandidateId | Should -BeExactly $valid.Id
        $result.Records.Status | Should -BeExactly filed
        $result.Records[0].NotePath | Should -Exist
        $state = Get-Content -LiteralPath $checkpoint -Raw | ConvertFrom-Json -AsHashtable
        $state.lastSuccess.until | Should -BeExactly (($before | ConvertFrom-Json -AsHashtable).lastSuccess.until)
        $state.revisions.Contains($excess.Id) | Should -BeFalse
        (New-MeetingRuleVisit $job @($scheduleFixture.occurrences[0], $scheduleFixture.occurrences[1])).Evidence.Candidates.Id |
            Should -BeExactly $excess.Id
    }

    It 'test:PersonalWiki.ScheduledSource leaves source-less matches, no-matches and routes retryable (rule opt-in: <OptIn>)' -ForEach @(
        @{ OptIn = $true }, @{ OptIn = $false }
    ) {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = New-SyncArguments $work '2025-11-01T09:00:00-07:00'
        if ($OptIn) { $job.MeetingRulesApproved = $true }
        $initial = Invoke-FixtureSync $job { @{ status = 'complete'; accountId = 'fixture-user'; occurrences = @() } } {
            throw 'Unexpected artifact read for empty calendar.'
        } { throw 'Unexpected route for empty calendar.' }
        $job.SyncAt = '2025-11-01T14:00:00-07:00'
        $events = @($scheduleFixture.occurrences[0..3])
        $visit = New-MeetingRuleVisit $job $events {
            param($Occurrence)
            $observation = New-RuleFixtureObservation $Occurrence
            if ($Occurrence.EventId -cne $ruleFixture.eventId) { $observation.Remove('sourceUrl') }
            return $observation
        }
        $good, $named, $unclear, $absent = $visit.Evidence.Candidates
        $namedDraft = $meetingFixture.draft | ConvertTo-Json -Depth 10 | ConvertFrom-Json -AsHashtable
        $namedDraft.eventId = $named.EventId
        $namedDraft.onlineMeetingId = $named.Artifact.MeetingId
        $namedDraft.artifactId = $named.Artifact.Id
        $routes = @(
            @{ id = $good.Id; topicId = $topic.Id; draft = $meetingFixture.draft }
            @{ id = $named.Id; topicId = $topic.Id; draft = $namedDraft }
            @{ id = $unclear.Id; topicId = $null }
        )
        $outcomes = if ($OptIn) {
            @(
                (New-FixtureRuleOutcome $good $rule $ruleFixture.matchReason)
                (New-FixtureRuleOutcome $named $rule $ruleFixture.matchReason)
                (New-FixtureRuleOutcome $unclear $rule)
                (New-FixtureRuleOutcome $absent $rule)
            )
        }
        $result = Complete-FixtureRuleVisit $job $visit $outcomes $routes
        $result.Status | Should -BeExactly incomplete
        ([DateTimeOffset]$result.LastSuccess.until) | Should -Be ([DateTimeOffset]$initial.LastSuccess.until)
        $result.BlockedArtifacts.Count | Should -Be 3
        @($result.BlockedArtifacts | Where-Object Reason -CEQ 'missing-source').Id | Should -Be @($named.Id, $unclear.Id, $absent.Id)
        $result.Records.Status | Should -BeExactly filed
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -Filter 'meeting-*.md' |
            Where-Object Name -CNotLike 'meeting-rule-*').Count | Should -Be 3
        if ($OptIn) { $result.RuleTasks.CandidateId | Should -BeExactly $good.Id }
        $checkpoint = Join-Path $work.VaultRoot 'meeting-sync.json'
        $state = Get-Content -LiteralPath $checkpoint -Raw | ConvertFrom-Json -AsHashtable
        $state.revisions.Count | Should -Be 0
        $retry = New-MeetingRuleVisit $job $events
        $retry.Evidence.Candidates.Id | Should -Be @($named.Id, $unclear.Id, $absent.Id)
        $retry.Evidence.Coverage.UnchangedReview | Should -Be 0

        if (-not $OptIn) {
            $screen = & $wiki -Action ScreenScheduledCalendar @job -ExpectedWindowId $retry.Prepared.WindowId `
                -CalendarJson $retry.Receipt.CalendarJson
            $oldProjection = $screen.Occurrences | Where-Object EventId -CEQ $unclear.EventId | ConvertTo-Json -Compress
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $oldRevision = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($oldProjection))) -replace '-', '' }
            finally { $sha.Dispose() }
            $state.revisions[$unclear.Id] = 'none:' + $oldRevision.ToLowerInvariant()
            Set-Content -LiteralPath $checkpoint -Value (ConvertTo-Json -InputObject $state -Depth 6 -Compress)
            $queue = @{ $unclear.Id = @{ disposition = 'none'; needsTopic = $true; artifactStatus = 'available' } }
            Set-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') -Value (ConvertTo-Json -InputObject $queue -Depth 6 -Compress)
            $legacy = New-MeetingRuleVisit $job $events
            $legacy.Evidence.Candidates.Id | Should -Contain $unclear.Id
            $legacy.Evidence.Coverage.UnchangedReview | Should -Be 0
        }
    }

    It 'test:PersonalWiki.ScheduledReceipt binds the canonical calendar revision and writes whole Unicode meeting titles' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $crossing = $scheduleFixture.occurrences[0].Clone()
        $fitting = $scheduleFixture.occurrences[1].Clone()
        $pair = [char]::ConvertFromUtf32(0x1F30D)
        $at159 = 'x' * 159
        $at160 = ('y' * 157) + [char]0x00E9 + $pair
        $crossing.subject = $at159 + $pair
        $fitting.subject = $at160 + '!'
        $crossing.evidenceRevision = 'provider-a'
        $visit = New-MeetingRuleVisit $job @($crossing, $fitting)
        $visit.Evidence.Candidates.Subject | Should -Be @($at159, $at160)
        $formatted = $visit.Receipt.Clone()
        $formatted.Remove('ExpectedInputId')
        $formatted.CalendarJson = "`n " + $formatted.CalendarJson + "`n"
        $formatted.ObservationJson = "`n " + $formatted.ObservationJson + "`n"
        (& $wiki -Action InspectScheduledEvidence @job @formatted).InputId | Should -BeExactly $visit.Evidence.InputId

        $crossing.evidenceRevision = 'provider-b'
        $fresh = New-MeetingRuleVisit $job @($crossing, $fitting)
        $fresh.Evidence.Candidates.Id | Should -Be $visit.Evidence.Candidates.Id
        $fresh.Evidence.InputId | Should -Not -BeExactly $visit.Evidence.InputId
        $oldId = $visit.Evidence.InputId
        $outcomes = @($fresh.Evidence.Candidates | ForEach-Object { New-FixtureRuleOutcome $_ $rule $ruleFixture.matchReason })
        $fresh.Receipt.ExpectedInputId = $oldId
        { Complete-FixtureRuleVisit $job $fresh $outcomes } | Should -Throw '*Scheduled evidence changed*'
        foreach ($file in 'meeting-sync.json', 'meeting-review.json', 'tasks') {
            Test-Path -LiteralPath (Join-Path $work.VaultRoot $file) | Should -BeFalse
        }

        $fresh.Receipt.ExpectedInputId = $fresh.Evidence.InputId
        $result = Complete-FixtureRuleVisit $job $fresh $outcomes
        $result.Status | Should -BeExactly complete
        $result.RuleTasks.Count | Should -Be 2
        for ($i = 0; $i -lt 2; $i++) {
            Get-Content -LiteralPath $result.RuleTasks[$i].Path |
                Where-Object { $_.StartsWith('Meeting: ') } |
                Should -BeExactly "Meeting: $($fresh.Evidence.Candidates[$i].Subject)"
        }
    }

    It 'test:PersonalWiki.MeetingRuleTask saves a confirmed chat rule and surfaces its synthetic transcript match in the next brief without a topic' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $config = & $wiki -Action ShowConfig
        $rule = @{ VaultKey = $config.VaultKey; Title = $ruleFixture.name; RulePrompt = $ruleFixture.prompt }
        $skill = Get-Content -LiteralPath (Join-Path $native 'personal-wiki\skills\pw-config\SKILL.md') -Raw
        $skill | Should -Match '(?ms)^1\. \*\*Save this change\*\*.*?^2\. \*\*Do not save\*\*.*?^3\. \*\*I need more details\*\*'
        $skill | Should -Match '(?s)Without a\s+picker, keep the rendered list and accept only the number or exact label'
        $skill | Should -Match '(?s)Only explicit selection of \*\*Save this change\*\* authorizes\s+applying the exact preview'
        $preview = & $wiki -Action PreviewMeetingRule @rule
        Test-Path -LiteralPath $preview.SettingsPath | Should -BeFalse
        { & $wiki -Action AddMeetingRule @rule -ExpectedInputId $preview.InputId } | Should -Throw '*explicitly confirm*'
        $saved = & $wiki -Action AddMeetingRule @rule -ExpectedInputId $preview.InputId -Confirmed
        $saved.Name | Should -BeExactly $ruleFixture.name

        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $receipt = $visit.Receipt
        $candidate = $visit.Evidence.Candidates[0]
        $candidate.State | Should -BeExactly eligible
        $visit.Evidence.MeetingRules.Count | Should -Be 1
        $visit.Evidence.MeetingRules[0].Id | Should -BeExactly $saved.RuleId
        $visit.Evidence.MeetingRules[0].Prompt | Should -BeExactly $ruleFixture.prompt
        $resultJson = ConvertTo-Json -InputObject @(@{
                id = $candidate.Id; ruleId = $saved.RuleId; eventId = $candidate.EventId
                onlineMeetingId = $candidate.Artifact.MeetingId; artifactId = $candidate.Artifact.Id
                status = 'match'; reason = $ruleFixture.matchReason
            }) -Compress
        $result = & $wiki -Action CompleteScheduledSync @job @receipt -MeetingRuleResultsJson $resultJson `
            -RoutingJson ('[{"id":"' + $candidate.Id + '","topicId":null}]')

        $result.Status | Should -BeExactly complete
        $result.Records[0].Status | Should -BeExactly 'needs-topic'
        $result.RuleTasks.Count | Should -Be 1
        $taskPath = $result.RuleTasks[0].Path
        @(Get-ChildItem -LiteralPath (Join-Path $work.VaultRoot 'tasks') -Filter '*.md').Count | Should -Be 1
        $taskText = Get-Content -LiteralPath $taskPath -Raw
        $taskText | Should -Match '(?m)^- \[ \] Review meeting match: Instrument reliability - Verified field review$'
        $taskText | Should -Match ([regex]::Escape("Match: $($ruleFixture.matchReason)"))
        $taskText | Should -Match ([regex]::Escape("[Source](<$($ruleFixture.sourceUrl.Replace('&', '&amp;'))>)"))
        $taskText | Should -Not -Match ([regex]::Escape($ruleFixture.syntheticTranscript))
        $taskText | Should -Not -Match 'VERBATIM-FIXTURE|\(Due:'
        @(Get-ChildItem -LiteralPath (Split-Path -Parent $taskPath) -Force).Name |
            Should -BeExactly (Split-Path -Leaf $taskPath)

        $brief = & $wiki -Action WriteMorningBrief -ExpectedVaultRoot $work.VaultRoot -ExpectedVaultId $work.VaultId `
            -TimeZone $job.TimeZone -AsOf '2025-11-03T16:00:00Z'
        $brief.AsOf | Should -BeExactly '2025-11-03'
        Get-Content -LiteralPath $brief.Path -Raw |
            Should -Match '(?m)^## Undated\r?\n\r?\n- Review meeting match: Instrument reliability - Verified field review'
    }

    It 'test:PersonalWiki.MeetingRuleTask refuses a torn existing task even when the edited rule no longer matches' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $rule = Add-FixtureMeetingRule $key $ruleFixture.name
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $candidate = $visit.Evidence.Candidates[0]
        $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
            [Text.Encoding]::UTF8.GetBytes("$($candidate.Id)`n$($rule.RuleId)"))).ToLowerInvariant()
        $tasks = Join-Path $work.VaultRoot 'tasks'
        [void][IO.Directory]::CreateDirectory($tasks)
        $path = Join-Path $tasks "meeting-rule-$digest.md"
        $torn = @(
            "# Meeting rule: $($ruleFixture.name)", '', "Rule ID: $($rule.RuleId)", "Meeting: $($candidate.Subject)",
            "Occurred: $($candidate.Start)", '', "Match: $($ruleFixture.matchReason)", ''
        ) -join "`n"
        [IO.File]::WriteAllText($path, $torn)
        $tornBytes = [Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
        $outcome = New-FixtureRuleOutcome $candidate $rule $ruleFixture.matchReason
        $routes = @(@{ id = $candidate.Id; topicId = $topic.Id; draft = $meetingFixture.draft })
        $result = Complete-FixtureRuleVisit $job $visit @($outcome) $routes
        $result.Status | Should -BeExactly incomplete
        $result.LastSuccess | Should -BeNullOrEmpty
        $result.RuleGaps[0].Reason | Should -BeExactly 'invalid-existing-task'
        $result.Records.Count | Should -Be 0
        $result.RuleTasks.Count | Should -Be 0
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) | Should -BeExactly $tornBytes

        $edit = @{ VaultKey = $key; RuleId = $rule.RuleId; Title = 'Revised reliability'; RulePrompt = 'Only review confirmed results.' }
        $preview = & $wiki -Action PreviewMeetingRule @edit -RuleChange Edit
        $edited = & $wiki -Action EditMeetingRule @edit -ExpectedInputId $preview.InputId -Confirmed
        $edited.RuleId | Should -BeExactly $rule.RuleId
        $otherRule = Add-FixtureMeetingRule $key 'Other finding'
        $retry = New-MeetingRuleVisit $job
        $retry.Receipt.ExpectedInputId | Should -Not -Be $visit.Receipt.ExpectedInputId
        $retried = $retry.Evidence.Candidates[0]
        $retried.Id | Should -BeExactly $candidate.Id
        $retried.State | Should -BeExactly eligible
        $retryResult = Complete-FixtureRuleVisit $job $retry @(
            (New-FixtureRuleOutcome $retried $otherRule 'A separate topic needs review.')
            (New-FixtureRuleOutcome $retried $edited)
        ) $routes
        $retryResult.Status | Should -BeExactly incomplete
        $retryResult.LastSuccess | Should -BeNullOrEmpty
        $retryResult.RuleGaps.Reason | Should -BeExactly 'invalid-existing-task'
        $retryResult.RuleGaps.RuleId | Should -BeExactly $rule.RuleId
        $retryResult.Records.Count | Should -Be 0
        $retryResult.RuleTasks.Count | Should -Be 0
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) | Should -BeExactly $tornBytes
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -File -Filter 'meeting-*.md').FullName | Should -BeExactly $path
        $checkpoint = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') -Raw | ConvertFrom-Json
        $checkpoint.lastAttempt.status | Should -BeExactly incomplete
        $checkpoint.lastSuccess | Should -BeNullOrEmpty
        $next = New-MeetingRuleVisit $job
        $next.Evidence.Candidates.Id | Should -BeExactly $candidate.Id
        $next.Evidence.Candidates.State | Should -BeExactly eligible
    }

    It 'test:PersonalWiki.MeetingRuleLockedTask leaves an unreadable match incomplete and replays it once unlocked' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $first = $scheduleFixture.occurrences[0].Clone()
        $second = $scheduleFixture.occurrences[1]
        $visit = New-MeetingRuleVisit $job @($first)
        $saved = $visit.Evidence.Candidates[0]
        $outcome = New-FixtureRuleOutcome $saved $rule $ruleFixture.matchReason
        $initial = Complete-FixtureRuleVisit $job $visit @($outcome)
        $initial.Status | Should -BeExactly complete
        $path = $initial.RuleTasks[0].Path
        $before = [Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
        $job.SyncAt = '2025-11-01T14:01:00-07:00'
        $lock = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        try {
            $reused = New-MeetingRuleVisit $job @($first) {
                throw 'An unchanged pending-topic revision should not dispatch an artifact read.'
            }
            $reused.Evidence.Coverage.UnchangedReview | Should -Be 1
            $first.evidenceRevision = 'fixture-new-revision'
            $reread = New-MeetingRuleVisit $job @($first, $second)
            $reread.Evidence.Candidates.Count | Should -Be 2
            $sibling = $reread.Evidence.Candidates[1]
            $result = Complete-FixtureRuleVisit $job $reread @($outcome, (New-FixtureRuleOutcome $sibling $rule $ruleFixture.matchReason))
            $result.Status | Should -BeExactly incomplete
            ([DateTimeOffset]$result.LastSuccess.until) | Should -Be ([DateTimeOffset]$initial.LastSuccess.until)
            $result.RuleGaps.CandidateId | Should -BeExactly $saved.Id
            $result.RuleGaps.Reason | Should -BeExactly 'invalid-existing-task'
            $result.RuleTasks.CandidateId | Should -BeExactly $sibling.Id
            $result.RuleTasks.Status | Should -BeExactly created
            $result.Records.CandidateId | Should -BeExactly $sibling.Id
            $result.Records.Status | Should -BeExactly 'needs-topic'
            $checkpoint = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') -Raw |
                ConvertFrom-Json -AsHashtable
            $checkpoint.lastAttempt.status | Should -BeExactly incomplete
            ([DateTimeOffset]$checkpoint.lastSuccess.until) | Should -Be ([DateTimeOffset]$initial.LastSuccess.until)
            @($checkpoint.revisions.Keys) | Should -BeExactly $sibling.Id
        }
        finally { $lock.Dispose() }

        $retry = New-MeetingRuleVisit $job @($first, $second)
        $retry.Evidence.Candidates.Id | Should -BeExactly $saved.Id
        $completed = Complete-FixtureRuleVisit $job $retry @($outcome)
        $completed.Status | Should -BeExactly complete
        $completed.RuleTasks.Status | Should -BeExactly existing
        ([DateTimeOffset]$completed.LastSuccess.until) | Should -Be ([DateTimeOffset]$job.SyncAt)
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) | Should -BeExactly $before
    }

    It 'test:PersonalWiki.MeetingRuleEncoding refuses damaged bytes anywhere in an existing match and preserves valid encoded edits' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $outcomes = @((New-FixtureRuleOutcome $visit.Evidence.Candidates[0] $rule $ruleFixture.matchReason))
        $json = ConvertTo-Json -InputObject $outcomes -Compress
        $receipt = $visit.Receipt
        $seed = & $wiki -Action CompleteScheduledSync @job @receipt -MeetingRuleResultsJson $json -RoutingJson '[]'
        $seed.RuleTasks.Status | Should -BeExactly created
        $path = $seed.RuleTasks[0].Path
        $utf8 = [Text.UTF8Encoding]::new($false, $true)
        $utf8Bom = [Text.UTF8Encoding]::new($true, $true)
        $utf16 = [Text.UnicodeEncoding]::new($false, $true, $true)
        $original = [IO.File]::ReadAllText($path, $utf8)
        $tail = $original + ('x' * 4096)
        foreach ($format in $utf8, $utf8Bom, $utf16) {
            $bad = [byte[]]($format.GetPreamble() + $format.GetBytes($tail) + 0xFF)
            [IO.File]::WriteAllBytes($path, $bad)
            $retry = Complete-FixtureRuleVisit $job (New-MeetingRuleVisit $job) $outcomes
            $retry.Status | Should -BeExactly incomplete -Because "$($format.WebName), preamble length $($format.GetPreamble().Length)"
            $retry.RuleGaps.Reason | Should -BeExactly 'invalid-existing-task'
            $retry.LastSuccess | Should -BeNullOrEmpty
            $retry.Records.Count | Should -Be 0
            $retry.RuleTasks.Count | Should -Be 0
            [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) | Should -BeExactly ([Convert]::ToBase64String($bad))
        }

        $replacement = [char]0xFFFD
        $accent = [char]0x00E9
        $globe = [char]::ConvertFromUtf32(0x1F30D)
        $edited = $original.Replace($ruleFixture.matchReason, "Reviewed $accent / $globe / $replacement").
            Replace("`n- [ ] ", "`n- [x] ").Replace("`n", "`r`n")
        $formats = @(
            $utf8
            $utf8Bom
            $utf16
            [Text.UnicodeEncoding]::new($true, $true, $true)
            [Text.UTF32Encoding]::new($false, $true, $true)
            [Text.UTF32Encoding]::new($true, $true, $true)
        )
        foreach ($format in $formats) {
            $bytes = [byte[]]($format.GetPreamble() + $format.GetBytes($edited))
            [IO.File]::WriteAllBytes($path, $bytes)
            $receipt = (New-MeetingRuleVisit $job).Receipt
            $replayed = & $wiki -Action CompleteScheduledSync @job @receipt -MeetingRuleResultsJson $json -RoutingJson '[]'
            $replayed.RuleGaps.Count | Should -Be 0 -Because $format.WebName
            $replayed.RuleTasks.Status | Should -BeExactly existing
            [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) | Should -BeExactly ([Convert]::ToBase64String($bytes))
        }
    }

    It 'test:PersonalWiki.MeetingRuleTask neither uses a rule without opt-in nor settles an eligible occurrence with a misbound match' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = @{
            VaultKey = (& $wiki -Action ShowConfig).VaultKey; Title = $ruleFixture.name; RulePrompt = $ruleFixture.prompt
        }
        $preview = & $wiki -Action PreviewMeetingRule @rule
        $saved = & $wiki -Action AddMeetingRule @rule -ExpectedInputId $preview.InputId -Confirmed
        $job = New-SyncArguments $work '2025-11-01T14:00:00-07:00'
        $ordinary = New-MeetingRuleVisit $job
        $ordinary.Evidence.PSObject.Properties.Name | Should -Not -Contain MeetingRules
        $ordinaryReceipt = $ordinary.Receipt
        { & $wiki -Action CompleteScheduledSync @job @ordinaryReceipt -RoutingJson '[]' -MeetingRuleResultsJson '[]' } |
            Should -Throw '*opted-in transcript visit*'

        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job.MeetingRulesApproved = $true
        $visit = New-MeetingRuleVisit $job
        $receipt = $visit.Receipt
        $candidate = $visit.Evidence.Candidates[0]
        $routing = ConvertTo-Json -InputObject @(@{
                id = $candidate.Id; topicId = $topic.Id; draft = $meetingFixture.draft
            }) -Depth 8 -Compress
        foreach ($field in 'eventId', 'onlineMeetingId', 'artifactId') {
            $outcome = New-FixtureRuleOutcome $candidate $saved $ruleFixture.matchReason
            # Soft hyphen is ignored by linguistic comparison, but changes the opaque ID.
            $outcome[$field] += [char]0x00AD
            $resultJson = ConvertTo-Json -InputObject @($outcome) -Compress
            $result = & $wiki -Action CompleteScheduledSync @job @receipt -MeetingRuleResultsJson $resultJson -RoutingJson $routing
            $result.Status | Should -BeExactly incomplete
            $result.LastSuccess | Should -BeNullOrEmpty
            $result.RuleGaps[0].Reason | Should -BeExactly 'identity-mismatch' -Because $field
            $result.Records.Count | Should -Be 0
            $result.RuleTasks.Count | Should -Be 0
            Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
            $visit = New-MeetingRuleVisit $job
            $visit.Evidence.Candidates.Id | Should -BeExactly $candidate.Id
            $receipt = $visit.Receipt
        }
    }

    It 'test:PersonalWiki.MeetingRuleLifecycle matches enabled rules and preserves existing tasks through rename and pause or resume' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        (& $wiki -Action ListMeetingRules -VaultKey $key).Rules.Count | Should -Be 0
        $primary = Add-FixtureMeetingRule $key $ruleFixture.name
        $nearSelector = $primary.RuleId + [char]0x00AD
        { & $wiki -Action PreviewMeetingRule -VaultKey $key -RuleChange Edit -RuleId $nearSelector `
                -Title 'Wrong selector' -RulePrompt $ruleFixture.prompt } | Should -Throw '*existing meeting rule ID*'
        $secondaryArgs = @{
            VaultKey = $key; Title = "  Cold-weather  $([char]0x00A0) work  "
            RulePrompt = "  Identify the effects of cold weather.`nPreserve this spacing.  "
        }
        $secondaryPreview = & $wiki -Action PreviewMeetingRule @secondaryArgs
        $secondaryPreview.Name | Should -BeExactly 'Cold-weather work'
        $secondaryPreview.Prompt | Should -BeExactly $secondaryArgs.RulePrompt
        $secondary = & $wiki -Action AddMeetingRule -VaultKey $key -Title $secondaryPreview.Name `
            -RulePrompt $secondaryPreview.Prompt -ExpectedInputId $secondaryPreview.InputId -Confirmed
        $secondary.Name | Should -BeExactly $secondaryPreview.Name
        $secondaryArgs.Title = 'cold-weather work'
        { & $wiki -Action PreviewMeetingRule @secondaryArgs } | Should -Throw '*with that name already exists*'
        $settings = Get-Content -LiteralPath $secondaryPreview.SettingsPath -Raw | ConvertFrom-Json -AsHashtable
        ($settings | Where-Object id -CEQ $secondary.RuleId).name | Should -BeExactly $secondaryPreview.Name
        ($settings | Where-Object id -CEQ $secondary.RuleId).prompt | Should -BeExactly $secondaryArgs.RulePrompt
        $isoName = '2025-11-01T11:12:13.1234567-07:00'
        $isoPrompt = '2025-11-02T12:34:56Z'
        $unrelated = Add-FixtureMeetingRule $key $isoName $isoPrompt
        $inactive = Add-FixtureMeetingRule $key 'Paused reminders'
        $pause = & $wiki -Action PreviewMeetingRule -RuleChange Pause -VaultKey $key -RuleId $inactive.RuleId
        $null = & $wiki -Action PauseMeetingRule -VaultKey $key -RuleId $pause.RuleId -ExpectedInputId $pause.InputId -Confirmed
        $rules = (& $wiki -Action ListMeetingRules -VaultKey $key).Rules
        $rules.Count | Should -Be 4
        ($rules | Where-Object id -CEQ $inactive.RuleId).paused | Should -BeTrue
        $listed = $rules | Where-Object id -CEQ $unrelated.RuleId
        $listed.name | Should -BeExactly $isoName
        $listed.prompt | Should -BeExactly $isoPrompt

        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $visit.Prepared.UseMeetingRules | Should -BeTrue
        $visit.Evidence.MeetingRules.Count | Should -Be 3
        $visit.Evidence.MeetingRules.Id | Should -Not -Contain $inactive.RuleId
        $admitted = $visit.Evidence.MeetingRules | Where-Object Id -CEQ $unrelated.RuleId
        $admitted.Name | Should -BeExactly $isoName
        $admitted.Prompt | Should -BeExactly $isoPrompt
        ($visit.Evidence.MeetingRules | Where-Object Id -CEQ $secondary.RuleId).Name | Should -BeExactly $secondaryPreview.Name
        $candidate = $visit.Evidence.Candidates[0]
        $first = Complete-FixtureRuleVisit $job $visit @(
            (New-FixtureRuleOutcome $candidate $primary $ruleFixture.matchReason)
            (New-FixtureRuleOutcome $candidate $secondary 'Cold conditions may change the observed measurements.')
            (New-FixtureRuleOutcome $candidate $unrelated)
        )
        $first.Status | Should -BeExactly complete
        $first.RuleTasks.Count | Should -Be 2
        $secondaryTask = ($first.RuleTasks | Where-Object RuleId -CEQ $secondary.RuleId).Path
        Get-Content -LiteralPath $secondaryTask -TotalCount 1 | Should -BeExactly "# Meeting rule: $($secondaryPreview.Name)"
        $completedSecondary = (Get-Content -LiteralPath $secondaryTask -Raw).Replace('- [ ] Review meeting match:', '- [x] Reviewed:')
        Set-Content -LiteralPath $secondaryTask -Value $completedSecondary -NoNewline
        $secondaryBytes = [Convert]::ToBase64String([IO.File]::ReadAllBytes($secondaryTask))
        $taskPath = ($first.RuleTasks | Where-Object RuleId -CEQ $primary.RuleId).Path
        $original = Get-Content -LiteralPath $taskPath -Raw
        $edited = $original.Replace('- [ ] Review meeting match:', '- [x] Reviewed:') + "`nLocal notes stay intact.`n"
        Set-Content -LiteralPath $taskPath -Value $edited -NoNewline
        $editedBytes = [Convert]::ToBase64String([IO.File]::ReadAllBytes($taskPath))

        $job.SyncAt = '2025-11-01T18:00:00-07:00'
        $unchanged = New-MeetingRuleVisit $job
        $unchanged.Evidence.Coverage.UnchangedReview | Should -Be 1
        $unchanged.Evidence.Candidates.Count | Should -Be 0
        $pausePrimary = & $wiki -Action PreviewMeetingRule -RuleChange Pause -VaultKey $key -RuleId $primary.RuleId
        $null = & $wiki -Action PauseMeetingRule -VaultKey $key -RuleId $primary.RuleId -ExpectedInputId $pausePrimary.InputId -Confirmed
        $staleResume = & $wiki -Action PreviewMeetingRule -RuleChange Resume -VaultKey $key -RuleId $primary.RuleId
        $edit = @{ VaultKey = $key; RuleId = $primary.RuleId; Title = 'Reliability follow-ups'; RulePrompt = $ruleFixture.prompt }
        $preview = & $wiki -Action PreviewMeetingRule @edit -RuleChange Edit
        $renamed = & $wiki -Action EditMeetingRule @edit -ExpectedInputId $preview.InputId -Confirmed
        $renamed.RuleId | Should -BeExactly $primary.RuleId
        $renamed.Paused | Should -BeTrue
        { & $wiki -Action ResumeMeetingRule -VaultKey $key -RuleId $primary.RuleId -ExpectedInputId $staleResume.InputId -Confirmed } |
            Should -Throw '*differs from the preview*'
        $resume = & $wiki -Action PreviewMeetingRule -RuleChange Resume -VaultKey $key -RuleId $primary.RuleId
        $resumed = & $wiki -Action ResumeMeetingRule -VaultKey $key -RuleId $primary.RuleId -ExpectedInputId $resume.InputId -Confirmed
        $resumed.RuleId | Should -BeExactly $primary.RuleId
        $resumed.Paused | Should -BeFalse

        $originalOccurrence = $scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId
        $visit = New-MeetingRuleVisit $job @($originalOccurrence, $ruleFixture.nextOccurrence)
        $visit.Evidence.MeetingRules.Id | Should -Contain $primary.RuleId
        $retry = Complete-FixtureRuleVisit $job $visit @(foreach ($item in $visit.Evidence.Candidates) {
            New-FixtureRuleOutcome $item $resumed $ruleFixture.matchReason
            New-FixtureRuleOutcome $item $secondary
            New-FixtureRuleOutcome $item $unrelated
        })
        $retry.Status | Should -BeExactly complete
        $retry.RuleTasks.Count | Should -Be 2
        $existing = $retry.RuleTasks | Where-Object Status -CEQ existing
        $existing.Path | Should -BeExactly $taskPath
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($taskPath)) | Should -BeExactly $editedBytes
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($secondaryTask)) | Should -BeExactly $secondaryBytes
        Get-Content -LiteralPath $taskPath -Raw | Should -Match '(?m)^# Meeting rule: Instrument reliability$'
        $created = $retry.RuleTasks | Where-Object Status -CEQ created
        Get-Content -LiteralPath $created.Path -Raw | Should -Match '(?m)^# Meeting rule: Reliability follow-ups$'
        @(Get-ChildItem -LiteralPath (Join-Path $work.VaultRoot 'tasks') -Filter 'meeting-rule-*.md').Count | Should -Be 3
    }

    It 'test:PersonalWiki.MeetingRuleLifecycle preserves colliding legacy labels and stable IDs without allowing a new duplicate' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $argsForRule = @{ VaultKey = $key; Title = 'Shared label'; RulePrompt = $ruleFixture.prompt }
        $preview = & $wiki -Action PreviewMeetingRule @argsForRule
        $legacy = @(
            @{ id = 'a' * 32; name = 'Shared  label'; prompt = ' Legacy prompt. '; paused = $false }
            @{ id = 'b' * 32; name = 'Shared label'; prompt = 'Other prompt.'; paused = $false }
        )
        Set-Content -LiteralPath $preview.SettingsPath -Value (ConvertTo-Json -InputObject $legacy -Compress)
        $listed = (& $wiki -Action ListMeetingRules -VaultKey $key).Rules
        $listed.id | Should -Be $legacy.id
        $listed.name | Should -Be @('Shared label', 'Shared label')
        { & $wiki -Action PreviewMeetingRule @argsForRule } | Should -Throw '*with that name already exists*'

        $pause = & $wiki -Action PreviewMeetingRule -RuleChange Pause -VaultKey $key -RuleId $legacy[0].id
        $pause.Name | Should -BeExactly 'Shared label'
        $pause.Prompt | Should -BeExactly $legacy[0].prompt
        $saved = & $wiki -Action PauseMeetingRule -VaultKey $key -RuleId $pause.RuleId -ExpectedInputId $pause.InputId -Confirmed
        $saved.RuleId | Should -BeExactly $legacy[0].id
        $saved.Name | Should -BeExactly $pause.Name
        $after = Get-Content -LiteralPath $preview.SettingsPath -Raw | ConvertFrom-Json -AsHashtable
        ($after | Where-Object id -CEQ $pause.RuleId).name | Should -BeExactly $legacy[0].name
        (& $wiki -Action ListMeetingRules -VaultKey $key).Rules.Count | Should -Be 2
    }

    It 'test:PersonalWiki.MeetingRuleSettingsLimit round-trips ten maximum Unicode rules within the UTF-8 settings cap' {
        $null = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $name = [string][char]0x754C * 79
        $prompt = [string][char]0x2028 * 1199
        $invalid = [string][char]0xD800
        { & $wiki -Action PreviewMeetingRule -VaultKey $key -Title "$name$invalid" -RulePrompt 'Prompt' } |
            Should -Throw '*valid UTF-8*'
        { & $wiki -Action PreviewMeetingRule -VaultKey $key -Title 'Valid' -RulePrompt "Prompt$invalid" } |
            Should -Throw '*valid UTF-8*'

        $byId = @{}
        foreach ($i in 0..9) {
            $inputRule = @{ VaultKey = $key; Title = "$name$i"; RulePrompt = "$prompt$i" }
            $preview = & $wiki -Action PreviewMeetingRule @inputRule
            $saved = & $wiki -Action AddMeetingRule @inputRule -ExpectedInputId $preview.InputId -Confirmed
            $byId[$saved.RuleId] = $inputRule
        }
        $utf8 = [Text.UTF8Encoding]::new($false, $true)
        $bytes = [IO.File]::ReadAllBytes($preview.SettingsPath)
        $bytes.Length | Should -BeGreaterThan 64KB
        $bytes.Length | Should -BeLessOrEqual 80KB
        $raw = $utf8.GetString($bytes)
        $raw.EndsWith("`n", [StringComparison]::Ordinal) | Should -BeTrue
        $rules = (& $wiki -Action ListMeetingRules -VaultKey $key).Rules
        $rules.Count | Should -Be 10
        foreach ($rule in $rules) {
            $expected = $byId[$rule.id]
            [string]::Equals($rule.name, $expected.Title, [StringComparison]::Ordinal) | Should -BeTrue
            [string]::Equals($rule.prompt, $expected.RulePrompt, [StringComparison]::Ordinal) | Should -BeTrue
        }
        { & $wiki -Action PreviewMeetingRule -VaultKey $key -Title 'Eleventh' -RulePrompt 'Prompt' } |
            Should -Throw '*already has 10 meeting rules*'
        [IO.File]::WriteAllText($preview.SettingsPath, ($raw + (' ' * (80KB + 1 - $bytes.Length))), $utf8)
        { & $wiki -Action ListMeetingRules -VaultKey $key } | Should -Throw '*80 KiB UTF-8 limit*'
    }

    It 'test:PersonalWiki.MeetingRuleLifecycle reuses unchanged pending-topic evidence when rules are inactive' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $rule = Add-FixtureMeetingRule $key $ruleFixture.name
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $visit = New-MeetingRuleVisit $job
        $candidate = $visit.Evidence.Candidates[0]
        (Complete-FixtureRuleVisit $job $visit @((New-FixtureRuleOutcome $candidate $rule))).Records[0].Status |
            Should -BeExactly 'needs-topic'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        $statePath = Join-Path $work.VaultRoot 'meeting-sync.json'
        $savedRevision = (Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable).revisions[$candidate.Id]
        $savedRevision | Should -Match '\Anone:[a-f0-9]{64}:[a-f0-9]{64}\z'
        $ordinary = $job.Clone()
        $ordinary.Remove('MeetingRulesApproved')
        $noRead = { throw 'Reusing unchanged evidence must not dispatch an artifact read.' }
        $withoutOptIn = New-MeetingRuleVisit $ordinary -Observe $noRead
        $withoutOptIn.Evidence.Coverage.UnchangedReview | Should -Be 1
        (Complete-FixtureRuleVisit $ordinary $withoutOptIn).Status | Should -BeExactly complete

        $pause = & $wiki -Action PreviewMeetingRule -RuleChange Pause -VaultKey $key -RuleId $rule.RuleId
        $null = & $wiki -Action PauseMeetingRule -VaultKey $key -RuleId $pause.RuleId -ExpectedInputId $pause.InputId -Confirmed
        $paused = New-MeetingRuleVisit $job -Observe $noRead
        $paused.Evidence.Coverage.UnchangedReview | Should -Be 1
        (Complete-FixtureRuleVisit $job $paused).Status | Should -BeExactly complete
        (Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable).revisions[$candidate.Id] |
            Should -BeExactly $savedRevision

        $changed = ($scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId).Clone()
        $changed.evidenceRevision = 'new-provider-revision'
        (New-MeetingRuleVisit $job @($changed)).Evidence.Candidates.Id | Should -BeExactly $candidate.Id

        $manual = New-WorkArguments $work
        $manual.ExpectedWindowId = (& $wiki -Action PrepareWorkIntake @manual).WindowId
        $manual.CalendarJson = $visit.Receipt.CalendarJson
        $manual.ObservationJson = '[{"eventId":"calendar-confirmed","status":"denied"}]'
        $null = & $wiki -Action ReceiveWorkIntake @manual
        (New-MeetingRuleVisit $job).Evidence.Candidates.Id | Should -BeExactly $candidate.Id
        $manual.ObservationJson = $visit.Receipt.ObservationJson
        $null = & $wiki -Action ReceiveWorkIntake @manual
        $pwsh = (Get-Process -Id $PID).Path
        $review = '{"view":"review"}' | & $pwsh -NoProfile -File $wiki -Action WikiOverview | ConvertFrom-Json
        $row = $review.Data.Rows | Where-Object Id -CEQ $candidate.Id
        $row.CanChooseTopic | Should -BeTrue
        $pick = @{
            view = 'decide'; vaultKey = $key; recordId = $row.Id; revision = $row.Revision; decision = 'topic'; topicId = $topic.Id
        } | ConvertTo-Json -Compress
        $saved = $pick | & $pwsh -NoProfile -File $wiki -Action WikiOverview | ConvertFrom-Json
        $saved.Data.Status | Should -BeExactly saved
        (New-MeetingRuleVisit $job).Evidence.Candidates.SelectedTopicId | Should -BeExactly $topic.Id
    }

    It 'test:PersonalWiki.MeetingRuleAdmission rejects stale approval receipts and keeps paused or recap-only jobs out of classification' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $rule = Add-FixtureMeetingRule $key $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $recapOnly = $job.Clone()
        $recapOnly.ApprovedArtifactKinds = @('aiInsight')
        { & $wiki -Action PrepareScheduledSync @recapOnly } | Should -Throw '*approved transcript capability*'
        $unapproved = $job.Clone()
        $unapproved.Remove('WorkScopeApproved')
        { & $wiki -Action PrepareScheduledSync @unapproved } | Should -Throw '*requires explicit approved*'

        $visit = New-MeetingRuleVisit $job
        $receipt = $visit.Receipt
        $outcome = New-FixtureRuleOutcome $visit.Evidence.Candidates[0] $rule $ruleFixture.matchReason
        $json = ConvertTo-Json -InputObject $outcome -Compress
        foreach ($prefix in '"status":"no-match",', '"ignored":{"nested":1,"\u006eested":2},') {
            $duplicate = '[{' + $prefix + $json.Substring(1) + ']'
            { & $wiki -Action CompleteScheduledSync @job @receipt -RoutingJson '[]' -MeetingRuleResultsJson $duplicate } |
                Should -Throw '*already exists in the current JSON object*'
        }
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') | Should -BeFalse
        $change = @{ VaultKey = $key; RuleId = $rule.RuleId; Title = 'Changed rule'; RulePrompt = $ruleFixture.prompt }
        $edit = & $wiki -Action PreviewMeetingRule @change -RuleChange Edit
        $pause = & $wiki -Action PreviewMeetingRule -RuleChange Pause -VaultKey $key -RuleId $rule.RuleId
        $null = & $wiki -Action PauseMeetingRule -VaultKey $key -RuleId $pause.RuleId -ExpectedInputId $pause.InputId -Confirmed
        { & $wiki -Action EditMeetingRule @change -ExpectedInputId $edit.InputId -Confirmed } |
            Should -Throw '*differs from the preview*'
        { Complete-FixtureRuleVisit $job $visit @($outcome) } | Should -Throw '*rule settings changed*'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        (& $wiki -Action PrepareScheduledSync @job).PSObject.Properties.Name | Should -Not -Contain UseMeetingRules

        $recapOnly.Remove('MeetingRulesApproved')
        $ordinary = New-MeetingRuleVisit $recapOnly -Observe {
            param($Occurrence)
            $observation = New-RuleFixtureObservation $Occurrence
            $observation.artifactKind = 'aiInsight'
            return $observation
        }
        $ordinary.Prepared.PSObject.Properties.Name | Should -Not -Contain UseMeetingRules
        $ordinary.Evidence.PSObject.Properties.Name | Should -Not -Contain MeetingRules
        $result = Complete-FixtureRuleVisit $recapOnly $ordinary
        $result.Status | Should -BeExactly complete
        $result.Records[0].Status | Should -BeExactly 'needs-topic'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
    }

    It 'test:PersonalWiki.MeetingRuleAdmission refuses duplicate provider and routing fields before any scheduled writes' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $artifactId = '2025-11-01T11:12:13.1234567-07:00'
        $visit = New-MeetingRuleVisit $job -Observe {
            param($Occurrence)
            $observation = New-RuleFixtureObservation $Occurrence
            $observation.artifactId = $artifactId
            return $observation
        }
        $candidate = $visit.Evidence.Candidates[0]
        $candidate.Artifact.Id | Should -BeExactly $artifactId
        $receipt = $visit.Receipt
        $draft = $meetingFixture.draft | ConvertTo-Json -Depth 10 | ConvertFrom-Json -AsHashtable
        $draft.artifactId = $artifactId
        $routes = @(@{ id = $candidate.Id; topicId = $topic.Id; draft = $draft })
        $routing = ConvertTo-Json -InputObject $routes -Depth 10 -Compress
        $outcomes = @((New-FixtureRuleOutcome $candidate $rule $ruleFixture.matchReason))
        $resultJson = ConvertTo-Json -InputObject $outcomes -Compress
        $duplicate = '*already exists in the current JSON object*'

        $badCalendar = '{"status":"denied",' + $receipt.CalendarJson.Substring(1)
        { & $wiki -Action ScreenScheduledCalendar @job -ExpectedWindowId $receipt.ExpectedWindowId -CalendarJson $badCalendar } |
            Should -Throw $duplicate
        $replay = $receipt.Clone()
        $replay.CalendarJson = $badCalendar
        { & $wiki -Action CompleteScheduledSync @job @replay -RoutingJson $routing -MeetingRuleResultsJson $resultJson } |
            Should -Throw $duplicate

        foreach ($badObservation in @(
                '[{"status":"denied",' + $receipt.ObservationJson.Substring(2)
                $receipt.ObservationJson.Replace('"joined":true', '"joined":false,"\u006aoined":true')
            )) {
            { & $wiki -Action InspectScheduledEvidence @job -ExpectedWindowId $receipt.ExpectedWindowId `
                    -CalendarJson $receipt.CalendarJson -ObservationJson $badObservation } | Should -Throw $duplicate
            $replay.ObservationJson = $badObservation
            $replay.CalendarJson = $receipt.CalendarJson
            { & $wiki -Action CompleteScheduledSync @job @replay -RoutingJson $routing -MeetingRuleResultsJson $resultJson } |
                Should -Throw $duplicate
        }
        $badRoute = '[{"topicId":null,' + $routing.Substring(2)
        { & $wiki -Action CompleteScheduledSync @job @receipt -RoutingJson $badRoute -MeetingRuleResultsJson $resultJson } |
            Should -Throw $duplicate
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-sync.json') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'tasks') | Should -BeFalse
        @(Get-ChildItem -LiteralPath $work.VaultRoot -Recurse -Filter 'meeting-*.md').Count | Should -Be 0

        $result = Complete-FixtureRuleVisit $job $visit $outcomes $routes
        $result.Status | Should -BeExactly complete
        $result.RuleTasks[0].Status | Should -BeExactly created
        $result.Records[0].Status | Should -BeExactly filed
        $result.LastSuccess.status | Should -BeExactly complete
    }

    It 'test:PersonalWiki.MeetingRuleAdmission keeps gaps incomplete without discarding valid outcomes for another occurrence' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $key = (& $wiki -Action ShowConfig).VaultKey
        $firstRule = Add-FixtureMeetingRule $key $ruleFixture.name
        $secondRule = Add-FixtureMeetingRule $key 'Additional measurements'
        $topic = & $wiki -Action NewTopic -Title $meetingFixture.topic
        $job = (New-SyncArguments $work '2025-11-01T18:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $original = ($scheduleFixture.occurrences | Where-Object id -CEQ $ruleFixture.eventId).Clone()
        $original.start = '2025-11-01T14:00:00-07:00'
        $original.end = '2025-11-01T14:50:00-07:00'
        $denied = ($scheduleFixture.occurrences | Where-Object id -CEQ 'sync-pending').Clone()
        $denied.start = '2025-11-01T16:00:00-07:00'
        $denied.end = '2025-11-01T16:30:00-07:00'
        $recap = ($scheduleFixture.occurrences | Where-Object id -CEQ 'sync-selected').Clone()
        $recap.start = '2025-11-01T17:00:00-07:00'
        $recap.end = '2025-11-01T17:30:00-07:00'
        $visit = New-MeetingRuleVisit $job @($original, $denied, $recap, $ruleFixture.nextOccurrence) {
            param($Occurrence)
            if ($Occurrence.EventId -ceq $denied.id) { return @{ eventId = $Occurrence.EventId; status = 'denied' } }
            $observation = New-RuleFixtureObservation $Occurrence
            if ($Occurrence.EventId -ceq $recap.id) { $observation.artifactKind = 'aiInsight' }
            return $observation
        }
        $candidates = @{}
        foreach ($candidate in $visit.Evidence.Candidates) { $candidates[$candidate.EventId] = $candidate }
        $incomplete = $candidates[$original.id]
        $valid = $candidates[$ruleFixture.nextOccurrence.id]
        $result = Complete-FixtureRuleVisit $job $visit @(
            (New-FixtureRuleOutcome $incomplete $firstRule $ruleFixture.matchReason)
            (New-FixtureRuleOutcome $valid $firstRule $ruleFixture.matchReason)
            (New-FixtureRuleOutcome $valid $secondRule)
        ) @(
            @{ id = $incomplete.Id; topicId = $topic.Id; draft = $meetingFixture.draft }
            @{ id = $valid.Id; topicId = $null }
        )
        $result.Status | Should -BeExactly incomplete
        $result.LastSuccess | Should -BeNullOrEmpty
        $result.BlockedArtifacts.ArtifactStatus | Should -BeExactly denied
        ($result.RuleGaps | Where-Object CandidateId -CEQ $incomplete.Id).Reason | Should -BeExactly 'missing-result'
        ($result.RuleGaps | Where-Object CandidateId -CEQ $candidates[$recap.id].Id).Reason | Should -BeExactly 'transcript-required'
        $result.RuleTasks.Count | Should -Be 1
        $result.RuleTasks[0].CandidateId | Should -BeExactly $valid.Id
        $result.Records.Count | Should -Be 1
        $result.Records[0].CandidateId | Should -BeExactly $valid.Id
        $retry = New-MeetingRuleVisit $job @($original, $ruleFixture.nextOccurrence)
        $retry.Evidence.Candidates.EventId | Should -BeExactly $original.id
    }

    It 'test:PersonalWiki.MeetingRuleAdmission keeps available transcripts with misbound or untyped attendance pending' {
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $rule = Add-FixtureMeetingRule (& $wiki -Action ShowConfig).VaultKey $ruleFixture.name
        $job = (New-SyncArguments $work '2025-11-01T14:00:00-07:00') + @{ MeetingRulesApproved = $true }
        $events = @($scheduleFixture.occurrences | ForEach-Object { $_.Clone() })
        $events[2].id = '123'
        $events += @(foreach ($id in 'array-joined', 'array-absent', 'near-kind') {
            $event = $events[0].Clone()
            $event.id = $id
            $event
        })
        $visit = New-MeetingRuleVisit $job $events {
            param($Occurrence)
            $observation = New-RuleFixtureObservation $Occurrence
            switch ($Occurrence.EventId) {
                'calendar-confirmed' { $observation.attendance.eventId += [char]0x00AD }
                'sync-pending' {
                    $observation.attendance.accountId += [char]0x00AD
                    $observation.attendance.joined = $false
                }
                '123' { $observation.attendance.eventId = 123 }
                'sync-selected' { $observation.attendance.joined = $false }
                'array-joined' { $observation.attendance.kind = @('invitation', 'transcript-participation') }
                'array-absent' {
                    $observation.attendance.kind = @('organizer-report')
                    $observation.attendance.joined = $false
                }
                'near-kind' { $observation.attendance.kind += [char]0x00AD }
            }
            return $observation
        }
        $candidates = $visit.Evidence.Candidates
        $pending = @($candidates | Where-Object State -CEQ 'review')
        $pending.EventId | Should -Be @('array-absent', 'array-joined', 'calendar-confirmed', 'near-kind', 'sync-pending', '123')
        $pending.Attendance | Should -Be (@('unknown') * 6)
        $pending.ArtifactStatus | Should -Be (@('available') * 6)
        ($candidates | Where-Object EventId -CEQ 'sync-selected').State | Should -BeExactly 'not-attended'
        $exact = $candidates | Where-Object State -CEQ 'eligible'
        $exact.EventId | Should -BeExactly 'sync-unversioned'
        $exact.Attendance | Should -BeExactly confirmed
        $misbound = $pending[0]
        $misboundOutcome = New-FixtureRuleOutcome $misbound $rule $ruleFixture.matchReason
        { Complete-FixtureRuleVisit $job $visit @($misboundOutcome) } | Should -Throw '*must identify eligible occurrences*'
        { Complete-FixtureRuleVisit $job $visit -Routes @(@{ id = $misbound.Id; topicId = $null }) } |
            Should -Throw '*must identify unique eligible candidates*'

        $receipt = $visit.Receipt
        foreach ($field in 'status', 'artifactKind') {
            $observations = $receipt.ObservationJson | ConvertFrom-Json -AsHashtable -NoEnumerate
            $observations[0][$field] = @($observations[0][$field])
            $malformedJson = ConvertTo-Json -InputObject $observations -Depth 10 -Compress
            { & $wiki -Action InspectScheduledEvidence @job -ExpectedWindowId $receipt.ExpectedWindowId `
                    -CalendarJson $receipt.CalendarJson -ObservationJson $malformedJson } |
                Should -Throw $(if ($field -ceq 'status') { '*actual access status*' } else { '*exact transcript or AI insight identity*' })
        }

        $result = Complete-FixtureRuleVisit $job $visit @((New-FixtureRuleOutcome $exact $rule $ruleFixture.matchReason))
        $result.PendingAttendance | Should -Be 6
        $result.RuleTasks.CandidateId | Should -BeExactly $exact.Id
        $result.Records.CandidateId | Should -BeExactly $exact.Id
        $queue = Get-Content -LiteralPath (Join-Path $work.VaultRoot 'meeting-review.json') -Raw | ConvertFrom-Json -AsHashtable
        foreach ($candidate in $pending) { $queue[$candidate.Id].disposition | Should -BeExactly pending }
    }

    It 'test:PersonalWiki.MorningBrief groups open tasks by the named local date and includes the full Monday to Sunday week' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $tasks = Join-Path $personal.VaultRoot 'tasks'
        [void][IO.Directory]::CreateDirectory($tasks)
        $list = Join-Path $tasks 'my tasks.md'
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'fixtures\PersonalWikiTasks.md') -Destination $list
        $original = Get-Content -LiteralPath $list -Raw

        $instant = '2025-11-07T04:30:00Z'
        $thursday = & $wiki -Action ListTasks -TimeZone 'America/Los_Angeles' -AsOf $instant
        $thursday.AsOf | Should -BeExactly '2025-11-06'
        $thursday.Through | Should -BeExactly '2025-11-09'
        ($thursday.Overdue.Text -join ',') | Should -BeExactly 'Reserve a storage shelf'
        ($thursday.Today.Text -join ',') | Should -BeExactly 'Sort the cables'
        ($thursday.LaterThisWeek.Text -join ',') | Should -BeExactly 'Label the bins,Check the camera,Return the camera'
        ($thursday.Undated.Text -join ',') | Should -BeExactly 'Collect the spare adapters'
        $thursday.Today[0].Path | Should -BeExactly $list
        $thursday.Today[0].Line | Should -Be 4

        $friday = & $wiki -Action ListTasks -TimeZone UTC -AsOf $instant
        $friday.AsOf | Should -BeExactly '2025-11-07'
        ($friday.Overdue.Text -join ',') | Should -BeExactly 'Reserve a storage shelf,Sort the cables'
        ($friday.Today.Text -join ',') | Should -BeExactly 'Label the bins'
        ($friday.LaterThisWeek.Text -join ',') | Should -BeExactly 'Check the camera,Return the camera'
        $sunday = & $wiki -Action ListTasks -TimeZone 'America/Los_Angeles' -AsOf '2025-11-09'
        $sunday.Through | Should -BeExactly '2025-11-09'
        $sunday.Today.Text | Should -BeExactly 'Return the camera'
        $sunday.LaterThisWeek.Count | Should -Be 0
        $monday = & $wiki -Action ListTasks -TimeZone 'America/Los_Angeles' -AsOf '2025-11-10'
        $monday.Through | Should -BeExactly '2025-11-16'
        $monday.Today.Text | Should -BeExactly 'Plan Monday cleanup'
        Get-Content -LiteralPath $list -Raw | Should -BeExactly $original
        Test-Path -LiteralPath (Join-Path $personal.VaultRoot 'briefs') | Should -BeFalse
    }

    It 'test:PersonalWiki.MorningBrief refreshes one dated snapshot from canonical meeting tasks in the approved work vault' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $work = Select-WorkWiki (Join-Path $profile 'work')
        $approval = New-WorkArguments $work
        $topic = & $wiki -Action NewTopic -Scope Work @approval -Title $meetingFixture.topic
        $meeting = New-MeetingArguments $work
        $intake = & $wiki -Action ReceiveWorkIntake @meeting
        $eligible = $intake.Candidates | Where-Object EventId -EQ 'calendar-confirmed'
        $records = & $wiki -Action WriteMeetingRecords @meeting -CandidateId $eligible.Id -TopicId $topic.Id `
            -RecordJson (ConvertTo-Json -InputObject $meetingFixture.draft -Depth 8 -Compress)
        $taskPath = $records.TasksPath
        $before = Get-Content -LiteralPath $taskPath -Raw
        $clock = '2025-11-07T16:00:00Z'
        { & $wiki -Action WriteMorningBrief -Scope Work -TimeZone 'America/Los_Angeles' -AsOf $clock } |
            Should -Throw '*not the approved morning brief destination*'

        $first = & $wiki -Action WriteMorningBrief -Scope Work @approval -AsOf $clock
        $first.AsOf | Should -BeExactly '2025-11-07'
        $first.GeneratedAt | Should -Match '^2025-11-07T08:00:00.*-08:00$'
        $first.Path | Should -BeExactly (Join-Path $work.VaultRoot 'briefs\2025-11-07.md')
        $brief = Get-Content -LiteralPath $first.Path -Raw
        $brief | Should -Match '(?s)## Due today.*- Send the observation log \(Due: 2025-11-07\) \[Task list\]'
        $brief | Should -Match '(?s)## Undated.*- Verify sensor alignment \[Task list\]'
        $brief | Should -Match ([regex]::Escape("../tasks/$(Split-Path -Leaf $taskPath)"))
        $brief | Should -Not -Match '\[Meeting\]|camera rental|travel budget'
        Get-Content -LiteralPath $taskPath -Raw | Should -BeExactly $before

        $edited = $before.Replace('- [ ] Send the observation log', '- [X] Send the observation log')
        Set-Content -LiteralPath $taskPath -Value $edited -NoNewline
        $repeat = & $wiki -Action WriteMorningBrief -Scope Work @approval -AsOf '2025-11-07T16:10:00Z'
        $repeat.Path | Should -BeExactly $first.Path
        $updated = Get-Content -LiteralPath $repeat.Path -Raw
        $updated | Should -Match 'Generated at: 2025-11-07T08:10'
        $updated | Should -Not -Match 'Send the observation log'
        $updated | Should -Match 'Verify sensor alignment'
        Get-Content -LiteralPath $taskPath -Raw | Should -BeExactly $edited
        @(Get-ChildItem -LiteralPath (Split-Path -Parent $repeat.Path) -File).Count | Should -Be 1
        Test-Path -LiteralPath (Join-Path $personal.VaultRoot 'briefs') | Should -BeFalse

        (& $wiki -Action ShowMorningBrief -Scope Work @approval -AsOf '2025-11-07').Path | Should -BeExactly $repeat.Path
        $missing = & $wiki -Action ShowMorningBrief -Scope Work @approval -AsOf '2025-11-10'
        $missing.Status | Should -BeExactly missing
        $missing.Path | Should -BeNullOrEmpty
        { & $wiki -Action WriteMorningBrief -Scope Work @approval -AsOf '2025-11-08T16:00:00Z' } |
            Should -Throw '*only on weekdays*'
        Test-Path -LiteralPath (Join-Path $work.VaultRoot 'briefs\2025-11-08.md') | Should -BeFalse
    }

    It 'test:PersonalWiki.MorningBrief does not replace a good snapshot after a task error or redirect to a new personal vault' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $approved = @{
            ExpectedVaultRoot = $personal.VaultRoot; ExpectedVaultId = $personal.VaultId
            TimeZone = 'America/Los_Angeles'; AsOf = '2025-11-07T16:00:00Z'
        }
        $snapshot = & $wiki -Action WriteMorningBrief @approved
        $original = Get-Content -LiteralPath $snapshot.Path -Raw
        $tasks = Join-Path $personal.VaultRoot 'tasks'
        [void][IO.Directory]::CreateDirectory($tasks)
        Set-Content -LiteralPath (Join-Path $tasks 'broken.md') -Value '- [ ] Check the due date (Due: 2025-02-31)'
        { & $wiki -Action ListTasks -TimeZone 'America/Los_Angeles' -AsOf '2025-11-07' } |
            Should -Throw '*Invalid task deadline*line 1*'
        { & $wiki -Action WriteMorningBrief @approved } | Should -Throw '*Invalid task deadline*line 1*'
        Get-Content -LiteralPath $snapshot.Path -Raw | Should -BeExactly $original

        $other = Select-Wiki (Join-Path $profile 'other')
        { & $wiki -Action WriteMorningBrief @approved } | Should -Throw '*not the approved morning brief destination*'
        Test-Path -LiteralPath (Join-Path $other.VaultRoot 'briefs') | Should -BeFalse
    }

    It 'test:PersonalWiki.MorningBrief returns saved freshness metadata independently of the lookup zone and refuses malformed snapshots' {
        $personal = Select-Wiki (Join-Path $profile 'personal')
        $brief = & $wiki -Action WriteMorningBrief -ExpectedVaultRoot $personal.VaultRoot -ExpectedVaultId $personal.VaultId `
            -TimeZone 'America/Los_Angeles' -AsOf '2025-11-07T16:00:00Z'
        $lookup = & $wiki -Action ShowMorningBrief -TimeZone UTC -AsOf '2025-11-07'
        $lookup.TimeZone | Should -BeExactly 'America/Los_Angeles'
        $lookup.GeneratedAt | Should -BeExactly $brief.GeneratedAt
        $lookup.AsOf | Should -BeExactly '2025-11-07'
        $lookup.LookupTimeZone | Should -BeExactly UTC
        $lookup.LookupDate | Should -BeExactly '2025-11-07'
        $lookup.Path | Should -BeExactly $brief.Path

        $original = Get-Content -LiteralPath $brief.Path -Raw
        foreach ($badStamp in @('unknown', $brief.GeneratedAt.Replace('-08:00', '+00:00'))) {
            Set-Content -LiteralPath $brief.Path -Value $original.Replace($brief.GeneratedAt, $badStamp) -NoNewline
            { & $wiki -Action ShowMorningBrief -TimeZone UTC -AsOf '2025-11-07' } |
                Should -Throw '*Invalid saved morning brief metadata*'
        }
    }
}
