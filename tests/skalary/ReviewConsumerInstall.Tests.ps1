#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'isolated direct-workflow consumer installs' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:fixtureRoot = Join-Path $TestDrive 'native-plugins'
        $script:owner = @{ cr = 'code-review'; dr = 'design-review'; ci = 'continue-implementation'
            autopilot = 'autopilot'; cip = 'create-implementation-plan'; cep = 'create-implementation-plan' }
        $script:directPlugins = @(
            'code-review', 'design-review', 'create-implementation-plan',
            'continue-implementation', 'autopilot'
        )
        $script:forbiddenNames = @(
            'ReviewRun.psm1', 'Build-ReviewReport.ps1', 'Get-ReviewRun.ps1',
            'Remove-ReviewRun.ps1', 'FleetDispatch.psm1', 'Build-EvidenceReceipt.ps1',
            'Invoke-PhaseHarvest.ps1', 'ReviewCycleGate.ps1', 'ReviewResultReceipt.psm1',
            'LedgerStore.psm1', 'Add-LedgerEntry.ps1', 'Remove-LedgerEntry.ps1',
            'Repair-Plans.ps1', 'Get-PlanArtifactContext.ps1',
            'Get-PlanArtifactConsumerContext.ps1', 'Test-DependencyPlan006.ps1'
        )
        $script:forbiddenTokens = @(
            'ReviewRun', 'ReviewCycleGate', 'FleetDispatch', 'Build-EvidenceReceipt',
            'Invoke-PhaseHarvest', 'LedgerStore', 'ReviewResultReceipt',
            'Get-PlanArtifactContext', 'Get-PlanArtifactConsumerContext',
            'Repair-Plans', 'Sync-ReviewConcerns', 'review-concerns.json',
            'concern-ledger-map', 'harvest-receipts', 'learning-overflow'
        )
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $script:fixtureRoot -Name $script:directPlugins
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $script:fixtureRoot -Name @('design-notes')
    }

    It 'test:SimpleWorkflow.ConsumerInstall installs the direct module closure for every runtime consumer' {
        foreach ($skill in @('cr', 'dr', 'ci', 'autopilot')) {
            $scripts = Join-Path $script:fixtureRoot "$($script:owner[$skill])\skills\$skill\scripts"
            foreach ($name in @('DirectWorkflow.psm1', 'PlanState.psm1', 'SecretGuard.psm1')) {
                Join-Path $scripts $name | Should -Exist
            }
            if ($skill -in @('ci', 'autopilot')) {
                Join-Path $scripts 'Archive-Plan.ps1' | Should -Exist
            }
        }
        foreach ($skill in @('cr', 'dr', 'cep', 'cip')) {
            Join-Path $script:fixtureRoot (
                "$($script:owner[$skill])\skills\$skill\scripts\Get-DirectPlanArtifactConsumerContext.ps1"
            ) | Should -Exist
        }
    }

    It 'test:PlanningReview.ConsumerInstall installs the planning review protocol and DR boundary' {
        $manifest = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins\create-implementation-plan\plugin.json'
        ) -Raw | ConvertFrom-Json
        @($manifest.files.dest) | Should -Contain 'skills/cip/assets/pre-confirmation-review.md'
        $source = Join-Path $script:repoRoot (
            'plugins\create-implementation-plan\skills\cip\assets\pre-confirmation-review.md'
        )
        $installed = Join-Path $script:fixtureRoot (
            'create-implementation-plan\skills\cip\assets\pre-confirmation-review.md'
        )
        $installed | Should -Exist
        [System.IO.File]::ReadAllBytes($installed) |
            Should -Be ([System.IO.File]::ReadAllBytes($source))

        $drSkill = Get-Content -LiteralPath (
            Join-Path $script:fixtureRoot 'design-review\skills\dr\SKILL.md'
        ) -Raw
        $drSkill | Should -Match 'pre-confirmation reviewer role'
        $drSkill | Should -Match 'report rule below does not apply to this caller role'
    }

    It 'test:PlanWorkflow.SharedGuidanceInstall supplies both installed skill entry points' {
        $relative = 'create-implementation-plan\skills\cip\assets\workflow-guidance.md'
        $installed = Join-Path $script:fixtureRoot $relative
        $installed | Should -Exist
        [System.IO.File]::ReadAllBytes($installed) |
            Should -Be ([System.IO.File]::ReadAllBytes((Join-Path $script:repoRoot "plugins\$relative")))
        foreach ($skill in @(
            'create-implementation-plan\skills\cip\SKILL.md'
            'continue-implementation\skills\ci\SKILL.md'
        )) {
            Get-Content -LiteralPath (Join-Path $script:fixtureRoot $skill) -Raw |
                Should -Match 'assets/workflow-guidance\.md'
        }
    }

    It 'installs the review-pr helper closure by native source paths without a consumer mirror' {
        $scripts = Join-Path $script:fixtureRoot 'code-review\skills\review-pr\scripts'
        foreach ($name in @('Prepare-ReviewPr.ps1', 'ReviewPr.psm1')) {
            $installed = Join-Path $scripts $name
            $installed | Should -Exist
            (Get-FileHash $installed).Hash |
                Should -Be (Get-FileHash (Join-Path $script:repoRoot "scripts\skalary\$name")).Hash
        }
        Join-Path $script:fixtureRoot 'code-review\skills\review-pr\SKILL.md' | Should -Exist
        Join-Path $script:fixtureRoot '.github\skills' | Should -Not -Exist
        Import-Module (Join-Path $scripts 'ReviewPr.psm1') -Force
        try {
            foreach ($name in @('Get-ReviewPrMetadata', 'Get-ReviewPrAzureMetadata')) {
                (Get-Command $name -ErrorAction Stop).Module.Path |
                    Should -BeExactly (Join-Path $scripts 'ReviewPr.psm1')
            }
        } finally { Remove-Module ReviewPr -Force }
    }

    It 'loads installed direct modules without source-tree fallback' {
        foreach ($skill in @('cr', 'dr', 'ci', 'autopilot')) {
            $module = Join-Path $script:fixtureRoot (
                "$($script:owner[$skill])\skills\$skill\scripts\DirectWorkflow.psm1"
            )
            Import-Module $module -Force -DisableNameChecking
            Get-Command Test-PlanCriteriaBaseline -ErrorAction Stop | Should -Not -BeNullOrEmpty
            Get-Command Invoke-DirectEvidence -ErrorAction Stop | Should -Not -BeNullOrEmpty
            Remove-Module DirectWorkflow -Force
        }
    }

    It 'installs no retired review workflow files' {
        foreach ($name in $script:forbiddenNames) {
            @(Get-ChildItem -LiteralPath $script:fixtureRoot -Recurse -File |
                    Where-Object Name -eq $name).Count | Should -Be 0
        }
        @(Get-ChildItem -LiteralPath $script:fixtureRoot -Recurse -File -Filter '*.agent.md' |
                Where-Object Name -Match '^(?:cr|dr)-').Count | Should -Be 0
    }

    It 'test:SimpleWorkflow.RetiredMachinery independently closes source and installed residue' {
        $sets = [ordered]@{
            source = @(
                foreach ($pluginName in $script:directPlugins) {
                    Get-ChildItem -LiteralPath (
                        Join-Path $script:repoRoot "plugins\$pluginName"
                    ) -Recurse -File
                }
            )
            installed = @(
                Get-ChildItem -LiteralPath $script:fixtureRoot -Recurse -File
            )
        }

        foreach ($set in $sets.GetEnumerator()) {
            $offenders = [System.Collections.Generic.List[string]]::new()
            foreach ($file in @($set.Value)) {
                $relative = [System.IO.Path]::GetRelativePath(
                    $(if ($set.Key -eq 'source') { $script:repoRoot } else { $script:fixtureRoot }),
                    $file.FullName
                ).Replace('\', '/')
                if ($file.Name -cin $script:forbiddenNames -or
                    $relative -match '/scripts/schemas/review/' -or
                    $relative.EndsWith('/assets/concern-ledger-map.md')) {
                    $offenders.Add("$relative :: forbidden path")
                }
                if ($relative -match '/(?:cr|dr)-(?:architecture|correctness|maintainability|operability|performance|security|testing)-') {
                    $offenders.Add("$relative :: generated concern agent")
                }
                $content = [System.IO.File]::ReadAllText($file.FullName)
                foreach ($token in $script:forbiddenTokens) {
                    if ($content.Contains($token, [System.StringComparison]::OrdinalIgnoreCase)) {
                        $offenders.Add("$relative :: $token")
                    }
                }
            }
            @($offenders | Sort-Object -Unique) | Should -BeNullOrEmpty -Because (
                "$($set.Key) direct payload must contain no retired workflow reference"
            )
        }
    }

    It 'keeps retained host surfaces and externally consumed formats' {
        foreach ($relative in @(
                'code-review/agents/cr.agent.md', 'design-review/agents/dr.agent.md', 'autopilot/agents/autopilot.agent.md',
                'code-review/skills/cr/SKILL.md', 'design-review/skills/dr/SKILL.md',
                'design-notes/skills/design-notes/SKILL.md',
                'autopilot/.autopilot.json.example', 'autopilot/.autopilot.host.json.example',
                'autopilot/schemas/autopilot.schema.json', 'autopilot/schemas/autopilot.host.schema.json',
                'autopilot/devcontainer/devcontainer.json'
            )) {
            Join-Path $script:fixtureRoot $relative | Should -Exist
        }
        foreach ($relative in @(
                '.autopilot.json', '.github/plugin/marketplace.json',
                'schemas/plugin/plugin.schema.json', 'schemas/marketplace/marketplace.schema.json'
            )) {
            Join-Path $script:repoRoot $relative | Should -Exist
        }
    }

    It 'test:PromptRetirement.NativeCommands retains native review scope, plan defaults and note dispatch' {
        foreach ($skill in @('cr', 'dr', 'design-notes')) {
            $package = if ($skill -eq 'design-notes') { 'design-notes' } else { $script:owner[$skill] }
            $relative = "$package\skills\$skill\SKILL.md"
            $installed = Join-Path $script:fixtureRoot $relative
            [System.IO.File]::ReadAllBytes($installed) |
                Should -Be ([System.IO.File]::ReadAllBytes((Join-Path $script:repoRoot "plugins\$relative")))
            $body = Get-Content -LiteralPath $installed -Raw
            $body | Should -Match "(?m)^name: $skill\s*$"
            $body | Should -Not -Match '(?m)^(?:user-invocable: false|disable-model-invocation: true)\s*$'
            if ($skill -in @('cr', 'dr')) {
                $body | Should -Match '(?m)^user-invocable: true\s*$'
                Join-Path $script:fixtureRoot "$package\agents\$skill.agent.md" | Should -Exist
            }
        }
        $cr = Get-Content -LiteralPath (Join-Path $script:fixtureRoot 'code-review\skills\cr\SKILL.md') -Raw
        $cr | Should -Match 'Get-ReviewScope\.ps1'
        $cr | Should -Match "'uncommitted' \| 'branch' \| N \| 'N batch' \| file/folder path"
        $cr | Should -Match 'Select concerns from changed-scope risks'
        Join-Path $script:fixtureRoot 'code-review\agents\scripts\Get-ReviewScope.ps1' | Should -Exist
        $dr = Get-Content -LiteralPath (Join-Path $script:fixtureRoot 'design-review\skills\dr\SKILL.md') -Raw
        $dr | Should -Match 'Resolve the explicit plan, session plan, or chat design'
        $dr | Should -Match 'Choose concerns only for concrete design risks'
        $notes = Get-Content -LiteralPath (
            Join-Path $script:fixtureRoot 'design-notes\skills\design-notes\SKILL.md'
        ) -Raw
        $notes | Should -Match 'An unrecognized argument does not scaffold anything'
        $notes | Should -Match 'create <name>'
        $notes | Should -Match '`update` \| \*\*Update'
        $notes | Should -Match 'each runs \*\*Init\*\* first'
        $notes | Should -Not -Match '/(?:cdn|udn)\b'
        Join-Path $script:fixtureRoot 'design-notes\skills\design-notes\scripts\Initialize-DesignNotes.ps1' |
            Should -Exist
        @(Get-ChildItem -LiteralPath $script:fixtureRoot -Recurse -File -Filter '*.prompt.md') |
            Should -BeNullOrEmpty
    }
}
