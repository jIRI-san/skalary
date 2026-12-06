#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Unatended entry contracts and local native fixtures (not live App qualification)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:plugin = Join-Path $script:repo 'plugins\unatended'
        $script:skill = Get-Content (Join-Path $script:plugin 'skills\unatended\SKILL.md') -Raw
        $script:guide = Get-Content (Join-Path $script:plugin 'skills\unatended\assets\plan-run.md') -Raw
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:names = @('unatended', 'autopilot', 'continue-implementation',
            'create-implementation-plan', 'code-review', 'design-review')
        $script:native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $script:native -Name $script:names
        $script:ci = Join-Path $script:native 'continue-implementation\skills\ci'
        $script:planner = Join-Path $script:native 'create-implementation-plan\skills\cep\scripts'
        $script:consumer = Join-Path $TestDrive 'consumer'
        [void](New-Item -ItemType Directory $script:consumer)
        git -C $script:consumer init -q
        if ($LASTEXITCODE) { throw 'Consumer Git initialization failed.' }
        $script:plan = & (Join-Path $script:planner 'New-Plan.ps1') -Title 'Only this plan' `
            -Slug only-this-plan -PlanId abc123 -RepoRoot $script:consumer
        & (Join-Path $script:planner 'New-Epic.ps1') -Title 'Containing epic' `
            -Slug containing-epic -EpicId def456 -RepoRoot $script:consumer | Out-Null
        & (Join-Path $script:planner 'New-Epic.ps1') -Epic def456 -ChildPlan abc123 `
            -RepoRoot $script:consumer | Out-Null
        Import-Module (Join-Path $script:ci 'scripts\PlanState.psm1') -Force -DisableNameChecking
        $planPath = (Resolve-Plan -Reference abc123 -RepoRoot $script:consumer).Path
        $script:plan.PlanFile = Join-Path $planPath 'plan.md'
        $assets = Join-Path $planPath 'assets'
        $intentSections = foreach ($heading in @('Goal', 'Desired outcome', 'Success signals',
                'Non-goals', 'Definition of done')) {
            "## $heading`n`nExercise local native admission only; no App or provider effects."
        }
        Set-Content (Join-Path $assets 'intent.md') ("# Intent`n`n" + ($intentSections -join "`n`n"))
        Set-Content (Join-Path $assets 'requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Discover this plan without widening scope | Native kind and ID match | 1.1 |
'@
        Set-Content (Join-Path $assets 'risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Fixture confused with live authority | Medium | High | No App or provider calls | 1.1 |
'@
        Set-Content (Join-Path $assets 'decisions.md') '# Decisions', '',
            '- DEC-1: Local-work only; no App, scheduling, publication, merge or human-step authority.'
        Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

Native CI reads one selected plan; the fixture invokes no host session tools.

## Program flow

```mermaid
flowchart LR
  R[Reference] --> D[Native discovery] --> B[Git criteria baseline]
```
'@
        & (Join-Path $script:planner 'Set-PlanStage.ps1') -PlanFile $script:plan.PlanFile `
            -Stage drafted -ConfirmPlanningContext | Out-Null
        Confirm-NativeFixturePlan $script:plan.PlanFile $script:consumer $script:native
    }

    It 'test:Unatended.Admission resolves an epic-member plan and epic distinctly through native discovery' {
        $planState = & (Join-Path $script:ci 'scripts\Get-PlanState.ps1') `
            -Reference abc123 -RepoRoot $script:consumer -Json | ConvertFrom-Json
        $epicState = & (Join-Path $script:ci 'scripts\Get-PlanState.ps1') `
            -Reference def456 -RepoRoot $script:consumer -Json | ConvertFrom-Json
        $planState.Kind | Should -BeExactly plan
        $planState.PlanId | Should -BeExactly abc123
        $planState.Markers.EpicId | Should -BeExactly def456
        $epicState.Kind | Should -BeExactly epic
        $epicState.EpicId | Should -BeExactly def456
        @($epicState.Children.Id) | Should -Contain abc123
        $script:skill | Should -Match 'No synthetic epic, unrelated second plan or new slice-worker quota'
        $script:skill | Should -Match 'stop this route with `42` before creation/start'
        $script:skill | Should -Match 'Do not select `NextChild`'
        $script:skill | Should -Match 'Archived targets are history, never implementation admission'
    }

    It 'test:Unatended.Admission requires current committed criteria and rejects drift or missing confirmation' {
        Import-Module (Join-Path $script:ci 'scripts\DirectWorkflow.psm1') -Force
        $baseline = Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference abc123
        $baseline.Status | Should -BeExactly ready
        $baseline.Marker | Should -Match '^sha256:[a-f0-9]{64}$'
        $intent = Join-Path (Split-Path $script:plan.PlanFile) 'assets\intent.md'
        $bytes = [IO.File]::ReadAllBytes($intent)
        try {
            Add-Content -LiteralPath $intent 'Unconfirmed direction.'
            { Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference abc123 } |
                Should -Throw '*differs from Git-filtered baseline*'
        }
        finally { [IO.File]::WriteAllBytes($intent, $bytes) }
        $unconfirmed = & (Join-Path $script:planner 'New-Plan.ps1') -Title Pending -Slug pending `
            -PlanId abc124 -RepoRoot $script:consumer
        { Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference abc124 } |
            Should -Throw '*no valid planning-confirmed marker*'
        Test-Path -LiteralPath $unconfirmed.PlanFile | Should -BeTrue
    }

    It 'test:Unatended.Admission binds a run once without inferring effects or overriding runtime owners' {
        foreach ($binding in @('repository/project', 'base branch and full source HEAD',
                'criteria baseline commit', 'confirmation marker', 'local-work',
                'in-context/container', 'Cadence and finite end/stop condition',
                'bounded routine decisions', 'local integration, remote merge, push, publication',
                'Not applicable to a plan')) {
            $script:skill | Should -Match ([regex]::Escape($binding))
        }
        $script:skill | Should -Match 'Missing permission remains withheld; local-work may start without merge permission'
        $script:skill | Should -Match 'Planning confirmation alone grants no implementation or external effects'
        $script:skill | Should -Match 'Reuse applicable explicit run grants'
        $script:skill | Should -Match 'I need more details'
        $script:skill | Should -Match 'mixed details/selection reply is not\s+approval'
        $script:guide | Should -Match 'no in-context/host/per-phase fallback'
    }

    It 'test:Unatended.SessionOwnership prefers the current owner and binds real worktree receipts before kickoff' {
        foreach ($contract in @('The suitable current plan coordinator is preferred',
                'Do not infer ownership from a title', 'load installed `/ci` in context',
                'Do not send a message to self or add a wrapper session',
                'Create one native project worktree session',
                'Record its actual returned ID before any further action',
                'full starting HEAD',
                'One integration writer per branch',
                'CI remains the execution owner')) {
            $script:guide | Should -Match ([regex]::Escape($contract))
        }
        $script:guide | Should -Match 'CI.*owns\s+all slice subsessions'
        $script:guide | Should -Match 'do not inherit Auto/plan-mode defaults'
        $script:guide | Should -Match 'Quote operator input only through a supported verified relay'
    }

    It 'test:Unatended.SessionOwnership refuses absent capabilities, ambiguous owners and uncertain effects without duplication' {
        foreach ($tool in @('get_session', 'create_session', 'send_session_message',
                'answer_session_input', 'respond_to_session_plan_v2',
                'get_session_automation', 'save_session_automation')) {
            $script:guide | Should -Match ([regex]::Escape($tool))
        }
        $script:guide | Should -Match 'Missing create/inspect/message/schedule.*stops'
        $script:guide | Should -Match 'Multiple possible owners or inaccessible identities stop'
        $script:guide | Should -Match 'Do not repeat creation/send or fabricate an ID/disposition'
        $script:guide | Should -Match 'Discovery access alone cannot approve'
        $script:guide | Should -Match 'Busy or unknown activity is not permission to restart'
        $script:skill | Should -Match 'No substitute subagent'
        $script:skill | Should -Match 'An App CI slice worker cannot invoke this coordinator'
    }

    It 'test:Unatended.Delegation answers routine requests through current host forms and leaves true gates pending' {
        $script:guide | Should -Match 'read the owner.*current `awaiting_input` or\s+`pending_plan`'
        $script:guide | Should -Match 'exact request ID, choices/proposal and source'
        $script:guide | Should -Match 'answer_session_input.*current request ID.*exact question ID/choice'
        $script:guide | Should -Match 'respond_to_session_plan_v2.*current request ID.*admitted action'
        $script:guide | Should -Match 'Do not re-ask the operator'
        $script:guide | Should -Match 'can receive \*\*In context\*\*'
        $script:guide | Should -Match 'merge main or credit a\s+human demonstration is not covered'
        $script:guide | Should -Match 'Human-only step, material criteria change, uncertain grant/source'
        $script:guide | Should -Match 'host-required permission.*Leave pending'
        $script:guide | Should -Match 'never retry an old approval blindly'
        $script:guide | Should -Match 'criterion,\s+choice, rationale, practical consequence, authority source and actual evidence'
        $script:guide | Should -Match 'Coalesce unchanged genuine blockers'
        $script:guide | Should -Match 'Independent already-admitted work within this plan can continue through CI, not another plan'
        $script:skill | Should -Match 'Session setup does not create a factory chain'
    }

    It 'test:Unatended.NativePackage loads its complete native resource closure in a consumer without copied helpers' {
        $installed = Join-Path $script:native 'unatended'
        $manifest = Get-Content (Join-Path $installed 'plugin.json') -Raw | ConvertFrom-Json
        $manifest.name | Should -BeExactly unatended
        $manifest.status | Should -BeExactly partial
        @($manifest.dependencies) | Should -Contain continue-implementation
        foreach ($name in $script:names) {
            $companion = Get-Content (Join-Path $script:native "$name\plugin.json") -Raw | ConvertFrom-Json
            foreach ($dependency in $companion.dependencies) { $script:names | Should -Contain $dependency }
            foreach ($file in $companion.files) {
                Test-Path (Join-Path $script:native "$name\$($file.src)") -PathType Leaf | Should -BeTrue
            }
        }
        $skill = Get-Content (Join-Path $installed 'skills\unatended\SKILL.md') -Raw
        $skill | Should -Match '(?m)^name: unatended\r?$'
        $skill | Should -Match '(?m)^user-invocable: true\r?$'
        $skill | Should -Not -Match '(?m)^context: fork'
        [Text.Encoding]::UTF8.GetByteCount($skill) | Should -BeLessOrEqual 12000
        foreach ($link in [regex]::Matches($skill, '\]\(\./(?<path>[^)]+)\)')) {
            Test-Path (Join-Path $installed "skills\unatended\$($link.Groups['path'].Value)") |
                Should -BeTrue
        }
        Import-Module (Join-Path $script:ci 'scripts\DirectWorkflow.psm1') -Force
        (Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference abc123).Status |
            Should -BeExactly ready
        foreach ($path in @('.github', 'plugins', 'scripts\skalary')) {
            Test-Path (Join-Path $script:consumer $path) | Should -BeFalse
        }
        @($manifest.files.src | Where-Object { $_ -match '\.ps[md]?1$' }).Count | Should -Be 0
        $skill | Should -Match 'Local package/contract fixtures do not qualify live App behavior'
        $catalog = Get-Content (Join-Path $script:repo '.github\plugin\marketplace.json') -Raw |
            ConvertFrom-Json
        $entry = @($catalog.plugins | Where-Object name -CEQ unatended)
        $entry.Count | Should -Be 1
        $entry[0].source | Should -BeExactly 'plugins/unatended'
        $entry[0].version | Should -BeExactly $manifest.version
    }
}
