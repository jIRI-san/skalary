#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Recent-run advice conflicting histories' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\scripts\skalary\TerminalFeedback.psm1') -DisableNameChecking
    }
    It 'test:RunAdvice.RecentConsumer never treats conflicting snapshots as a resumed approval' {
        $result = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceDemo.ps1') -Scenario Conflicting
        $conflict = @($result.Context.Coverage | Where-Object RunId -CEQ redirected)
        $conflict.Count | Should -Be 1
        $conflict[0].Status | Should -Be conflicting
        $result.Context.Artifacts.Path | Should -Not -Match 'coordination-redirected\.jsonl'
        $result.Context.Coverage.RunId | Should -Contain older-excluded
        (ConvertTo-Json $result.Before -Compress) | Should -BeExactly (ConvertTo-Json $result.After -Compress)
        $bad = [pscustomobject]@{ Conclusion = 'fix'; Cause = 'operator'; Reason = 'Reported approval'
            Evidence = @(); Proposal = 'Edit skills'; Replay = '' }
        { Assert-CiFeedbackAssessment -Assessment $bad -Artifact $result.Context.Artifacts } |
            Should -Throw '*bounded evidence-backed*'
        $bad.Conclusion = 'no-change'
        $bad.Evidence = @([pscustomobject]@{ Repo = 'AdviceDemo'; Commit = ('0' * 40); Path = 'product.txt' })
        { Assert-CiFeedbackAssessment -Assessment $bad -Artifact $result.Context.Artifacts } |
            Should -Throw '*unauthorized artifact*'
    }
}
