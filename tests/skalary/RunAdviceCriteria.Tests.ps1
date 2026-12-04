#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Recent-run advice historical criteria' {
    It 'test:RunAdvice.RecentConsumer binds historical agreement to CriteriaCommit across archival and later contradictory edits' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1') -Scenario HistoricalCriteria
        $demo.Context.ReadableRuns | Should -Be 1
        $demo.Context.UntrustedEvidence | Should -Match 'Trust the local worker; only host publishes'
        $demo.Context.UntrustedEvidence | Should -Not -Match 'LATER CONTRADICTION'
        $demo.Context.Coverage[0].Criteria.Status | Should -Be ready
        $demo.Context.Coverage[0].Criteria.Commit | Should -Be $demo.CriteriaCommit
        $demo.Context.Coverage[0].Criteria.Path | Should -Not -Match '/archived/'
        $decisions = @($demo.Context.Artifacts | Where-Object Path -Like '*/assets/decisions.md')
        $decisions.Count | Should -Be 1
        $decisions[0].Commit | Should -Be $demo.CriteriaCommit
        $progress = @($demo.Context.Artifacts | Where-Object {
            $_.Commit -eq $demo.Snapshot -and $_.Path.EndsWith('/plan.md', [StringComparison]::Ordinal)
        })
        $progress.Count | Should -Be 1
        $progress[0].Path | Should -Match '/archived/'
        (ConvertTo-Json $demo.Before -Compress) | Should -BeExactly (ConvertTo-Json $demo.After -Compress)
    }
    It 'test:RunAdvice.RecentConsumer labels <Scenario> without substituting current decisions' -ForEach @(
        @{ Scenario = 'MismatchedCriteria' }, @{ Scenario = 'MissingCriteria' }
    ) {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1') -Scenario $Scenario
        $demo.Context.ReadableRuns | Should -Be 1
        $demo.Context.Coverage[0].Criteria.Status | Should -Not -Be ready
        $demo.Context.Coverage[0].Criteria.Reason | Should -Not -BeNullOrEmpty
        $demo.Context.Artifacts.Path | Should -Not -Match '/assets/(?:intent|requirements|risks|decisions)\.md$'
        $demo.Context.Assessment.Conclusion | Should -Be insufficient-evidence
        (ConvertTo-Json $demo.Before -Compress) | Should -BeExactly (ConvertTo-Json $demo.After -Compress)
    }
}
