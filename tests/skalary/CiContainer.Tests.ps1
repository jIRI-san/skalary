#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Whole-container CI development evidence' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiContainer.psm1') -Force -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\PlanState.psm1') -DisableNameChecking
        $script:gitExecutable = (Get-Command git -CommandType Application)[0].Source
        function Invoke-FixtureGit([string]$Root, [string[]]$Argument) {
            $output = @(& $script:gitExecutable -c core.fsmonitor=false -C $Root @Argument 2>&1)
            if ($LASTEXITCODE -ne 0) { throw "Fixture Git failed: $($output -join ' ')" }
            ($output -join "`n").Trim()
        }
        function Commit([string]$Root) {
            Invoke-FixtureGit $Root @('add', '--', '.') | Out-Null
            Invoke-FixtureGit $Root @('commit', '-qm', 'fixture') | Out-Null
            Invoke-FixtureGit $Root @('rev-parse', 'HEAD')
        }
        function Copy-Object($Value) { ConvertTo-Json $Value -Depth 40 | ConvertFrom-Json }
        function Identity {
            [pscustomobject][ordered]@{ Runtime = 'container'; HostVersion = 'fixture'
                CliVersion = '1.0.99-2'; CliSha256 = '1' * 64
                NativeRevision = 'a' * 40; NativeCompanions = @('autopilot', 'continue-implementation')
                NativePayloadSha256 = '2' * 64; DockerImageId = 'sha256:' + ('3' * 64) }
        }
        function Invoke-CiContainerReturnLifecycle {
            param(
                [string]$Segment,
                [string]$TestDrivePath,
                [string]$RepoRoot,
                [string]$GitExecutable
            )
            Import-Module (Join-Path $RepoRoot 'scripts\skalary\CiContainer.psm1') -Force -DisableNameChecking
            Import-Module (Join-Path $RepoRoot 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
            Import-Module (Join-Path $RepoRoot 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
            Import-Module (Join-Path $RepoRoot 'scripts\skalary\PlanState.psm1') -DisableNameChecking
            function Invoke-FixtureGit([string]$Root, [string[]]$Argument) {
                $output = @(& $GitExecutable -c core.fsmonitor=false -C $Root @Argument 2>&1)
                if ($LASTEXITCODE -ne 0) { throw "Fixture Git failed: $($output -join ' ')" }
                ($output -join "`n").Trim()
            }
            function Commit([string]$Root) {
                Invoke-FixtureGit $Root @('add', '--', '.') | Out-Null
                Invoke-FixtureGit $Root @('commit', '-qm', 'fixture') | Out-Null
                Invoke-FixtureGit $Root @('rev-parse', 'HEAD')
            }
            function Copy-Object($Value) { ConvertTo-Json $Value -Depth 40 | ConvertFrom-Json }
            function Identity {
                [pscustomobject][ordered]@{ Runtime = 'container'; HostVersion = 'fixture'
                    CliVersion = '1.0.99-2'; CliSha256 = '1' * 64
                    NativeRevision = 'a' * 40; NativeCompanions = @('autopilot', 'continue-implementation')
                    NativePayloadSha256 = '2' * 64; DockerImageId = 'sha256:' + ('3' * 64) }
            }
            $hostRoot = Join-Path $TestDrivePath "host-$Segment"
            $workerRoot = Join-Path $TestDrivePath "container-return-$Segment"
            $folder = 'standalone-2026-01-01-abc123-fixture'
            $planDir = Join-Path $hostRoot "docs\implementation-plans\$folder"
            $assets = Join-Path $planDir 'assets'
            New-Item -ItemType Directory -Path $assets -Force | Out-Null
            $planPath = Join-Path $planDir 'plan.md'
            Set-Content $planPath @'
# abc123: Fixture
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Assets

- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: First source

- [ ] 1.1 First `S`
- [x] 1.2 Approved @human `S`

## Phase 2: Dependent source

- [ ] 2.1 Second [after: 1.1] `S`
'@
            Set-Content (Join-Path $assets 'intent.md') @'
# Intent

## Goal
Complete two phases.
## Desired outcome
Reviewed source.
## Success signals
Current source check.
## Non-goals
Publication.
## Definition of done
Archive after live review.
'@
            Set-Content (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

Parent owns exact source and checks; host consumes the bound result without executing source.

## Program flow

```mermaid
flowchart TD
  A[First phase] --> B[Second phase] --> R[Live review] --> H[Host verification]
```
'@
            Set-Content (Join-Path $assets 'requirements.md') "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Source | current source | 1.1, 2.1 |"
            Set-Content (Join-Path $assets 'risks.md') "# Risks`n`n| ID | Risk | Likelihood | Impact | Mitigation | Steps |`n|---|---|---|---|---|---|`n| RISK-1 | Drift | Low | Low | Check source | 1.1, 2.1 |"
            Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n`n- No publication."
            Set-Content (Join-Path $assets 'extra notes.md') 'Protected asset with a space in its path.'
            Set-Content (Join-Path $hostRoot '.gitattributes') @('* text=auto eol=lf','host-lines.txt !text !eol')
            $hostLines = Join-Path $hostRoot 'host-lines.txt'
            [IO.File]::WriteAllText($hostLines, "one`ntwo`n")
            Set-Content (Join-Path $hostRoot 'version.txt') 'v1'
            Invoke-FixtureGit $hostRoot @('init', '-q', '--initial-branch=main') | Out-Null
            Invoke-FixtureGit $hostRoot @('config', 'user.name', 'Fixture') | Out-Null
            Invoke-FixtureGit $hostRoot @('config', 'user.email', 'fixture@example.invalid') | Out-Null
            & (Join-Path $RepoRoot 'plugins\create-implementation-plan\skills\cip\scripts\Set-PlanStage.ps1') `
                -PlanFile $planPath -Stage drafted -ConfirmPlanningContext | Out-Null
            $base = Commit $hostRoot
            & $GitExecutable clone --quiet --no-local $hostRoot $workerRoot
            $LASTEXITCODE | Should -Be 0
            Invoke-FixtureGit $workerRoot @('config', 'user.name', 'Fixture') | Out-Null
            Invoke-FixtureGit $workerRoot @('config', 'user.email', 'fixture@example.invalid') | Out-Null
            $slices = @(
                @{ Id = 'first'; StepId = '1.1'; Repo = 'owner'; Dependencies = @()
                    WritePath = @('version.txt'); InterfaceOwner = 'owner' }
                @{ Id = 'second'; StepId = '2.1'; Repo = 'owner'; Dependencies = @('first')
                    WritePath = @('version.txt'); InterfaceOwner = 'owner' }
            )
            $hostSet = New-CiRevisionSet -Owner owner -PlanReference abc123 `
                -Repository @(@{ Id = 'owner'; Root = $hostRoot; Branch = 'main'; Base = $base }) `
                -Slice $slices -Verification 'source v2'
            $set = Copy-Object $hostSet
            $set.Repositories[0].Root = $workerRoot
            $identity = Identity
            { Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $identity `
                    -RequestedScope version.txt -JournalFinalization:$false } | Should -Throw '*requires reviewed-source journal finalization*'
            $run = Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $identity -RequestedScope version.txt `
                -JournalFinalization
            Commit $workerRoot | Out-Null
            if ($Segment -eq 'admission') {
                # Current observations cannot replace the original run or its review scope.
                (Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $identity `
                    -RequestedScope version.txt -JournalFinalization -Resume).RunId | Should -Be 'run-1'
            }
            $changedIdentity = Copy-Object $identity
            $changedIdentity.DockerImageId = 'sha256:' + ('4' * 64)
            $changedIdentity.CliVersion = '2.0.0'
            $resumed = Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $changedIdentity `
                -RequestedScope version.txt -JournalFinalization -Resume
            $resumed.Identity.DockerImageId | Should -BeExactly $identity.DockerImageId
            $run = $resumed
            if ($Segment -eq 'declaration-reopen') {
                Commit $workerRoot | Out-Null
                $before = (Get-FileHash $run.Journal.Path).Hash
                $guide = Get-Content (Join-Path $RepoRoot 'plugins\continue-implementation\skills\ci\assets\container-coordinator.md') -Raw
                $example = [regex]::Match($guide, '(?ms)^\$run = Open-CiContainerRun.*?(?=^Restore-CiJournalAcceptance)')
                $example.Success | Should -BeTrue
                $decl = [pscustomobject]@{ RevisionSet=$set; RunId='run-1'; WriterId='parent'
                    Identity=$identity; Scope=@('version.txt'); JournalFinalization=$true }
                $inputRun = [pscustomobject]@{HostApprovalCommit=''}
                $feedback = $null
                . ([scriptblock]::Create($example.Value))
                (Get-FileHash $run.Journal.Path).Hash | Should -BeExactly $before
                $records = @(Read-CiCoordinationJournal $run.Journal)
                $records[0].Identity.CliVersion | Should -BeExactly $identity.CliVersion
                $records[-1].RuntimeObservation.CliVersion | Should -BeExactly '2.0.0'
                Invoke-FixtureGit $workerRoot @('status','--porcelain') | Should -BeNullOrEmpty
                return
            }
            if ($Segment -eq 'admission') {
                { Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $identity `
                        -RequestedScope other.txt -JournalFinalization -Resume } | Should -Throw '*identity reused*'
            }
            $workerPlan = Join-Path $workerRoot "docs\implementation-plans\$folder\plan.md"
            Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ]', '- [x]')) -NoNewline
            Set-Content (Join-Path $workerRoot 'version.txt') 'v2'
            $source = Commit $workerRoot
            $set.Accepted = @(
                [pscustomobject]@{ SliceId = 'first'; Repo = 'owner'; ResultCommit = $source }
                [pscustomobject]@{ SliceId = 'second'; Repo = 'owner'; ResultCommit = $source }
            )
            $review = [pscustomobject]@{ Kind = 'cr'; Status = 'complete'; Verdict = 'clean'
                Source = $source; Scope = @('version.txt'); Tasks = @([pscustomobject]@{ Name = 'source'; Status = 'complete' })
                Findings = @(); Revisions = @([pscustomobject]@{ Repo = 'owner'; Commit = $source }) }
            $check = { param($Heads, $Checks) $Checks[0] -ceq 'source v2' -and
                (Get-Content (Join-Path $Heads[0].Root 'version.txt') -Raw).Trim() -ceq 'v2' }
            if ($Segment -eq 'admission') {
                { New-CiContainerReviewBinding $run -ActiveReviewResult $null -Verify $check } | Should -Throw '*live review*'
                $stale = Copy-Object $review
                $stale.Source = $base
                { New-CiContainerReviewBinding $run -ActiveReviewResult $stale -Verify $check } | Should -Throw '*live review*'
                $stale = Copy-Object $review
                $stale.Revisions[0].Commit = $base
                { New-CiContainerReviewBinding $run -ActiveReviewResult $stale -Verify $check } | Should -Throw '*every exact source*'
                { New-CiContainerReviewBinding $run -ActiveReviewResult $review -Verify { $false } } | Should -Throw '*verification failed*'
            }
            $binding = New-CiContainerReviewBinding $run -ActiveReviewResult $review -Verify $check
            Commit $workerRoot | Out-Null
            if ($Segment -eq 'admission') {
                { Open-CiContainerRun $set -RunId run-1 -WriterId parent -Identity $identity `
                        -RequestedScope version.txt -JournalFinalization -Resume } | Should -Throw '*lost live terminal authority*'
                return
            }
            $archiveRoot = Join-Path $workerRoot 'docs\implementation-plans\archived'
            New-Item -ItemType Directory $archiveRoot | Out-Null
            Move-Item -LiteralPath (Split-Path $workerPlan -Parent) -Destination $archiveRoot
            Commit $workerRoot | Out-Null
            if ($Segment -eq 'acceptance') {
                { Complete-CiContainerRun $run -Binding $binding -AttemptId attempt-1 -Verify $check } |
                    Should -Throw '*missing one committed terminal-success*'
            }
            $archivedJournal = $run.Journal
            $archivedPlan = Join-Path $archiveRoot $folder
            $archivedJournal.Path = Join-Path $archivedPlan 'assets\coordination-run-1.jsonl'
            $archivedJournal.Context = New-PlanConfinementContext -PlanDir $archivedPlan -RepoRoot $workerRoot
            Add-CiJournalEvent $archivedJournal -EventId terminal-result -Kind terminal -Outcome success `
                -Reason 'Complete source and lifecycle verified.' `
                -Reference @(@{ Kind = 'commit'; Repo = 'owner'; Value = $source }) | Out-Null
            Commit $workerRoot | Out-Null
            $result = Complete-CiContainerRun $run -Binding $binding -AttemptId attempt-1 -Verify $check
            $result.Identity.DockerImageId | Should -BeExactly $identity.DockerImageId
            $declaration = [pscustomobject]@{ RevisionSet = $hostSet; RunId = 'run-1'; WriterId = 'parent'
                Identity = $identity; Scope = @('version.txt'); JournalFinalization = $true }
            $roots = @{ owner = $workerRoot }
            (Test-CiContainerResult $declaration -Result $result -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0).Accepted |
                Should -BeTrue
            if ($Segment -eq 'acceptance') {
                # Simulate disabling a system-wide autocrlf=true on return. The index
                # contains LF; CRLF in this host checkout was clean at admission.
                Invoke-FixtureGit $hostRoot @('config', 'core.autocrlf', 'false') | Out-Null
                Remove-Item -LiteralPath $hostLines
                Invoke-FixtureGit $hostRoot @('-c','core.autocrlf=true','checkout-index','-f','-u','--','host-lines.txt') | Out-Null
                [IO.File]::SetLastWriteTimeUtc($hostLines, [DateTime]::UtcNow.AddMinutes(-1))
                $admitted = @{ owner = 'true' }
                { Test-CiContainerResult $declaration $result attempt-1 $roots 0 } | Should -Throw '*became dirty*'
                (Test-CiContainerResult $declaration $result attempt-1 $roots 0 -HostAutoCrlf $admitted).Accepted |
                    Should -BeTrue
                [IO.File]::WriteAllText($hostLines, "real edit`r`ntwo`r`n")
                { Test-CiContainerResult $declaration $result attempt-1 $roots 0 -HostAutoCrlf $admitted } |
                    Should -Throw '*became dirty*'
                Remove-Item -LiteralPath $hostLines
                Invoke-FixtureGit $hostRoot @('checkout-index','-f','-u','--','host-lines.txt') | Out-Null
                { Test-CiContainerResult $declaration -Result $null -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                    Should -Throw '*missing*'
                { Test-CiContainerResult $declaration -Result $result -AttemptId attempt-2 -ReturnedRoot $roots -ExitCode 0 } |
                    Should -Throw '*stale*'
                foreach ($field in @('Identity', 'Scope', 'Sources', 'Review', 'HostApprovalCommit', 'JournalFinalization')) {
                    $bad = Copy-Object $result
                    switch ($field) {
                        Identity { $bad.Identity.CliSha256 = '5' * 64 }
                        Scope { $bad.Scope = @('other.txt') }
                        Sources { $bad.Sources[0].Commit = $base }
                        Review { $bad.Review.Verdict = 'incomplete' }
                        HostApprovalCommit { $bad.HostApprovalCommit = 'a' * 40 }
                        JournalFinalization { $bad.JournalFinalization = $false }
                    }
                    { Test-CiContainerResult $declaration -Result $bad -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                        Should -Throw
                }
                return
            }
            Set-Content (Join-Path $workerRoot 'dirty.txt') 'incomplete'
            { Test-CiContainerResult $declaration -Result $result -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                Should -Throw '*clean*'
            Remove-Item -LiteralPath (Join-Path $workerRoot 'dirty.txt')
            Invoke-FixtureGit $hostRoot @('switch', '-qc', 'moved') | Out-Null
            Set-Content (Join-Path $hostRoot 'version.txt') 'host changed'
            Commit $hostRoot | Out-Null
            { Test-CiContainerResult $declaration -Result $result -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                Should -Throw '*host base moved*'
            Invoke-FixtureGit $hostRoot @('switch', '-q', 'main') | Out-Null
            $archivedIntent = Join-Path $workerRoot "docs\implementation-plans\archived\$folder\assets\intent.md"
            $intent = Get-Content $archivedIntent -Raw
            Set-Content $archivedIntent ($intent + "`nUnreviewed change")
            Commit $workerRoot | Out-Null
            Set-Content $archivedIntent $intent -NoNewline
            $result.Results[0].Commit = Commit $workerRoot
            { Test-CiContainerResult $declaration -Result $result -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                Should -Throw '*even if later restored*'
            Set-Content (Join-Path $workerRoot 'version.txt') 'post review drift'
            $result.Results[0].Commit = Commit $workerRoot
            { Test-CiContainerResult $declaration -Result $result -AttemptId attempt-1 -ReturnedRoot $roots -ExitCode 0 } |
                Should -Throw '*lifecycle changed reviewed source*'
        }
    }
    It 'test:VersionAdvisory.Resume test:VersionAdvisory.Boundaries test:CiContainer.SingleRunReview preserves run authority during resume' {
        Invoke-CiContainerReturnLifecycle -Segment admission -TestDrivePath $TestDrive `
            -RepoRoot (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path `
            -GitExecutable (Get-Command git -CommandType Application)[0].Source
    }
    It 'test:VersionAdvisory.DeclarationReopen executes the packaged reopening example without recording stale observations' {
        Invoke-CiContainerReturnLifecycle -Segment declaration-reopen -TestDrivePath $TestDrive `
            -RepoRoot (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path `
            -GitExecutable (Get-Command git -CommandType Application)[0].Source
    }
    It 'test:VersionAdvisory.Boundaries test:FactoryFeedback.TerminalReplay test:CiContainer.SingleRunReview verifies journal-only archival acceptance' {
        Invoke-CiContainerReturnLifecycle -Segment acceptance -TestDrivePath $TestDrive `
            -RepoRoot (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path `
            -GitExecutable (Get-Command git -CommandType Application)[0].Source
    }
    It 'test:FactoryFeedback.RetiredCommands test:CiContainer.SingleRunReview rejects stale or unsafe source returns' {
        Invoke-CiContainerReturnLifecycle -Segment source -TestDrivePath $TestDrive `
            -RepoRoot (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path `
            -GitExecutable (Get-Command git -CommandType Application)[0].Source
    }
    It 'test:CiContainer.SingleRunReview preserves denied/interrupted/rebundle outcomes without reading a review' {
        $declaration = [pscustomobject]@{}
        foreach ($case in @(@{ Code = 42; Status = 'needs-human' }, @{ Code = 43; Status = 'offline-rebundle' },
                @{ Code = 143; Status = 'interrupted' }, @{ Code = 7; Status = 'failed' })) {
            $return = Test-CiContainerResult $declaration -Result $null -AttemptId attempt -ReturnedRoot @{} -ExitCode $case.Code
            $return.Status | Should -Be $case.Status
            $return.ExitCode | Should -Be $case.Code
            $return.Accepted | Should -BeFalse
        }
    }
    It 'test:CiContainer.SingleRunReview refuses unqualified or forbidden effective worker capabilities' {
        $identity = Identity
        $token = 'fixture-not-a-credential'
        $grant = [pscustomobject]@{ Evidence = 'qualification:fixture'; Identity = $identity
            TokenSha256 = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
                    [Text.Encoding]::UTF8.GetBytes($token))).ToLowerInvariant()
            Copilot = $true; Tools = $true; Publisher = $false; Deploy = $false; GitCredentials = $false }
        Assert-CiContainerCapabilities $grant -Token $token -Identity $identity
        $current = Copy-Object $identity
        $current.CliSha256 = '7' * 64
        Assert-CiContainerCapabilities $grant -Token $token -Identity $current -WarningVariable drift
        $drift | Should -Not -BeNullOrEmpty
        $grant.Identity.CliSha256 | Should -Be $identity.CliSha256
        foreach ($field in @('Publisher', 'Deploy', 'GitCredentials')) {
            $bad = Copy-Object $grant
            $bad.$field = $true
            { Assert-CiContainerCapabilities $bad -Token $token -Identity $identity } | Should -Throw '*forbidden*'
        }
        { Assert-CiContainerCapabilities $grant -Token different -Identity $identity } | Should -Throw '*qualification*'
        $denied = Copy-Object $grant
        $denied.Publisher = $true
        $launch = Join-Path $script:repo 'plugins\autopilot\scripts\launch-ci-container.ps1'
        $refusal = & $launch -NativeSource ([pscustomobject]@{ Root = $script:repo }) `
            -Declaration ([pscustomobject]@{ Identity = $identity }) -Capabilities $denied -Token $token `
            -AwarenessResponse 'Acknowledge and proceed (Recommended)' 2>&1
        $LASTEXITCODE | Should -Be 42
        $refusal -join "`n" | Should -Match 'Whole-container capability admission failed:'
        $grant.Evidence = ''
        { Assert-CiContainerCapabilities $grant -Token $token -Identity $identity } | Should -Throw '*qualification*'
    }
    It 'test:CiContainer.SingleRunReview refuses native path mapping outside the fixed image root' {
        $native = Join-Path $TestDrive 'native-path-map'
        New-Item -ItemType Directory -Path $native | Out-Null
        [pscustomobject]@{ Root = 'original-materialization'; Publisher = 'publisher'; Revision = 'a' * 40
            Companions = @('autopilot') } | ConvertTo-Json | Set-Content (Join-Path $native 'native-source.json')
        foreach ($runtime in @('app', 'container')) {
            { Get-CiRuntimeIdentity -Runtime $runtime -HostVersion fixture -CliPath missing `
                    -NativeRoot $native -MaterializedSourceRoot original-materialization -NativePublisher publisher `
                    -NativeRevision ('a' * 40) -NativeCompanions autopilot -DockerImageId ('sha256:' + ('3' * 64)) } |
                Should -Throw '*fixed container image root*'
        }
    }
    It 'test:CiContainer.SingleRunReview does not turn CLI zero into completion or mask rebundle/interruption' {
        $entrypoint = Join-Path $script:repo 'plugins\autopilot\scripts\ci-container-entrypoint.sh'
        $output = & bash -c @'
path="$1"
if command -v cygpath >/dev/null; then path="$(cygpath -u "$path")"; fi
source "$path"
ci_container_exit_code 0 false false false
ci_container_exit_code 0 false true false
ci_container_exit_code 0 true false true
ci_container_exit_code 143 false false false
ci_container_exit_code 7 true false false
ci_container_exit_code 0 true false false
'@ bash $entrypoint
        $LASTEXITCODE | Should -Be 0
        @($output) | Should -Be @('42', '43', '42', '143', '7', '0')
    }
    It 'reads a clean exact HEAD and rejects staged, untracked, wrong-branch and detached checkouts' {
        $root = Join-Path $TestDrive 'head-snapshot'
        New-Item -ItemType Directory $root | Out-Null
        Invoke-FixtureGit $root @('init', '-q', '--initial-branch=main') | Out-Null
        Invoke-FixtureGit $root @('config', 'user.name', 'Fixture') | Out-Null
        Invoke-FixtureGit $root @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        Set-Content (Join-Path $root 'source.txt') 'source'
        $head = Commit $root
        $run = [pscustomobject]@{ RevisionSet = [pscustomobject]@{
                Repositories = @([pscustomobject]@{ Id = 'owner'; Root = $root; Branch = 'main' })
            } }
        (Get-CiContainerHeads $run).owner | Should -BeExactly $head
        Set-Content (Join-Path $root 'new.txt') 'untracked'
        { Get-CiContainerHeads $run } | Should -Throw '*clean committed*'
        Invoke-FixtureGit $root @('add', '--', 'new.txt') | Out-Null
        { Get-CiContainerHeads $run } | Should -Throw '*clean committed*'
        Commit $root | Out-Null
        Invoke-FixtureGit $root @('switch', '-qc', 'other') | Out-Null
        { Get-CiContainerHeads $run } | Should -Throw '*declared branches*'
        Invoke-FixtureGit $root @('switch', '--detach', '-q') | Out-Null
        { Get-CiContainerHeads $run } | Should -Throw '*declared branches*'
    }
}
