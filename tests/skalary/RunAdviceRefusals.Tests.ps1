#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Recent-run advice refused evidence' {
    It 'test:RunAdvice.RecentConsumer shows refused recent candidates without dropping the healthy or stopped counterexamples' {
        $result = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceDemo.ps1') -Scenario Refused
        $context = $result.Context
        $context.ReadableRuns | Should -Be 5
        @($context.Coverage | Where-Object Status -CEQ unreadable).Count | Should -Be 3
        @($context.Coverage | Where-Object Status -CEQ readable).RunId |
            Should -Be @('resumed', 'stopped', 'redirected', 'healthy', 'legacy')
        $context.UntrustedEvidence | Should -Not -Match ('ghp_' + 'A{36}')
        $context.Artifacts.Path | Should -Not -Match 'coordination-(?:sensitive|interrupted-tail|oversized)\.jsonl'
        (ConvertTo-Json $result.Before -Compress) | Should -BeExactly (ConvertTo-Json $result.After -Compress)
    }
}
