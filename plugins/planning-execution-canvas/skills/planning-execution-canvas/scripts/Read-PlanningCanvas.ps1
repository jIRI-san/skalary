#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [ValidatePattern('^[0-9a-f]{6}$')][string]$PlanId,
    [switch]$ListPlans,
    [string]$ExpectedIdentity,
    [switch]$ExecutionInput
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking

if (-not [IO.Path]::IsPathFullyQualified($RepoRoot)) {
    throw 'Select an absolute authorized repository root.'
}
$root = (Resolve-Path -LiteralPath $RepoRoot).Path
# Inventory readers historically follow directory links and suppress enumeration errors.
# Preflight their entire shallow corpus before any reader can consume candidate metadata.
$identities = @{}
try {
    $corpus = New-PlanCorpusConfinementContext -RepoRoot $root
    $folders = @(Get-ChildItem -LiteralPath $corpus.PlansPath -Directory -ErrorAction Stop)
    $archive = @($folders | Where-Object Name -EQ 'archived')
    if ($archive.Count) {
        $null = New-PlanConfinementContext -PlanDir $archive[0].FullName -CorpusContext $corpus
        $folders += @(Get-ChildItem -LiteralPath $archive[0].FullName -Directory -ErrorAction Stop)
    }
    foreach ($folder in $folders) {
        if (-not (ConvertFrom-PlanFolderName -FolderName $folder.Name)) { continue }
        $candidateContext = New-PlanConfinementContext -PlanDir $folder.FullName -CorpusContext $corpus
        $files = @(Get-ChildItem -LiteralPath $folder.FullName -Force -ErrorAction Stop)
        $file = @($files | Where-Object Name -EQ 'plan.md')
        if (-not $file.Count) { continue }
        $stream = Open-ConfinedPlanFile -Context $candidateContext -Path $file[0].FullName
        try {
            $identities[$folder.FullName] = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))
        }
        finally { $stream.Dispose() }
    }
}
catch {
    if (-not $ListPlans) { throw }
    $exception = $_.Exception
    while ($exception.InnerException) { $exception = $exception.InnerException }
    $status = if ($exception -is [UnauthorizedAccessException] -or
        $exception -is [IO.IOException]) { 'inaccessible' }
        elseif ($_.CategoryInfo.Category -eq 'ObjectNotFound') { 'missing' }
        else { 'unsafe' }
    [ordered]@{ Root = $root; Status = $status; Detail = $_.Exception.Message; Plans = @() } |
        ConvertTo-Json -Depth 4 -EscapeHandling EscapeNonAscii
    return
}
$inventory = @(Get-PlanInventory -RepoRoot $root)
if ($ListPlans) {
    [ordered]@{
        Root = $root
        Status = if ($inventory.Count) { 'ready' } else { 'empty' }
        Detail = if ($inventory.Count) { 'Choose a plan to read its contents. No run is selected.' }
            else { 'No plans were found in docs/implementation-plans.' }
        Plans = @($inventory | ForEach-Object {
            [ordered]@{ PlanId = $_.Id; Slug = $_.Slug; FolderName = $_.FolderName
                IsArchived = $_.IsArchived; Identity = "$($_.FolderName):$($identities[$_.Path])" }
        })
    } | ConvertTo-Json -Depth 4 -EscapeHandling EscapeNonAscii
    return
}
if (-not $PlanId) { throw 'Select a canonical plan ID.' }
$plan = Resolve-Plan -Reference $PlanId -RepoRoot $root -Inventory $inventory
if ($plan.Id -cne $PlanId) { throw 'Resolved plan identity differs from the selected canonical ID.' }
if ($ExpectedIdentity -and $ExpectedIdentity -cne "$($plan.FolderName):$($identities[$plan.Path])") {
    throw 'Stale selection: the plan changed or moved. Refresh the plan list and choose again.'
}
$context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $root
$planFile = (Resolve-ConfinedPlanPath -Context $context -Path (Join-Path $plan.Path 'plan.md') -PathType Leaf).Item.FullName

function Read-CanvasText([string]$Path) {
    $reader = [IO.StreamReader]::new((Open-ConfinedPlanFile -Context $context -Path $Path))
    try { return $reader.ReadToEnd() }
    finally { $reader.Dispose() }
}

$content = Read-CanvasText $planFile
$markers = Get-PlanHeaderMarkers -Content $content
if ($markers.PlanId -cne $PlanId) { throw 'Plan header does not match the selected canonical ID.' }

# Check scope before the baseline catch: unsafe assets must never become a readable draft.
$assets = @{}
$layout = Get-PlanLayout -PlanDir $plan.Path
foreach ($kind in 'Intent', 'Domain', 'Design', 'Requirements', 'Risks', 'Decisions', 'References', 'Capture') {
    $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Layout $layout -Kind $kind
    if (Test-Path -LiteralPath $path) {
        $assets[$kind] = (Resolve-ConfinedPlanPath -Context $context -Path $path -PathType Leaf).Item.FullName
    }
}
$intent = if ($assets.ContainsKey('Intent')) { Read-CanvasText $assets.Intent } else { $null }
$metadata = Get-PlanMetadata -Path $planFile -RepoRoot $root -PlanContent $content
$planning = [ordered]@{
    Plan = [ordered]@{ Source = 'plan.md'; Text = $content; Error = $null }
    Intent = [ordered]@{
        Source = if ($assets.ContainsKey('Intent')) { [IO.Path]::GetRelativePath($plan.Path, $assets.Intent).Replace('\', '/') } else { $null }
    }
}
foreach ($kind in 'Domain', 'Decisions', 'Requirements', 'Risks', 'Design', 'References', 'Capture') {
    $text = $null
    $source = $null
    $readError = $null
    if ($assets.ContainsKey($kind)) {
        $source = [IO.Path]::GetRelativePath($plan.Path, $assets[$kind]).Replace('\', '/')
        try { $text = Read-CanvasText $assets[$kind] }
        catch [IO.IOException] { $readError = "$kind could not be read: $($_.Exception.Message)" }
        catch [UnauthorizedAccessException] { $readError = "$kind is inaccessible." }
    }
    elseif ($kind -in 'Decisions', 'Requirements' -and $metadata.Sections[$kind].Source -eq 'legacy') {
        $source = "plan.md ## $kind"
        $text = $metadata.Sections[$kind].Lines -join "`n"
    }
    if ($kind -eq 'Capture' -and @(Find-HighConfidenceSecret -Value $text).Count) {
        $text = $null
        $readError = 'Capture withheld: sensitive content detected by the existing secret guard.'
    }
    $planning[$kind] = [ordered]@{ Source = $source; Text = $text; Error = $readError }
}

# Reuse owner-parsed records, never derive question identities or disposition from advisory prose.
$returnReferences = @(
    foreach ($decision in $metadata.Decisions) {
        if ($decision -cmatch '^(?:\*\*)?(DEC-\d+)\b') {
            [pscustomobject]@{ Id = $Matches[1]; Source = $planning.Decisions.Source }
        }
    }
    foreach ($requirement in $metadata.Requirements.Values) {
        [pscustomobject]@{ Id = $requirement.Id; Source = $planning.Requirements.Source }
    }
)
$state = & (Join-Path $PSScriptRoot 'Get-PlanState.ps1') -Reference $PlanId -RepoRoot $root -Json |
    ConvertFrom-Json
if ($state.Kind -cne 'plan' -or $state.PlanId -cne $PlanId) {
    throw 'Plan state does not match the selected canonical ID.'
}

$baseline = $null
$baselineError = $null
try {
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference $PlanId
}
catch {
    $baselineError = $_.Exception.Message
}

$execution = $null
if ($ExecutionInput) {
    $inputText = [Console]::In.ReadToEnd()
    if ($inputText.Length -gt 1MB) { throw 'Canvas execution input exceeds the bounded view size.' }
    $executionData = ConvertFrom-Json -InputObject $inputText -AsHashtable
    if ($null -eq $baseline) {
        $execution = @{ Status = 'unavailable'; Detail = 'Execution binding requires verified criteria.' }
    }
    else {
        $execution = & (Join-Path $PSScriptRoot 'Read-CanvasExecution.ps1') -Plan $plan -Context $context `
            -Baseline $baseline -RepoRoot $root -Steps @($metadata.Steps) -InputData $executionData
    }
}

[ordered]@{
    Root = $root
    PlanId = $plan.Id
    Slug = $plan.Slug
    FolderName = $plan.FolderName
    IsArchived = $plan.IsArchived
    Stage = $state.Markers.CipStage
    Scope = $state.Markers.Scope
    Baseline = $baseline
    BaselineError = $baselineError
    Intent = $intent
    IntentError = if ($null -eq $intent) { 'No intent asset is present in this plan.' } else { $null }
    Planning = $planning
    ReturnReferences = @($returnReferences | Sort-Object Source, Id -Unique)
    Progress = $state.Progress
    Phases = @(
        foreach ($title in ($metadata.PhaseSteps.Keys | Sort-Object { [int]([regex]::Match($_, '\d+').Value) })) {
            $steps = @($metadata.PhaseSteps[$title])
            [ordered]@{ Title = $title; Total = $steps.Count; Completed = @($steps | Where-Object Status -EQ 'x').Count }
        }
    )
    Steps = @($metadata.Steps | Select-Object Id, Body, Phase, Role, After, Status)
    Execution = $execution
} | ConvertTo-Json -Depth 10 -EscapeHandling EscapeNonAscii
