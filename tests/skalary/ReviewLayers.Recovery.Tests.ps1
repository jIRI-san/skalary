#requires -Version 7.0
Describe 'Review-layer recovery through the project-owned public boundary' {
    BeforeAll {
        $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-ReviewLayersDemo.ps1'
    }
    It 'test:ReviewLayers.LowerFeedback accepts scoped feedback and invalidates dependent green before its next visit' {
        $result = & $demo -Scenario LowerFeedback | ConvertFrom-Json
        $result.Outcome | Should -BeExactly waiting-for-checks
        $result.PullRequestId | Should -BeExactly PR-1
        $result.UpperInvalidated | Should -BeExactly rechecking
        $result.UpperOldCheckRemoved | Should -BeTrue
        $result.ActualBehavior | Should -BeExactly A2
        $result.AcceptedHead | Should -BeExactly $result.Head
    }
    It 'test:ReviewLayers.Restart adopts the lost create after a module restart without opening duplicates' {
        $result = & $demo -Scenario Resume | ConvertFrom-Json
        $result.Lost | Should -BeExactly inconclusive
        $result.Adopted | Should -BeExactly PR-1
        $result.OriginalIds | Should -Be @('PR-1')
        $result.Opens | Should -Be 1
    }
    It 'test:ReviewLayers.UpperRestart adopts the dependent lost create after a module restart without opening duplicates' {
        $result = & $demo -Scenario ResumeUpper | ConvertFrom-Json
        $result.Lost | Should -BeExactly inconclusive
        $result.Adopted | Should -BeExactly PR-2
        $result.OriginalIds | Should -Be @('PR-1', 'PR-2')
        $result.Opens | Should -Be 2
    }
    It 'test:ReviewLayers.ResumeAndRestack rechecks the same PRs at the actual repaired source and target' {
        $result = & $demo -Scenario ResumeAndRestack | ConvertFrom-Json
        $result.OriginalIds | Should -Be @('PR-1', 'PR-2')
        $result.Opens | Should -Be 2
        $result.UpperInvalidated | Should -BeExactly rechecking
        $result.UpperOldCheckRemoved | Should -BeTrue
        $result.Lower.Outcome | Should -BeExactly waiting-for-checks
        $result.Upper.Outcome | Should -BeExactly ready-for-human-merge
        $result.Upper.BaseHead | Should -BeExactly $result.NewLowerHead
        $result.Upper.Head | Should -BeExactly $result.NewUpperHead
        $result.PullRequests[1].diff | Should -Match 'diff --git a/B.ps1 b/B.ps1'
        $result.PullRequests[1].diff | Should -Not -Match 'diff --git a/A.ps1 b/A.ps1'
        @($result.ProofCalls | Where-Object {
            $_.Head -ceq $result.NewUpperHead -and $_.Base -ceq $result.NewLowerHead
        }).Count | Should -BeGreaterThan 0
        $result.CombinedBehavior | Should -BeExactly 'A2 B'
        $result.WholePlanReady | Should -BeFalse
        $result.LiveProviderQualified | Should -BeFalse
    }
    It 'test:ReviewLayers.CombinedReadiness executes actual combined behavior and refuses readiness without the whole-plan review' {
        $result = & $demo -Scenario CombinedReadiness | ConvertFrom-Json
        $result.CombinedCalls | Should -Be 1
        $result.Refusal | Should -BeExactly 'Whole-plan readiness requires one clean exact-source whole-plan review.'
        $result.WholePlanReady | Should -BeFalse
    }
    It 'test:ReviewLayers.CombinedFailure refuses failed actual combined behavior despite passing layer checks' {
        $result = & $demo -Scenario CombinedFailure | ConvertFrom-Json
        $result.CombinedCalls | Should -Be 1
        $result.Refusal | Should -BeExactly 'Exact combined revision verification failed or supplied no verdict.'
    }
    It 'test:ReviewLayers.StaleWholeReview refuses a previous clean review at the new combined source' {
        $result = & $demo -Scenario StaleWholeReview | ConvertFrom-Json
        $result.CombinedCalls | Should -Be 1
        $result.Refusal | Should -BeExactly 'Whole-plan readiness requires one clean exact-source whole-plan review.'
    }
    It 'test:ReviewLayers.MovedReadinessRef checks actual layer refs after combined verification' {
        $result = & $demo -Scenario MovedReadinessRef | ConvertFrom-Json
        $result.CombinedCalls | Should -Be 1
        $result.Refusal | Should -BeExactly 'Layer refs moved during combined readiness checks.'
    }
    It 'test:ReviewLayers.ConflictingRepair preserves concurrent upper work and the previous acceptance' {
        $result = & $demo -Scenario RepairConflict | ConvertFrom-Json
        $result.Refusal | Should -BeExactly 'Restack changed the accepted incremental delta; preserve work for explicit conflict/feedback resolution.'
        $result.ActualBehavior | Should -BeExactly CONCURRENT
        $result.ActualHead | Should -BeExactly $result.CandidateHead
        $result.AcceptedHead | Should -BeExactly $result.PreviousHead
    }
    It 'test:ReviewLayers.ConcurrentRepair refuses a moved provider head without opening another PR' {
        $result = & $demo -Scenario ConcurrentRepair | ConvertFrom-Json
        $result.Outcome | Should -BeExactly terminal-failure
        $result.Reason | Should -BeExactly 'Pull-request original identity, open head or disabled auto-merge could not be established.'
        $result.Opens | Should -Be 2
        $result.WorkPreserved | Should -BeTrue
    }
    It 'test:ReviewLayers.StaleRepairCheck refuses a green check for a different actual base' {
        $result = & $demo -Scenario StaleBase | ConvertFrom-Json
        $result.Outcome | Should -BeExactly terminal-failure
        $result.Reason | Should -BeExactly 'Required layer check provenance is stale for the actual parent/base.'
    }
    It 'test:ReviewLayers.UncertainRepair refuses incomplete reconciliation without retrying create' {
        $result = & $demo -Scenario UncertainRepair | ConvertFrom-Json
        $result.Outcome | Should -BeExactly terminal-failure
        $result.Reason | Should -BeExactly 'PR reconciliation did not establish authoritative absence.'
        $result.Opens | Should -Be 2
    }
}
