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

    It 'test:PlanWorkflow.PlanOnlyDiff inspects separate real Git patches and refuses mixed requests' {
        $paths = @(
            'plugins\create-implementation-plan\skills\cip\SKILL.md'
            'plugins\continue-implementation\skills\ci\SKILL.md'
            'docs\operator-guide\planning.md'
            'docs\operator-guide\implementation.md'
        )
        foreach ($path in $paths) {
            $text = Get-Content -LiteralPath (Join-Path $repoRoot $path) -Raw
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
