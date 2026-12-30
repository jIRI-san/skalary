#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Skill invocation metadata' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $script:repoRoot 'tests\evals\EvalCommon.psm1') -Force
    }

    It 'allows model invocation for every native skill' {
        $skillCount = 0
        foreach ($plugin in Get-ChildItem -LiteralPath (Join-Path $script:repoRoot 'plugins') -Directory) {
            $manifest = Get-Content -LiteralPath (Join-Path $plugin.FullName 'plugin.json') -Raw |
                ConvertFrom-Json
            foreach ($file in $manifest.files) {
                if ([string]$file.src -notmatch '(?:^|[/\\])SKILL\.md$') {
                    continue
                }
                $skillCount++
                $path = Join-Path $plugin.FullName $file.src
                $frontmatter = Get-PluginFrontmatter -Path $path
                $frontmatter.Contains('disable-model-invocation') | Should -BeFalse -Because $path
                Test-RequiredFrontmatter -ArtifactType skill -Frontmatter $frontmatter -Path $path |
                    Should -BeTrue
            }
        }
        $skillCount | Should -BeGreaterThan 0
    }

    It 'accepts the default invocation behavior without weakening required skill metadata' {
        $frontmatter = @{
            name = 'example'
            description = 'Example skill'
            'user-invocable' = 'true'
        }
        Test-RequiredFrontmatter -ArtifactType skill -Frontmatter $frontmatter | Should -BeTrue
        foreach ($key in @('name', 'description', 'user-invocable')) {
            $missing = $frontmatter.Clone()
            $missing.Remove($key)
            { Test-RequiredFrontmatter -ArtifactType skill -Frontmatter $missing } |
                Should -Throw "*missing required frontmatter key '$key'*"
        }
    }
}

Describe 'Direct workflow skill contracts' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        function Get-SkillText {
            param([Parameter(Mandatory)][string]$Path)
            Get-Content -LiteralPath (Join-Path $script:repoRoot $Path) -Raw
        }
    }

    It 'test:ci-skill-retains-judgment protects criteria and visible outcomes' {
        $text = Get-SkillText 'plugins/continue-implementation/skills/ci/SKILL.md'
        $text | Should -Match 'Test-PlanCriteriaBaseline'
        $text | Should -Match 'Before any checklist, branch,\s*worktree, log, or source mutation'
        $text | Should -Match 'completed/refused/blocked/stuck/interrupted'
        $text | Should -Match 'operator-action stops retain `42`'
    }

    It 'test:ci-skill-planstate uses direct current-run evidence' {
        $text = Get-SkillText 'plugins/continue-implementation/skills/ci/SKILL.md'
        $text | Should -Match 'Invoke-DirectEvidence'
        $text | Should -Match 'active in-memory review result'
        $text | Should -Match 'persisted\s+Markdown is not authority'
    }

    It 'test:cip-skill-scripts confirms all four criteria before drafting' {
        $text = Get-SkillText 'plugins/create-implementation-plan/skills/cip/SKILL.md'
        $text | Should -Match 'current intent, requirements, risks, and decisions'
        $text | Should -Match 'planning-confirmed'
        $text | Should -Match 'Get-DirectPlanArtifactConsumerContext'
        $text | Should -Match 'Judge'
    }

    It 'test:PlanningReview.Optional keeps review focused and does not gate routine planning' {
        $cip = Get-SkillText 'plugins/create-implementation-plan/skills/cip/SKILL.md'
        $guide = Get-SkillText 'plugins/create-implementation-plan/skills/cip/assets/pre-confirmation-review.md'
        $dr = Get-SkillText 'plugins/design-review/skills/dr/SKILL.md'

        $cip | Should -Match 'pre-confirmation review is optional'
        $cip | Should -Match 'Do not require full-plan scope accounting, a second applicability pass or a clean review'
        $cip | Should -Match '(?s)unresolved\s+material decisions still require the operator'
        $guide | Should -Match 'not the entire plan by default'
        $guide | Should -Match 'Do not present incomplete or unavailable review as clean'
        $guide | Should -Match 'no second model call is required'
        $guide | Should -Match 'unresolved material decision'
        $dr | Should -Match 'caller role does not alter standalone `/dr` routing'
    }

    It 'test:VerticalSlice.Bounded plans a runnable slice and permits scoped correction' {
        $cip = Get-SkillText 'plugins/create-implementation-plan/skills/cip/SKILL.md'
        $ci = Get-SkillText 'plugins/continue-implementation/skills/ci/SKILL.md'
        $cip | Should -Match '(?s)first runnable, usable end-to-end behavior.*?default acceptance boundary'
        $cip | Should -Match 'Meeting that boundary completes the slice, not the whole plan'
        $cip | Should -Match '(?s)first step the smallest action that removes it.*?do not create a chain of\s+speculative prerequisites'
        $cip | Should -Match 'distinct requirement and narrow proof'
        $cip | Should -Match '(?s)scoped replanning.*?confirm\s+that change once.*?revised baseline'
        $ci | Should -Match '(?s)confirmed criteria do not require it.*?simpler in-bounds route'
        $ci | Should -Match '(?s)confirmed\s+criterion itself is over-specified.*?scoped `/cip` reconfirmation'
        $ci | Should -Match 'never call missing proof passed'
    }

    It 'test:autopilot-plan-id protects criteria in every launched agent' {
        $skill = Get-SkillText 'plugins/autopilot/skills/autopilot/SKILL.md'
        $agent = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'
        $skill | Should -Match 'Test-PlanCriteriaBaseline'
        $agent | Should -Match 'Test-PlanCriteriaBaseline'
        $agent | Should -Match 'Invoke-DirectEvidence'
    }

    It 'test:benchmark-source-checks-are-conditional-and-dec16-keeps-isolation-unknown keeps trial concerns in the benchmark owner guide' {
        $agent = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'
        $agent | Should -Match 'declared write paths,\s*real trust/tool permissions and no-provider/deploy/credential-access precautions'
        $agent | Should -Match 'distinct worktree/environment'
        $agent | Should -Match 'Repeat the selected\s+route''s binding and criteria checks'
        $guide = Get-SkillText 'docs/operator-guide/model-harness-benchmark.md'
        $guide | Should -Match '(?s)candidate `CiCoordination\.psm1`.*?Get-CiModelRequest -ExpectedBenchmarkCandidate.*?its `CoordinationJournal\.psm1`'
        $guide | Should -Match 'unknown loading,\s+effective routing and isolation remain unknown'
        foreach ($path in @(
                'plugins/autopilot/skills/autopilot/SKILL.md',
                'plugins/autopilot/agents/autopilot.agent.md',
                'plugins/continue-implementation/skills/ci/SKILL.md',
                'plugins/continue-implementation/skills/ci/assets/app-coordinator.md',
                'plugins/create-implementation-plan/skills/cip/SKILL.md',
                'plugins/code-review/skills/cr/SKILL.md',
                'plugins/code-review/agents/cr.agent.md',
                'plugins/design-review/skills/dr/SKILL.md',
                'plugins/design-review/agents/dr.agent.md'
            )) {
            (Get-SkillText $path) | Should -Not -Match '(?i)\bbenchmark|skalary-startup:|\b[0-9a-f]{40,64}\b' -Because $path
        }
    }

    It 'test:benchmark-third-start-is-conditional-not-a-new-campaign' {
        $guide = Get-SkillText 'docs/operator-guide/model-harness-benchmark.md'
        $design = Get-SkillText 'docs/design-notes/architecture/plugin-evals.design.md'

        foreach ($text in @($guide, $design)) {
            $text | Should -Match 'DEC-16 currently authorizes the first two'
            $text | Should -Match 'regression-led'
            $text | Should -Match 'third slot'
            $text | Should -Match 'operator(?: must)?\s+separately select'
            $text | Should -Match 'no third start is\s+currently authorized'
            $text | Should -Match '(?:does not require a new campaign|needs no new campaign)'
            $text | Should -Not -Match '(?i)no adaptation attempt, third trial|with no\s+adaptation start'
        }
    }

    It 'test:single-terminal-review prevents overlapping terminal review' {
        foreach ($path in @(
                'plugins/continue-implementation/skills/ci/SKILL.md',
                'plugins/autopilot/agents/autopilot.agent.md'
            )) {
            $text = Get-SkillText $path
            $text | Should -Match 'terminal phase skips post-phase'
            $text | Should -Match 'whole-plan\s+direct CR'
            $text | Should -Match 'Do not rerun unchanged scope|If scope is unchanged, do not rerun'
        }
    }

    It 'test:local-ci-handback separates accepted implementation from archive and review lifecycle' {
        $skill = Get-SkillText 'plugins/continue-implementation/skills/ci/SKILL.md'
        $direct = [regex]::Match($skill, '(?sm)^## Ordinary local App work\s+(.*?)(?=^## Shared execution rules)').Groups[1].Value
        $direct | Should -Match '(?s)current session is the coordinator.*?create one implementor session and reuse its worktree'
        $direct | Should -Match '(?s)Interactive and App Autopilot use the same.*?acceptance rules'
        $direct | Should -Match 'Completion does not trigger a finalizer'
        $direct | Should -Not -Match 'Archive-Plan\.ps1|Confirm-CiRuntimeAwareness|create_session'
        $skill | Should -Match 'assets/coordinated-routes\.md'
        $autopilot = Get-SkillText 'plugins/autopilot/skills/autopilot/SKILL.md'
        $autopilot | Should -Match '(?s)Ordinary In-context Autopilot runs the same `/ci` route.*?one persistent implementor'
        $local = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/local-implementor.md'
        $local | Should -Match '(?s)Create one local native\s+`create_session`\s+worktree.*?Reuse this same\s+session and worktree'
        $local | Should -Match '(?s)CandidateCommit <head>.*?Verify the agreed behavior once.*?Only the coordinator marks'
        $local | Should -Match 'Do not silently replace it'
        $local | Should -Match '(?s)New-CiRevisionSet.*?Open-CiCoordinationJournal'
        $local | Should -Match '(?s)Every CI run,.*?including ordinary local App work.*?owner journal'
        $local | Should -Match '(?s)best-effort.*?not a dispatch or acceptance prerequisite'
        $local | Should -Match '(?s)logging helper fails.*?warn.*?preserve existing bytes.*?continue from inspected current facts'
        $local | Should -Match '(?s)three ordered `commit` references.*?owner result commit.*?checked AI step'
        $local | Should -Match '(?s)Existing journal-free runs.*?Do not fabricate.*?does not require a new run.*?Archive-Plan.ps1'
        $local | Should -Not -Match 'Commit its declaration before dispatch|After declaring and committing the owner journal'
        $local | Should -Not -Match 'journal admission|assignment/base in the existing owner conversation'
        $guide = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
        $guide | Should -Match 'An unarchived plan alone is not a request for finalization'
    }

    It 'test:ci-publisher-write-scope checks publisher assignments before allocating or dispatching a worker' {
        $local = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/local-implementor.md'
        $local | Should -Match '(?s)\[publisher write scope\].*?before creating the first\s+worker.*?`create_session`'
        $guide = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
        $guide | Should -Match '(?s)For work in the Skalary publisher only.*?before creating a worker or dispatching an assignment.*?Sync-PluginScripts\.ps1 -WritePath \$writePaths.*?withhold that assignment'
        $guide | Should -Match '(?s)For a slice targeting the Skalary publisher,\s+apply \[publisher write scope\].*?before dispatch'
    }

    It 'test:local-ci-context-refresh bounds compaction and preserves acceptance authority' {
        $local = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/local-implementor.md'
        $context = [regex]::Match($local, '(?sm)^## Context at accepted boundaries\s+(.*?)(?=^## Existing journal-free runs)').Groups[1].Value
        $context | Should -Match '(?s)After acceptance and before the next assignment.*?crossing a\s+phase boundary'
        $context | Should -Match '(?s)Request it only when.*?substantial investigation/debugging.*?next outcome is substantially different.*?skip it when context is still small'
        $context | Should -Match 'not a new dependency or a mandatory compaction cadence'
        $context | Should -Match '(?s)same implementor session, worktree and environment.*?idle implementor.*?existing conversation'
        $context | Should -Match '(?s)goal/non-goals.*?protected-criteria references.*?accepted integration commit.*?blockers.*?discoveries.*?next outcome'
        $context | Should -Match 'Do not add a handoff file, journal prerequisite or replacement session'
        $context | Should -Match '(?s)coordinator asks this same implementor to call `compact_current_context` once'
        $context | Should -Match 'coordinator must not call its own tool expecting to compact the child'
        $context | Should -Match '(?s)only when an exposed control supports.*?completion can be observed'
        $context | Should -Match '(?s)slash command sent\s+as ordinary text does not prove native compaction'
        $context | Should -Match '(?s)no supported control.*?fails.*?uncertain result.*?report that limitation.*?context refresh'
        $context | Should -Match '(?s)does not reduce the\s+conversation history.*?does not block.*?otherwise-admitted assignment'
        $context | Should -Match '(?s)next assignment tells the implementor to\s+reread.*?plan/criteria.*?inspect current Git state.*?accepted base\s+before editing'
        $context | Should -Match '(?s)Never compact while required live review evidence awaits acceptance.*?before\s+acquiring.*?after its owner has consumed'
        $context | Should -Match 'summary cannot restore live review authority'
    }

    It 'test:local-ci-post-compaction reloads current phase before resuming implementation' {
        $agent = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'
        $local = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/local-implementor.md'
        foreach ($text in @($agent, $local)) {
            $text | Should -Match '(?s)automatic or manual conversation compaction.*?including mid-phase'
            $text | Should -Match '(?s)do not wait for the next\s+assignment'
            $text | Should -Match '(?s)confirmed plan and\s+protected criteria.*?current assigned phase/step.*?dependencies and human gates'
            $text | Should -Match '(?s)applicable\s+design/architecture notes.*?coordinator''s current\s+assignment and accepted base'
            $text | Should -Match '(?s)branch, HEAD and uncommitted changes.*?distinguish accepted work from in-progress\s+work and preserve both'
            $text | Should -Match '(?s)assignment, criteria or\s+accepted base is missing, ambiguous or\s+conflicts with current facts.*?preserve work and ask the\s+coordinator before affected implementation'
            $text | Should -Match '(?s)live review authority was lost, stop the\s+affected acceptance/finalization.*?do not reconstruct it from saved reports or\s+automatically rerun a terminal review'
        }
        $agent | Should -Match '(?s)App CI plan implementor.*?reload context before resuming implementation.*?assets/local-implementor\.md'
        $local | Should -Match 'instruction-driven recovery, not a guaranteed\s+host callback'
    }

    It 'test:review-direct-contract retains read-only and concrete threat guards' {
        foreach ($path in @(
                'plugins/code-review/skills/cr/SKILL.md',
                'plugins/design-review/skills/dr/SKILL.md'
            )) {
            $text = Get-SkillText $path
            $text | Should -Match 'read-only'
            $text | Should -Match 'Write-DirectReviewReport'
            $text | Should -Match 'attacker/untrusted input'
            $text | Should -Match 'reachable\s+capability'
            $text | Should -Match 'affected\s+asset'
            $text | Should -Match 'plausible\s+impact'
            $text | Should -Match 'clean`, `findings`, or `incomplete'
        }
    }

    It 'test:native-budget-contract bounds roles context and recovery' {
        foreach ($path in @(
                'plugins/create-implementation-plan/skills/cip/SKILL.md',
                'plugins/continue-implementation/skills/ci/SKILL.md',
                'plugins/autopilot/agents/autopilot.agent.md'
            )) {
            $text = Get-SkillText $path
            $text | Should -Match 'three-call ceiling'
            $text | Should -Match 'at most three'
            $text | Should -Match '400/800|target\s+400\s+words'
            $text | Should -Match 'Judge'
        }
    }

    It 'test:no-elapsed-agent-kill retains deterministic command timeouts' {
        $text = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'
        $text | Should -Match 'Never cancel because elapsed agent time'
        $text | Should -Match 'deterministic\s+build/test/command timeouts'
        $text | Should -Match 'Synchronous opaque calls'
    }
}
