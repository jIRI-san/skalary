#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Model and harness benchmark admission (offline)' {
    BeforeAll {
        # Test-only examples of the admission rules, not a live admission or approval surface.
        function Get-SyntheticAdmissionBlocker {
            param([hashtable]$Evidence)

            $required = @{
                Skills = 'ArmScoped'
                Interaction = 'FixtureOnly'
                Writes = 'DisposableNoRealCredentials'
                Usage = 'ExactSettledTrialAndCampaign'
                Ceiling = 'EnforcedForAllCharges'
            }
            foreach ($key in $required.Keys) {
                if (-not $Evidence.ContainsKey($key) -or $Evidence[$key] -ceq 'Unknown') {
                    "${key}: incomplete"
                }
                elseif ($Evidence[$key] -cne $required[$key]) {
                    "${key}: rejected"
                }
            }
        }

        function Get-SyntheticBudgetBlocker {
            param(
                [int]$Started,
                [string]$Enforcement,
                [AllowNull()][object]$SettledCredits,
                [AllowNull()][object]$MaximumNextCharge
            )

            if ($Started -ge 3) { return 'trial limit' }
            if ($Enforcement -cne 'HardAllCharges') { return 'unenforced' }
            if ($null -eq $SettledCredits -or $null -eq $MaximumNextCharge) { return 'incomplete usage' }
            if (($SettledCredits + $MaximumNextCharge) -gt 10000) { return 'credit limit' }
        }
    }

    It 'test:ModelHarnessBenchmark.Admission rejects substitutes and leaves incomplete evidence blocked' {
        $evidence = @{
            Skills = 'ArmScoped'
            Interaction = 'FixtureOnly'
            Writes = 'DisposableNoRealCredentials'
            Usage = 'ExactSettledTrialAndCampaign'
            Ceiling = 'EnforcedForAllCharges'
        }
        @(Get-SyntheticAdmissionBlocker $evidence) | Should -BeNullOrEmpty

        foreach ($case in @(
                @{ Key = 'Skills'; Value = 'PromptOnly' }
                @{ Key = 'Interaction'; Value = 'AnswersRealAppGate' }
                @{ Key = 'Writes'; Value = 'WorktreeOnly' }
                @{ Key = 'Usage'; Value = 'DailyAggregate' }
                @{ Key = 'Ceiling'; Value = 'PostPaidSoft' }
            )) {
            $inputEvidence = $evidence.Clone()
            $inputEvidence[$case.Key] = $case.Value
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): rejected"
            $inputEvidence[$case.Key] = 'Unknown'
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
            $inputEvidence.Remove($case.Key)
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
        }
    }

    It 'test:ModelHarnessBenchmark.Budget refuses a fourth start, soft limits, and unsettled or over-budget charges' {
        # Failed and interrupted starts consume slots; settled spend includes non-trial work.
        $started = @('completed', 'failed', 'interrupted')
        Get-SyntheticBudgetBlocker $started.Count HardAllCharges 9000 1 | Should -Be 'trial limit'
        Get-SyntheticBudgetBlocker 2 PostPaidSoft 9000 1 | Should -Be 'unenforced'
        Get-SyntheticBudgetBlocker 2 HardAllCharges $null 1 | Should -Be 'incomplete usage'
        Get-SyntheticBudgetBlocker 2 HardAllCharges 9000 $null | Should -Be 'incomplete usage'
        $settled = 9000 + 500 # Trial charges plus grading and adaptation charges.
        Get-SyntheticBudgetBlocker 2 HardAllCharges $settled 501 | Should -Be 'credit limit'
        Get-SyntheticBudgetBlocker 2 HardAllCharges $settled 500 | Should -BeNullOrEmpty
    }
}
