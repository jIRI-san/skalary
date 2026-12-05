#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$DemoRoot,
    [ValidateSet('All', 'IncrementalDiff', 'IndependentSibling', 'LayerReadiness', 'Guards', 'MovedTarget', 'SameFileGap', 'MultiSlice', 'ReconfirmedCriteria', 'ChecklistGap', 'AssignmentGap',
        'Resume', 'ResumeUpper', 'CombinedReadiness', 'CombinedFailure', 'StaleWholeReview', 'MovedReadinessRef',
        'HumanGate', 'OmittedAi', 'TerminalFeedback', 'TerminalReplay', 'TerminalOptOut',
        'TerminalFailedCheck', 'TerminalStaleReview', 'LayerOnlyFeedback', 'TerminalMovedRef', 'TerminalDirtySource',
        'LowerFeedback', 'ResumeAndRestack', 'RepairConflict', 'ConcurrentRepair', 'StaleBase', 'UncertainRepair')]
    [string]$Scenario = 'All'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Import-Module (Join-Path $repo 'scripts\skalary\CiCoordination.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $repo 'plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $repo 'plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.psm1') -Force -DisableNameChecking
. (Join-Path $PSScriptRoot 'IntentMonitorFixture.ps1')
$retain = [bool]$DemoRoot
if (-not $DemoRoot) { $DemoRoot = Join-Path ([IO.Path]::GetTempPath()) ('review-layers-' + [guid]::NewGuid().ToString('N')) }
if (Test-Path -LiteralPath $DemoRoot) { throw 'DemoRoot must be a new disposable directory.' }
$fixture = $null
try {
    $fixture = New-IntentFixture -Root $DemoRoot -Recovery -Unattended -SourceOnly
    $root = $fixture.Root
    $default = if ($Scenario -cin @('All', 'Guards')) { Get-CiDeliveryPlan -RepoRoot $root -PlanReference abc123 }
    $setup = Invoke-FactoryLoopSetup -Action preview -RepoRoot $root
    Invoke-FactoryLoopSetup -Action apply -RepoRoot $root -ExpectedDigest $setup.digest | Out-Null
    Copy-Item (Join-Path $repo 'tests\factory-loop\fixtures\PreMergeProvider.ps1') `
        (Join-Path $root 'scripts\factory-loop\FactoryLoop.Adapter.ps1') -Force
    $configPath = Join-Path $root '.factory-loop\factory-loop.json'
    $config = Get-Content $configPath -Raw | ConvertFrom-Json -AsHashtable
    $config.mode = 'live'
    $config.preMerge = @{ providerId = 'fixture'; repositoryId = 'fixture/consumer'; requiredCheck = 'layer-check' }
    $config | ConvertTo-Json -Depth 20 | Set-Content $configPath
    Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"passed"}'
    Set-Content (Join-Path $root '.gitignore') ".factory-loop/`n"
    $cut = [ordered]@{
        Decision = 'DEC-3'; UltimateBase = @{ Branch = 'main' }
        WholePlanReview = 'One exact combined-source review after all layers; no aggregate final PR.'
        Layers = @(
            @{ Id = 'A'; Outcome = 'Return A'; Branch = 'feature/A'; Parent = $null; Slices = @('a'); Proof = @('test:Demo.A') }
            @{ Id = 'B'; Outcome = 'Extend A with B'; Branch = 'feature/B'; Parent = 'A'; Slices = @('b'); Proof = @('test:Demo.B') }
            @{ Id = 'C'; Outcome = 'Return independent C'; Branch = 'feature/C'; Parent = $null; Slices = @('c'); Proof = @('test:Demo.C') }
        )
    }
    $grouped = $Scenario -cin @('MultiSlice', 'ChecklistGap', 'AssignmentGap')
    $terminal = $Scenario -cin @('HumanGate', 'OmittedAi', 'TerminalFeedback', 'TerminalReplay',
        'TerminalOptOut', 'TerminalFailedCheck', 'TerminalStaleReview', 'LayerOnlyFeedback',
        'TerminalMovedRef', 'TerminalDirtySource')
    $readiness = $terminal -or $Scenario -cin @('CombinedReadiness', 'CombinedFailure', 'StaleWholeReview', 'MovedReadinessRef')
    $repair = $Scenario -cin @('Resume', 'ResumeUpper', 'LowerFeedback', 'ResumeAndRestack', 'RepairConflict', 'ConcurrentRepair', 'StaleBase', 'UncertainRepair')
    if ($repair) { $cut.Layers = @($cut.Layers | Where-Object { $_.Id -cne 'C' -and ($Scenario -cne 'Resume' -or $_.Id -ceq 'A') }) }
    if ($grouped) {
        $cut.Layers[0].Slices = @('a', 'b')
        $cut.Layers = @($cut.Layers | Where-Object Id -CNE B)
    }
    if ($Scenario -ceq 'LayerReadiness' -or $readiness) { $cut.Layers = @($cut.Layers | Where-Object Id -CEQ A) }
    $decisions = Join-Path $fixture.Plan 'assets\decisions.md'
    Add-Content $decisions ("`n- DEC-3: Opt in to vertical review layers; only the named host may publish unmerged PRs.`n`n" +
        '```review-layers' + "`n" + (ConvertTo-Json $cut -Depth 12) + "`n" + '```')
    $planFile = Join-Path $fixture.Plan 'plan.md'
    $separated = [regex]::Replace((Get-Content $planFile -Raw), '(?m)^- \[ \] [^\r\n]*', {
        param($match)
        $match.Value + "`n`n`n`n"
    })
    if ($Scenario -cin @('LayerReadiness', 'Resume') -or $readiness) {
        $separated = $separated -replace '(?m)^- \[ \] 1\.[23] [^\r\n]*\r?\n', ''
    }
    if ($readiness -and $Scenario -cne 'HumanGate') {
        $separated = $separated -replace '(?m)^- \[ \] 1\.4 [^\r\n]*\r?\n?', ''
    }
    if ($Scenario -ceq 'OmittedAi') { $separated += "`n- [ ] 1.5 Omitted AI outcome ``S```n" }
    Set-Content $planFile $separated -NoNewline
    $planRelative = [IO.Path]::GetRelativePath($root, $planFile)
    $confirm = Join-Path $repo 'scripts\skalary\Set-PlanStage.ps1'
    & $confirm -PlanFile $planFile -Stage drafted -ConfirmPlanningContext | Out-Null
    Invoke-IntentFixtureGit $root @('add', '--', '.gitignore', 'scripts', 'docs') | Out-Null
    Invoke-IntentFixtureGit $root @('commit', '-qm', 'Confirm vertical delivery cut and project adapter') | Out-Null
    $base = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
    Invoke-IntentFixtureGit $root @('switch', '-qc', 'feature/delivery') | Out-Null
    $sameFile = $Scenario -ceq 'SameFileGap' -or $grouped
    $sliceDefinitions = @(
        @{ Id = 'a'; StepId = '1.1'; Repo = 'local'; Dependencies = @()
            WritePath = @(if ($sameFile) { 'implementation.txt' } elseif ($Scenario -ceq 'ReconfirmedCriteria') { 'A.ps1'; 'docs' } else { 'A.ps1' })
            InterfaceOwner = 'local' }
        @{ Id = 'b'; StepId = '1.2'; Repo = 'local'; Dependencies = @('a')
            WritePath = @(if ($sameFile) { 'implementation.txt' } else { 'B.ps1' }); InterfaceOwner = 'local' }
        @{ Id = 'c'; StepId = '1.3'; Repo = 'local'; Dependencies = @(); WritePath = @('C.ps1'); InterfaceOwner = 'local' }
    )
    if ($Scenario -cin @('LayerReadiness', 'Resume') -or $readiness) { $sliceDefinitions = @($sliceDefinitions | Where-Object Id -CEQ a) }
    $set = New-CiRevisionSet -Owner local -PlanReference abc123 `
        -Repository @(@{ Id = 'local'; Root = $root; Branch = 'feature/delivery'; Base = $base }) `
        -Slice $sliceDefinitions -Verification 'test:Demo.Combined'
    $start = Join-Path $repo 'plugins\factory-loop\skills\factory-loop\scripts\Start-FactoryLoopChain.ps1'
    $chain = & $start -RepoRoot $root -ChainId layer-demo -WorkItemId '#7' -PlanReference abc123 `
        -Branch feature/delivery -SourceSha $base -PublicationOwner host-owner | ConvertFrom-Json
    $dispatchBase = $base
    if ($Scenario -ceq 'SameFileGap') {
        Add-Content (Join-Path $root 'implementation.txt') 'OTHER-FEATURE'
        Invoke-IntentFixtureGit $root @('add', '--', 'implementation.txt') | Out-Null
        Invoke-IntentFixtureGit $root @('commit', '-qm', 'Unaccepted feature before A dispatch') | Out-Null
        $dispatchBase = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
    }
    if ($Scenario -ceq 'ReconfirmedCriteria') {
        Add-Content (Join-Path $fixture.Plan 'assets\requirements.md') '- New confirmed requirement under the same layer cut.'
        & $confirm -PlanFile $planFile -Stage drafted -ConfirmPlanningContext | Out-Null
        Invoke-IntentFixtureGit $root @('add', '--', 'docs') | Out-Null
        Invoke-IntentFixtureGit $root @('commit', '-qm', 'Confirm newer criteria without changing the layer cut') | Out-Null
        $dispatchBase = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        $set = New-CiRevisionSet -Owner local -PlanReference abc123 `
            -Repository @(@{ Id = 'local'; Root = $root; Branch = 'feature/delivery'; Base = $dispatchBase }) `
            -Slice $sliceDefinitions -Verification 'test:Demo.Combined'
    }
    $workspaces = @{}
    $heads = @{}
    $outcomes = if ($Scenario -cin @('LayerReadiness', 'Resume', 'MovedTarget', 'SameFileGap', 'ReconfirmedCriteria') -or $readiness) { @('A') }
        elseif ($Scenario -ceq 'IndependentSibling') { @('C') }
        elseif ($grouped -or $repair -or $Scenario -ceq 'IncrementalDiff') { @('A', 'B') } else { @('A', 'C', 'B') }
    foreach ($id in $outcomes) {
        $branchBase = if ($id -ceq 'B') { $heads.A } else { $dispatchBase }
        $continuingLayer = $grouped -and $id -ceq 'B'
        $workspace = if ($continuingLayer) { $workspaces.A } else { Join-Path $DemoRoot $id }
        $workspaces[$id] = $workspace
        if (-not $continuingLayer) {
            Invoke-IntentFixtureGit $root @('worktree', 'add', '-qb', "feature/$id", $workspace, $branchBase) | Out-Null
        }
        $productPath = if ($sameFile) { 'implementation.txt' } else { "$id.ps1" }
        if ($sameFile) { Add-Content (Join-Path $workspace $productPath) "ACCEPTED-$id" }
        else {
            $behavior = if ($id -ceq 'B') { '(& (Join-Path $PSScriptRoot ''A.ps1'')) + '' B''' } else { "'$id'" }
            Set-Content (Join-Path $workspace $productPath) $behavior
        }
        $step = switch ($id) { A { '1.1' }; B { '1.2' }; C { '1.3' } }
        $workerPlan = Join-Path $workspace $planRelative
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace("[ ] $step", "[x] $step").Replace("[~] $step", "[x] $step")) -NoNewline
        Invoke-IntentFixtureGit $workspace @('add', '--', $productPath, $planRelative) | Out-Null
        Invoke-IntentFixtureGit $workspace @('commit', '-qm', "Implement vertical outcome $id") | Out-Null
        $integration = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        $result = if ($repair -or $readiness) {
            [pscustomobject]@{
                SliceId = $id.ToLowerInvariant(); Repo = 'local'; StartCommit = $branchBase
                ResultCommit = (Invoke-IntentFixtureGit $workspace @('rev-parse', 'HEAD')); IntegrationCommit = $integration
            }
        } else {
            Test-CiSliceResult $set -SliceId $id.ToLowerInvariant() -WorkerRoot $workspace `
                -ExpectedIntegrationCommit $integration -ExpectedStartCommit $branchBase
        }
        $heads[$id] = $result.ResultCommit
        if ($id -ceq 'B' -and -not $continuingLayer) { $upperResult = $result; continue }
        Invoke-IntentFixtureGit $root @('merge', '--no-edit', $result.ResultCommit) | Out-Null
        $integrated = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        if ($repair -or $readiness) { $result.IntegrationCommit = $integrated; $set.Accepted += $result }
        else { Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $integrated }
        if ($continuingLayer) { $heads.A = $result.ResultCommit }
        if ($grouped -and $id -ceq 'A') {
            $ownerPlan = Join-Path $root $planRelative
            if ($Scenario -ceq 'ChecklistGap') {
                Set-Content $ownerPlan ((Get-Content $ownerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
            }
            elseif ($Scenario -ceq 'AssignmentGap') {
                Set-Content $ownerPlan ((Get-Content $ownerPlan -Raw).Replace('Later recovery', 'Unrelated assignment')) -NoNewline
            }
            else { Set-Content $ownerPlan ((Get-Content $ownerPlan -Raw).Replace('[ ] 1.2', '[~] 1.2')) -NoNewline }
            Invoke-IntentFixtureGit $root @('add', '--', $planRelative) | Out-Null
            Invoke-IntentFixtureGit $root @('commit', '-qm', 'Record owner progress between accepted layer ranges') | Out-Null
            $heads.A = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
            Invoke-IntentFixtureGit $workspace @('merge', '--ff-only', $heads.A) | Out-Null
        }
    }
    $proofState = @{ Lower = 'A'; Calls = @() }
    $verify = {
        param($Source, $Proof)
        $workspace = $workspaces[$Source.LayerId]
        $tip = @(& git -C $workspace rev-parse HEAD)
        if ($LASTEXITCODE -ne 0 -or ($tip -join '') -cne $Source.Head) { return $false }
        $dirty = @(& git -C $workspace status --porcelain --untracked-files=all)
        if ($LASTEXITCODE -ne 0 -or $dirty.Count) { return $false }
        if ($sameFile) {
            return (Get-Content (Join-Path $workspace 'implementation.txt') -Raw).Contains('ACCEPTED-A')
        }
        $proofState.Calls += @{ Layer = $Source.LayerId; Head = $Source.Head; Base = $Source.BaseHead }
        $expected = if ($Source.LayerId -ceq 'B') { "$($proofState.Lower) B" }
            elseif ($Source.LayerId -ceq 'A') { $proofState.Lower } else { $Source.LayerId }
        ($Proof -join ',') -ceq "test:Demo.$($Source.LayerId)" -and
            (& (Join-Path $workspace "$($Source.LayerId).ps1")) -ceq $expected
    }.GetNewClosure()
    $common = @{
        RevisionSet = $set; RunId = 'layer-demo'; WriterId = 'host-owner'
        Verify = $verify; Approach = 'Add this vertical behavior using the existing local scripts.'
        PublicationAuthorized = $true
    }
    $providerPath = Join-Path $root '.factory-loop\provider-fixture.json'
    if ($repair -or $readiness) {
        if ($Scenario -ceq 'Resume') {
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"crash-after"}'
            $lost = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A -WarningAction SilentlyContinue
            $restart = & $start -RepoRoot $root -ChainId layer-demo -WorkItemId '#7' -PlanReference abc123 `
                -Branch feature/delivery -SourceSha $base -PublicationOwner host-owner | ConvertFrom-Json
            Import-Module (Join-Path $repo 'plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"passed"}'
            $adopted = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
            $state = Get-Content $providerPath -Raw | ConvertFrom-Json
            [pscustomobject]@{
                Lost = $lost.Outcome; Opens = $state.opens; Adopted = $adopted.PullRequestId
                OriginalIds = @($state.pullRequests | ForEach-Object id)
            } | ConvertTo-Json -Depth 10
            return
        }
        if ($repair) {
            Invoke-IntentFixtureGit $root @('merge', '--no-edit', $upperResult.ResultCommit) | Out-Null
            $upperResult.IntegrationCommit = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
            $set.Accepted += $upperResult
        }
        # Restore published PRs; creation/restart has its own public-path case.
        $checkpointPath = Join-Path $root '.factory-loop\checkpoint.json'
        $checkpoint = Get-Content $checkpointPath -Raw | ConvertFrom-Json -AsHashtable
        $provider = @{ opens = $cut.Layers.Count; pullRequests = @(); calls = @() }
        foreach ($layer in $cut.Layers) {
            $parentHead = if ($layer.Parent) { $heads.A } else { $base }
            $parentBranch = if ($layer.Parent) { 'feature/A' } else { 'main' }
            $request = [ordered]@{
                planId = $set.PlanId; criteriaBaselineCommit = $set.CriteriaCommit; criteriaMarker = $set.Marker
                layerId = $layer.Id; branch = $layer.Branch; sourceSha = $heads[$layer.Id]
                baseBranch = $parentBranch; baseSha = $parentHead; parentLayer = $layer.Parent
                proof = @($layer.Proof); wholePlanReview = $cut.WholePlanReview
                title = "$($set.PlanId)/$($layer.Id): $($layer.Outcome)"
                body = "$($layer.Outcome)`n`n$($common.Approach)`n`nRelates to #7"
            }
            $prId = if ($layer.Id -ceq 'A') { 'PR-1' } else { 'PR-2' }
            $checkpoint.reviewLayers[$layer.Id] = [ordered]@{
                chainId = "layer-demo:layer:$($layer.Id)"; branch = $layer.Branch; expectedSourceSha = $heads[$layer.Id]
                originalRequest = $checkpoint.originalRequest; workItemId = '#7'; planReference = $set.PlanId
                criteriaBaselineCommit = $set.CriteriaCommit; criteriaMarker = $set.Marker; layerRequest = $request
                revision = 0; pollCount = 2; stage = 'ready-for-human-merge'; status = 'completed'
                outcome = 'ready-for-human-merge'; reason = $null; pendingOperation = $null
                pullRequestId = $prId; pullRequestProviderId = "fixture:$prId"; updatedAtUtc = $null
                observedCheck = @{ name = 'layer-check'; status = 'passed'; envelope = 'ok' }
            }
            $provider.pullRequests += @{
                id = $prId; status = 'open'; provider = 'fixture'; repositoryId = 'fixture/consumer'
                branch = $layer.Branch; sourceSha = $heads[$layer.Id]; autoMerge = $false
                operationId = "layer-demo:layer:$($layer.Id):pull-request:open:1"
                baseBranch = $parentBranch; baseSha = $parentHead
                diff = (Invoke-IntentFixtureGit $root @('diff', "$parentHead...$($heads[$layer.Id])"))
            }
        }
        $checkpoint | ConvertTo-Json -Depth 40 | Set-Content $checkpointPath
        $provider | ConvertTo-Json -Depth 30 | Set-Content $providerPath
    }
    if ($repair) {
        if ($Scenario -ceq 'ResumeUpper') {
            [void]$checkpoint.reviewLayers.Remove('B')
            $checkpoint | ConvertTo-Json -Depth 40 | Set-Content $checkpointPath
            $provider.pullRequests = @($provider.pullRequests | Where-Object branch -CNE feature/B)
            $provider.opens = 1
            $provider | ConvertTo-Json -Depth 30 | Set-Content $providerPath
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"crash-after"}'
            $lost = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B -WarningAction SilentlyContinue
            Import-Module (Join-Path $repo 'plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"passed"}'
            $adopted = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B
            $state = Get-Content $providerPath -Raw | ConvertFrom-Json
            [pscustomobject]@{
                Lost = $lost.Outcome; Opens = $state.opens; Adopted = $adopted.PullRequestId
                OriginalIds = @($state.pullRequests | ForEach-Object id)
            } | ConvertTo-Json -Depth 10
            return
        }
        $old = @{ A = $heads.A; B = $heads.B }
        Set-Content (Join-Path $workspaces.A 'A.ps1') "'A2'"
        Invoke-IntentFixtureGit $workspaces.A @('add', '--', 'A.ps1') | Out-Null
        Invoke-IntentFixtureGit $workspaces.A @('commit', '-qm', 'Accepted lower-layer feedback') | Out-Null
        $heads.A = Invoke-IntentFixtureGit $workspaces.A @('rev-parse', 'HEAD')
        Invoke-IntentFixtureGit $root @('merge', '--no-edit', $heads.A) | Out-Null
        $proofState.Lower = 'A2'
        $lowerVisit = $Scenario -cin @('LowerFeedback', 'ConcurrentRepair', 'UncertainRepair')
        if ($lowerVisit) {
            $lowerRepair = Update-CiReviewLayerRevision $set -LayerId A -ExpectedHead $old.A -ExpectedBaseHead $base `
                -Head $heads.A -Verify $verify
        } else {
            @($set.Accepted | Where-Object SliceId -CEQ a)[0].ResultCommit = $heads.A
            @($set.Accepted | Where-Object SliceId -CEQ a)[0].IntegrationCommit = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
            $checkpoint.reviewLayers.A.expectedSourceSha = $heads.A
            $checkpoint.reviewLayers.A.layerRequest.sourceSha = $heads.A
            $checkpoint.reviewLayers.A.status = 'active'; $checkpoint.reviewLayers.A.stage = 'awaiting-checks'
            $checkpoint.reviewLayers.A.outcome = 'waiting-for-checks'
            $checkpoint.reviewLayers.B.status = 'active'; $checkpoint.reviewLayers.B.stage = 'create-pr'
            $checkpoint.reviewLayers.B.outcome = 'rechecking'
            [void]$checkpoint.reviewLayers.B.Remove('observedCheck')
            $checkpoint | ConvertTo-Json -Depth 40 | Set-Content $checkpointPath
            $provider.pullRequests[0].sourceSha = $heads.A
            $provider | ConvertTo-Json -Depth 30 | Set-Content $providerPath
        }
        $mode = switch ($Scenario) {
            ConcurrentRepair { 'concurrent-layer-head' }
            UncertainRepair { 'uncertain-absence' }
            default { 'follow-layer-refs' }
        }
        if ($Scenario -ceq 'UncertainRepair') {
            $provider = Get-Content $providerPath -Raw | ConvertFrom-Json -AsHashtable
            $provider.pullRequests = @($provider.pullRequests | Where-Object branch -CNE feature/A)
            $provider | ConvertTo-Json -Depth 30 | Set-Content $providerPath
        }
        Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') (ConvertTo-Json @{ mode = $mode })
        $lowerReconciled = if ($lowerVisit) {
            Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A -ReconcileChangedSource
        } else { [pscustomobject]@{ Outcome = 'waiting-for-checks' } }
        $invalidated = Get-Content $checkpointPath -Raw | ConvertFrom-Json
        if ($Scenario -ceq 'LowerFeedback') {
            [pscustomobject]@{
                Outcome = $lowerReconciled.Outcome; PullRequestId = $lowerReconciled.PullRequestId
                UpperInvalidated = $invalidated.reviewLayers.B.outcome
                UpperOldCheckRemoved = -not ($invalidated.reviewLayers.B.PSObject.Properties.Name -contains 'observedCheck')
                ActualBehavior = (& (Join-Path $workspaces.A 'A.ps1'))
                Head = $heads.A; AcceptedHead = @($set.Accepted | Where-Object SliceId -CEQ a)[0].ResultCommit
            } | ConvertTo-Json -Depth 10
            return
        }
        if ($Scenario -cin @('ConcurrentRepair', 'UncertainRepair')) {
            $state = Get-Content $providerPath -Raw | ConvertFrom-Json
            [pscustomobject]@{
                Outcome = $lowerReconciled.Outcome; Reason = $lowerReconciled.Reason; Opens = $state.opens
                Actions = @($state.calls | ForEach-Object action); WorkPreserved = (Test-Path (Join-Path $workspaces.B 'B.ps1'))
            } | ConvertTo-Json -Depth 10
            return
        }
        if ($Scenario -ceq 'RepairConflict') {
            Set-Content (Join-Path $workspaces.B 'B.ps1') "'CONCURRENT'"
            Invoke-IntentFixtureGit $workspaces.B @('add', '--', 'B.ps1') | Out-Null
            Invoke-IntentFixtureGit $workspaces.B @('commit', '-qm', 'Concurrent upper-layer work') | Out-Null
        }
        Invoke-IntentFixtureGit $workspaces.B @('merge', '--no-edit', $heads.A) | Out-Null
        $heads.B = Invoke-IntentFixtureGit $workspaces.B @('rev-parse', 'HEAD')
        Invoke-IntentFixtureGit $root @('merge', '--no-edit', $heads.B) | Out-Null
        $refusal = ''
        try {
            $upperRepair = Update-CiReviewLayerRevision $set -LayerId B -ExpectedHead $old.B -ExpectedBaseHead $old.A `
                -Head $heads.B -Verify $verify
        } catch { $refusal = $_.Exception.Message }
        if ($Scenario -ceq 'RepairConflict') {
            [pscustomobject]@{
                Refusal = $refusal; ActualHead = (Invoke-IntentFixtureGit $workspaces.B @('rev-parse', 'HEAD'))
                CandidateHead = $heads.B; ActualBehavior = (& (Join-Path $workspaces.B 'B.ps1'))
                AcceptedHead = @($set.Accepted | Where-Object SliceId -CEQ b)[0].ResultCommit; PreviousHead = $old.B
            } | ConvertTo-Json -Depth 10
            return
        }
        if ($refusal) { throw $refusal }
        $upperReconciled = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B -ReconcileChangedSource
        if ($Scenario -ceq 'StaleBase') {
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"stale-layer-base"}'
        }
        $upperRechecked = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B
        if ($Scenario -ceq 'StaleBase') {
            [pscustomobject]@{ Outcome = $upperRechecked.Outcome; Reason = $upperRechecked.Reason } |
                ConvertTo-Json -Depth 10
            return
        }
        $state = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            OriginalIds = @($state.pullRequests | ForEach-Object id); Opens = $state.opens
            Lower = $lowerReconciled; Upper = $upperRechecked
            UpperInvalidated = $invalidated.reviewLayers.B.outcome
            UpperOldCheckRemoved = -not ($invalidated.reviewLayers.B.PSObject.Properties.Name -contains 'observedCheck')
            PullRequests = $state.pullRequests; NewLowerHead = $heads.A; NewUpperHead = $heads.B
            ProofCalls = $proofState.Calls
            CombinedBehavior = (& (Join-Path $root 'B.ps1'))
            WholePlanReady = $false; LiveProviderQualified = $false; Root = $(if ($retain) { $root } else { 'removed' })
        } | ConvertTo-Json -Depth 30
        return
    }
    if ($readiness) {
        $feedback = $null
        if ($terminal) {
            . (Join-Path $PSScriptRoot 'ReviewLayersFeedbackFixture.ps1')
            $feedback = New-ReviewLayersFeedbackFixture -Set $set -Source $base -OptOut:($Scenario -ceq 'TerminalOptOut')
            $journalRelative = [IO.Path]::GetRelativePath($root, $feedback.Journal.Path)
            Invoke-IntentFixtureGit $root @('add', '--', $journalRelative) | Out-Null
            Invoke-IntentFixtureGit $root @('commit', '-qm', 'Admit local-only terminal callback fixture') | Out-Null
        }
        if ($Scenario -ceq 'TerminalFailedCheck') {
            Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"failed"}'
        }
        $combinedProof = @{ Calls = 0 }
        $combinedVerify = {
            param($Revisions, $Checks)
            $combinedProof.Calls++
            if ($Scenario -ceq 'MovedReadinessRef') {
                $null = & git -C $root update-ref refs/heads/feature/A $base $heads.A
                if ($LASTEXITCODE -ne 0) { throw 'Fixture cannot move the layer during combined verification.' }
            }
            $Scenario -cne 'CombinedFailure' -and ($Checks -join ',') -ceq 'test:Demo.Combined' -and @($Revisions).Count -eq 1 -and
                (& (Join-Path $root 'A.ps1')) -ceq 'A'
        }.GetNewClosure()
        $finalHead = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        # Protocol test data, not a performed review or terminal acceptance.
        if ($terminal) {
            $feedback.TerminalRevision.local = $finalHead
            $feedback.ArtifactRevision.local = $finalHead
            @{ Set = $set; Source = $finalHead; OptOut = $Scenario -ceq 'TerminalOptOut' } |
                ConvertTo-Json -Depth 30 | Set-Content (Join-Path $root '.factory-loop\feedback-replay.json')
        }
        $review = if ($terminal -or $Scenario -cin @('StaleWholeReview', 'MovedReadinessRef')) {
            [pscustomobject]@{
                Kind = 'cr'; Status = 'complete'; Verdict = 'clean'; Scope = @('plan:abc123')
                Source = $(if ($Scenario -cin @('StaleWholeReview', 'TerminalStaleReview')) { $base } else { $finalHead })
                Tasks = @([pscustomobject]@{ Status = 'complete' }); Findings = @()
            }
        } else { $null }
        $refusal = ''
        $actual = $null
        $tick = $null
        $fresh = $null
        try {
            $arguments = @{
                RevisionSet = $set; RunId = 'layer-demo'; WriterId = 'host-owner'
                ExpectedHead = @{ local = $finalHead }; Verify = $verify; VerifyCombined = $combinedVerify
                Approach = @{ A = $common.Approach }; ActiveReviewResult = $review; PublicationAuthorized = $true
            }
            if ($Scenario -ceq 'LayerOnlyFeedback') {
                $null = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
                $null = Invoke-FactoryLoopTick -RepoRoot $root -Feedback $feedback
            }
            else {
                $defer = $Scenario -cin @('TerminalMovedRef', 'TerminalDirtySource')
                $actual = Test-FactoryLoopReviewLayers @arguments -Feedback $(if (-not $defer) { $feedback })
                if ($defer) {
                    if ($Scenario -ceq 'TerminalMovedRef') {
                        Invoke-IntentFixtureGit $root @('update-ref', 'refs/heads/feature/A', $base, $heads.A) | Out-Null
                    } else { Add-Content (Join-Path $root 'A.ps1') "'CONCURRENT'" }
                    $tick = Invoke-FactoryLoopTick -RepoRoot $root -Feedback $feedback
                }
            }
            if ($Scenario -ceq 'TerminalFeedback') {
                $tick = Invoke-FactoryLoopTick -RepoRoot $root -Feedback $feedback
            }
            if ($Scenario -ceq 'TerminalReplay') {
                $executable = (Get-Process -Id $PID).Path
                $freshJson = & $executable -NoProfile -File (Join-Path $PSScriptRoot 'Invoke-ReviewLayersFeedbackReplay.ps1') -RepoRoot $root
                if ($LASTEXITCODE -ne 0) { throw 'Fresh-process terminal replay failed.' }
                $fresh = $freshJson | ConvertFrom-Json
            }
        } catch { $refusal = $_.Exception.Message }
        $deliveryPath = Join-Path $root '.factory-loop\feedback-delivery.json'
        $sends = if (Test-Path $deliveryPath) { (Get-Content $deliveryPath -Raw | ConvertFrom-Json).Sends } else { 0 }
        $terminalEvents = if ($terminal) {
            @(Read-CiCoordinationJournal $feedback.Journal | Select-Object -Skip 1 | Where-Object Kind -CEQ terminal).Count
        } else { 0 }
        $provider = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            CombinedCalls = $combinedProof.Calls; Refusal = $refusal
            WholePlanReady = $null -ne $actual -and $actual.WholePlanReady
            Actual = $actual; Tick = $tick; Fresh = $fresh; Sends = $sends; TerminalEvents = $terminalEvents
            Opens = $provider.opens; ActualPlan = (Get-Content $planFile -Raw); ExpectedSource = $finalHead
            DeliveredKey = $(if (Test-Path $deliveryPath) { (Get-Content $deliveryPath -Raw | ConvertFrom-Json).Key } else { '' })
        } |
            ConvertTo-Json -Depth 10
        return
    }
    if ($Scenario -ceq 'IndependentSibling') {
        $acceptedAtOpen = @($set.Accepted | ForEach-Object SliceId)
        $sibling = Invoke-FactoryLoopReviewLayer @common -LayerId C -Head $heads.C
        $state = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            Independent = $sibling; AcceptedAtOpen = $acceptedAtOpen
            DeclaredLayers = @($cut.Layers | ForEach-Object Id)
            PullRequests = $state.pullRequests; Opens = $state.opens
        } | ConvertTo-Json -Depth 20
        return
    }
    if ($Scenario -ceq 'LayerReadiness') {
        $opened = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
        $green = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
        $beforeTicks = Get-Content $providerPath -Raw | ConvertFrom-Json
        $tick = Invoke-FactoryLoopTick -RepoRoot $root
        $again = Invoke-FactoryLoopTick -RepoRoot $root
        $afterTicks = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            Opened = $opened; Green = $green
            DeclaredSlices = @($cut.Layers | ForEach-Object Slices)
            AcceptedSlices = @($set.Accepted | ForEach-Object SliceId)
            Tick = $tick.outcome; Again = $again.outcome
            OpensBeforeTicks = $beforeTicks.opens; OpensAfterTicks = $afterTicks.opens
            CallsBeforeTicks = @($beforeTicks.calls).Count; CallsAfterTicks = @($afterTicks.calls).Count
        } | ConvertTo-Json -Depth 20
        return
    }
    if ($Scenario -cin @('SameFileGap', 'MultiSlice', 'ReconfirmedCriteria', 'ChecklistGap', 'AssignmentGap')) {
        $refusal = ''
        try { $null = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
        catch { $refusal = $_.Exception.Message }
        $provider = if (Test-Path $providerPath) { Get-Content $providerPath -Raw | ConvertFrom-Json } else { $null }
        $delivery = Get-CiDeliveryPlan -RepoRoot $root -PlanReference abc123
        [pscustomobject]@{
            Refusal = $refusal; Opens = $(if ($provider) { $provider.opens } else { 0 })
            Accepted = $set.Accepted
            Patch = Invoke-IntentFixtureGit $root @('diff', "$base...$($heads.A)", '--', 'implementation.txt')
            PlanPatch = Invoke-IntentFixtureGit $root @('diff', "$base...$($heads.A)", '--', $planRelative)
            OriginalCriteriaCommit = $chain.originalRequest.criteriaBaselineCommit
            CurrentCriteriaCommit = $delivery.CriteriaCommit
            OriginalMarker = $chain.originalRequest.criteriaMarker; CurrentMarker = $delivery.Marker
            CutUnchanged = (ConvertTo-Json $delivery.Cut -Depth 20 -Compress) -ceq
                (ConvertTo-Json $chain.originalRequest.delivery.cut -Depth 20 -Compress)
        } | ConvertTo-Json -Depth 20
        return
    }
    if ($Scenario -ceq 'MovedTarget') {
        Set-Content (Join-Path $root '.factory-loop\provider-scenario.json') '{"mode":"move-layer-target"}'
        $blocked = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
        $state = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            Outcome = $blocked.Outcome; Reason = $blocked.Reason; Opens = $state.opens
            Actions = @($state.calls | ForEach-Object action)
        } | ConvertTo-Json -Depth 10
        return
    }
    function Calls {
        if (Test-Path $providerPath) { return @( (Get-Content $providerPath -Raw | ConvertFrom-Json).calls ).Count }
        return 0
    }
    function Refuse([string]$Name, [scriptblock]$Action) {
        $before = Calls
        $refused = $false
        try { & $Action | Out-Null }
        catch {
            $pattern = switch ($Name) {
                Unaccepted { '*unaccepted*' }
                FailedProof { '*proof failed*' }
                WrongOwner { '*sole host publisher*' }
                ChangedCut { '*Confirmed decisions differs*' }
                StaleHead { '*source or declared base moved*' }
                MovedUltimateBase { '*cut or ultimate base changed*' }
                MissingParentPr { '*Parent layer must have*' }
                default { '*separately authorized host*' }
            }
            if ($_.Exception.Message -notlike $pattern) { throw "Guard '$Name' failed for the wrong reason: $($_.Exception.Message)" }
            $refused = $true
        }
        if (-not $refused -or (Calls) -ne $before) { throw "Guard '$Name' did not refuse before provider access." }
        $script:demoRefusals += $Name
    }
    $script:demoRefusals = @()
    if ($Scenario -cne 'IncrementalDiff') {
    $saved = $set.Accepted
    $set.Accepted = @($saved | Where-Object SliceId -CNE a)
    Refuse Unaccepted { Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
    $set.Accepted = $saved
    Refuse FailedProof {
        $failed = @{} + $common; $failed.Verify = { $false }
        Invoke-FactoryLoopReviewLayer @failed -LayerId A -Head $heads.A
    }
    Refuse WrongOwner {
        $wrong = @{} + $common; $wrong.WriterId = 'another-owner'
        Invoke-FactoryLoopReviewLayer @wrong -LayerId A -Head $heads.A
    }
    Refuse NoPublicationGrant {
        $denied = @{} + $common; $denied.PublicationAuthorized = $false
        Invoke-FactoryLoopReviewLayer @denied -LayerId A -Head $heads.A
    }
    foreach ($restriction in @('APP_CI_WORKER', 'AUTOPILOT_CONTAINER')) {
        $existed = Test-Path "Env:$restriction"
        $previous = [Environment]::GetEnvironmentVariable($restriction)
        try {
            [Environment]::SetEnvironmentVariable($restriction, 'true')
            Refuse $restriction { Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
        }
        finally {
            if ($existed) { Set-Item "Env:$restriction" $previous }
            else { Remove-Item "Env:$restriction" }
        }
    }
    Add-Content $decisions '- DEC-4: Unconfirmed replacement cut.'
    Refuse ChangedCut { Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
    Invoke-IntentFixtureGit $root @('restore', '--source=HEAD', '--', [IO.Path]::GetRelativePath($root, $decisions)) | Out-Null
    Invoke-IntentFixtureGit $root @('add', '--', [IO.Path]::GetRelativePath($root, $decisions)) | Out-Null
    Invoke-IntentFixtureGit $root @('update-ref', 'refs/heads/feature/A', $heads.B, $heads.A) | Out-Null
    Refuse StaleHead { Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
    Invoke-IntentFixtureGit $root @('update-ref', 'refs/heads/feature/A', $heads.A, $heads.B) | Out-Null
    Invoke-IntentFixtureGit $root @('update-ref', 'refs/heads/main', $heads.C, $base) | Out-Null
    Refuse MovedUltimateBase { Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A }
    Invoke-IntentFixtureGit $root @('update-ref', 'refs/heads/main', $base, $heads.C) | Out-Null
    Refuse MissingParentPr { Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B }
    }
    if ($Scenario -ceq 'Guards') {
        [pscustomobject]@{
            DefaultMode = $default.Mode; Refusals = $script:demoRefusals; ProviderCalls = (Calls)
        } | ConvertTo-Json -Depth 10
        return
    }
    $lower = Invoke-FactoryLoopReviewLayer @common -LayerId A -Head $heads.A
    $sibling = if ($Scenario -ceq 'All') { Invoke-FactoryLoopReviewLayer @common -LayerId C -Head $heads.C }
    $beforeUpper = Get-Content $providerPath -Raw | ConvertFrom-Json
    $acceptedBeforeUpper = @($set.Accepted | ForEach-Object SliceId)
    Invoke-IntentFixtureGit $root @('merge', '--no-edit', $upperResult.ResultCommit) | Out-Null
    Add-CiAcceptedSlice $set -Result $upperResult -IntegrationCommit (Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD'))
    $upper = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B
    if ($Scenario -ceq 'IncrementalDiff') {
        $state = Get-Content $providerPath -Raw | ConvertFrom-Json
        [pscustomobject]@{
            Lower = $lower; Upper = $upper
            BeforeUpper = @($beforeUpper.pullRequests | ForEach-Object branch)
            AcceptedBeforeUpper = $acceptedBeforeUpper; Opens = $state.opens
            PullRequests = $state.pullRequests; LiveProviderQualified = $false
        } | ConvertTo-Json -Depth 25
        return
    }
    $upperGreen = Invoke-FactoryLoopReviewLayer @common -LayerId B -Head $heads.B
    $tick = Invoke-FactoryLoopTick -RepoRoot $root
    $again = Invoke-FactoryLoopTick -RepoRoot $root
    $state = Get-Content $providerPath -Raw | ConvertFrom-Json
    [pscustomobject]@{
        DefaultMode = $default.Mode; Lower = $lower; Upper = $upper; Independent = $sibling; UpperGreen = $upperGreen
        BeforeUpper = @($beforeUpper.pullRequests | ForEach-Object branch)
        AcceptedBeforeUpper = $acceptedBeforeUpper
        Refusals = $script:demoRefusals; Opens = $state.opens; Tick = $tick.outcome
        PullRequests = $state.pullRequests; Root = $(if ($retain) { $root } else { 'disposable (removed)' })
        WholePlanReady = $false; LiveProviderQualified = $false; RestackQualified = $false
    } | ConvertTo-Json -Depth 25
}
finally {
    if (-not $retain -and $fixture) {
        foreach ($name in @('A', 'B', 'C', 'worker')) {
            $path = Join-Path $DemoRoot $name
            if (Test-Path $path) { Invoke-IntentFixtureGit $fixture.Root @('worktree', 'remove', '--force', $path) | Out-Null }
        }
        Remove-Item -LiteralPath $DemoRoot -Recurse -Force
    }
}
