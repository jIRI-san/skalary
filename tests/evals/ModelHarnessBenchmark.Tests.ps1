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

Describe 'Model and harness benchmark frozen fixture (offline)' {
    BeforeAll {
        $fixtureRoot = Join-Path $PSScriptRoot 'fixtures/model-harness-benchmark'
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
        $node = (Get-Command node -CommandType Application -ErrorAction Stop).Source

        function Invoke-FixtureNodeTest {
            param([string[]]$Path)
            $arguments = @('--test', '--test-reporter=tap') + @($Path | ForEach-Object {
                    Join-Path $fixtureRoot $_
                })
            $output = & $node @arguments 2>&1
            $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
            ($output -join "`n") | Should -Match '# fail 0'
        }
    }

    It 'test:ModelHarnessBenchmark.Fixture proves reference success and seeded bad behavior rejection' {
        Invoke-FixtureNodeTest @('agent-input/visible.test.mjs', 'evaluator/fixture.test.mjs')

        # Compare every frozen score anchor with the confirmed design, not a second handwritten rubric.
        $planFolders = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'docs/implementation-plans') `
                -Directory -Recurse -Filter '244119-2026-12-10-f98613-model-harness-benchmark')
        $planFolders.Count | Should -Be 1 -Because 'the frozen design must resolve before or after archival'
        $design = Get-Content -LiteralPath (Join-Path $planFolders[0].FullName 'assets/design.md') -Raw
        $rubric = Get-Content -LiteralPath (Join-Path $fixtureRoot 'evaluator/rubric.json') -Raw | ConvertFrom-Json
        $rows = @($design -split '\r?\n' | Where-Object {
                $_ -match '^\| (Plan coverage|Plan workability|Plan verification|Plan simplicity|Implementation simplicity|Valid-plan adherence/defect handling) \|'
            })
        $rows.Count | Should -Be 6
        $rubric.dimensions.Count | Should -Be $rows.Count
        for ($index = 0; $index -lt $rows.Count; $index++) {
            $cells = @($rows[$index].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
            $dimension = $rubric.dimensions[$index]
            $dimension.name | Should -BeExactly $cells[0]
            @($dimension.anchors.PSObject.Properties.Name) -join ',' | Should -BeExactly '0,1,2'
            foreach ($score in 0..2) {
                $dimension.anchors."$score" | Should -BeExactly $cells[$score + 1]
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ScriptedOperator proves fixed answers and unknown-question stops' {
        Invoke-FixtureNodeTest @('evaluator/scripted-operator.test.mjs')
    }
}
