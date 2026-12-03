#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]$RevisionSet,
    [Parameter(Mandatory)][string]$SliceId,
    [Parameter(Mandatory)][string]$WorkRoot,
    [Parameter(Mandatory)][string]$ExpectedStartCommit,
    [Parameter(Mandatory)][string]$NextProof,
    [Parameter(Mandatory)][hashtable[]]$Command,
    [Parameter(Mandatory)][scriptblock]$Observe,
    [scriptblock]$AssessDirection,
    [hashtable]$Correction,
    [ValidateSet('coordinator', 'worker')][string]$Actor = 'worker',
    [switch]$OptIn
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
if (-not $OptIn -or -not $Command.Count) { throw 'The local intent runner requires explicit opt-in and commands.' }
$allCommands = @($Command)
if ($Correction) { $allCommands += $Correction }
foreach ($item in $allCommands) {
    if (-not $item.Id -or -not $item.FilePath -or -not $item.ContainsKey('ArgumentList')) {
        throw 'Each runner command requires Id, FilePath and ArgumentList.'
    }
}
$gate = New-CiIntentGate -RevisionSet $RevisionSet -SliceId $SliceId -WorkRoot $WorkRoot `
    -ExpectedStartCommit $ExpectedStartCommit -NextProof $NextProof
$state = @{ Index = 0; Correcting = $false; CorrectionUsed = $false; Trigger = 'start'
    Tools = 0; Head = $ExpectedStartCommit }
$owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
$criteriaRoot = if ($gate.Slice.Repo -ceq $RevisionSet.Owner) { $WorkRoot } else { $owner.Root }
while ($state.Index -lt $Command.Count) {
    $selected = if ($state.Correcting) { $Correction } else { $Command[$state.Index] }
    $trigger = $state.Trigger
    $directionChange = $selected.ContainsKey('DirectionChange') -and $selected.DirectionChange
    $assessment = $null
    if ($directionChange) {
        $trigger = 'direction-change'
        if ($AssessDirection) {
            $assessments = @(& $AssessDirection $selected $gate.Context $gate.Slice.WritePath)
            if ($assessments.Count -eq 1) { $assessment = $assessments[0] }
        }
    }
    $tools = $state.Tools
    $state.Tools = 0
    $result = Invoke-CiControlledBatch -Gate $gate -Actor $Actor -ActionId $selected.Id -Proof $NextProof `
        -WritePath $gate.Slice.WritePath -DirectionChange:$directionChange -DirectionAssessment $assessment `
        -Observe $Observe -Run {
            do {
                $current = if ($state.Correcting) { $Correction } else { $Command[$state.Index] }
                $baseline = Test-PlanCriteriaBaseline -RepoRoot $criteriaRoot -PlanReference $RevisionSet.PlanId
                if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
                    throw 'Runner criteria authority changed before the next command.'
                }
                $executable = Get-Command $current.FilePath -ErrorAction Stop
                $arguments = $current.ArgumentList
                $global:LASTEXITCODE = 0
                Push-Location -LiteralPath $WorkRoot
                try {
                    $output = @(& $executable @arguments 2>&1)
                    $code = if ($executable.CommandType -in @('Application', 'ExternalScript')) { $LASTEXITCODE } else { 0 }
                }
                finally { Pop-Location }
                if ($code -ne 0) { throw "Controlled action '$($current.Id)' exited with $code`: $($output -join ' ')" }
                [pscustomobject]@{ Id = $current.Id; ExitCode = $code }
                $state.Tools++
                if ($state.Correcting) { break }
                $state.Index++
                $head = @(& git -C $WorkRoot rev-parse HEAD)
                if ($LASTEXITCODE -ne 0) { throw 'Runner source observation failed.' }
                if ($head[0] -cne $state.Head) {
                    $state.Head = $head[0]; $state.Trigger = 'first-commit'; break
                }
                if ($state.Tools -ge 10) { $state.Trigger = 'ten-tool-completions'; break }
                if ($state.Index -lt $Command.Count -and $Command[$state.Index].ContainsKey('DirectionChange') -and
                    $Command[$state.Index].DirectionChange) { $state.Trigger = 'direction-change'; break }
            } while ($state.Index -lt $Command.Count)
        }
    $result | Add-Member -NotePropertyName InspectionTrigger -NotePropertyValue $trigger
    $result | Add-Member -NotePropertyName ObservedToolCompletions -NotePropertyValue $tools
    Write-Output $result
    if ($result.Decision -cne 'continue') {
        if ($result.Decision -ceq 'redirect' -and $Correction -and -not $state.CorrectionUsed) {
            $state.Correcting = $true; $state.CorrectionUsed = $true; $state.Trigger = 'bounded-correction'
            continue
        }
        exit 42
    }
    if ($state.Correcting) { $state.Correcting = $false; $state.Trigger = 'correction-effect' }
}
exit 0
