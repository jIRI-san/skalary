#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$DemoRoot,
    [ValidateSet('All', 'IncrementalDiff', 'IndependentSibling', 'LayerReadiness', 'Guards', 'MovedTarget', 'SameFileGap', 'MultiSlice', 'ReconfirmedCriteria', 'ChecklistGap')]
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
    $grouped = $Scenario -cin @('MultiSlice', 'ChecklistGap')
    if ($grouped) {
        $cut.Layers[0].Slices = @('a', 'b')
        $cut.Layers = @($cut.Layers | Where-Object Id -CNE B)
    }
    if ($Scenario -ceq 'LayerReadiness') { $cut.Layers = @($cut.Layers | Where-Object Id -CEQ A) }
    $decisions = Join-Path $fixture.Plan 'assets\decisions.md'
    Add-Content $decisions ("`n- DEC-3: Opt in to vertical review layers; only the named host may publish unmerged PRs.`n`n" +
        '```review-layers' + "`n" + (ConvertTo-Json $cut -Depth 12) + "`n" + '```')
    $planFile = Join-Path $fixture.Plan 'plan.md'
    $separated = [regex]::Replace((Get-Content $planFile -Raw), '(?m)^- \[ \] [^\r\n]*', {
        param($match)
        $match.Value + "`n`n`n`n"
    })
    if ($Scenario -ceq 'LayerReadiness') {
        $separated = $separated -replace '(?m)^- \[ \] 1\.[23] [^\r\n]*\r?\n', ''
    }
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
    if ($Scenario -ceq 'LayerReadiness') { $sliceDefinitions = @($sliceDefinitions | Where-Object Id -CEQ a) }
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
    $outcomes = if ($Scenario -cin @('LayerReadiness', 'MovedTarget', 'SameFileGap', 'ReconfirmedCriteria')) { @('A') }
        elseif ($Scenario -ceq 'IndependentSibling') { @('C') }
        elseif ($grouped -or $Scenario -ceq 'IncrementalDiff') { @('A', 'B') } else { @('A', 'C', 'B') }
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
        Set-Content $workerPlan ((Get-Content $workerPlan -Raw).Replace("[ ] $step", "[x] $step")) -NoNewline
        Invoke-IntentFixtureGit $workspace @('add', '--', $productPath, $planRelative) | Out-Null
        Invoke-IntentFixtureGit $workspace @('commit', '-qm', "Implement vertical outcome $id") | Out-Null
        $integration = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        $result = Test-CiSliceResult $set -SliceId $id.ToLowerInvariant() -WorkerRoot $workspace `
            -ExpectedIntegrationCommit $integration -ExpectedStartCommit $branchBase
        $heads[$id] = $result.ResultCommit
        if ($id -ceq 'B' -and -not $continuingLayer) { $upperResult = $result; continue }
        Invoke-IntentFixtureGit $root @('merge', '--no-edit', $result.ResultCommit) | Out-Null
        $integrated = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
        Add-CiAcceptedSlice $set -Result $result -IntegrationCommit $integrated
        if ($continuingLayer) { $heads.A = $result.ResultCommit }
        if ($grouped -and $id -ceq 'A') {
            $ownerPlan = Join-Path $root $planRelative
            if ($Scenario -ceq 'ChecklistGap') {
                Set-Content $ownerPlan ((Get-Content $ownerPlan -Raw).Replace('[ ] 1.3', '[x] 1.3')) -NoNewline
            }
            else { Add-Content $ownerPlan "`nOwner progress: A accepted; B ready." }
            Invoke-IntentFixtureGit $root @('add', '--', $planRelative) | Out-Null
            Invoke-IntentFixtureGit $root @('commit', '-qm', 'Record owner progress between accepted layer ranges') | Out-Null
            $heads.A = Invoke-IntentFixtureGit $root @('rev-parse', 'HEAD')
            Invoke-IntentFixtureGit $workspace @('merge', '--ff-only', $heads.A) | Out-Null
        }
    }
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
        $expected = if ($Source.LayerId -ceq 'B') { 'A B' } else { $Source.LayerId }
        ($Proof -join ',') -ceq "test:Demo.$($Source.LayerId)" -and
            (& (Join-Path $workspace "$($Source.LayerId).ps1")) -ceq $expected
    }.GetNewClosure()
    $common = @{
        RevisionSet = $set; RunId = 'layer-demo'; WriterId = 'host-owner'
        Verify = $verify; Approach = 'Add this vertical behavior using the existing local scripts.'
        PublicationAuthorized = $true
    }
    $providerPath = Join-Path $root '.factory-loop\provider-fixture.json'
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
    if ($Scenario -cin @('SameFileGap', 'MultiSlice', 'ReconfirmedCriteria', 'ChecklistGap')) {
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
