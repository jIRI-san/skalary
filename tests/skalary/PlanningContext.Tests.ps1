#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Confirmed planning criteria' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:setStage = Join-Path $script:repoRoot 'scripts/skalary/Set-PlanStage.ps1'
        $script:getState = Join-Path $script:repoRoot 'scripts/skalary/Get-PlanState.ps1'
        $script:roots = [System.Collections.Generic.List[string]]::new()

        function New-PlanningRepo {
            $root = Join-Path $script:repoRoot ('tests\.planning-context-' + [guid]::NewGuid().ToString('N'))
            $script:roots.Add($root)
            $planDir = Join-Path $root 'docs\implementation-plans\standalone-2026-08-28-abcdef-sample'
            $assets = Join-Path $planDir 'assets'
            New-Item -ItemType Directory -Path $assets -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $planDir 'plan.md') -Encoding utf8NoBOM -Value @'
# abcdef: Sample
<!-- plan-id: abcdef -->
<!-- cip-stage: scaffolded -->
<!-- planning-confirmed: pending -->

## Phase 1: MVP

- [ ] 1.1 Deliver the usable path (REQ-1, RISK-1) `S`
'@
            Set-Content -LiteralPath (Join-Path $assets 'intent.md') -Encoding utf8NoBOM -Value @'
# Intent
## Goal
Deliver a usable path.
## Desired outcome
The path works end to end.
## Success signals
- A focused test passes.
## Non-goals
- Broader redesign.
## Definition of done
- The complete path is available.
'@
            Set-Content -LiteralPath (Join-Path $assets 'design.md') -Encoding utf8NoBOM -Value @'
# Approved Design
## Components and boundaries
- The planner owns confirmation.
## Program flow
```mermaid
flowchart TD
    A[Interview] --> B[Draft]
```
'@
            Set-Content -LiteralPath (Join-Path $assets 'requirements.md') -Encoding utf8NoBOM -Value @'
# Requirements
| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Deliver | `test:sample` | 1.1 |
'@
            Set-Content -LiteralPath (Join-Path $assets 'risks.md') -Encoding utf8NoBOM -Value @'
# Risks
| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Drift | Low | Medium | Confirm | 1.1 |
'@
            Set-Content -LiteralPath (Join-Path $assets 'decisions.md') -Encoding utf8NoBOM `
                -Value "# Decisions`n`n- Use one marker."
            Set-Content -LiteralPath (Join-Path $assets 'references.md') -Encoding utf8NoBOM `
                -Value "# References`n`n- Existing workflow."
            [pscustomobject]@{ Root = $root; PlanDir = $planDir; PlanFile = Join-Path $planDir 'plan.md' }
        }

    }

    AfterEach {
        foreach ($root in @($script:roots)) {
            Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
        }
        $script:roots.Clear()
    }

    It 'confirms and invalidates each protected criteria file independently' {
        foreach ($name in @('intent.md', 'requirements.md', 'risks.md', 'decisions.md')) {
            $fixture = New-PlanningRepo
            & $script:setStage -PlanFile $fixture.PlanFile -Stage scaffolded `
                -ConfirmPlanningContext | Out-Null
            $state = (& $script:getState -Reference abcdef -RepoRoot $fixture.Root -Json `
                    -HasUncommittedChanges:$false) | ConvertFrom-Json
            $state.PlanningContext.Status | Should -Be 'confirmed'

            Add-Content -LiteralPath (Join-Path $fixture.PlanDir "assets\$name") `
                -Value "`nChanged protected criteria."
            $state = (& $script:getState -Reference abcdef -RepoRoot $fixture.Root -Json `
                    -HasUncommittedChanges:$false) | ConvertFrom-Json
            $state.PlanningContext.Status | Should -Be 'stale' -Because "$name is protected"
            { & $script:setStage -PlanFile $fixture.PlanFile -Stage drafted } |
                Should -Throw '*stale*'
        }
    }

    It 'does not treat implementation design detail as confirmed execution criteria' {
        $fixture = New-PlanningRepo
        & $script:setStage -PlanFile $fixture.PlanFile -Stage scaffolded `
            -ConfirmPlanningContext | Out-Null
        Add-Content -LiteralPath (Join-Path $fixture.PlanDir 'assets\design.md') `
            -Value "`nAdditional design detail."
        $state = (& $script:getState -Reference abcdef -RepoRoot $fixture.Root -Json `
                -HasUncommittedChanges:$false) | ConvertFrom-Json
        $state.PlanningContext.Status | Should -Be 'confirmed'
    }
}

Describe 'Confirmed requirement dispositions in real Git plans' {
    BeforeAll {
        $script:source = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:source 'scripts\skalary\CoordinationJournal.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:source 'scripts\skalary\CiCoordination.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:source 'scripts\skalary\DirectWorkflow.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:source 'scripts\skalary\PlanState.psm1') -Force -DisableNameChecking
        function Invoke-AgreementGit([string[]]$Arguments) {
            $output = @(& git -C $script:agreementRoot @Arguments 2>&1)
            if ($LASTEXITCODE -ne 0) { throw "Agreement fixture Git failed: $($output -join ' ')" }
            ($output -join "`n").Trim()
        }
        function Save-AgreementFixture {
            Invoke-AgreementGit @('add', '--', 'docs') | Out-Null
            Invoke-AgreementGit @('commit', '-qm', 'fixture') | Out-Null
            Invoke-AgreementGit @('rev-parse', 'HEAD')
        }
        function New-AgreementFixture([switch]$Shared, [switch]$Dependent, [switch]$Legacy,
            [switch]$Finalization, [switch]$Human, [switch]$NoJournal, [string]$Priority = 'Should') {
            $script:agreementRoot = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $dir = Join-Path $script:agreementRoot 'docs\implementation-plans\standalone-2026-01-01-abc123-agreement'
            $assets = Join-Path $dir 'assets'
            New-Item -ItemType Directory $assets -Force | Out-Null
            $script:agreementPlan = Join-Path $dir 'plan.md'
            $script:omission = 'Omitted: No realtime enhancement; delayed status remains available.'
            $script:alternative = 'Alternative: Delayed status meets the caller contract via `test:delayed`.'
            $acceptance = 'Delivered: Realtime status via `test:realtime`.<br>' + $script:alternative + '<br>' + $script:omission
            if ($Legacy) { $acceptance = '`test:realtime`'; $Priority = '' }
            $requirements = @(
                '# Requirements'
                '| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |'
                '|---|---|---|---|---|'
                "| REQ-1 | Status enhancement | $acceptance | 1.1 | $Priority |"
            )
            $steps = @('- [ ] 1.1 Status (REQ-1) `S`')
            if ($Shared) {
                $steps[0] = '- [ ] 1.1 Status and baseline (REQ-1, REQ-2) `S`'
                $requirements += '| REQ-2 | Baseline | Delivered: Baseline via `test:baseline`. | 1.1 | Must |'
            }
            if ($Dependent) {
                $steps += '- [ ] 1.2 Required caller (REQ-2) [after: 1.1] `S`'
                $requirements += '| REQ-2 | Caller | Delivered: Caller contract via `test:caller`. | 1.2 | Must |'
            }
            if ($Human) { $steps[0] = $steps[0].Replace('Status', 'Status @human') }
            if ($Finalization) { $steps = @($steps | ForEach-Object { $_.Replace('- [ ]', '- [x]') }) }
            Set-Content $script:agreementPlan (@(
                    '# abc123: Agreement'
                    '<!-- plan-id: abc123 -->'
                    '<!-- cip-stage: drafted -->'
                    "<!-- planning-confirmed: sha256:$('a' * 64) -->"
                    '## Phase 1: Deliver'
                ) + $steps)
            Set-Content (Join-Path $assets 'requirements.md') $requirements
            Set-Content (Join-Path $assets 'intent.md') '# Preserve confirmed outcomes.'
            Set-Content (Join-Path $assets 'risks.md') "# Risks`n| ID | Risk |`n|---|---|`n| RISK-1 | False completion |"
            Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n- Use explicit branches and priority owners."
            Invoke-AgreementGit @('init', '-q', '--initial-branch=main') | Out-Null
            Invoke-AgreementGit @('config', 'core.fsmonitor', 'false') | Out-Null
            Invoke-AgreementGit @('config', 'user.name', 'Fixture') | Out-Null
            Invoke-AgreementGit @('config', 'user.email', 'fixture@example.invalid') | Out-Null
            $base = Save-AgreementFixture
            $script:agreementRepos = @(@{ Id = 'owner'; Root = $script:agreementRoot; Branch = 'main'; Base = $base })
            $script:agreementSlices = @(@{
                    Id = 'status'; StepId = '1.1'; Repo = 'owner'; InterfaceOwner = 'owner'
                    Dependencies = @(); WritePath = @('status.txt'); Verification = @('test:realtime')
                })
            if ($Dependent) {
                $script:agreementSlices += @{
                    Id = 'caller'; StepId = '1.2'; Repo = 'owner'; InterfaceOwner = 'owner'
                    Dependencies = @('status'); WritePath = @('caller.txt'); Verification = @('test:caller')
                }
            }
            $declaration = if ($Finalization) { @{ FinalizationOnly = $true; RunId = 'agreement' } }
                else { @{ Slice = $script:agreementSlices } }
            $script:agreementSet = New-CiRevisionSet -Owner owner -PlanReference abc123 `
                -Repository $script:agreementRepos -Verification 'test:realtime' @declaration
            $script:agreementIdentity = [pscustomobject]@{
                Runtime = if ($Finalization) { 'app' } else { 'container' }; HostVersion = 'fixture'; CliVersion = 'fixture'
                CliSha256 = '1' * 64; NativeRevision = $base; NativeCompanions = @('continue-implementation')
                NativePayloadSha256 = '2' * 64; DockerImageId = if ($Finalization) { '' } else { 'sha256:' + ('3' * 64) }
            }
            $script:agreementJournal = $null
            if (-not $NoJournal) {
                $script:agreementJournal = Open-CiCoordinationJournal -RevisionSet $script:agreementSet `
                    -RunId agreement -WriterId coordinator -Identity $script:agreementIdentity
            }
        }
        function New-Disposition([string]$Outcome = 'omitted', [string]$Role = 'orchestrator') {
            [pscustomobject][ordered]@{
                RequirementId = 'REQ-1'; StepId = '1.1'; Outcome = $Outcome; Role = $Role
                Branch = if ($Outcome -eq 'omitted') { $script:omission } else { $script:alternative }
                Reason = 'Keep the agreed simpler outcome.'; Consequence = 'No realtime enhancement delivered.'
            }
        }
        function Record-Disposition($Decision, [string]$Id = 'status-choice', [string]$Slice = 'status') {
            Add-CiJournalEvent -Journal $script:agreementJournal -EventId $Id -Kind decision -Outcome success `
                -SliceId $Slice -Reason 'Confirmed branch chosen; not functional evidence.' -RequirementDisposition $Decision
        }
        function Close-AgreementSteps {
            Set-Content $script:agreementPlan ((Get-Content $script:agreementPlan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
        }
    }

    It 'test:agreement-dispositions resolves authorized omission separately from failed and missing functional evidence across resume' {
        New-AgreementFixture
        Record-Disposition (New-Disposition) | Out-Null
        Close-AgreementSteps
        Save-AgreementFixture | Out-Null
        $resumed = Open-CiCoordinationJournal -RevisionSet $script:agreementSet -Resume `
            -RunId agreement -WriterId coordinator -Identity $script:agreementIdentity
        $completion = Get-CiRequirementCompletion -Journal $resumed -TestResult @{ realtime = $false }
        $completion.IsComplete | Should -BeTrue
        $completion.Omitted.Count | Should -Be 1
        $completion.Delivered.Count | Should -Be 0
        $completion.Alternative.Count | Should -Be 0
        @($completion.Evidence | Where-Object Status -EQ failed).Count | Should -Be 2
    }

    It 'test:agreement-dispositions preserves route ownership and archive readability without a second App record' {
        New-AgreementFixture
        $script:agreementIdentity.Runtime = 'app'; $script:agreementIdentity.DockerImageId = ''
        $script:agreementJournal = Open-CiCoordinationJournal -RevisionSet $script:agreementSet `
            -RunId ordinary-app -WriterId coordinator -Identity $script:agreementIdentity
        { Record-Disposition (New-Disposition) } | Should -Throw '*unattended-decissions.md*'
        $record = Join-Path (Split-Path $script:agreementPlan) 'assets\unattended-decissions.md'
        Set-Content $record ("# Existing App decisions`n" + '```requirement-disposition' + "`n" +
            ((New-Disposition) | ConvertTo-Json) + "`n" + '```')
        Close-AgreementSteps
        { & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 -RepoRoot $script:agreementRoot } |
            Should -Throw '*Unresolved requirement*'
        $archived = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $script:agreementJournal
        $archived.Status | Should -Be archived
        $script:agreementJournal.Path = Join-Path $archived.Path 'assets\coordination-ordinary-app.jsonl'
        $script:agreementJournal.Context = New-PlanConfinementContext -PlanDir $archived.Path -RepoRoot $script:agreementRoot
        Save-AgreementFixture | Out-Null
        @(Get-CiRequirementDisposition -Journal $script:agreementJournal).Count | Should -Be 1
    }

    It 'test:agreement-app-recovery archives a journal-free completed App plan through a new finalization journal' {
        New-AgreementFixture -Finalization -Human -Shared
        $script:agreementJournal.Header.FinalizationOnly | Should -BeTrue
        $script:agreementJournal.Header.Slices.Count | Should -Be 0
        $record = Join-Path (Split-Path $script:agreementPlan) 'assets\unattended-decissions.md'
        { & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $script:agreementJournal -TestResult @{ delayed = $true } } |
            Should -Throw '*Unresolved requirement*'
        Set-Content $record ("# Existing App decisions`n" + '```requirement-disposition' + "`n" +
            ((New-Disposition -Outcome alternative) | ConvertTo-Json) + "`n" + '```')
        (Get-CiRequirementCompletion -Journal $script:agreementJournal `
            -TestResult @{ delayed = $true; baseline = $true }).IsComplete | Should -BeFalse
        $baseline = New-Disposition
        $baseline.RequirementId = 'REQ-2'; $baseline.Outcome = 'delivered'
        $baseline.Branch = 'Delivered: Baseline via `test:baseline`.'
        Add-Content $record ('```requirement-disposition' + "`n" + ($baseline | ConvertTo-Json) + "`n" + '```')
        # Recovery decisions are reconciled before the clean finalization admission.
        Save-AgreementFixture | Out-Null
        $script:agreementRepos[0].Base = Invoke-AgreementGit @('rev-parse', 'HEAD')
        $set = New-CiRevisionSet -FinalizationOnly -RunId recovered -Owner owner -PlanReference abc123 `
            -Repository $script:agreementRepos -Verification 'test:delayed'
        $journal = Open-CiCoordinationJournal -RevisionSet $set -RunId recovered `
            -WriterId coordinator -Identity $script:agreementIdentity
        $history = [IO.File]::ReadAllBytes($script:agreementJournal.Path)
        { & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $journal } | Should -Throw '*Unresolved requirement*'
        $preview = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $journal -TestResult @{ delayed = $true; baseline = $true } -WhatIf
        $preview.Status | Should -Be what-if
        $archived = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $journal -TestResult @{ delayed = $true; baseline = $true }
        $archived.Status | Should -Be archived
        [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $archived.Path 'assets\coordination-agreement.jsonl'))) |
            Should -Be ([Convert]::ToBase64String($history))
        $journal.Context = New-PlanConfinementContext -PlanDir $archived.Path -RepoRoot $script:agreementRoot
        $journal.Path = Join-Path $archived.Path 'assets\coordination-recovered.jsonl'
        @(Read-CiCoordinationJournal -Journal $journal -ReadOnly | Select-Object -Skip 1 |
            Where-Object Kind -In dispatch, integrate).Count | Should -Be 0
    }

    It 'test:agreement-app-recovery retains branch, baseline and human approval checks without implementation slices' {
        New-AgreementFixture -Finalization -Human
        $metadata = Get-PlanMetadata -Path $script:agreementPlan -RepoRoot $script:agreementRoot
        $choice = New-Disposition -Outcome alternative
        Test-PlanRequirementDisposition -Metadata $metadata -Disposition $choice | Should -Not -BeNullOrEmpty
        { Test-PlanRequirementDisposition -Metadata $metadata -Disposition (New-Disposition) } |
            Should -Throw '*human gate*'
        $record = Join-Path (Split-Path $script:agreementPlan) 'assets\unattended-decissions.md'
        $choice.StepId = '1.9'
        Set-Content $record ('```requirement-disposition' + "`n" + ($choice | ConvertTo-Json) + "`n" + '```')
        { Get-CiRequirementDisposition -Journal $script:agreementJournal } | Should -Throw '*mapped requirement and step*'
        $choice.StepId = '1.1'
        Set-Content $record ('```requirement-disposition' + "`n" + ($choice | ConvertTo-Json) + "`n" + '```')
        Set-Content $script:agreementPlan ((Get-Content $script:agreementPlan -Raw).Replace('- [x]', '- [ ]')) -NoNewline
        { Get-CiRequirementDisposition -Journal $script:agreementJournal } | Should -Throw '*human gate*'
        Close-AgreementSteps
        $choice.Branch = 'Alternative: Never confirmed.'
        Set-Content $record ('```requirement-disposition' + "`n" + ($choice | ConvertTo-Json) + "`n" + '```')
        { Get-CiRequirementDisposition -Journal $script:agreementJournal } | Should -Throw '*exact confirmed branch*'
        Add-Content (Join-Path (Split-Path $script:agreementPlan) 'assets\requirements.md') 'Changed criteria.'
        { Get-CiRequirementDisposition -Journal $script:agreementJournal } | Should -Throw '*Confirmed requirements differs*'
    }

    It 'test:journal-advisory archives with current choices and evidence without creating a journal or finalization run' {
        New-AgreementFixture -NoJournal
        Close-AgreementSteps
        $choice = New-Disposition -Outcome alternative
        { & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Disposition $choice } | Should -Throw '*Unresolved requirement*'
        $preview = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Disposition $choice -TestResult @{ delayed = $true } -WhatIf
        $preview.Status | Should -Be what-if
        Test-Path $script:agreementPlan | Should -BeTrue
        $archived = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Disposition $choice -TestResult @{ delayed = $true }
        $archived.Status | Should -Be archived
        @(Get-ChildItem (Join-Path $archived.Path 'assets') -Filter 'coordination-*.jsonl').Count | Should -Be 0
    }

    It 'test:journal-advisory warns on unusable history without blocking current proof or changing the damaged log' {
        New-AgreementFixture
        Close-AgreementSteps
        [IO.File]::AppendAllText($script:agreementJournal.Path, 'interrupted')
        $bytes = [IO.File]::ReadAllBytes($script:agreementJournal.Path)
        $completion = Get-CiRequirementCompletion -RepoRoot $script:agreementRoot -PlanReference abc123 `
            -Journal $script:agreementJournal -TestResult @{ delayed = $true } -WarningVariable logWarnings
        $completion.IsComplete | Should -BeFalse
        "$logWarnings" | Should -Match 'Journal choices unavailable'
        $choice = New-Disposition -Outcome alternative
        $completion = Get-CiRequirementCompletion -RepoRoot $script:agreementRoot -PlanReference abc123 `
            -Journal $script:agreementJournal -Disposition $choice -TestResult @{ delayed = $true }
        $completion.IsComplete | Should -BeTrue
        $archived = & (Join-Path $script:source 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 `
            -RepoRoot $script:agreementRoot -Journal $script:agreementJournal `
            -Disposition $choice -TestResult @{ delayed = $true }
        $archived.Status | Should -Be archived
        [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $archived.Path 'assets\coordination-agreement.jsonl'))) |
            Should -Be ([Convert]::ToBase64String($bytes))
    }

    It 'test:journal-advisory dispatches from current prerequisite proof without journal bookkeeping' {
        New-AgreementFixture -Dependent -NoJournal
        Set-Content $script:agreementPlan ((Get-Content $script:agreementPlan -Raw).Replace('- [ ] 1.1', '- [x] 1.1')) -NoNewline
        $script:agreementSet.Accepted = @([pscustomobject]@{ SliceId = 'status' })
        $choice = New-Disposition -Outcome alternative
        @(Get-CiReadySlice -RevisionSet $script:agreementSet -Disposition $choice).Count | Should -Be 0
        @(Get-CiReadySlice -RevisionSet $script:agreementSet -Disposition (New-Disposition) `
            -TestResult @{ delayed = $true }).Count | Should -Be 0
        @(Get-CiReadySlice -RevisionSet $script:agreementSet -Disposition $choice `
            -TestResult @{ delayed = $true }).Id | Should -Be @('caller')
        Add-Content (Join-Path (Split-Path $script:agreementPlan) 'assets\requirements.md') 'Changed criteria.'
        { Get-CiReadySlice -RevisionSet $script:agreementSet -Disposition $choice `
            -TestResult @{ delayed = $true } } | Should -Throw '*Confirmed requirements differs*'
    }

    It 'test:agreement-dispositions refuses wrong owner, unconfirmed branch, wrong mapping, missing reason and human gates' {
        New-AgreementFixture
        { Record-Disposition (New-Disposition -Role implementor) } | Should -Throw '*orchestrator*'
        $choice = New-Disposition
        $choice.Branch = 'Omitted: Something never confirmed.'
        { Record-Disposition $choice } | Should -Throw '*exact confirmed branch*'
        $choice = New-Disposition
        $choice.StepId = '1.9'
        { Record-Disposition $choice } | Should -Throw '*slice step*'
        $choice = New-Disposition
        $choice.Reason = ''
        { Record-Disposition $choice } | Should -Throw '*nonempty metadata*'
        Set-Content $script:agreementPlan ((Get-Content $script:agreementPlan -Raw).Replace('Status (REQ-1)', 'Status @human (REQ-1)')) -NoNewline
        { Record-Disposition (New-Disposition) } | Should -Throw '*human gate*'
    }

    It 'test:agreement-dispositions refuses Must omission even when the asserted deciding role is operator' {
        New-AgreementFixture -Priority Must
        { Record-Disposition (New-Disposition -Role operator) } | Should -Throw '*Must omission*'
    }

    It 'test:agreement-dispositions resolves every shared-step requirement and never treats failed branch proof as an omission' {
        New-AgreementFixture -Shared -Priority Could
        Record-Disposition (New-Disposition -Role implementor) | Out-Null
        Close-AgreementSteps
        $completion = Get-CiRequirementCompletion -Journal $script:agreementJournal -TestResult @{ baseline = $true }
        $completion.IsComplete | Should -BeFalse
        $choice = New-Disposition
        $choice.RequirementId = 'REQ-2'; $choice.Outcome = 'delivered'; $choice.Role = 'implementor'
        $choice.Branch = 'Delivered: Baseline via `test:baseline`.'
        Record-Disposition $choice -Id baseline-choice | Out-Null
        (Get-CiRequirementCompletion -Journal $script:agreementJournal).IsComplete | Should -BeFalse
        (Get-CiRequirementCompletion -Journal $script:agreementJournal -TestResult @{ baseline = $true }).IsComplete | Should -BeTrue
        Add-Content (Join-Path (Split-Path $script:agreementPlan) 'assets\requirements.md') 'Changed criteria.'
        { Get-CiRequirementCompletion -Journal $script:agreementJournal } | Should -Throw '*Confirmed requirements differs*'
    }

    foreach ($scenario in @(
            @{ Case = 'omitted-prerequisite'; Outcome = 'omitted'; Proof = @{ caller = $true }; Complete = $false }
            @{ Case = 'unproved-alternative'; Outcome = 'alternative'; Proof = @{ caller = $true }; Complete = $false }
            @{ Case = 'proved-alternative'; Outcome = 'alternative'; Proof = @{ caller = $true; delayed = $true }; Complete = $true }
        )) {
        It "test:agreement-dispositions resolves Must dependency for $($scenario.Case)" -ForEach @($scenario) {
            New-AgreementFixture -Dependent
            Record-Disposition (New-Disposition -Outcome $Outcome) | Out-Null
            $choice = New-Disposition
            $choice.RequirementId = 'REQ-2'; $choice.StepId = '1.2'; $choice.Outcome = 'delivered'; $choice.Role = 'implementor'
            $choice.Branch = 'Delivered: Caller contract via `test:caller`.'
            Record-Disposition $choice -Id caller-choice -Slice caller | Out-Null
            Close-AgreementSteps
            $completion = Get-CiRequirementCompletion -Journal $script:agreementJournal -TestResult $Proof
            $completion.IsComplete | Should -Be $Complete
            if ($Complete) {
                $completion.Delivered.Count | Should -Be 1
                $completion.Alternative.Count | Should -Be 1
                $completion.Omitted.Count | Should -Be 0
            }
            else {
                $completion.Delivered.Count | Should -Be 0
                ($completion.Unresolved | Where-Object RequirementId -EQ 'REQ-2').BlockedBy | Should -Be @('1.1')
            }
            ($completion.Evidence | Where-Object Marker -EQ 'test:realtime').Status | Should -Be failed
        }
    }

    foreach ($scenario in @(
            @{ Case = 'omitted-prerequisite'; Outcome = 'omitted'; Proof = @{}; Ready = $false }
            @{ Case = 'unproved-alternative'; Outcome = 'alternative'; Proof = @{}; Ready = $false }
            @{ Case = 'proved-alternative'; Outcome = 'alternative'; Proof = @{ delayed = $true }; Ready = $true }
        )) {
        It "test:agreement-dispositions gates dependent dispatch for $($scenario.Case)" -ForEach @($scenario) {
            New-AgreementFixture -Dependent
            Record-Disposition (New-Disposition -Outcome $Outcome) | Out-Null
            Set-Content $script:agreementPlan ((Get-Content $script:agreementPlan -Raw).Replace('- [ ] 1.1', '- [x] 1.1')) -NoNewline
            $script:agreementSet.Accepted = @([pscustomobject]@{ SliceId = 'status' })
            $readySlices = @(Get-CiReadySlice -RevisionSet $script:agreementSet -Journal $script:agreementJournal -TestResult $Proof)
            if ($Ready) { $readySlices.Id | Should -Be @('caller') }
            else { $readySlices.Count | Should -Be 0 }
        }
    }

    It 'test:AppCi.CheckpointIntervention keeps an App omission distinct from missing proof and legacy authority' {
        New-AgreementFixture
        $script:agreementIdentity.Runtime = 'app'; $script:agreementIdentity.DockerImageId = ''
        $script:agreementJournal = Open-CiCoordinationJournal -RevisionSet $script:agreementSet `
            -RunId ordinary-app -WriterId coordinator -Identity $script:agreementIdentity
        $record = Join-Path (Split-Path $script:agreementPlan) 'assets\unattended-decissions.md'
        Set-Content $record ("# Existing App decisions`n" + '```requirement-disposition' + "`n" +
            ((New-Disposition) | ConvertTo-Json) + "`n" + '```')
        Close-AgreementSteps
        $completion = Get-CiRequirementCompletion -Journal $script:agreementJournal -TestResult @{ realtime = $false }
        $completion.Omitted.Count | Should -Be 1
        $completion.Delivered.Count | Should -Be 0
        $completion.IsComplete | Should -BeTrue
        @($completion.Evidence | Where-Object Status -EQ failed).Count | Should -BeGreaterThan 0

        New-AgreementFixture -Legacy
        { Record-Disposition (New-Disposition) } | Should -Throw '*no disposition authority*'
        Close-AgreementSteps
        (Get-CiRequirementCompletion -Journal $script:agreementJournal).IsComplete | Should -BeFalse
    }

    It 'test:agreement-compatibility keeps unclassified plans strict without inferring optional authority' {
        New-AgreementFixture -Legacy
        { Record-Disposition (New-Disposition) } | Should -Throw '*no disposition authority*'
        Close-AgreementSteps
        (Get-CiRequirementCompletion -Journal $script:agreementJournal).IsComplete | Should -BeFalse
        (Get-CiRequirementCompletion -Journal $script:agreementJournal -TestResult @{ realtime = $true }).IsComplete | Should -BeTrue
        @(Invoke-DirectEvidence -RepoRoot $script:agreementRoot -Marker test:missing)[0].Status | Should -Be failed
        { Invoke-DirectEvidence -RepoRoot $script:agreementRoot -Marker waiver:optional } | Should -Throw '*Unsupported*'
    }
}
