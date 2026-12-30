#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'App CI worker boundaries and integration' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:resultScript = Join-Path $script:repo 'scripts\skalary\Test-AppCiWorkerResult.ps1'
        $script:rootSkill = Get-Content (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\SKILL.md') -Raw
        $script:coordinatedRoutes = Get-Content (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\assets\coordinated-routes.md') -Raw
        $script:guide = Get-Content (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\assets\app-coordinator.md') -Raw
        $script:workerInstructions = Get-Content (Join-Path $script:repo 'plugins\autopilot\agents\autopilot.agent.md') -Raw
        $script:launch = Get-Content (Join-Path $script:repo 'plugins\autopilot\scripts\launch.ps1') -Raw
        Import-Module (Join-Path $script:repo 'scripts\skalary\PlanState.psm1') -Force -DisableNameChecking
        function Invoke-FixtureGit([string]$Root, [string[]]$Argument) {
            $output = @(& git -C $Root @Argument 2>&1)
            if ($LASTEXITCODE -ne 0) { throw "Fixture git failed: $($output -join ' ')" }
            return ($output -join "`n").Trim()
        }

        function Commit-Worker {
            Invoke-FixtureGit $script:worker @('add', '.') | Out-Null
            Invoke-FixtureGit $script:worker @('commit', '-qm', 'worker') | Out-Null
        }
        function Complete-Step([string]$Id) {
            $text = Get-Content $script:workerPlan -Raw
            $text = $text.Replace("- [ ] $Id ", "- [x] $Id ")
            Set-Content $script:workerPlan $text -NoNewline
        }
        function Result([int]$Phase = 1) {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:start -Phase $Phase
        }
        function Prepare-Finalization([switch]$ChangeSourceAfterReview, [switch]$HistoricalFeedback) {
            $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
            Set-Content $plan ((Get-Content $plan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
            if ($HistoricalFeedback) {
                $feedback = New-Item -ItemType Directory (Join-Path $script:integration 'docs\feedback')
                Set-Content (Join-Path $feedback.FullName 'recent-learning.md') 'Historical note from an unrelated plan.'
            }
            Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
            Invoke-FixtureGit $script:integration @('commit', '-qm', 'operator-approved completed fixture') | Out-Null
            $script:start = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
            Invoke-FixtureGit $script:worker @('merge', '--ff-only', $script:start) | Out-Null
            if ($ChangeSourceAfterReview) {
                Set-Content (Join-Path $script:worker 'unexpected-source.txt') 'source drift'
                Commit-Worker
            }
            & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') `
                -RepoRoot $script:worker -Plan abc123 | Out-Null
            Commit-Worker
        }
    }
    BeforeEach {
        $script:scratch = Join-Path $script:repo ('tests\.app-ci-' + [guid]::NewGuid().ToString('N'))
        $script:integration = Join-Path $script:scratch 'integration'
        $script:worker = Join-Path $script:scratch 'worker'
        $script:folder = 'standalone-2026-01-01-abc123-fixture'
        $planDir = Join-Path $script:integration "docs\implementation-plans\$script:folder"
        $assets = Join-Path $planDir 'assets'
        New-Item -ItemType Directory $assets -Force | Out-Null
        Set-Content (Join-Path $planDir 'plan.md') @'
# abc123: Fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Assets

- [Intent](assets/intent.md)
- Requirements - [assets/requirements.md](assets/requirements.md)
- Risks - [assets/risks.md](assets/risks.md)
- Decisions - [assets/decisions.md](assets/decisions.md)

## Phase 1: First

- [ ] 1.1 First AI `S`
- [ ] 1.2 Human @human `S`
- [ ] 1.3 Dependent [after: 1.2] `S`

## Phase 2: Second

- [ ] 2.1 Later AI `S`
'@
        Set-Content (Join-Path $assets 'intent.md') @'
# Intent

## Goal

Preserve fixture.

## Desired outcome

Scoped committed progress.

## Success signals

Exact-head verified acceptance.

## Non-goals

No unrelated work.

## Definition of done

Current evidence and committed scope.
'@
        Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

Existing Git and plan helpers.

## Program flow

```mermaid
flowchart TD
  A[Confirmed source] --> B[Scoped worker]
```
'@
        Set-Content (Join-Path $assets 'requirements.md') "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Fixture | file:plan.md#exists | 1.1 |"
        Set-Content (Join-Path $assets 'risks.md') "# Risks`n`n| ID | Risk | Likelihood | Impact | Mitigation | Steps |`n|---|---|---|---|---|---|`n| RISK-1 | Drift | Low | Low | Preserve | 1.1 |"
        Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n`n- Preserve fixture."
        Set-Content (Join-Path $script:integration '.gitattributes') '* text=auto eol=lf'
        Invoke-FixtureGit $script:integration @('init', '-q', '--initial-branch=main') | Out-Null
        Invoke-FixtureGit $script:integration @('config', 'user.name', 'Fixture') | Out-Null
        Invoke-FixtureGit $script:integration @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        & (Join-Path $script:repo 'plugins\create-implementation-plan\skills\cip\scripts\Set-PlanStage.ps1') `
            -PlanFile (Join-Path $planDir 'plan.md') -Stage drafted -ConfirmPlanningContext | Out-Null
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'confirmed') | Out-Null
        $script:start = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        Invoke-FixtureGit $script:integration @('worktree', 'add', '-q', '-b', 'worker', $script:worker, $script:start) | Out-Null
        $script:workerPlan = Join-Path $script:worker "docs\implementation-plans\$script:folder\plan.md"
    }
    AfterEach {
        if (Test-Path $script:scratch) {
            Remove-Item -LiteralPath $script:scratch -Recurse -Force
        }
    }

    It 'test:AppCi.LocalImplementor reuses the worktree across accepted unchecked candidates' {
        $integrationPlan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        $exclude = Invoke-FixtureGit $script:worker @('rev-parse', '--path-format=absolute', '--git-path', 'info/exclude')
        Add-Content -LiteralPath $exclude -Value 'setup-cache/'
        $cache = Join-Path $script:worker 'setup-cache'
        New-Item -ItemType Directory -Path $cache | Out-Null
        $setup = Join-Path $cache 'restore.txt'
        Set-Content -LiteralPath $setup 'already restored'
        $base = $script:start
        foreach ($step in @('1.1', '2.1')) {
            Set-Content -LiteralPath (Join-Path $script:worker 'feature.txt') "usable $step"
            Commit-Worker
            $head = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
            $request = @{
                IntegrationRoot = $script:integration; WorkerRoot = $script:worker; PlanReference = 'abc123'
                ExpectedStartCommit = $base; ExpectedIntegrationCommit = $base; StepId = $step; WritePath = 'feature.txt'
            }
            if ($step -eq '1.1') {
                { & $script:resultScript @request } | Should -Throw '*no newly completed AI step*'
            }
            $result = & $script:resultScript @request -CandidateCommit $head
            $result.Status | Should -BeExactly 'candidate'
            $result.WorkerCommit | Should -BeExactly $head
            $result.CompletedSteps | Should -BeNullOrEmpty
            $result.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
            (Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')) | Should -BeExactly $base
            Get-Content -LiteralPath $integrationPlan -Raw | Should -Match ([regex]::Escape("- [ ] $step "))

            Invoke-FixtureGit $script:integration @('merge', '--ff-only', $head) | Out-Null
            $progress = (Get-Content -LiteralPath $integrationPlan -Raw).Replace("- [ ] $step ", "- [x] $step ")
            Set-Content -LiteralPath $integrationPlan -Value $progress -NoNewline
            Invoke-FixtureGit $script:integration @('add', '--', $integrationPlan) | Out-Null
            Invoke-FixtureGit $script:integration @('commit', '-qm', "accept $step") | Out-Null
            $base = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
            Invoke-FixtureGit $script:worker @('merge', '--ff-only', $base) | Out-Null
        }
        Get-Content -LiteralPath $setup | Should -BeExactly 'already restored'
        Get-Content -LiteralPath $integrationPlan -Raw | Should -Match '(?s)- \[x\] 1\.1.*- \[ \] 1\.2.*- \[ \] 1\.3.*- \[x\] 2\.1'
        $worktrees = Invoke-FixtureGit $script:integration @('worktree', 'list', '--porcelain')
        [regex]::Matches($worktrees, '(?m)^worktree ').Count | Should -Be 2
    }

    It 'test:AppCi.LocalImplementor refuses a moved candidate, out-of-scope change, or blocked assignment' {
        Set-Content -LiteralPath (Join-Path $script:worker 'unrelated.txt') 'Not the declared outcome'
        Commit-Worker
        $head = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        $request = @{
            IntegrationRoot = $script:integration; WorkerRoot = $script:worker; PlanReference = 'abc123'
            ExpectedStartCommit = $script:start; ExpectedIntegrationCommit = $script:start
            StepId = '1.1'; WritePath = 'feature.txt'
        }
        { & $script:resultScript @request -CandidateCommit $script:start } | Should -Throw '*exact reported worker HEAD*'
        { & $script:resultScript @request -CandidateCommit $head } | Should -Throw '*outside its declared write scope*'
        $request.StepId = '1.3'
        { & $script:resultScript @request -CandidateCommit $head } | Should -Throw '*dependency-ready AI assignment*'
        Set-Content -LiteralPath (Join-Path $script:integration 'owner-change.txt') 'New integration content'
        Invoke-FixtureGit $script:integration @('add', '--', 'owner-change.txt') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'owner changed the base') | Out-Null
        $request.ExpectedIntegrationCommit = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        $request.StepId = '1.1'
        { & $script:resultScript @request -CandidateCommit $head } | Should -Throw '*unchanged integration base*'
    }

    It 'test:AppCi.LocalImplementor refuses a candidate that attempts to mark its own progress' {
        Complete-Step '1.1'
        Commit-Worker
        $head = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        { & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
            -PlanReference abc123 -ExpectedStartCommit $script:start -ExpectedIntegrationCommit $script:start `
            -StepId '1.1' -WritePath 'feature.txt' -CandidateCommit $head } | Should -Throw '*coordinator owns checklist progress*'
    }

    It 'test:FactoryFeedback.TerminalReplay accepts app archival without learning and rejects post-review source restoration' {
        Set-Content $script:workerPlan ((Get-Content $script:workerPlan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
        Commit-Worker
        $source = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        # This fixture marks the pre-existing human steps in the integration owner before admission.
        Invoke-FixtureGit $script:integration @('merge', '--ff-only', $source) | Out-Null
        $script:start = $source
        & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -RepoRoot $script:worker -Plan abc123 | Out-Null
        Commit-Worker
        $review = [pscustomobject]@{ Kind = 'cr'; Status = 'complete'; Verdict = 'clean'
            Source = $source; Scope = @('fixture'); Tasks = @([pscustomobject]@{ Status = 'complete' })
            Findings = @(); PlanId = 'abc123' }
        $requestArgs = @{ IntegrationRoot = $script:integration; WorkerRoot = $script:worker; PlanReference = 'abc123'
            ExpectedStartCommit = $source; Finalization = $true; ReviewedSourceCommit = $source
            RunId = 'run-1'; ActiveReviewResult = $review; RequestedScope = @('fixture') }
        (& $script:resultScript @requestArgs).Status | Should -Be 'finalized'
        Test-Path (Join-Path $script:worker 'docs\feedback\recent-learning.md') | Should -BeFalse
        $temporary = Join-Path $script:worker "docs\implementation-plans\archived\$script:folder\assets\unreviewed.md"
        Set-Content $temporary 'Unreviewed lifecycle asset.'
        Commit-Worker
        Remove-Item -LiteralPath $temporary
        Commit-Worker
        { & $script:resultScript @requestArgs } | Should -Throw '*unrelated post-review asset*'
        $asset = Join-Path $script:worker "docs\implementation-plans\archived\$script:folder\assets\design.md"
        $original = Get-Content $asset -Raw
        Set-Content $asset ($original + "`nUnreviewed design")
        Commit-Worker
        Set-Content $asset $original -NoNewline
        Commit-Worker
        { & $script:resultScript @requestArgs } | Should -Throw '*even if later restored*'
    }
    It 'test:AppCi.ReviewedPlanCompletion rejects an unfinished step at the reviewed commit even if later restored' {
        Set-Content $script:workerPlan ((Get-Content $script:workerPlan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
        Commit-Worker
        $start = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        Invoke-FixtureGit $script:integration @('merge', '--ff-only', $start) | Out-Null
        Set-Content $script:workerPlan ((Get-Content $script:workerPlan -Raw).Replace('[x] 2.1', '[ ] 2.1')) -NoNewline
        Commit-Worker
        $unfinished = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        Complete-Step '2.1'
        Commit-Worker
        & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -RepoRoot $script:worker -Plan abc123 | Out-Null
        Commit-Worker
        { & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
            -PlanReference abc123 -ExpectedStartCommit $start -ReviewedSourceCommit $unfinished `
            -RunId 'run-1' -Finalization } | Should -Throw '*Journal finalization source is not a completed active plan*'
    }

    It 'test:VersionAdvisory.Awareness requires current run awareness without waiving admission checks' {
        $coordinatedRoutes | Should -Match 'Confirm-CiRuntimeAwareness -Journal'
        $coordinatedRoutes | Should -Match 'Require `Status: ready`\s+before dispatch/execution'
        $coordinatedRoutes | Should -Match 'mixed details/selection responses leave awareness admission pending'
        $guide | Should -Match 'unattended-decissions\.md'
        $guide | Should -Match 'exact run ID, owner, explicit'
        $guide | Should -Match 'Reuse that same-run\s+entry on resume/later drift'
        $guide | Should -Match 'legacy runs obtain missing awareness once and new runs need their'
        $guide | Should -Match 'workers inherit it without a\s+prompt'
        $guide | Should -Match 'unknown installed provenance never block launch'
        $guide | Should -Match 'Do not create another\s+awareness record or treat it as effect permission'
        $agent = Get-Content (Join-Path $script:repo 'plugins\autopilot\agents\autopilot.agent.md') -Raw
        $agent | Should -Match 'once-per-run awareness'
        $agent | Should -Match 'never prompt or\s+self-acknowledge'
        $agent | Should -Match 'Resume/later drift only warn'
        $agent | Should -Match 'capability/model, criteria/product-source or journal integrity'
    }

    It 'test:AppCi.WorkerKickoff binds exact full-session identity and review ownership' {
        $agent = Get-Content (Join-Path $script:repo 'plugins\autopilot\agents\autopilot.agent.md') -Raw
        $autopilotSkill = Get-Content (Join-Path $script:repo 'plugins\autopilot\skills\autopilot\SKILL.md') -Raw
        foreach ($handoff in @($guide, $agent, $autopilotSkill)) {
            $handoff | Should -Match 'same-context review ownership'
            $handoff | Should -Match 'permitted report'
            $handoff | Should -Match 'before dispatch'
            $handoff | Should -Match 'borrow the owner''s live review'
            $handoff | Should -Match 'atomic source/progress'
            $handoff | Should -Match 'scoped decision'
            $handoff | Should -Match '(?i)source-only results (are|remain) refused'
            $handoff | Should -Match '-EvidenceTestId'
            $handoff | Should -Match '-EvidenceResultPath'
            $handoff | Should -Match 'not an\s+authority receipt'
            $handoff | Should -Match 'inspect and remove the exact output'
        }
        $guide | Should -Match 'previously admitted kickoffs keep their settings'
        $guide | Should -Match 'No phase/child PR, recursive coordinator or whole-plan loop'
        $guide | Should -Match 'distinct worktree and exact HEAD before mutation'
        $guide | Should -Match 'repeat the baseline'
        $guide | Should -Match 'Native mode supplies the\s+admitted companion list/payload digest \(publisher/revision for a snapshot\)'
        $guide | Should -Match 'Known incompatibility, host rejection or reported\s+substitution stops'
    }

    It 'test:AppCi.KickoffContext renders the explicit role tier without a coordinator settings workaround' {
        $ciRoot = Join-Path $script:repo 'plugins\continue-implementation\skills\ci'
        $projectId = 'fixture-project'
        $integrationBranch = 'fixture-branch'
        $agentSelector = 'autopilot:autopilot'
        $workerPrompt = "Scoped kickoff`nwith exact source and native admission."
        $stageForModelCheck = $false
        $unsupportedKickoffFields = @()
        $example = [regex]::Match($guide, '(?s)### Local session kickoff.*?```powershell\s*(?<render>.*?)\s*```')
        $example.Success | Should -BeTrue
        $render = [scriptblock]::Create($example.Groups['render'].Value)
        $expectedSettings = @{
            Implementor = @{ Model = 'gpt-6.2-sol'; Effort = 'xhigh' }
            Coordinator = @{ Model = 'gpt-6.3-astra'; Effort = 'high' }
            Finalizer   = @{ Model = 'gpt-6.3-astra'; Effort = 'high' }
        }
        foreach ($role in $expectedSettings.Keys) {
            $expected = $expectedSettings[$role]
            $request = & $render | ConvertFrom-Json -AsHashtable
            $request.project_id | Should -BeExactly $projectId
            $request.execution_location | Should -BeExactly 'local'
            $request.workspace_type | Should -BeExactly 'worktree'
            $request.base_branch | Should -BeExactly $integrationBranch
            $request.coordinate_with_creator | Should -BeTrue
            $request.kickoff.Contains('auto_tier') | Should -BeFalse
            $request.kickoff.model | Should -BeExactly $expected.Model
            $request.kickoff.reasoning_effort | Should -BeExactly $expected.Effort
            $request.kickoff.context_tier | Should -BeExactly 'default'
            $request.kickoff.agent | Should -BeExactly $agentSelector
            $request.kickoff.mode | Should -BeExactly 'interactive'
            $request.kickoff.prompt | Should -BeExactly $workerPrompt
        }
        $role = 'Unknown'
        { & $render } | Should -Throw '*Missing or incomplete App kickoff profile for Unknown*'

        $guide | Should -Match 'Never ask the operator to switch the initiating coordinator'
        $guide | Should -Match 'For retained routes,\s+stop the affected launch with `42`'
        $guide | Should -Match 'Do not silently dispatch work in an\s+inherited\s+or substituted tier'
        $local = Get-Content (Join-Path $ciRoot 'assets\local-implementor.md') -Raw
        $local | Should -Match 'Pass the profile''s context in `kickoff\.context_tier`, even when it is `"default"`'
    }

    It 'test:AppCi.ModelHandshake stages the implementor without leaking its assignment' {
        $ciRoot = Join-Path $script:repo 'plugins\continue-implementation\skills\ci'
        $projectId = 'fixture-project'
        $integrationBranch = 'fixture-branch'
        $agentSelector = 'autopilot:autopilot'
        $workerPrompt = "App CI plan implementor. Work on the admitted step."
        $role = 'Implementor'
        $example = [regex]::Match($guide, '(?s)### Local session kickoff.*?```powershell\s*(?<render>.*?)\s*```')
        $render = [scriptblock]::Create($example.Groups['render'].Value)

        $stageForModelCheck = $false
        $unsupportedKickoffFields = @()
        $expected = & $render | ConvertFrom-Json -AsHashtable
        $stageForModelCheck = $true
        $request = & $render | ConvertFrom-Json -AsHashtable
        $request.kickoff.context_tier | Should -BeExactly $expected.kickoff.context_tier
        $request.notify_on_idle | Should -BeExactly 'once'
        $request.kickoff.prompt | Should -Match '^App CI implementor setup only\.'
        $request.kickoff.prompt | Should -Not -Match ([regex]::Escape($workerPrompt))
        $request.kickoff.prompt | Should -Match 'host-provided model identity, reasoning effort and context tier'
        $request.kickoff.prompt | Should -Match 'naming the source of each observation'
        $request.kickoff.prompt | Should -Match 'unavailable fields as unknown'
        $request.kickoff.prompt | Should -Match 'never infer settings'
        $request.kickoff.prompt | Should -Match 'send_session_message.*otherwise return it in your startup reply'
        $request.kickoff.prompt | Should -Match 'No other tools.*End this turn and wait'
        $expected.kickoff.prompt = $request.kickoff.prompt
        $expected['notify_on_idle'] = 'once'
        ($request | ConvertTo-Json -Depth 3 -Compress) |
            Should -BeExactly ($expected | ConvertTo-Json -Depth 3 -Compress)

        foreach ($role in 'Coordinator', 'Finalizer') {
            { & $render } | Should -Throw '*Model settings setup is only for the ordinary App implementor*'
        }
    }

    It 'test:AppCi.ModelHandshake omits only unsupported setup settings without weakening retained requests' {
        $ciRoot = Join-Path $script:repo 'plugins\continue-implementation\skills\ci'
        $projectId = 'fixture-project'
        $integrationBranch = 'fixture-branch'
        $agentSelector = 'autopilot:autopilot'
        $workerPrompt = 'App CI plan implementor. Work on the admitted step.'
        $role = 'Implementor'
        $stageForModelCheck = $true
        $unsupportedKickoffFields = @()
        $example = [regex]::Match($guide, '(?s)### Local session kickoff.*?```powershell\s*(?<render>.*?)\s*```')
        $render = [scriptblock]::Create($example.Groups['render'].Value)
        $expected = & $render | ConvertFrom-Json -AsHashtable
        foreach ($field in 'model', 'reasoning_effort', 'context_tier') {
            $unsupportedKickoffFields = @($field)
            $request = & $render | ConvertFrom-Json -AsHashtable
            $request.kickoff.Contains($field) | Should -BeFalse
            $request.kickoff[$field] = $expected.kickoff[$field]
            foreach ($key in $expected.kickoff.Keys) {
                $request.kickoff[$key] | Should -BeExactly $expected.kickoff[$key]
            }
        }
        $unsupportedKickoffFields = @('agent')
        { & $render } | Should -Throw '*Only unsupported model settings may be omitted*'
        $unsupportedKickoffFields = @('context_tier')
        $stageForModelCheck = $false
        { & $render } | Should -Throw '*Only unsupported model settings may be omitted*'
    }

    It 'test:AppCi.ModelHandshake asks promptly on unknown or mismatched settings and never self-approves' {
        $ciRoot = Join-Path $script:repo 'plugins\continue-implementation\skills\ci'
        $local = Get-Content (Join-Path $ciRoot 'assets\local-implementor.md') -Raw
        $normalized = [regex]::Replace($local, '\s+', ' ')
        $normalized | Should -Match 'For every fresh ordinary App implementor'
        $normalized | Should -Match 'A rejected request stops for operator guidance; do not experiment.*retry models'
        $normalized | Should -Match 'Compare model, effort and context field by field'
        $normalized | Should -Match 'host-observed settings take precedence over self-report'
        $normalized | Should -Match 'If every field is reported and matches, send the original assignment'
        $normalized | Should -Match 'On any mismatch or unknown, promptly show expected versus observed settings and their sources'
        $normalized | Should -Match 'Expected context: `default`\. Observed: unknown'
        $normalized | Should -Match 'Distinguish an unreported context from a launch tool that could not express the requested value'
        $normalized | Should -Match 'If there is no context control.*do not ask the operator to select Standard or switch to Auto/Fusion'
        $normalized | Should -Match '(?s)I set the expected settings.*one fresh setup-only report.*Continue with the worker''s current settings.*Pause this run.*I need more details'
        $normalized | Should -Match 'Default to \*\*Pause this run\*\*'
        $normalized | Should -Match 'ambiguous/details reply does not release the gate'
        $normalized | Should -Match 'cannot waive a model, effort or context required by the confirmed plan'
        $normalized | Should -Match 'unattended owner.*never self-approves'
        $normalized | Should -Match 'CLI/container and retained coordinated routes keep their existing contracts'
        $normalized | Should -Match 'Send the original first assignment to the same child'
        $normalizedWorker = [regex]::Replace($workerInstructions, '\s+', ' ')
        $normalizedWorker | Should -Match 'App CI implementor setup only.*host-provided model identity.*unavailable fields are \*\*unknown\*\*'
        $normalizedWorker | Should -Match 'Self-report is not verified runtime telemetry'
        $normalizedWorker | Should -Match 'Make no other tool calls: no file access, edits, commands, delegates or plan work'
    }
    It 'test:AppCi.ProofCheckpoint yields before another batch and requires same-session owner verification' {
        foreach ($instructions in @($guide, $workerInstructions)) {
            $normalized = [regex]::Replace($instructions, '\s+', ' ')
            $normalized | Should -Match 'coordinator-named small proof'
            $normalized | Should -Match '(?:ends its turn|end your turn) before starting another batch'
            $normalized | Should -Match 'blocker'
            $normalized | Should -Match 'exact source commit'
            $normalized | Should -Match 'evidence location'
            $normalized | Should -Match 'Missing, stale or mismatched evidence'
            $normalized | Should -Match 'does not mark the step or replace final-result acceptance or integration'
            $idleIndex = $normalized.IndexOf('idle', [StringComparison]::OrdinalIgnoreCase)
            $evidenceIndex = $normalized.IndexOf('inspect the actual evidence', [StringComparison]::OrdinalIgnoreCase)
            $continuationIndex = [regex]::Match($normalized, 'explicitly continu(?:e|ing) the same worker session').Index
            ($idleIndex -ge 0 -and $idleIndex -lt $evidenceIndex -and $evidenceIndex -lt $continuationIndex) |
                Should -BeTrue
        }
        $normalizedGuide = [regex]::Replace($guide, '\s+', ' ')
        $normalizedGuide | Should -Match 'tied to the assigned outcome'
        $normalizedGuide | Should -Match 'reuse existing messages and plan context, with no new schema'
        $normalizedGuide | Should -Match 'not a timer, poll'
    }
    It 'test:AppCi.CheckpointIntervention specifies cooperative owner judgment' {
        $normalized = [regex]::Replace($guide, '\s+', ' ')
        $normalized | Should -Match 'confirmed outcome, acceptable alternatives and constraints'
        $normalized | Should -Match 'verified narrowing of a relevant blocker counts as progress'
        $normalized | Should -Match 'failed experiment can count when it rules out an approach'
        $normalized | Should -Match 'File churn, repeated failures or passing tests for an unnecessary subsystem are not progress'
        $normalized | Should -Match 'at most one goal-aligned correction'
        $normalized | Should -Match 'preserve the work and pause only that slice'
        $normalized | Should -Match 'Independent admitted work may continue'
        $normalized | Should -Match 'omission is neither failed progress nor delivered proof'
        $normalized | Should -Match 'missing proof is not an omission'
        $normalized | Should -Match 'legacy plans, do not infer priorities or omission authority'
        $normalized | Should -Match 'Neither correction nor omission changes a confirmed limit'
    }
    It 'test:AppCi.CheckpointRecovery specifies same-worker reconciliation without replay' {
        $normalized = [regex]::Replace($guide, '\s+', ' ')
        $normalized | Should -Match 'same run, owner, worker session, assignment, criteria baseline, source, acknowledged proof and correction usage'
        $normalized | Should -Match 'Reinspect the actual proof and source'
        $normalized | Should -Match 'no recorded continuation intent may receive its first continuation'
        $normalized | Should -Match 'Append the continuation intent to the existing owner record and append a slice `decision`/`started` event referencing that record, worker session and latest acknowledged source before sending it'
        $normalized | Should -Match 'Treat recorded intent without a known outcome as an unknown effect'
        $normalized | Should -Match 'Append its use to the existing owner record and append a slice `decision`/`started` event referencing that record, worker session and source before sending it'
        $normalized | Should -Match 'missing event does not establish an unsent action'
        $normalized | Should -Match 'queue admission, an idle session or unchanged HEAD does not establish whether it ran'
        $normalized | Should -Match 'unknown correction usage pause the affected slice'
        $normalized | Should -Match 'known used correction stays used'
        $normalized | Should -Match "runner's command cursor as an App acknowledgement"
    }
    It 'test:CiRouting.TwoModes maps old defaults explicitly and refuses unsupported paths' {
        foreach ($mode in @('in-context', 'manual', 'host-autopilot')) {
            $result = Resolve-CiExecutionMode -Mode $mode -App
            $result.Mode | Should -Be 'in-context'
            $result.Status | Should -Be 'ready'
        }
        foreach ($mode in @('container', 'container-autopilot')) {
            $result = Resolve-CiExecutionMode -Mode $mode -App
            $result.Mode | Should -Be 'container'
            $result.ExitCode | Should -Be 0
            $result.Status | Should -Be 'ready'
        }
        { Resolve-CiExecutionMode -Mode sandbox-autopilot -App } | Should -Throw '*not a public /ci mode*'
        (Resolve-CiExecutionMode -Mode in-context).ExitCode | Should -Be 42
        (Resolve-CiExecutionMode -Mode in-context -App -Scope phase).Reason | Should -Match 'bounded assignment'
        (Resolve-CiExecutionMode -Mode in-context -App -Repair).Reason | Should -Match 'separately authorized'
    }
    It 'test:CiCoordinator.DependencyWave overlaps only declared independent writers across checkpoints' {
        $metadata = Get-PlanMetadata -Path $script:workerPlan -RepoRoot $script:worker
        $scopes = @{ '1.1' = @('src/first'); '2.1' = @('src/later') }
        (Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes).Steps.Id |
            Should -Be @('1.1', '2.1')
        $active = Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes -ActiveStep 1.1
        $active.Steps.Id | Should -Be @('2.1')
        $active.Waiting.Id | Should -Contain '1.3'
        $active.Waiting.Id | Should -Contain '1.2'
        $scopes['2.1'] = @('src/first/child.txt')
        $shared = Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes -ActiveStep 1.1
        $shared.Steps.Count | Should -Be 0
        ($shared.Waiting | Where-Object Id -EQ '2.1').Reason | Should -Be 'shared-writer'
        (Get-PlanExecutionWave -Metadata $metadata).Steps.Id | Should -Be @('1.1')
        { Get-PlanExecutionWave -Metadata $metadata -ActiveStep @('1.1', '1.1') } | Should -Throw '*duplicate*'
        { Get-PlanExecutionWave -Metadata $metadata -WriteScope @{ '1.1' = '../escape' } } | Should -Throw '*repository-relative*'
        & (Join-Path $script:repo 'scripts\skalary\Get-PhaseExecutionState.ps1') `
            -PlanPath $script:workerPlan -Phase 2 -RepoRoot $script:worker -DependencyReady |
            Should -Be 'execution-required'
    }
    It 'test:CiCoordinator.ParallelIntegration revalidates a moved head before combining exact overlapping worker results' {
        $second = Join-Path $script:scratch 'second-worker'
        Invoke-FixtureGit $script:integration @('worktree', 'add', '-q', '-b', 'second', $second, $script:start) | Out-Null
        $release = Join-Path $script:scratch 'release'
        $firstReady = Join-Path $script:scratch 'first-ready'
        $secondReady = Join-Path $script:scratch 'second-ready'
        $jobs = @()
        try {
            foreach ($assignment in @(
                @{ Root = $script:worker; Ready = $firstReady; File = 'first.txt' }
                @{ Root = $second; Ready = $secondReady; File = 'later.txt' }
            )) {
                $jobs += Start-Job -ScriptBlock {
                    param($Root, $Ready, $Release, $File)
                    [IO.File]::WriteAllText($Ready, 'running')
                    $deadline = [DateTime]::UtcNow.AddSeconds(15)
                    while (-not [IO.File]::Exists($Release)) {
                        if ([DateTime]::UtcNow -gt $deadline) { throw 'Fixture overlap timed out.' }
                        Start-Sleep -Milliseconds 20
                    }
                    [IO.File]::WriteAllText((Join-Path $Root $File), $File)
                } -ArgumentList $assignment.Root, $assignment.Ready, $release, $assignment.File
            }
            $deadline = [DateTime]::UtcNow.AddSeconds(15)
            while (-not ((Test-Path $firstReady) -and (Test-Path $secondReady))) {
                if ([DateTime]::UtcNow -gt $deadline) { throw 'Both fixture workers did not start.' }
                Start-Sleep -Milliseconds 20
            }
            @($jobs | Where-Object State -EQ 'Running').Count | Should -Be 2
            Set-Content $release 'continue'
            $jobs | Wait-Job -Timeout 15 | Out-Null
            $jobs | Receive-Job -ErrorAction Stop | Out-Null
            @($jobs | Where-Object State -NE 'Completed').Count | Should -Be 0
        }
        finally {
            $jobs | Stop-Job
            $jobs | Remove-Job -Force
        }
        Complete-Step 1.1
        Commit-Worker
        $secondPlan = Join-Path $second "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $secondPlan ((Get-Content $secondPlan -Raw).Replace('- [ ] 2.1 ', '- [x] 2.1 ')) -NoNewline
        Invoke-FixtureGit $second @('add', '--', 'later.txt', $secondPlan) | Out-Null
        Invoke-FixtureGit $second @('commit', '-qm', 'second ready slice') | Out-Null
        $first = & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
            -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 1.1 -WritePath first.txt `
            -ExpectedIntegrationCommit $script:start
        Invoke-FixtureGit $script:integration @('merge', '--ff-only', $first.WorkerCommit) | Out-Null
        {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $second `
                -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 2.1 -WritePath later.txt `
                -ExpectedIntegrationCommit $script:start
        } | Should -Throw '*HEAD moved*'
        $current = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        $result = & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $second `
            -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 2.1 -WritePath later.txt `
            -ExpectedIntegrationCommit $current
        $result.RequiresIntegrationRevalidation | Should -BeTrue
        Invoke-FixtureGit $script:integration @('merge', '--no-edit', $result.WorkerCommit) | Out-Null
        Get-Content (Join-Path $script:integration 'first.txt') | Should -Be 'first.txt'
        Get-Content (Join-Path $script:integration 'later.txt') | Should -Be 'later.txt'
        $plan = Get-Content (Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md") -Raw
        $plan | Should -Match '\[x\] 1.1'
        $plan | Should -Match '\[x\] 2.1'
        $plan | Should -Match '\[ \] 1.2 Human'
        $metadata = Get-PlanMetadata -Path (Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md") -RepoRoot $script:integration
        (Get-PlanExecutionWave -Metadata $metadata).Steps.Count | Should -Be 0
        $result.CompletedSteps | Should -Be @('2.1')
    }
    It 'test:AppCi.RecoveryCloseoutNative closes history using the shipped CI module in a disposable Git fixture' {
        Import-Module (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\scripts\CiCoordination.psm1') -Force
        Import-Module (Join-Path $script:repo 'plugins\continue-implementation\skills\ci\scripts\CoordinationJournal.psm1') -Force
        $identity = [pscustomobject][ordered]@{
            Runtime = 'app'; HostVersion = 'fixture'; CliVersion = 'fixture-cli'
            CliSha256 = '1' * 64; NativeRevision = $script:start
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64
            DockerImageId = ''
        }
        $repositories = @(@{ Id = 'owner'; Root = $script:integration; Branch = 'main'; Base = $script:start })
        $slices = @(
            @{ Id = 'first'; StepId = '1.1'; Repo = 'owner'; Dependencies = @(); WritePath = @('first.txt'); InterfaceOwner = 'owner' }
            @{ Id = 'second'; StepId = '2.1'; Repo = 'owner'; Dependencies = @('first'); WritePath = @('later.txt'); InterfaceOwner = 'owner' }
        )
        $set = New-CiRevisionSet -Owner owner -PlanReference abc123 -Repository $repositories `
            -Slice $slices -Verification 'test:Fixture.Native'
        $journal = Open-CiCoordinationJournal $set -RunId native-closeout -WriterId coordinator -Identity $identity
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'journal declaration') | Out-Null
        $firstStart = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $plan ((Get-Content $plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
        Set-Content (Join-Path $script:integration 'first.txt') 'first'
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'first source and progress') | Out-Null
        $first = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        $result = [pscustomobject]@{
            SliceId = 'first'; Repo = 'owner'; StartCommit = $firstStart
            ResultCommit = $first; IntegrationCommit = $first
        }
        Add-CiJournalIntegration $journal -Result $result -IntegrationCommit $first -EventId first-integrated `
            -EvidenceReference @(@{ Kind = 'evidence'; Value = 'test:Fixture.Native' }) | Out-Null
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'first integration history') | Out-Null
        Set-Content (Join-Path $script:integration 'later.txt') 'owner source'
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'owner source') | Out-Null
        $source = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        Set-Content $plan ((Get-Content $plan -Raw).Replace('- [ ] 2.1 ', '- [x] 2.1 ')) -NoNewline
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'owner progress') | Out-Null
        $completion = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        $args = @{
            OwnerRoot = $script:integration; PlanReference = 'abc123'; RunId = 'native-closeout'
            WriterId = 'coordinator'; Identity = $identity; RepositoryRoot = @{ owner = $script:integration }
            SliceId = 'second'; EventId = 'native-closeout-second'; Reason = 'History only; worker was refused.'
            SourceCommit = $source; CompletionCommit = $completion
        }
        (Close-CiJournalHistory @args).Status | Should -BeExactly 'closed-history-only'
        (Close-CiJournalHistory @args).Status | Should -BeExactly 'closed-history-only'
        @(Read-CiCoordinationJournal $journal)[-1].Outcome | Should -BeExactly 'refused'
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'history closeout') | Out-Null
        { Resume-CiCoordinationJournal -OwnerRoot $script:integration -PlanReference abc123 `
            -RunId native-closeout -WriterId coordinator -Identity $identity -RepositoryRoot @{ owner = $script:integration } } |
            Should -Throw '*no accepted journal reference*'
    }

    It 'test:CiCoordinator.SliceScope refuses dependent work, unauthorized source and plan changes' {
        Complete-Step 1.3
        Commit-Worker
        {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 1.3 -WritePath src `
                -ExpectedIntegrationCommit $script:start
        } | Should -Throw '*dependency-ready AI assignment*'
        {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 1.1 -WritePath src `
                -ExpectedIntegrationCommit $script:start
        } | Should -Throw '*unauthorized checklist*'
        Add-Content $script:workerPlan "`nChanged design promise."
        Commit-Worker
        {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 1.1 -WritePath src `
                -ExpectedIntegrationCommit $script:start
        } | Should -Throw '*outside checklist progress*'
    }
    It 'test:CiCoordinator.SliceScope rejects undeclared source and retains human-dependent cutover' {
        Complete-Step 2.1
        Set-Content (Join-Path $script:worker 'unexpected.txt') 'not assigned'
        Commit-Worker
        {
            & $script:resultScript -IntegrationRoot $script:integration -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:start -StepId 2.1 -WritePath expected.txt `
                -ExpectedIntegrationCommit $script:start
        } | Should -Throw '*outside its declared write scope*'
        $text = (Get-Content $script:workerPlan -Raw).Replace('- [x] 2.1 Later AI', '- [ ] 2.1 Later AI [after: 1.2]')
        Set-Content $script:workerPlan $text -NoNewline
        & (Join-Path $script:repo 'scripts\skalary\Get-PhaseExecutionState.ps1') `
            -PlanPath $script:workerPlan -Phase 2 -RepoRoot $script:worker -DependencyReady |
            Should -Be 'operator-action'
    }
    It 'test:AppCi.LocalDevelopment keeps approved ignored copies separate from committed acceptance' {
        $guide | Should -Match 'operator must explicitly approve temporary project copies'
        $guide | Should -Match 'git hash-object\s+--no-filters'
        $guide | Should -Match 'before use, dispatch,\s+resume and result acceptance'
        $guide | Should -Match 'not a machine-enforced origin or journal identity'
        $guide | Should -Match 'If the local agent is unavailable,\s+stop'

        $source = Join-Path $script:integration 'plugins\fixture\skills\ci\SKILL.md'
        New-Item -ItemType Directory (Split-Path $source) -Force | Out-Null
        Set-Content -LiteralPath $source -Value 'candidate instruction' -NoNewline
        Invoke-FixtureGit $script:integration @('add', 'plugins') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'candidate') | Out-Null
        $script:start = Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD')
        Invoke-FixtureGit $script:worker @('merge', '--ff-only', $script:start) | Out-Null

        $localRoot = Join-Path $script:worker '.github\skills'
        $copy = Join-Path $localRoot 'ci\SKILL.md'
        New-Item -ItemType Directory (Split-Path $copy) -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $localRoot '.gitignore') -Value '*' -Encoding utf8NoBOM
        Copy-Item -LiteralPath (Join-Path $script:worker 'plugins\fixture\skills\ci\SKILL.md') -Destination $copy
        $blob = Invoke-FixtureGit $script:worker @('rev-parse', "${script:start}:plugins/fixture/skills/ci/SKILL.md")
        (Invoke-FixtureGit $script:worker @('hash-object', '--no-filters', '--', '.github/skills/ci/SKILL.md')) |
            Should -BeExactly $blob
        (Invoke-FixtureGit $script:worker @('status', '--porcelain', '--untracked-files=all')) | Should -BeNullOrEmpty
        Complete-Step 1.1
        Commit-Worker
        (Result).Status | Should -Be 'partial'
        (Invoke-FixtureGit $script:worker @('ls-files', '--', '.github/skills/ci/SKILL.md')) | Should -BeNullOrEmpty

        Set-Content -LiteralPath $copy -Value 'drift' -NoNewline
        (Invoke-FixtureGit $script:worker @('status', '--porcelain', '--untracked-files=all')) | Should -BeNullOrEmpty
        (Invoke-FixtureGit $script:worker @('hash-object', '--no-filters', '--', '.github/skills/ci/SKILL.md')) |
            Should -Not -BeExactly $blob
    }

    It 'test:AppCi.VSCodePreservation retains explicit routing without app dependencies' {
        $coordinatedRoutes | Should -Match 'retained non-app route'
        $coordinatedRoutes | Should -Match 'Invoke-EpicAutopilot.ps1'
        $coordinatedRoutes | Should -Match 'Native VS Code phase\s+coordination (?:stays|is)\s+deferred'
        $guide | Should -Match 'Retained VS Code epic wrapper/provider proof remains unchanged'
        $launch | Should -Match "'whole-plan', 'next-phase', 'app-phase', 'app-finalization'"
        $launch | Should -Match 'if \(\$appWorker\)'
    }
    It 'test:AppCi.SerialIntegration verifies partial committed scope without falsely closing it' {
        Complete-Step 1.1
        Commit-Worker
        $result = Result
        $result.Status | Should -Be 'partial'
        $result.CompletedSteps | Should -Be @('1.1')
        $result.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
        Invoke-FixtureGit $script:integration @('merge', '--ff-only', $result.WorkerCommit) | Out-Null
        Invoke-FixtureGit $script:integration @('rev-parse', 'HEAD') | Should -Be $result.WorkerCommit
    }
    It 'test:AppCi.CriteriaAndIdentity refuses dirty committed-result acceptance' {
        Complete-Step 1.1
        { Result } | Should -Throw '*clean committed*'
    }
    It 'test:AppCi.ResumeAndRetention refuses source movement and prevents duplicate acceptance after integration' {
        Complete-Step 1.1
        Commit-Worker
        $result = Result
        Invoke-FixtureGit $script:integration @('merge', '--ff-only', $result.WorkerCommit) | Out-Null
        { Result } | Should -Throw '*HEAD moved*'
    }
    It 'test:AppCi.CriteriaAndIdentity refuses divergence' {
        Invoke-FixtureGit $script:worker @('checkout', '--orphan', 'divergent') | Out-Null
        Invoke-FixtureGit $script:worker @('commit', '-qm', 'unrelated') | Out-Null
        { Result } | Should -Throw '*Git check failed*'
    }
    It 'test:AppCi.CriteriaAndIdentity refuses criteria drift' {
        Complete-Step 1.1
        Set-Content (Join-Path (Split-Path $script:workerPlan) 'assets\intent.md') '# Changed intent'
        Commit-Worker
        { Result } | Should -Throw '*differs*baseline*'
    }
    It 'test:AppCi.WorkerBoundary refuses unauthorized human completion' {
        Complete-Step 1.1
        Complete-Step 1.2
        Commit-Worker
        { Result } | Should -Throw '*unauthorized checklist*'
    }
    It 'test:AppCi.WorkerBoundary refuses dependent AI work before human approval' {
        Complete-Step 1.3
        Commit-Worker
        { Result } | Should -Throw '*prerequisite*'
    }
    It 'test:AppCi.WorkerBoundary refuses later-phase work without earlier closure' {
        Complete-Step 2.1
        Commit-Worker
        { Result 2 } | Should -Throw '*earlier phases*'
    }
    It 'test:AppCi.WorkerBoundary refuses checklist body and prerequisite rewrites' {
        $text = (Get-Content $script:workerPlan -Raw).Replace('[after: 1.2]', '[after: 1.1]')
        Set-Content $script:workerPlan $text -NoNewline
        Commit-Worker
        { Result } | Should -Throw '*immutable checklist*'
    }
    It 'test:AppCi.CriteriaAndIdentity refuses same-worktree execution' {
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $integration `
            -PlanReference abc123 -ExpectedStartCommit $start -Phase 1 } |
            Should -Throw '*distinct worktree*'
    }
    It 'test:AppCi.HumanBlockerReadiness admits only an independent AI sibling in the first unfinished phase' {
        $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        $text = (Get-Content $plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')
        $text = $text.Replace('## Phase 2:', "- [ ] 1.4 Independent AI [after: 1.1] ``S```n`n## Phase 2:")
        Set-Content $plan $text -NoNewline
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'prior approved progress') | Out-Null
        $stateScript = Join-Path $script:repo 'scripts\skalary\Get-PhaseExecutionState.ps1'
        & $stateScript -PlanPath $plan -Phase 1 -RepoRoot $script:integration -AllowIndependentAi |
            Should -Be 'execution-required'
        & $stateScript -PlanPath $plan -Phase 2 -RepoRoot $script:integration -AllowIndependentAi |
            Should -BeNullOrEmpty
        $LASTEXITCODE | Should -Be 2
    }
    It 'test:AppCi.HumanExhaustion preserves human and dependent work as operator action' {
        $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        $text = (Get-Content $plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')
        Set-Content $plan $text -NoNewline
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'prior approved progress') | Out-Null
        & (Join-Path $script:repo 'scripts\skalary\Get-PhaseExecutionState.ps1') `
            -PlanPath $plan -Phase 1 -RepoRoot $script:integration -AllowIndependentAi |
            Should -Be 'operator-action'
        (Get-Content $plan -Raw) | Should -Match '\[ \] 1.2 Human'
        (Get-Content $plan -Raw) | Should -Match '\[ \] 2.1 Later'
    }
    It 'test:AppCi.CompletedPrerequisiteReadiness admits completed same-phase human and AI prerequisites via <StateScript>' -ForEach @(
        @{ StateScript = 'scripts\skalary\Get-PhaseExecutionState.ps1' }
        @{ StateScript = 'plugins\autopilot\skills\autopilot\scripts\Get-PhaseExecutionState.ps1' }
    ) {
        $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        $text = (Get-Content $plan -Raw).Replace('- [ ] 1.1 ', '- [x] 1.1 ')
        $text = $text.Replace('- [ ] 1.2 ', '- [x] 1.2 ')
        $text = $text.Replace('[after: 1.2]', '[after: 1.1, 1.2]')
        Set-Content $plan $text -NoNewline
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'completed human and AI prerequisites') | Out-Null
        & (Join-Path $script:repo $StateScript) `
            -PlanPath $plan -Phase 1 -RepoRoot $script:integration -AllowIndependentAi |
            Should -Be 'execution-required'
        & (Join-Path $script:repo $StateScript) `
            -PlanPath $plan -Phase 1 -RepoRoot $script:integration |
            Should -Be 'execution-required'
        (Get-Content $plan -Raw) | Should -Match '\[ \] 1.3 Dependent'
    }
    It 'test:AppCi.CompletedPrerequisiteReadiness admits completed earlier-phase prerequisites via <StateScript>' -ForEach @(
        @{ StateScript = 'scripts\skalary\Get-PhaseExecutionState.ps1' }
        @{ StateScript = 'plugins\autopilot\skills\autopilot\scripts\Get-PhaseExecutionState.ps1' }
    ) {
        $plan = Join-Path $script:integration "docs\implementation-plans\$script:folder\plan.md"
        $text = Get-Content $plan -Raw
        foreach ($id in @('1.1', '1.2', '1.3')) {
            $text = $text.Replace("- [ ] $id ", "- [x] $id ")
        }
        $text = $text.Replace('2.1 Later AI', '2.1 Later AI [after: 1.3]')
        Set-Content $plan $text -NoNewline
        Invoke-FixtureGit $script:integration @('add', '.') | Out-Null
        Invoke-FixtureGit $script:integration @('commit', '-qm', 'completed earlier-phase prerequisites') | Out-Null
        & (Join-Path $script:repo $StateScript) `
            -PlanPath $plan -Phase 2 -RepoRoot $script:integration -AllowIndependentAi |
            Should -Be 'execution-required'
        & (Join-Path $script:repo $StateScript) `
            -PlanPath $plan -Phase 2 -RepoRoot $script:integration |
            Should -Be 'execution-required'
        (Get-Content $plan -Raw) | Should -Match '\[ \] 2.1 Later'
    }
    It 'test:AppCi.CloseRefusal rejects an idle/no-progress result and premature finalization' {
        { Result } | Should -Throw '*no newly completed*'
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization } |
            Should -Throw '*all closed steps*'
    }
    It 'test:AppCi.FinalizationAndDelivery verifies the reviewed archive and rejects repeated finalization' {
        $guide | Should -Match '(?s)When the admitted run requires archival.{0,500}Write-DirectReviewReport -ResultOnly'
        Prepare-Finalization
        $result = & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization -ReviewedSourceCommit $start -RunId run-1
        $result.Status | Should -Be 'finalized'
        $result.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
        Invoke-FixtureGit $integration @('merge', '--ff-only', $result.WorkerCommit) | Out-Null
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $result.WorkerCommit -Finalization -ReviewedSourceCommit $start -RunId run-1 } |
            Should -Throw '*newly committed plan archive*'
    }
    It 'test:AppCi.CompletionGates refuses a missing source or run identity instead of inferring it' {
        Prepare-Finalization -HistoricalFeedback
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization -RunId run-1 } |
            Should -Throw '*exact reviewed source and run identity*'
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization -ReviewedSourceCommit $start } |
            Should -Throw '*exact reviewed source and run identity*'
    }
    It 'test:AppCi.NonTerminalReviewRecovery retains fresh candidate evidence through clean acceptance' {
        $rootSkill | Should -Match '(?s)explicitly requested replacement of a lost\s+non-terminal App review'
        $guide | Should -Match '(?s)explicit\s+operator request permits one fresh review'
        $guide | Should -Match '(?s)one live process.*?Write-DirectReviewReport -ResultOnly'
        $guide | Should -Match 'does not authorize\s+a repeat terminal review'
        Complete-Step '1.1'
        Commit-Worker
        $candidate = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        Import-Module (Join-Path $repo 'scripts\skalary\DirectWorkflow.psm1') -Force -DisableNameChecking
        $scope = @('fixture source')
        $task = @([pscustomobject]@{ Name = 'fixture review'; Status = 'complete' })
        $review = Write-DirectReviewReport -RepoRoot $worker -PlanReference abc123 `
            -Stage phase-1 -ReviewType dr -Source $candidate -Scope $scope -Task $task `
            -Verdict clean -ResultOnly
        $review.ReportPath | Should -BeNullOrEmpty
        $evidenceArgs = @{
            RepoRoot = $worker; Marker = @('review:dr'); ActiveReviewResult = $review
            CurrentSource = $candidate; RequestedScope = $scope
        }
        @(Invoke-DirectEvidence @evidenceArgs | Where-Object { -not $_.Success }).Count | Should -Be 0
        $evidenceArgs.CurrentSource = $start
        @(Invoke-DirectEvidence @evidenceArgs | Where-Object { -not $_.Success }).Count | Should -Be 1
        $evidenceArgs.CurrentSource = $candidate
        $evidenceArgs.ActiveReviewResult = $null
        @(Invoke-DirectEvidence @evidenceArgs | Where-Object { -not $_.Success }).Count | Should -Be 1
        $evidenceArgs.ActiveReviewResult = $review
        $evidenceArgs.RequestedScope = @('different scope')
        @(Invoke-DirectEvidence @evidenceArgs | Where-Object { -not $_.Success }).Count | Should -Be 1
        $checked = & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -ExpectedIntegrationCommit $start `
            -StepId '1.1' -WritePath @("docs/implementation-plans/$folder/plan.md")
        $checked.WorkerCommit | Should -BeExactly $candidate
        Invoke-FixtureGit $integration @('merge', '--ff-only', $candidate) | Out-Null
        (Invoke-FixtureGit $integration @('rev-parse', 'HEAD')) | Should -BeExactly $candidate
        $evidenceArgs.RepoRoot = $integration
        $evidenceArgs.RequestedScope = $scope
        @(Invoke-DirectEvidence @evidenceArgs | Where-Object { -not $_.Success }).Count | Should -Be 0
        $report = Write-DirectReviewReport -RepoRoot $integration -PlanReference abc123 `
            -Stage phase-1 -ReviewType dr -Source $review.Source -Scope $review.Scope `
            -Task $review.Tasks -Finding $review.Findings -Verdict $review.Verdict
        Test-Path -LiteralPath $report.ReportPath | Should -BeTrue
    }
    It 'test:AppCi.NonTerminalReviewRecovery refuses changed candidate source' {
        Complete-Step '1.1'
        Commit-Worker
        $candidate = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        Import-Module (Join-Path $repo 'scripts\skalary\DirectWorkflow.psm1') -Force -DisableNameChecking
        $scope = @('fixture source')
        $review = Write-DirectReviewReport -RepoRoot $worker -PlanReference abc123 `
            -Stage phase-1 -ReviewType dr -Source $candidate -Scope $scope `
            -Task @([pscustomobject]@{ Name = 'fixture review'; Status = 'complete' }) `
            -Verdict clean -ResultOnly
        Set-Content (Join-Path $worker 'unreviewed.txt') 'Unreviewed source.'
        Commit-Worker
        $changed = Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD')
        $evidence = Invoke-DirectEvidence -RepoRoot $worker -Marker @('review:dr') `
            -ActiveReviewResult $review -CurrentSource $changed -RequestedScope $scope
        $evidence.Success | Should -BeFalse
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -ExpectedIntegrationCommit $start `
            -StepId '1.1' -WritePath @("docs/implementation-plans/$folder/plan.md") } |
            Should -Throw '*outside its declared write scope*'
    }
    It 'test:AppCi.CoordinatorReview binds lifecycle acceptance to the original clean result' {
        Prepare-Finalization
        Import-Module (Join-Path $repo 'scripts\skalary\DirectWorkflow.psm1') -Force
        $scope = @('source', "docs/implementation-plans/$folder")
        $review = Write-DirectReviewReport -RepoRoot $integration -PlanReference abc123 `
            -Stage final -ReviewType cr -Source $start -Scope $scope `
            -Task @([pscustomobject]@{ Name = 'source review'; Status = 'complete' }) `
            -Verdict clean -ResultOnly
        $parameters = @{
            IntegrationRoot = $integration; WorkerRoot = $worker; PlanReference = 'abc123'
            ExpectedStartCommit = $start; Finalization = $true; ReviewedSourceCommit = $start; RunId = 'run-1'
            ActiveReviewResult = $review; RequestedScope = $scope
        }
        (& $resultScript @parameters).Status | Should -BeExactly 'finalized'
        Test-Path (Join-Path $integration "docs\implementation-plans\$folder\assets\reviews") |
            Should -BeFalse
        $parameters.RequestedScope = @($scope[1], $scope[0])
        { & $resultScript @parameters } | Should -Throw '*original clean source-bound*'
        $parameters.RequestedScope = $scope
        $parameters.ActiveReviewResult = $null
        { & $resultScript @parameters } | Should -Throw '*original clean source-bound*'
        $parameters.ActiveReviewResult = $review
        $review.Source = '0' * 40
        { & $resultScript @parameters } | Should -Throw '*original clean source-bound*'
    }
    It 'test:AppCi.CoordinatorReview.SourceDrift refuses worker source drift before archival' {
        Prepare-Finalization -ChangeSourceAfterReview
        Import-Module (Join-Path $repo 'scripts\skalary\DirectWorkflow.psm1') -Force
        $review = Write-DirectReviewReport -RepoRoot $integration -PlanReference abc123 `
            -Stage final -ReviewType cr -Source $start -Scope @('source') `
            -Task @([pscustomobject]@{ Name = 'source review'; Status = 'complete' }) `
            -Verdict clean -ResultOnly
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization `
            -ReviewedSourceCommit $start -RunId run-1 -ActiveReviewResult $review -RequestedScope @('source') } |
            Should -Throw '*lifecycle changed reviewed source*'
    }
    It 'test:FactoryFeedback.RetiredCommands ignores historical feedback but refuses its post-review modification' {
        Prepare-Finalization -HistoricalFeedback
        $request = @{ IntegrationRoot = $integration; WorkerRoot = $worker; PlanReference = 'abc123'
            ExpectedStartCommit = $start; Finalization = $true; ReviewedSourceCommit = $start; RunId = 'run-1' }
        (& $resultScript @request).Status | Should -Be 'finalized'
        Add-Content (Join-Path $worker 'docs\feedback\recent-learning.md') "`nExtra post-archive text."
        Commit-Worker
        { & $resultScript @request } | Should -Throw '*lifecycle changed reviewed source*'
    }
    It 'test:FactoryFeedback.RetiredCommands refuses a mode-only edit to an archived reviewed asset' {
        Prepare-Finalization
        $asset = "docs/implementation-plans/archived/$folder/assets/design.md"
        Invoke-FixtureGit $worker @('config', 'core.filemode', 'false') | Out-Null
        Invoke-FixtureGit $worker @('update-index', '--chmod=+x', '--', $asset) | Out-Null
        Invoke-FixtureGit $worker @('commit', '-qm', 'unreviewed file mode') | Out-Null
        { & $resultScript -IntegrationRoot $integration -WorkerRoot $worker -PlanReference abc123 `
            -ExpectedStartCommit $start -Finalization -ReviewedSourceCommit $start -RunId run-1 } |
            Should -Throw '*archive changed reviewed plan asset*'
    }
    It 'test:AppCi.IsolatedUsage imports exact usage after checkout and archive without duplication' {
        Prepare-Finalization
        $usagePath = Join-Path $scratch 'usage.json'
        Set-Content $usagePath @'
{"totalNanoAiu":1250000000,"tokenDetails":{"input":{"tokenCount":10},"output":{"tokenCount":20}},"sessionStartTime":"2026-10-09T12:00:00Z","modelMetrics":{"gpt-6.1-sol":{"totalNanoAiu":1250000000}}}
'@
        $activeFolder = Split-Path $workerPlan
        $recorder = Join-Path $repo 'plugins\autopilot\scripts\Record-AiCreditUsage.ps1'
        foreach ($repeat in 1..2) {
            & $recorder -PlanFolder $activeFolder -UsagePath $usagePath -Target finalization `
                -Runtime sandbox -ModelAlias primary-model-mid -ContextTier default | Out-Null
        }
        Test-Path $activeFolder | Should -BeFalse
        $archive = Join-Path $worker "docs\implementation-plans\archived\$folder"
        $ledger = Get-Content (Join-Path $archive 'assets\ai-credits.json') -Raw | ConvertFrom-Json
        $ledger.totalNanoAiu | Should -Be 1250000000
        $ledger.executions.Count | Should -Be 1
        Commit-Worker
        (& $resultScript -IntegrationRoot $integration -WorkerRoot $worker `
            -PlanReference abc123 -ExpectedStartCommit $start -Finalization).Status | Should -Be 'finalized'
    }
    It 'test:AppCi.IsolatedResultImport validates an independently transferred result before fast-forward' {
        Complete-Step 1.1
        Commit-Worker
        $transport = Join-Path $scratch 'transport'
        Invoke-FixtureGit $integration @('clone', '-q', '--no-local', '--single-branch', '--branch', 'worker', $integration, $transport) | Out-Null
        $result = & $resultScript -IntegrationRoot $integration -WorkerRoot $transport `
            -PlanReference abc123 -ExpectedStartCommit $start -Phase 1
        Invoke-FixtureGit $integration @('fetch', '--no-tags', $transport, $result.WorkerCommit) | Out-Null
        Invoke-FixtureGit $integration @('merge', '--ff-only', $result.WorkerCommit) | Out-Null
        Invoke-FixtureGit $integration @('rev-parse', 'HEAD') | Should -Be $result.WorkerCommit
    }
    It 'test:AppCi.IsolatedResultImport refuses corrupt transport without moving integration' {
        $bundle = Join-Path $scratch 'corrupt.bundle'
        Set-Content $bundle 'not a Git bundle'
        & git -C $integration bundle verify $bundle 2>&1 | Out-Null
        $LASTEXITCODE | Should -Not -Be 0
        Invoke-FixtureGit $integration @('rev-parse', 'HEAD') | Should -Be $start
        Test-Path $workerPlan | Should -BeTrue
    }
}
