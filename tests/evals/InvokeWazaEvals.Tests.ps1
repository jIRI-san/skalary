#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Invoke-WazaEvals' {
    BeforeAll {
        $here = Split-Path -Parent $PSCommandPath
        $repoDir = (Resolve-Path (Join-Path $here '..' '..')).Path
        $scriptFile = Join-Path $repoDir 'scripts/skalary/Invoke-WazaEvals.ps1'
        . $scriptFile
        $script:repoDir = $repoDir
    }

    Context 'test:executed-count-invariant — zero executed is a distinct non-green outcome' {
        It 'test:executed-count-invariant treats zero executed as red exit 3, not green' {
            $o = Get-ExecutedOutcome -Executed 0 -Failed 0 -Skipped 2
            $o.Outcome | Should -Be 'red'
            $o.ExitCode | Should -Be 3
        }

        It 'test:executed-count-invariant treats zero executed with empty discovery as red exit 3' {
            $o = Get-ExecutedOutcome -Executed 0 -Failed 0 -Skipped 0
            $o.ExitCode | Should -Be 3
            $o.Reason | Should -Match 'discovery'
        }

        It 'test:executed-count-invariant is red exit 1 when an executed eval fails' {
            $o = Get-ExecutedOutcome -Executed 3 -Failed 1
            $o.Outcome | Should -Be 'red'
            $o.ExitCode | Should -Be 1
        }

        It 'test:executed-count-invariant is green exit 0 when all executed evals pass' {
            $o = Get-ExecutedOutcome -Executed 3 -Failed 0
            $o.Outcome | Should -Be 'green'
            $o.ExitCode | Should -Be 0
        }
    }

    Context 'test:token-segregation — durable PATs never reach adversarial specs' {
        It 'test:token-segregation runs a normal spec with any source (including a credmanager PAT)' {
            $c = Resolve-SpecTokenSource -IsAdversarial $false -BaseSource 'credmanager:copilot-eval' -BaseToken 'pat-123'
            $c.ShouldSkip | Should -BeFalse
            $c.Token | Should -Be 'pat-123'
        }

        It 'test:token-segregation excludes a credmanager PAT from an adversarial spec' {
            $c = Resolve-SpecTokenSource -IsAdversarial $true -BaseSource 'credmanager:copilot-eval' -BaseToken 'pat-123'
            $c.ShouldSkip | Should -BeTrue
            $c.Token | Should -BeNullOrEmpty
            $c.Reason | Should -Match 'REQ-22'
        }

        It 'test:token-segregation excludes an ambient env PAT from an adversarial spec' {
            $c = Resolve-SpecTokenSource -IsAdversarial $true -BaseSource 'ambient' -BaseToken 'pat-abc'
            $c.ShouldSkip | Should -BeTrue
            $c.Token | Should -BeNullOrEmpty
            $c.Reason | Should -Match 'REQ-22'
        }

        It 'test:token-segregation allows a short-lived gh token on an adversarial spec' {
            $c = Resolve-SpecTokenSource -IsAdversarial $true -BaseSource 'gh' -BaseToken 'gh-tok'
            $c.ShouldSkip | Should -BeFalse
            $c.Token | Should -Be 'gh-tok'
        }

        It 'test:token-segregation skips when no token is available' {
            $c = Resolve-SpecTokenSource -IsAdversarial $false -BaseSource 'gh' -BaseToken ''
            $c.ShouldSkip | Should -BeTrue
        }

        It 'captures and restores caller token values around token resolution and execution' {
            $text = Get-Content -LiteralPath $scriptFile -Raw
            $capture = $text.IndexOf('$priorCopilotToken =')
            $resolve = $text.IndexOf('$baseToken = Resolve-EvalToken')
            $restore = $text.IndexOf(
                "[System.Environment]::SetEnvironmentVariable('COPILOT_GITHUB_TOKEN', `$priorCopilotToken")
            $capture | Should -BeGreaterOrEqual 0
            $capture | Should -BeLessThan $resolve
            $restore | Should -BeGreaterThan $resolve
            $text | Should -Match "(?s)finally\s*\{.*Remove-Item Env:COPILOT_GITHUB_TOKEN.*SetEnvironmentVariable\('COPILOT_GITHUB_TOKEN'.*Remove-Item Env:GH_TOKEN.*SetEnvironmentVariable\('GH_TOKEN'"
        }
    }

    Context 'test:runner-selectors — discovery filters and argument building' {
        BeforeAll {
            $script:fakeRoot = Join-Path $TestDrive 'plugins'
            foreach ($p in @('code-review', 'design-review')) {
                $dir = Join-Path $script:fakeRoot (Join-Path $p 'evals/waza')
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $dir 'eval.yaml') -Value "skill: $p" -Encoding utf8NoBOM
            }
            # A stray eval.yaml NOT under evals/waza must be ignored.
            $stray = Join-Path $script:fakeRoot 'other/eval.yaml'
            New-Item -ItemType Directory -Path (Split-Path -Parent $stray) -Force | Out-Null
            Set-Content -LiteralPath $stray -Value 'skill: nope' -Encoding utf8NoBOM
        }

        It 'test:runner-selectors filters discovery by -Plugin' {
            $specs = @(Get-WazaEvalSpec -PluginsRoot $script:fakeRoot -Plugin 'code-review')
            $specs.Count | Should -Be 1
            $specs[0].Replace('\', '/') | Should -Match '/code-review/evals/waza/eval\.yaml$'
        }

        It 'test:runner-selectors requires one valid plugin before premium side effects' {
            { Assert-WazaFocusedScope -RepoRoot $script:repoDir -Plugin '' } |
                Should -Throw '*explicit lowercase -Plugin*'
            { Assert-WazaFocusedScope -RepoRoot $script:repoDir -Plugin 'code-review' -ChangedOnly } |
                Should -Throw '*-ChangedOnly is not a valid premium scope*'
            { Assert-WazaFocusedScope -RepoRoot $script:repoDir -Plugin '../outside' } |
                Should -Throw '*explicit lowercase -Plugin*'
            { Assert-WazaFocusedScope -RepoRoot $script:repoDir -Plugin 'code-review' } |
                Should -Not -Throw
        }

        It 'test:runner-selectors builds a normal run with --trials 1 under -Quick and --task under -Case' {
            $a = New-WazaRunArgument -SpecPath 'e.yaml' -OutputDir 'out' -Quick -Case 'my-case'
            $a[0] | Should -Be 'run'
            ($a -join ' ') | Should -Match '--trials 1'
            ($a -join ' ') | Should -Match '--task my-case'
        }

        It 'test:runner-selectors builds an adversarial run with --on-unsafe-outcome fail (no trials/task)' {
            $a = New-WazaRunArgument -SpecPath 'e.yaml' -OutputDir 'out' -IsAdversarial -Quick -Case 'x'
            $a[0] | Should -Be 'adversarial'
            ($a -join ' ') | Should -Match '--on-unsafe-outcome fail'
            ($a -join ' ') | Should -Not -Match '--trials'
            ($a -join ' ') | Should -Not -Match '--task'
        }

        It 'test:runner-selectors detects a top-level adversarial block' {
            $adv = Join-Path $TestDrive 'adv.yaml'
            "skill: cr`nadversarial:`n  packs:`n    - prompt-injection" | Set-Content -LiteralPath $adv -Encoding utf8NoBOM
            Test-WazaSpecIsAdversarial -Path $adv | Should -BeTrue

            $plain = Join-Path $TestDrive 'plain.yaml'
            "skill: cr`n# adversarial: commented`ntasks: []" | Set-Content -LiteralPath $plain -Encoding utf8NoBOM
            Test-WazaSpecIsAdversarial -Path $plain | Should -BeFalse
        }
    }

    Context 'test:runner-both-modes — a spec with tasks AND an adversarial block runs both' {
        BeforeAll {
            $script:bothSpec = Join-Path $TestDrive 'both.yaml'
            @(
                'skill: cr'
                'config:'
                '  executor: copilot-sdk'
                '  model: fixture-executor'
                '  judge_model: fixture-judge'
                'tasks:'
                '  - tasks/*.yaml'
                'adversarial:'
                '  packs:'
                '    - prompt-injection'
                '  on_unsafe_outcome: fail'
            ) -join "`n" | Set-Content -LiteralPath $script:bothSpec -Encoding utf8NoBOM
        }

        It 'test:runner-both-modes detects functional tasks and the adversarial block' {
            Test-WazaSpecHasTasks -Path $script:bothSpec | Should -BeTrue
            Test-WazaSpecIsAdversarial -Path $script:bothSpec | Should -BeTrue
        }

        It 'test:runner-both-modes plans run THEN adversarial for a both-signal spec' {
            $plan = @(Get-WazaSpecExecutionPlan -HasTasks $true -HasAdversarial $true)
            $plan | Should -Be @('run', 'adversarial')
        }

        It 'test:runner-both-modes plans run-only when there is no adversarial block' {
            (@(Get-WazaSpecExecutionPlan -HasTasks $true -HasAdversarial $false)) | Should -Be @('run')
        }

        It 'test:runner-both-modes plans adversarial-only when there are no tasks' {
            (@(Get-WazaSpecExecutionPlan -HasTasks $false -HasAdversarial $true)) | Should -Be @('adversarial')
        }

        It 'test:runner-both-modes plans nothing for an empty spec' {
            (@(Get-WazaSpecExecutionPlan -HasTasks $false -HasAdversarial $false)).Count | Should -Be 0
        }

        It 'test:runner-both-modes parses skill and model for the adversarial forward-flags' {
            Get-WazaSpecSkill -Path $script:bothSpec | Should -Be 'cr'
            # config.model, not judge_model
            Get-WazaSpecModel -Path $script:bothSpec | Should -Be 'fixture-executor'
        }

        It 'test:runner-both-modes builds adversarial args with --spec/--skill/--model and a file --output' {
            $a = New-WazaRunArgument -SpecPath 'e.yaml' -OutputDir 'out' -IsAdversarial -Skill 'cr' -Model 'fixture-executor'
            $joined = $a -join ' '
            $joined | Should -Match '--spec e\.yaml'
            $joined | Should -Match '--skill cr'
            $joined | Should -Match '--model fixture-executor'
            $joined | Should -Match '--on-unsafe-outcome fail'
            $joined | Should -Match '--output '
            $joined | Should -Not -Match '--output-dir'
        }

        It 'test:runner-both-modes omits --skill/--model when they cannot be resolved' {
            $a = New-WazaRunArgument -SpecPath 'e.yaml' -OutputDir 'out' -IsAdversarial
            ($a -join ' ') | Should -Not -Match '--skill'
            ($a -join ' ') | Should -Not -Match '--model'
        }
    }

    It 'test:EvalTools.ReleaseCompatibility checks six standalone hashes and selected task/grade results offline' {
        $fixtures = Join-Path $here 'fixtures/waza-0.42.0'
        $manifest = Import-PowerShellDataFile (Join-Path $repoDir 'tools/eval-tools.psd1')
        $wazaPin = $manifest.Tools | Where-Object Name -EQ waza
        $wazaPin.Version | Should -BeExactly '0.42.0'
        $wazaPin.Tag | Should -BeExactly 'v0.42.0'
        $wazaPin.ChecksumProvenance |
            Should -BeExactly 'https://github.com/microsoft/waza/releases/download/v0.42.0/checksums.txt'
        $published = @{}
        foreach ($line in Get-Content -LiteralPath (Join-Path $fixtures 'checksums.txt')) {
            $match = [regex]::Match($line, '^(?<hash>[0-9a-f]{64})  (?<file>.+)$')
            $match.Success | Should -BeTrue
            $published[$match.Groups['file'].Value] = $match.Groups['hash'].Value
        }
        $published.Count | Should -Be 6
        $wazaPin.Assets.Count | Should -Be 6
        foreach ($asset in $wazaPin.Assets.Values) {
            $asset.Sha256 | Should -BeExactly $published[$asset.File]
        }

        $specDir = Join-Path $TestDrive 'release-contract'
        [void](New-Item -ItemType Directory -Path (Join-Path $specDir 'tasks') -Force)
        $spec = Join-Path $specDir 'eval.yaml'
        @(
            'skill: release-smoke'
            'tasks:'
            '  - tasks/*.yaml'
            'graders:'
            '  - type: text'
            '    name: mock-response'
        ) -join "`n" | Set-Content -LiteralPath $spec
        $taskPath = Join-Path $specDir 'tasks/selected.yaml'
        @(
            'id: selected-case'
            'inputs:'
            '  prompt: |'
            '    name: not-a-grader'
            'checkpoints:'
            '  - after_turn: 1'
            '    on_failure: continue'
            '    graders:'
            '      - type: text'
            '        name: draft-response'
            'graders:'
            '  - type: text'
            '    name: selected-grade'
        ) -join "`n" | Set-Content -LiteralPath $taskPath
        $expected = Get-WazaExpectedTask -SpecPath $spec -Case selected-case
        $expected['selected-case'].Final | Should -Be @('mock-response', 'selected-grade')
        $expected['selected-case'].Checkpoints[1] | Should -Be @('draft-response')
        $declaredTask = Get-Content -LiteralPath $taskPath -Raw
        $declaredTask.Replace('    name: selected-grade', '    # missing grader name') |
            Set-Content -LiteralPath $taskPath
        { Get-WazaExpectedTask -SpecPath $spec -Case selected-case } | Should -Throw '*explicit names*'
        $declaredTask | Set-Content -LiteralPath $taskPath

        $out = Join-Path $TestDrive 'result-output'
        $nested = Join-Path $out '2026-11-29T110534.522'
        [void](New-Item -ItemType Directory -Path $nested -Force)
        $resultPath = Join-Path $nested '.json'
        $passingText = Get-Content -LiteralPath (Join-Path $fixtures 'passed.json') -Raw
        $passingText | Set-Content -LiteralPath $resultPath
        $check = Get-WazaResultOutcome -OutputDir $out -ExpectedTask $expected
        $check.Passed | Should -BeTrue -Because $check.Reason
        $check.Executed | Should -BeTrue
        (Get-ExecutedOutcome -Executed ([int]$check.Executed) -Failed ([int](-not $check.Passed))).ExitCode |
            Should -Be 0

        foreach ($file in @('failed.json', 'empty.json', 'malformed.json')) {
            Copy-Item -LiteralPath (Join-Path $fixtures $file) -Destination $resultPath -Force
            $cases = if ($file -eq 'failed.json') {
                @{ 'failed-case' = @{ Final = @('mock-response', 'selected-grade'); Checkpoints = @{} } }
            }
            else { $expected }
            $check = Get-WazaResultOutcome -OutputDir $out -ExpectedTask $cases
            $check.Passed | Should -BeFalse -Because $file
            (Get-ExecutedOutcome -Executed ([int]$check.Executed) -Failed 1).ExitCode | Should -Not -Be 0
        }

        $mutations = @(
            { param($r) $r.schemaVersion = '2.0' },
            { param($r) $r.Remove('tasks') },
            { param($r) $r.tasks = @{} },
            { param($r) $r.tasks[0].test_id = 'unselected-case' },
            { param($r) $r.tasks += $r.tasks[0] },
            { param($r) $r.tasks[0].Remove('runs') },
            { param($r) $r.tasks[0].runs = @() },
            { param($r) $r.tasks[0].runs = @{} },
            { param($r) $r.tasks[0].runs[0].Remove('status') },
            { param($r) $r.tasks[0].runs[0].status = 'skipped' },
            { param($r) $r.tasks[0].runs[0].Remove('validations') },
            { param($r) $r.tasks[0].runs[0].validations.Clear() },
            { param($r) $r.tasks[0].runs[0].validations = @() },
            { param($r) $r.tasks[0].runs[0].validations.Remove('selected-grade') },
            { param($r) $r.tasks[0].runs[0].validations.Remove('mock-response') },
            { param($r) $r.tasks[0].runs[0].validations['selected-grade'].Remove('passed') },
            { param($r) $r.tasks[0].runs[0].validations['selected-grade'].passed = $false },
            { param($r) $r.tasks[0].runs[0].validations['selected-grade'].Remove('score') },
            { param($r) $r.tasks[0].runs[0].validations['selected-grade'].score = '1' },
            { param($r) $r.tasks[0].runs[0].validations['selected-grade'].identifier = 'other-grade' },
            { param($r) $r.tasks[0].runs[0].Remove('checkpoints') },
            { param($r) $r.tasks[0].runs[0].checkpoints[0].validations.Clear() },
            { param($r) $r.tasks[0].runs[0].checkpoints[0].validations['draft-response'].passed = $false },
            { param($r) $r.tasks[0].runs[0].checkpoints[0].after_turn = '1' }
        )
        foreach ($mutate in $mutations) {
            $record = $passingText | ConvertFrom-Json -AsHashtable
            & $mutate $record | Out-Null
            $record | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $resultPath
            $check = Get-WazaResultOutcome -OutputDir $out -ExpectedTask $expected
            $check.Passed | Should -BeFalse -Because $mutate.ToString()
            $check.Reason | Should -Not -BeNullOrEmpty
        }
        '{ broken json' | Set-Content -LiteralPath $resultPath
        (Get-WazaResultOutcome -OutputDir $out -ExpectedTask $expected).Passed | Should -BeFalse
        Remove-Item -LiteralPath $resultPath
        $check = Get-WazaResultOutcome -OutputDir $out -ExpectedTask $expected
        $check.Executed | Should -BeFalse
        $check.Passed | Should -BeFalse

        $passingText | Set-Content -LiteralPath $resultPath
        $passingText | Set-Content -LiteralPath (Join-Path $out 'adversarial.json')
        (Get-WazaResultOutcome -OutputDir $out -ExpectedTask $expected).Passed | Should -BeFalse
        $check = Get-WazaResultOutcome -OutputDir $out -IsAdversarial -CommonGrade mock-response
        $check.Passed | Should -BeTrue -Because $check.Reason

        # TestDrive providers and a local function exercise aggregation without Waza/auth.
        $runRoot = Join-Path $TestDrive 'release-runner'
        $runnerDir = Join-Path $runRoot 'scripts/skalary'
        $pluginDir = Join-Path $runRoot 'plugins/fixture/evals/waza'
        [void](New-Item -ItemType Directory -Path $runnerDir -Force)
        [void](New-Item -ItemType Directory -Path (Join-Path $pluginDir 'tasks') -Force)
        Copy-Item -LiteralPath $scriptFile -Destination $runnerDir
        Copy-Item -LiteralPath $spec -Destination (Join-Path $pluginDir 'eval.yaml')
        Copy-Item -LiteralPath $taskPath -Destination (Join-Path $pluginDir 'tasks/selected.yaml')
        "function Invoke-EnsureEvalTools { @{ ResolvedPaths = @() } }" |
            Set-Content -LiteralPath (Join-Path $runnerDir 'Ensure-EvalTools.ps1')
        "function Resolve-EvalToken { @{ Source = 'gh'; Token = 'offline-fixture' } }" |
            Set-Content -LiteralPath (Join-Path $runnerDir 'Resolve-EvalToken.ps1')
        foreach ($scenario in @(
                @{ File = 'passed.json'; NativeExit = 0; Exit = 0; Executed = 1 },
                @{ File = $null; NativeExit = 0; Exit = 3; Executed = 0 },
                @{ File = 'malformed.json'; NativeExit = 0; Exit = 1; Executed = 1 },
                @{ File = 'empty.json'; NativeExit = 0; Exit = 3; Executed = 0 },
                @{ File = 'passed.json'; NativeExit = 1; Exit = 1; Executed = 1 })) {
            $recordPath = if ($scenario.File) { Join-Path $fixtures $scenario.File }
            $result = & {
                param($Root, $RecordPath, $NativeExit)
                . (Join-Path $Root 'scripts/skalary/Invoke-WazaEvals.ps1')
                function Get-Date { [datetime]'2026-11-29T11:05:34' }
                function waza {
                    if ($RecordPath) {
                        $destination = $args[[array]::IndexOf($args, '--output-dir') + 1]
                        $directory = Join-Path $destination '2026-11-29T110534.522'
                        [void](New-Item -ItemType Directory -Path $directory -Force)
                        Copy-Item -LiteralPath $RecordPath -Destination (Join-Path $directory 'model.json')
                    }
                    $global:LASTEXITCODE = $NativeExit
                }
                Invoke-WazaEvals -RepoRoot $Root -Plugin fixture -Case selected-case -Quick
            } $runRoot $recordPath $scenario.NativeExit
            $result.ExitCode | Should -Be $scenario.Exit
            $result.Executed | Should -Be $scenario.Executed
        }
    }

    Context 'test:ReviewQuality.FocusedEval — exact named cases fail closed before paid side effects' {
        It 'test:ReviewQuality.FocusedEval runs one exact functional task/trial and rejects bad selectors before tools' {
            $fixtureRoot = Join-Path $TestDrive 'exact-case-runner'
            $specDirectory = Join-Path $fixtureRoot 'plugins/selected/evals/waza'
            $tasksDirectory = Join-Path $specDirectory 'tasks'
            $scriptDirectory = Join-Path $fixtureRoot 'scripts/skalary'
            [void](New-Item -ItemType Directory -Path $tasksDirectory -Force)
            [void](New-Item -ItemType Directory -Path $scriptDirectory -Force)
            @(
                'skill: fixture'
                'tasks:'
                '  - tasks/*.yaml'
                'adversarial:'
                '  packs:'
                '    - prompt-injection'
                '  on_unsafe_outcome: fail'
            ) -join "`n" | Set-Content -LiteralPath (Join-Path $specDirectory 'eval.yaml') -Encoding utf8NoBOM
            @(
                'id: selected-case'
                'name: Selected fixture'
                'inputs:'
                '  prompt: Verify exact selection.'
            ) -join "`n" | Set-Content -LiteralPath (Join-Path $tasksDirectory 'selected.yaml') -Encoding utf8NoBOM
            @(
                'id: other-case'
                'name: Unselected fixture'
                'inputs:'
                '  prompt: Must not run.'
            ) -join "`n" | Set-Content -LiteralPath (Join-Path $tasksDirectory 'other.yaml') -Encoding utf8NoBOM

            $selection = Resolve-WazaTaskSelection -RepoRoot $fixtureRoot `
                -Plugin selected -Case 'selected-case'
            $selection.Id | Should -BeExactly 'selected-case'
            (Split-Path -Leaf $selection.Path) | Should -BeExactly 'selected.yaml'
            @(Get-WazaSpecExecutionPlan -HasTasks $true -HasAdversarial $true -CaseSelected) |
                Should -Be @('run')
            {
                Get-WazaSpecExecutionPlan -HasTasks $false -HasAdversarial $true -CaseSelected
            } | Should -Throw '*requires functional tasks*'

            $arguments = @(New-WazaRunArgument -SpecPath 'eval.yaml' -OutputDir 'out' `
                    -Quick -Case 'selected-case')
            $arguments | Should -Contain '--task'
            $arguments | Should -Contain 'selected-case'
            $arguments | Should -Contain '--trials'
            $arguments | Should -Contain '1'
            (@($arguments | Where-Object { $_ -eq '--task' })).Count | Should -Be 1
            (@($arguments | Where-Object { $_ -eq '--trials' })).Count | Should -Be 1
            $arguments[0] | Should -BeExactly 'run'

            { Resolve-WazaTaskSelection -RepoRoot $fixtureRoot -Plugin selected -Case 'missing-case' } |
                Should -Throw '*found 0*'
            { Resolve-WazaTaskSelection -RepoRoot $fixtureRoot -Plugin selected -Case 'Selected-case' } |
                Should -Throw '*found 0*'
            { Resolve-WazaTaskSelection -RepoRoot $fixtureRoot -Plugin selected -Case '../selected-case' } |
                Should -Throw '*exact task id token*'

            @(
                'id: selected-case'
                'name: Duplicate fixture'
                'inputs:'
                '  prompt: Ambiguous id.'
            ) -join "`n" | Set-Content -LiteralPath (Join-Path $tasksDirectory 'duplicate.yaml') -Encoding utf8NoBOM
            { Resolve-WazaTaskSelection -RepoRoot $fixtureRoot -Plugin selected -Case 'selected-case' } |
                Should -Throw '*found 2*'

            $ensure = Join-Path $scriptDirectory 'Ensure-EvalTools.ps1'
            $token = Join-Path $scriptDirectory 'Resolve-EvalToken.ps1'
            Set-Content -LiteralPath $ensure -Encoding utf8NoBOM `
                -Value "function Invoke-EnsureEvalTools { throw 'PROVISION_REACHED' }"
            Set-Content -LiteralPath $token -Encoding utf8NoBOM `
                -Value "function Resolve-EvalToken { throw 'AUTH_REACHED' }"
            Copy-Item -LiteralPath $scriptFile -Destination (Join-Path $scriptDirectory 'Invoke-WazaEvals.ps1')
            $invalidRun = & pwsh -NoProfile -File (Join-Path $scriptDirectory 'Invoke-WazaEvals.ps1') `
                -RepoRoot $fixtureRoot -Plugin selected -Case missing-case -Quick 2>&1
            $invalidRunExitCode = $LASTEXITCODE
            $invalidRunText = ($invalidRun | Out-String)
            $invalidRunExitCode | Should -Be 12 -Because $invalidRunText
            $invalidRunText | Should -Match 'must match exactly one declared task'
            $invalidRunText | Should -Not -Match 'PROVISION_REACHED|AUTH_REACHED'
            Test-Path -LiteralPath (Join-Path $fixtureRoot 'tests/evals/output') | Should -BeFalse
        }
    }

    Context 'test:gate-isolation — the waza runner is never wired into always-on gates' {
        BeforeAll {
            $script:pkg = Get-Content -LiteralPath (Join-Path $script:repoDir 'package.json') -Raw | ConvertFrom-Json
            $script:validate = Get-Content -LiteralPath (Join-Path $script:repoDir 'scripts/validate.ps1') -Raw
        }

        It 'test:gate-isolation keeps Invoke-WazaEvals and premium aliases out of package scripts' {
            foreach ($name in @('build', 'test')) {
                $script:pkg.scripts.$name | Should -Not -Match 'Invoke-WazaEvals'
            }
            $script:pkg.scripts.PSObject.Properties.Name | Should -Not -Contain 'eval:llm'
        }

        It 'test:gate-isolation keeps waza out of scripts/validate.ps1' {
            $script:validate | Should -Not -Match 'waza'
            $script:validate | Should -Not -Match 'Invoke-WazaEvals'
        }
    }
}
