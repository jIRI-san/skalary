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
        $script:review | Should -Match 'selected operator wording and confirmed interpretations'
    }
}
