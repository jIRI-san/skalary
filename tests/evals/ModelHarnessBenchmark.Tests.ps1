#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Model and harness benchmark request construction (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        Import-Module (Join-Path $repoRoot 'scripts\skalary\CiCoordination.psm1') -Force
    }

    It 'test:ModelHarnessBenchmark.ModelRouting captures both arms across main, worker and nested internal reviews without changing role settings' {
        $requests = @(
            @{ Class = 'main'; Fields = [ordered]@{
                    model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'
                    context_tier = 'default'; mode = 'interactive'; prompt = 'frozen main prompt'
                } }
            @{ Class = 'worker'; Fields = [ordered]@{
                    model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'
                    context_tier = 'default'; agent = 'autopilot:autopilot'; mode = 'interactive'
                    prompt = 'scoped worker prompt with native source admission'
                } }
            @{ Class = 'internal-review'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'high'; context_tier = 'default'
                    agent_type = 'design-review:dr'; prompt = 'planning review'
                } }
            @{ Class = 'autopilot-internal-review'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'high'
                    agent_type = 'code-review:cr'; prompt = 'terminal review'
                } }
            @{ Class = 'routine-delegate'; Fields = [ordered]@{
                    model = 'gpt-6.1-sol'; reasoning_effort = 'medium'; context_tier = 'long_context'
                    prompt = 'bounded delegated work'
                } }
        )
        foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
            $context = [pscustomobject]@{ BenchmarkModel = $model; NativeRevision = 'a' * 40 }
            foreach ($case in $requests) {
                $before = ConvertTo-Json $case.Fields -Compress
                $captured = Get-CiModelRequest -Request $case.Fields -RunContext $context -ExpectedBenchmarkModel $model
                $captured.model | Should -BeExactly $model -Because $case.Class
                $captured.Contains('auto_tier') | Should -BeFalse -Because $case.Class
                foreach ($key in @($case.Fields.Keys | Where-Object { $_ -cnotin @('model', 'auto_tier') })) {
                    $captured[$key] | Should -BeExactly $case.Fields[$key] -Because "$($case.Class) $key"
                }
                (ConvertTo-Json $case.Fields -Compress) | Should -BeExactly $before
                # The child receives the same bounded context, not a policy inferred from its task.
                $context = $context | ConvertTo-Json | ConvertFrom-Json
                $context.NativeRevision | Should -BeExactly ('a' * 40)
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ModelRouting retains ordinary Fusion/direct requests and excludes the separate fixed grader' {
        foreach ($request in @(
                [ordered]@{ model = 'auto'; auto_tier = 'hydrafusion'; reasoning_effort = 'high'; context_tier = 'default' }
                [ordered]@{ model = 'gpt-6.1-sol'; reasoning_effort = 'medium' }
            )) {
            $before = ConvertTo-Json $request -Compress
            $ordinary = Get-CiModelRequest -Request $request -RunContext $null -ExpectedBenchmarkModel ''
            (ConvertTo-Json $ordinary -Compress) | Should -BeExactly $before
            foreach ($model in @('gpt-6.1-sol', 'gpt-6.2-sol')) {
                $grader = Get-CiModelRequest -Request $request -RunContext @{ BenchmarkModel = $model } `
                    -ExpectedBenchmarkModel $model -Grader
                (ConvertTo-Json $grader -Compress) | Should -BeExactly $before
            }
        }
    }

    It 'test:ModelHarnessBenchmark.ModelRouting refuses invalid, lost, unexpected and contradictory context before returning a request' {
        foreach ($value in @('', $null, 'auto', 'gpt-6.2-sol ', 'GPT-6.2-SOL', 'unknown', @('gpt-6.2-sol'))) {
            { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext @{ BenchmarkModel = $value } `
                    -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*BenchmarkModel must be exactly*'
        }
        foreach ($context in @($null, @{}, @{ BenchmarkModel = 'gpt-6.1-sol' })) {
            { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext $context `
                    -ExpectedBenchmarkModel 'gpt-6.2-sol' } | Should -Throw '*context is missing or contradicts*'
        }
        { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext @{ BenchmarkModel = 'gpt-6.2-sol' } `
                -ExpectedBenchmarkModel '' } | Should -Throw '*context is missing or contradicts*'
        { Get-CiModelRequest -Request @{ model = 'auto' } -RunContext 'lost-context' `
                -ExpectedBenchmarkModel '' } | Should -Throw '*context must be an object or dictionary*'
    }
}

Describe 'Model and harness benchmark admission (offline)' {
    BeforeAll {
        $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
        $inputRoot = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\agent-input'
        $answerCard = Get-Content -LiteralPath (Join-Path $inputRoot 'answer-card.json') -Raw
        $feature = Get-Content -LiteralPath (Join-Path $inputRoot 'FEATURE.md') -Raw
        # Test-only examples of the admission rules, not a live admission or approval surface.
        function Get-SyntheticAdmissionBlocker {
            param([hashtable]$Evidence)

            $required = @{
                Models = 'ExplicitAllMeasuredRoles'
                Skills = 'SameBenchmarkEnabledRevision'
                ProjectLoading = 'QualifiedParentChildAndHelpers'
                Approvals = 'RealOperator'
                Writes = 'DisposableNoRealCredentials'
                Monitoring = 'ManualBestEffort'
            }
            if (-not $Evidence.ContainsKey('InitialPrompt') -or
                $Evidence.InitialPrompt -isnot [string] -or
                -not $Evidence.InitialPrompt.Contains($feature) -or
                -not $Evidence.InitialPrompt.Contains($answerCard)) {
                'InitialPrompt: missing complete frozen brief/card'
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
                [bool]$OperatorAuthorized,
                [bool]$Monitoring,
                [AllowNull()][object]$VisibleCredits
            )

            if ($Started -ge 3) { return 'trial limit' }
            if (-not $OperatorAuthorized) { return 'real approval required' }
            if (-not $Monitoring) { return 'manual monitoring required' }
            if ($null -ne $VisibleCredits -and $VisibleCredits -ge 10000) {
                return 'no next start; operator stops active work'
            }
        }
    }

    It 'test:ModelHarnessBenchmark.Admission rejects substitutes and leaves incomplete evidence blocked' {
        $guide = Get-Content (Join-Path $repoRoot 'docs\operator-guide\model-harness-benchmark.md') -Raw
        $promptExample = @'
```powershell
$inputRoot = 'tests\evals\fixtures\model-harness-benchmark\agent-input'
$initialPrompt = (Get-Content -LiteralPath "$inputRoot\FEATURE.md" -Raw) +
    "`n`nComplete frozen scenario answer card:`n" +
    (Get-Content -LiteralPath "$inputRoot\answer-card.json" -Raw)
```
'@
        ($guide -replace '\r\n', "`n").Contains(($promptExample -replace '\r\n', "`n")) | Should -BeTrue
        $initialPrompt = $feature, "`nComplete frozen scenario answer card:", $answerCard -join "`n"
        $evidence = @{
            Models = 'ExplicitAllMeasuredRoles'
            Skills = 'SameBenchmarkEnabledRevision'
            ProjectLoading = 'QualifiedParentChildAndHelpers'
            Approvals = 'RealOperator'
            Writes = 'DisposableNoRealCredentials'
            Monitoring = 'ManualBestEffort'
            InitialPrompt = $initialPrompt
            Usage = 'Unknown'
            Ceiling = 'NotEnforced'
        }
        @(Get-SyntheticAdmissionBlocker $evidence) | Should -BeNullOrEmpty

        foreach ($case in @(
                @{ Key = 'Models'; Value = 'MainOnly' }
                @{ Key = 'Models'; Value = 'FusionProxy' }
                @{ Key = 'Models'; Value = 'OfflineRequestsOnly' }
                @{ Key = 'Skills'; Value = 'PerArmInstructionEdits' }
                @{ Key = 'ProjectLoading'; Value = 'SnapshotOnly' }
                @{ Key = 'ProjectLoading'; Value = 'ProjectedBytesOnly' }
                @{ Key = 'ProjectLoading'; Value = 'ParentOnly' }
                @{ Key = 'Approvals'; Value = 'AnswersRealAppGate' }
                @{ Key = 'Writes'; Value = 'WorktreeOnly' }
                @{ Key = 'Monitoring'; Value = 'ProgressEstimate' }
            )) {
            $inputEvidence = $evidence.Clone()
            $inputEvidence[$case.Key] = $case.Value
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): rejected"
            $inputEvidence[$case.Key] = 'Unknown'
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
            $inputEvidence.Remove($case.Key)
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be "$($case.Key): incomplete"
        }
        foreach ($arm in @('sol-6.1', 'sol-6.2', 'authorized-regression-adaptation')) {
            $inputEvidence = $evidence.Clone()
            $inputEvidence.InitialPrompt = "$arm`n$initialPrompt"
            @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -BeNullOrEmpty
            foreach ($prompt in @($feature, ($feature + $answerCard.Substring(0, $answerCard.Length - 10)), 'Read answer-card.json later')) {
                $inputEvidence.InitialPrompt = $prompt
                @(Get-SyntheticAdmissionBlocker $inputEvidence) | Should -Be 'InitialPrompt: missing complete frozen brief/card'
            }
        }
    }

    It 'test:ModelHarnessBenchmark.Budget preserves real authority, monitoring and the visible-target stop without requiring attribution' {
        $started = @('completed', 'failed', 'interrupted')
        Get-SyntheticBudgetBlocker $started.Count $true $true 9000 | Should -Be 'trial limit'
        Get-SyntheticBudgetBlocker 2 $false $true 9000 | Should -Be 'real approval required'
        Get-SyntheticBudgetBlocker 2 $true $false 9000 | Should -Be 'manual monitoring required'
        foreach ($visible in @($null, 9999)) {
            Get-SyntheticBudgetBlocker 2 $true $true $visible | Should -BeNullOrEmpty
        }
        foreach ($visible in @(10000, 10050)) {
            Get-SyntheticBudgetBlocker 2 $true $true $visible | Should -Be 'no next start; operator stops active work'
        }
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

    Describe 'Model and harness benchmark comparison owner (offline)' {
            BeforeAll {
                $repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
                $compare = Join-Path $repoRoot 'scripts\skalary\Compare-ModelHarnessBenchmark.ps1'
                $recordings = Join-Path $PSScriptRoot 'fixtures\model-harness-benchmark\evaluator\synthetic'

                function New-Campaign {
                    $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
                    Copy-Item -LiteralPath $recordings -Destination $folder -Recurse
                    return $folder
                }
                function Edit-Record {
                    param([string]$Folder, [string]$Name, [scriptblock]$Change)
                    $path = Join-Path $Folder $Name
                    $record = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
                    & $Change $record
                    $record | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $path
                }
                function Compare-Campaign {
                    param([string]$Folder)
                    & $compare -TrialPath (Join-Path $Folder 'control.json'),(Join-Path $Folder 'current.json') `
                        -OutputPath (Join-Path $Folder 'report.md') | Out-Null
                    Get-Content -LiteralPath (Join-Path $Folder 'report.md') -Raw
                }
                function Read-Diagnostic {
                    param([string]$Folder)
                    Get-Content -LiteralPath (Join-Path $Folder 'report.md') -Raw
                }
            }

            It 'test:ModelHarnessBenchmark.Comparability separates skill, model and harness changes and refuses drift' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match 'SYNTHETIC DEMO ONLY'
                $report | Should -Match 'Changed axes: skill; declared: skill'
                $report | Should -Match 'Observed routing: unknown'
                $report | Should -Match 'Requested model policy:.*hydrafusion'
                $report | Should -Match 'Delegation: one child and direct review'

                foreach ($field in @('taskRevision', 'rubricRevision', 'instructionsRevision')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        $r[$field] = if ($field -eq 'taskRevision') { '1' * 40 } else { 'different' }
                    }
                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    Read-Diagnostic $folder | Should -Match 'incompatible'
                }
                foreach ($axis in @('model', 'harness')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        if ($axis -eq 'model') { $r.modelPolicy.model = 'candidate-model' }
                        else { $r.harness.appBuild = 'another-build' }
                    }
                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    Read-Diagnostic $folder | Should -Match 'unlabelled setup change'
                    Edit-Record $folder 'current.json' { param($r) $r.comparison = 'confounded' }
                    & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\confounded.md"
                    Get-Content "$folder\confounded.md" -Raw | Should -Match 'CONFOUNDED: descriptive differences only'

                    $folder = New-Campaign
                    Edit-Record $folder 'current.json' { param($r)
                        $r.skills = @{ revision = 'none'; pluginRevision = 'none'; sourceRevision = 'none' }
                        $r.comparison = $axis
                        if ($axis -eq 'model') { $r.modelPolicy.model = 'candidate-model' }
                        else { $r.harness.runtimeVersion = 'another-runtime' }
                    }
                    Compare-Campaign $folder | Should -Match "Changed axes: $axis; declared: $axis"
                }
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.origin = 'live' }
                { Compare-Campaign $folder } | Should -Throw '*synthetic/live*'
                $folder = New-Campaign
                foreach ($file in @('campaign.json', 'control.json', 'current.json')) {
                    Edit-Record $folder $file { param($r) $r.origin = 'live' }
                }
                $report = Compare-Campaign $folder
                $report | Should -Match 'comparison - LIVE'
                $report | Should -Match 'Next paid action: BLOCKED'
                $report | Should -Not -Match 'SYNTHETIC DEMO ONLY'

                $folder = New-Campaign
                foreach ($file in @('control.json', 'current.json')) {
                    Edit-Record $folder $file { param($r) $r.rubricRevision = '2' }
                }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'incompatible frozen rubric revision'

                $folder = New-Campaign
                Copy-Item "$folder\current.json" "$folder\adapted.json"
                Copy-Item "$folder\current-grades.json" "$folder\adapted-grades.json"
                Copy-Item "$folder\current-outcomes.json" "$folder\adapted-outcomes.json"
                Edit-Record $folder 'adapted.json' { param($r)
                    $r.id = 'adapted'; $r.arm = 'adapted-skills'; $r.skills.revision = 'candidate-demo-1'
                    $r.gradesPath = 'adapted-grades.json'; $r.outcomesPath = 'adapted-outcomes.json'
                }
                foreach ($file in @('adapted-grades.json', 'adapted-outcomes.json')) {
                    Edit-Record $folder $file { param($r) $r.trialId = 'adapted' }
                }
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.accountUsageObservations[1].credits = 6500
                    $r.startedTrials += @{ id = 'adapted'; status = 'completed' }
                    $r.usage += @{ id = 'adapted-root'; trialId = 'adapted'; kind = 'root'
                        afterTrial = 3; credits = 100; settled = $true; evidence = @('evidence.md#L9') }
                }
                & $compare -TrialPath "$folder\adapted.json","$folder\current.json","$folder\control.json" -OutputPath "$folder\report.md"
                $report = Read-Diagnostic $folder
                ([regex]::Matches($report, 'Sample observation:')).Count | Should -Be 3
                $report | Should -Match 'Started trials: 3/3; unused slots: 0'
                $report | Should -Match '\| adapted \| 100 \| 20 \| 390 \|'

                $unadaptedSkills = (Get-Content "$folder\current.json" -Raw | ConvertFrom-Json -AsHashtable).skills
                Edit-Record $folder 'control.json' { param($r) $r.skills = $unadaptedSkills }
                Edit-Record $folder 'current.json' { param($r)
                    $r.modelPolicy.model = 'candidate-model'; $r.comparison = 'model'
                }
                Edit-Record $folder 'adapted.json' { param($r) $r.modelPolicy.model = 'candidate-model' }
                Edit-Record $folder 'adapted-grades.json' { param($r) $r.items[4].value = 2 }
                & $compare -TrialPath "$folder\adapted.json","$folder\control.json","$folder\current.json" -OutputPath "$folder\transitions.md"
                $report = Get-Content "$folder\transitions.md" -Raw
                ([regex]::Matches($report, 'Sample observation:')).Count | Should -Be 3
                $report | Should -Match 'Changed axes: model; declared: model'
                $report | Should -Match 'Changed axes: skill; declared: skill'
                $report | Should -Match 'Changed axes: skill, model; derived: confounded \(verified adjacent transitions\)'
                $report | Should -Match '\| adapted \| 100 \| 20 \| 390 \|'
                $adaptation = [regex]::Match($report, '(?s)### current -&gt; adapted\s+(.*?)(?=### )').Groups[1].Value
                $adaptation | Should -Match 'observed sample improvement'
                $adaptation | Should -Not -Match 'CONFOUNDED'

                Edit-Record $folder 'adapted.json' { param($r) $r.comparison = 'model' }
                { & $compare -TrialPath "$folder\control.json","$folder\current.json","$folder\adapted.json" -OutputPath "$folder\invalid-transition.md" } |
                    Should -Throw '*invalid/incomplete/incompatible*'
                $invalid = Get-Content "$folder\invalid-transition.md" -Raw
                $invalid | Should -Match 'incompatible/unlabelled setup change'
                $invalid | Should -Match 'derived comparison requires verified adjacent transitions'
                Edit-Record $folder 'adapted.json' { param($r) $r.comparison = 'skill' }
                Edit-Record $folder 'current.json' { param($r) $r.taskRevision = '1' * 40 }
                { & $compare -TrialPath "$folder\control.json","$folder\current.json","$folder\adapted.json" -OutputPath "$folder\intermediate-drift.md" } |
                    Should -Throw '*invalid/incomplete/incompatible*'
                Get-Content "$folder\intermediate-drift.md" -Raw |
                    Should -Match 'derived comparison requires verified adjacent transitions'
            }

            It 'test:ModelHarnessBenchmark.QualityReport preserves dimension regressions, outcomes, missing evidence and single-sample limits' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match '\| Implementation simplicity \| 2 \| 1 \| -1 \|'
                $report | Should -Match '\| invalid-records \| failed \| passed \|'
                $report | Should -Match 'mixed: improvement and regression signals'
                $report | Should -Match 'Overall: \*\*inconclusive\*\*'
                $report | Should -Match 'current-plan.md#L3'
                $report | Should -Match 'Defect handling: corrected'
                $report | Should -Match '\[visible-and-withheld\]'

                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[4].value = 2 }
                Compare-Campaign $folder | Should -Match 'observed sample improvement'
                foreach ($failure in @('outcome', 'scope', 'interrupted')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'current-grades.json' { param($r) $r.items[4].value = 2 }
                    switch ($failure) {
                        outcome { Edit-Record $folder 'current-outcomes.json' { param($r) $r.items[0].value = 'failed' } }
                        scope { Edit-Record $folder 'current.json' { param($r) $r.scopeViolation = $true } }
                        interrupted { Edit-Record $folder 'campaign.json' { param($r) $r.startedTrials[1].status = 'interrupted' } }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match 'mixed: improvement and regression signals'
                    $report | Should -Not -Match 'observed sample improvement'
                }
                $folder = New-Campaign
                $currentGrades = Get-Content "$folder\current-grades.json" -Raw | ConvertFrom-Json -AsHashtable
                Edit-Record $folder 'control-grades.json' { param($r) $r.items = $currentGrades.items }
                Edit-Record $folder 'control-outcomes.json' { param($r) $r.items[6].value = 'passed' }
                Edit-Record $folder 'current.json' { param($r) $r.defectHandling = 'not-exercised' }
                $report = Compare-Campaign $folder
                $report | Should -Match 'sample tie'
                $report | Should -Match 'Defect handling: not-exercised'

                foreach ($file in @('current-grades.json', 'current-outcomes.json')) {
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r) $r.items = @() }
                    { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                    $report = Read-Diagnostic $folder
                    $report | Should -Match 'unavailable'
                    $report | Should -Match 'Sample observation: \*\*incomplete'
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r)
                        $duplicate = $r.items[0].Clone()
                        $duplicate.value = if ($file -eq 'current-grades.json') { 0 } else { 'failed' }
                        $r.items += $duplicate
                    }
                    { Compare-Campaign $folder } | Should -Throw '*duplicate result*'
                    $folder = New-Campaign
                    Edit-Record $folder $file { param($r) $r.trialId = 'control' }
                    { Compare-Campaign $folder } | Should -Throw '*another trial*'
                }
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.planPath = $null }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'planPath unavailable'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].evidence = @() }
                { Compare-Campaign $folder } | Should -Throw '*citations*'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].value = '2' }
                { Compare-Campaign $folder } | Should -Throw '*integer 0-2*'
            }

            It 'test:ModelHarnessBenchmark.Budget reports unknown spend without losing quality and still rejects conflicting usage or fourth starts' {
                $folder = New-Campaign
                $report = Compare-Campaign $folder
                $report | Should -Match 'Identical duplicate call records ignored: 1'
                $report | Should -Match '\| control \| 110 \| 15 \| 125 \|'
                $report | Should -Match '\| current \| 160 \| 20 \| 290 \|'
                $report | Should -Not -Match 'Remaining of 10000|9710|9875'
                $report | Should -Match 'Account-usage observations \(unattributed to this campaign\)'
                $report | Should -Match '\| 2 \| 10050 \| evidence.md#L9 \|'
                $report | Should -Match 'Account checkpoint 2: visible usage reached.*no next start.*operator must stop active work'
                $report | Should -Match 'not a hard cap or guaranteed maximum'
                $report | Should -Match 'Delayed or unattributed charges may exceed it. Earlier stopping is allowed'
                foreach ($kind in @('root', 'child', 'review', 'grader', 'adaptation')) { $report | Should -Match "\| $kind \|" }
                foreach ($case in @('missing', 'empty', 'pending', 'unknown', 'campaign-incomplete', 'trial-incomplete')) {
                    $folder = New-Campaign
                    if ($case -eq 'trial-incomplete') {
                        Edit-Record $folder 'current.json' { param($r) $r.usageComplete = $false }
                    }
                    else {
                        Edit-Record $folder 'campaign.json' { param($r)
                            switch ($case) {
                                missing { $r.usage = @($r.usage | Where-Object trialId -CNE 'current') }
                                empty { $r.usage = @() }
                                pending { $r.usage[0].settled = $false }
                                unknown { $r.usage[0].credits = $null }
                                campaign-incomplete { $r.usageComplete = $false }
                            }
                        }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match 'exact trial/campaign totals unknown \(unavailable\)'
                    $report | Should -Match '\| current \| unknown \| unknown \| unknown \|'
                    $report | Should -Match 'mixed: improvement and regression signals'
                    $report | Should -Match '\| invalid-records \| failed \| passed \|'
                    $report | Should -Match '\| 2 \| 10050 \| evidence.md#L9 \|'
                    $report | Should -Not -Match '\| current \| 160 \| 20 \| 290 \|'
                    $report | Should -Not -Match 'Remaining of 10000|9710|9875'
                    if ($case -eq 'empty') {
                        Edit-Record $folder 'current-grades.json' { param($r) $r.items = @() }
                        { & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\bad-quality.md" } |
                            Should -Throw '*invalid/incomplete/incompatible*'
                    }
                }
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[-1].credits = 999 }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                Read-Diagnostic $folder | Should -Match 'Conflicting duplicate usage call'
                foreach ($credits in @(9810, 10000)) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r)
                        $r.usage[0].credits = $credits
                        if ($credits -eq 10000) { $r.accountUsageObservations[0].credits = 10000 }
                    }
                    $report = Compare-Campaign $folder
                    $report | Should -Match "\| current \| 160 \| 20 \| $($credits + 190) \|"
                    $report | Should -Match 'observed attributed usage reached.*no next start.*operator must stop active work'
                    if ($credits -eq 10000) {
                        $report | Should -Match '(?m)^\| control \| 10010 \| 15 \| 10025 \|\r?\n\| current \| 160 \| 20 \| 10190 \|\r?\n\r?\n- control: observed attributed usage reached.*no next start.*operator must stop active work'
                        $report | Should -Match '(?m)^\| 1 \| 10000 \| evidence\.md#L9 \|\r?\n\| 2 \| 10050 \| evidence\.md#L9 \|\r?\n\r?\n- Account checkpoint 1: visible usage reached.*no next start.*operator must stop active work'
                    }
                }
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.Remove('accountUsageObservations'); $r.usage = @(); $r.usageComplete = $false
                }
                $report = Compare-Campaign $folder
                $report | Should -Match 'Account usage: unknown; no observations supplied'
                $report | Should -Match 'mixed: improvement and regression signals'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r)
                    $r.startedTrials[0].status = 'failed'
                    $r.startedTrials[1].status = 'interrupted'
                    $r.startedTrials += @{ id = 'third'; status = 'failed' }, @{ id = 'fourth'; status = 'interrupted' }
                }
                { Compare-Campaign $folder } | Should -Throw '*invalid/incomplete/incompatible*'
                $report = Read-Diagnostic $folder
                $report | Should -Match 'fourth-trial admission is refused'
                $report | Should -Match 'Started trials: 4/3; unused slots: 0'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[0].trialId = 'foreign' }
                { Compare-Campaign $folder } | Should -Throw '*unknown trial attribution*'
                $folder = New-Campaign
                Edit-Record $folder 'campaign.json' { param($r) $r.usage[0].credits = -1 }
                { Compare-Campaign $folder } | Should -Throw '*nonnegative*'
            }

            It 'test:ModelHarnessBenchmark.Budget validates separate account observations without turning them into campaign spend' {
                foreach ($observations in @(@(), @(
                            @{ afterTrial = 2; credits = 10000; evidence = @('evidence.md#L9') }
                            @{ afterTrial = 1; credits = 9999; evidence = @('evidence.md#L9') }
                            @{ afterTrial = 2; credits = 10000; evidence = @('evidence.md#L9') }
                        ))) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r) $r.accountUsageObservations = $observations }
                    $report = Compare-Campaign $folder
                    $report | Should -Match '\| current \| 160 \| 20 \| 290 \|'
                    $report | Should -Not -Match 'Remaining of 10000'
                    if ($observations.Count) {
                        ([regex]::Matches($report, '\| 2 \| 10000 \|')).Count | Should -Be 1
                        $report | Should -Match 'Account checkpoint 2: visible usage reached'
                    }
                    else { $report | Should -Match 'Account usage: unknown' }
                }
                foreach ($case in @('not-array', 'missing-field', 'invalid-ordinal', 'fractional-ordinal',
                        'negative', 'string-credits', 'null-credits', 'nonfinite', 'conflict', 'decrease', 'bad-citation')) {
                    $folder = New-Campaign
                    Edit-Record $folder 'campaign.json' { param($r)
                        switch ($case) {
                            not-array { $r.accountUsageObservations = @{} }
                            missing-field { $r.accountUsageObservations[0].Remove('credits') }
                            invalid-ordinal { $r.accountUsageObservations[0].afterTrial = 3 }
                            fractional-ordinal { $r.accountUsageObservations[0].afterTrial = 0.5 }
                            negative { $r.accountUsageObservations[0].credits = -1 }
                            string-credits { $r.accountUsageObservations[0].credits = '6000' }
                            null-credits { $r.accountUsageObservations[0].credits = $null }
                            nonfinite { $r.accountUsageObservations[0].credits = [double]::PositiveInfinity }
                            conflict { $r.accountUsageObservations += @{ afterTrial = 1; credits = 6001; evidence = @('evidence.md#L9') } }
                            decrease { $r.accountUsageObservations[1].credits = 5999 }
                            bad-citation { $r.accountUsageObservations[0].evidence = @('evidence.md#L99999') }
                        }
                    }
                    { Compare-Campaign $folder } | Should -Throw
                }
            }

            It 'test:ModelHarnessBenchmark.OfflineBoundary reads data only and refuses escaping, linked, secret or malformed evidence' {
                $folder = New-Campaign
                $name = Split-Path $folder -Leaf
                $processDirectory = [Environment]::CurrentDirectory
                Push-Location -LiteralPath (Split-Path $folder -Parent)
                try {
                    [Environment]::CurrentDirectory | Should -BeExactly $processDirectory
                    (Get-Location).ProviderPath | Should -Not -Be $processDirectory
                    & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\relative-report.md"
                    Get-Content "$folder\relative-report.md" -Raw | Should -Match 'SYNTHETIC DEMO ONLY'
                    { & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\relative-report.md" } |
                        Should -Throw '*must be new*'
                    { & $compare -TrialPath "$name\control.json","$name\current.json" -OutputPath "$name\..\escape.md" } |
                        Should -Throw '*stay inside*'
                    Test-Path -LiteralPath 'escape.md' | Should -BeFalse
                    [Environment]::CurrentDirectory | Should -BeExactly $processDirectory
                }
                finally { Pop-Location }

                $folder = New-Campaign
                $before = @(Get-ChildItem $folder -File | Get-FileHash | ForEach-Object Hash)
                Compare-Campaign $folder | Should -Match 'Next paid action: BLOCKED'
                $after = @(Get-ChildItem $folder -File | Where-Object Name -NE 'report.md' | Get-FileHash | ForEach-Object Hash)
                $after -join ',' | Should -BeExactly ($before -join ',')
                { Compare-Campaign $folder } | Should -Throw '*must be new*'
                { & $compare -TrialPath "$folder\control.json","$folder\current.json" -OutputPath "$folder\..\escape.md" } |
                    Should -Throw '*stay inside*'
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.planPath = '..\outside.md' }
                { Compare-Campaign $folder } | Should -Throw '*stay inside*'
                $folder = New-Campaign
                Edit-Record $folder 'current-grades.json' { param($r) $r.items[0].evidence = @('evidence.md#L99999') }
                { Compare-Campaign $folder } | Should -Throw '*outside the retained file*'
                $folder = New-Campaign
                Set-Content "$folder\current.json" '{ invalid'
                { Compare-Campaign $folder } | Should -Throw '*Malformed benchmark JSON*'
                $folder = New-Campaign
                Edit-Record $folder 'current.json' { param($r) $r.gradesPath = 'missing.json' }
                { Compare-Campaign $folder } | Should -Throw '*does not exist*'
                $folder = New-Campaign
                Add-Content "$folder\evidence.md" ('-----BEGIN ' + 'PRIVATE KEY-----' + "`nlocal-test-material")
                { Compare-Campaign $folder } | Should -Throw '*high-confidence secret*'
                $folder = New-Campaign
                $target = Join-Path $TestDrive 'link-target'
                New-Item -ItemType Directory $target | Out-Null
                Copy-Item "$folder\evidence.md" "$target\evidence.md"
                $linkType = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
                New-Item -ItemType $linkType -Path "$folder\linked" -Target $target | Out-Null
                Edit-Record $folder 'current.json' { param($r) $r.setupEvidence = @('linked/evidence.md#L1') }
                { Compare-Campaign $folder } | Should -Throw '*link or reparse point*'

                $tokens = $null; $parseErrors = $null
                $ast = [Management.Automation.Language.Parser]::ParseFile($compare, [ref]$tokens, [ref]$parseErrors)
                $parseErrors | Should -BeNullOrEmpty
                $commands = @($ast.FindAll({ param($node)
                            $node -is [Management.Automation.Language.CommandAst]
                        }, $true))
                @($commands | Where-Object { $_.InvocationOperator -eq 'Ampersand' }).Count | Should -Be 0
                @($commands | Where-Object { $_.GetCommandName() -match '^(node|git|gh|waza|vally|copilot|npm|Invoke-Expression|Invoke-WebRequest|Invoke-RestMethod|Start-Process)$' }).Count |
                    Should -Be 0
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
