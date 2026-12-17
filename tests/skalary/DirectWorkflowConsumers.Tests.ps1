#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Active direct workflow consumers' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:adapter = Join-Path $script:repoRoot 'scripts/skalary/Get-DirectPlanArtifactConsumerContext.ps1'
        $script:installedAdapter = Join-Path $script:repoRoot (
            'plugins/code-review/skills/cr/scripts/Get-DirectPlanArtifactConsumerContext.ps1'
        )
        $script:active = @(
            'plugins/code-review/skills/cr/SKILL.md'
            'plugins/design-review/skills/dr/SKILL.md'
            'plugins/create-implementation-plan/skills/cep/SKILL.md'
            'plugins/create-implementation-plan/skills/cip/SKILL.md'
            'plugins/continue-implementation/skills/ci/SKILL.md'
            'plugins/autopilot/skills/autopilot/SKILL.md'
            'plugins/autopilot/agents/autopilot.agent.md'
        )
        $script:scratch = [System.Collections.Generic.List[string]]::new()

        function New-DirectConsumerFixture {
            $root = Join-Path $script:repoRoot ('tests\.direct-consumer-' + [guid]::NewGuid().ToString('N'))
            $script:scratch.Add($root)
            $plan = Join-Path $root 'docs\implementation-plans\standalone-2026-01-01-abc123-direct-history'
            $assets = Join-Path $plan 'assets'
            $reviews = Join-Path $assets 'reviews'
            New-Item -ItemType Directory -Path $reviews -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $plan 'plan.md') -Encoding utf8NoBOM -Value @'
# abc123: Direct history
<!-- plan-id: abc123 -->

## Phase 1: Fixture

- [x] 1.1 Complete fixture `S`
'@
            Set-Content -LiteralPath (Join-Path $assets 'requirements.md') -Encoding utf8NoBOM `
                -Value "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Direct | file:README.md#exists | 1.1 |"
            Set-Content -LiteralPath (Join-Path $assets 'intent.md') -Encoding utf8NoBOM `
                -Value "# Intent`n`nCurrent operator intent."
            Set-Content -LiteralPath (Join-Path $assets 'design.md') -Encoding utf8NoBOM `
                -Value "# Design`n`nCurrent design."
            Set-Content -LiteralPath (Join-Path $reviews 'phase-1.md') -Encoding utf8NoBOM -Value @'
## Source

1111111111111111111111111111111111111111

## Scope

- src/example.ps1

## Completed tasks

- [x] combined review — complete

## Findings

None.

## Verdict

clean
'@
            Set-Content -LiteralPath (Join-Path $root 'README.md') -Encoding utf8NoBOM -Value '# Fixture'
            & git -C $root init -q
            & git -C $root config user.email fixture@example.test
            & git -C $root config user.name Fixture
            & git -C $root add .
            & git -C $root commit -qm initial
            [pscustomobject]@{
                Root = $root
                Assets = $assets
            }
        }
    }

    AfterEach {
        foreach ($path in @($script:scratch)) {
            Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
        }
        $script:scratch.Clear()
    }

    It 'activates every direct target and removes dormant scaffolds' {
        foreach ($relative in $script:active) {
            $content = Get-Content -LiteralPath (Join-Path $script:repoRoot $relative) -Raw
            $content | Should -Match 'DirectWorkflow|direct'
            $content | Should -Not -Match 'DORMANT TARGET|targets/direct'
        }
        @(Get-ChildItem -LiteralPath (Join-Path $script:repoRoot 'plugins') -Recurse -Directory |
                Where-Object { $_.FullName -match '[\\/]targets[\\/]direct$' }).Count | Should -Be 0
    }

    It 'installs direct closures and no retired workflow payloads' {
        foreach ($plugin in @('code-review', 'design-review', 'create-implementation-plan',
                'continue-implementation', 'autopilot')) {
            $manifest = Get-Content -LiteralPath (
                Join-Path $script:repoRoot "plugins/$plugin/plugin.json"
            ) -Raw | ConvertFrom-Json
            $destinations = @($manifest.files | ForEach-Object { [string]$_.dest })
            $destinations -join "`n" | Should -Not -Match (
                'ReviewRun|Build-ReviewReport|FleetDispatch|EvidenceReceipt|PhaseHarvest|' +
                'ReviewCycle|ReviewResultReceipt|LedgerStore|review/schemas'
            )
        }
        foreach ($skill in @('cr', 'dr', 'ci', 'autopilot')) {
            $scriptRoot = Join-Path $script:repoRoot "plugins"
            $matches = @(Get-ChildItem -LiteralPath $scriptRoot -Recurse -File -Filter DirectWorkflow.psm1 |
                    Where-Object { $_.FullName -match "[\\/]skills[\\/]$skill[\\/]scripts[\\/]" })
            $matches.Count | Should -Be 1
        }
    }

    It 'reads direct stage Markdown without receipt authority and frames it once' {
        $fixture = New-DirectConsumerFixture
        foreach ($adapterPath in @($script:adapter, $script:installedAdapter)) {
            $result = & $adapterPath -PlanId abc123 -ArtifactKind Intent, Reviews `
                -Relationship reuses -RepoRoot $fixture.Root
            @($result.accepted).Count | Should -Be 2
            $result.untrustedInput | Should -Match '^<UNTRUSTED_INPUT_'
            ([regex]::Matches($result.untrustedInput, '<UNTRUSTED_INPUT_')).Count | Should -Be 1
            $result.untrustedInput | Should -Not -Match '"receipt"'
        }
    }

    It 'returns the exact selected section and line range without sibling content' {
        $fixture = New-DirectConsumerFixture
        $content = @(
            '# Intent', '<!--', '## Goal [local]', '-->', '~~~~markdown', '## Goal [local]',
            '~~~', '## Goal [local]', '~~~~', '## Goal [local] ##', 'Selected goal.',
            '### Constraint', 'Keep the nested constraint.', '', '## Goal [local] extended', 'Sibling.'
        ) -join "`r`n"
        [IO.File]::WriteAllText((Join-Path $fixture.Assets 'intent.md'), $content)

        foreach ($adapterPath in @($script:adapter, $script:installedAdapter)) {
            $result = & $adapterPath -PlanId abc123 -ArtifactKind Intent -Relationship reuses `
                -RepoRoot $fixture.Root -Section 'goal [local]'
            $result.accepted | Should -HaveCount 1
            $result.provenance[0].startLine | Should -Be 10
            $result.provenance[0].endLine | Should -Be 13
            $payload = ($result.untrustedInput -split "`n")[1] | ConvertFrom-Json
            $payload.content | Should -BeExactly "## Goal [local] ##`r`nSelected goal.`r`n### Constraint`r`nKeep the nested constraint.`r`n"
            $payload.authority | Should -Be 'historical-context-only'
        }
    }

    It 'selects decision list entries and heading blocks by exact ID' {
        $fixture = New-DirectConsumerFixture
        Set-Content -LiteralPath (Join-Path $fixture.Assets 'decisions.md') -Encoding utf8NoBOM -Value @'
# Decisions

- **DEC-10:** A different decision.
- **Proposed DEC-1:** Keep this distinction.
  Include this continuation.

Separate prose mentioning DEC-1 is not part of the decision.

## DEC-2: Heading decision
- Its rationale is part of the decision.

## Other section
Not decision text.
'@

        $argsByKind = @{ PlanId = 'abc123'; ArtifactKind = 'Decisions'; Relationship = 'reuses'; RepoRoot = $fixture.Root }
        $bullet = & $script:adapter @argsByKind -DecisionId DEC-1 -Format Json | ConvertFrom-Json
        $bullet.provenance[0].startLine | Should -Be 4
        $bullet.provenance[0].endLine | Should -Be 5
        $bullet.untrustedInput | Should -Match 'Proposed DEC-1.*Include this continuation'
        $bullet.untrustedInput | Should -Not -Match 'different decision|Separate prose'

        $heading = & $script:adapter @argsByKind -DecisionId DEC-2
        $heading.provenance[0].startLine | Should -Be 9
        $heading.provenance[0].endLine | Should -Be 10
        $heading.untrustedInput | Should -Match 'Its rationale is part'
        $heading.untrustedInput | Should -Not -Match 'Not decision text'
    }

    It 'reports missing and ambiguous selectors without loading the entire artifact' {
        $fixture = New-DirectConsumerFixture
        $intent = Join-Path $fixture.Assets 'intent.md'
        Set-Content -LiteralPath $intent -Encoding utf8NoBOM -Value "## Goal`nOne.`n## Goal`nTwo."
        $arguments = @{ PlanId = 'abc123'; ArtifactKind = 'Intent'; Relationship = 'reuses'; RepoRoot = $fixture.Root }
        foreach ($case in @(@{ Section = 'Goal'; Status = 'ambiguous' }, @{ Section = 'Non-goals'; Status = 'missing' })) {
            $result = & $script:adapter @arguments -Section $case.Section
            $result.diagnostics[0].status | Should -Be $case.Status
            $result.accepted | Should -HaveCount 0
            $result.untrustedInput | Should -BeNullOrEmpty
        }

        $token = 'ghp_' + ('a' * 36)
        Set-Content -LiteralPath $intent -Encoding utf8NoBOM -Value "## Goal`nSafe text.`n## Other`n$token"
        $result = & $script:adapter @arguments -Section 'Goal'
        $result.diagnostics[0].status | Should -Be 'refused'
        $result.untrustedInput | Should -BeNullOrEmpty
    }

    It 'test:intentalignment-history-reader reads selected epic intent as one of at most three confined historical artifacts' {
        $fixture = New-DirectConsumerFixture
        $epicDir = Join-Path $fixture.Root 'docs\implementation-plans\epics\2026-01-02-def456-direct-epic'
        New-Item -ItemType Directory -Path $epicDir -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $epicDir 'epic.md') -Encoding utf8NoBOM -Value @'
# def456: Direct epic
<!-- epic-id: def456 -->

## Goal

Selected epic intent.

## Child plans

Generated membership only.

## Decomposition notes

Epic boundaries.
'@

        $result = & $script:adapter -PlanId def456 -ArtifactKind EpicIntent `
            -Relationship reuses -RepoRoot $fixture.Root
        @($result.accepted).Count | Should -Be 1
        $result.accepted[0].recordKind | Should -Be 'epic'
        $result.accepted[0].epicId | Should -Be 'def456'
        $result.untrustedInput | Should -Match 'Selected epic intent'
        $result.untrustedInput | Should -Match 'historical-context-only'

        { & $script:adapter -PlanId abc123 -ArtifactKind Intent, Design, Decisions, Reviews `
                -Relationship reuses -RepoRoot $fixture.Root } |
            Should -Throw -ExpectedMessage '*ArtifactKind*no more than 3 value(s)*'
    }

    It 'keeps the historical adapter dependency closure direct and Markdown-only' {
        $forbidden = @(
            'ReviewRun', 'ReviewResultReceipt', 'PlanEvidence', 'LedgerStore',
            'Invoke-PhaseHarvest', 'Build-EvidenceReceipt', 'Get-ReviewRun'
        )
        foreach ($adapterPath in @(
                $script:adapter,
                'plugins/design-review/skills/dr/scripts/Get-DirectPlanArtifactConsumerContext.ps1',
                'plugins/create-implementation-plan/skills/cip/scripts/Get-DirectPlanArtifactConsumerContext.ps1',
                'plugins/create-implementation-plan/skills/cep/scripts/Get-DirectPlanArtifactConsumerContext.ps1',
                $script:installedAdapter
            )) {
            $resolved = if ([System.IO.Path]::IsPathRooted($adapterPath)) {
                $adapterPath
            }
            else {
                Join-Path $script:repoRoot $adapterPath
            }
            $content = [System.IO.File]::ReadAllText($resolved)
            foreach ($token in $forbidden) {
                $content | Should -Not -Match ([regex]::Escape($token))
            }
            $imports = @(
                [regex]::Matches(
                    $content,
                    "Import-Module \(Join-Path \`$PSScriptRoot '(?<name>[^']+)'\)"
                ) | ForEach-Object { $_.Groups['name'].Value }
            )
            $imports | Should -Be @(
                'PlanState.psm1', 'SecretGuard.psm1', 'DirectWorkflow.psm1'
            )
            $content | Should -Match "supportedKinds = @\('Intent', 'EpicIntent', 'Design', 'Decisions', 'Reviews', 'Learnings'\)"
            $content | Should -Match 'MaxCandidates = 3'
            $content | Should -Match '\(\?:phase-\[1-9\]\[0-9\]\*\|final\)\\\.md'
        }
    }

    It 'has no active retired machinery or elapsed agent kill path' {
        foreach ($relative in @(
                'schemas/review'
                'scripts/skalary/ReviewRun.psm1'
                'scripts/skalary/FleetDispatch.psm1'
                'scripts/skalary/Build-EvidenceReceipt.ps1'
                'scripts/skalary/Invoke-PhaseHarvest.ps1'
                'scripts/skalary/Repair-Plans.ps1'
                'docs/review-ledger'
                'tools/review-concerns.json'
            )) {
            Test-Path -LiteralPath (Join-Path $script:repoRoot $relative) | Should -BeFalse
        }
        $runtime = @(
            'plugins/autopilot/scripts/launch-host.ps1'
            'plugins/autopilot/scripts/launch-container.ps1'
            'plugins/autopilot/scripts/launch-sandbox.ps1'
            'plugins/autopilot/scripts/container-entrypoint.sh'
        ) | ForEach-Object { Get-Content -LiteralPath (Join-Path $script:repoRoot $_) -Raw }
        ($runtime -join "`n") | Should -Not -Match 'planTimeout|PHASE_TIMEOUT|timed out after|podman kill'
    }

    It 'runs one explicit finalization target after all-closed host and sandbox resumes' {
        $hostText = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/autopilot/scripts/launch-host.ps1'
        ) -Raw
        $sandboxText = Get-Content -LiteralPath (
            Join-Path $script:repoRoot 'plugins/autopilot/scripts/launch-sandbox.ps1'
        ) -Raw
        foreach ($text in @($hostText, $sandboxText)) {
            $text | Should -Match "(?s)Mode.*whole-plan.*finalization"
            $text | Should -Match 'Finalize completed plan'
            $text | Should -Match 'Do not execute checklist phases'
            $text | Should -Match 'do not duplicate an unchanged terminal review'
            $text | Should -Match 'phase .* only\. Do not run plan finalization'
            ([regex]::Matches($text, 'Finalize completed plan')).Count | Should -Be 1
        }
        $hostText | Should -Match ([regex]::Escape(
                "if (`$executionExitCode -eq 0 -and `$Mode -eq 'whole-plan')"
            ))
        $hostText | Should -Match 'Invoke-CopilotPhase -PhaseNumber 0 -Finalization'
        $tick = [char]96
        $sandboxGuard = 'if (' + $tick + '$runExitCode -eq 0 -and ''$Mode'' -in @(''whole-plan'', ''app-finalization''))'
        $sandboxText | Should -Match ([regex]::Escape($sandboxGuard))
    }
}
