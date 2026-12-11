#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{6}$')][string]$PlanId
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking

if (-not [IO.Path]::IsPathFullyQualified($RepoRoot)) {
    throw 'Select an absolute authorized repository root.'
}
$root = (Resolve-Path -LiteralPath $RepoRoot).Path
$inventory = @(Get-PlanInventory -RepoRoot $root)
$plan = Resolve-Plan -Reference $PlanId -RepoRoot $root -Inventory $inventory
if ($plan.Id -cne $PlanId) { throw 'Resolved plan identity differs from the selected canonical ID.' }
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
foreach ($kind in 'Intent', 'Domain', 'Design', 'Requirements', 'Risks', 'Decisions') {
    $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Layout $layout -Kind $kind
    if (Test-Path -LiteralPath $path) {
        $assets[$kind] = (Resolve-ConfinedPlanPath -Context $context -Path $path -PathType Leaf).Item.FullName
    }
}
$intent = if ($assets.ContainsKey('Intent')) { Read-CanvasText $assets.Intent } else { $null }
$metadata = Get-PlanMetadata -Path $planFile -RepoRoot $root -PlanContent $content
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
    Progress = $state.Progress
    Steps = @($metadata.Steps | Select-Object Id, Body, Phase, Role, After)
} | ConvertTo-Json -Depth 10
