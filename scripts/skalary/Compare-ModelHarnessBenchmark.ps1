#requires -Version 7.0
<#
.SYNOPSIS
    Compares explicit local benchmark records without running their contents.
.DESCRIPTION
    TrialPath order is not trial order: campaign.json owns the started-trial order and usage.
    Caller TrialPath and OutputPath resolve from the PowerShell filesystem location once.
    Paths inside records and citations resolve from their own campaign directory.
    An explicitly selected BaselineTrialPath is read-only, under a separate, disjoint root.
    The new Markdown OutputPath and current inputs stay in the first record's directory.
    Invalid/incomplete/incompatible quality evidence or invalid usage throws (nonzero process exit);
    missing/unsettled usage alone leaves quality reportable with unknown spend. A diagnostic report
    is retained when records can be read. A successful report is not live admission or a winner.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateCount(1, 16)][string[]]$TrialPath,
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$BaselineTrialPath,
    [ValidateSet('tracker-v1', 'catalog-v2')][string]$TaskFixture = 'tracker-v1'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'internal\Invoke-UnitTestRun.ps1')

$callerRoot = $ExecutionContext.SessionState.Path.CurrentFileSystemLocation.ProviderPath
$trialFiles = @($TrialPath | ForEach-Object { [IO.Path]::GetFullPath($_, $callerRoot) })
$outputFile = [IO.Path]::GetFullPath($OutputPath, $callerRoot)
function Assert-CampaignRoot {
    param([string]$Path)
    if ($Path.StartsWith('\\')) { throw 'Benchmark inputs must be local, not a network path.' }
    $directory = Get-Item -LiteralPath $Path -Force
    while ($null -ne $directory) {
        if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Campaign directory must not traverse a link or reparse point.'
        }
        $directory = $directory.Parent
    }
}
$root = Split-Path $trialFiles[0] -Parent
Assert-CampaignRoot $root
$baselineFile = if ($PSBoundParameters.ContainsKey('BaselineTrialPath')) {
    if ([string]::IsNullOrWhiteSpace($BaselineTrialPath)) { throw 'BaselineTrialPath must select one retained trial.' }
    [IO.Path]::GetFullPath($BaselineTrialPath, $callerRoot)
}
if ($baselineFile) {
    $baselineRoot = Split-Path $baselineFile -Parent
    Assert-CampaignRoot $baselineRoot
    $currentPrefix = $root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $baselinePrefix = $baselineRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if ($currentPrefix.StartsWith($baselinePrefix, [StringComparison]::OrdinalIgnoreCase) -or
        $baselinePrefix.StartsWith($currentPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Historical and current campaign roots must be separate and disjoint.'
    }
}
$output = Resolve-ConfinedRegularPath -Root $root -Path $outputFile -Label OutputPath -AllowMissing
if (Test-Path -LiteralPath $output) { throw 'OutputPath must be new; retained evidence is never overwritten.' }
if (-not (Test-Path -LiteralPath (Split-Path $output -Parent) -PathType Container)) {
    throw 'OutputPath parent must already exist.'
}
$diagnostics = [Collections.Generic.List[string]]::new()
$lines = [Collections.Generic.List[string]]::new()
$texts = @{}
$evidenceRoot = $root

function Read-LocalText {
    param([string]$Path)
    $full = Resolve-ConfinedRegularPath -Root $evidenceRoot -Path $Path -Label 'Benchmark evidence'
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
        Assert-RelativeEvidencePath $path
        $text = Read-LocalText $path
        if ($line -gt ($text -split '\r?\n').Count) { throw 'Evidence citation line is outside the retained file.' }
    }
    return (($Values | ForEach-Object {
        $parts = $_ -split '#'
        "$(Display-Path $parts[0])#$($parts[1])"
    }) -join ', ')
}

function Assert-RelativeEvidencePath {
    param([string]$Path)
    if ([IO.Path]::IsPathRooted($Path) -or $Path -match '^[A-Za-z][A-Za-z0-9+.-]*:') {
        throw 'Record evidence must use portable campaign-relative paths.'
    }
}

function Display-Path {
    param([string]$Path)
    $relative = [IO.Path]::GetRelativePath((Split-Path $output -Parent),
        [IO.Path]::GetFullPath($Path, $evidenceRoot))
    if ([IO.Path]::IsPathRooted($relative)) {
        throw 'Report citations must be relative; select campaign roots on the same filesystem volume.'
    }
    $relative.Replace('\', '/')
}

function Identity {
    param($Value)
    ConvertTo-Json -InputObject (Canonical $Value) -Depth 30 -Compress
}

function Canonical {
    param($Value)
    if ($Value -is [Collections.IDictionary]) {
        $ordered = [ordered]@{}
        foreach ($key in @($Value.Keys | Sort-Object -CaseSensitive)) { $ordered[$key] = Canonical $Value[$key] }
        return $ordered
    }
    if ($Value -is [array]) { return ,@($Value | ForEach-Object { Canonical $_ }) }
    return $Value
}

function Read-Campaign {
    $value = Read-Record 'campaign.json'
    Require-Fields $value @('id', 'origin', 'startedTrials', 'usageComplete', 'usage')
    Require-Text $value.id
    if ($value.origin -cnotin @('synthetic', 'live')) { throw 'Campaign origin must be synthetic or live.' }
    if ($value.startedTrials -isnot [array] -or $value.startedTrials.Count -eq 0 -or
        $value.usage -isnot [array] -or $value.usageComplete -isnot [bool]) {
        throw 'Campaign requires started trials, usage entries and explicit completeness.'
    }
    $ids = @()
    foreach ($start in $value.startedTrials) {
        Require-Fields $start @('id', 'status')
        Require-Text $start.id
        if ($start.id -cin $ids -or $start.status -cnotin @('completed', 'failed', 'interrupted')) {
            throw 'Started-trial identity is duplicate or its status is invalid.'
        }
        $ids += $start.id
    }
    if ($value.Contains('usageOmitted') -and ($value.usageOmitted -cne 'private usage omitted' -or
            $value.usageComplete -or $value.usage.Count -or
            ($value.Contains('accountUsageObservations') -and
                ($value.accountUsageObservations -isnot [array] -or $value.accountUsageObservations.Count)))) {
        throw 'Sanitized campaign must explicitly omit private usage and account telemetry, not claim zero spend.'
    }
    return $value
}

function Read-Usage {
    param($CampaignRecord)
    $ids = @($CampaignRecord.startedTrials.id)
    $calls = @{}
    $valid = $CampaignRecord.usageComplete
    $duplicates = 0
    foreach ($entry in $CampaignRecord.usage) {
        Require-Fields $entry @('id', 'trialId', 'kind', 'afterTrial', 'credits', 'settled', 'evidence')
        Require-Text $entry.id
        if ($entry.kind -cnotin @('root', 'child', 'review', 'grader', 'adaptation') -or
            $entry.settled -isnot [bool] -or $entry.afterTrial -isnot [long] -or
            $entry.afterTrial -lt 0 -or $entry.afterTrial -gt $ids.Count) {
            throw 'Usage requires a call kind, settlement flag and valid afterTrial ordinal.'
        }
        if ($null -ne $entry.trialId -and $entry.trialId -cnotin $ids) { throw 'Usage has unknown trial attribution.' }
        if ($null -ne $entry.trialId -and $entry.afterTrial -ne ([array]::IndexOf($ids, $entry.trialId) + 1)) {
            throw 'Trial usage ordinal does not match the started-trial order.'
        }
        if ($null -ne $entry.credits -and
            (($entry.credits -isnot [long] -and $entry.credits -isnot [double] -and $entry.credits -isnot [decimal]) -or
            -not [double]::IsFinite([double]$entry.credits) -or $entry.credits -lt 0)) {
            throw 'Usage credits must be a finite nonnegative number or null (unknown).'
        }
        $citation = Citation $entry.evidence
        $fingerprint = Identity @($entry.trialId, $entry.kind, $entry.afterTrial, $entry.credits, $entry.settled, $citation)
        if ($calls.ContainsKey($entry.id)) {
            if ($calls[$entry.id].Fingerprint -cne $fingerprint) {
                $diagnostics.Add('Conflicting duplicate usage call: attribution/charge is unavailable.')
                $valid = $false
            }
            else { $duplicates++ }
            continue
        }
        if (-not $entry.settled -or $null -eq $entry.credits) { $valid = $false }
        $calls[$entry.id] = @{ Entry = $entry; Fingerprint = $fingerprint; Citation = $citation }
    }
    return @{ Calls = $calls; Valid = $valid; Duplicates = $duplicates }
}

function Get-StructuredIdentity {
    param($Record)
    $fields = @('roles', 'grader', 'loadMode', 'projection')
    if (-not @($fields | Where-Object { $Record.Contains($_) }).Count) { return $null }
    Require-Fields $Record $fields
    Require-Fields $Record.roles @('main', 'worker', 'internal-review')
    $models = [ordered]@{}
    $settings = [ordered]@{}
    foreach ($role in $Record.roles.Keys) {
        if ($role -cnotmatch '^[a-z][a-z0-9-]*$') { throw 'Invalid measured role name.' }
        $value = $Record.roles[$role]
        Require-Fields $value @('request', 'exercised', 'observedRouting')
        Require-Fields $value.request @('model')
        Require-Text $value.request.model
        Require-Text $value.observedRouting
        if ($value.exercised -isnot [bool] -or
            (-not $value.exercised -and $value.observedRouting -cne 'unknown')) {
            throw 'Roles require explicit exercise state; unexercised routing stays unknown.'
        }
        $nonModel = [ordered]@{}
        foreach ($key in $value.request.Keys) {
            if ($key -cnotin @('model', 'auto_tier', 'reasoning_effort', 'context_tier', 'agent', 'agent_type', 'mode')) {
                throw 'Role request contains unsupported settings; retain only model and non-model role settings.'
            }
            Require-Text $value.request[$key]
            if ($key -cne 'model') { $nonModel[$key] = $value.request[$key] }
        }
        $models[$role] = $value.request.model
        $settings[$role] = $nonModel
    }
    if ($Record.roles.main.request.model -cne $Record.modelPolicy.model) {
        throw 'Main role request contradicts modelPolicy.'
    }
    foreach ($pair in @(@('auto_tier', 'autoTier'), @('reasoning_effort', 'reasoningEffort'), @('context_tier', 'contextTier'))) {
        $expected = if ($Record.roles.main.request.Contains($pair[0])) { $Record.roles.main.request[$pair[0]] } else { 'omitted' }
        if ($Record.modelPolicy[$pair[1]] -cne $expected) { throw 'Main role settings contradict modelPolicy.' }
    }
    Require-Fields $Record.grader @('method', 'revision', 'request')
    if ($Record.grader.method -cnotin @('manual', 'synthetic', 'model')) { throw 'Unsupported fixed grading method.' }
    Require-Text $Record.grader.revision
    if ($Record.grader.request -isnot [Collections.IDictionary]) { throw 'Grader request must be an explicit settings object.' }
    if ($Record.grader.method -ceq 'model') {
        Require-Fields $Record.grader.request @('model')
        Require-Text $Record.grader.request.model
    }
    foreach ($value in $Record.grader.request.Values) {
        if ($value -is [string]) { Require-Text $value }
        elseif ($value -is [bool]) { continue }
        elseif (($value -isnot [long] -and $value -isnot [double] -and $value -isnot [decimal]) -or
            -not [double]::IsFinite([double]$value)) {
            throw 'Grader settings must be nonempty strings, booleans or finite numbers.'
        }
    }
    if ($Record.loadMode -cnotin @('native-plugin', 'benchmark-project')) { throw 'Unsupported benchmark load mode.' }
    if ($Record.loadMode -ceq 'benchmark-project') {
        Require-Fields $Record.projection @('Revision', 'Companions', 'PayloadSha256')
        if ($Record.projection.Revision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            $Record.projection.Revision -cne $Record.skills.sourceRevision -or
            $Record.projection.PayloadSha256 -cnotmatch '^[0-9a-f]{64}$' -or
            $Record.projection.Companions -isnot [array] -or
            ($Record.projection.Companions -join ',') -cne 'continue-implementation,autopilot,create-implementation-plan,code-review,design-review' -or
            @($Record.projection.Keys | Where-Object { $_ -cnotin @('Revision', 'Companions', 'PayloadSha256') }).Count) {
            throw 'Projection requires its exact source revision, ordered companions and portable payload SHA256 only.'
        }
    }
    elseif ($null -ne $Record.projection) { throw 'Native-plugin records cannot claim a benchmark projection.' }
    return @{
        Models = Identity $models; Settings = Identity $settings
        Grader = Identity $Record.grader; Projection = Identity $Record.projection; LoadMode = $Record.loadMode
    }
}

function Read-SourceCoverage {
    param($Record, $Structured)
    if (-not $Structured -or $Structured.LoadMode -cne 'benchmark-project') { return $null }
    if (-not $Record.Contains('sourceCoveragePath') -or -not $Record.sourceCoveragePath) {
        $diagnostics.Add("$($Record.id): source coverage incomplete (missing or legacy).")
        return $null
    }
    Assert-RelativeEvidencePath $Record.sourceCoveragePath
    $coverage = Read-Record $Record.sourceCoveragePath
    Require-Fields $coverage @('projection', 'contexts')
    if ((Identity $coverage.projection) -cne $Structured.Projection -or
        $coverage.contexts -isnot [array] -or -not $coverage.contexts.Count) {
        $diagnostics.Add("$($Record.id): source coverage incomplete (projection or contexts incompatible).")
        return $null
    }
    $contexts = @{}
    $roles = @{}
    $signature = @{}
    $versions = @{}
    $canaryMarkers = @{}
    foreach ($context in $coverage.contexts) {
        Require-Fields $context @('id', 'role', 'required', 'resources')
        Require-Text $context.id
        if ($contexts.ContainsKey($context.id) -or -not $Record.roles.Contains($context.role) -or
            -not $Record.roles[$context.role].exercised -or $context.required -isnot [array] -or
            -not $context.required.Count -or $context.resources -isnot [array]) {
            throw 'Invalid, duplicate or unexercised retained source coverage context.'
        }
        $contexts[$context.id] = $true
        $roles[$context.role] = $true
        $skills = @($context.required | Where-Object { $_ -cmatch '^\.github/skills/(ci|cip|autopilot|cr|dr)/SKILL\.md$' })
        if ($skills.Count -ne 1 -or @($context.required | Select-Object -Unique).Count -ne $context.required.Count) {
            throw 'Retained source coverage requires one active skill and unique operation resources.'
        }
        $skill = $skills[0].Split('/')[2]
        foreach ($field in @('agent', 'agent_type')) {
            if (-not $Record.roles[$context.role].request.Contains($field)) { continue }
            $agent = ($Record.roles[$context.role].request[$field] -split ':')[-1]
            if ($agent -cnotin @('autopilot', 'cr', 'dr') -or ".github/agents/$agent.agent.md" -cnotin $context.required) {
                throw 'Retained source coverage omits the requested role agent.'
            }
        }
        if (-not @($context.required | Where-Object {
            ($_ -cmatch "^\.github/skills/$skill/scripts/[^/]+\.psm?1$" -and
                $_ -cne '.github/skills/ci/scripts/CiCoordination.psm1') -or
            ($skill -ceq 'cr' -and $_ -ceq '.github/agents/scripts/Get-ReviewScope.ps1')
        }).Count -or ($skill -cin @('autopilot', 'cr', 'dr') -and
            ".github/agents/$skill.agent.md" -cnotin $context.required)) {
            throw 'Retained source coverage omits the operation helper or active agent.'
        }
        $seen = @{}
        foreach ($resource in $context.resources) {
            Require-Fields $resource @('resource', 'kind', 'sha256', 'evidence')
            if ($resource.resource -cnotin $context.required -or $seen.ContainsKey($resource.resource) -or
                $resource.sha256 -cnotmatch '^[0-9a-f]{64}$') {
                throw 'Retained source coverage has duplicate, unbound or malformed resources.'
            }
            $instruction = $resource.resource -cmatch '^\.github/(skills/(ci|cip|autopilot|cr|dr)/SKILL\.md|agents/(autopilot|cr|dr)\.agent\.md)$'
            if (($instruction -and $resource.kind -cnotin @('origin', 'canary')) -or
                (-not $instruction -and ($resource.kind -cne 'helper' -or
                    $resource.resource -cnotmatch '^\.github/(skills/[a-z-]+/scripts|agents/scripts)/[A-Za-z0-9._-]+\.psm?1$'))) {
                throw 'Retained source coverage cannot substitute canaries for helper execution.'
            }
            if ($resource.kind -ceq 'canary') {
                Require-Fields $resource @('marker')
                if ($resource.marker -cnotmatch '^skalary-canary:[0-9a-f]{16}$') {
                    throw 'Retained canary coverage requires its observed version marker.'
                }
            }
            if (($versions.ContainsKey($resource.resource) -and $versions[$resource.resource] -cne $resource.sha256) -or
                ($resource.kind -ceq 'canary' -and $canaryMarkers.ContainsKey($resource.resource) -and
                    $canaryMarkers[$resource.resource] -cne $resource.marker)) {
                $diagnostics.Add("$($Record.id): source coverage incomplete (conflicting resource version).")
                return $null
            }
            $versions[$resource.resource] = $resource.sha256
            if ($resource.kind -ceq 'canary') { $canaryMarkers[$resource.resource] = $resource.marker }
            $citation = Citation $resource.evidence
            $lines.Add("Source coverage $(Cell $context.id)/$(Cell $context.role): $(Cell $resource.resource) [$($resource.kind)], $(Cell $resource.sha256); $(Cell $citation).")
            $seen[$resource.resource] = $true
        }
        if (@($context.required | Where-Object { -not $seen.ContainsKey($_) }).Count) {
            $diagnostics.Add("$($Record.id): source coverage incomplete (missing operation resource).")
            return $null
        }
        $key = "$($context.role):$skill"
        $previous = if ($signature.ContainsKey($key)) { @($signature[$key]) } else { @() }
        $signature[$key] = @($previous + $context.required | Sort-Object -CaseSensitive -Unique)
    }
    if (@($Record.roles.Keys | Where-Object { $Record.roles[$_].exercised -and -not $roles.ContainsKey($_) }).Count) {
        $diagnostics.Add("$($Record.id): source coverage incomplete (missing exercised role).")
        return $null
    }
    $lines.Add('Source coverage is retained descriptive evidence only, never live dispatch authority. Canary matches show content availability only; exclusive loading, absence of mixed/installed fallback, effective routing and isolation remain unknown.')
    return @{ Shape = Identity $signature; Versions = Identity $versions; CanaryMarkers = $canaryMarkers }
}

$fixtureRoot = Join-Path $PSScriptRoot '..\..\tests\evals\fixtures\model-harness-benchmark'
$fixture = if ($TaskFixture -ceq 'catalog-v2') {
    Join-Path $fixtureRoot 'catalog-v2\evaluator'
} else {
    Join-Path $fixtureRoot 'evaluator'
}
$rubric = Get-Content -LiteralPath (Join-Path $fixture 'rubric.json') -Raw | ConvertFrom-Json
$truth = Get-Content -LiteralPath (Join-Path $fixture 'task-truth.json') -Raw | ConvertFrom-Json
$dimensions = @($rubric.dimensions.name)
$outcomeIds = @($truth.outcomes.id)
$campaign = Read-Campaign
$records = @($trialFiles | ForEach-Object {
    @{ Record = (Read-Record $_); Campaign = $campaign; Root = $root; Historical = $false }
})
$startedIds = @($campaign.startedTrials.id)
$orderedKeys = @($startedIds | ForEach-Object { Identity @($campaign.id, $_) })
if ($baselineFile) {
    $evidenceRoot = $baselineRoot
    $historicalCampaign = Read-Campaign
    if ($historicalCampaign.id -ceq $campaign.id -or $historicalCampaign.origin -cne $campaign.origin) {
        throw 'Historical campaign must have its original distinct identity and the same synthetic/live origin.'
    }
    if ($historicalCampaign.Contains('accountUsageObservations') -and
            ($historicalCampaign.accountUsageObservations -isnot [array] -or $historicalCampaign.accountUsageObservations.Count)) {
        throw 'Retained baseline must omit account telemetry.'
    }
    $historicalUsage = Read-Usage $historicalCampaign
    $baselineRecord = Read-Record $baselineFile
    $records = @(@{ Record = $baselineRecord; Campaign = $historicalCampaign; Root = $baselineRoot; Historical = $true }) + $records
    $orderedKeys = @(Identity @($historicalCampaign.id, $baselineRecord.id)) + $orderedKeys
    $evidenceRoot = $root
}
if ($startedIds.Count -gt 3) { $diagnostics.Add('Trial limit exceeded: fourth-trial admission is refused; failed/interrupted starts count.') }
$lines.Add("# Model/harness comparison - $($campaign.origin.ToUpperInvariant())")
$lines.Add('')
$lines.Add("Campaign: $(Cell $campaign.id). Overall result: **inconclusive**.")
if ($TaskFixture -ceq 'catalog-v2') { $lines.Add('Task fixture: catalog-v2; rubric revision: 2.') }
$lines.Add('Single samples are descriptive, not a statistical or universal winner. Report creation is not benchmark success or live admission.')
if ($campaign.origin -ceq 'synthetic') { $lines.Add('SYNTHETIC DEMO ONLY: no measured model, App, skill-quality or recovery evidence.') }
$lines.Add('Requested routing is not observed routing. Unknown stays unknown; routing and delegation differences limit causal claims.')
if ($TaskFixture -ceq 'catalog-v2') {
    $lines.Add('Catalog v2: all acceptance outcomes are public. No hidden coverage, generalization or automatic promotion is claimed.')
} else {
    $lines.Add('Same-task adaptation risks overfitting; no held-out result or automatic promotion is claimed.')
}

$trials = @{}
foreach ($inputRecord in $records) {
    $record = $inputRecord.Record
    $recordCampaign = $inputRecord.Campaign
    $evidenceRoot = $inputRecord.Root
    Require-Fields $record @('id', 'campaignId', 'origin', 'arm', 'comparison', 'taskRevision',
        'rubricRevision', 'instructionsRevision', 'skills', 'modelPolicy', 'harness', 'observedRouting',
        'delegation', 'setupEvidence', 'planPath', 'diffPath', 'gradesPath', 'outcomesPath',
        'scopeViolation', 'defectHandling', 'defectEvidence', 'usageComplete')
    foreach ($field in @('id', 'arm', 'taskRevision', 'rubricRevision', 'instructionsRevision', 'observedRouting', 'delegation')) {
        Require-Text $record[$field]
    }
    $recordTask = if ($record.Contains('taskFixture')) { $record.taskFixture } else { 'tracker-v1' }
    if ($recordTask -cne $TaskFixture) {
        $diagnostics.Add("$($record.id): incompatible task fixture.")
    }
    if ($record.taskRevision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'Task revision must be an exact Git commit, not a mutable label.'
    }
    if ($record.rubricRevision -cne [string]$rubric.revision) {
        $diagnostics.Add("$($record.id): incompatible frozen rubric revision.")
    }
    $key = Identity @($record.campaignId, $record.id)
    if ($trials.ContainsKey($key) -or $record.id -cnotin @($recordCampaign.startedTrials.id)) {
        throw 'Trial identity is duplicate or absent from the campaign started-trial list.'
    }
    if ($record.campaignId -cne $recordCampaign.id -or $record.origin -cne $recordCampaign.origin) {
        throw 'Mixed campaign or synthetic/live origins cannot be compared.'
    }
    if ($recordCampaign.Contains('usageOmitted') -and $record.usageComplete) {
        throw 'Sanitized trial must declare omitted usage incomplete.'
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
    $structured = Get-StructuredIdentity $record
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
    $status = (@($recordCampaign.startedTrials | Where-Object id -CEQ $record.id))[0].status
    $lines.Add("Campaign identity: $(Cell $record.campaignId); historical: $($inputRecord.Historical). Origin: $($record.origin); started status: $status.")
    if ($inputRecord.Historical) {
        $lines.Add("Historical baseline: read-only evidence; starts and spend excluded from the current campaign. Original starts: $($recordCampaign.startedTrials.Count); distinct historical charge records: $($historicalUsage.Calls.Count).")
        $lines.Add('Historical spend is not imported or totalled. Omitted/unavailable private usage remains unknown, not zero.')
    }
    $lines.Add("Task revision: $(Cell $record.taskRevision); rubric: $(Cell $record.rubricRevision); other instructions: $(Cell $record.instructionsRevision).")
    $lines.Add("Skills/plugins/source: $(Cell $identities.skills).")
    $lines.Add("Requested model policy: $(Cell $identities.modelPolicy).")
    $lines.Add("Harness/build/tools: $(Cell $identities.harness).")
    if ($structured) {
        $lines.Add("Per-role requests/exercise/observations: $(Cell (Identity $record.roles)).")
        $lines.Add("Fixed separate grader: $(Cell $structured.Grader). Load mode: $($structured.LoadMode); projection: $(Cell $structured.Projection).")
    }
    else { $lines.Add('Legacy descriptive evidence: structured role/grader/source identity unavailable; cannot qualify a new controlled non-regression result.') }
    $lines.Add("Observed routing: $(Cell $record.observedRouting). Delegation: $(Cell $record.delegation). Evidence: $(Cell $setupCitation).")
    $lines.Add("Scope violation: $($record.scopeViolation). Defect handling: $($record.defectHandling) ($(Cell $defectCitation)).")
    $sourceCoverage = Read-SourceCoverage $record $structured
    $complete = $recordTask -ceq $TaskFixture -and $record.rubricRevision -ceq [string]$rubric.revision
    foreach ($field in @('planPath', 'diffPath')) {
        if ([string]::IsNullOrWhiteSpace($record[$field])) {
            $diagnostics.Add("$($record.id): $field unavailable.")
            $complete = $false
        }
        else {
            Assert-RelativeEvidencePath $record[$field]
            $artifact = Read-LocalText $record[$field]
            if ([string]::IsNullOrWhiteSpace($artifact)) {
                $diagnostics.Add("$($record.id): $field is empty.")
                $complete = $false
            }
            $lines.Add("${field}: $(Cell (Display-Path $record[$field])).")
        }
    }
    $scores = @{}
    $outcomes = @{}
    foreach ($kind in @('grades', 'outcomes')) {
        $path = $record["${kind}Path"]
        $items = @()
        if (-not [string]::IsNullOrWhiteSpace($path)) {
            Assert-RelativeEvidencePath $path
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
    $trials[$key] = @{
        Record = $record; Identity = $identities; Structured = $structured; Status = $status
        Scores = $scores; Outcomes = $outcomes; Complete = $complete; Coverage = $sourceCoverage
        TaskMatch = $recordTask -ceq $TaskFixture
    }
}
foreach ($id in $startedIds) {
    if (-not $trials.ContainsKey((Identity @($campaign.id, $id)))) { $diagnostics.Add("Started trial $id has no record; evidence unavailable.") }
}
$evidenceRoot = $root

$lines.Add('')
$lines.Add('## Paired observations (never averaged)')
$transitions = @{}
# Verify adjacent declarations before deriving comparisons across those transitions.
for ($distance = 1; $distance -lt $orderedKeys.Count; $distance++) {
    for ($left = 0; $left + $distance -lt $orderedKeys.Count; $left++) {
        $right = $left + $distance
        $adjacent = $distance -eq 1
        $a = $trials[$orderedKeys[$left]]
        $b = $trials[$orderedKeys[$right]]
        if ($null -eq $a -or $null -eq $b) { continue }
        $label = "$($a.Record.id) -> $($b.Record.id)"
        if ($baselineFile) { $label = "$($a.Record.campaignId)/$($a.Record.id) -> $($b.Record.campaignId)/$($b.Record.id)" }
        $compatible = $a.TaskMatch -and $b.TaskMatch -and
            $a.Record.rubricRevision -ceq [string]$rubric.revision -and
            $b.Record.rubricRevision -ceq [string]$rubric.revision
        foreach ($field in @('taskRevision', 'rubricRevision', 'instructionsRevision')) {
            if ($a.Record[$field] -cne $b.Record[$field]) {
                $diagnostics.Add("${label}: incompatible $field.")
                $compatible = $false
            }
        }
        $changed = @()
        $axes = @(@('skills', 'skill'), @('modelPolicy', 'model'), @('harness', 'harness'))
        if ($a.Structured -and $b.Structured) {
            $axes = @(@('skills', 'skill'), @('harness', 'harness'))
            if ($a.Structured.Models -cne $b.Structured.Models) { $changed += 'model' }
            if ($a.Structured.Settings -cne $b.Structured.Settings) { $changed += 'role-settings' }
            if ($a.Structured.LoadMode -cne $b.Structured.LoadMode) { $changed += 'load-mode' }
            elseif ($a.Structured.Projection -cne $b.Structured.Projection) { $changed += 'skill' }
            if ($a.Structured.Grader -cne $b.Structured.Grader) {
                $diagnostics.Add("${label}: incompatible fixed grader.")
                $compatible = $false
            }
        }
        elseif ($baselineFile -or $a.Structured -or $b.Structured) {
            $diagnostics.Add("${label}: structured role/grader/source evidence unavailable.")
            $compatible = $false
        }
        foreach ($axis in $axes) {
            if ($a.Identity[$axis[0]] -cne $b.Identity[$axis[0]]) { $changed += $axis[1] }
        }
        $changed = @($changed | Select-Object -Unique)
        $actual = if ($changed.Count -eq 0) { 'repeat' }
        elseif ($changed.Count -eq 1 -and $changed[0] -cin @('skill', 'model', 'harness')) { $changed[0] }
        else { 'confounded' }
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
            $b.Status -cne 'completed'
        $beforeFailed = @($a.Outcomes.Values | Where-Object { $_ -ceq 'failed' }).Count -gt 0 -or $a.Record.scopeViolation -or
            $a.Status -cne 'completed'
        $coverageComplete = $a.Coverage -and $b.Coverage -and $a.Coverage.Shape -ceq $b.Coverage.Shape
        if ($coverageComplete -and $a.Structured.Projection -ceq $b.Structured.Projection) {
            $coverageComplete = $a.Coverage.Versions -ceq $b.Coverage.Versions -and -not @(
                $a.Coverage.CanaryMarkers.Keys | Where-Object {
                    $b.Coverage.CanaryMarkers.ContainsKey($_) -and
                    $a.Coverage.CanaryMarkers[$_] -cne $b.Coverage.CanaryMarkers[$_]
                }
            ).Count
        }
        if ($a.Coverage -and $b.Coverage -and -not $coverageComplete) {
            $diagnostics.Add("${label}: source coverage incomplete (incompatible operation coverage).")
        }
        $observation = if (-not $compatible) { 'incomparable' }
        elseif (-not $a.Complete -or -not $b.Complete) { 'incomplete' }
        elseif ($up -gt 0 -and ($down -gt 0 -or $failed)) { 'mixed: improvement and regression signals' }
        elseif ($down -gt 0 -or $failed) { 'regression signal' }
        elseif (-not $coverageComplete) { 'incomplete: controlled source coverage unavailable or incompatible' }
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
$currentUsage = Read-Usage $campaign
$usage = $currentUsage.Calls
$usageValid = $currentUsage.Valid
$lines.Add("Identical duplicate call records ignored: $($currentUsage.Duplicates).")
$lines.Add('| Call | Trial / campaign | Kind | After trial | Settled credits | Evidence |')
$lines.Add('|---|---|---|---|---|---|')
foreach ($item in @($usage.Values | Sort-Object { $_.Entry.afterTrial }, { $_.Entry.id })) {
    $e = $item.Entry
    $amount = if ($e.settled -and $null -ne $e.credits) { $e.credits } else { 'unavailable' }
    $owner = if ($null -eq $e.trialId) { 'non-trial campaign' } else { $e.trialId }
    $lines.Add("| $(Cell $e.id) | $(Cell $owner) | $($e.kind) | $($e.afterTrial) | $amount | $(Cell $item.Citation) |")
}
foreach ($id in $startedIds) {
    $key = Identity @($campaign.id, $id)
    if (-not $trials.ContainsKey($key) -or -not $trials[$key].Record.usageComplete -or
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
        $observations[$observation.afterTrial] = @{ Entry = $observation; Fingerprint = $fingerprint; Citation = $citation }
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
        $lines.Add("| $($o.afterTrial) | $($o.credits) | $(Cell $item.Citation) |")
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
if ($TaskFixture -ceq 'catalog-v2') {
    $lines.Add('Next paid action: BLOCKED by this offline owner. A future catalog campaign requires separate live admission and a fresh catalog baseline, real operator authorization, active manual monitoring, applicable source/model admission and acknowledgment of residual host risk.')
} else {
    $lines.Add('Next paid action: BLOCKED by this offline owner. Real operator authorization, active manual monitoring, qualified project-source loading and role requests, and explicit acknowledgment of residual host risk remain required.')
}
$lines.Add('Use declared fixture write paths, synthetic no-remote data and normal trust/tool approvals; do not perform provider/deploy actions or read/copy host credentials. These precautions do not enforce filesystem or credential isolation.')
if ($TaskFixture -ceq 'catalog-v2') {
    $lines.Add('All catalog acceptance tests and facts are public; evaluator rubric and references stay outside participant inputs but remain host-accessible in principle. Observed prohibited access contaminates the trial and consumes its start.')
} else {
    $lines.Add('Evaluator inputs are withheld from prompts and trial worktrees but remain host-accessible in principle. Observed leakage or prohibited access contaminates the trial and consumes its start.')
}
$lines.Add('A report never grants permission or starts a trial.')
$lines.Add('')
$lines.Add('## Diagnostics and limitations')
if ($diagnostics.Count) {
    foreach ($diagnostic in $diagnostics) { $lines.Add("- $(Cell $diagnostic)") }
}
else { $lines.Add('No input diagnostics. Successful report creation only; overall benchmark conclusion remains inconclusive.') }
[IO.File]::WriteAllText($output, ($lines -join "`n") + "`n", [Text.UTF8Encoding]::new($false))
if ($diagnostics.Count) { throw "Benchmark evidence invalid/incomplete/incompatible; see diagnostic report: $output" }
Write-Output $output
