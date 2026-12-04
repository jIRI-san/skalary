#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Selected issue protected boundaries and historical handback' {
    BeforeAll { $script:demo = Join-Path $PSScriptRoot 'fixtures\Invoke-UnattendedBoundaryDemo.ps1' }

    It 'test:Unattended.ExactStart refuses unrelated product history after the pinned plan before effects' {
        $result = & $script:demo -Scenario Start
        $result.Refusals.Count | Should -Be 1
        $result.Refusals[0] | Should -Match 'clean exact plan permalink commit'
        $result.NoEffects | Should -BeTrue
        $result.JournalExists | Should -BeFalse
    }

    It 'test:Unattended.ProtectedAgreement binds finish and both boundaries, not only DEC-2' {
        $result = & $script:demo -Scenario Agreement
        $result.Refusals.Count | Should -Be 3
        foreach ($refusal in $result.Refusals) { $refusal | Should -Match 'differ from the protected planning agreement' }
        $result.NoEffects | Should -BeTrue
        $result.JournalExists | Should -BeFalse
    }

    It 'test:Unattended.AdviceCompatibility reads the actual issue journal decision as historical evidence, not consent' {
        $result = & $script:demo -Scenario Advice
        $result.Context.ReadableRuns | Should -Be 1
        $result.Context.Coverage[0].Criteria.Status | Should -Be ready
        $result.Context.Authority | Should -Be historical-context-only
        $result.Context.ReadOnly | Should -BeTrue
        $result.Context.DeliveryChanged | Should -BeFalse
        $result.Context.UntrustedEvidence | Should -Match 'UNTRUSTED_INPUT_'
        $result.Context.UntrustedEvidence | Should -Match 'bounded-choice'
        $result.Context.UntrustedEvidence | Should -Match 'The protected finish is local work'
        $result.NoEffects | Should -BeTrue
    }

    It 'test:Unattended.ArchivedHandback returns accepted real work after ordinary archive in fresh context without reopening execution' {
        $result = & $script:demo -Scenario Archive
        $result.ArchiveStatus | Should -Be archived
        foreach ($handback in @($result.Handback, $result.FreshContext)) {
            $handback.Accepted.Count | Should -Be 1
            $handback.Accepted[0].ResultCommit | Should -Be $result.ResultCommit
            $handback.RemainingSlices.Count | Should -Be 0
            $handback.Decisions[0].UnattendedDecision.Choice | Should -Be 'Use the local independent action'
            $handback.Evidence.Value | Should -Contain $result.ResultCommit
            $handback.Admission.PlanPath | Should -Not -Match '/archived/'
            $result.OriginalLink | Should -Be ("https://github.com/fixture/consumer/blob/" +
                $handback.Admission.PlanCommit + '/' + $handback.Admission.PlanPath)
            $handback.PublicationAuthorized | Should -BeFalse
            $handback.RequiresCurrentEvidenceAndScopeReview | Should -BeTrue
        }
        $result.ExecutionRefusals.Count | Should -Be 2
        foreach ($refusal in $result.ExecutionRefusals) { $refusal | Should -Match 'archived issue plan cannot start another run' }
        $result.NoEffects | Should -BeTrue
    }

    It 'test:Unattended.ArchiveRequiresAcceptance refuses a completed archived checklist without actual accepted source' {
        $result = & $script:demo -Scenario UnacceptedArchive
        $result.Refused | Should -Match 'Completed plan step has no accepted journal reference'
        $result.NoEffects | Should -BeTrue
    }
}
