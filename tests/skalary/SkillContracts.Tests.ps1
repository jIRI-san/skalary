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

    It 'test:PlanningReview.Ordering keeps pre-confirmation review planning-owned and bounded' {
        $cip = Get-SkillText 'plugins/create-implementation-plan/skills/cip/SKILL.md'
        $guide = Get-SkillText 'plugins/create-implementation-plan/skills/cip/assets/pre-confirmation-review.md'
        $dr = Get-SkillText 'plugins/design-review/skills/dr/SKILL.md'

        $cip | Should -Match '(?s)complete draft.*?secondary-model-high`/high.*?primary-model-high`/high'
        $cip | Should -Match '(?s)selected edits.*?planning-confirmed'
        $cip | Should -Match 'one operator choice'
        $cip | Should -Match 'never\s+rerun'
        $guide | Should -Match '(?s)Always dispatch the design reviewer once.*?Explicitly no findings:.*?skip the applicability pass.*?outstanding operator decisions.*?carry every caveat to final confirmation'
        $guide | Should -Match 'One or more findings:.*?dispatch the applicability evaluator once with every finding'
        $guide | Should -Match 'all findings and their recommendations in one consolidated operator selection'
        $guide | Should -Match 'not persisted as review state'
        foreach ($text in @($cip, $guide)) {
            $text | Should -Match '(?s)require a completed\s+call and an explicit,\s*unambiguous.*?all requested scope was\s*examined'
            $text | Should -Match '(?s)Preserve the original verdict, every finding,\s+and every caveat verbatim'
            $text | Should -Match '(?s)scope-complete advisory `incomplete`\s+verdict.*?never\s+relabel it as `clean`'
            $text | Should -Match 'Missing/unreviewed scope or absent/ambiguous/contradictory'
            $text | Should -Match 'incomplete applicability result'
            $text | Should -Match '(?s)three-call ceiling;\s+a fourth requires a new operator\s+decision'
        }
        $dr | Should -Match 'caller role does not alter standalone `/dr` routing'
    }

    It 'test:autopilot-plan-id protects criteria in every launched agent' {
        $skill = Get-SkillText 'plugins/autopilot/skills/autopilot/SKILL.md'
        $agent = Get-SkillText 'plugins/autopilot/agents/autopilot.agent.md'
        $skill | Should -Match 'Test-PlanCriteriaBaseline'
        $agent | Should -Match 'Test-PlanCriteriaBaseline'
        $agent | Should -Match 'Invoke-DirectEvidence'
    }

    It 'test:single-terminal-review prevents overlapping terminal review' {
        foreach ($path in @(
                'plugins/continue-implementation/skills/ci/SKILL.md',
                'plugins/autopilot/agents/autopilot.agent.md'
            )) {
            $text = Get-SkillText $path
            $text | Should -Match 'terminal phase skips post-phase'
            $text | Should -Match 'whole-plan\s+direct CR'
            $text | Should -Match 'If scope is unchanged, do not rerun'
        }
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
