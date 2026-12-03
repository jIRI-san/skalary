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
    [object]$Journal,
    [ValidateSet('coordinator', 'worker')][string]$Actor = 'worker',
    [switch]$OptIn
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
if (-not $OptIn -or -not $Command.Count) { throw 'The local intent runner requires explicit opt-in and commands.' }
$allCommands = @($Command)
if ($Correction) { $allCommands += $Correction }
foreach ($item in $allCommands) {
    if (-not $item.Id -or -not $item.FilePath -or -not $item.ContainsKey('ArgumentList')) {
        throw 'Each runner command requires Id, FilePath and ArgumentList.'
    }
}
$recipe = @($allCommands | ForEach-Object {
    $arguments = if ($_.ArgumentList -is [Collections.IDictionary]) {
        $ordered = [ordered]@{}
        foreach ($key in @($_.ArgumentList.Keys | Sort-Object -CaseSensitive)) { $ordered[$key] = $_.ArgumentList[$key] }
        $ordered
    } else { $_.ArgumentList }
    [ordered]@{ Id = $_.Id; FilePath = $_.FilePath; ArgumentList = $arguments
        DirectionChange = $_.ContainsKey('DirectionChange') -and [bool]$_.DirectionChange }
})
$commandDigest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
    [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject @($Actor, $Command.Count, $recipe) -Depth 40 -Compress))
)).ToLowerInvariant()
$checkpoint = $null
function Stop-RunnerRecovery([string]$Reason) {
    [pscustomobject]@{ Control = 'runner-controlled'; Decision = 'insufficient-evidence'; Executed = $false
        ActionId = $checkpoint.ActionId; Reason = $Reason }
    exit 42
}
$owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
if ($null -ne $Journal) {
    if (-not [object]::ReferenceEquals($Journal.RevisionSet, $RevisionSet) -or
        (Resolve-Path -LiteralPath $WorkRoot).Path -eq $owner.Root) {
        throw 'Persistent runner recovery requires the owner journal revision set and a distinct worker checkout.'
    }
    Restore-CiJournalAcceptance -Journal $Journal | Out-Null
    $records = @(Read-CiCoordinationJournal -Journal $Journal)
    $last = @($records | Select-Object -Skip 1 | Where-Object {
        $_.SliceId -ceq $SliceId -and $_.Kind -ceq 'checkpoint'
    } | Select-Object -Last 1)
    if ($last.Count) {
        $checkpoint = $last[0].IntentCheckpoint
        if ($checkpoint.Runner.CommandDigest -cne $commandDigest) {
            Stop-RunnerRecovery 'Recovered runner commands changed; preserve the stop and reconcile.'
        }
        if ($checkpoint.StartCommit -cne $ExpectedStartCommit -or $checkpoint.NextProof -cne $NextProof -or
            $checkpoint.Runner.Index -gt $Command.Count -or
            (ConvertTo-Json -InputObject @($RevisionSet.Accepted | Select-Object SliceId, Repo, ResultCommit) -Compress) -cne
            (ConvertTo-Json -InputObject @($checkpoint.Accepted) -Compress)) {
            Stop-RunnerRecovery 'Recovered assignment, proof or accepted source changed; re-read actual acceptance.'
        }
        $sliceRepo = @($RevisionSet.Repositories | Where-Object {
            $_.Id -ceq @($RevisionSet.Slices | Where-Object Id -CEQ $SliceId)[0].Repo
        })[0]
        & git -C $sliceRepo.Root merge-base --is-ancestor $checkpoint.IntegrationCommit HEAD
        if ($LASTEXITCODE -ne 0) { Stop-RunnerRecovery 'Recovered integration source is no longer an ancestor.' }
        $changed = @(& git -C $sliceRepo.Root diff --name-only $checkpoint.IntegrationCommit HEAD)
        if ($LASTEXITCODE -ne 0) { throw 'Cannot compare recovered integration source.' }
        $journalPath = [IO.Path]::GetRelativePath($owner.Root, $Journal.Path).Replace('\', '/')
        if (@($changed | Where-Object { $sliceRepo.Id -cne $owner.Id -or $_ -cne $journalPath }).Count) {
            Stop-RunnerRecovery 'Recovered integration source changed beyond this journal; revalidate acceptance before execution.'
        }
    }
}
$gate = New-CiIntentGate -RevisionSet $RevisionSet -SliceId $SliceId -WorkRoot $WorkRoot `
    -ExpectedStartCommit $ExpectedStartCommit -NextProof $NextProof -Checkpoint $checkpoint
$state = @{ Index = 0; Correcting = $false; CorrectionUsed = $false; Trigger = 'start'
    Tools = 0; Head = $ExpectedStartCommit; SourceDigest = $gate.CurrentSourceDigest; CommandDigest = $commandDigest }
if ($null -ne $checkpoint) {
    foreach ($property in $checkpoint.Runner.PSObject.Properties) { $state[$property.Name] = $property.Value }
    $head = @(& git -C $WorkRoot rev-parse HEAD)
    if ($LASTEXITCODE -ne 0) { throw 'Recovered runner source cannot be identified.' }
    if ($checkpoint.Phase -ceq 'started' -or $state.Head -cne $head[0]) {
        Stop-RunnerRecovery 'An interrupted action has an unknown effect or source moved; owner reconciliation is required.'
    }
    if ($state.SourceDigest -cne $gate.CurrentSourceDigest) {
        Stop-RunnerRecovery 'Retained worker contents changed since acknowledgement; preserve them and reconcile without repeating effects.'
    }
}

function Write-RunnerCheckpoint([string]$Phase, [string]$ActionId) {
    if ($null -eq $Journal) { return }
    $gateState = $gate | Select-Object LastObservation, LastDecision, BestRemaining, ProofPassed, Unchanged, Redirected,
        CorrectionPending, CorrectionRan, Paused
    $gateState.LastObservation = $gate.LastObservation | Select-Object SourceCommit, SourceDigest, Check,
        Measured, Remaining, ChangedPath
    if ($null -ne $gateState.LastObservation.Check) {
        $gateState.LastObservation.Check = [pscustomobject]$gateState.LastObservation.Check |
            Select-Object Proof, Status, Blocker, Reference, Remaining
    }
    $value = [pscustomobject][ordered]@{
        StartCommit = $ExpectedStartCommit; IntegrationCommit = $gate.IntegrationCommit; NextProof = $NextProof
        Accepted = @($gate.Context.Accepted | Select-Object SliceId, Repo, ResultCommit)
        Gate = $gateState; Runner = [pscustomobject]$state; Phase = $Phase; ActionId = $ActionId
    }
    # Freeze metadata before the mutable gate/cursor advances; command output is never journaled.
    $value = ConvertTo-Json -InputObject $value -Depth 40 -Compress | ConvertFrom-Json
    $records = @(Read-CiCoordinationJournal -Journal $Journal)
    if ($Phase -ceq 'decision' -and $gate.Paused) {
        $previous = @($records | Select-Object -Skip 1 | Where-Object {
            $_.SliceId -ceq $SliceId -and $_.Kind -ceq 'checkpoint'
        } | Select-Object -Last 1)
        if ($previous.Count -and $previous[0].IntentCheckpoint.Phase -ceq 'decision') {
            $prior = $previous[0].IntentCheckpoint
            $currentFacts = @($value.Gate | Select-Object * -ExcludeProperty LastDecision) +
                @($value.Gate.LastDecision | Select-Object Actor, ActionId, Decision, ReopensDecision, MaterialChange)
            $priorFacts = @($prior.Gate | Select-Object * -ExcludeProperty LastDecision) +
                @($prior.Gate.LastDecision | Select-Object Actor, ActionId, Decision, ReopensDecision, MaterialChange)
            $currentRunner = $value.Runner | Select-Object CommandDigest, Index, Correcting, CorrectionUsed,
                Trigger, Tools, Head, SourceDigest
            $priorRunner = $prior.Runner | Select-Object CommandDigest, Index, Correcting, CorrectionUsed,
                Trigger, Tools, Head, SourceDigest
            if ($prior.Gate.Paused -and
                (ConvertTo-Json -InputObject $currentFacts -Depth 40 -Compress) -ceq
                (ConvertTo-Json -InputObject $priorFacts -Depth 40 -Compress) -and
                (ConvertTo-Json -InputObject $currentRunner -Compress) -ceq
                (ConvertTo-Json -InputObject $priorRunner -Compress)) { return }
        }
    }
    $sequence = $records.Count
    Add-CiJournalEvent -Journal $Journal -EventId "intent-$sequence" -Kind checkpoint -Outcome success `
        -SliceId $SliceId -Reason "Runner $Phase checkpoint; recorded claims are not approval." `
        -IntentCheckpoint $value | Out-Null
}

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
                Write-RunnerCheckpoint started $current.Id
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
                $correcting = $state.Correcting
                if ($correcting) { $state.Correcting = $false; $state.Trigger = 'correction-effect' }
                else { $state.Index++ }
                $head = if ($null -ne $Journal) {
                    $retained = Get-CiIntentObservation -Gate $gate
                    $state.SourceDigest = $retained.SourceDigest
                    $retained.SourceCommit
                }
                else {
                    $currentHead = @(& git -C $WorkRoot rev-parse HEAD)
                    if ($LASTEXITCODE -ne 0) { throw 'Runner source observation failed.' }
                    $currentHead[0]
                }
                $committed = $head -cne $state.Head
                $state.Head = $head
                if (-not $correcting) {
                    if ($committed) { $state.Trigger = 'first-commit' }
                    elseif ($state.Tools -ge 10) { $state.Trigger = 'ten-tool-completions' }
                    elseif ($state.Index -lt $Command.Count -and $Command[$state.Index].ContainsKey('DirectionChange') -and
                        $Command[$state.Index].DirectionChange) { $state.Trigger = 'direction-change' }
                }
                Write-RunnerCheckpoint completed $current.Id
                if ($correcting -or $committed -or $state.Tools -ge 10) { break }
                if ($state.Index -lt $Command.Count -and $Command[$state.Index].ContainsKey('DirectionChange') -and
                    $Command[$state.Index].DirectionChange) { $state.Trigger = 'direction-change'; break }
            } while ($state.Index -lt $Command.Count)
        }
    $result | Add-Member -NotePropertyName InspectionTrigger -NotePropertyValue $trigger
    $result | Add-Member -NotePropertyName ObservedToolCompletions -NotePropertyValue $tools
    Write-Output $result
    if ($result.Decision -cne 'continue') {
        $state.SourceDigest = $result.Observation.SourceDigest
        if ($result.Decision -ceq 'redirect' -and $Correction -and -not $state.CorrectionUsed) {
            $state.Correcting = $true; $state.CorrectionUsed = $true; $state.Trigger = 'bounded-correction'
            Write-RunnerCheckpoint decision $selected.Id
            continue
        }
        Write-RunnerCheckpoint decision $selected.Id
        exit 42
    }
}
exit 0
