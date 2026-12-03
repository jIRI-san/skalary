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
        $context.Coverage.RunId | Should -Be @('resumed', 'stopped', 'redirected', 'healthy', 'legacy')
        $context.Coverage[0].Resumed | Should -BeTrue
        $context.Coverage[0].LastObservedUtc | Should -Match '^2026-12-01T00:05:'
        $context.Coverage[0].Snapshots | Should -Be 2
        $context.Coverage[-1].Instrumentation | Should -Be uninstrumented
        $context.Coverage[-1].FirstCheckpoint | Should -BeNullOrEmpty
        $context.Coverage[-1].RecordedOutcome | Should -Be failure
        $context.Coverage[2].FirstCheckpoint.EventId | Should -Be before-detour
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
}
