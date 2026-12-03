#requires -Version 7.0
Describe 'Opt-in reviewable vertical delivery' {
    BeforeAll {
        $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-ReviewLayersDemo.ps1'
    }
    It 'test:ReviewLayers.IncrementalDiff publishes A, independent C, then only B against A through the project boundary' {
        $result = & $demo -Scenario IncrementalDiff | ConvertFrom-Json
        $result.Lower.BaseBranch | Should -BeExactly main
        $result.Upper.BaseBranch | Should -BeExactly feature/A
        $result.Independent.BaseBranch | Should -BeExactly main
        $result.BeforeUpper | Should -Be @('feature/A', 'feature/C')
        $result.AcceptedBeforeUpper | Should -Be @('a', 'c')
        $prs = $result.PullRequests
        $prs[0].diff | Should -Match 'diff --git a/A.ps1 b/A.ps1'
        $prs[0].diff | Should -Not -Match 'diff --git a/[BC].ps1'
        $prs[2].diff | Should -Match 'diff --git a/B.ps1 b/B.ps1'
        $prs[2].diff | Should -Not -Match 'diff --git a/[AC].ps1'
        $prs[1].diff | Should -Match 'diff --git a/C.ps1 b/C.ps1'
        $prs[1].diff | Should -Not -Match 'diff --git a/[AB].ps1'
        $result.Opens | Should -Be 3
        $result.Tick | Should -BeExactly waiting-for-host-layer-owner
        $result.WholePlanReady | Should -BeFalse
        $result.UpperGreen.Outcome | Should -BeExactly ready-for-human-merge
        $result.UpperGreen.WholePlanReady | Should -BeFalse
        $result.LiveProviderQualified | Should -BeFalse
    }
    It 'test:ReviewLayers.Guards withholds stale or unaccepted sources and preserves the single-PR default' {
        $result = & $demo -Scenario Guards | ConvertFrom-Json
        $result.DefaultMode | Should -BeExactly single
        $result.Refusals | Should -Be @('Unaccepted', 'FailedProof', 'WrongOwner', 'NoPublicationGrant',
            'APP_CI_WORKER', 'AUTOPILOT_CONTAINER', 'ChangedCut', 'StaleHead', 'MovedUltimateBase', 'MissingParentPr')
        $result.ProviderCalls | Should -Be 0
    }
    It 'test:ReviewLayers.MovedTarget withholds the actual open after reconciliation moves the base' {
        $result = & $demo -Scenario MovedTarget | ConvertFrom-Json
        $result.Outcome | Should -BeExactly terminal-failure
        $result.Reason | Should -BeExactly 'Layer source changed before publication.'
        $result.Opens | Should -Be 0
        $result.Actions | Should -Be @('reconcile')
    }
}
