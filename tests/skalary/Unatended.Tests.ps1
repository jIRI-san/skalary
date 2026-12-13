#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Unatended entry contracts and local native fixtures (not live App qualification)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:plugin = Join-Path $script:repo 'plugins\unatended'
        $script:skill = Get-Content (Join-Path $script:plugin 'skills\unattended\SKILL.md') -Raw
        $script:guide = Get-Content (Join-Path $script:plugin 'skills\unattended\assets\plan-run.md') -Raw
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
        $script:skill | Should -Match 'up to two eligible plan owners'
        $script:skill | Should -Match 'Do not select `NextChild` as execution authority'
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

    It 'test:Unatended.Admission test:VersionAdvisory.Awareness binds a run once without inferring effects or overriding runtime owners' {
        $script:skill | Should -Match 'Environment awareness'
        $script:skill | Should -Match 'Not inferred from unattended delegation, planning or another run'
        $script:skill | Should -Match 'before execution'
        $script:skill | Should -Match 'new run requires its own acknowledgment'
        $script:skill | Should -Match 'Absence, dismissal and details-only replies leave only\s+awareness admission pending'
        $script:skill | Should -Match 'workers inherit awareness and never prompt or self-acknowledge'
        $script:skill | Should -Match 'automatic visit without recorded awareness leaves admission pending'
        $script:guide | Should -Match 'Same-run takeover/resume and later drift only warn'
        $script:guide | Should -Match 'unattended delegation cannot manufacture it'
        $script:guide | Should -Match 'do not duplicate it\s+in another ledger or write CI'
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
        $script:guide | Should -Match 'auto_tier: "hydrafusion"'
        $script:guide | Should -Match "This plan owner stays High; do not copy the implementor's Standard tier"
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
        @($manifest.dependencies) | Should -Not -Contain factory-loop
        @($manifest.files.src) | Should -Contain 'skills/unattended/assets/factory-handoff.md'
        foreach ($name in $script:names) {
            $companion = Get-Content (Join-Path $script:native "$name\plugin.json") -Raw | ConvertFrom-Json
            foreach ($dependency in $companion.dependencies) { $script:names | Should -Contain $dependency }
            foreach ($file in $companion.files) {
                Test-Path (Join-Path $script:native "$name\$($file.src)") -PathType Leaf | Should -BeTrue
            }
        }
        Test-Path (Join-Path $installed 'skills\unatended\SKILL.md') | Should -BeFalse
        $skill = Get-Content (Join-Path $installed 'skills\unattended\SKILL.md') -Raw
        $skill | Should -MatchExactly '(?m)^name: unattended\r?$'
        $skill | Should -Match '(?m)^user-invocable: true\r?$'
        $skill | Should -Not -Match '(?m)^context: fork'
        [Text.Encoding]::UTF8.GetByteCount($skill) | Should -BeLessOrEqual 12000
        foreach ($link in [regex]::Matches($skill, '\]\(\./(?<path>[^)]+)\)')) {
            Test-Path (Join-Path $installed "skills\unattended\$($link.Groups['path'].Value)") |
                Should -BeTrue
        }
        foreach ($source in @($manifest.files.src | Where-Object {
                    $_ -like 'skills/unattended/assets/*.md'
                })) {
            $guidePath = Join-Path $installed $source.Replace('/', '\')
            $guideLinks = [regex]::Matches((Get-Content $guidePath -Raw), '\]\((?<path>\./[^)]+)\)')
            $guideLinks.Count | Should -BeGreaterThan 0
            foreach ($link in $guideLinks) {
                $target = Join-Path (Split-Path $guidePath -Parent) `
                    $link.Groups['path'].Value.Replace('/', '\')
                Test-Path -LiteralPath $target -PathType Leaf |
                    Should -BeTrue -Because "guide '$source' must resolve '$($link.Groups['path'].Value)' from its own directory"
            }
        }
        Import-Module (Join-Path $script:ci 'scripts\DirectWorkflow.psm1') -Force
        (Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference abc123).Status |
            Should -BeExactly ready
        foreach ($path in @('.github', 'plugins', 'scripts\skalary')) {
            Test-Path (Join-Path $script:consumer $path) | Should -BeFalse
        }
        @($manifest.files.src | Where-Object { $_ -match '\.ps[md]?1$' }).Count | Should -Be 0
        $skill | Should -Match 'Local package/contract fixtures do not qualify live App behavior'
        $handoff = Get-Content (Join-Path $installed 'skills\unattended\assets\factory-handoff.md') -Raw
        $handoff | Should -Match 'separately enabled `factory-loop` package'
        $handoff | Should -Match 'this outer\s+entry does not execute them'
        $catalog = Get-Content (Join-Path $script:repo '.github\plugin\marketplace.json') -Raw |
            ConvertFrom-Json
        $entry = @($catalog.plugins | Where-Object name -CEQ unatended)
        $entry.Count | Should -Be 1
        $entry[0].source | Should -BeExactly 'plugins/unatended'
        $entry[0].version | Should -BeExactly $manifest.version
    }
}

Describe 'Unatended factory handoff instructions (contract proof only, no factory execution)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:handoff = Get-Content (Join-Path $script:repo `
            'plugins\unatended\skills\unattended\assets\factory-handoff.md') -Raw
        $script:factoryGuide = Get-Content (Join-Path $script:repo `
            'plugins\factory-loop\skills\factory-loop\assets\operator-guide.md') -Raw
    }

    It 'test:Unatended.FactoryBoundary leaves unselected factories untouched and separates preview, apply and start' {
        $script:handoff | Should -Match '\| No factory selected \| Continue only admitted plan/epic CI work\. Do not inspect unrelated factories or invoke setup/start/tick\. \|'
        $script:handoff | Should -Match '\| Selected consumer has no setup \|.*explicit setup preview.*apply requires separate operator approval'
        $script:handoff | Should -Match 'Preview approval is not apply, chain-start or provider permission'
        $script:handoff | Should -Match '\| Setup exists but no chain \|.*separate explicit chain/effect admission'
        $script:handoff | Should -Match 'Session setup never scaffolds a factory'
        $script:handoff | Should -Match 'Do not auto-enable it, install dependencies, change configuration'
        $script:factoryGuide | Should -Match 'No factory selection means no factory action'
        $script:factoryGuide | Should -Match 'starting a chain is another admitted\s+effect, not an apply side effect'
    }

    It 'test:Unatended.FactoryBoundary observes matching original refs and hands continuation to the same native owner' {
        foreach ($binding in @('canonical consumer root', 'actual factory owner/session ID',
                'confirmation marker and criteria baseline commit', 'supported current acceptance/evidence',
                'full reviewed source SHA', 'pending operation ID, PR/check refs', 'artifact/approval refs',
                'project-owned command path/digest')) {
            $script:handoff | Should -Match ([regex]::Escape($binding))
        }
        foreach ($field in @('repoRoot', 'mode', 'provider', 'workItemId', 'planReference',
                'branch', 'sourceSha', 'criteriaBaselineCommit', 'criteriaMarker')) {
            $script:handoff | Should -Match ([regex]::Escape("``$field``"))
        }
        $script:handoff | Should -Match '\| Existing selected chain and matching original refs \|.*same owner to resume one finite tick'
        $script:handoff | Should -Match 'Current progress never replaces that original request'
        $script:handoff | Should -Match 'Same-key start compares the immutable original request'
        $script:handoff | Should -Match 'Each factory tick is finite, deterministic and zero-AI'
        $script:handoff | Should -Match 'native schedule observes sessions, not a second factory poller'
        $script:handoff | Should -Match 'outer observation does not send analysis'
        $script:factoryGuide | Should -Match 'Only this owner invokes\s+the existing finite deterministic zero-AI tick'
    }

    It 'test:Unatended.FactoryBoundary stops conflicting or uncertain delivery without replacing chains or changing CI capacity' {
        $script:handoff | Should -Match '\| Another active chain in this project \|.*one active chain/project serializes delivery'
        $script:handoff | Should -Match 'Two implementing plans are not two delivery chains'
        $script:handoff | Should -Match '\| Unknown owner/operation, missing acceptance/provider support, changed consumer/source/criteria or conflicting refs \| Stop affected delivery with `42`'
        $script:handoff | Should -Match 'Retain checkpoint, source and pending operation; no reset, new run/chain, blind retry or adapter construction'
        $script:handoff | Should -Match 'no new handoff file/schema|not a new handoff file/schema'
        $script:handoff | Should -Match 'does not complete a plan\s+or prevent unrelated already-admitted CI work'
        $script:handoff | Should -Match 'Do not write another owner.*checkpoint/journal or mark a human step'
    }

    It 'test:Unatended.FactoryBoundary retains live readiness and artifact-specific human gates without claiming host qualification' {
        $script:handoff | Should -Match 'Live mode is pre-merge only through one separately qualified project-owned PR/check command'
        $script:handoff | Should -Match 'exact PR/head and named authoritative check'
        $script:handoff | Should -Match 'Run-level merge permission cannot waive that human gate'
        $script:handoff | Should -Match 'fresh artifact-specific production approval remain mandatory'
        $script:handoff | Should -Match 'prior approval\s+for another artifact/digest.*cannot authorize promotion'
        $script:handoff | Should -Match 'Default loopback is simulated'
        $script:handoff | Should -Match 'package ships no live GitHub/ADO connector'
        $script:handoff | Should -Match 'No live deployment,\s+repair or issue closure is added'
        $script:handoff | Should -Match 'do not exercise App sessions, scheduling, model obedience\s+or live provider effects'
        $script:handoff | Should -Match 'single-plan and epic App demonstrations remain open'
        $script:factoryGuide | Should -Match 'broad run authority cannot waive human PR\s+merge or fresh artifact-specific production approval'
    }
}

Describe 'Unatended result acceptance (local Git and contracts, not live App authority)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:coordination = Get-Content (Join-Path $script:repo `
            'plugins\unatended\skills\unattended\assets\coordination.md') -Raw
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:native = Join-Path $TestDrive 'result-native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $script:native `
            -Name @('unatended', 'autopilot', 'continue-implementation',
                'create-implementation-plan', 'code-review', 'design-review')
        $script:ciScripts = Join-Path $script:native 'continue-implementation\skills\ci\scripts'
        Import-Module (Join-Path $script:ciScripts 'CiCoordination.psm1') -Force
        Import-Module (Join-Path $script:ciScripts 'PlanState.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:ciScripts 'DirectWorkflow.psm1') -Force
        $script:gitExecutable = @(Get-Command git -CommandType Application)[0].Source

        function Invoke-FixtureGit([string]$Root, [string[]]$Argument) {
            $output = @(& $script:gitExecutable -c core.fsmonitor=false -C $Root @Argument 2>&1)
            if ($LASTEXITCODE) { throw "Result fixture Git failed: $($output -join ' ')" }
            return ($output -join "`n").Trim()
        }
        function Commit([string]$Root, [string[]]$Path) {
            Invoke-FixtureGit $Root (@('add', '--') + $Path) | Out-Null
            Invoke-FixtureGit $Root @('commit', '-qm', 'local result fixture') | Out-Null
            Invoke-FixtureGit $Root @('rev-parse', 'HEAD')
        }
        function New-ResultFixture {
            $scratch = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $script:owner = Join-Path $scratch 'owner'
            $script:worker = Join-Path $scratch 'worker'
            $script:idle = Join-Path $scratch 'idle'
            $script:relativePlan = 'docs\implementation-plans\standalone-2026-01-01-abc123-result\plan.md'
            $script:plan = Join-Path $script:owner $script:relativePlan
            $assets = Join-Path (Split-Path $script:plan) 'assets'
            [void][IO.Directory]::CreateDirectory($assets)
            [void][IO.Directory]::CreateDirectory((Join-Path $script:owner 'src'))
            Set-Content $script:plan @'
# abc123: Local result
<!-- plan-id: abc123 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: pending -->

## Assets

- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: Local results

- [ ] 1.1 Source `S`
- [ ] 1.2 Successor [after: 1.1] `S`
- [ ] 1.3 Human @human `S`
'@
            $intent = '# Intent' + "`n`n" + (@('Goal', 'Desired outcome', 'Success signals',
                'Non-goals', 'Definition of done') | ForEach-Object {
                    "## $_`n`nDisposable exact-source result scenario, not App qualification."
                } | Join-String -Separator "`n`n")
            Set-Content (Join-Path $assets 'intent.md') $intent
            Set-Content (Join-Path $assets 'requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Retain exact results | Current native checks | 1.1, 1.2 |
'@
            Set-Content (Join-Path $assets 'risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Fixture confused with host authority | Medium | High | No real sessions or providers | 1.1, 1.2 |
'@
            Set-Content (Join-Path $assets 'decisions.md') '# Decisions', '',
                '- DEC-1: Disposable local Git only. Real human, App and provider gates remain pending.'
            Set-Content (Join-Path $assets 'design.md') '# Design', '',
                'Native acceptance supplies facts; fixture-selected Git calls are not model enforcement.'
            Set-Content (Join-Path $script:owner 'src\result.txt') 'v1'
            Invoke-FixtureGit $script:owner @('init', '-q', '--initial-branch=integration') | Out-Null
            Invoke-FixtureGit $script:owner @('config', 'user.name', 'Fixture') | Out-Null
            Invoke-FixtureGit $script:owner @('config', 'user.email', 'fixture@example.invalid') | Out-Null
            $digest = Get-PlanningContextDigest -PlanDir (Split-Path $script:plan)
            Set-Content $script:plan ((Get-Content $script:plan -Raw).Replace(
                'planning-confirmed: pending', "planning-confirmed: sha256:$digest")) -NoNewline
            $script:base = Commit $script:owner @('docs', 'src')
            $script:repositories = @(@{
                Id = 'local'; Root = $script:owner; Branch = 'integration'; Base = $script:base
            })
            $script:slices = @(
                @{ Id = 'source'; StepId = '1.1'; Repo = 'local'; Dependencies = @()
                    WritePath = @('src\result.txt'); InterfaceOwner = 'local' }
                @{ Id = 'successor'; StepId = '1.2'; Repo = 'local'; Dependencies = @('source')
                    WritePath = @('src\successor.txt'); InterfaceOwner = 'local' }
            )
            $script:set = New-CiRevisionSet -Owner local -PlanReference abc123 `
                -Repository $script:repositories -Slice $script:slices -Verification 'local source'
            Invoke-FixtureGit $script:owner @('worktree', 'add', '-qb', 'worker', $script:worker, $script:base) | Out-Null
            Invoke-FixtureGit $script:owner @('worktree', 'add', '-qb', 'idle', $script:idle, $script:base) | Out-Null
        }
        function Complete-Source {
            Set-Content (Join-Path $script:worker 'src\result.txt') 'v2'
            $workerPlan = Join-Path $script:worker $script:relativePlan
            Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace(
                '- [ ] 1.1 ', '- [x] 1.1 ')) -NoNewline
            Commit $script:worker @('src\result.txt', $script:relativePlan) | Out-Null
            Test-CiSliceResult $script:set -SliceId source -WorkerRoot $script:worker `
                -ExpectedIntegrationCommit $script:base
        }
        function Verify-Source {
            {
                param($Revisions, $Checks)
                $Checks | Should -Be @('local source')
                (Get-Content (Join-Path $Revisions[0].Root 'src\result.txt') -Raw).Trim() -ceq 'v2'
            }
        }
    }

    It 'test:Unatended.Completion keeps idle/message/partial success separate from accepted whole-plan finish' {
        New-ResultFixture
        $result = Complete-Source
        $script:set.Accepted.Count | Should -Be 0
        $waiting = Test-CiRevisionSet $script:set -ExpectedHead @{ local = $script:base } `
            -RequiredSlice source -Verify { throw 'Missing acceptance must not reach verification.' }
        $waiting.Status | Should -BeExactly waiting
        @($waiting.MissingSlice) | Should -Be @('source')
        @(Get-CiReadySlice $script:set).Id | Should -Not -Contain successor
        $state = & (Join-Path $script:ciScripts 'Get-PlanState.ps1') -Reference abc123 `
            -RepoRoot $script:worker -Json | ConvertFrom-Json
        $state.Progress.Completed | Should -Be 1
        $state.Progress.IsComplete | Should -BeFalse
        { & (Join-Path $script:ciScripts 'Test-AppCiWorkerResult.ps1') `
                -IntegrationRoot $script:owner -WorkerRoot $script:worker `
                -PlanReference abc123 -ExpectedStartCommit $script:base -Finalization } |
            Should -Throw "*unauthorized checklist step '1.1'*"
        foreach ($contract in @('Native idle/status, queued message, success prose, timeout or partial checklist',
                'Only its assigned slice', 'remaining tests, review, human gates or finalization',
                'A human-blocked plan remains incomplete',
                'Existing CI owner establishes the requested whole-plan finish',
                'not another review', 'Missing/stale review',
                'not an automatic replay', 'required actual integration')) {
            $script:coordination | Should -Match ([regex]::Escape($contract))
        }
        Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD') | Should -BeExactly $result.ResultCommit
    }

    It 'test:Unatended.Completion.Archive does not accept archived history without original supported acceptance' {
        New-ResultFixture
        $folder = Split-Path $script:plan -Parent
        $archive = Join-Path $script:owner 'docs\implementation-plans\archived'
        [void][IO.Directory]::CreateDirectory($archive)
        Move-Item -LiteralPath $folder -Destination $archive
        $head = Commit $script:owner @('docs')
        $state = & (Join-Path $script:ciScripts 'Get-PlanState.ps1') -Reference abc123 `
            -RepoRoot $script:owner -Json | ConvertFrom-Json
        $state.IsArchived | Should -BeTrue
        (Test-PlanCriteriaBaseline -RepoRoot $script:owner -PlanReference abc123).Status |
            Should -BeExactly ready
        (Test-CiRevisionSet $script:set -ExpectedHead @{ local = $head } -RequiredSlice source `
            -Verify { throw 'An archive is not accepted source.' }).Status | Should -BeExactly waiting
        $script:coordination | Should -Match 'An archive without supported acceptance cannot release dependencies'
        $script:set.Accepted.Count | Should -Be 0
    }

    It 'test:Unatended.Integration.Refusal withholds permission and busy/dirty refresh without discarding either source' {
        New-ResultFixture
        $result = Complete-Source
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $script:base
        Invoke-FixtureGit $script:idle @('status', '--porcelain', '--untracked-files=all') | Should -BeNullOrEmpty
        foreach ($contract in @('Withheld permission leaves verified work ready but not integrated',
                'A stronger human-only merge boundary still blocks the effect',
                'Busy, unknown', 'activity/effects or dirty worktrees are untouched',
                'Clean/idle alone is insufficient', 'explicit safe-checkpoint approval',
                'Do not interrupt active commands/slices')) {
            $script:coordination | Should -Match ([regex]::Escape($contract))
        }
        Add-Content (Join-Path $script:idle 'src\result.txt') 'retained local edit'
        Set-Content (Join-Path $script:idle 'untracked.txt') 'retain this too'
        $bytes = [IO.File]::ReadAllBytes((Join-Path $script:idle 'src\result.txt'))
        $dirtyRepo = @(@{ Id = 'local'; Root = $script:idle; Branch = 'idle'; Base = $script:base })
        { New-CiRevisionSet -Owner local -PlanReference abc123 -Repository $dirtyRepo `
                -Slice $script:slices -Verification 'local source' } |
            Should -Throw '*requires a clean repository/worktree root*'
        [IO.File]::ReadAllBytes((Join-Path $script:idle 'src\result.txt')) | Should -Be $bytes
        Get-Content (Join-Path $script:idle 'untracked.txt') | Should -BeExactly 'retain this too'
        Invoke-FixtureGit $script:idle @('rev-parse', 'HEAD') | Should -BeExactly $script:base
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $script:base
        Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD') | Should -BeExactly $result.ResultCommit
        $script:set.Accepted.Count | Should -Be 0
    }

    It 'test:Unatended.Integration exercises authorized local integration and approved idle refresh at the successor base' {
        New-ResultFixture
        $result = Complete-Source
        Invoke-FixtureGit $script:owner @('merge', '--ff-only', $result.ResultCommit) | Out-Null
        Add-CiAcceptedSlice $script:set -Result $result -IntegrationCommit $result.ResultCommit
        $verified = Test-CiRevisionSet $script:set -ExpectedHead @{ local = $result.ResultCommit } `
            -RequiredSlice source -Verify (Verify-Source)
        $verified.Status | Should -BeExactly verified
        @($script:set.Accepted.SliceId) | Should -Be @('source')
        @((Get-CiReadySlice $script:set).Id) | Should -Be @('successor')
        $state = & (Join-Path $script:ciScripts 'Get-PlanState.ps1') -Reference abc123 `
            -RepoRoot $script:owner -Json | ConvertFrom-Json
        $state.Progress.IsComplete | Should -BeFalse
        $state.NextStep.Id | Should -BeExactly '1.2'

        Invoke-FixtureGit $script:idle @('status', '--porcelain', '--untracked-files=all') | Should -BeNullOrEmpty
        Invoke-FixtureGit $script:idle @('rev-parse', 'HEAD') | Should -BeExactly $script:base
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $result.ResultCommit
        Invoke-FixtureGit $script:idle @('merge', '--ff-only', $result.ResultCommit) | Out-Null
        Invoke-FixtureGit $script:idle @('rev-parse', 'HEAD') | Should -BeExactly $result.ResultCommit
        (Test-PlanCriteriaBaseline -RepoRoot $script:idle -PlanReference abc123).Status |
            Should -BeExactly ready
        Set-Content (Join-Path $script:idle 'src\successor.txt') `
            (Get-Content (Join-Path $script:idle 'src\result.txt'))
        $idlePlan = Join-Path $script:idle $script:relativePlan
        Set-Content $idlePlan ((Get-Content $idlePlan -Raw).Replace(
            '- [ ] 1.2 ', '- [x] 1.2 ')) -NoNewline
        $successorHead = Commit $script:idle @('src\successor.txt', $script:relativePlan)
        $successor = Test-CiSliceResult $script:set -SliceId successor -WorkerRoot $script:idle `
            -ExpectedIntegrationCommit $result.ResultCommit -ExpectedStartCommit $result.ResultCommit
        $successor.StartCommit | Should -BeExactly $result.ResultCommit
        $successor.ResultCommit | Should -BeExactly $successorHead
        $script:coordination | Should -Match 'successor.*verified full starting HEAD'
        $script:coordination | Should -Match 'do not rewrite|not rewrite|or rewrite the historical dispatch base'
        $script:coordination | Should -Match 'not the pre-refresh head'
    }

    It 'test:Unatended.Integration.Conflict refuses moved heads and retains both real Git results on conflict' {
        New-ResultFixture
        $result = Complete-Source
        Set-Content (Join-Path $script:owner 'src\result.txt') 'competing source'
        $targetHead = Commit $script:owner @('src\result.txt')
        { Test-CiSliceResult $script:set -SliceId source -WorkerRoot $script:worker `
                -ExpectedIntegrationCommit $script:base } |
            Should -Throw '*HEAD moved*'
        Set-Content (Join-Path $script:worker 'src\result.txt') 'new unaccepted worker source'
        $movedWorker = Commit $script:worker @('src\result.txt')
        $movedWorker | Should -Not -Be $result.ResultCommit
        $script:coordination | Should -Match 'Recheck both exact heads'
        $script:coordination | Should -Match 'helper reading a newer worker head does not admit that new source'
        $output = @(& $script:gitExecutable -C $script:owner merge --no-commit --no-ff $result.ResultCommit 2>&1)
        $LASTEXITCODE | Should -Be 1
        ($output -join "`n") | Should -Match 'CONFLICT'
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $targetHead
        Invoke-FixtureGit $script:worker @('rev-parse', 'HEAD') | Should -BeExactly $movedWorker
        Invoke-FixtureGit $script:owner @('cat-file', '-t', $result.ResultCommit) | Should -BeExactly commit
        Invoke-FixtureGit $script:owner @('status', '--porcelain') | Should -Match 'UU src/result.txt'
        $script:set.Accepted.Count | Should -Be 0
        $script:coordination | Should -Match 'Conflicts preserve both heads and conflicted work'
        $script:coordination | Should -Match 'never stash, reset, force or silently'
    }

    It 'test:Unatended.Reconciliation preserves active dispatch and refuses criteria drift or unreconciled resume' {
        New-ResultFixture
        $script:set.ActiveSlices = @('source')
        @(Get-CiReadySlice $script:set).Count | Should -Be 0
        $intent = Join-Path (Split-Path $script:plan) 'assets\intent.md'
        $bytes = [IO.File]::ReadAllBytes($intent)
        try {
            Add-Content $intent 'Changed unconfirmed intent.'
            { Get-CiReadySlice $script:set } | Should -Throw '*differs from Git-filtered baseline*'
            $script:set.ActiveSlices | Should -Be @('source')
        }
        finally { [IO.File]::WriteAllBytes($intent, $bytes) }
        $resumed = New-CiRevisionSet -Owner local -PlanReference abc123 `
            -Repository $script:repositories -Slice $script:slices -Verification 'local source' -Resume
        { Get-CiReadySlice $resumed } | Should -Throw '*Reconcile the recorded journal before redispatch*'
        $script:set.ActiveSlices | Should -Be @('source')
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $script:base
        foreach ($contract in @('Resume-CiCoordinationJournal', 'original run/writer',
                'Missing/disputed acceptance, changed criteria/run identity',
                'uncertain effects', 'retaining exact results, original records and gates',
                'Never invent a refusal to clear dispatch', 'erase historical dispatch',
                'truncate a journal', 'start a fresh run to evade history',
                'launch a duplicate attempt', 'separate journal-lifecycle repair',
                'historical dispatch remains active', 'unknown activity/effects',
                'neither case releases')) {
            $script:coordination | Should -Match ([regex]::Escape($contract))
        }
    }

    It 'test:Unatended.Reconciliation.Accepted reuses exact accepted source but refuses disputed revisions and stale or failed evidence' {
        New-ResultFixture
        $result = Complete-Source
        Invoke-FixtureGit $script:owner @('merge', '--ff-only', $result.ResultCommit) | Out-Null
        Add-CiAcceptedSlice $script:set -Result $result -IntegrationCommit $result.ResultCommit
        Add-CiAcceptedSlice $script:set -Result $result -IntegrationCommit $result.ResultCommit
        $script:set.Accepted.Count | Should -Be 1
        $disputed = [pscustomobject]@{
            SliceId = 'source'; Repo = 'local'; StartCommit = $script:base
            ResultCommit = $script:base; IntegrationCommit = $script:base
        }
        { Add-CiAcceptedSlice $script:set -Result $disputed -IntegrationCommit $result.ResultCommit } |
            Should -Throw '*Accepted slice revision changed*'
        { Test-CiRevisionSet $script:set -ExpectedHead @{ local = $result.ResultCommit } `
                -RequiredSlice source -Verify { $false } } |
            Should -Throw '*Exact combined revision verification failed*'
        (Test-CiRevisionSet $script:set -ExpectedHead @{ local = $result.ResultCommit } `
            -RequiredSlice source -Verify (Verify-Source)).Status | Should -BeExactly verified
        Set-Content (Join-Path $script:owner 'owner-metadata.txt') 'new exact target'
        $newHead = Commit $script:owner @('owner-metadata.txt')
        { Test-CiRevisionSet $script:set -ExpectedHead @{ local = $result.ResultCommit } `
                -RequiredSlice source -Verify (Verify-Source) } | Should -Throw '*HEAD moved*'
        $script:set.Accepted.Count | Should -Be 1
        $script:set.Accepted[0].ResultCommit | Should -BeExactly $result.ResultCommit
        Invoke-FixtureGit $script:owner @('rev-parse', 'HEAD') | Should -BeExactly $newHead
        $script:coordination | Should -Match 'do not merge, dispatch or create an attempt again'
        $script:coordination | Should -Match 'Failed combined checks retain integrated work'
        $script:coordination | Should -Match 'saved report or journal event cannot reconstruct'
        $script:coordination | Should -Match 'Permission, busy activity and checkpoint approval'
        $script:coordination | Should -Match 'not native-helper enforcement or live App proof'
    }
}

Describe 'Unatended capacity and finite visits (local contracts, not model or App behavior)' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:coordination = Get-Content (Join-Path $script:repo `
            'plugins\unatended\skills\unattended\assets\coordination.md') -Raw
        $script:ciGuide = Get-Content (Join-Path $script:repo `
            'plugins\continue-implementation\skills\ci\assets\app-coordinator.md') -Raw
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:native = Join-Path $TestDrive 'capacity-native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $script:native `
            -Name @('unatended', 'autopilot', 'continue-implementation',
                'create-implementation-plan', 'code-review', 'design-review')
        $script:ciScripts = Join-Path $script:native 'continue-implementation\skills\ci\scripts'
        Import-Module (Join-Path $script:ciScripts 'PlanState.psm1') -Force -DisableNameChecking
        $script:consumer = Join-Path $TestDrive 'capacity-consumer'
        $script:plans = @{}
        $script:ids = @{ A = 'aaa001'; B = 'bbb002'; C = 'ccc003'; D = 'ddd004'; E = 'eee005' }
        $intent = '# Intent' + "`n`n" + (@('Goal', 'Desired outcome', 'Success signals',
            'Non-goals', 'Definition of done') | ForEach-Object {
                "## $_`n`nDisposable local contract fixture; no App or provider effects."
            } | Join-String -Separator "`n`n")
        foreach ($label in @('A', 'B', 'C', 'D', 'E')) {
            $id = $script:ids[$label]
            $folder = Join-Path $script:consumer "docs\implementation-plans\fff006-2026-01-01-$id-$label"
            $assets = Join-Path $folder 'assets'
            [void][IO.Directory]::CreateDirectory($assets)
            $script:plans[$label] = Join-Path $folder 'plan.md'
            $dependency = if ($label -eq 'E') { '<!-- depends-on: aaa001 -->' } else { '' }
            $role = if ($label -eq 'A') { '@human' } else { '' }
            Set-Content $script:plans[$label] @"
# ${id}: $label
<!-- plan-id: $id -->
<!-- epic: fff006 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->
$dependency

## Assets

- Intent - [assets/intent.md](assets/intent.md)
- Requirements - [assets/requirements.md](assets/requirements.md)
- Risks - [assets/risks.md](assets/risks.md)
- Decisions - [assets/decisions.md](assets/decisions.md)

## Phase 1: Local fixture

- [ ] 1.1 Work $role ``S``
"@
            Set-Content (Join-Path $assets 'intent.md') ($intent + "`n`nFixture plan: $id.")
            Set-Content (Join-Path $assets 'requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Retain selected scope | Native facts only | 1.1 |
'@
            Set-Content (Join-Path $assets 'risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Fixture mistaken for host qualification | Medium | High | No host effects | 1.1 |
'@
            Set-Content (Join-Path $assets 'decisions.md') '# Decisions', '',
                '- DEC-1: Local fixture only; human and host gates remain pending.'
            Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

Native read-only discovery, criteria and slice helpers; no scheduler or host simulation.

## Program flow

```mermaid
flowchart LR
  F[Fixture] --> N[Native facts] --> C[Contract assertions]
```
'@
            if ($label -ne 'D') {
                $digest = Get-PlanningContextDigest -PlanDir $folder
                $text = (Get-Content $script:plans[$label] -Raw).Replace(
                    'planning-confirmed: pending', "planning-confirmed: sha256:$digest")
                Set-Content $script:plans[$label] $text -NoNewline
            }
        }
        git -C $script:consumer init -q
        git -C $script:consumer add -- docs
        git -C $script:consumer -c user.name=Fixture -c user.email=fixture@example.invalid `
            commit -qm 'confirmed local capacity fixtures'
        if ($LASTEXITCODE) { throw 'Capacity fixture Git setup failed.' }
    }

    It 'test:Unatended.Capacity preserves A/B/C/D/E discovery and separates ready facts from admission' {
        $rollup = Get-EpicRollup -EpicId fff006 -RepoRoot $script:consumer
        @($rollup.Children.Id).Count | Should -Be 5
        ($rollup.Children | Where-Object Id -EQ $script:ids.A).NextStepHuman | Should -BeTrue
        ($rollup.Children | Where-Object Id -EQ $script:ids.E).UnmetDependsOn |
            Should -Contain $script:ids.A
        ($rollup.Children | Where-Object Id -EQ $script:ids.C).IsBlocked | Should -BeFalse
        ($rollup.Children | Where-Object Id -EQ $script:ids.D).IsBlocked | Should -BeFalse
        Import-Module (Join-Path $script:ciScripts 'DirectWorkflow.psm1') -Force
        (Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference $script:ids.C).Status |
            Should -BeExactly ready
        { Test-PlanCriteriaBaseline -RepoRoot $script:consumer -PlanReference $script:ids.D } |
            Should -Throw '*no valid planning-confirmed marker*'
        foreach ($row in @(
                '\| A \|.*human-blocked.*\| Retain A''s owner and gate; yield',
                '\| B \|.*running.*\| Keep B in one slot',
                '\| C \|.*independent.*\| Admit C through its CI owner',
                '\| D \|.*Unconfirmed.*\| Withhold D',
                '\| E \|.*not accepted/integrated complete.*\| Withhold E')) {
            $script:coordination | Should -Match $row
        }
        $script:coordination | Should -Match 'one integration writer per branch'
        $script:coordination | Should -Match 'One coordinator per plan'
        $script:coordination | Should -Match 'unreconciled dispatch with unknown activity/effects.*Reserve one slot'
        $script:coordination | Should -Match 'retaining plan/session/run identity.*dispatch history'
        $script:coordination | Should -Match 'no running/unknown slices'
        $script:coordination | Should -Match 'A and B reserve both slots and C waits'
        $script:coordination | Should -Match 'do not preempt B/C or create a third executing plan'
        $script:coordination | Should -Match 'A child at a human gate may still\s+have independent admitted AI work'
    }

    It 'test:Unatended.Capacity yields definitively blocked capacity while retained active history still prevents duplicate dispatch' {
        $script:coordination | Should -Match '\| Known non-running plan, no running/unknown slices,.*only operator-blocked.*historical dispatch still active \| Yield its executable slot'
        $script:coordination | Should -Match '\| A \|.*human-blocked.*historical dispatch still active \|.*yield its executable slot without clearing dispatch history'
        $script:coordination | Should -Match 'Historical dispatch stays active until a supported disposition'
        $script:coordination | Should -Not -Match 'Known running plan or CI slice; active dispatch not yet reconciled'
        Import-Module (Join-Path $script:ciScripts 'PlanState.psm1') -Force -DisableNameChecking
        $metadata = Get-PlanMetadata -Path $script:plans.C -RepoRoot $script:consumer
        $retained = Get-PlanExecutionWave -Metadata $metadata -WriteScope @{ '1.1' = @('src/retained') } `
            -ActiveStep 1.1
        $retained.Steps.Count | Should -Be 0
        $metadata.Steps[0].Status | Should -BeExactly ' '
    }

    It 'test:Unatended.Capacity leaves independent single-plan slice concurrency to native CI with no two-worker quota' {
        Import-Module (Join-Path $script:ciScripts 'PlanState.psm1') -Force -DisableNameChecking
        $path = $script:plans.C
        $bytes = [IO.File]::ReadAllBytes($path)
        try {
            $text = (Get-Content $path -Raw).Replace('- [ ] 1.1 Work  `S`', @'
- [ ] 1.1 Human @human `S`
- [ ] 1.2 Dependent [after: 1.1] `S`

## Phase 2: Independent work

- [ ] 2.1 First `S`
- [ ] 2.2 Second `S`
- [ ] 2.3 Third `S`
'@)
            Set-Content $path $text -NoNewline
            $metadata = Get-PlanMetadata -Path $path -RepoRoot $script:consumer
            $scopes = @{ '2.1' = @('src/first'); '2.2' = @('src/second'); '2.3' = @('src/third') }
            $wave = Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes
            @($wave.Steps.Id) | Should -Be @('2.1', '2.2', '2.3')
            ($wave.Waiting | Where-Object Id -EQ '1.1').Reason | Should -BeExactly human
            ($wave.Waiting | Where-Object Id -EQ '1.2').Reason | Should -BeExactly dependency
            $active = Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes -ActiveStep 2.1
            @($active.Steps.Id) | Should -Be @('2.2', '2.3')
            $scopes['2.2'] = @('src/first/child')
            $shared = Get-PlanExecutionWave -Metadata $metadata -WriteScope $scopes -ActiveStep 2.1
            ($shared.Waiting | Where-Object Id -EQ '2.2').Reason | Should -BeExactly shared-writer
            @($shared.Steps.Id) | Should -Be @('2.3')
        }
        finally { [IO.File]::WriteAllBytes($path, $bytes) }
        $script:coordination | Should -Match 'two-plan quota never applies\s+to slice workers'
        $script:coordination | Should -Match 'do not select an unrelated plan to fill a slot'
        $script:coordination | Should -Match 'only its CI owner selects that wave'
        $script:ciGuide | Should -Match 'outer epic run with up to two eligible\s+plan CI coordinators'
        $script:ciGuide | Should -Match 'does not change the retained serial app-epic route'
        $script:ciGuide | Should -Match 'One-plan `/unattended` stays on the selected plan with CI-owned\s+slice concurrency'
    }

    It 'test:Unatended.Monitoring binds notification and scheduled re-entry to one finite same-owner visit' {
        foreach ($contract in @('one finite visit and returns', 'get_session_automation',
                'save_session_automation', 'same session with existing context',
                'admitted cadence and finite end/stop condition',
                'never replace another owner''s schedule',
                'Do not use app-wide `save_workflow`',
                'create a duplicate',
                'Notifications and scheduled wakes use',
                'lost authority or unsupported recovery stops',
                'exact request IDs', 'Send a child a message only if it must do something different',
                'no `Start-Sleep`, busy loop, shell poller',
                'unchanged visits create no',
                'unresolved effects stop with `42`, not another create/send')) {
            $script:coordination | Should -Match ([regex]::Escape($contract))
        }
        $script:coordination | Should -Match 'Reconcile capacity before every start'
        $script:coordination | Should -Match 'same owners, run/criteria and schedule first'
    }

    It 'test:Unatended.Monitoring gates late wakes and inspection overruns before automatic effects' {
        $script:coordination | Should -Match 'At visit entry and immediately before each automatic effect, compare current host time with the\s+admitted finite end'
        $script:coordination | Should -Match 'Recheck after owner/status inspection and between effects'
        $script:coordination | Should -Match 'At or after the finite end, perform only owned-schedule cleanup/readback and handback: no new\s+automatic effects'
        $script:coordination | Should -Match 'delegated answers/approvals, owner or worker creation/continuation, integration,\s+idle refresh and schedule creation/renewal'
        $script:coordination | Should -Match 'do not stop existing children'
        $script:coordination | Should -Match 'If current time or the end binding cannot be established, withhold\s+automatic effects'
        $script:coordination | Should -Match '(?s)Each visit:\s+1\. Apply the deadline gate, then inspect.*?2\. Recheck the deadline after inspection and immediately before each effect\.\s+Answer only'
        $script:coordination | Should -Match "Later direct operator responses remain governed by their original handler's separate permission\s+and time checks"
    }

    It 'test:Unatended.Monitoring hands back human gates without blocking finite visits or deferring deadline cleanup' {
        $script:coordination | Should -Match 'During a scheduled or otherwise finite visit, never call `relay_session_input` or any\s+other blocking user-input relay/wait'
        $script:coordination | Should -Match 'Keep human/material/host gates pending in the owning session'
        $script:coordination | Should -Match 'Surface the exact gate to the coordinator/user without answering it'
        $script:coordination | Should -Match 'owning session ID, current\s+request ID, affected criterion/question, choices'
        $script:coordination | Should -Match 'practical consequence and missing operator/host\s+action'
        $script:coordination | Should -Match 'Apply the stop rules below before returning from the visit'
        $script:coordination | Should -Match 'do not postpone owned-schedule cleanup at the admitted deadline\s+until a user responds'
        $script:coordination | Should -Match 'otherwise retain only the admitted schedule within its finite end'
    }

    It 'test:Unatended.Monitoring retains direct operator handling after schedule cleanup without restoring automatic authority' {
        $script:coordination | Should -Match 'Clearing the owned monitoring schedule alone retains pending gates; it neither cancels nor satisfies\s+them'
        $script:coordination | Should -Match 'Do not send a broader stop to their owners merely because monitoring ended'
        $script:coordination | Should -Match "A later direct\s+operator response returns to the original owner's handler and its existing exact-source, permission\s+and time checks"
        $script:coordination | Should -Match 'active monitoring is not an added prerequisite'
        $script:coordination | Should -Match 'Cleanup grants no permission,\s+restores no prior automatic authority, extends no expired bound and overrides no explicit operator\s+cancellation'
        $script:coordination | Should -Match 'Do not restart scheduling without applicable admission'
    }

    It 'test:Unatended.Monitoring distinguishes finish/end/all-operator-blocked stops from running or unknown work' {
        foreach ($row in @(
                'verified requested finish.*Clear only the run-owned schedule',
                'Every remaining obligation is operator-blocked.*no running or unknown-active.*report incomplete',
                'Admitted finite end is reached.*Do not stop active children or discard source',
                'independent work is ready/running, or activity/effects are unknown.*Do not claim all-operator-blocked')) {
            $script:coordination | Should -Match $row
        }
        $script:coordination | Should -Match 'Cancellation failure stays visible.*never claim it stopped'
        $script:coordination | Should -Match 'No stop condition authorizes archive, cleanup, merge'
        $script:coordination | Should -Match '`save_session_automation` with tool input `clear: true`'
        $script:coordination | Should -Not -Match 'save_session_automation -clear'
    }

    It 'test:Unatended.Decisions retains consequential records and authority with existing owners while independent work proceeds' {
        foreach ($contract in @('affected plan/step/criterion, choice, rationale, practical consequence',
                'authority source', 'actual evidence', 'Missing evidence is explicitly missing',
                'historical records are not current permission',
                'assets/unattended-decissions.md', 'committing only between worker intervals',
                'does not write another owner''s files',
                'Add-CiIssueDecision', 'Get-CiIssueHandback',
                'do not duplicate that typed owner-journal record',
                'This epic coordinator''s existing conversation',
                'No common ledger or new epic journal',
                'outside delegated choices', 'affected action/dependents pending with `42`',
                'only independently admitted unaffected work',
                '`/cip` owns scoped reconfirmation',
                'Never clear a dispatch, overwrite criteria',
                'Coalesce unchanged genuine blockers')) {
            $script:coordination | Should -Match ([regex]::Escape($contract))
        }
        $script:coordination | Should -Match 'replacing known-blocked A with eligible C records DEC-3/REQ-4'
        $script:coordination | Should -Match 'receipt is uncertain, record uncertainty, reserve capacity'
        $installedGuide = Get-Content (Join-Path $script:native `
            'unatended\skills\unattended\assets\coordination.md') -Raw
        $installedGuide | Should -BeExactly $script:coordination
        $installedGuide | Should -Match 'They do not execute model decisions, App notifications/automations or live integration'
        @((Get-Content (Join-Path $script:native 'unatended\plugin.json') -Raw |
                ConvertFrom-Json).files.src | Where-Object { $_ -match '\.ps[md]?1$' }).Count |
            Should -Be 0
    }
}
