#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Planning and execution workflow' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path

        function Invoke-PlanWorkflowGit {
            param(
                [Parameter(Mandatory)][string]$Root,
                [Parameter(Mandatory)][string[]]$Argument
            )

            $output = & git -C $Root @Argument 2>&1
            if ($LASTEXITCODE -ne 0) {
                throw "fixture git $($Argument -join ' ') failed: $($output -join "`n")"
            }
            return @($output | ForEach-Object { [string]$_ })
        }
    }

    It 'test:PlanWorkflow.Estimates gives a small uncertain integration distinct planning estimates' {
        $skill = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md') -Raw
        $template = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\plan-template.md') -Raw
        $skill | Should -Match '(?s)inventory plan-level estimates.*?Preserve each existing estimate; add only a missing'
        $template | Should -Match '(?s)existing plan-level estimates in this RFC; preserve them and add only missing'
        $skill | Should -Match 'Existing step sizes and\s+decision-option estimates retain their meanings; model reasoning effort remains separate'
        $template | Should -Match 'existing step sizes and decision-option estimates retain their meanings'

        $draft = [regex]::Match($skill, '(?s)```markdown\r?\n(?<draft>## Planning estimates.*?)```').Groups['draft'].Value
        $draft | Should -Not -BeNullOrEmpty
        $effort = [regex]::Match($draft, '(?s)\*\*Rough implementation effort:\*\*\s*(?<low>\d+)-(?<high>\d+) hours\.(?<rationale>.*?)\*\*Complexity:')
        $effort.Success | Should -BeTrue
        [int]$effort.Groups['low'].Value | Should -BeLessThan ([int]$effort.Groups['high'].Value)
        $effort.Groups['rationale'].Value | Should -Match '(?s)Assumes.*?adapter and focused fixtures.*?local.*?no migration'
        $effort.Groups['rationale'].Value | Should -Match 'planning estimate, not measured duration'
        $complexity = [regex]::Match($draft, '(?s)\*\*Complexity:\*\*\s*(?<score>\d+)/10\.(?<rationale>.*)')
        $complexity.Success | Should -BeTrue
        [int]$complexity.Groups['score'].Value | Should -BeGreaterThan 5
        [int]$complexity.Groups['score'].Value | Should -BeLessOrEqual 10
        $complexity.Groups['rationale'].Value | Should -Match '(?s)code is small.*?retry semantics and failure mapping.*?uncertain'
        $draft | Should -Not -Match '<!--|execution-mode:|phase-budget-points:|reasoning_effort|timeout'
        foreach ($guidance in $skill, $template) {
            $guidance | Should -Match 'planning prose, not measured\s+(or observed duration, )?'
            $guidance | Should -Match 'model settings, runtime budgets or admission gates'
        }
    }

    It 'test:PlanWorkflow.PlanningFollowUp reopens bounded capture without granting criteria authority' {
        $protocol = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\decision-protocol.md') -Raw
        $skill = Get-Content -LiteralPath (Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md') -Raw
        $skill | Should -Match 'planning-follow-ups-across-visits'
        $section = ($protocol -split '## Planning follow-ups across visits', 2)[1]
        $section = ($section -split '## Opt-in reviewable delivery', 2)[0]
        $section | Should -Match '(?s)Inventory.*?existing record.*?rather than duplicating'
        $section | Should -Match '(?s)source/date separate.*?interpretation'
        $section | Should -Match '(?s)details-only.*?leaves the question open.*?changes no checklist or criteria'
        $section | Should -Match '(?s)Confine and secret-screen.*?omit sensitive conversation'
        $section | Should -Match '(?s)fresh visit.*?Test-PlanCriteriaBaseline'
        $section | Should -Match '(?s)owning planning conversation.*?original substantive labels/order/default'
        $section | Should -Match '(?s)stop for scoped operator reconfirmation.*?confirmation commit'
        $messages = @([regex]::Match($section, '(?s)```text\r?\n(?<messages>.*?)```').Groups['messages'].Value.Trim() -split '\r?\n')
        $messages.Count | Should -Be 4

        $root = Join-Path $TestDrive 'planning-follow-up'
        $planDir = Join-Path $root 'docs\implementation-plans\standalone-2026-12-05-abc123-upload-reporting'
        $assets = Join-Path $planDir 'assets'
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        Invoke-PlanWorkflowGit $root @('init', '--quiet', '--initial-branch=main') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.name', 'Plan Workflow Fixture') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.email', 'plan-workflow@example.invalid') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'core.autocrlf', 'false') | Out-Null
        $planText = @(
            '# abc123 - upload-reporting'
            '<!-- plan-id: abc123 -->'
            '<!-- cip-stage: drafted -->'
            ('<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->')
            ''
            '## Assets'
            '- Intent - [assets/intent.md](assets/intent.md)'
            '- Requirements - [assets/requirements.md](assets/requirements.md)'
            '- Risks - [assets/risks.md](assets/risks.md)'
            '- Decisions - [assets/decisions.md](assets/decisions.md)'
            ''
            '## Phase 1: Upload reporting'
            '- [ ] 1.1 Retain immediate failure reporting (REQ-1) `S`'
        ) -join "`n"
        Set-Content (Join-Path $planDir 'plan.md') $planText -NoNewline
        Set-Content (Join-Path $assets 'intent.md') '# Intent: report failed uploads immediately.'
        Set-Content (Join-Path $assets 'requirements.md') @(
            '# Requirements'
            '| ID | Requirement | Acceptance Criteria | Phases/Steps |'
            '|----|-------------|---------------------|--------------|'
            '| REQ-1 | Immediate failure reporting | One attempt, manual retry | 1.1 |'
        )
        Set-Content (Join-Path $assets 'risks.md') @(
            '# Risks'
            '| ID | Risk | Likelihood | Impact | Mitigation | Steps |'
            '|----|------|------------|--------|------------|-------|'
            '| RISK-1 | Retry delays reporting | Low | Low | Preserve DEC-1 | 1.1 |'
        )
        Set-Content (Join-Path $assets 'decisions.md') @(
            '# Decisions'
            '- DEC-1 - one attempt; immediate failure reporting and manual retry.'
        )
        Invoke-PlanWorkflowGit $root @('add', '--', '.') | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'confirmed upload reporting') | Out-Null
        $baseline = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        # A fresh runspace reads only retained files, with no replay variables or conversation history.
        $readScript = @'
param($ModuleRoot, $Root, [bool]$CheckBaseline)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $ModuleRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'PlanState.psm1') -DisableNameChecking
$baseline = if ($CheckBaseline) { Test-PlanCriteriaBaseline -RepoRoot $Root -PlanReference abc123 } else { $null }
$plan = Resolve-Plan -RepoRoot $Root -Reference abc123
$context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $Root
$path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Capture -RepoRoot $Root
$stream = Open-ConfinedPlanFile -Context $context -Path $path
$reader = [IO.StreamReader]::new($stream)
try { $capture = $reader.ReadToEnd() } finally { $reader.Dispose() }
Import-Module (Join-Path $ModuleRoot 'SecretGuard.psm1') -DisableNameChecking
if (@(Find-HighConfidenceSecret -Value $capture).Count) { throw 'Sensitive capture refused' }
$decisionPath = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Decisions -RepoRoot $Root
$stream = Open-ConfinedPlanFile -Context $context -Path $decisionPath
$reader = [IO.StreamReader]::new($stream)
try { $decision = $reader.ReadToEnd() } finally { $reader.Dispose() }
[pscustomobject]@{ Capture = $capture; Decision = $decision; Baseline = $baseline } |
    ConvertTo-Json -Depth 5 -Compress
'@
        $moduleRoot = Join-Path $repoRoot 'scripts\skalary'
        Import-Module (Join-Path $moduleRoot 'SecretGuard.psm1') -DisableNameChecking
        for ($visit = 0; $visit -lt $messages.Count; $visit++) {
            @(Find-HighConfidenceSecret -Value $messages[$visit]).Count | Should -Be 0
            $noteArgs = @{
                Kind = 'Capture'; PlanDir = $planDir; RepoRoot = $root; Phase = 1; Step = '1.1'
                Concern = 'correctness-reliability'; Requirement = @('REQ-1'); Message = $messages[$visit]
            }
            $note = & (Join-Path $moduleRoot 'Add-WorkflowNote.ps1') @noteArgs
            $note.Appended | Should -BeTrue
            $reader = [powershell]::Create()
            try {
                [void]$reader.AddScript($readScript).AddArgument($moduleRoot).AddArgument($root).AddArgument($visit -eq 2)
                $output = $reader.Invoke()
                if ($reader.HadErrors) { throw "Fresh follow-up reader failed: $($reader.Streams.Error -join '; ')" }
            }
            finally {
                $reader.Dispose()
            }
            $fresh = ($output -join "`n") | ConvertFrom-Json
            if ($visit -eq 2) {
                $fresh.Baseline.Status | Should -Be 'ready'
                $fresh.Baseline.BaselineCommit | Should -BeExactly $baseline
            }
            $fresh.Decision | Should -Match 'DEC-1 - one attempt'
            $fresh.Capture | Should -Match 'selected wording: "Report failed uploads immediately"; interpretation: retain one attempt'
            $fresh.Capture | Should -Match 'Open question: Should failure reporting retain one attempt\? Owner: /cip original planning conversation, retry behavior gate. Affected: REQ-1, DEC-1'
            if ($visit -eq 0) {
                $fresh.Capture | Should -Match 'Disposition: open'
                $fresh.Capture | Should -Not -Match 'operator answer|Disposition: resolved'
            }
            if ($visit -eq 1) {
                $fresh.Capture | Should -Match '(?s)operator answer: "I need more details".*?discussion conclusion:.*?Disposition: open'
                $fresh.Capture | Should -Not -Match 'Disposition: resolved'
            }
            if ($visit -ge 2) {
                $fresh.Capture | Should -Match '(?s)operator answer: "Keep one attempt".*?clarification: retain manual retry.*?Disposition: resolved.*?assets/decisions.md DEC-1.*?assets/requirements.md REQ-1'
            }
            if ($visit -eq 3) {
                $fresh.Capture | Should -Match '(?s)operator answer: "Retry twice".*?Disposition: proposed, awaiting scoped operator reconfirmation.*?stop affected work.*?Effective decision remains DEC-1'
            }
            $changed = @(Invoke-PlanWorkflowGit $root @('diff', 'HEAD', '--name-only', '--'))
            $changed.Count | Should -Be 0
            (Get-Content (Join-Path $planDir 'plan.md') -Raw) | Should -BeExactly $planText
            $untracked = @(Invoke-PlanWorkflowGit $root @('ls-files', '--others', '--exclude-standard'))
            $untracked.Count | Should -Be 1
            $untracked[0] | Should -BeExactly 'docs/implementation-plans/standalone-2026-12-05-abc123-upload-reporting/assets/logs/capture.md'
            Test-Path (Join-Path $planDir 'capture.md') | Should -BeFalse
        }
        Write-Host 'Four disposable capture visits reread in fresh PowerShell runspaces; protected baseline and checklist unchanged. Not live-host or model-resume qualification.'
    }

    It 'test:PlanWorkflow.PlanOnlyDiff inspects separate real Git patches and refuses mixed requests' {
        $ci = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\continue-implementation\skills\ci\SKILL.md'
        ) -Raw
        $cip = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\SKILL.md'
        ) -Raw
        foreach ($skill in @($ci, $cip)) {
            $skill = [regex]::Replace($skill, '\s+', ' ')
            $skill | Should -Match 'Plan publication is request-triggered only'
            $skill | Should -Match 'unrequested or declined plan PR does not block `/ci`'
        }
        $ci | Should -Match '(?s)assets/decision-protocol\.md.*?create-implementation-plan.*?cip.*?admitted publisher revision'
        $cip | Should -Match '\[requested plan publication\]\(\./assets/decision-protocol\.md#requested-plan-publication\)'
        $ciManifest = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\continue-implementation\plugin.json'
        ) -Raw | ConvertFrom-Json
        $cipManifest = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\plugin.json'
        ) -Raw | ConvertFrom-Json
        $ciManifest.dependencies | Should -Contain 'create-implementation-plan'
        $cipManifest.files.src | Should -Contain 'skills/cip/assets/decision-protocol.md'
        $protocol = Get-Content -LiteralPath (
            Join-Path $repoRoot 'plugins\create-implementation-plan\skills\cip\assets\decision-protocol.md'
        ) -Raw
        $section = [regex]::Match($protocol,
            '(?s)## Requested plan publication\r?\n(?<section>.*?)\r?\n## '
        ).Groups['section'].Value
        $section | Should -Not -BeNullOrEmpty
        $paths = @(
            'docs\operator-guide\planning.md'
            'docs\operator-guide\implementation.md'
        )
        $texts = @($section) + @($paths | ForEach-Object {
                Get-Content -LiteralPath (Join-Path $repoRoot $_) -Raw
            })
        foreach ($text in $texts) {
            $text = [regex]::Replace($text, '\s+', ' ')
            $text | Should -Match 'Plan publication is request-triggered only'
            $text | Should -Match '(?s)(?:Do not offer|does not offer) a plan PR automatically at (?:planning )?handoff\s*or when only implementation publication was requested'
            $text | Should -Match 'unrequested or declined plan PR does not\s*block `/ci`'
            $text | Should -Match '(?s)full commit SHAs.*?selected plan.*?planning assets'
            $text | Should -Match 'execution progress, logs, usage or\s*journals'
            $text | Should -Match '(?s)implementation (?:base|patch).*?already\s*contains?.*?established plan history'
            $text | Should -Match 'excludes? (?:the\s*)?initial planning delta'
            $text | Should -Match '(?i)mixed, stale, missing or unprovable'
            $text | Should -Match 'withhold\s*publication(?:, not local execution| only)'
            $text | Should -Match '(?s)(?:Do not|do not|never) retarget, move commits or repair history\s*automatically'
            $text | Should -Match '(?s)Recheck.*?actual refs.*?separately authorized publisher action'
            $text | Should -Match 'remote review/merge prerequisite'
            $text | Should -Match 'implementation review layer'
        }

        $guide = Get-Content -LiteralPath (Join-Path $repoRoot 'docs\operator-guide\planning.md') -Raw
        $section = ($guide -split '## Requested plan publication', 2)[1]
        $commands = [regex]::Match($section, '(?s)```powershell\r?\n(?<code>.*?)```').Groups['code'].Value
        $commands | Should -Not -BeNullOrEmpty
        $section | Should -Match 'Inspect unfiltered diffs'
        $section | Should -Match 'failed\s*command as missing proof'

        $root = Join-Path $TestDrive 'plan-only-diff'
        New-Item -ItemType Directory -Path $root | Out-Null
        Invoke-PlanWorkflowGit $root @('init', '--quiet', '--initial-branch=main') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.name', 'Plan Workflow Fixture') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'user.email', 'plan-workflow@example.invalid') | Out-Null
        Invoke-PlanWorkflowGit $root @('config', 'core.autocrlf', 'false') | Out-Null
        Set-Content -LiteralPath (Join-Path $root 'product.txt') -Value 'Before implementation'
        Invoke-PlanWorkflowGit $root @('add', '--', 'product.txt') | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'product baseline') | Out-Null
        $planBase = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        $planDirectory = 'docs/implementation-plans/standalone-2026-12-05-abc123-plan-diff'
        $assets = Join-Path $root ($planDirectory.Replace('/', '\') + '\assets')
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        $planText = @(
            '# abc123 - plan-diff'
            '<!-- plan-id: abc123 -->'
            '<!-- cip-stage: drafted -->'
            ('<!-- planning-confirmed: sha256:' + ('a' * 64) + ' -->')
            ''
            '## Assets'
            ''
            '- Intent - [assets/intent.md](assets/intent.md)'
            '- Requirements - [assets/requirements.md](assets/requirements.md)'
            '- Risks - [assets/risks.md](assets/risks.md)'
            '- Decisions - [assets/decisions.md](assets/decisions.md)'
            ''
            '## Phase 1: Product change'
            ''
            '- [ ] 1.1 Change product `S`'
        ) -join "`n"
        $planPath = Join-Path $root ($planDirectory.Replace('/', '\') + '\plan.md')
        Set-Content -LiteralPath $planPath -Value $planText -NoNewline
        foreach ($kind in @('intent', 'requirements', 'risks', 'decisions')) {
            Set-Content -LiteralPath (Join-Path $assets "$kind.md") -Value "# $kind"
        }
        Invoke-PlanWorkflowGit $root @('add', '--', $planDirectory) | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'confirmed plan only') | Out-Null
        $planHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]

        Import-Module (Join-Path $repoRoot 'scripts\skalary\DirectWorkflow.psm1') -DisableNameChecking
        (Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference 'abc123').BaselineCommit |
            Should -BeExactly $planHead
        $implementationBase = $planHead
        Set-Content -LiteralPath (Join-Path $root 'product.txt') -Value 'Implemented'
        Set-Content -LiteralPath $planPath -Value $planText.Replace('- [ ] 1.1', '- [x] 1.1') -NoNewline
        Invoke-PlanWorkflowGit $root @('add', '--', 'product.txt', "$planDirectory/plan.md") | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'implementation and progress') | Out-Null
        $implementationHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]
        (Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference 'abc123').Status | Should -Be 'ready'

        Push-Location $root
        try {
            $lines = @($commands.Trim() -split '\r?\n')
            $lines.Count | Should -Be 4
            $planningNames = @(& ([scriptblock]::Create($lines[0])))
            $LASTEXITCODE | Should -Be 0
            $planningPatch = (& ([scriptblock]::Create($lines[1]))) -join "`n"
            $LASTEXITCODE | Should -Be 0
            $implementationNames = @(& ([scriptblock]::Create($lines[2])))
            $LASTEXITCODE | Should -Be 0
            $implementationPatch = (& ([scriptblock]::Create($lines[3]))) -join "`n"
            $LASTEXITCODE | Should -Be 0
        }
        finally {
            Pop-Location
        }

        $planningNames.Count | Should -Be 5
        foreach ($name in $planningNames) {
            $name | Should -Match ('^A\s+' + [regex]::Escape("$planDirectory/"))
        }
        $planningPatch | Should -Match '\+<!-- planning-confirmed:'
        $planningPatch | Should -Not -Match 'product\.txt|\+\- \[x\]'
        $implementationNames.Count | Should -Be 2
        $implementationNames | Should -Contain "M`tproduct.txt"
        $implementationNames | Should -Contain "M`t$planDirectory/plan.md"
        $implementationPatch | Should -Match '\+Implemented'
        $implementationPatch | Should -Match '\+\- \[x\] 1\.1'
        $implementationPatch | Should -Not -Match 'new file mode|\+<!-- planning-confirmed:'
        Write-Host "Plan-only patch: $planBase -> $planHead ($($planningNames.Count) planning files)."
        Write-Host "Implementation patch: $implementationBase -> $implementationHead (product and progress, no initial planning delta)."

        $mixedNames = Invoke-PlanWorkflowGit $root @('diff', '--name-only', $planBase, $implementationHead, '--')
        $mixedNames | Should -Contain 'product.txt'
        $mixedPatch = (Invoke-PlanWorkflowGit $root @('diff', $planBase, $implementationHead, '--')) -join "`n"
        $mixedPatch | Should -Match '\+\- \[x\] 1\.1'
        Write-Host "Refused plan pair $planBase -> ${implementationHead}: product.txt and execution progress; no publication."

        $repeatedNames = Invoke-PlanWorkflowGit $root @('diff', '--name-status', $planBase, $implementationHead, '--')
        $repeatedNames | Should -Contain "A`t$planDirectory/assets/intent.md"
        Write-Host "Refused implementation pair $planBase -> ${implementationHead}: initial planning delta repeated; no retarget."

        Set-Content -LiteralPath (Join-Path $assets 'ai-credits.json') -Value '{"total":1}'
        Invoke-PlanWorkflowGit $root @('add', '--', "$planDirectory/assets/ai-credits.json") | Out-Null
        Invoke-PlanWorkflowGit $root @('commit', '--quiet', '-m', 'execution usage only') | Out-Null
        $usageHead = @(Invoke-PlanWorkflowGit $root @('rev-parse', 'HEAD'))[0]
        $usageNames = Invoke-PlanWorkflowGit $root @('diff', '--name-only', $planHead, $usageHead, '--')
        $usageNames | Should -Contain "$planDirectory/assets/ai-credits.json"
        Write-Host "Refused plan pair $planHead -> ${usageHead}: usage inside plan assets is not planning; no publication."
    }
}
