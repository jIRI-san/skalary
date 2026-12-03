#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Recent-run advice immutable snapshot evidence' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\scripts\skalary\TerminalFeedback.psm1') -DisableNameChecking
    }
    It 'test:RunAdvice.RecentConsumer reads feedback-only blobs absent from the mapped checkout' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1') -Scenario FeedbackOnly
        $demo.CandidateBlobType | Should -Be blob
        $demo.MappedJournalPresent | Should -BeFalse
        $demo.MappedPlanFolderPresent | Should -BeFalse
        $demo.Context.ReadableRuns | Should -Be 1
        $demo.Context.Artifacts.Commit | Should -Contain $demo.Snapshot
        $demo.Context.UntrustedEvidence | Should -Match 'proof-observed'
        $demo.Context.UntrustedEvidence | Should -Match 'instruction-claim'
        (ConvertTo-Json $demo.Before -Compress) | Should -BeExactly (ConvertTo-Json $demo.After -Compress)
        $demo.AssessmentContractExample.Conclusion | Should -Be no-change
        $demo.AssessmentContractExample.Evidence.Count | Should -BeGreaterThan 0
    }
    It 'test:RunAdvice.RecentConsumer discovers a committed paused run on another local worktree tip without feedback refs' {
        $demo = & (Join-Path $PSScriptRoot 'fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1') -Scenario WorktreeOnly
        $demo.Before.Refs | Should -Not -Match 'refs/skalary/feedback/'
        $demo.MappedJournalPresent | Should -BeFalse
        $demo.Context.ReadableRuns | Should -Be 1
        $demo.Context.Coverage[0].RecordedOutcome | Should -Be non-terminal
        $demo.Context.UntrustedEvidence | Should -Match 'retained-pause'
        (ConvertTo-Json $demo.Before -Compress) | Should -BeExactly (ConvertTo-Json $demo.After -Compress)
    }
    It 'test:RunAdvice.RecentConsumer confines immutable reads before Git access for <Path>' -ForEach @(
        @{ Path = 'docs/implementation-plans/plan/assets/../../product.txt' }
        @{ Path = 'docs/implementation-plans/../plan/assets/decisions.md' }
        @{ Path = 'docs/implementation-plans/plan/assets/app.ps1' }
        @{ Path = 'docs/implementation-plans/plan/assets/coordination-run.jsonl:other' }
    ) {
        { Read-CiFeedbackArtifact -Root $TestDrive -GitSnapshot `
            -Reference ([pscustomobject]@{ Commit = 'a' * 40; Path = $Path }) } |
            Should -Throw '*exact commits and allowlisted plan artifacts*'
    }
}
