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
        $script:decision = Get-Content (Join-Path $plugin 'skills/cip/assets/decision-protocol.md') -Raw
        $script:review = Get-Content (Join-Path $plugin 'skills/cip/assets/pre-confirmation-review.md') -Raw
        $script:template = Get-Content (Join-Path $plugin 'skills/cip/assets/plan-template.md') -Raw
    }

    It 'eval:DirectWorkflow.CIP.ConsumerContract retains bounded decision-ready planning' {
        foreach ($text in @($script:cip, $script:cep)) {
            $text | Should -Match 'design/acceptance choice|design and acceptance criteria'
            $text | Should -Match 'Judge'
            $text | Should -Match 'three-call ceiling'
        }
        $script:decision | Should -Match '`effort: <1-10>`'
        $script:decision | Should -Match '`complexity: <1-10>`'
    }

    It 'ships direct historical context with its direct module' {
        $dest = @($script:manifest.files | ForEach-Object { [string]$_.dest })
        @($dest | Where-Object { $_ -match 'Get-DirectPlanArtifactConsumerContext\.ps1$' }).Count | Should -Be 2
        $dest | Should -Contain 'skills/cip/scripts/DirectWorkflow.psm1'
        $dest | Should -Contain 'skills/cip/assets/pre-confirmation-review.md'
    }

    It 'eval:ApproachDiscussion.CIP compares shapes before detailed planning without building prototypes' {
        $script:cip | Should -Match '(?s)Start new planning.*?approach discussion.*?not a detailed interview'
        $script:cip | Should -Match 'approach-discussion-before-commitment'
        $script:cip | Should -Match '(?s)Do not draft detailed requirements or implementation steps until.*?selects a direction'
        $discussion = ($script:decision -split '## Approach discussion before commitment\r?\n', 2)[1] `
            -split '\r?\n## Intent alignment before drafting', 2 | Select-Object -First 1
        $discussion | Should -Match 'two or three materially different feasible approaches'
        $discussion | Should -Match 'smallest useful change'
        $discussion | Should -Match 'only\s+one useful approach'
        foreach ($topic in @('Change size', 'estimated AI usage', 'complexity: <1-10>',
                'Limitations, drawbacks', 'API shape', 'entities/relationships', 'UI',
                'sequence diagram', 'Revise approaches', 'likes, dislikes', 'I need more details')) {
            $discussion | Should -Match ([regex]::Escape($topic))
        }
        $discussion | Should -Match '(?s)in the conversation.*?not only in a file or after drafting'
        $discussion | Should -Match '(?s)Rework the affected comparison.*?feedback changes it'
        $discussion | Should -Match '(?s)details request.*?without selecting it or advancing planning'
        $discussion | Should -Match 'existing `assets/design.md`'
        $discussion | Should -Match 'does not build prototypes'
        $discussion | Should -Match 'do not invoke it or require it automatically'
        $script:template | Should -Match 'before detailed criteria/steps'
    }

    It 'eval:PlanningEstimates.CIP uses advisory credit ranges across planning surfaces' {
        foreach ($text in @($script:cip, $script:template, $script:decision)) {
            $text | Should -Match '(?i)AI.credit range'
            $text | Should -Match 'confidence'
            $text | Should -Match 'assumptions|assumed model mix'
            $text | Should -Not -Match 'rough implementation effort|a time range with assumptions|\d+-\d+ (hours|days)'
        }
        $script:cip | Should -Match '(?s)input, cached input, cache-write and output tokens.*?applicable model/tier rate'
        $script:cip | Should -Match 'Cite the pricing source/date and conversion used'
        $script:cip | Should -Match 'estimation never blocks planning'
        $script:template | Should -Match 'not measured spend, spending caps'
        $script:decision | Should -Match 'invented, uncalibrated low-confidence ranges'
    }

    It 'eval:ApproachDiscussion.Resume reuses selected direction and confines replanning to affected choices' {
        $script:decision | Should -Match '(?s)Reuse an explicit current selection.*?verified `/ws` handoff'
        $script:decision | Should -Match 'For a resumed draft, continue the unresolved choice'
        $script:decision | Should -Match 'for scoped replanning, compare only affected'
        $script:decision | Should -Match 'does not change `/cep`''s epic-cut flow'
        $script:decision | Should -Match 'Discussion\s+selection is not final plan confirmation'
    }

    It 'eval:VerticalSlice.CIP makes a working outcome the first acceptance boundary' {
        $script:cip | Should -Match '(?s)first runnable, usable end-to-end behavior.*?default acceptance boundary'
        $script:cip | Should -Match 'Meeting that boundary completes the slice, not the whole plan'
        $script:cip | Should -Match 'distinct requirement and narrow proof'
        $script:cip | Should -Match '(?s)no runnable behavior is feasible.*?concrete blocker.*?smallest action'
        $script:template | Should -Match '(?s)default acceptance boundary.*?runnable, usable end-to-end behavior'
        $script:template | Should -Match 'distinct requirement and narrow proof'
    }

    It 'eval:PlanningReview.CIP is focused and optional with honest limitations' {
        $script:cip | Should -Match 'pre-confirmation review is optional'
        $script:cip | Should -Match '(?s)named consequential design risk.*?operator requests it'
        $script:cip | Should -Match 'Do not require full-plan scope accounting, a second applicability pass or a clean review'
        $script:review | Should -Match 'not the entire plan by default'
        $script:review | Should -Match 'Do not present incomplete or unavailable review as clean'
        $script:review | Should -Match 'no second model call is required'
        $script:review | Should -Match 'unresolved material decision'
        $script:review | Should -Match 'sanitized request summary and confirmed interpretations'
    }

    It 'requires sanitized intent without changing the original meaning' {
        $script:cip | Should -Match 'sanitized summary of the operator.s request separately from confirmed interpretation'
        $script:template | Should -Match 'do not copy chat or retain sensitive details'
        $script:decision | Should -Match '(?s)Never paste chat\s+messages, excerpts or transcripts into intent, decisions, the RFC, or follow-up capture'
        $script:decision | Should -Match '(?s)Omit\s+secrets, credentials, personal information, private links, and account- or machine-specific details'
        $script:decision | Should -Match '(?s)Preserve the operator.s original meaning and intent: keep the goals, scope, priorities,\s+constraints, exceptions and decisions unchanged'
        $script:decision | Should -Match 'ask for a safe restatement rather\s+than guessing'
        $script:decision | Should -Match '(?s)Apply the same sanitization to follow-ups.*?summarize\s+the substantive answer separately.*?explicit disposition'
    }
}
