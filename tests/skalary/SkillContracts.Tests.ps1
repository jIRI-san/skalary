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

    It 'test:benchmark-source-checks-are-conditional-and-dec16-keeps-isolation-unknown' {
        $autopilotSkill = Get-SkillText 'plugins/autopilot/skills/autopilot/SKILL.md'
        $crSkill = Get-SkillText 'plugins/code-review/skills/cr/SKILL.md'
        $agent = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'

        $autopilotSkill | Should -Match '(?s)An admitted `BenchmarkSource` selects the strict projected-source route.*?Only on\s+that route, follow.*?Benchmark-only projected sources.*?before work, dispatch\s+or resume'
        $crSkill | Should -Match '(?s)An admitted `BenchmarkSource` selects a strict benchmark route.*?Only on that route, follow.*?Benchmark-only projected sources.*?before work, dispatch\s+or resume'
        $agent | Should -Match '(?s)Only an explicitly admitted strict `BenchmarkSource` run uses.*?Benchmark-only projected sources.*?before mutation\s+or nested dispatch'
        $agent | Should -Match 'declared write paths,\s*real trust/tool permissions and no-provider/deploy/credential-access precautions'
        $agent | Should -Match '(?s)DEC-16 adds no\s+isolation-qualification gate.*?effective isolation remains unknown'
        $agent | Should -Match 'distinct worktree/environment'
        $agent | Should -Match 'Repeat the selected\s+route''s binding and criteria checks'
    }

    It 'test:benchmark-dec16-coordinator-separates-candidate-bindings-from-strict-origins' {
        $ci = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
        $dispatch = [regex]::Match(
            $ci,
            '(?s)### Benchmark-only explicit model(.*?)### Descriptive project sources'
        ).Groups[1].Value
        $candidateRoute = [regex]::Match(
            $ci,
            '(?s)### Descriptive project sources \(DEC-16\)(.*?)### Local development sources'
        ).Groups[1].Value
        $workerKickoff = [regex]::Match(
            $ci,
            '(?s)Kickoff names \*\*App CI slice worker\*\*(.*?)Never request the installed plugin-qualified agent in either project mode'
        ).Value
        $dispatch = $dispatch -replace '\s+', ' '
        $candidateRoute = $candidateRoute -replace '\s+', ' '
        $workerKickoff = $workerKickoff -replace '\s+', ' '

        $dispatch | Should -Match '(?s)Only the strict `BenchmarkSource` project route requires.*?strict protocol'
        $dispatch | Should -Match '(?s)DEC-16 imports `CiCoordination\.psm1` from the declared candidate.*?`New-CiRevisionSet -BenchmarkCandidate`.*?`Get-CiModelRequest -ExpectedBenchmarkCandidate`'
        $dispatch | Should -Match '(?s)DEC-16 uses the candidate project''s `CiCoordination\.psm1` and `-ExpectedBenchmarkCandidate`.*?without requiring an origin observation'
        $dispatch | Should -Match '(?s)Strict\s+`BenchmarkSource` project calls also carry.*?ExpectedBenchmarkSource.*?RequiredOrigin.*?ObservedOrigin'
        $dispatch | Should -Match '(?s)DEC-16 descriptive project calls instead carry.*?BenchmarkCandidate.*?ExpectedBenchmarkCandidate.*?neither `RequiredOrigin` nor `ObservedOrigin`'
        $dispatch | Should -Match '(?s)strict source calls additionally pass `-ExpectedBenchmarkSource`.*?DEC-16 calls use the candidate project''s declared.*?CoordinationJournal\.psm1.*?pass `-ExpectedBenchmarkCandidate`'
        $dispatch | Should -Not -Match 'Project mode also carries `BenchmarkSource`'
        $dispatch | Should -Not -Match 'recipient checks both expected bindings and fresh local origins before work'

        $candidateRoute | Should -Match '(?s)Get-CiModelRequest\s+-ExpectedBenchmarkCandidate <original>.*?project selector.*?candidate binding'
        $workerKickoff | Should -Match '(?s)Strict `BenchmarkSource` project mode supplies.*?RequiredOrigin.*?fresh local observations'
        $workerKickoff | Should -Match '(?s)DEC-16 descriptive project mode instead supplies `BenchmarkCandidate` and `ExpectedBenchmarkCandidate`.*?candidate project agent selector.*?does not require `RequiredOrigin` or fresh origin observations'
        $workerKickoff | Should -Not -Match 'Project mode instead supplies `BenchmarkSource`'
    }

    It 'test:benchmark-dec16-uses-candidate-project-ci-helpers' {
        $ci = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
        $dispatch = [regex]::Match(
            $ci,
            '(?s)### Benchmark-only explicit model(.*?)### Descriptive project sources'
        ).Groups[1].Value -replace '\s+', ' '
        $candidateRoute = [regex]::Match(
            $ci,
            '(?s)### Descriptive project sources \(DEC-16\)(.*?)### Local development sources'
        ).Groups[1].Value -replace '\s+', ' '

        $dispatch | Should -Match 'DEC-16 instead uses the candidate project''s declared CI helper modules'
        $dispatch | Should -Not -Match 'DEC-16 descriptive project route uses the admitted native CI helper'
        $candidateRoute | Should -Match 'Declare the candidate `.github/skills/ci/scripts/CiCoordination\.psm1`, `CoordinationJournal\.psm1`'
        $candidateRoute | Should -Match 'Use those candidate copies for `Get-CiModelRequest`, `New-CiRevisionSet`, `Open-CiCoordinationJournal` and `Resume-CiCoordinationJournal`'
        $candidateRoute | Should -Match 'candidate journal module''s `Get-CiRuntimeIdentity -AppPluginRoot <installed-plugin-root>` path to observe the installed App/runtime, keeping that `Identity` separate from `BenchmarkCandidate`'
        $candidateRoute | Should -Match 'These selected paths do not prove host loading or effective routing'

        $ciSkill = (Get-SkillText 'plugins/continue-implementation/skills/ci/SKILL.md') -replace '\s+', ' '
        $ciSkill | Should -Match 'For DEC-16, use `\.github/skills/ci/scripts/CiCoordination\.psm1` from the declared candidate project paths'

        foreach ($path in @(
                'plugins/autopilot/skills/autopilot/SKILL.md',
                'plugins/create-implementation-plan/skills/cip/SKILL.md',
                'plugins/code-review/skills/cr/SKILL.md',
                'plugins/design-review/skills/dr/SKILL.md'
            )) {
            $consumer = (Get-SkillText $path) -replace '\s+', ' '
            $consumer | Should -Match 'For DEC-16, resolve the candidate project''s CI-root-relative `scripts/CiCoordination\.psm1` and `scripts/CoordinationJournal\.psm1` from the declared candidate project paths\. Use candidate `Get-CiModelRequest -ExpectedBenchmarkCandidate <original>` for measured requests; do not resolve candidate-aware parameters from the installed native helper'
            $consumer | Should -Not -Match '\.github/skills/ci/scripts/(CiCoordination|CoordinationJournal)\.psm1'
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
        $direct = [regex]::Match($skill, '(?sm)^## Ordinary local App work\s+(.*?)(?=^\*\*VS Code Fusion)').Groups[1].Value
        $direct | Should -Match '(?s)current App worktree.*only writer.*Test-PlanCriteriaBaseline.*Invoke-DirectEvidence'
        $direct | Should -Match '(?s)Hand back what is usable, its exact commit and acceptance result.*Completion does not trigger a finalizer'
        $direct | Should -Not -Match 'Archive-Plan\.ps1|Confirm-CiRuntimeAwareness|create_session'
        $guide = Get-SkillText 'plugins/continue-implementation/skills/ci/assets/app-coordinator.md'
        $guide | Should -Match 'An unarchived plan alone is not a request for finalization'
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
