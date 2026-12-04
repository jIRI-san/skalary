#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Automatic terminal feedback development evidence' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:gitExecutable = (Get-Command git -CommandType Application)[0].Source
        Import-Module (Join-Path $script:repo 'scripts\skalary\TerminalFeedback.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
        function Git([string]$Root, [string[]]$Arguments) {
            $output = @(& $script:gitExecutable -C $Root @Arguments 2>&1)
            if ($LASTEXITCODE) { throw "Fixture Git failed: $($output -join ' ')" }
            ($output -join "`n").Trim()
        }
        function Commit {
            Git $script:root @('add', '--', '.') | Out-Null
            Git $script:root @('commit', '-qm', 'fixture') | Out-Null
            Git $script:root @('rev-parse', 'HEAD')
        }
        function Grant([string]$TerminalOwner = 'implementation', [bool]$Enabled = $true) {
            [pscustomobject][ordered]@{ Enabled = $Enabled; ReadOnly = $true; Owner = 'parent'
                TerminalOwner = $TerminalOwner; Destination = 'authorized-analyzer'
                Artifacts = @([pscustomobject]@{ Repo = 'owner'; Path = 'plan.md' },
                    [pscustomobject]@{ Repo = 'owner'; Path = 'assets/coordination-run-1.jsonl' },
                    [pscustomobject]@{ Repo = 'owner'; Path = 'assets/intent.md' }) }
        }
        function Open-Journal($Grant) {
            Open-CiCoordinationJournal $script:set -RunId run-1 -WriterId parent -Identity $script:identity -Feedback $Grant
        }
        function Terminal([string]$Owner = 'implementation', [string]$Outcome = 'success', [switch]$Archive) {
            $script:journal = Open-Journal (Grant $Owner)
            Commit | Out-Null
            if ($Outcome -eq 'success') {
                Set-Content $script:planPath ((Get-Content $script:planPath -Raw).Replace('- [ ]', '- [x]')) -NoNewline
            }
            else { Set-Content (Join-Path $script:root 'product.txt') 'Partially accepted work before terminal failure.' }
            $script:source = Commit
            if ($Archive) {
                & (Join-Path $script:repo 'scripts\skalary\Archive-Plan.ps1') -Plan abc123 -RepoRoot $script:root | Out-Null
                Commit | Out-Null
                $script:journal = Open-Journal (Grant $Owner)
            }
            Add-CiJournalEvent $script:journal -EventId terminal-result -Kind terminal -Outcome $Outcome `
                -Reason 'Observed terminal fixture result.' -Reference @(
                    @{ Kind = 'commit'; Repo = 'owner'; Value = $script:source }
                ) | Out-Null
            $script:snapshot = Commit
            $script:arguments = @{ Journal = $script:journal; TerminalRevision = @{ owner = $script:source }
                ArtifactRevision = @{ owner = $script:snapshot }; WriterId = 'parent'
                Terminal = $(if ($Outcome -eq 'failure') { 'terminal-failure' }
                    elseif ($Owner -eq 'factory') { 'ready-for-human-merge' } else { 'complete' }) }
        }
        function Observation($Request, [string]$Status = 'accepted') {
            [pscustomobject]@{ Key = $Request.Key; Destination = $Request.Destination; Status = $Status }
        }
    }
    BeforeEach {
        $script:root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $script:folder = 'standalone-2026-01-01-abc123-fixture'
        $script:planDir = Join-Path $script:root "docs\implementation-plans\$script:folder"
        $assets = Join-Path $script:planDir 'assets'
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        $script:planPath = Join-Path $script:planDir 'plan.md'
        Set-Content $script:planPath @'
# abc123: Fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Assets

- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: Source

- [ ] 1.1 Source `S`
'@
        Set-Content (Join-Path $assets 'intent.md') @'
# Intent

## Goal
Scoped advisory feedback.
## Desired outcome
One assessment.
## Success signals
Terminal replay.
## Non-goals
Publication.
## Definition of done
Read-only advice.
'@
        Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries
Owner sends confined refs to the authorized session.

## Program flow

```mermaid
flowchart TD
  T[Terminal] --> A[Read-only advice]
```
'@
        Set-Content (Join-Path $assets 'requirements.md') "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Advice | one result | 1.1 |"
        Set-Content (Join-Path $assets 'risks.md') "# Risks`n`n| ID | Risk | Likelihood | Impact | Mitigation | Steps |`n|---|---|---|---|---|---|`n| RISK-1 | Replay | Low | Low | Same key | 1.1 |"
        Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n`n- No automatic edits."
        Set-Content (Join-Path $script:root '.gitattributes') '* text=auto eol=lf'
        Set-Content (Join-Path $script:root 'product.txt') 'Product source must never be exported.'
        Git $script:root @('init', '-q', '--initial-branch=main') | Out-Null
        Git $script:root @('config', 'user.name', 'Fixture') | Out-Null
        Git $script:root @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        & (Join-Path $script:repo 'scripts\skalary\Set-PlanStage.ps1') -PlanFile $script:planPath `
            -Stage drafted -ConfirmPlanningContext | Out-Null
        $base = Commit
        $script:set = New-CiRevisionSet -Owner owner -PlanReference abc123 `
            -Repository @(@{ Id = 'owner'; Root = $script:root; Branch = 'main'; Base = $base }) `
            -Slice @(@{ Id = 'source'; StepId = '1.1'; Repo = 'owner'; Dependencies = @()
                WritePath = @('product.txt'); InterfaceOwner = 'owner' }) -Verification 'test:Fixture.Source'
        $script:identity = [pscustomobject][ordered]@{ Runtime = 'app'; HostVersion = 'fixture'
            CliVersion = '1.0.99'; CliSha256 = '1' * 64; NativeRevision = 'a' * 40
            NativeCompanions = @('continue-implementation'); NativePayloadSha256 = '2' * 64; DockerImageId = '' }
        $script:sent = 0
    }
    It 'test:FactoryFeedback.TerminalReplay archives then returns one evidence-backed assessment and reconciles redelivery' {
        Terminal -Archive
        $dispatch = {
            param($request)
            $script:sent++
            $observation = Observation $request assessed
            $observation | Add-Member -NotePropertyName Assessment -NotePropertyValue ([pscustomobject]@{
                Conclusion = 'fix'; Cause = 'machinery'; Reason = 'Fixture identifies a repeatable machinery defect.'
                Evidence = @($request.Artifacts[1]); Proposal = 'Use the existing stable terminal key.'
                Replay = 'Replay the same terminal fixture twice and observe one send.'
            })
            $observation
        }
        $first = Invoke-CiTerminalFeedback @script:arguments -CanRead { $true } -Dispatch $dispatch `
            -Reconcile { param($request) Observation $request }
        $first.Status | Should -Be 'assessed'
        $first.DeliveryChanged | Should -BeFalse
        $first.Assessment.Cause | Should -Be 'machinery'
        (ConvertTo-Json $first.Request -Depth 10) | Should -Not -Match 'Product source|transcript|token'
        Commit | Out-Null
        $again = Invoke-CiTerminalFeedback @script:arguments -CanRead { $true } -Dispatch $dispatch
        $again.Key | Should -Be $first.Key
        $again.Status | Should -Be 'accepted'
        $script:sent | Should -Be 1
        @((Read-CiCoordinationJournal $script:journal) | Select-Object -Skip 1 | Where-Object Kind -EQ feedback).Count | Should -Be 3
        $bad = Observation $first.Request assessed
        $bad | Add-Member -NotePropertyName Assessment -NotePropertyValue ([pscustomobject]@{
            Conclusion = 'fix'; Cause = 'machinery'; Reason = 'Unjustified'; Evidence = @()
            Proposal = 'Change everything'; Replay = ''
        })
        { Invoke-CiTerminalFeedback @script:arguments -Observation $bad } | Should -Throw '*bounded evidence-backed*'
        $bad.Assessment = [pscustomobject]@{
            Conclusion = 'insufficient-evidence'; Cause = 'unknown'; Reason = ''
            Evidence = @(); Proposal = ''; Replay = ''
        }
        $baseBytes = [Text.Encoding]::UTF8.GetByteCount((ConvertTo-Json $bad.Assessment -Depth 10 -Compress))
        $bad.Assessment.Reason = 'x' * (16384 - $baseBytes)
        (Invoke-CiTerminalFeedback @script:arguments -Observation $bad).Status | Should -Be 'assessed'
        $bad.Assessment.Reason += 'x'
        { Invoke-CiTerminalFeedback @script:arguments -Observation $bad } | Should -Throw '*bounded evidence-backed*'
        $bad.Assessment.Reason = ([string][char]0x4E00) * 6000
        { Invoke-CiTerminalFeedback @script:arguments -Observation $bad } | Should -Throw '*bounded evidence-backed*'
    }
    It 'test:FactoryFeedback.TerminalReplay keeps uncertain session delivery pending and never resends after restart' {
        Terminal
        $dispatch = { param($request) $script:sent++; throw 'Simulated response lost after session admission.' }
        $first = Invoke-CiTerminalFeedback @script:arguments -CanRead { $true } -Dispatch $dispatch `
            -Reconcile { param($request) Observation $request unknown }
        $first.Status | Should -Be 'pending'
        Commit | Out-Null
        $script:journal = Open-Journal (Grant)
        $script:arguments.Journal = $script:journal
        $again = Invoke-CiTerminalFeedback @script:arguments -CanRead { $true } -Dispatch $dispatch `
            -Reconcile { param($request) Observation $request unavailable }
        $again.Status | Should -Be 'pending'
        $again.Key | Should -Be $first.Key
        $script:sent | Should -Be 1
        $reconciled = Invoke-CiTerminalFeedback @script:arguments -Observation (Observation $first.Request)
        $reconciled.Status | Should -Be 'accepted'
        $script:sent | Should -Be 1
        $reconciled.DeliveryChanged | Should -BeFalse
    }
    It 'test:FactoryFeedback.TerminalReplay exposes an actionable native prepare begin observe handoff without shell app emulation' {
        foreach ($assets in @('plugins\continue-implementation\skills\ci\assets', '.github\skills\ci\assets')) {
            foreach ($name in @('app-coordinator.md', 'container-coordinator.md')) {
                $guide = Join-Path $script:repo "$assets\$name"
                $link = [regex]::Match((Get-Content $guide -Raw), '\]\((?<target>[^)]+terminal-feedback\.md)\)')
                $link.Success | Should -BeTrue
                Test-Path -LiteralPath (Join-Path (Split-Path $guide -Parent) $link.Groups['target'].Value) |
                    Should -BeTrue
            }
        }
        Terminal -Outcome failure
        $pending = Invoke-CiTerminalFeedback @script:arguments
        $pending.Attempted | Should -BeFalse
        { Invoke-CiTerminalFeedback @script:arguments -BeginDispatch } | Should -Throw '*observed authorized read access*'
        $begin = Invoke-CiTerminalFeedback @script:arguments -BeginDispatch -ReadAccessVerified
        $begin.ReadyToSend | Should -BeTrue
        Commit | Out-Null
        (Invoke-CiTerminalFeedback @script:arguments -BeginDispatch -ReadAccessVerified).ReadyToSend | Should -BeFalse
        foreach ($cause in @('product', 'operator', 'unknown')) {
            $observation = Observation $begin.Request assessed
            $observation | Add-Member -NotePropertyName Assessment -NotePropertyValue ([pscustomobject]@{
                Conclusion = $(if ($cause -eq 'unknown') { 'insufficient-evidence' } else { 'no-change' })
                Cause = $cause; Reason = 'Evidence does not establish a machinery defect.'
                Evidence = @($begin.Request.Artifacts[0]); Proposal = ''; Replay = ''
            })
            $advice = Invoke-CiTerminalFeedback @script:arguments -Observation $observation
            $advice.Status | Should -Be 'assessed'
            $advice.Assessment.Cause | Should -Be $cause
        }
    }
    It 'test:FactoryFeedback.TerminalReplay suppresses factory implementation and pauses then notifies only pre-merge terminal' {
        Terminal -Owner factory
        $requestArgs = $script:arguments.Clone()
        foreach ($terminal in @('complete', 'pause', 'pending-ci')) {
            $requestArgs.Terminal = $terminal
            (Invoke-CiTerminalFeedback @requestArgs -CanRead { $true } -Dispatch { throw 'must not send' }).Status |
                Should -Be 'suppressed'
        }
        $ready = Invoke-CiTerminalFeedback @script:arguments -CallerStage factory -CanRead { $true } `
            -Dispatch { param($request) $script:sent++; Observation $request } `
            -Reconcile { param($request) Observation $request }
        $ready.Status | Should -Be 'accepted'
        $script:sent | Should -Be 1
        $requestArgs.Terminal = 'terminal-failure'
        $requestArgs.CallerStage = 'factory'
        { Invoke-CiTerminalFeedback @requestArgs } | Should -Throw '*key was reused*'
    }
    It 'test:FactoryFeedback.TerminalReplay suppresses implementation failure before one factory-owned failure assessment' {
        Terminal -Owner factory -Outcome failure
        (Invoke-CiTerminalFeedback @script:arguments).Status | Should -Be 'suppressed'
        (Invoke-CiTerminalFeedback @script:arguments -CallerStage implementation `
            -BeginDispatch -ReadAccessVerified).Status | Should -Be 'suppressed'
        @((Read-CiCoordinationJournal $script:journal) | Select-Object -Skip 1 |
            Where-Object Kind -EQ feedback).Count | Should -Be 0
        Add-CiJournalEvent $script:journal -EventId provider-terminal -Kind terminal -Outcome failure `
            -Reason 'Factory owner observed the committed implementation failure.' -Reference @(
                @{ Kind = 'commit'; Repo = 'owner'; Value = $script:source }
            ) | Out-Null
        $script:arguments.ArtifactRevision = @{ owner = (Commit) }
        $dispatch = {
            param($request)
            $script:sent++
            $script:factoryAdvice = Observation $request assessed
            $script:factoryAdvice | Add-Member -NotePropertyName Assessment -NotePropertyValue ([pscustomobject]@{
                Conclusion = 'no-change'; Cause = 'product'; Reason = 'Journal identifies product rather than machinery failure.'
                Evidence = @($request.Artifacts[1]); Proposal = ''; Replay = ''
            })
            $script:factoryAdvice
        }
        $transport = @{ CanRead = { $true }; Dispatch = $dispatch
            Reconcile = { param($request) $script:factoryAdvice } }
        $first = Invoke-CiTerminalFeedback @script:arguments -CallerStage factory @transport
        $first.Status | Should -Be 'assessed'
        $again = Invoke-CiTerminalFeedback @script:arguments -CallerStage factory @transport
        $again.Key | Should -Be $first.Key
        $again.Status | Should -Be 'assessed'
        $again.DeliveryChanged | Should -BeFalse
        (Invoke-CiTerminalFeedback @script:arguments -CallerStage implementation).Status | Should -Be 'suppressed'
        $script:sent | Should -Be 1
    }
    It 'test:FactoryFeedback.TerminalReplay refuses unauthorized artifacts and preserves pending on absent consumer or receiver access' {
        $bad = Grant
        $bad.Artifacts[0].Path = 'assets/../../product.txt'
        { Open-Journal $bad } | Should -Throw '*authorized owner plan*'
        $bad = Grant
        $bad.ReadOnly = $false
        { Open-Journal $bad } | Should -Throw '*read-only*'
        Terminal
        $pending = Invoke-CiTerminalFeedback @script:arguments -CanRead { $false } `
            -Dispatch { throw 'must not send' } -Reconcile { param($request) Observation $request }
        $pending.Status | Should -Be 'pending'
        $pending.Attempted | Should -BeFalse
        (Invoke-CiTerminalFeedback @script:arguments).Status | Should -Be 'pending'
        $requestArgs = $script:arguments.Clone()
        $requestArgs.ArtifactRevision = @{ owner = 'b' * 40 }
        { Invoke-CiTerminalFeedback @requestArgs -BeginDispatch -ReadAccessVerified } | Should -Throw '*key was reused*'
    }
    It 'test:FactoryFeedback.TerminalReplay leaves opt-out and nonterminal failure untouched' {
        $journal = Open-Journal (Grant -Enabled $false)
        (Invoke-CiTerminalFeedback -Journal $journal -WriterId parent -Terminal terminal-failure `
            -TerminalRevision @{} -ArtifactRevision @{}).Status | Should -Be 'opted-out'
        @((Read-CiCoordinationJournal $journal) | Select-Object -Skip 1 | Where-Object Kind -EQ feedback).Count | Should -Be 0
    }
    It 'test:FactoryFeedback.TerminalReplay repairs an older same-outcome snapshot before one <Mode> handoff' -ForEach @(
        @{ Mode = 'callback' }
        @{ Mode = 'native' }
    ) {
        Terminal -Outcome failure
        $script:arguments.TerminalRevision = @{ owner = $script:snapshot }
        Add-CiJournalEvent $script:journal -EventId shell-terminal -Kind terminal -Outcome failure `
            -Reason 'Observed shell terminal failure after committed worker progress.' -Reference @(
                @{ Kind = 'commit'; Repo = 'owner'; Value = $script:snapshot }
            ) | Out-Null
        $correctSnapshot = Commit
        $transport = if ($Mode -eq 'callback') {
            @{ CanRead = { $true }; Dispatch = { param($request) $script:sent++; Observation $request }
                Reconcile = { param($request) Observation $request } }
        } else { @{} }
        { Invoke-CiTerminalFeedback @script:arguments @transport } |
            Should -Throw '*snapshot does not contain this observed terminal journal*'
        $script:sent | Should -Be 0
        @((Read-CiCoordinationJournal $script:journal) | Select-Object -Skip 1 |
            Where-Object Kind -EQ feedback).Count | Should -Be 0
        $script:arguments.ArtifactRevision = @{ owner = $correctSnapshot }
        $corrected = Invoke-CiTerminalFeedback @script:arguments @transport
        if ($Mode -eq 'native') {
            $corrected.Status | Should -Be 'pending'
            $corrected.Attempted | Should -BeFalse
            $begin = Invoke-CiTerminalFeedback @script:arguments -BeginDispatch -ReadAccessVerified
            $begin.ReadyToSend | Should -BeTrue
            Commit | Out-Null
            $script:sent++
            (Invoke-CiTerminalFeedback @script:arguments -Observation (Observation $begin.Request)).Status |
                Should -Be 'accepted'
        } else { $corrected.Status | Should -Be 'accepted' }
        $duplicate = Invoke-CiTerminalFeedback @script:arguments @transport
        $duplicate.Key | Should -Be $corrected.Key
        $duplicate.Status | Should -Be 'accepted'
        $script:sent | Should -Be 1
        $script:arguments.ArtifactRevision = @{ owner = $script:snapshot }
        { Invoke-CiTerminalFeedback @script:arguments @transport } | Should -Throw '*key was reused*'
    }
}
