#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'planning direct structural evals' {
    BeforeAll {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..' '..' '..')).Path
        $plugin = Join-Path $root 'plugins/create-implementation-plan'
        $script:manifest = Get-Content (Join-Path $plugin 'plugin.json') -Raw | ConvertFrom-Json
        $script:cip = Get-Content (Join-Path $plugin 'skills/cip/SKILL.md') -Raw
        $script:cep = Get-Content (Join-Path $plugin 'skills/cep/SKILL.md') -Raw
        $script:decision = Get-Content (
            Join-Path $plugin 'skills/cip/assets/decision-protocol.md'
        ) -Raw
        $script:review = Get-Content (
            Join-Path $plugin 'skills/cip/assets/pre-confirmation-review.md'
        ) -Raw
    }

    It 'eval:DirectWorkflow.CIP.ConsumerContract uses decision-ready native planning with a normal judge' {
        foreach ($text in @($script:cip, $script:cep)) {
            $text | Should -Match 'design-and-requirements|design and acceptance criteria'
            $text | Should -Match 'Judge'
            $text | Should -Match 'three-call ceiling'
        }
        $script:decision | Should -Match '`effort: <1-10>`'
        $script:decision | Should -Match '`complexity: <1-10>`'
    }

    It 'ships direct historical context with its direct module' {
        $dest = @($script:manifest.files | ForEach-Object { [string]$_.dest }) -join "`n"
        $dest | Should -Match 'Get-DirectPlanArtifactConsumerContext\.ps1'
        $dest | Should -Match 'DirectWorkflow\.psm1'
        @($script:manifest.files | Where-Object {
                [string]$_.dest -match 'Get-DirectPlanArtifactConsumerContext\.ps1$'
            }).Count | Should -Be 2
    }

    It 'eval:PlanningReview.CIP requires design review and evaluates only a nonempty finding set' {
        $script:cip | Should -Match '(?s)complete draft.*?pre-confirmation-review'
        $script:cip | Should -Match '(?s)secondary-model-high`/high.*?primary-model-high`/high'
        $script:cip | Should -Match 'one operator choice'
        $script:cip | Should -Match 'never\s+rerun'
        $script:cip | Should -Match '(?s)selected edits.*?planning-confirmed'

        foreach ($token in @(
                'Explicitly no findings:** skip the applicability pass and the edit-selection question',
                'One or more findings:** dispatch the applicability evaluator once with every finding',
                'Missing or ambiguous result:** stop visibly',
                'If either required call fails, is interrupted',
                'or is incomplete',
                'all evidence-backed design findings',
                'fix`, `simplify`, `defer`, or `ignore',
                'all findings and their recommendations in one consolidated operator selection',
                'not persisted as review state'
            )) {
            $script:review | Should -Match ([regex]::Escape($token))
        }
    }

    It 'eval:PlanningReview.CIP bounds epic coherency to targeted current evidence' {
        foreach ($token in @(
                'resolvable',
                'Resolve-Epic`/`Get-EpicRollup',
                'only sibling intent, owned outcome, interfaces, dependencies, and decisions',
                'current implementation or active contract',
                'scope overlap, ownership, interfaces, necessary acyclic dependencies, sequencing',
                'Do not load every sibling artifact or historical log',
                'mutate the epic or siblings',
                'cannot be established cheaply'
            )) {
            $script:review | Should -Match ([regex]::Escape($token))
        }
        $dest = @($script:manifest.files | ForEach-Object { [string]$_.dest })
        $dest | Should -Contain 'skills/cip/assets/pre-confirmation-review.md'
    }

    It 'test:PlanningReview.ScopeReport requires explicit coverage independently of the verdict' {
        $script:review | Should -Match '(?s)Require an explicit scope account identifying the requested scope examined and any requested material\s+not examined \(explicitly none for full coverage\), separate from the advisory verdict'
        $script:review | Should -Match '(?s)design, intent-alignment, caller-boundary, and epic-coherency work in that account'
        $script:review | Should -Match '(?s)missing context or unfinished review work as unreviewed scope, not merely an advisory caveat'
        $script:review | Should -Match 'never infer it from the verdict, findings, or absence of a missing-file statement'
        foreach ($text in @($script:cip, $script:review)) {
            $text | Should -Match '(?s)require a completed\s+call and an explicit,\s*unambiguous.*?all requested scope was\s*examined'
            $text | Should -Match '(?s)Scope coverage\s+is separate from the advisory\s+verdict; never infer it'
        }
    }

    It 'test:PlanningReview.ScopeCompleteContinuation preserves incomplete advice in the existing routes' {
        foreach ($text in @($script:cip, $script:review)) {
            $text | Should -Match '(?s)Preserve the\s+original verdict, every finding,\s+and every caveat verbatim\s+through applicability, operator selection,\s+and final confirmation'
            $text | Should -Match '(?s)A scope-complete advisory `incomplete`\s+verdict may follow.*?never\s+relabel it as `clean`'
        }
        $script:review | Should -Match '(?s)Explicitly no findings:\*\* skip the applicability pass and the edit-selection question\..*?carry every caveat to final confirmation'
        $script:review | Should -Match '(?s)One or more findings:\*\* dispatch the applicability evaluator once with every finding.*?intent drift or epic-coherency findings'
        $script:review | Should -Match 'all findings and their recommendations in one consolidated operator selection'
        $script:review | Should -Match '(?s)Apply only the selected\s+edits directly to the current plan'
        $script:review | Should -Match 'Then return to normal final confirmation'
    }

    It 'test:PlanningReview.IncompleteStop refuses missing scope and unfinished execution before confirmation' {
        $script:review | Should -Match '(?s)Missing/unreviewed scope or absent/ambiguous/contradictory coverage or output stops visibly before\s+applicability or confirmation'
        $script:review | Should -Match 'Missing or ambiguous result:\*\* stop visibly'
        $script:review | Should -Match '(?s)If either required call fails, is interrupted, or is incomplete in execution, state the failure and stop\s+before confirmation'
        $script:review | Should -Match 'An incomplete applicability result still stops'
        $script:cip | Should -Match '(?s)Missing/unreviewed scope or absent/ambiguous/contradictory output stops visibly before\s+applicability'
        $script:cip | Should -Match '(?s)Failed/interrupted calls, incomplete review execution, and incomplete applicability results\s+stop visibly before confirmation'
        foreach ($text in @($script:cip, $script:review)) {
            $text | Should -Not -Match '(?s)or incomplete result stops planning|or is incomplete, state the failure'
        }
    }

    It 'test:PlanningReview.CallBudget preserves call limits and operator authority without new state' {
        foreach ($text in @($script:cip, $script:review)) {
            $text | Should -Match '(?s)three-call ceiling;\s+a fourth requires a new operator\s+decision'
            $text | Should -Match '(?s)no additional call or execution\s+permission'
        }
        $script:review | Should -Match '(?s)Do not add a Judge, panel, corroboration pass, retry,\s+replacement fleet, or post-edit rerun'
        $script:review | Should -Match 'not persisted as review state'
        $script:review | Should -Match 'Do not invoke it after `planning-confirmed`'
        $script:cip | Should -Match '(?s)never\s+rerun\s+the protocol'
        $script:cip | Should -Match '(?s)confirm the current intent, requirements, risks, and decisions together\. Persist\s+the existing planning-confirmed marker only after that confirmation'
    }
}
