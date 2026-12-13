#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Disposable whole-container transport' {
    BeforeAll {
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:nativeRoot = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination (Join-Path $script:nativeRoot 'plugins') `
            -Name @('autopilot', 'continue-implementation')
        # Exercise canonical changes before the later publisher synchronization step.
        foreach ($module in 'CoordinationJournal.psm1', 'CiContainer.psm1') {
            Copy-Item (Join-Path $script:repo "scripts\skalary\$module") `
                (Join-Path $script:nativeRoot "plugins\continue-implementation\skills\ci\scripts\$module") -Force
        }
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiContainer.psm1') -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CiCoordination.psm1') -DisableNameChecking
        Import-Module (Join-Path $script:repo 'scripts\skalary\CoordinationJournal.psm1') -DisableNameChecking
        $script:git = (Get-Command git -CommandType Application)[0].Source
        function Invoke-FixtureGit($Root, [string[]]$Arguments) {
            $output = @(& $script:git -c core.fsmonitor=false -C $Root @Arguments 2>&1)
            if ($LASTEXITCODE -ne 0) { throw ($output -join "`n") }
            ($output -join "`n").Trim()
        }
        function Commit-Fixture($Root) {
            Invoke-FixtureGit $Root @('add', '--', '.') | Out-Null
            Invoke-FixtureGit $Root @('commit', '-qm', 'fixture') | Out-Null
            Invoke-FixtureGit $Root @('rev-parse', 'HEAD')
        }
        $script:folder = 'standalone-2026-01-01-d1ead9-transport'
        $seed = Join-Path $TestDrive 'seed'
        $assets = Join-Path $seed "docs\implementation-plans\$script:folder\assets"
        New-Item -ItemType Directory -Path $assets -Force | Out-Null
        $plan = Join-Path (Split-Path $assets -Parent) 'plan.md'
        Set-Content $plan @'
# d1ead9: Transport
<!-- plan-id: d1ead9 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Assets
- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: Independent progress
- [ ] 1.1 First source `S`
- [ ] 1.2 Approve remaining work @human `S`

## Phase 2: Dependent progress
- [ ] 2.1 Foreign source [after: 1.1, 1.2] `S`
'@
        Set-Content (Join-Path $assets 'intent.md') @'
# Intent
## Goal
Retain exact progress.
## Desired outcome
Resume only explicit operator decisions.
## Success signals
Current source evidence.
## Non-goals
Publication.
## Definition of done
Source-bound review.
'@
        Set-Content (Join-Path $assets 'design.md') @'
# Design
## Components and boundaries
Host relays explicit human decisions; workers never create approval.
## Program flow
Source enters once. A pause exports progress; an explicit decision resumes it.
```mermaid
flowchart TD
  S[Source] --> P[Pause] --> O[Operator response] --> R[Retained run]
```
'@
        Set-Content (Join-Path $assets 'requirements.md') "# Requirements`n`n| ID | Requirement | Acceptance Criteria | Phases/Steps |`n|---|---|---|---|`n| REQ-1 | Transport | exact source | 1.1, 2.1 |"
        Set-Content (Join-Path $assets 'risks.md') "# Risks`n`n| ID | Risk | Likelihood | Impact | Mitigation | Steps |`n|---|---|---|---|---|---|`n| RISK-1 | Drift | Low | Low | Verify source | 1.1, 2.1 |"
        Set-Content (Join-Path $assets 'decisions.md') "# Decisions`n`n- No publication."
        Set-Content (Join-Path $seed '.gitattributes') '* text=auto eol=lf'
        Set-Content (Join-Path $seed 'version.txt') v1
        Invoke-FixtureGit $seed @('init', '-q', '--initial-branch=main') | Out-Null
        Invoke-FixtureGit $seed @('config', 'user.name', 'Fixture') | Out-Null
        Invoke-FixtureGit $seed @('config', 'user.email', 'fixture@example.invalid') | Out-Null
        & (Join-Path $script:repo 'scripts\skalary\Set-PlanStage.ps1') -PlanFile $plan `
            -Stage drafted -ConfirmPlanningContext | Out-Null
        $script:seedCommit = Commit-Fixture $seed
        $script:seed = $seed

        $script:driver = Join-Path $TestDrive 'fake-transport.ps1'
        Set-Content $script:driver @'
param($FixtureFile, $NativeRoot, $Launcher, $DecisionFile = '', $Container = '', [switch]$ApproveAndResume)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$fixture = Get-Content $FixtureFile -Raw | ConvertFrom-Json
function podman {
    $arguments = @($args)
    [pscustomobject]@{Arguments=$arguments} | ConvertTo-Json -Compress |
        Add-Content $fixture.Commands
    $global:LASTEXITCODE = 0
    switch ($arguments[0]) {
        image { $fixture.Declaration.Identity.DockerImageId.Substring(7) }
        create {
            $name=$arguments[[Array]::IndexOf($arguments,'--name')+1]
            if ((Test-Path $fixture.Inspection) -and
                (Get-Content $fixture.Inspection -Raw | ConvertFrom-Json).Name -ceq $name) {
                $global:LASTEXITCODE=125
                'Container name is already in use.'
                return
            }
            & bash -c '
                source "${1//\\//}"
                directory="${2//\\//}"
                ci_container_prepare_control_directory "$directory"
                [[ "$(stat -c %u "$directory")" == "$(id -u)" && ! -k "$directory" ]]
            ' -- (Join-Path $NativeRoot 'plugins\autopilot\scripts\ci-container-entrypoint.sh') $fixture.ControlDirectory
            if ($LASTEXITCODE -ne 0) { throw 'Inbound controls must use an existing caller-owned nonsticky directory.' }
            $labels = @{}
            for ($i=0; $i -lt $arguments.Count; $i++) {
                if ($arguments[$i] -eq '--label') {
                    $pair = $arguments[++$i].Split('=',2); $labels[$pair[0]]=$pair[1]
                }
                if ($arguments[$i] -cmatch '^type=bind,src=(.+),dst=/input,readonly$') {
                    Set-Content $fixture.InputPath $Matches[1]
                }
                if ($arguments[$i] -eq '--env-file') {
                    $envPath=$arguments[++$i]
                    [pscustomobject]@{Path=$envPath;Content=(Get-Content $envPath -Raw)} |
                        ConvertTo-Json | Set-Content $fixture.Environment
                }
            }
            [pscustomobject]@{Name=$name;Image=$fixture.Declaration.Identity.DockerImageId.Substring(7)
                Config=[pscustomobject]@{Labels=$labels}
                State=[pscustomobject]@{Running=$false;ExitCode=$fixture.StopCode}} |
                ConvertTo-Json -Depth 40 | Set-Content $fixture.Inspection
            'fake-container'
        }
        inspect {
            if ($arguments[1] -eq 'lost-container') { $global:LASTEXITCODE=1; 'No such container'; return }
            Get-Content $fixture.Inspection -Raw
        }
        cp {
            $from=$arguments[1]; $to=$arguments[2]
            if ($from -match ':/tmp/ci-return/\.$') {
                if ($fixture.PSObject.Properties.Name -contains 'FailRecoveryCopy' -and $fixture.FailRecoveryCopy) {
                    $global:LASTEXITCODE=1; 'Fixture recovery copy failed'; return
                }
                Copy-Item -Path (Join-Path $fixture.Return '*') -Destination $to -Recurse -Force
            }
            elseif ($to -match ':/tmp/ci-control/resume.json$') { Copy-Item $from $fixture.Control -Force }
            elseif ($to -match ':/tmp/ci-control/approval.bundle$') { Copy-Item $from $fixture.Approval -Force }
            elseif ($to -match ':/tmp/ci-resume-feed-') {
                New-Item -ItemType Directory -Path $fixture.Feed -Force | Out-Null
                Copy-Item -Path (Join-Path $from '*') -Destination $fixture.Feed -Recurse -Force
            }
            else { throw "Unexpected fake copy: $from -> $to" }
        }
        start {
            if (Test-Path $fixture.Control) {
                $control=Get-Content $fixture.Control -Raw | ConvertFrom-Json
                if (-not $control.FeedDirectory) {
                    Receive-CiContainerResume $fixture.WorkerDeclaration -AttemptId $control.AttemptId `
                        -ControlDirectory $fixture.ControlDirectory -RecoveryDirectory $fixture.Return | Out-Null
                    Import-Module (Join-Path $NativeRoot 'plugins\continue-implementation\skills\ci\scripts\CoordinationJournal.psm1') -DisableNameChecking
                    Import-Module (Join-Path $NativeRoot 'plugins\continue-implementation\skills\ci\scripts\CiCoordination.psm1') -DisableNameChecking
                    $owner=$fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root
                    $rootMap=@{}
                    foreach($repo in $fixture.WorkerDeclaration.RevisionSet.Repositories) { $rootMap[$repo.Id]=$repo.Root }
                    $journal=Resume-CiCoordinationJournal -OwnerRoot $owner -PlanReference d1ead9 `
                        -RunId $fixture.Declaration.RunId -WriterId parent -Identity $fixture.Declaration.Identity `
                        -RepositoryRoot $rootMap
                    [pscustomobject]@{Accepted=@($journal.RevisionSet.Accepted | ForEach-Object SliceId)
                        Ready=@((Get-CiReadySlice $journal.RevisionSet).Id)} |
                        ConvertTo-Json | Set-Content $fixture.ResumedState
                    Add-CiJournalEvent $journal -EventId package-needed -Kind wait -Outcome offline-rebundle `
                        -Reason 'Supply the declared offline package feed.' |
                        Out-Null
                    $relative=[IO.Path]::GetRelativePath($owner,$journal.Path)
                    & git -C $owner -c core.hooksPath=NUL commit --only -qm 'fixture pause' -- $relative
                    if ($LASTEXITCODE -ne 0) { throw 'Fixture metadata commit failed.' }
                }
                Write-CiContainerRecovery $fixture.WorkerDeclaration -AttemptId $control.AttemptId -ExitCode 43 `
                    -Directory $fixture.Return -UsageDirectory $fixture.Usage -HostApprovalCommit $control.ApprovalCommit |
                    Out-Null
                $global:LASTEXITCODE=43
            }
            else {
                $packet=Get-Content (Join-Path $fixture.Return 'recovery.json') -Raw | ConvertFrom-Json
                $packet.AttemptId=(Get-Content $fixture.Inspection -Raw | ConvertFrom-Json).Config.Labels.'skalary.ci.attempt'
                $packet | ConvertTo-Json -Depth 40 | Set-Content (Join-Path $fixture.Return 'recovery.json')
                $global:LASTEXITCODE=$fixture.StopCode
            }
        }
        default { throw "Unexpected fake Podman command: $($arguments -join ' ')" }
    }
}
$identity=$fixture.Declaration.Identity
$grant=[pscustomobject]@{Evidence='qualification:fixture';Identity=$identity;Copilot=$true;Tools=$true
    Publisher=$false;Deploy=$false;GitCredentials=$false
    TokenSha256=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes('fixture-not-a-credential'))).ToLowerInvariant()}
$parameters=@{NativeSource=[pscustomobject]@{Root=$NativeRoot;Publisher='fixture-publisher';Revision=$identity.NativeRevision
    Companions=$identity.NativeCompanions};Declaration=$fixture.Declaration;Capabilities=$grant;Token='fixture-not-a-credential'}
foreach ($field in @('Capabilities', 'Token', 'PilotGrant', 'CurrentIdentity', 'AwarenessResponse')) {
    if ($fixture.PSObject.Properties.Name -contains $field) { $parameters[$field]=$fixture.$field }
}
if ($Container) { $parameters.ResumeContainer=$Container }
if ($DecisionFile) { $parameters.ResumeDecision=Get-Content $DecisionFile -Raw | ConvertFrom-Json }
$visits=if ($ApproveAndResume) {2} else {1}
for ($visit=0; $visit -lt $visits; $visit++) {
    $output=@(& $Launcher @parameters)
    $code=$LASTEXITCODE
    foreach ($item in $output) {
        if ($item.PSObject.Properties.Name -contains 'RecoveryPath') {
            $item | ConvertTo-Json -Depth 40 | Set-Content $fixture.Receipt
        }
    }
    if ($ApproveAndResume -and $visit -eq 0) {
        if ($code -ne 42) { throw 'Initial fixture launch did not return its human blocker.' }
        $hostRoot=$fixture.Declaration.RevisionSet.Repositories[0].Root
        $plan=Join-Path $hostRoot 'docs\implementation-plans\standalone-2026-01-01-d1ead9-transport\plan.md'
        Set-Content $plan ((Get-Content $plan -Raw).Replace('- [ ] 1.2','- [x] 1.2')) -NoNewline
        & git -C $hostRoot -c core.hooksPath=NUL commit --only -qm 'fixture human approval' -- $plan
        if ($LASTEXITCODE -ne 0) { throw 'Fixture host approval commit failed.' }
        $approval=& git -C $hostRoot rev-parse HEAD
        if ($LASTEXITCODE -ne 0) { throw 'Fixture host approval identity unavailable.' }
        $parameters.ResumeContainer='fake-container'
        $parameters.ResumeDecision=[pscustomobject]@{EventId='host-gate'
            Reason='Operator approved the existing human gate.';ApprovalCommit=$approval}
    }
}
exit $code
'@
        function New-TransportFixture([string]$Name, [switch]$Progress, [int]$StopCode = 42,
            [switch]$OwnerOnly, [switch]$Pilot, [switch]$LegacyAwareness) {
            $root = Join-Path $TestDrive $Name
            New-Item -ItemType Directory $root | Out-Null
            $repos = @(); $workers = @()
            $repositoryIds = if ($OwnerOnly) { @('owner') } else { @('owner', 'foreign') }
            foreach ($id in $repositoryIds) {
                $hostRoot = Join-Path $root "host-$id"
                $workerRoot = Join-Path $root "worker-$id"
                foreach ($checkout in @($hostRoot, $workerRoot)) {
                    & $script:git clone --quiet --no-local --single-branch --no-tags $script:seed $checkout
                    if ($LASTEXITCODE -ne 0) { throw 'Fixture clone failed.' }
                    Invoke-FixtureGit $checkout @('config', 'user.name', 'Fixture') | Out-Null
                    Invoke-FixtureGit $checkout @('config', 'user.email', 'fixture@example.invalid') | Out-Null
                }
                $repos += @{ Id=$id;Root=$hostRoot;Branch='main';Base=$script:seedCommit }
                $workers += @{ Id=$id;Root=$workerRoot;Branch='main';Base=$script:seedCommit }
            }
            $slices=@(
                @{Id='first';StepId='1.1';Repo='owner';Dependencies=@();WritePath=@('version.txt');InterfaceOwner='owner'}
                @{Id='second';StepId='2.1';Repo=$(if ($OwnerOnly) {'owner'} else {'foreign'})
                    Dependencies=@('first');WritePath=@('version.txt');InterfaceOwner='owner'}
            )
            $hostSet=New-CiRevisionSet -Owner owner -PlanReference d1ead9 -Repository $repos -Slice $slices -Verification 'source v2'
            $workerSet=$hostSet | ConvertTo-Json -Depth 40 | ConvertFrom-Json
            foreach ($repository in $workerSet.Repositories) {
                $repository.Root=@($workers | Where-Object Id -CEQ $repository.Id)[0].Root
            }
            $identity=[pscustomobject][ordered]@{Runtime='container';HostVersion='fixture';CliVersion='1.0.99'
                CliSha256=('1'*64);NativeRevision=('a'*40);NativeCompanions=@('autopilot','continue-implementation')
                NativePayloadSha256=('2'*64);DockerImageId=('sha256:'+('3'*64))}
            $declaration=[pscustomobject]@{RevisionSet=$hostSet;RunId="run-$Name";WriterId='parent'
                Scope=@('version.txt');Identity=$identity;ImageNativeSourceRoot='fixture-native-root'
                JournalFinalization=$true}
            $workerDeclaration=[pscustomobject]@{RevisionSet=$workerSet;RunId=$declaration.RunId;WriterId='parent'
                Scope=$declaration.Scope;Identity=$identity;JournalFinalization=$true}
            $run=Open-CiContainerRun $workerSet -RunId $declaration.RunId -WriterId parent `
                -Identity $identity -RequestedScope version.txt -JournalFinalization
            if (-not $LegacyAwareness) {
                Confirm-CiRuntimeAwareness -Journal $run.Journal -Response 'Acknowledge and proceed (Recommended)' | Out-Null
            }
            $owner=$workerSet.Repositories[0].Root
            $start=Commit-Fixture $owner
            if ($Progress) {
                $sliceRoot=Join-Path $root 'slice'
                Invoke-FixtureGit $owner @('worktree','add','-q','-b',"skalary-ci-$($declaration.RunId)-first",$sliceRoot,$start) | Out-Null
                $slicePlan=Join-Path $sliceRoot "docs\implementation-plans\$script:folder\plan.md"
                Set-Content $slicePlan ((Get-Content $slicePlan -Raw).Replace('- [ ] 1.1','- [x] 1.1')) -NoNewline
                Set-Content (Join-Path $sliceRoot 'version.txt') v2
                $resultCommit=Commit-Fixture $sliceRoot
                $result=Test-CiSliceResult $workerSet -SliceId first -WorkerRoot $sliceRoot `
                    -ExpectedIntegrationCommit $start -ExpectedStartCommit $start
                Invoke-FixtureGit $owner @('merge','--ff-only','--quiet',$resultCommit) | Out-Null
                Add-CiJournalIntegration $run.Journal -Result $result -IntegrationCommit $resultCommit `
                    -EventId integrated-first -EvidenceReference @(@{Kind='evidence';Value='test:fixture'}) | Out-Null
            }
            $outcome = switch ($StopCode) { 42 {'needs-human'} 43 {'offline-rebundle'} default {'failure'} }
            $kind = if ($StopCode -eq 143) { 'interrupted' } elseif ($StopCode -in @(42,43)) { 'wait' } else { 'terminal' }
            $stopReferences = @(@{Kind='evidence';Value='test:fixture'})
            if ($kind -eq 'terminal') {
                $stopReferences += @($workerSet.Repositories | ForEach-Object {
                    @{ Kind='commit'; Repo=$_.Id; Value=(Invoke-FixtureGit $_.Root @('rev-parse','HEAD')) }
                })
            }
            Add-CiJournalEvent $run.Journal -EventId host-gate -Kind $kind -Outcome $outcome `
                -Reason 'Approve human gate 1.2 before dependent work.' `
                -Reference $stopReferences | Out-Null
            Commit-Fixture $owner | Out-Null
            $usage=Join-Path $root 'usage'
            New-Item -ItemType Directory $usage | Out-Null
            Set-Content (Join-Path $usage 'session-usage-whole-plan-fixture.json') '{"totalNanoAiu":0,"tokenDetails":{},"sessionStartTime":"2026-01-01T00:00:00Z","modelMetrics":{}}'
            $return=Join-Path $root 'return'
            Write-CiContainerRecovery $workerDeclaration -AttemptId fixture-attempt -ExitCode $StopCode `
                -Directory $return -UsageDirectory $usage | Out-Null
            $fixture=[pscustomobject]@{Root=$root;Declaration=$declaration;WorkerDeclaration=$workerDeclaration;StopCode=$StopCode
                AwarenessResponse='Acknowledge and proceed (Recommended)'
                Return=$return;Usage=$usage;Commands=(Join-Path $root 'commands.jsonl')
                Inspection=(Join-Path $root 'inspection.json');InputPath=(Join-Path $root 'input-path.txt')
                Receipt=(Join-Path $root 'receipt.json');ControlDirectory=(Join-Path $root 'ci-control')
                Control=(Join-Path $root 'ci-control\resume.json');Approval=(Join-Path $root 'ci-control\approval.bundle')
                ResumedState=(Join-Path $root 'resumed-state.json');Feed=(Join-Path $root 'feed-copy')}
            $fixture | Add-Member -NotePropertyName Environment -NotePropertyValue (Join-Path $root 'environment.json')
            $fixture | Add-Member -NotePropertyName StatePath -NotePropertyValue (Join-Path $root 'fixture.json')
            if ($Pilot) {
                foreach ($repository in $repos) {
                    Invoke-FixtureGit $repository.Root @('remote', 'set-url', 'origin', 'https://github.com/jIRI-san/qz.git') | Out-Null
                }
                $capabilities = [pscustomobject]@{ Evidence='qualification:synthetic-pilot'; Identity=$identity
                    Copilot=$true; Tools=$true; Publisher=$true; GitCredentials=$true; Deploy='unqualified'
                    RepositoryScope='all-operator-owned-repositories'; RepositoryWrite=@('code','pull-requests','workflows')
                    TokenSha256=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
                        [Text.Encoding]::UTF8.GetBytes('fixture-not-a-credential'))).ToLowerInvariant() }
                $fixture | Add-Member -NotePropertyName Capabilities -NotePropertyValue $capabilities
                $fixture | Add-Member -NotePropertyName PilotGrant -NotePropertyValue ([pscustomobject]@{
                    Repository='jIRI-san/qz'; Issue=3; TokenSha256=$capabilities.TokenSha256
                    Declaration=($declaration | ConvertTo-Json -Depth 40 | ConvertFrom-Json) })
            }
            $fixture | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
            $fixture
        }
        function Invoke-TransportFixture($Fixture, $Decision = $null, [string]$Container = '', [switch]$ApproveAndResume) {
            $parameters=@{FixtureFile=$Fixture.StatePath;NativeRoot=$script:nativeRoot
                Launcher=(Join-Path $script:repo 'plugins\autopilot\scripts\launch-ci-container.ps1')}
            if ($null -ne $Decision) {
                $parameters.DecisionFile=Join-Path $Fixture.Root 'decision.json'
                $Decision | ConvertTo-Json -Depth 20 | Set-Content $parameters.DecisionFile
            }
            if ($Container) { $parameters.Container=$Container }
            if ($ApproveAndResume) { $parameters.ApproveAndResume=$true }
            $output=@(& pwsh -NoProfile -File $script:driver @parameters 2>&1)
            [pscustomobject]@{Code=$LASTEXITCODE;Output=($output -join "`n")}
        }
    }

    It 'test:VersionAdvisory.ContainerAwarenessFresh refuses <Response> before any Podman operation' -TestCases @(
        @{ Response = '' }, @{ Response = 'I need more details' }
    ) {
        param($Response)
        $fixture=New-TransportFixture ("awareness-" + [guid]::NewGuid().ToString('N').Substring(0,8)) -OwnerOnly
        $fixture.AwarenessResponse=$Response
        $fixture | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 42 -Because $result.Output
        $result.Output | Should -Match 'environment awareness needs explicit acknowledgment'
        Test-Path $fixture.Commands | Should -BeFalse
        Test-Path $fixture.InputPath | Should -BeFalse
    }

    It 'test:VersionAdvisory.ContainerAwarenessLegacy requires a separate acknowledgment before consuming controls or applying human approval' {
        $fixture=New-TransportFixture awareness-legacy -OwnerOnly -LegacyAwareness
        $hostRoot=$fixture.Declaration.RevisionSet.Repositories[0].Root
        $hostPlan=Join-Path $hostRoot "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $hostPlan ((Get-Content $hostPlan -Raw).Replace('- [ ] 1.2','- [x] 1.2')) -NoNewline
        $approval=Commit-Fixture $hostRoot
        $workerRoot=$fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root
        $workerPlan=Join-Path $workerRoot "docs\implementation-plans\$script:folder\plan.md"
        $before=Invoke-FixtureGit $workerRoot @('rev-parse','HEAD')
        $journalPath=Join-Path (Split-Path $workerPlan -Parent) "assets\coordination-$($fixture.Declaration.RunId).jsonl"
        $journalHash=(Get-FileHash $journalPath).Hash
        $recovery=Read-CiContainerRecovery $fixture.WorkerDeclaration -AttemptId fixture-attempt `
            -Directory $fixture.Return -ExitCode 42
        New-Item -ItemType Directory $fixture.ControlDirectory | Out-Null
        New-CiContainerBundle $fixture.Declaration.RevisionSet.Repositories[0] `
            -Path $fixture.Approval -ExpectedCommit $approval | Out-Null
        $control=[pscustomobject]@{RunId=$fixture.Declaration.RunId;AttemptId='fixture-attempt'
            EventId='host-gate';Reason='Approve the existing human gate.';RecoverySha256=$recovery.Sha256
            ApprovalCommit=$approval;FeedDirectory=''}
        foreach ($response in '', 'I need more details') {
            if ($response) { $control | Add-Member AwarenessResponse $response }
            $control | ConvertTo-Json -Depth 20 | Set-Content $fixture.Control
            { Receive-CiContainerResume $fixture.WorkerDeclaration -AttemptId fixture-attempt `
                -ControlDirectory $fixture.ControlDirectory -RecoveryDirectory $fixture.Return } |
                Should -Throw '*resume approval alone is insufficient*'
            Test-Path $fixture.Control | Should -BeTrue
            Test-Path $fixture.Approval | Should -BeTrue
            Invoke-FixtureGit $workerRoot @('rev-parse','HEAD') | Should -BeExactly $before
            (Get-FileHash $journalPath).Hash | Should -BeExactly $journalHash
            Get-Content $workerPlan -Raw | Should -Match '\[ \] 1\.2'
        }
        $control.AwarenessResponse='Acknowledge and proceed (Recommended)'
        $control | ConvertTo-Json -Depth 20 | Set-Content $fixture.Control
        $result=Receive-CiContainerResume $fixture.WorkerDeclaration -AttemptId fixture-attempt `
            -ControlDirectory $fixture.ControlDirectory -RecoveryDirectory $fixture.Return
        $result.Commit | Should -BeExactly $approval
        Test-Path $fixture.Control | Should -BeFalse
        Get-Content $workerPlan -Raw | Should -Match '\[x\] 1\.2'
        $records=@(Get-Content $journalPath | ConvertFrom-Json)
        @($records | Select-Object -Skip 1 | Where-Object EventId -EQ runtime-awareness).Count | Should -Be 1
        $records[0].Identity | ConvertTo-Json -Compress |
            Should -BeExactly ($fixture.Declaration.Identity | ConvertTo-Json -Compress)
    }

    It 'test:VersionAdvisory.ContainerAwarenessResume transports the fresh answer separately and reuses it without a resume answer' {
        $fixture=New-TransportFixture awareness-resume -OwnerOnly
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 42 -Because $result.Output
        $input=Get-Content (Join-Path ((Get-Content $fixture.InputPath -Raw).Trim()) 'run.json') -Raw | ConvertFrom-Json
        $input.AwarenessResponse | Should -BeExactly 'Acknowledge and proceed (Recommended)'
        $input.Declaration.PSObject.Properties.Name | Should -Not -Contain 'AwarenessResponse'
        $attempt=(Get-Content (Join-Path $fixture.Return 'recovery.json') -Raw | ConvertFrom-Json).AttemptId
        $recovery=Read-CiContainerRecovery $fixture.WorkerDeclaration -AttemptId $attempt `
            -Directory $fixture.Return -ExitCode 42
        [pscustomobject]@{RunId=$fixture.Declaration.RunId;AttemptId=$attempt;EventId='host-gate'
            Reason='Continue independent work with unchanged human gates.';RecoverySha256=$recovery.Sha256
            ApprovalCommit='';FeedDirectory=''} | ConvertTo-Json | Set-Content $fixture.Control
        Receive-CiContainerResume $fixture.WorkerDeclaration -AttemptId $attempt `
            -ControlDirectory $fixture.ControlDirectory -RecoveryDirectory $fixture.Return | Out-Null
        $owner=$fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root
        $journalPath=Join-Path $owner "docs\implementation-plans\$script:folder\assets\coordination-$($fixture.Declaration.RunId).jsonl"
        $records=@(Get-Content $journalPath | ConvertFrom-Json)
        @($records | Select-Object -Skip 1 | Where-Object EventId -EQ runtime-awareness).Count | Should -Be 1
        Test-Path $fixture.Control | Should -BeFalse
        Get-Content (Join-Path $owner "docs\implementation-plans\$script:folder\plan.md") -Raw |
            Should -Match '\[ \] 1\.2'
        $records[0].Identity | ConvertTo-Json -Compress |
            Should -BeExactly ($fixture.Declaration.Identity | ConvertTo-Json -Compress)
    }

    AfterAll {
        $stagingRoots = @(
            Get-ChildItem $TestDrive -Filter input-path.txt -Recurse | ForEach-Object {
                Split-Path ((Get-Content $_.FullName -Raw).Trim()) -Parent
            }
            Get-ChildItem $TestDrive -Filter commands.jsonl -Recurse | ForEach-Object {
                Get-Content $_.FullName | ForEach-Object {
                    $command = $_ | ConvertFrom-Json
                    if ($command.Arguments[0] -ceq 'cp' -and $command.Arguments[1] -match ':/tmp/ci-return/\.$') {
                        Split-Path $command.Arguments[2] -Parent
                    }
                    elseif ($command.Arguments[0] -ceq 'create') {
                        foreach ($argument in $command.Arguments) {
                            if ($argument -cmatch '^type=bind,src=(.+),dst=/input,readonly$') {
                                Split-Path $Matches[1] -Parent
                            }
                        }
                    }
                }
            }
        ) | Select-Object -Unique
        foreach ($root in $stagingRoots) {
            if ((Split-Path $root -Leaf) -notmatch '^skalary-ci-[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -or
                (Split-Path $root -Parent) -ine [IO.Path]::GetTempPath().TrimEnd('\', '/')) {
                throw "Unexpected fixture staging path: $root"
            }
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'test:CiContainer.QzPilotAdmission starts and resumes only the exact trusted local run with truthful reach' {
        $fixture=New-TransportFixture pilot-exact -OwnerOnly -Pilot
        $start=Invoke-TransportFixture $fixture
        $start.Code | Should -Be 42
        $start.Output | Should -Not -Match 'capability admission failed'
        $inputDirectory=(Get-Content $fixture.InputPath -Raw).Trim()
        $packet=Get-Content (Join-Path $inputDirectory 'run.json') -Raw
        $packet | Should -Not -Match 'fixture-not-a-credential'
        $inputRun=$packet | ConvertFrom-Json
        $inputRun.Capabilities.Publisher | Should -BeTrue
        $inputRun.Capabilities.GitCredentials | Should -BeTrue
        $inputRun.Capabilities.Deploy | Should -BeExactly unqualified
        $inputRun.Capabilities.RepositoryWrite | Should -Be @('code','pull-requests','workflows')
        $environment=Get-Content $fixture.Environment -Raw | ConvertFrom-Json
        $environment.Content.Trim() | Should -BeExactly 'COPILOT_GITHUB_TOKEN=fixture-not-a-credential'
        Test-Path -LiteralPath $environment.Path | Should -BeFalse
        $retained=(Get-Content $fixture.Receipt -Raw | ConvertFrom-Json).Container
        $resume=Invoke-TransportFixture $fixture -Container $retained `
            -Decision ([pscustomobject]@{EventId='host-gate';Reason='Preserve the human gate; inspect local progress.'})
        $resume.Code | Should -Be 43 -Because $resume.Output
        $commands=@(Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json })
        @($commands | Where-Object { $_.Arguments[0] -ceq 'create' }).Count | Should -Be 1
        @($commands | Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 2
        $inspection=Get-Content $fixture.Inspection -Raw | ConvertFrom-Json
        ($inspection.Config.Labels.'skalary.ci.pilot' | ConvertFrom-Json).Repository | Should -BeExactly 'jIRI-san/qz'
        $plan=Get-Content (Join-Path $fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root `
            "docs\implementation-plans\$script:folder\plan.md") -Raw
        $plan | Should -Match '\[ \] 1.2'
    }

    It 'test:CiContainer.QzPilotAdmission refuses duplicate fresh starts without replacing or restarting retained work' {
        $fixture=New-TransportFixture pilot-duplicate -OwnerOnly -Pilot
        (Invoke-TransportFixture $fixture).Code | Should -Be 42
        $retained=(Get-Content $fixture.Receipt -Raw | ConvertFrom-Json).Container
        $inspection=Get-Content $fixture.Inspection -Raw
        $inputPath=Get-Content $fixture.InputPath -Raw
        $head=Invoke-FixtureGit $fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root @('rev-parse','HEAD')
        $duplicate=Invoke-TransportFixture $fixture
        $duplicate.Code | Should -Be 42
        $duplicate.Output | Should -Match 'QZ pilot container creation refused'
        (Get-Content $fixture.Inspection -Raw) | Should -BeExactly $inspection
        (Get-Content $fixture.InputPath -Raw) | Should -BeExactly $inputPath
        (Invoke-FixtureGit $fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root @('rev-parse','HEAD')) | Should -BeExactly $head
        $alternate=Invoke-TransportFixture $fixture -Container another-owner `
            -Decision ([pscustomobject]@{EventId='host-gate';Reason='Inspect local progress.'})
        $alternate.Code | Should -Be 42
        $alternate.Output | Should -Match 'original run-owned container'
        $unverified=Invoke-TransportFixture $fixture -Container $retained
        $unverified.Code | Should -Be 42
        $unverified.Output | Should -Match 'Resume requires the operator response'
        $commands=@(Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json })
        $creates=@($commands | Where-Object { $_.Arguments[0] -ceq 'create' })
        $creates.Count | Should -Be 2
        foreach ($create in $creates) {
            $create.Arguments[[Array]::IndexOf($create.Arguments,'--name')+1] | Should -BeExactly $retained
            $create.Arguments | Should -Not -Contain '--replace'
            Test-Path -LiteralPath $create.Arguments[[Array]::IndexOf($create.Arguments,'--env-file')+1] | Should -BeFalse
        }
        @($commands | Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 1
    }

    It 'test:CiContainer.QzPilotAdmission refuses write reach without the host grant before any Podman operation' {
        $fixture=New-TransportFixture pilot-no-grant -OwnerOnly -Pilot
        $fixture.PSObject.Properties.Remove('PilotGrant')
        $fixture | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 42
        $result.Output | Should -Match 'capability admission failed'
        Test-Path $fixture.Commands | Should -BeFalse
    }

    foreach ($case in @(
        @{Group='target'; Fields=@('Repository','Plan','Base','Criteria','Marker','Run','Credential')}
        @{Group='runtime'; Fields=@('Image','Native','Scope','Issue','MissingBinding','Reach','DeploymentReach','CommaJoinedWrite')}
    )) {
    It "test:CiContainer.QzPilotAdmission refuses changed or missing bindings $($case.Group) before create or start" -TestCases $case {
        param($Group, $Fields)
        $fixture=New-TransportFixture "pilot-drift-$Group" -OwnerOnly -Pilot
        $original=$fixture | ConvertTo-Json -Depth 40
        foreach ($field in $Fields) {
            $changed=$original | ConvertFrom-Json
            switch ($field) {
                Repository {
                    Invoke-FixtureGit $changed.Declaration.RevisionSet.Repositories[0].Root `
                        @('remote','set-url','origin','https://github.com/jIRI-san/not-qz.git') | Out-Null
                }
                Plan { $changed.Declaration.RevisionSet.PlanId='abc123' }
                Base { $changed.Declaration.RevisionSet.Repositories[0].Base='b'*40 }
                Criteria { $changed.Declaration.RevisionSet.CriteriaCommit='b'*40 }
                Marker { $changed.Declaration.RevisionSet.Marker='sha256:'+('b'*64) }
                Run { $changed.Declaration.RunId='another-run' }
                Credential { $changed | Add-Member -NotePropertyName Token -NotePropertyValue 'another-synthetic-credential' }
                Image { $changed.Declaration.Identity.DockerImageId='sha256:'+('b'*64) }
                Native { $changed.Declaration.Identity.NativeRevision='b'*40 }
                Scope { $changed.Declaration.Scope=@('other.txt') }
                Issue { $changed.PilotGrant.Issue=4 }
                MissingBinding { $changed.PilotGrant.PSObject.Properties.Remove('Declaration') }
                Reach { $changed.Capabilities.Publisher=$false }
                DeploymentReach { $changed.Capabilities.Deploy=$true }
                CommaJoinedWrite { $changed.Capabilities.RepositoryWrite=@('code,pull-requests,workflows') }
            }
            $changed | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
            $result=Invoke-TransportFixture $fixture -Container fake-container
            $result.Code | Should -Be 42 -Because $field
            $result.Output | Should -Match 'capability admission failed' -Because $field
            Test-Path $fixture.Commands | Should -BeFalse -Because $field
            Invoke-FixtureGit $changed.Declaration.RevisionSet.Repositories[0].Root `
                @('remote','set-url','origin','https://github.com/jIRI-san/qz.git') | Out-Null
        }
    }
    }

    It 'test:CiContainer.QzPilotAdmission refuses retained grant or capability drift before restarting' {
        $fixture=New-TransportFixture pilot-resume-drift -OwnerOnly -Pilot
        (Invoke-TransportFixture $fixture).Code | Should -Be 42
        $retained=(Get-Content $fixture.Receipt -Raw | ConvertFrom-Json).Container
        $original=Get-Content $fixture.Inspection -Raw
        foreach ($label in @('skalary.ci.pilot','skalary.ci.capabilities','skalary.ci.credential','skalary.ci.declaration',
            'missing-pilot')) {
            $inspection=$original | ConvertFrom-Json
            if ($label -ceq 'missing-pilot') { $inspection.Config.Labels.PSObject.Properties.Remove('skalary.ci.pilot') }
            else { $inspection.Config.Labels.$label='changed' }
            $inspection | ConvertTo-Json -Depth 40 | Set-Content $fixture.Inspection
            $result=Invoke-TransportFixture $fixture -Container $retained `
                -Decision ([pscustomobject]@{EventId='host-gate';Reason='Inspect local progress.'})
            $result.Code | Should -Be 42
            $result.Output | Should -Match 'Retained container identity'
        }
        $commands=@(Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json })
        @($commands | Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 1
        @($commands | Where-Object { $_.Arguments[0] -ceq 'create' }).Count | Should -Be 1
    }

    It 'test:CiContainer.TransportInput exports only each admitted branch and excludes unrelated objects' {
        $fixture=New-TransportFixture input
        $hostRoot=$fixture.Declaration.RevisionSet.Repositories[0].Root
        Invoke-FixtureGit $hostRoot @('switch','-qc','unrelated-local') | Out-Null
        Set-Content (Join-Path $hostRoot 'outside.txt') 'unrelated fixture content'
        $unrelated=Commit-Fixture $hostRoot
        Invoke-FixtureGit $hostRoot @('tag','unrelated-tag') | Out-Null
        Invoke-FixtureGit $hostRoot @('update-ref','refs/stash',$unrelated) | Out-Null
        Invoke-FixtureGit $hostRoot @('update-ref','refs/remotes/other/topic',$unrelated) | Out-Null
        Invoke-FixtureGit $hostRoot @('switch','-q','main') | Out-Null
        $result=Invoke-TransportFixture $fixture
        $result.Output | Should -Not -Match 'Recovery export failed'
        $result.Code | Should -Be 42
        $inputDirectory=(Get-Content $fixture.InputPath -Raw).Trim()
        foreach ($repository in $fixture.Declaration.RevisionSet.Repositories) {
            $refs=@(Test-CiContainerBundle $repository -Path (Join-Path $inputDirectory "$($repository.Id).bundle"))
            $refs.Count | Should -Be 1
            $refs[0].Name | Should -BeExactly 'refs/heads/main'
            $refs[0].Commit | Should -BeExactly $script:seedCommit
        }
        $copy=Join-Path $fixture.Root 'input-object-check'
        & $script:git clone --quiet --no-checkout (Join-Path $inputDirectory 'owner.bundle') $copy
        $LASTEXITCODE | Should -Be 0
        & $script:git -C $copy cat-file -e $unrelated 2>$null
        $LASTEXITCODE | Should -Not -Be 0
    }

    It 'test:CiContainer.TransportRecovery exports committed progress, journal, blocker and exact usage before returning a stop' {
        $fixture=New-TransportFixture recovery -Progress
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 42 -Because $result.Output
        $receipt=Get-Content $fixture.Receipt -Raw | ConvertFrom-Json
        $receipt.Accepted | Should -BeFalse
        $receipt.FeedbackTerminal | Should -BeNullOrEmpty
        $receipt.Blocker.Reason | Should -BeExactly 'Approve human gate 1.2 before dependent work.'
        Test-Path (Join-Path $receipt.RecoveryPath 'journal.jsonl') | Should -BeTrue
        Test-Path (Join-Path $receipt.RecoveryPath $receipt.Usage[0].Path) | Should -BeTrue
        $packet=Read-CiContainerRecovery $fixture.Declaration `
            -AttemptId (Get-Content (Join-Path $receipt.RecoveryPath 'recovery.json') -Raw | ConvertFrom-Json).AttemptId `
            -Directory $receipt.RecoveryPath -ExitCode 42
        $packet.Repositories[0].Commit | Should -Not -Be $script:seedCommit
        @($packet.Repositories[0].Refs.Name) | Should -Contain "refs/heads/skalary-ci-$($fixture.Declaration.RunId)-first"
        @($packet.Repositories[0].Refs.Name | Where-Object { $_ -match 'unrelated|refs/stash|refs/remotes/' }).Count |
            Should -Be 0
    }

    It 'test:FactoryFeedback.TerminalReplay exposes a verified Podman terminal failure without granting delivery acceptance' {
        $fixture=New-TransportFixture feedback-failure -Progress -OwnerOnly -StopCode 7
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 7 -Because $result.Output
        $receipt=Get-Content $fixture.Receipt -Raw | ConvertFrom-Json
        $receipt.Accepted | Should -BeFalse
        $receipt.FeedbackTerminal.Terminal | Should -Be 'terminal-failure'
        $receipt.FeedbackTerminal.CallerStage | Should -Be 'implementation'
        $receipt.FeedbackTerminal.Accepted | Should -BeFalse
        $receipt.FeedbackTerminal.Sources[0].Repo | Should -Be 'owner'
        $receipt.FeedbackTerminal.Artifacts[0].Commit | Should -Not -Be $script:seedCommit
        $receipt.FeedbackTerminal.RecoveryPath | Should -Be $receipt.RecoveryPath
        @((Get-Content $fixture.Commands | ConvertFrom-Json) | Where-Object {
            $_.Arguments[0] -cin @('run','exec')
        }).Count | Should -Be 0
    }

    It 'test:CiContainer.TransportResume relays a human-only host commit without redispatch' {
        $fixture=New-TransportFixture resume -Progress -OwnerOnly
        $result=Invoke-TransportFixture $fixture -ApproveAndResume
        $result.Code | Should -Be 43 -Because $result.Output
        $workerRoot=$fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root
        $workerPlan=Join-Path $workerRoot "docs\implementation-plans\$script:folder\plan.md"
        Get-Content $workerPlan -Raw | Should -Match '\[x\] 1\.1'
        Get-Content $workerPlan -Raw | Should -Match '\[x\] 1\.2'
        Get-Content $workerPlan -Raw | Should -Match '\[ \] 2\.1'
        $state=Get-Content $fixture.ResumedState -Raw | ConvertFrom-Json
        @($state.Accepted) | Should -Be @('first')
        @($state.Ready) | Should -Be @('second')
        Test-Path -LiteralPath $fixture.Control | Should -BeFalse
        Test-Path -LiteralPath $fixture.Approval | Should -BeFalse
        $beforeSecondResume=Invoke-FixtureGit $workerRoot @('rev-parse','HEAD')
        $journalPath=Join-Path (Split-Path $workerPlan -Parent) "assets\coordination-$($fixture.Declaration.RunId).jsonl"
        $journalHash=(Get-FileHash -LiteralPath $journalPath).Hash
        $attempt=(Get-Content (Join-Path $fixture.Return 'recovery.json') -Raw | ConvertFrom-Json).AttemptId
        { Receive-CiContainerResume $fixture.WorkerDeclaration -AttemptId $attempt `
            -ControlDirectory $fixture.ControlDirectory -RecoveryDirectory $fixture.Return } |
            Should -Throw '*explicit operator response*'
        Invoke-FixtureGit $workerRoot @('rev-parse','HEAD') | Should -BeExactly $beforeSecondResume
        (Get-FileHash -LiteralPath $journalPath).Hash | Should -BeExactly $journalHash
        $receipt=Get-Content $fixture.Receipt -Raw | ConvertFrom-Json
        Test-Path (Join-Path $receipt.RecoveryPath 'ci-control') | Should -BeFalse
        $commands=@(Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json })
        @($commands | Where-Object { $_.Arguments[0] -ceq 'create' }).Count | Should -Be 1
        @($commands | Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 2
        @($commands | Where-Object { $_.Arguments[0] -ceq 'cp' } | ForEach-Object { $_.Arguments[2] }) |
            Should -Contain 'fake-container:/tmp/ci-control/resume.json'
        @($commands | Where-Object { $_.Arguments[0] -ceq 'cp' } | ForEach-Object { $_.Arguments[2] }) |
            Should -Contain 'fake-container:/tmp/ci-control/approval.bundle'
    }

    It 'test:CiContainer.HumanAuthority requires explicit authority against original bases, not the current approved host head' {
        $fixture=New-TransportFixture human-authority
        $hostRoot=$fixture.Declaration.RevisionSet.Repositories[0].Root
        $hostPlan=Join-Path $hostRoot "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $hostPlan ((Get-Content $hostPlan -Raw).Replace('- [ ] 1.2','- [x] 1.2')) -NoNewline
        $approval=Get-CiContainerHostApproval $fixture.Declaration.RevisionSet -Commit (Commit-Fixture $hostRoot)
        @($approval.Steps) | Should -Be @('1.2')
        $workerRoot=$fixture.WorkerDeclaration.RevisionSet.Repositories[0].Root
        $workerPlan=Join-Path $workerRoot "docs\implementation-plans\$script:folder\plan.md"
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace('- [ ]','- [x]')) -NoNewline
        $source=Commit-Fixture $workerRoot
        $sourceSet=[pscustomobject]@{Repositories=$fixture.Declaration.RevisionSet.Repositories
            Slices=$fixture.Declaration.RevisionSet.Slices;Owner='owner';PlanId='d1ead9';RunId=$fixture.Declaration.RunId}
        $sources=@(@{Repo='owner';Commit=$source},@{Repo='foreign';Commit=$script:seedCommit})
        $module=Get-Module CiContainer
        { & $module { param($set,$sources,$repos) Assert-CiContainerSource $set $sources $repos } `
            $sourceSet $sources $fixture.WorkerDeclaration.RevisionSet.Repositories } |
            Should -Throw '*unauthorized human approval*'
        & $module { param($set,$sources,$repos) Assert-CiContainerSource $set $sources $repos -ApprovedHumanStep '1.2' } `
            $sourceSet $sources $fixture.WorkerDeclaration.RevisionSet.Repositories
    }

    It 'test:CiContainer.TransportRefusal rejects stale decisions, lost containers and arbitrary new heads without a restart' {
        $fixture=New-TransportFixture refused
        (Invoke-TransportFixture $fixture).Code | Should -Be 42
        $decision=[pscustomobject]@{EventId='stale-gate';Reason='Operator response to a different pause.'}
        $wrong=Invoke-TransportFixture $fixture $decision fake-container
        $wrong.Code | Should -Be 42
        $wrong.Output | Should -Match 'exact exported blocker'
        @((Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json }) |
            Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 1
        $lost=Invoke-TransportFixture $fixture $decision lost-container
        $lost.Code | Should -Be 42
        $lost.Output | Should -Match 'Retained container unavailable'
        $hostRoot=$fixture.Declaration.RevisionSet.Repositories[0].Root
        Set-Content (Join-Path $hostRoot 'version.txt') 'arbitrary changed head'
        $changed=Commit-Fixture $hostRoot
        { Get-CiContainerHostApproval $fixture.Declaration.RevisionSet -Commit $changed } |
            Should -Throw '*changed source or criteria*'
        $decision=[pscustomobject]@{EventId='host-gate';Reason='Unapproved source change.';ApprovalCommit=$changed}
        $refused=Invoke-TransportFixture $fixture $decision fake-container
        $refused.Code | Should -Be 42 -Because $refused.Output
        $refused.Output | Should -Match 'reconfirmation for material changes'
    }

    It 'test:VersionAdvisory.Resume test:CiContainer.TransportFeed delivers a supplied feed to the retained run without rebuilding' {
        $fixture=New-TransportFixture feed -StopCode 43 -OwnerOnly
        (Invoke-TransportFixture $fixture).Code | Should -Be 43
        $current = $fixture.Declaration.Identity | ConvertTo-Json | ConvertFrom-Json
        $current.DockerImageId = 'sha256:' + ('b' * 64)
        $current.CliVersion = '2.0.0'
        $fixture | Add-Member -NotePropertyName CurrentIdentity -NotePropertyValue $current
        $fixture | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
        $feed=Join-Path $fixture.Root 'operator-feed'
        New-Item -ItemType Directory $feed | Out-Null
        Set-Content (Join-Path $feed 'fixture.package') 'supplied package bytes'
        $decision=[pscustomobject]@{EventId='host-gate';Reason='Operator supplied the requested offline feed.'
            FeedPath=$feed}
        $result=Invoke-TransportFixture $fixture $decision fake-container
        $result.Code | Should -Be 43 -Because $result.Output
        $result.Output | Should -Match 'Current image selection differs'
        (Get-Content $fixture.Receipt -Raw | ConvertFrom-Json).FeedbackTerminal | Should -BeNullOrEmpty
        Get-Content (Join-Path $fixture.Feed 'fixture.package') -Raw | Should -Match 'supplied package bytes'
        $control=Get-Content $fixture.Control -Raw | ConvertFrom-Json
        $control.FeedDirectory | Should -BeExactly "/tmp/ci-resume-feed-$($control.RecoverySha256)"
        $control.RuntimeObservation.DockerImageId | Should -BeExactly $current.DockerImageId
        $commands=@(Get-Content $fixture.Commands | ForEach-Object { $_ | ConvertFrom-Json })
        @($commands | Where-Object { $_.Arguments[0] -ceq 'create' }).Count | Should -Be 1
        @($commands | Where-Object { $_.Arguments[0] -ceq 'start' }).Count | Should -Be 2
        @($commands | Where-Object { $_.Arguments[0] -ceq 'image' }).Count | Should -Be 1
        $created = @($commands | Where-Object { $_.Arguments[0] -ceq 'create' })[0].Arguments
        $created | Should -Contain $fixture.Declaration.Identity.DockerImageId
        $created | Should -Not -Contain $current.DockerImageId
    }

    It 'test:CiContainer.TransportInterruption preserves committed recovery before returning 143' {
        $interrupted=New-TransportFixture interrupted -StopCode 143
        $stop=Invoke-TransportFixture $interrupted
        $stop.Code | Should -Be 143 -Because $stop.Output
        $receipt=Get-Content $interrupted.Receipt -Raw | ConvertFrom-Json
        $receipt.Accepted | Should -BeFalse
        $receipt.FeedbackTerminal | Should -BeNullOrEmpty
        Test-Path (Join-Path $receipt.RecoveryPath 'owner.bundle') | Should -BeTrue
    }

    It 'test:CiContainer.TransportExportFailure reports original stop and failed export, never host recovery success' {
        $fixture=New-TransportFixture export-failure
        $fixture | Add-Member -NotePropertyName FailRecoveryCopy -NotePropertyValue $true
        $fixture | ConvertTo-Json -Depth 40 | Set-Content $fixture.StatePath
        $result=Invoke-TransportFixture $fixture
        $result.Code | Should -Be 70 -Because $result.Output
        $result.Output | Should -Match 'Recovery export failed after container exit 42'
        Test-Path $fixture.Receipt | Should -BeFalse
    }
}
