#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Planning and execution workflow' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path

        function Invoke-PlanWorkflowGit {
            param(
                [Parameter(Mandatory)][string]$Root,
                [Parameter(Mandatory)][string[]]$Argument
            )

            $output = & git -C $Root @Argument 2>&1
            if ($LASTEXITCODE -ne 0) {
                throw "fixture git $($Argument -join ' ') failed: $($output -join "`n")"
            }
            return @($output | ForEach-Object { [string]$_ })
        }

        function Open-PlanWorkflowIssueFixture {
            param($Fixture)
            Invoke-IntentFixtureGit $Fixture.Root @('remote', 'add', 'origin', 'https://github.com/fixture/consumer.git') | Out-Null
            $relative = [IO.Path]::GetRelativePath($Fixture.Root, (Join-Path $Fixture.Plan 'plan.md')).Replace('\', '/')
            $base = $Fixture.Base
            $identity = [pscustomobject][ordered]@{
                Runtime = 'sandbox'; HostVersion = 'local-fixture'; CliVersion = 'fixture'
                CliSha256 = '1' * 64; NativeRevision = $base; NativeCompanions = @('continue-implementation')
                NativePayloadSha256 = '2' * 64; DockerImageId = ''
            }
            Open-CiIssueRun -RevisionSet $Fixture.Set -RunId follow-up -WriterId coordinator -Identity $identity `
                -SelectedIssue 'https://github.com/fixture/consumer/issues/7' -Repository 'fixture/consumer' `
                -PlanCommit $base -Agreement @{
                    Decision = 'DEC-2'; Finish = 'local-work'; Delegated = @('reversible implementation choices')
                    HumanOnly = @('merge', 'deploy', 'issue-close', 'human-steps', 'publication')
                } -ReadIssue {
                    [pscustomobject]@{
                        Url = 'https://github.com/fixture/consumer/issues/7'
                        Body = "https://github.com/fixture/consumer/blob/$base/$relative"
                    }
                }
        }

        function Get-PlanWorkflowInstructions {
            param([Parameter(Mandatory)][string]$Path)

            $text = Get-Content -LiteralPath (Join-Path $repoRoot $Path) -Raw
            if ($Path -in @(
                    'plugins\create-implementation-plan\skills\cip\SKILL.md'
                    'plugins\continue-implementation\skills\ci\SKILL.md'
                )) {
                $text | Should -Match 'assets/workflow-guidance\.md'
                $text += "`n" + (Get-Content -LiteralPath (Join-Path $repoRoot `
                    'plugins\create-implementation-plan\skills\cip\assets\workflow-guidance.md') -Raw)
            }
            return $text
        }
    }

    It 'test:PlanWorkflow.ReadOnlySources distinguishes draft, accepted source and unavailable live observation' {
        $moduleRoot = Join-Path $repoRoot 'scripts\skalary'
        foreach ($module in 'CiCoordination', 'CoordinationJournal', 'CiIssue', 'PlanState', 'DirectWorkflow') {
            Import-Module (Join-Path $moduleRoot "$module.psm1") -DisableNameChecking
        }
        . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
        $draft = New-IntentFixture -Root (Join-Path $TestDrive 'read-draft') -SourceOnly
        $draftFile = Join-Path $draft.Plan 'plan.md'
        Set-Content $draftFile ((Get-Content $draftFile -Raw) -replace
            '<!-- planning-confirmed:.*? -->', '<!-- planning-confirmed: pending -->') -NoNewline
        $state = & (Join-Path $moduleRoot 'Get-PlanState.ps1') -Reference abc123 `
            -RepoRoot $draft.Root -Json -HasUncommittedChanges:$false | ConvertFrom-Json
        $state.PlanningContext.IsConfirmed | Should -BeFalse
        $state.Progress.Completed | Should -Be 0
        { Test-PlanCriteriaBaseline -RepoRoot $draft.Root -PlanReference abc123 } |
            Should -Throw '*no valid planning-confirmed marker*'
        $context = New-PlanConfinementContext -PlanDir $draft.Plan -RepoRoot $draft.Root
        $path = Resolve-PlanAssetPath -PlanDir $draft.Plan -RepoRoot $draft.Root -Kind Intent
        $reader = [IO.StreamReader]::new((Open-ConfinedPlanFile -Context $context -Path $path))
        try { $reader.ReadToEnd() | Should -Match 'Show one authorized local result' }
        finally { $reader.Dispose() }

        $execution = New-IntentFixture -Root (Join-Path $TestDrive 'read-execution') -Recovery -Unattended
        try {
            $owner = Open-PlanWorkflowIssueFixture $execution
            Add-CiIssueDecision $owner -EventId scoped-blocker -SliceId gate -Criterion REQ-1 `
                -Choice 'Return to original planning conversation' -Assumption 'Local proof failed' `
                -Rationale 'Changed promise needs reconfirmation' -Consequence 'gate/recovery stay open' `
                -Disposition needs-human | Out-Null
            Invoke-IntentFixtureGit $execution.Root @('add', '--', 'docs') | Out-Null
            Invoke-IntentFixtureGit $execution.Root @('commit', '-qm', 'Record scoped blocker') | Out-Null
            $start = Invoke-IntentFixtureGit $execution.Root @('rev-parse', 'HEAD')
            Invoke-IntentFixtureGit $execution.Worker @('merge', '--ff-only', $start) | Out-Null
            Set-Content (Join-Path $execution.Worker 'independent.txt') 'Independent outcome proved'
            $workerPlan = Join-Path $execution.Worker ([IO.Path]::GetRelativePath($execution.Root, (Join-Path $execution.Plan 'plan.md')))
            Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
            Invoke-IntentFixtureGit $execution.Worker @('add', '--', 'independent.txt', 'docs') | Out-Null
            Invoke-IntentFixtureGit $execution.Worker @('commit', '-qm', 'Prove independent outcome') | Out-Null
            $result = Test-CiSliceResult $execution.Set -SliceId independent -WorkerRoot $execution.Worker `
                -ExpectedIntegrationCommit $start -ExpectedStartCommit $start
            Invoke-IntentFixtureGit $execution.Root @('merge', '--ff-only', $result.ResultCommit) | Out-Null
            Add-CiJournalIntegration $owner.Journal -Result $result -IntegrationCommit $result.ResultCommit `
                -EventId accepted-independent -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:PlanWorkflow.ReadOnlySources' }) | Out-Null
            Invoke-IntentFixtureGit $execution.Root @('add', '--', 'docs') | Out-Null
            Invoke-IntentFixtureGit $execution.Root @('commit', '-qm', 'Record exact accepted result') | Out-Null
            $before = (Get-FileHash $owner.Journal.Path).Hash
            $records = @(Read-CiCoordinationJournal $owner.Journal -ReadOnly)
            $records[0].RunId | Should -BeExactly 'follow-up'
            $records[0].PlanId | Should -BeExactly 'abc123'
            $fresh = Get-CiIssueHandback -OwnerRoot $execution.Root -PlanReference abc123 -RunId follow-up
            $fresh.Accepted.Count | Should -Be 1
            $fresh.Accepted[0].ResultCommit | Should -BeExactly $result.ResultCommit
            $fresh.RemainingSlices | Should -Contain gate
            $fresh.RemainingSlices | Should -Contain recovery
            $fresh.Decisions[0].UnattendedDecision.Disposition | Should -BeExactly 'needs-human'
            $state = & (Join-Path $moduleRoot 'Get-PlanState.ps1') -Reference abc123 `
                -RepoRoot $execution.Root -Json -HasUncommittedChanges:$false | ConvertFrom-Json
            $state.Progress.Completed | Should -Be 1
            (Test-PlanCriteriaBaseline -RepoRoot $execution.Root -PlanReference abc123).BaselineCommit |
                Should -BeExactly $execution.Base
            { Get-CiIssueHandback -OwnerRoot $execution.Root -PlanReference abc123 -RunId missing } |
                Should -Throw
            $mismatched = $owner.Journal.PSObject.Copy()
            $mismatched.Header = $owner.Journal.Header.PSObject.Copy()
            $mismatched.Header.RunId = 'other-run'
            { Read-CiCoordinationJournal $mismatched -ReadOnly } | Should -Throw '*header changed*'
            (Get-FileHash $owner.Journal.Path).Hash | Should -BeExactly $before
            $guide = (Get-Content (Join-Path $repoRoot 'docs\operator-guide\implementation.md') -Raw) -replace '\s+', ' '
            $guide | Should -Match 'Missing/mismatched observations are unavailable/stale; opaque is not idle or waiting'
            $guide | Should -Match 'acceptance in a fresh run belongs to that fresh run, not the refused one'
            $guide | Should -Match 'No view action approves, answers or mutates'
        }
        finally {
            Invoke-IntentFixtureGit $execution.Root @('worktree', 'remove', '--force', $execution.Worker) | Out-Null
        }
        Write-Host 'Disposable owner readers and exact accepted source; live assignment observation unavailable, not host qualification.'
    }

    It 'test:PlanWorkflow.HumanPlanReferences pairs generated display references while preserving ID-only input' {
        Import-Module (Join-Path $repoRoot 'scripts\skalary\PlanState.psm1') -DisableNameChecking
        . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'human-references') -SourceOnly
        foreach ($script in @(
            'scripts\skalary\Get-PlanState.ps1'
            'plugins\autopilot\skills\autopilot\scripts\Get-PlanState.ps1'
            'plugins\continue-implementation\skills\ci\scripts\Get-PlanState.ps1'
            'plugins\repository-maintenance\skills\rcs\scripts\Get-PlanState.ps1'
        )) {
            $display = & (Join-Path $repoRoot $script) -Reference abc123 -RepoRoot $fixture.Root -HasUncommittedChanges:$false
            $display | Should -Match 'Plan:\s+abc123 — intent\s'
            $machine = & (Join-Path $repoRoot $script) -Reference abc123 -RepoRoot $fixture.Root -Json -HasUncommittedChanges:$false | ConvertFrom-Json
            $machine.PlanId | Should -BeExactly abc123
            $machine.Reference | Should -BeExactly abc123
            $machine.NextStep.Id | Should -BeExactly '1.1'
        }
        foreach ($script in 'scripts\skalary\Add-WorkflowNote.ps1',
            'plugins\autopilot\skills\autopilot\scripts\Add-WorkflowNote.ps1') {
            { & (Join-Path $repoRoot $script) -Kind Capture -PlanDir $fixture.Plan -RepoRoot $fixture.Root `
                -Phase 1 -Requirement REQ-99 } |
                Should -Throw "*does not belong to plan 'abc123 — intent'.*"
        }
        foreach ($path in 'docs\operator-guide\planning.md', 'docs\operator-guide\implementation.md',
            'docs\design-notes\architecture\plan-workflow.design.md') {
            $text = (Get-Content (Join-Path $repoRoot $path) -Raw) -replace '\s+', ' '
            $text | Should -Match '0ebae0 — planning-execution-workflow'
            $text | Should -Match 'conversation/handoff, logs, documentation and UI text'
            $text | Should -Match '/ci 0ebae0'
        }
    }

    It 'test:PlanWorkflow.ValidationBudget ties narrow reusable proof to timed handback without extending supervision' {
        foreach ($path in @(
            'plugins\create-implementation-plan\skills\cip\SKILL.md'
            'plugins\create-implementation-plan\skills\cip\assets\plan-template.md'
            'plugins\continue-implementation\skills\ci\SKILL.md'
            'docs\operator-guide\implementation.md'
        )) {
            $guidance = (Get-PlanWorkflowInstructions -Path $path) -replace '\s+', ' '
            $guidance | Should -Match '(?s)narrowest available check.*?exact selector.*?acceptance criterion|acceptance criterion.*?narrowest available check.*?exact selector'
            $guidance | Should -Match '(?s)Reuse one result.*?proves each.*?compatible\s+current source and scope'
            $guidance | Should -Match 'five minutes total elapsed'
            $guidance | Should -Match 'including setup and waits'
            $guidance | Should -Match 'actual elapsed.*limitations'
            $guidance | Should -Match '(?s)Before exceeding ten elapsed minutes.*?criterion.*?shorter alternatives.*?why none can.*?obtain required proof.*?report evidence incomplete'
            $guidance | Should -Match '(?s)authoring/reporting guidance.*?not timeout extensions or agent\s+cancellation signals'
            $guidance | Should -Match '(?s)preserve deterministic command timeouts,\s+current typed evidence, required\s+review and human/publication gates'
        }

        Import-Module (Join-Path $repoRoot 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $fixture = Join-Path $TestDrive 'acceptance.txt'
        Set-Content $fixture 'Ready=true; Value=1'
        $text = Get-Content $fixture -Raw
        $passed = $text -match 'Ready=true' -and $text -match 'Value=1'
        $results = @(Invoke-DirectEvidence -RepoRoot $repoRoot -Marker 'test:Fixture.ReadyValue' `
            -TestResult @{ 'Fixture.ReadyValue' = $passed })
        $clock.Stop()
        $results.Count | Should -Be 1
        $results[0].Success | Should -BeTrue
        $criteria = @(
            @{ Id = 'REQ-A'; Selector = 'test:Fixture.ReadyValue'; Result = $results[0] }
            @{ Id = 'REQ-B'; Selector = 'test:Fixture.ReadyValue'; Result = $results[0] }
        )
        [object]::ReferenceEquals($criteria[0].Result, $criteria[1].Result) | Should -BeTrue
        @($criteria.Selector | Select-Object -Unique).Count | Should -Be 1
        Write-Host ("Real narrow proof including fixture setup: {0:F3}s; one result proves readiness and value." -f $clock.Elapsed.TotalSeconds)

        $guide = Get-Content (Join-Path $repoRoot 'docs\operator-guide\implementation.md') -Raw
        $guide | Should -Match 'supplied elapsed values, not observed long-run evidence'
        $guide | Should -Match 'source/scope drift.*\r?\nrequires affected proof again'
        $guide | Should -Match 'never raise a deadline'
        $rows = @([regex]::Matches($guide, '(?m)^\| (?<elapsed>\d+) \| (?<criterion>[^|]+) \| (?<alternatives>[^|]+) \| (?<reason>[^|]+) \| (?<disposition>[^|]+) \|'))
        $rows.Count | Should -Be 6
        $expected = @('within-budget', 'within-budget', 'within-budget', 'incomplete', 'justified-long-proof', 'incomplete')
        for ($index = 0; $index -lt $rows.Count; $index++) {
            $row = $rows[$index]
            $row.Groups['disposition'].Value.Trim() | Should -BeExactly $expected[$index]
            $elapsed = [int]$row.Groups['elapsed'].Value
            if ($expected[$index] -eq 'within-budget') {
                $elapsed | Should -BeLessOrEqual 600
            }
            else {
                $elapsed | Should -BeGreaterThan 600
                if ($expected[$index] -eq 'justified-long-proof') {
                    $row.Groups['criterion'].Value.Trim() | Should -BeExactly 'REQ-B'
                    $row.Groups['alternatives'].Value | Should -Match 'Mock.*file assertion'
                    $row.Groups['reason'].Value | Should -Match 'Neither proves required cross-process failure'
                }
                else {
                    $row.Groups['reason'].Value.Trim() | Should -BeExactly '-'
                }
            }
        }
        Write-Host 'Scripted 299/300/600/601-second decisions only; no real long proof or timeout extension.'
    }

    It 'test:PlanWorkflow.ProgressUpdates coalesces observable changes without inventing opaque progress' {
        foreach ($path in @(
            'plugins\create-implementation-plan\skills\cip\SKILL.md'
            'plugins\continue-implementation\skills\ci\SKILL.md'
        )) {
            $skill = Get-PlanWorkflowInstructions -Path $path
            $skill | Should -Match '(?s)coordinating or observing child sessions or subagents.*?next permitted coordination response point'
            $skill | Should -Match '(?s)actual start, substantive progress,.*?blocker/changed next action.*?owner-accepted completion'
            $skill | Should -Match '(?s)step/role, observed\s+fact and next action or actor.*?coalesce related changes and suppress duplicates'
            $skill | Should -Match '(?s)Unchanged observations, elapsed time and source churn alone trigger no update and prove no\s+completion'
            $skill | Should -Match 'Distinguish source activity from proof, and proof or a worker return from owner acceptance'
            $skill | Should -Match '(?s)opaque synchronous blocking call, report only actual dispatch/return.*?interval is unavailable'
            $skill | Should -Match '(?s)Add no timer, polling, cancellation, extra delegate.*?opaque internals'
            $skill | Should -Match '(?s)Preserve existing role budgets, wait/redirect behavior, deterministic command\s+deadlines, worker authority and human gates'
        }

        $manifest = Get-Content (Join-Path $repoRoot 'plugins\create-implementation-plan\plugin.json') -Raw |
            ConvertFrom-Json
        @($manifest.files | Where-Object {
            $_.src -eq 'skills/cip/assets/workflow-guidance.md' -and
                $_.dest -eq 'skills/cip/assets/workflow-guidance.md'
        }).Count | Should -Be 1

        $app = Get-Content (Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\assets\app-coordinator.md') -Raw
        $section = ($app -split '### Brief progress updates', 2)[1]
        $section = ($section -split '### Opt-in controlled local batches', 2)[0]
        $section | Should -Match 'not a new status loop or journal event'
        $section | Should -Match 'Report unavailable state as unavailable'
        $section | Should -Match 'not live native kickoff qualification or accepted plan progress'
        $rows = @([regex]::Matches($section, '(?m)^\| (?<event>[a-z-]+) \| (?<fact>[^|]+) \| (?<point>yes|no) \| (?<update>[^|]+) \|') |
            ForEach-Object {
                [pscustomobject]@{
                    Event = $_.Groups['event'].Value
                    Fact = $_.Groups['fact'].Value.Trim()
                    ResponsePoint = $_.Groups['point'].Value -ceq 'yes'
                    Update = $_.Groups['update'].Value.Trim()
                }
            })

        # Independent observation trace: proof waits for a response point; activity never earns acceptance.
        $observations = @(
            @{ Event = 'start'; Point = $true; Update = $true }
            @{ Event = 'unchanged'; Point = $true; Update = $false }
            @{ Event = 'churn'; Point = $true; Update = $false }
            @{ Event = 'proof'; Point = $false; Update = $false }
            @{ Event = 'blocker'; Point = $true; Update = $true }
            @{ Event = 'accepted'; Point = $true; Update = $true }
            @{ Event = 'repeated'; Point = $true; Update = $false }
            @{ Event = 'opaque-dispatch'; Point = $true; Update = $true }
            @{ Event = 'opaque-interval'; Point = $false; Update = $false }
            @{ Event = 'opaque-return'; Point = $true; Update = $true }
        )
        $rows.Count | Should -Be $observations.Count
        $updates = @{}
        for ($index = 0; $index -lt $observations.Count; $index++) {
            $observed = $observations[$index]
            $row = $rows[$index]
            $row.Event | Should -BeExactly $observed.Event
            $row.ResponsePoint | Should -Be $observed.Point
            ($row.Update -cne '-') | Should -Be $observed.Update
            if ($observed.Update) {
                $row.Update | Should -Match 'Step 1\.[123] / (Implementer|Validator)'
                $updates[$row.Event] = $row.Update
            }
        }
        $updates.Count | Should -Be 5
        @($updates.Values | Sort-Object -Unique).Count | Should -Be 5
        $updates['start'] | Should -Match 'started; coordinator awaits'
        $updates['blocker'] | Should -Match '(?s)proof passed; owner acceptance pending.*?Validator blocked; operator answers.*?coordinator checks 1.1'
        $updates['blocker'] | Should -Not -Match 'completed|result accepted'
        $updates['accepted'] | Should -Match 'result accepted by owner.*?not the Step 1.2 human gate'
        ($rows | Where-Object Event -EQ accepted).Fact | Should -Match 'Owner checked and accepted.*exact result'
        $updates['opaque-dispatch'] | Should -Match 'dispatched; internal state unavailable until return'
        ($rows | Where-Object Event -EQ opaque-interval).Fact | Should -BeExactly 'No observation inside the blocking call'
        $updates['opaque-return'] | Should -Match 'returned a failed check.*?examines the failure, no completion accepted'
        Write-Host 'Local guidance replay: ten observations, five coalesced briefs; opaque interval unobserved. No live native qualification.'
    }

    Context 'Consequential execution handoff' {
        BeforeAll {
            $moduleRoot = Join-Path $repoRoot 'scripts\skalary'
            foreach ($module in 'CiCoordination', 'CoordinationJournal', 'CiIssue', 'PlanState', 'DirectWorkflow', 'SecretGuard') {
                Import-Module (Join-Path $moduleRoot "$module.psm1") -DisableNameChecking
            }
            . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
            $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'changed-promise') -Recovery -Unattended
            $failed = & (Join-Path $fixture.Worker 'app.ps1')
            if ($failed.Ready -or $failed.Value -ne 0) { throw 'Fixture must demonstrate a failed local result.' }
            Set-Content (Join-Path $fixture.Worker 'implementation.txt') 'Existing adapter source remains usable'
            Invoke-IntentFixtureGit $fixture.Worker @('add', '--', 'implementation.txt') | Out-Null
            Invoke-IntentFixtureGit $fixture.Worker @('commit', '-qm', 'Retain failed approach without acceptance') | Out-Null
            $recoverable = Invoke-IntentFixtureGit $fixture.Worker @('rev-parse', 'HEAD')
            $run = Open-PlanWorkflowIssueFixture $fixture
            Add-CiIssueDecision $run -EventId changed-promise -SliceId gate -Criterion REQ-1 `
                -Choice 'Open action: /cip original planning conversation; reconfirm changed result promise, not queued acknowledgement' `
                -Assumption 'Step 1.1 observed basis: direct app check Ready=false, Value=0' `
                -Rationale 'Attempted existing local adapter; failed local proof requires Ready=true, Value=1; queued acknowledgement changes acceptance' `
                -Consequence "1.1 gate and 1.2 recovery [after: 1.1] stay open; accepted refs: none; recoverable-only $recoverable retains usable adapter; independent 1.3 remains admitted" `
                -Disposition needs-human | Out-Null
            Add-CiJournalEvent $run.Journal -EventId recoverable-source -Kind redirect -Outcome needs-human `
                -SliceId gate -Reason 'Failed local proof; retained adapter is recoverable only, not accepted.' `
                -Reference @(@{ Kind = 'commit'; Repo = 'local'; Value = $recoverable }) | Out-Null
            Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'docs') | Out-Null
            Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Retain blocked approach and recoverable ref') | Out-Null
        }

        AfterAll {
            if ($fixture) { Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $fixture.Worker) | Out-Null }
        }

    It 'test:PlanWorkflow.ExecutionFollowUp reopens bounded context on the existing route owner' {
        $skill = Get-PlanWorkflowInstructions -Path 'plugins\continue-implementation\skills\ci\SKILL.md'
        $app = Get-Content (Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\assets\app-coordinator.md') -Raw
        $container = Get-Content (Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\assets\container-coordinator.md') -Raw
        $skill | Should -Match '(?s)Inventory.*?existing record.*?Ordinary App choices use.*?unattended-decissions.md.*?Add-CiIssueDecision.*?not both'
        $skill | Should -Match '(?s)no matching structured record.*?existing plan\s+capture/handoff.*?not a new journal or schema'
        $skill | Should -Match 'Details-only and ambiguous answers leave the original action open'
        $app | Should -Match '(?s)observed basis.*?Assumption.*?Rationale.*?Choice.*?Consequence'
        $container | Should -Match '(?s)existing owner journal.*?criterion/step.*?observed basis.*?open action.*?Reason'
        $context = [regex]::Match($skill, '(?s)```text\r?\n(?<context>.*?)```').Groups['context'].Value.Trim()
        $context | Should -Not -BeNullOrEmpty
        $ordinary = New-IntentFixture -Root (Join-Path $TestDrive 'owner-follow-up') -SourceOnly
        $context = $context.Replace('<actual worker commit>', $ordinary.Base)
        @(Find-HighConfidenceSecret -Value $context).Count | Should -Be 0
        $confinement = New-PlanConfinementContext -PlanDir $ordinary.Plan -RepoRoot $ordinary.Root
        $directory = Resolve-ConfinedPlanPath -Context $confinement -Path (Join-Path $ordinary.Plan 'assets') -PathType Container
        $log = Join-Path $directory.Item.FullName 'unattended-decissions.md'
        Set-Content -LiteralPath $log -Value $context -NoNewline
        # Replay separate owner routes against the same unchanged disposable Git baseline.
        foreach ($route in 'ordinary', 'retained') {
            $path = $log
            if ($route -eq 'retained') {
                & (Join-Path $moduleRoot 'Add-WorkflowNote.ps1') -Kind Capture -PlanDir $ordinary.Plan `
                    -RepoRoot $ordinary.Root -Phase 1 -Step '1.1' -Concern correctness-reliability `
                    -Requirement REQ-1 -Message $context | Out-Null
                $path = Resolve-PlanAssetPath -PlanDir $ordinary.Plan -RepoRoot $ordinary.Root -Kind Capture
                Test-Path $log | Should -BeFalse
            }
            else { Test-Path (Resolve-PlanAssetPath -PlanDir $ordinary.Plan -Kind Capture) | Should -BeFalse }
            $stream = Open-ConfinedPlanFile -Context $confinement -Path $path
            $reader = [IO.StreamReader]::new($stream)
            try { $fresh = $reader.ReadToEnd() } finally { $reader.Dispose() }
            $fresh | Should -Match 'Step 1.1 / REQ-1; observed basis: direct app check returned Ready=false, Value=0'
            $fresh | Should -Match '(?s)Open action: /cip.*?Decision: wait.*?Consequence: 1.1 and 1.2 stay open'
            $fresh | Should -Match ([regex]::Escape($ordinary.Base))
            Remove-Item -LiteralPath $path
        }
        (Test-PlanCriteriaBaseline -RepoRoot $ordinary.Root -PlanReference abc123).BaselineCommit |
            Should -BeExactly $ordinary.Base
        @(Get-ChildItem (Join-Path $ordinary.Plan 'assets') -Filter 'coordination-*.jsonl').Count | Should -Be 0
        Test-Path (Resolve-PlanAssetPath -PlanDir $ordinary.Plan -Kind Capture) | Should -BeFalse
        $issue = $fixture
            $fresh = Get-CiIssueHandback -OwnerRoot $issue.Root -PlanReference abc123 -RunId follow-up
            $fresh.Decisions.Count | Should -Be 1
            $decision = $fresh.Decisions[0]
            $decision.SliceId | Should -BeExactly gate
            $decision.UnattendedDecision.Criterion | Should -BeExactly REQ-1
            $decision.UnattendedDecision.Assumption | Should -Match 'Step 1.1 observed basis: direct app check'
            $decision.UnattendedDecision.Choice | Should -Match 'Open action: /cip original planning conversation'
            $decision.UnattendedDecision.Consequence | Should -Match '1.2 recovery \[after: 1.1\].*stay open'
            $fresh.Accepted.Count | Should -Be 0
            Test-Path (Join-Path $issue.Plan 'assets\unattended-decissions.md') | Should -BeFalse
            Test-Path (Resolve-PlanAssetPath -PlanDir $issue.Plan -Kind Capture) | Should -BeFalse
    }

    It 'test:PlanWorkflow.InfeasibleApproach accepts an aligned substitute but retains a changed-promise stop' {
        foreach ($path in 'SKILL.md', 'assets\app-coordinator.md', 'assets\container-coordinator.md') {
            $guidance = Get-PlanWorkflowInstructions -Path "plugins\continue-implementation\skills\ci\$path"
            $guidance | Should -Match '(?s)infeasible approach.*?failed constraint/check.*?step and\s+dependency IDs.*?accepted versus recoverable-only refs.*?what remains usable'
            $guidance | Should -Match '(?s)substitute.*?confirmed outcome.*?acceptance.*?delegated.scope.*?(?:current|fresh).*?(?:acceptance|evidence)'
            $guidance | Should -Match '(?s)(?:Missing alignment|alignment cannot be shown).*?dependents.*?open'
            $guidance | Should -Match 'synthetic recovery'
        }
            $independent = $null
            try {
                $failed = & (Join-Path $fixture.Worker 'app.ps1')
                $failed.Ready | Should -BeFalse
                $failed.Value | Should -Be 0
                $fixture.Set.Accepted.Count | Should -Be 0
                $run.Journal.RevisionSet.BlockedSlices | Should -Contain gate
                $start = Invoke-IntentFixtureGit $fixture.Root @('rev-parse', 'HEAD')
                @(Get-CiReadySlice $fixture.Set | ForEach-Object Id) | Should -Be @('independent')
                $independent = Join-Path $TestDrive 'independent-worker'
                Invoke-IntentFixtureGit $fixture.Root @('worktree', 'add', '-q', '-b', 'independent', $independent, $start) | Out-Null
                $independentGate = New-CiIntentGate -RevisionSet $fixture.Set -SliceId independent `
                    -WorkRoot $independent -ExpectedStartCommit $start -NextProof 'local proof'
                $substitute = Invoke-CiControlledBatch -Gate $independentGate -Actor coordinator `
                    -ActionId in-bounds-substitute -Proof 'local proof' -DirectionChange -DirectionAssessment @{
                        Proof = 'local proof'; WritePath = @('independent.txt')
                        ReopensDecision = @(); MaterialChange = $false
                    } -Observe {
                        @{ Proof = 'local proof'; Status = 'failed'; Blocker = 'Independent result absent'
                            Reference = "commit:$start"; Remaining = @('independent-result') }
                    } -Run { Set-Content (Join-Path $independent 'independent.txt') 'Independent outcome proved' }
                $substitute.Executed | Should -BeTrue
                $substitute.Decision | Should -BeExactly continue
                (Get-Content (Join-Path $independent 'independent.txt') -Raw).Trim() | Should -BeExactly 'Independent outcome proved'
                $workerPlan = Join-Path $independent ([IO.Path]::GetRelativePath($fixture.Root, (Join-Path $fixture.Plan 'plan.md')))
                Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
                Invoke-IntentFixtureGit $independent @('add', '--', 'independent.txt', 'docs') | Out-Null
                Invoke-IntentFixtureGit $independent @('commit', '-qm', 'Proved independent outcome only') | Out-Null
                $result = Test-CiSliceResult $fixture.Set -SliceId independent -WorkerRoot $independent `
                    -ExpectedIntegrationCommit $start -ExpectedStartCommit $start
                Invoke-IntentFixtureGit $fixture.Root @('merge', '--ff-only', $result.ResultCommit) | Out-Null
                Add-CiJournalIntegration $run.Journal -Result $result -IntegrationCommit $result.ResultCommit `
                    -EventId independent-accepted -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:PlanWorkflow.InfeasibleApproach' }) | Out-Null
                Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'docs') | Out-Null
                Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Record accepted independent source') | Out-Null
                $fresh = Get-CiIssueHandback -Run $run
                $fresh.Accepted.Count | Should -Be 1
                $fresh.Accepted[0].SliceId | Should -BeExactly independent
                $fresh.Accepted.ResultCommit | Should -Not -Contain $recoverable
                $fresh.RemainingSlices | Should -Contain gate
                $fresh.RemainingSlices | Should -Contain recovery
                $fresh.Evidence.Value | Should -Contain $recoverable
                $plan = Get-Content (Join-Path $fixture.Plan 'plan.md') -Raw
                $plan | Should -Match '\[ \] 1.1'
                $plan | Should -Match '\[ \] 1.2'
                $plan | Should -Match '\[x\] 1.3'
                (Get-Content (Join-Path $fixture.Worker 'implementation.txt') -Raw).Trim() |
                    Should -BeExactly 'Existing adapter source remains usable'
                (Test-PlanCriteriaBaseline -RepoRoot $fixture.Root -PlanReference abc123).BaselineCommit |
                    Should -BeExactly $fixture.Base
            }
            finally {
                if ($independent) { Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $independent) | Out-Null }
            }
        Write-Host 'Disposable Git/current owner acceptance only; no live App/container resume qualification.'
    }
    }

    It 'test:PlanWorkflow.Estimates gives advisory credit usage and distinct integration complexity' {
        $skill = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md') -Raw
        $template = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\plan-template.md') -Raw
        $skill | Should -Match 'inventory plan-level estimates'
        $template | Should -Match 'Inventory existing plan-level estimates in this RFC'
        $skill | Should -Match '(?s)Existing step sizes and the.*?effort: <1-10>.*?retain their meanings; model reasoning effort remains separate'
        $template | Should -Match 'existing step sizes and decision-option `effort: <1-10>` retain their meanings'

        $draft = [regex]::Match($skill, '(?s)```markdown\r?\n(?<draft>## Planning estimates.*?)```').Groups['draft'].Value
        $draft | Should -Not -BeNullOrEmpty
        $usage = [regex]::Match($draft, '(?s)\*\*Estimated AI usage:\*\*\s*roughly (?<low>[\d,]+)-(?<high>[\d,]+) credits,(?<rationale>.*?)\*\*Complexity:')
        $usage.Success | Should -BeTrue
        [int]($usage.Groups['low'].Value.Replace(',', '')) | Should -BeLessThan ([int]($usage.Groups['high'].Value.Replace(',', '')))
        $usage.Groups['rationale'].Value | Should -Match 'low confidence'
        $usage.Groups['rationale'].Value | Should -Match 'Illustrative only, not a calculated'
        $usage.Groups['rationale'].Value | Should -Match '(?s)Assumes the configured implementation model, one review pass.*?limited rework'
        $usage.Groups['rationale'].Value | Should -Match 'excludes planning already\s+spent'
        $usage.Groups['rationale'].Value | Should -Match 'order-of-magnitude estimate, not a spending cap'
        $complexity = [regex]::Match($draft, '(?s)\*\*Complexity:\*\*\s*(?<score>\d+)/10\.(?<rationale>.*)')
        $complexity.Success | Should -BeTrue
        [int]$complexity.Groups['score'].Value | Should -BeGreaterThan 5
        [int]$complexity.Groups['score'].Value | Should -BeLessOrEqual 10
        $complexity.Groups['rationale'].Value | Should -Match '(?s)code is small.*?retry semantics and failure mapping.*?uncertain'
        $draft | Should -Not -Match '<!--|execution-mode:|phase-budget-points:|reasoning_effort|timeout'
        foreach ($guidance in $skill, $template) {
            $guidance | Should -Match 'planning prose, not measured spend'
            $guidance | Should -Match 'model settings, runtime budgets\s+or admission gates'
            $guidance | Should -Match '(?s)Preserve\s+historical estimates as history.*?confirmed assets'
            $guidance | Should -Not -Match 'Rough implementation effort|implementation time range|time range, assumptions'
        }
    }

    It 'test:PlanWorkflow.Estimates keeps unsupported costs unknown and reuses observed costs without new machinery' {
        $skill = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md') -Raw
        $skill | Should -Match '(?s)input, cached input, cache-write and output tokens.*?sum each category.s tokens times its applicable model/tier rate'
        $skill | Should -Match 'Cite the pricing source/date and conversion used'
        $skill | Should -Match '(?s)no defensible basis, report the credit estimate as unknown.*?estimation never blocks planning'
        $skill | Should -Match 'missing usage is unknown, not\s+zero'
        $skill | Should -Match 'do not double-count nested usage'
        $skill | Should -Match 'Reuse existing `assets/ai-credits.json` ledgers'
        $skill | Should -Match 'Do not add a ledger, telemetry collector, historical scan\s+or forecasting subsystem'
        $skill | Should -Match 'not hardcode a lasting rate'
        $skill | Should -Match 'exclude planning already spent'
        $skill | Should -Match '(?s)remaining implementation, orchestration, verification, reviews and likely fix/retry passes'
    }

    It 'test:PlanWorkflow.PlanningFollowUp reopens bounded capture without granting criteria authority' {
        $protocol = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\decision-protocol.md') -Raw
        $skill = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md') -Raw
        $skill | Should -Match 'planning-follow-ups-across-visits'
        $section = ($protocol -split '## Planning follow-ups across visits', 2)[1]
        $section = ($section -split '## Opt-in reviewable delivery', 2)[0]
        $section | Should -Match '(?s)Inventory.*?existing record.*?rather than duplicating'
        $section | Should -Match '(?s)summarized request and non-sensitive\s+provenance from its interpretation'
        $section | Should -Match '(?s)details-only.*?leaves the question open.*?changes no checklist or criteria'
        $section | Should -Match '(?s)Confine and secret-screen.*?omit sensitive conversation'
        $section | Should -Match '(?s)fresh visit.*?Test-PlanCriteriaBaseline'
        $section | Should -Match '(?s)owning planning conversation.*?original substantive labels/order/default'
        $section | Should -Match '(?s)stop for scoped operator reconfirmation.*?confirmation commit'
        $messages = @([regex]::Match($section, '(?s)```text\r?\n(?<messages>.*?)```').Groups['messages'].Value.Trim() -split '\r?\n')
        $messages.Count | Should -Be 4

        $root = Join-Path $TestDrive 'planning-follow-up'
        $planDir = Join-Path $root 'docs\implementation-plans\standalone-2026-12-05-abc123-upload-reporting'
        $assets = Join-Path $planDir 'assets'
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        Invoke-PlanWorkflowGit $root @('init', '--quiet', '--initial-branch=main') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.name', 'Plan Workflow Fixture') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.email', 'plan-workflow@example.invalid') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'core.autocrlf', 'false') | Out-Null
        $planText = @(
            '# abc123 - upload-reporting'
            '<!-- plan-id: abc123 -->'
            '<!-- cip-stage: drafted -->'
            ('<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->')
            ''
            '## Assets'
            '- Intent - [assets/intent.md](assets/intent.md)'
            '- Requirements - [assets/requirements.md](assets/requirements.md)'
            '- Risks - [assets/risks.md](assets/risks.md)'
            '- Decisions - [assets/decisions.md](assets/decisions.md)'
            ''
            '## Phase 1: Upload reporting'
            '- [ ] 1.1 Retain immediate failure reporting (REQ-1) `S`'
        ) -join "`n"
        Set-Content (Join-Path $planDir 'plan.md') $planText -NoNewline
        Set-Content (Join-Path $assets 'intent.md') '# Intent: report failed uploads immediately.'
        Set-Content (Join-Path $assets 'requirements.md') @(
            '# Requirements'
            '| ID | Requirement | Acceptance Criteria | Phases/Steps |'
            '|----|-------------|---------------------|--------------|'
            '| REQ-1 | Immediate failure reporting | One attempt, manual retry | 1.1 |'
        )
        Set-Content (Join-Path $assets 'risks.md') @(
            '# Risks'
            '| ID | Risk | Likelihood | Impact | Mitigation | Steps |'
            '|----|------|------------|--------|------------|-------|'
            '| RISK-1 | Retry delays reporting | Low | Low | Preserve DEC-1 | 1.1 |'
        )
        Set-Content (Join-Path $assets 'decisions.md') @(
            '# Decisions'
            '- DEC-1 - one attempt; immediate failure reporting and manual retry.'
        )
        Invoke-PlanWorkflowGit $root @('add', '--', '.') | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'confirmed upload reporting') | Out-Null
        $baseline = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        # A fresh runspace reads only retained files, with no replay variables or conversation history.
        $readScript = @'
param($ModuleRoot, $Root, [bool]$CheckBaseline)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $ModuleRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'PlanState.psm1') -DisableNameChecking
$baseline = if ($CheckBaseline) { Test-PlanCriteriaBaseline -RepoRoot $Root -PlanReference abc123 } else { $null }
$plan = Resolve-Plan -RepoRoot $Root -Reference abc123
$context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $Root
$path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Capture -RepoRoot $Root
$stream = Open-ConfinedPlanFile -Context $context -Path $path
$reader = [IO.StreamReader]::new($stream)
try { $capture = $reader.ReadToEnd() } finally { $reader.Dispose() }
Import-Module (Join-Path $ModuleRoot 'SecretGuard.psm1') -DisableNameChecking
if (@(Find-HighConfidenceSecret -Value $capture).Count) { throw 'Sensitive capture refused' }
$decisionPath = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Decisions -RepoRoot $Root
$stream = Open-ConfinedPlanFile -Context $context -Path $decisionPath
$reader = [IO.StreamReader]::new($stream)
try { $decision = $reader.ReadToEnd() } finally { $reader.Dispose() }
[pscustomobject]@{ Capture = $capture; Decision = $decision; Baseline = $baseline } |
    ConvertTo-Json -Depth 5 -Compress
'@
        $moduleRoot = Join-Path $repoRoot 'scripts\skalary'
        Import-Module (Join-Path $moduleRoot 'SecretGuard.psm1') -DisableNameChecking
        for ($visit = 0; $visit -lt $messages.Count; $visit++) {
            @(Find-HighConfidenceSecret -Value $messages[$visit]).Count | Should -Be 0
            $noteArgs = @{
                Kind = 'Capture'; PlanDir = $planDir; RepoRoot = $root; Phase = 1; Step = '1.1'
                Concern = 'correctness-reliability'; Requirement = @('REQ-1'); Message = $messages[$visit]
            }
            $note = & (Join-Path $moduleRoot 'Add-WorkflowNote.ps1') @noteArgs
            $note.Appended | Should -BeTrue
            $reader = [powershell]::Create()
            try {
                [void]$reader.AddScript($readScript).AddArgument($moduleRoot).AddArgument($root).AddArgument($visit -eq 2)
                $output = $reader.Invoke()
                if ($reader.HadErrors) { throw "Fresh follow-up reader failed: $($reader.Streams.Error -join '; ')" }
            }
            finally {
                $reader.Dispose()
            }
            $fresh = ($output -join "`n") | ConvertFrom-Json
            if ($visit -eq 2) {
                $fresh.Baseline.Status | Should -Be 'ready'
                $fresh.Baseline.BaselineCommit | Should -BeExactly $baseline
            }
            $fresh.Decision | Should -Match 'DEC-1 - one attempt'
            $fresh.Capture | Should -Match 'request summary: surface upload failures without delay; interpretation: retain one attempt'
            $fresh.Capture | Should -Match 'Open question: Should failure reporting retain one attempt\? Owner: /cip original planning conversation, retry behavior gate. Affected: REQ-1, DEC-1'
            if ($visit -eq 0) {
                $fresh.Capture | Should -Match 'Disposition: open'
                $fresh.Capture | Should -Not -Match 'selection:|Disposition: resolved'
            }
            if ($visit -eq 1) {
                $fresh.Capture | Should -Match '(?s)explanation requested:.*?Disposition: open'
                $fresh.Capture | Should -Not -Match 'Disposition: resolved'
            }
            if ($visit -ge 2) {
                $fresh.Capture | Should -Match '(?s)selection: a single attempt with manual retry.*?Disposition: resolved.*?assets/decisions.md DEC-1.*?assets/requirements.md REQ-1'
            }
            if ($visit -eq 3) {
                $fresh.Capture | Should -Match '(?s)selection: two automatic retries.*?Disposition: proposed, awaiting scoped operator reconfirmation.*?stop affected work.*?Effective decision remains DEC-1'
            }
            $changed = @(Invoke-PlanWorkflowGit $root @('diff', 'HEAD', '--name-only', '--'))
            $changed.Count | Should -Be 0
            (Get-Content (Join-Path $planDir 'plan.md') -Raw) | Should -BeExactly $planText
            $untracked = @(Invoke-PlanWorkflowGit $root @('ls-files', '--others', '--exclude-standard'))
            $untracked.Count | Should -Be 1
            $untracked[0] | Should -BeExactly 'docs/implementation-plans/standalone-2026-12-05-abc123-upload-reporting/assets/logs/capture.md'
            Test-Path (Join-Path $planDir 'capture.md') | Should -BeFalse
        }
        Write-Host 'Four disposable capture visits reread in fresh PowerShell runspaces; protected baseline and checklist unchanged. Not live-host or model-resume qualification.'
    }

    It 'test:PlanWorkflow.PlanOnlyDiff inspects separate real Git patches and refuses mixed requests' {
        $ci = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\SKILL.md'
        ) -Raw
        $cip = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md'
        ) -Raw
        foreach ($skill in @($ci, $cip)) {
            $skill = [regex]::Replace($skill, '\s+', ' ')
            $skill | Should -Match 'Plan publication is request-triggered only'
            $skill | Should -Match 'unrequested or declined plan PR does not block `/ci`'
        }
        $ci | Should -Match '(?s)assets/decision-protocol\.md.*?create-implementation-plan.*?cip.*?admitted native source'
        $cip | Should -Match '\[requested plan publication\]\(\./assets/decision-protocol\.md#requested-plan-publication\)'
        $ciManifest = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\continue-implementation\plugin.json'
        ) -Raw | ConvertFrom-Json
        $cipManifest = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\plugin.json'
        ) -Raw | ConvertFrom-Json
        $ciManifest.dependencies | Should -Contain 'create-implementation-plan'
        $cipManifest.files.src | Should -Contain 'skills/cip/assets/decision-protocol.md'
        $protocol = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\decision-protocol.md'
        ) -Raw
        $section = [regex]::Match($protocol,
            '(?s)## Requested plan publication\r?\n(?<section>.*?)\r?\n## '
        ).Groups['section'].Value
        $section | Should -Not -BeNullOrEmpty
        $paths = @(
            'docs\operator-guide\planning.md'
            'docs\operator-guide\implementation.md'
        )
        $texts = @($section) + @($paths | ForEach-Object {
                Get-Content -LiteralPath (Join-Path $repoRoot $_) -Raw
            })
        foreach ($text in $texts) {
            $text = [regex]::Replace($text, '\s+', ' ')
            $text | Should -Match 'Plan publication is request-triggered only'
            $text | Should -Match '(?s)(?:Do not offer|does not offer) a plan PR automatically at (?:planning )?handoff\s*or when only implementation publication was requested'
            $text | Should -Match 'unrequested or declined plan PR does not\s*block `/ci`'
            $text | Should -Match '(?s)full commit SHAs.*?selected plan.*?planning assets'
            $text | Should -Match 'execution progress, logs, usage or\s*journals'
            $text | Should -Match '(?s)implementation (?:base|patch).*?already\s*contains?.*?established plan history'
            $text | Should -Match 'excludes? (?:the\s*)?initial planning delta'
            $text | Should -Match '(?i)mixed, stale, missing or unprovable'
            $text | Should -Match 'withhold\s*publication(?:, not local execution| only)'
            $text | Should -Match '(?s)(?:Do not|do not|never) retarget, move commits or repair history\s*automatically'
            $text | Should -Match '(?s)Recheck.*?actual refs.*?separately authorized publisher action'
            $text | Should -Match 'remote review/merge prerequisite'
            $text | Should -Match 'implementation review layer'
        }

        $guide = Get-Content -LiteralPath (Join-Path $repoRoot 'docs\operator-guide\planning.md') -Raw
        $section = ($guide -split '## Requested plan publication', 2)[1]
        $commands = [regex]::Match($section, '(?s)```powershell\r?\n(?<code>.*?)```').Groups['code'].Value
        $commands | Should -Not -BeNullOrEmpty
        $section | Should -Match 'Inspect unfiltered diffs'
        $section | Should -Match 'failed\s*command as missing proof'

        $root = Join-Path $TestDrive 'plan-only-diff'
        New-Item -ItemType Directory -Path $root | Out-Null
        Invoke-PlanWorkflowGit $root @('init', '--quiet', '--initial-branch=main') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.name', 'Plan Workflow Fixture') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.email', 'plan-workflow@example.invalid') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'core.autocrlf', 'false') | Out-Null
        Set-Content -LiteralPath (Join-Path $root 'product.txt') -Value 'Before implementation'
        Invoke-PlanWorkflowGit $root @('add', '--', 'product.txt') | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'product baseline') | Out-Null
        $planBase = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        $planDirectory = 'docs/implementation-plans/standalone-2026-12-05-abc123-plan-diff'
        $assets = Join-Path $root ($planDirectory.Replace('/', '\') + '\assets')
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        $planText = @(
            '# abc123 - plan-diff'
            '<!-- plan-id: abc123 -->'
            '<!-- cip-stage: drafted -->'
            ('<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->')
            ''
            '## Assets'
            ''
            '- Intent - [assets/intent.md](assets/intent.md)'
            '- Requirements - [assets/requirements.md](assets/requirements.md)'
            '- Risks - [assets/risks.md](assets/risks.md)'
            '- Decisions - [assets/decisions.md](assets/decisions.md)'
            ''
            '## Phase 1: Product change'
            ''
            '- [ ] 1.1 Change product `S`'
        ) -join "`n"
        $planPath = Join-Path $root ($planDirectory.Replace('/', '\') + '\plan.md')
        Set-Content -LiteralPath $planPath -Value $planText -NoNewline
        foreach ($kind in @('intent', 'requirements', 'risks', 'decisions')) {
            Set-Content -LiteralPath (Join-Path $assets "$kind.md") -Value "# $kind"
        }
        Invoke-PlanWorkflowGit $root @('add', '--', $planDirectory) | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'confirmed plan only') | Out-Null
        $planHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        Import-Module (Join-Path $repoRoot 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
        (Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference 'abc123').BaselineCommit |
            Should -BeExactly $planHead
        $implementationBase = $planHead
        Set-Content -LiteralPath (Join-Path $root 'product.txt') -Value 'Implemented'
        Set-Content -LiteralPath $planPath -Value $planText.Replace('- [ ] 1.1', '- [x] 1.1') -NoNewline
        Invoke-PlanWorkflowGit $root @('add', '--', 'product.txt', "$planDirectory/plan.md") | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'implementation and progress') | Out-Null
        $implementationHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]
        (Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference 'abc123').Status | Should -Be 'ready'

        Push-Location $root
        try {
            $lines = @($commands.Trim() -split '\r?\n')
            $lines.Count | Should -Be 4
            $planningNames = @(& ([scriptblock]::Create($lines[0])))
            $LASTEXITCODE | Should -Be 0
            $planningPatch = (& ([scriptblock]::Create($lines[1]))) -join "`n"
            $LASTEXITCODE | Should -Be 0
            $implementationNames = @(& ([scriptblock]::Create($lines[2])))
            $LASTEXITCODE | Should -Be 0
            $implementationPatch = (& ([scriptblock]::Create($lines[3]))) -join "`n"
            $LASTEXITCODE | Should -Be 0
        }
        finally {
            Pop-Location
        }

        $planningNames.Count | Should -Be 5
        foreach ($name in $planningNames) {
            $name | Should -Match ('^A\s+' + [regex]::Escape("$planDirectory/"))
        }
        $planningPatch | Should -Match '\+<!-- planning-confirmed:'
        $planningPatch | Should -Not -Match 'product\.txt|\+\- \[x\]'
        $implementationNames.Count | Should -Be 2
        $implementationNames | Should -Contain "M`tproduct.txt"
        $implementationNames | Should -Contain "M`t$planDirectory/plan.md"
        $implementationPatch | Should -Match '\+Implemented'
        $implementationPatch | Should -Match '\+\- \[x\] 1\.1'
        $implementationPatch | Should -Not -Match 'new file mode|\+<!-- planning-confirmed:'
        Write-Host "Plan-only patch: $planBase -> $planHead ($($planningNames.Count) planning files)."
        Write-Host "Implementation patch: $implementationBase -> $implementationHead (product and progress, no initial planning delta)."

        $mixedNames = Invoke-PlanWorkflowGit $root @('diff', '--name-only', $planBase, $implementationHead, '--')
        $mixedNames | Should -Contain 'product.txt'
        $mixedPatch = (Invoke-PlanWorkflowGit $root @('diff', $planBase, $implementationHead, '--')) -join "`n"
        $mixedPatch | Should -Match '\+\- \[x\] 1\.1'
        Write-Host "Refused plan pair $planBase -> ${implementationHead}: product.txt and execution progress; no publication."

        $repeatedNames = Invoke-PlanWorkflowGit $root @('diff', '--name-status', $planBase, $implementationHead, '--')
        $repeatedNames | Should -Contain "A`t$planDirectory/assets/intent.md"
        Write-Host "Refused implementation pair $planBase -> ${implementationHead}: initial planning delta repeated; no retarget."

        Set-Content -LiteralPath (Join-Path $assets 'ai-credits.json') -Value '{"total":1}'
        Invoke-PlanWorkflowGit $root @('add', '--', "$planDirectory/assets/ai-credits.json") | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'execution usage only') | Out-Null
        $usageHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]
        $usageNames = Invoke-PlanWorkflowGit $root @('diff', '--name-only', $planHead, $usageHead, '--')
        $usageNames | Should -Contain "$planDirectory/assets/ai-credits.json"
        Write-Host "Refused plan pair $planHead -> ${usageHead}: usage inside plan assets is not planning; no publication."
    }
}
