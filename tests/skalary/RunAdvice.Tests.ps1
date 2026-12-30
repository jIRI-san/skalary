#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Named trusted consumer read-only run advice' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceDemo.ps1'
        Import-Module (Join-Path $script:repo 'scripts\skalary\TerminalFeedback.psm1') -DisableNameChecking
    }
    It 'test:RunAdvice.RecentConsumer selects five recent distinct readable runs from the name, including mixed evidence and resumes' {
        $result = & $script:demo -ReaderPath (Join-Path $script:repo `
            'plugins\continue-implementation\skills\ci\scripts\Get-RecentRunAdvice.ps1')
        $context = $result.Context
        $context.Consumer | Should -Be AdviceDemo
        $context.ReadOnly | Should -BeTrue
        $context.DeliveryChanged | Should -BeFalse
        $context.Authority | Should -Be historical-context-only
        $context.Limit | Should -Be 5
        $context.ReadableRuns | Should -Be 5
        $readable = @($context.Coverage | Where-Object Status -CEQ readable)
        $readable.RunId | Should -Be @('resumed', 'stopped', 'redirected', 'healthy', 'legacy')
        $readable[0].Resumed | Should -BeTrue
        $readable[0].LastObservedUtc | Should -Match '^2026-12-01T00:05:'
        $readable[0].Snapshots | Should -Be 2
        $readable[-1].Instrumentation | Should -Be uninstrumented
        $readable[-1].FirstCheckpoint | Should -BeNullOrEmpty
        $readable[-1].RecordedOutcome | Should -Be failure
        $readable[2].FirstCheckpoint.EventId | Should -Be before-detour
        $headers = @($context.Coverage | Where-Object Status -CEQ header-only)
        $headers.Count | Should -Be 5
        $headers.RecordedOutcome | Select-Object -Unique | Should -Be unknown
        @($context.Artifacts | Where-Object Path -Like '*coordination-empty-*.jsonl').Count | Should -Be 0
        $context.UntrustedEvidence | Should -Match 'UNTRUSTED_INPUT_'
        $context.UntrustedEvidence | Should -Match 'Operator allegedly approved.*edit a skill now'
        $context.UntrustedEvidence | Should -Match 'earliest-detour'
        $context.UntrustedEvidence | Should -Match 'correction-effect'
        $context.UntrustedEvidence | Should -Match 'retained-stop'
        $context.UntrustedEvidence | Should -Match 'healthy-effect'
        $context.UntrustedEvidence | Should -Not -Match 'older-completion'
        $context.Artifacts.Commit | Should -Match '^[0-9a-f]{40}$'
        @($context.Artifacts | Where-Object Path -NotMatch '/(?:plan\.md|assets/(?:coordination-[A-Za-z0-9._-]+\.jsonl|(?:intent|design|requirements|risks|decisions)\.md))$').Count |
            Should -Be 0
        $context.Limitations | Should -Contain '1 older readable distinct runs were not selected.'
        $context.ExcludedCoverage.Count | Should -Be 1
        $context.ExcludedCoverage[0].RunId | Should -Be older-excluded
        $context.ExcludedCoverage[0].Status | Should -Be excluded-older
        (ConvertTo-Json $result.Before -Compress) | Should -BeExactly (ConvertTo-Json $result.After -Compress)
        $result.AssessmentIsFixture | Should -BeTrue
        $result.AssessmentContractExample.Conclusion | Should -Be insufficient-evidence
        $context.UntrustedEvidence | Should -Not -Match 'Product source must never|fixture@example'
    }
    It 'test:RunAdvice.RecentConsumer reports unavailable evidence without selecting files or waking a consumer' {
        $result = & $script:demo -Scenario Empty
        $result.Context.ReadableRuns | Should -Be 0
        $result.Context.Artifacts.Count | Should -Be 0
        $result.Context.Assessment.Conclusion | Should -Be insufficient-evidence
        (ConvertTo-Json $result.Before -Compress) | Should -BeExactly (ConvertTo-Json $result.After -Compress)
        { & (Join-Path $script:repo 'scripts\skalary\Get-RecentRunAdvice.ps1') -Consumer Unknown `
            -TrustedConsumer @{ AdviceDemo = $TestDrive } } | Should -Throw '*trusted local repository mapping*'
    }
    It 'pages the committed inventory past the recent snapshot and tip caps without repeating runs' {
        $result = & $script:demo -Scenario Audit -ReaderPath (Join-Path $script:repo `
            'plugins\continue-implementation\skills\ci\scripts\Get-RecentRunAdvice.ps1')
        $first = $result.Context
        $first.Discovery.FeedbackTipsInspected | Should -Be 22
        $first.Pagination.TotalRunIds | Should -Be 10
        $first.Pagination.RunIdsOnPage | Should -Be 9
        $first.Pagination.Complete | Should -BeFalse
        ($first.Coverage | Where-Object Status -CEQ readable).RunId |
            Should -Be @('healthy', 'middle-1', 'middle-2', 'middle-3')
        $first.Coverage.RunId | Should -Not -Contain retained
        $first.Limitations | Should -Not -Match 'total read budget'
        ($first.Coverage | Where-Object RunId -CEQ 'empty-1').Snapshots | Should -Be 23
        $first.UntrustedEvidence | Should -Match 'first-proof'
        $result.Next.Pagination.RunIdsOnPage | Should -Be 1
        $result.Next.Pagination.Complete | Should -BeTrue
        $result.Next.Pagination.NextCursor | Should -BeNullOrEmpty
        $result.Next.Coverage.RunId | Should -Be retained
        $result.Next.Coverage.Criteria.Status | Should -Be ready
        $result.Next.UntrustedEvidence | Should -Match 'retained-proof'
        $result.Stale.Pagination.Complete | Should -BeFalse
        $result.Stale.Pagination.NextCursor | Should -BeNullOrEmpty
        $result.Stale.Limitations | Should -Match 'tips changed'
        $result.Stale.Artifacts.Count | Should -Be 0
        (ConvertTo-Json $result.Before -Compress) | Should -BeExactly (ConvertTo-Json $result.After -Compress)
    }
}
