#requires -Version 7.0
Describe 'Whole-plan layered terminal handoff' {
    BeforeAll { $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-ReviewLayersDemo.ps1' }
    It 'test:ReviewLayers.HumanGate refuses actual owner-plan human acceptance without marking it' {
        $result = & $demo -Scenario HumanGate | ConvertFrom-Json
        $result.WholePlanReady | Should -BeFalse
        $result.Refusal | Should -Match 'every owner-plan step and human gate completed: 1.4'
        $result.ActualPlan | Should -Match '(?m)^- \[ \] 1\.4 Human acceptance @human'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.OmittedAi refuses unfinished owner-plan work omitted from the revision set' {
        $result = & $demo -Scenario OmittedAi | ConvertFrom-Json
        $result.WholePlanReady | Should -BeFalse
        $result.Refusal | Should -Match 'every owner-plan step and human gate completed: 1.5'
        $result.ActualPlan | Should -Match '(?m)^- \[ \] 1\.5 Omitted AI outcome'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.TerminalFeedback returns actual readiness and delivers once across repeated calls' {
        $result = & $demo -Scenario TerminalFeedback | ConvertFrom-Json
        $result.Refusal | Should -BeNullOrEmpty
        $result.WholePlanReady | Should -BeTrue
        $result.Actual.Feedback.Status | Should -BeExactly accepted
        $result.Tick.outcome | Should -BeExactly ready-for-human-merge
        $result.Tick.feedback.Status | Should -BeExactly accepted
        $result.Actual.Feedback.Request.Revisions[0].Commit | Should -BeExactly $result.ExpectedSource
        $result.Actual.Feedback.Key | Should -BeExactly $result.DeliveredKey
        $result.Sends | Should -Be 1
        $result.TerminalEvents | Should -Be 1
        $result.Opens | Should -Be 1
    }
    It 'test:ReviewLayers.TerminalReplay adopts the same terminal handoff in a fresh process' {
        $result = & $demo -Scenario TerminalReplay | ConvertFrom-Json
        $result.Refusal | Should -BeNullOrEmpty
        $result.Actual.WholePlanReady | Should -BeTrue
        $result.CombinedCalls | Should -Be 1
        $result.Fresh.Outcome | Should -BeExactly ready-for-human-merge
        $result.Fresh.Feedback | Should -BeExactly accepted
        $result.Fresh.Key | Should -BeExactly $result.DeliveredKey
        $result.Fresh.Sends | Should -Be 1
        $result.Sends | Should -Be 1
        $result.TerminalEvents | Should -Be 1
        $result.Opens | Should -Be 1
    }
    It 'test:ReviewLayers.TerminalOptOut preserves readiness without sending feedback' {
        $result = & $demo -Scenario TerminalOptOut | ConvertFrom-Json
        $result.Refusal | Should -BeNullOrEmpty
        $result.Actual.WholePlanReady | Should -BeTrue
        $result.Actual.Feedback.Status | Should -BeExactly opted-out
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.LayerOnlyFeedback cannot hand off on a layer-only green' {
        $result = & $demo -Scenario LayerOnlyFeedback | ConvertFrom-Json
        $result.Refusal | Should -BeExactly 'Layer checks are not whole-plan terminal review or feedback authority.'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.TerminalFailedCheck cannot hand off on failed checks' {
        $result = & $demo -Scenario TerminalFailedCheck | ConvertFrom-Json
        $result.Refusal | Should -BeExactly 'Whole-plan readiness requires current checks for every layer.'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.TerminalStaleReview cannot hand off using an old whole-plan review' {
        $result = & $demo -Scenario TerminalStaleReview | ConvertFrom-Json
        $result.Refusal | Should -BeExactly 'Whole-plan readiness requires one clean exact-source whole-plan review.'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.TerminalMovedRef refuses changed refs before a deferred terminal handoff' {
        $result = & $demo -Scenario TerminalMovedRef | ConvertFrom-Json
        $result.Actual.WholePlanReady | Should -BeTrue
        $result.Refusal | Should -BeExactly 'Layer refs moved after whole-plan readiness.'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
    It 'test:ReviewLayers.TerminalDirtySource refuses concurrent product edits before a deferred handoff' {
        $result = & $demo -Scenario TerminalDirtySource | ConvertFrom-Json
        $result.Actual.WholePlanReady | Should -BeTrue
        $result.Refusal | Should -BeExactly 'Layer terminal source changed outside its admitted feedback journal.'
        $result.Sends | Should -Be 0
        $result.TerminalEvents | Should -Be 0
    }
}
