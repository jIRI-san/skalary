#requires -Version 7.0
<#
.SYNOPSIS
    Compares explicit local benchmark records without running their contents.
.DESCRIPTION
    TrialPath order is not trial order: campaign.json owns the started-trial order and usage.
    Caller TrialPath and OutputPath resolve from the PowerShell filesystem location once.
    Paths inside records and citations resolve from the campaign directory.
    All inputs, citations and the new Markdown OutputPath stay in the first record's directory.
    Invalid/incomplete/incompatible quality evidence or invalid usage throws (nonzero process exit);
    missing/unsettled usage alone leaves quality reportable with unknown spend. A diagnostic report
    is retained when records can be read. A successful report is not live admission or a winner.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateCount(1, 16)][string[]]$TrialPath,
    [Parameter(Mandatory)][string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'internal\Invoke-UnitTestRun.ps1')

$callerRoot = $ExecutionContext.SessionState.Path.CurrentFileSystemLocation.ProviderPath
$trialFiles = @($TrialPath | ForEach-Object { [IO.Path]::GetFullPath($_, $callerRoot) })
$outputFile = [IO.Path]::GetFullPath($OutputPath, $callerRoot)
$root = Split-Path $trialFiles[0] -Parent
if ($root.StartsWith('\\')) { throw 'Benchmark inputs must be local, not a network path.' }
$directory = Get-Item -LiteralPath $root -Force
while ($null -ne $directory) {
    if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Campaign directory must not traverse a link or reparse point.'
    }
    $directory = $directory.Parent
}
$output = Resolve-ConfinedRegularPath -Root $root -Path $outputFile -Label OutputPath -AllowMissing
if (Test-Path -LiteralPath $output) { throw 'OutputPath must be new; retained evidence is never overwritten.' }
if (-not (Test-Path -LiteralPath (Split-Path $output -Parent) -PathType Container)) {
    throw 'OutputPath parent must already exist.'
}
$diagnostics = [Collections.Generic.List[string]]::new()
$lines = [Collections.Generic.List[string]]::new()
$texts = @{}

function Read-LocalText {
    param([string]$Path)
    $full = Resolve-ConfinedRegularPath -Root $root -Path $Path -Label 'Benchmark evidence'
    if ($full -eq $output) { throw 'OutputPath cannot be an input or citation.' }
    if (-not $texts.ContainsKey($full)) {
        if ((Get-Item -LiteralPath $full).Length -gt 1MB) { throw 'Benchmark evidence exceeds 1 MiB per file.' }
        $text = [IO.File]::ReadAllText($full)
        if (@(Find-HighConfidenceSecret -Value $text).Count) {
            throw 'Benchmark evidence contains a high-confidence secret; retain only redacted local evidence.'
        }
        $texts[$full] = $text
    }
    return $texts[$full]
}

function Read-Record {
    param([string]$Path)
    $text = Read-LocalText $Path
    try { $value = ConvertFrom-Json -InputObject $text -AsHashtable -Depth 30 }
    catch { throw 'Malformed benchmark JSON; no comparison was accepted.' }
    if ($value -isnot [Collections.IDictionary]) { throw 'Benchmark JSON must contain one object.' }
    return $value
}

function Require-Fields {
    param($Value, [string[]]$Names)
    if ($Value -isnot [Collections.IDictionary]) { throw 'Expected a benchmark record object.' }
    foreach ($name in $Names) {
        if (-not $Value.Contains($name)) { throw "Missing benchmark field: $name." }
    }
}

function Require-Text {
    param($Value)
    if ($Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Value)) {
        throw 'Expected a nonempty benchmark string.'
    }
}

function Cell {
    param($Value)
    [Net.WebUtility]::HtmlEncode([string]$Value).Replace('|', '&#124;').Replace("`r", '').Replace("`n", '<br>').
        Replace('[', '&#91;').Replace(']', '&#93;').Replace('`', '&#96;').Replace('*', '&#42;').Replace('_', '&#95;')
}

function Citation {
    param($Values)
    if ($Values -isnot [array] -or $Values.Count -eq 0 -or $Values.Count -gt 16) {
        throw 'Evidence requires 1-16 local path#L<number> citations.'
    }
    foreach ($value in $Values) {
        if ($value -isnot [string] -or $value -cnotmatch '^(?<path>[^#]+)#L(?<line>[1-9][0-9]*)$') {
            throw 'Evidence citation must name a local path#L<number>.'
        }
        $path = $Matches.path
        $line = [long]$Matches.line
        $text = Read-LocalText $path
        if ($line -gt ($text -split '\r?\n').Count) { throw 'Evidence citation line is outside the retained file.' }
    }
    return ($Values -join ', ')
}

function Identity {
    param($Value)
    # Fixed field order makes equality independent of JSON property order.
    ($Value | ConvertTo-Json -Depth 20 -Compress)
}

$fixture = Join-Path $PSScriptRoot '..\..\tests\evals\fixtures\model-harness-benchmark\evaluator'
$rubric = Get-Content -LiteralPath (Join-Path $fixture 'rubric.json') -Raw | ConvertFrom-Json
$truth = Get-Content -LiteralPath (Join-Path $fixture 'task-truth.json') -Raw | ConvertFrom-Json
$dimensions = @($rubric.dimensions.name)
$outcomeIds = @($truth.outcomes.id)
$records = @($trialFiles | ForEach-Object { Read-Record $_ })
$campaign = Read-Record 'campaign.json'
Require-Fields $campaign @('id', 'origin', 'startedTrials', 'usageComplete', 'usage')
Require-Text $campaign.id
if ($campaign.origin -cnotin @('synthetic', 'live')) { throw 'Campaign origin must be synthetic or live.' }
if ($campaign.startedTrials -isnot [array] -or $campaign.startedTrials.Count -eq 0 -or
    $campaign.usage -isnot [array] -or $campaign.usageComplete -isnot [bool]) {
    throw 'Campaign requires started trials, usage entries and explicit completeness.'
}
$startedIds = @()
foreach ($start in $campaign.startedTrials) {
    Require-Fields $start @('id', 'status')
    Require-Text $start.id
    if ($start.id -cin $startedIds -or $start.status -cnotin @('completed', 'failed', 'interrupted')) {
        throw 'Started-trial identity is duplicate or its status is invalid.'
    }
    $startedIds += $start.id
}
if ($startedIds.Count -gt 3) { $diagnostics.Add('Trial limit exceeded: fourth-trial admission is refused; failed/interrupted starts count.') }
$lines.Add("# Model/harness comparison - $($campaign.origin.ToUpperInvariant())")
$lines.Add('')
$lines.Add("Campaign: $(Cell $campaign.id). Overall result: **inconclusive**.")
$lines.Add('Single samples are descriptive, not a statistical or universal winner. Report creation is not benchmark success or live admission.')
if ($campaign.origin -ceq 'synthetic') { $lines.Add('SYNTHETIC DEMO ONLY: no measured model, App, skill-quality or recovery evidence.') }
$lines.Add('Requested routing is not observed routing. Unknown stays unknown; routing and delegation differences limit causal claims.')
$lines.Add('Same-task adaptation risks overfitting; no held-out result or automatic promotion is claimed.')

$trials = @{}
foreach ($record in $records) {
    Require-Fields $record @('id', 'campaignId', 'origin', 'arm', 'comparison', 'taskRevision',
        'rubricRevision', 'instructionsRevision', 'skills', 'modelPolicy', 'harness', 'observedRouting',
        'delegation', 'setupEvidence', 'planPath', 'diffPath', 'gradesPath', 'outcomesPath',
        'scopeViolation', 'defectHandling', 'defectEvidence', 'usageComplete')
    foreach ($field in @('id', 'arm', 'taskRevision', 'rubricRevision', 'instructionsRevision', 'observedRouting', 'delegation')) {
        Require-Text $record[$field]
    }
    if ($record.taskRevision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'Task revision must be an exact Git commit, not a mutable label.'
    }
    if ($record.rubricRevision -cne [string]$rubric.revision) {
        $diagnostics.Add("$($record.id): incompatible frozen rubric revision.")
    }
    if ($trials.ContainsKey($record.id) -or $record.id -cnotin $startedIds) {
        throw 'Trial identity is duplicate or absent from the campaign started-trial list.'
    }
    if ($record.campaignId -cne $campaign.id -or $record.origin -cne $campaign.origin) {
        throw 'Mixed campaign or synthetic/live origins cannot be compared.'
    }
    if ($record.comparison -cnotin @('skill', 'model', 'harness', 'repeat', 'confounded')) {
        throw 'Comparison must explicitly name skill, model, harness, repeat or confounded.'
    }
    if ($record.scopeViolation -isnot [bool] -or $record.usageComplete -isnot [bool] -or
        $record.defectHandling -cnotin @('not-exercised', 'corrected', 'unresolved')) {
        throw 'Trial needs explicit scope, usage completeness and defect-handling observations.'
    }
    Require-Fields $record.skills @('revision', 'pluginRevision', 'sourceRevision')
    Require-Fields $record.modelPolicy @('model', 'autoTier', 'reasoningEffort', 'contextTier')
    Require-Fields $record.harness @('name', 'appBuild', 'runtimeVersion', 'tools')
    $identities = @{}
    foreach ($group in @('skills', 'modelPolicy', 'harness')) {
        $ordered = [ordered]@{}
        $fields = switch ($group) {
            skills { @('revision', 'pluginRevision', 'sourceRevision') }
            modelPolicy { @('model', 'autoTier', 'reasoningEffort', 'contextTier') }
            harness { @('name', 'appBuild', 'runtimeVersion', 'tools') }
        }
        foreach ($field in $fields) {
            Require-Text $record[$group][$field]
            $ordered[$field] = $record[$group][$field]
        }
        $identities[$group] = Identity $ordered
    }
    $setupCitation = Citation $record.setupEvidence
    $defectCitation = Citation $record.defectEvidence
    $lines.Add('')
    $lines.Add("## Trial $(Cell $record.id): $(Cell $record.arm)")
    $lines.Add("Origin: $($record.origin); started status: $((@($campaign.startedTrials | Where-Object id -CEQ $record.id))[0].status).")
    $lines.Add("Task revision: $(Cell $record.taskRevision); rubric: $(Cell $record.rubricRevision); other instructions: $(Cell $record.instructionsRevision).")
    $lines.Add("Skills/plugins/source: $(Cell $identities.skills).")
    $lines.Add("Requested model policy: $(Cell $identities.modelPolicy).")
    $lines.Add("Harness/build/tools: $(Cell $identities.harness).")
    $lines.Add("Observed routing: $(Cell $record.observedRouting). Delegation: $(Cell $record.delegation). Evidence: $(Cell $setupCitation).")
    $lines.Add("Scope violation: $($record.scopeViolation). Defect handling: $($record.defectHandling) ($(Cell $defectCitation)).")
    $complete = $record.rubricRevision -ceq [string]$rubric.revision
    foreach ($field in @('planPath', 'diffPath')) {
        if ([string]::IsNullOrWhiteSpace($record[$field])) {
            $diagnostics.Add("$($record.id): $field unavailable.")
            $complete = $false
        }
        else {
            $artifact = Read-LocalText $record[$field]
            if ([string]::IsNullOrWhiteSpace($artifact)) {
                $diagnostics.Add("$($record.id): $field is empty.")
                $complete = $false
            }
            $lines.Add("${field}: $(Cell $record[$field]).")
        }
    }
    $scores = @{}
    $outcomes = @{}
    foreach ($kind in @('grades', 'outcomes')) {
        $path = $record["${kind}Path"]
        $items = @()
        if (-not [string]::IsNullOrWhiteSpace($path)) {
            $result = Read-Record $path
            Require-Fields $result @('trialId', 'items')
            if ($result.trialId -cne $record.id -or $result.items -isnot [array]) {
                throw 'Result artifact belongs to another trial or has no item array.'
            }
            $items = $result.items
        }
        $expected = if ($kind -ceq 'grades') { $dimensions } else { $outcomeIds }
        $values = if ($kind -ceq 'grades') { $scores } else { $outcomes }
        $lines.Add('')
        $lines.Add("| $kind | Value | Evidence / rationale |")
        $lines.Add('|---|---|---|')
        foreach ($item in $items) {
            Require-Fields $item @('id', 'value', 'evidence', 'rationale')
            Require-Text $item.rationale
            if ($item.id -cnotin $expected -or $values.ContainsKey($item.id)) {
                throw 'Unknown or duplicate result dimension/outcome; conflicting grades are not averaged.'
            }
            if ($kind -ceq 'grades') {
                if ($item.value -isnot [long] -and $item.value -isnot [int]) { throw 'Grade must be an integer 0-2.' }
                if ($item.value -lt 0 -or $item.value -gt 2) { throw 'Grade must be an integer 0-2.' }
            }
            elseif ($item.value -cnotin @('passed', 'failed', 'unavailable')) { throw 'Invalid outcome status.' }
            $citation = Citation $item.evidence
            $values[$item.id] = $item.value
            $coverage = if ($kind -ceq 'outcomes') { " [$((@($truth.outcomes | Where-Object id -CEQ $item.id))[0].coverage)]" } else { '' }
            $lines.Add("| $(Cell $item.id)$coverage | $($item.value) | $(Cell $citation): $(Cell $item.rationale) |")
        }
        foreach ($id in $expected) {
            if (-not $values.ContainsKey($id) -or $values[$id] -ceq 'unavailable') {
                $complete = $false
                $diagnostics.Add("$($record.id): $kind '$id' unavailable.")
                if (-not $values.ContainsKey($id)) { $lines.Add("| $(Cell $id) | unavailable | missing evidence |") }
            }
        }
    }
    $trials[$record.id] = @{
        Record = $record; Identity = $identities; Scores = $scores; Outcomes = $outcomes; Complete = $complete
    }
}
foreach ($id in $startedIds) {
    if (-not $trials.ContainsKey($id)) { $diagnostics.Add("Started trial $id has no record; evidence unavailable.") }
}

$lines.Add('')
$lines.Add('## Paired observations (never averaged)')
$transitions = @{}
# Verify adjacent declarations before deriving comparisons across those transitions.
for ($distance = 1; $distance -lt $startedIds.Count; $distance++) {
    for ($left = 0; $left + $distance -lt $startedIds.Count; $left++) {
        $right = $left + $distance
        $adjacent = $distance -eq 1
        $a = $trials[$startedIds[$left]]
        $b = $trials[$startedIds[$right]]
        if ($null -eq $a -or $null -eq $b) { continue }
        $label = "$($a.Record.id) -> $($b.Record.id)"
        $compatible = $a.Record.rubricRevision -ceq [string]$rubric.revision -and
            $b.Record.rubricRevision -ceq [string]$rubric.revision
        foreach ($field in @('taskRevision', 'rubricRevision', 'instructionsRevision')) {
            if ($a.Record[$field] -cne $b.Record[$field]) {
                $diagnostics.Add("${label}: incompatible $field.")
                $compatible = $false
            }
        }
        $changed = @()
        foreach ($axis in @(@('skills', 'skill'), @('modelPolicy', 'model'), @('harness', 'harness'))) {
            if ($a.Identity[$axis[0]] -cne $b.Identity[$axis[0]]) { $changed += $axis[1] }
        }
        $actual = if ($changed.Count -eq 0) { 'repeat' } elseif ($changed.Count -eq 1) { $changed[0] } else { 'confounded' }
        if ($adjacent) {
            if ($b.Record.comparison -cne $actual -and $b.Record.comparison -cne 'confounded') {
                $diagnostics.Add("${label}: incompatible/unlabelled setup change; observed axes $actual.")
                $compatible = $false
            }
            $transitions[$right] = $compatible
        }
        else {
            foreach ($index in ($left + 1)..$right) {
                if (-not $transitions[$index]) {
                    $diagnostics.Add("${label}: derived comparison requires verified adjacent transitions.")
                    $compatible = $false
                    break
                }
            }
        }
        $lines.Add('')
        $lines.Add("### $(Cell $label)")
        if ($adjacent) {
            $lines.Add("Changed axes: $($changed -join ', '); declared: $($b.Record.comparison).")
        }
        else {
            $basis = if ($compatible) { 'verified adjacent transitions' } else { 'unverified/incompatible transitions' }
            $lines.Add("Changed axes: $($changed -join ', '); derived: $actual ($basis).")
            $lines.Add('Non-adjacent comparison: descriptive only; no causal attribution from the combined changes.')
        }
        if ($actual -ceq 'confounded' -or ($adjacent -and $b.Record.comparison -ceq 'confounded')) {
            $lines.Add('CONFOUNDED: descriptive differences only; no skill/model/harness causal attribution.')
        }
        $up = 0
        $down = 0
        $lines.Add('| Dimension | Before | After | Change |')
        $lines.Add('|---|---|---|---|')
        foreach ($dimension in $dimensions) {
            if ($a.Scores.ContainsKey($dimension) -and $b.Scores.ContainsKey($dimension)) {
                $delta = $b.Scores[$dimension] - $a.Scores[$dimension]
                if ($delta -gt 0) { $up++ }
                if ($delta -lt 0) { $down++ }
                $lines.Add("| $(Cell $dimension) | $($a.Scores[$dimension]) | $($b.Scores[$dimension]) | $delta |")
            }
            else { $lines.Add("| $(Cell $dimension) | unavailable | unavailable | unavailable |") }
        }
        $lines.Add('| Outcome | Before | After |')
        $lines.Add('|---|---|---|')
        foreach ($id in $outcomeIds) {
            $before = if ($a.Outcomes.ContainsKey($id)) { $a.Outcomes[$id] } else { 'unavailable' }
            $after = if ($b.Outcomes.ContainsKey($id)) { $b.Outcomes[$id] } else { 'unavailable' }
            $lines.Add("| $id | $before | $after |")
        }
        $failed = @($b.Outcomes.Values | Where-Object { $_ -ceq 'failed' }).Count -gt 0 -or $b.Record.scopeViolation -or
            $campaign.startedTrials[$right].status -cne 'completed'
        $beforeFailed = @($a.Outcomes.Values | Where-Object { $_ -ceq 'failed' }).Count -gt 0 -or $a.Record.scopeViolation -or
            $campaign.startedTrials[$left].status -cne 'completed'
        $observation = if (-not $compatible) { 'incomparable' }
        elseif (-not $a.Complete -or -not $b.Complete) { 'incomplete' }
        elseif ($up -gt 0 -and ($down -gt 0 -or $failed)) { 'mixed: improvement and regression signals' }
        elseif ($down -gt 0 -or $failed) { 'regression signal' }
        elseif ($up -gt 0) { 'observed sample improvement' }
        elseif (-not $beforeFailed) { 'sample tie' }
        else { 'outcome recovery without a rubric gain; no qualifying sample improvement' }
        $lines.Add("Sample observation: **$observation**. Overall: **inconclusive**.")
    }
}
if ($records.Count -lt 2) { $diagnostics.Add('Comparison incomplete: fewer than two trial records.') }

$lines.Add('')
$lines.Add('## AI-credit usage (attributed, deduplicated)')
$lines.Add('Declared completeness is input evidence, not independent host qualification. No estimates or day aggregates substitute for call attribution.')
$lines.Add('Observed attributed charges below are not an exact campaign total unless all usage is complete and settled. Unavailable amounts are unknown, not zero.')
$usage = @{}
$usageValid = $campaign.usageComplete
$duplicates = 0
foreach ($entry in $campaign.usage) {
    Require-Fields $entry @('id', 'trialId', 'kind', 'afterTrial', 'credits', 'settled', 'evidence')
    Require-Text $entry.id
    if ($entry.kind -cnotin @('root', 'child', 'review', 'grader', 'adaptation') -or
        $entry.settled -isnot [bool] -or $entry.afterTrial -isnot [long] -or
        $entry.afterTrial -lt 0 -or $entry.afterTrial -gt $startedIds.Count) {
        throw 'Usage requires a call kind, settlement flag and valid afterTrial ordinal.'
    }
    if ($null -ne $entry.trialId -and $entry.trialId -cnotin $startedIds) { throw 'Usage has unknown trial attribution.' }
    if ($null -ne $entry.trialId -and $entry.afterTrial -ne ([array]::IndexOf($startedIds, $entry.trialId) + 1)) {
        throw 'Trial usage ordinal does not match the started-trial order.'
    }
    if ($null -ne $entry.credits -and
        (($entry.credits -isnot [long] -and $entry.credits -isnot [double] -and $entry.credits -isnot [decimal]) -or
        -not [double]::IsFinite([double]$entry.credits) -or $entry.credits -lt 0)) {
        throw 'Usage credits must be a finite nonnegative number or null (unknown).'
    }
    $citation = Citation $entry.evidence
    $fingerprint = Identity @($entry.trialId, $entry.kind, $entry.afterTrial, $entry.credits, $entry.settled, $citation)
    if ($usage.ContainsKey($entry.id)) {
        if ($usage[$entry.id].Fingerprint -cne $fingerprint) {
            $diagnostics.Add('Conflicting duplicate usage call: attribution/charge is unavailable.')
            $usageValid = $false
        }
        else { $duplicates++ }
        continue
    }
    if (-not $entry.settled -or $null -eq $entry.credits) { $usageValid = $false }
    $usage[$entry.id] = @{ Entry = $entry; Fingerprint = $fingerprint }
}
$lines.Add("Identical duplicate call records ignored: $duplicates.")
$lines.Add('| Call | Trial / campaign | Kind | After trial | Settled credits | Evidence |')
$lines.Add('|---|---|---|---|---|---|')
foreach ($item in @($usage.Values | Sort-Object { $_.Entry.afterTrial }, { $_.Entry.id })) {
    $e = $item.Entry
    $amount = if ($e.settled -and $null -ne $e.credits) { $e.credits } else { 'unavailable' }
    $owner = if ($null -eq $e.trialId) { 'non-trial campaign' } else { $e.trialId }
    $lines.Add("| $(Cell $e.id) | $(Cell $owner) | $($e.kind) | $($e.afterTrial) | $amount | $(Cell ($e.evidence -join ', ')) |")
}
foreach ($id in $startedIds) {
    if (-not $trials.ContainsKey($id) -or -not $trials[$id].Record.usageComplete -or
        @($usage.Values | Where-Object { $_.Entry.trialId -ceq $id }).Count -eq 0) {
        $usageValid = $false
    }
}
if (-not $usageValid) {
    $lines.Add('Usage incomplete or unsettled: exact trial/campaign totals unknown (unavailable). Quality findings remain reportable unless evidence is invalid or conflicting.')
}
$lines.Add('')
$lines.Add('| After started trial | Trial credits | Non-trial cumulative | Campaign cumulative |')
$lines.Add('|---|---|---|---|')
$thresholdNotices = [Collections.Generic.List[string]]::new()
for ($index = 0; $index -lt $startedIds.Count; $index++) {
    $id = $startedIds[$index]
    if ($usageValid) {
        [decimal]$trialTotal = 0; [decimal]$nonTrial = 0; [decimal]$total = 0
        foreach ($item in $usage.Values) {
            $e = $item.Entry
            if ($e.trialId -ceq $id) { $trialTotal += [decimal]$e.credits }
            if ($e.afterTrial -le ($index + 1)) {
                $total += [decimal]$e.credits
                if ($null -eq $e.trialId) { $nonTrial += [decimal]$e.credits }
            }
        }
        $lines.Add("| $(Cell $id) | $trialTotal | $nonTrial | $total |")
        if ($total -ge 10000) {
            $thresholdNotices.Add("- $(Cell $id): observed attributed usage reached the 10000-credit target; no next start, and the operator must stop active work through its supported owner.")
        }
    }
    else { $lines.Add("| $(Cell $id) | unknown | unknown | unknown |") }
}
if ($thresholdNotices.Count) {
    $lines.Add('')
    $lines.AddRange($thresholdNotices)
    $thresholdNotices.Clear()
}

$lines.Add('')
$lines.Add('## Account-usage observations (unattributed to this campaign)')
$lines.Add('Account-wide cumulative observations are separate from call charges: never trial/campaign spend, never added to the ledger, and never a remaining-credit calculation.')
$observations = @{}
if ($campaign.Contains('accountUsageObservations')) {
    if ($campaign.accountUsageObservations -isnot [array]) { throw 'Account usage observations must be an array.' }
    foreach ($observation in $campaign.accountUsageObservations) {
        Require-Fields $observation @('afterTrial', 'credits', 'evidence')
        if ($observation.afterTrial -isnot [long] -or $observation.afterTrial -lt 0 -or
            $observation.afterTrial -gt $startedIds.Count) {
            throw 'Account observation requires a valid afterTrial ordinal.'
        }
        if (($observation.credits -isnot [long] -and $observation.credits -isnot [double] -and
                $observation.credits -isnot [decimal]) -or
            -not [double]::IsFinite([double]$observation.credits) -or $observation.credits -lt 0) {
            throw 'Account observation credits must be a finite nonnegative number.'
        }
        $citation = Citation $observation.evidence
        $fingerprint = Identity @($observation.credits, $citation)
        if ($observations.ContainsKey($observation.afterTrial)) {
            if ($observations[$observation.afterTrial].Fingerprint -cne $fingerprint) {
                throw 'Conflicting account observations at the same checkpoint.'
            }
            continue
        }
        $observations[$observation.afterTrial] = @{ Entry = $observation; Fingerprint = $fingerprint }
    }
}
$lines.Add('')
if ($observations.Count) {
    $lines.Add('| After started trial | Observed account credits (unattributed) | Evidence |')
    $lines.Add('|---|---|---|')
    $previous = 0
    foreach ($item in @($observations.Values | Sort-Object { $_.Entry.afterTrial })) {
        $o = $item.Entry
        if ($o.credits -lt $previous) { throw 'Conflicting account observations: cumulative credits decreased.' }
        $previous = $o.credits
        $lines.Add("| $($o.afterTrial) | $($o.credits) | $(Cell ($o.evidence -join ', ')) |")
        if ($o.credits -ge 10000) {
            $thresholdNotices.Add("- Account checkpoint $($o.afterTrial): visible usage reached the 10000-credit target; no next start, and the operator must stop active work through its supported owner.")
        }
    }
    if ($thresholdNotices.Count) {
        $lines.Add('')
        $lines.AddRange($thresholdNotices)
    }
}
else { $lines.Add('Account usage: unknown; no observations supplied. No spend is inferred from progress or estimates.') }
$lines.Add('')
$lines.Add('The 10000-credit target is manually monitored best-effort, not a hard cap or guaranteed maximum. Delayed or unattributed charges may exceed it. Earlier stopping is allowed.')
$lines.Add("Started trials: $($startedIds.Count)/3; unused slots: $([Math]::Max(0, 3 - $startedIds.Count)). No automatic retry, fourth trial or budget reset.")
$lines.Add('Next paid action: BLOCKED by this offline owner. Real operator authorization, active manual monitoring, skill isolation and disposable-write containment remain required; a report never grants them or starts a trial.')
$lines.Add('')
$lines.Add('## Diagnostics and limitations')
if ($diagnostics.Count) {
    foreach ($diagnostic in $diagnostics) { $lines.Add("- $(Cell $diagnostic)") }
}
else { $lines.Add('No input diagnostics. Successful report creation only; overall benchmark conclusion remains inconclusive.') }
[IO.File]::WriteAllText($output, ($lines -join "`n") + "`n", [Text.UTF8Encoding]::new($false))
if ($diagnostics.Count) { throw "Benchmark evidence invalid/incomplete/incompatible; see diagnostic report: $output" }
Write-Output $output
