#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Selected issue admission and unattended handback' {
    BeforeAll {
        $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-UnattendedIssueDemo.ps1'
        $script:valid = $null
    }

    It 'test:Unattended.IssuePlanIdentity admits the confirmed Git plan and retains its exact binding across restart' {
        if ($null -eq $script:valid) { $script:valid = & $script:demo }
        $result = $script:valid
        $result.First.PlanId | Should -Be abc123
        $result.First.State.Admission.Status | Should -Be ready
        $result.First.ProcessId | Should -Not -Be $result.Resumed.ProcessId
        $result.First.Admission.PlanCommit | Should -Be $result.Resumed.Admission.PlanCommit
        $result.First.Admission.IssueUrl | Should -Be $result.Resumed.Admission.IssueUrl
        $result.First.RecordCount | Should -Be $result.Resumed.RecordCount
        $result.LaterIssueEdited | Should -BeTrue
        $result.Resumed.ChangedBindingsRefused | Should -Be 3
        $result.First.ForbiddenEffect | Should -BeFalse
        $result.Resumed.ForbiddenEffect | Should -BeFalse
        $result.Resumed.Handback.PublicationAuthorized | Should -BeFalse
    }

    It 'test:Unattended.DecisionHandback returns consequential choices, demonstrated evidence and scoped blockers without approving human work' {
        if ($null -eq $script:valid) { $script:valid = & $script:demo }
        $result = $script:valid
        $handback = $result.Resumed.Handback
        $handback.Admission.Agreement.Finish | Should -Be local-work
        $handback.Decisions.Count | Should -Be 2
        $handback.Decisions[0].UnattendedDecision.Assumption | Should -Not -BeNullOrEmpty
        $handback.Decisions[0].UnattendedDecision.Rationale | Should -Not -BeNullOrEmpty
        $handback.Decisions[0].UnattendedDecision.Consequence | Should -Not -BeNullOrEmpty
        $handback.Blockers.SliceId | Should -Be gate
        $handback.RemainingSlices | Should -Be @('gate', 'recovery')
        $handback.Demonstrated.Count | Should -Be 2
        $handback.Evidence.Value | Should -Contain 'test:Unattended.IssuePlanIdentity'
        @($handback.Evidence | Where-Object Kind -CIn @('pull-request', 'check')).Count | Should -Be 0
        $result.First.ReadyBefore | Should -Be @('independent')
        $result.First.Ready | Should -Be @()
        $result.Resumed.Ready | Should -Be @()
        $result.First.IndependentEffects | Should -Be 1
        $result.Resumed.IndependentEffects | Should -Be 1
        $handback.Accepted.SliceId | Should -Be independent
        $result.Resumed.HumanOpen | Should -BeTrue
        $handback.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
    }

    foreach ($scenario in @('WrongRepo', 'WrongIssue', 'WrongPlan', 'WrongCommit', 'Multiple', 'Stale', 'Missing',
        'WrongOrigin', 'Unconfirmed', 'Drift', 'Unrelated', 'Reconfirmed', 'BlockedPlan')) {
        It "refuses $scenario before creating a journal or dispatching work" -TestCases @{ Scenario = $scenario } {
            param($Scenario)
            $result = & $script:demo -Scenario $Scenario
            $result.First.Refused | Should -Not -BeNullOrEmpty
            $result.First.NoEffects | Should -BeTrue
            $result.First.JournalExists | Should -BeFalse
        }
    }
}
