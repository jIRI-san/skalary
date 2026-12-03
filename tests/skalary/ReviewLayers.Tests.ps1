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
    It 'test:ReviewLayers.SameFileRange refuses an accepted A whose earlier dispatch base carries an unrelated same-file feature' {
        $result = & $demo -Scenario SameFileGap | ConvertFrom-Json
        @($result.Accepted).Count | Should -Be 1
        $result.Patch | Should -Match '\+OTHER-FEATURE'
        $result.Patch | Should -Match '\+ACCEPTED-A'
        $result.Refusal | Should -BeExactly 'Review layer includes product changes outside its accepted start/result ranges.'
        $result.Opens | Should -Be 0
    }
    It 'test:ReviewLayers.MultiSlice preserves a declared layer made from two accepted same-file ranges' {
        $result = & $demo -Scenario MultiSlice | ConvertFrom-Json
        @($result.Accepted).Count | Should -Be 2
        $result.Accepted[1].StartCommit | Should -Not -BeExactly $result.Accepted[0].ResultCommit
        $result.Patch | Should -Match '\+ACCEPTED-A'
        $result.Patch | Should -Match '\+ACCEPTED-B'
        $result.PlanPatch | Should -Match '(?m)^\+- \[x\] 1\.1 '
        $result.PlanPatch | Should -Match '(?m)^\+- \[x\] 1\.2 '
        $result.PlanPatch | Should -Not -Match '(?m)^\+- \[x\] 1\.3 '
        $result.Refusal | Should -BeNullOrEmpty
        $result.Opens | Should -Be 1
    }
    It 'test:ReviewLayers.ChecklistGap refuses an unrelated completion between accepted layer ranges' {
        $result = & $demo -Scenario ChecklistGap | ConvertFrom-Json
        @($result.Accepted.SliceId) | Should -Be @('a', 'b')
        $result.PlanPatch | Should -Match '(?m)^\+- \[x\] 1\.1 '
        $result.PlanPatch | Should -Match '(?m)^\+- \[x\] 1\.2 '
        $result.PlanPatch | Should -Match '(?m)^\+- \[x\] 1\.3 '
        $result.Opens | Should -Be 0
        $result.Refusal | Should -BeExactly "Review layer changed an unauthorized checklist step '1.3'."
    }
    It 'test:ReviewLayers.OriginalCriteria refuses new confirmed criteria under an unchanged cut on the original chain' {
        $result = & $demo -Scenario ReconfirmedCriteria | ConvertFrom-Json
        $result.CutUnchanged | Should -BeTrue
        $result.CurrentCriteriaCommit | Should -Not -BeExactly $result.OriginalCriteriaCommit
        $result.CurrentMarker | Should -Not -BeExactly $result.OriginalMarker
        $result.Refusal | Should -BeExactly 'Review-layer criteria do not match the original chain binding.'
        $result.Opens | Should -Be 0
    }
}
