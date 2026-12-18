#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [ValidatePattern('^[0-9a-f]{6}$')][string]$PlanId,
    [switch]$ListPlans,
    [string]$ExpectedIdentity,
    [switch]$ExecutionInput,
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
    [string]$WorkerOwnerRoot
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
if ($WorkerOwnerRoot) {
    $ownerCommon = & git -C $WorkerOwnerRoot rev-parse --path-format=absolute --git-common-dir
    if ($LASTEXITCODE) { throw 'Cannot identify the selected repository.' }
    $workerCommon = & git -C $root rev-parse --path-format=absolute --git-common-dir
    if ($LASTEXITCODE -or $workerCommon -ne $ownerCommon) { throw 'Worker belongs to a different repository.' }
    $workerGit = & git -C $root rev-parse --path-format=absolute --git-dir
    if ($LASTEXITCODE -or $workerGit -eq $workerCommon -or $root -eq $WorkerOwnerRoot) {
        throw 'Worker checklist reads require a distinct linked worktree, not the primary checkout.'
    }
}
# Inventory readers historically follow directory links and suppress enumeration errors.
# Preflight their entire shallow corpus before any reader can consume candidate metadata.
$identities = @{}
$workerInventoryIds = @()
$reviews = if (-not $WorkerOwnerRoot) {
    & (Join-Path $PSScriptRoot 'ReviewHistory.ps1') -RepoRoot $root -ReadOnly
}
try {
    $corpus = New-PlanCorpusConfinementContext -RepoRoot $root
    $archiveContext = $null
    $folders = @(Get-ChildItem -LiteralPath $corpus.PlansPath -Directory -ErrorAction Stop)
    $archive = @($folders | Where-Object Name -EQ 'archived')
    if ($archive.Count) {
        $archiveContext = New-PlanConfinementContext -PlanDir $archive[0].FullName -CorpusContext $corpus
        $folders += @(Get-ChildItem -LiteralPath $archive[0].FullName -Directory -ErrorAction Stop)
    }
    foreach ($folder in $folders) {
        $folderIdentity = ConvertFrom-PlanFolderName -FolderName $folder.Name
        if (-not $folderIdentity) { continue }
        if ($WorkerOwnerRoot -and $folderIdentity.Scheme -eq 'new' -and $folderIdentity.FolderId -cne $PlanId) { continue }
        $workerInventoryIds += $folderIdentity.FolderId
        $candidateContext = if ($archiveContext -and $folder.Parent.FullName -eq $archiveContext.PlanPath) {
            $folder.Refresh()
            if (($folder.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Plan corpus ancestor '$($folder.FullName)' is not a regular directory."
            }
            $archiveContext
        }
        else { New-PlanConfinementContext -PlanDir $folder.FullName -CorpusContext $corpus }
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
    [ordered]@{ Root = $root; Status = $status; Detail = $_.Exception.Message; Plans = @(); Reviews = $reviews } |
        ConvertTo-Json -Depth 14 -EscapeHandling EscapeNonAscii
    return
}
$inventory = @(if ($WorkerOwnerRoot) {
    Get-PlanInventory -RepoRoot $root -CanonicalIdFilter $workerInventoryIds
}
else { Get-PlanInventory -RepoRoot $root })
if ($ListPlans) {
    [ordered]@{
        Root = $root
        Reviews = $reviews
        Status = if ($inventory.Count) { 'ready' } else { 'empty' }
        Detail = if ($inventory.Count) { 'Choose a plan to read its contents. No run is selected.' }
            else { 'No plans were found in docs/implementation-plans.' }
        Plans = @($inventory | ForEach-Object {
            [ordered]@{ PlanId = $_.Id; Slug = $_.Slug; FolderName = $_.FolderName
                IsArchived = $_.IsArchived; Identity = "$($_.FolderName):$($identities[$_.Path])" }
        })
    } | ConvertTo-Json -Depth 14 -EscapeHandling EscapeNonAscii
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
$savedReviews = @()
$savedReviewsError = $null
if (-not $WorkerOwnerRoot) {
    try {
        $reviewsPath = Resolve-PlanAssetPath -PlanDir $plan.Path -Layout $layout -Kind Reviews
        if (Test-Path -LiteralPath $reviewsPath) {
            $null = Resolve-ConfinedPlanPath -Context $context -Path $reviewsPath -PathType Container
            $reviewBytes = 0
            foreach ($file in (Get-ChildItem -LiteralPath $reviewsPath -Filter '*.md' -File -Force -ErrorAction Stop | Sort-Object Name)) {
                $stream = Open-ConfinedPlanFile -Context $context -Path $file.FullName
                try {
                    $reviewBytes += $stream.Length
                    if ($stream.Length -gt 65536 -or $reviewBytes -gt 1MB) { throw 'Saved reviews exceed the 64 KiB document or 1 MiB total limit.' }
                    $reviewReader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
                    try { $text = $reviewReader.ReadToEnd() }
                    finally { $reviewReader.Dispose() }
                }
                finally { $stream.Dispose() }
                if (@(Find-HighConfidenceSecret -Value $text).Count) { throw 'Sensitive saved review content was withheld.' }
                $savedReviews += [ordered]@{
                    Source = [IO.Path]::GetRelativePath($plan.Path, $file.FullName).Replace('\', '/')
                    Text = $text
                }
            }
        }
    }
    catch {
        $savedReviews = @()
        $savedReviewsError = "Saved plan reviews unavailable: $($_.Exception.Message)"
    }
}
$metadata = Get-PlanMetadata -Path $planFile -RepoRoot $root -PlanContent $content
if ($WorkerOwnerRoot) {
    [ordered]@{
        Root = $root; PlanId = $plan.Id; Slug = $plan.Slug
        Steps = @($metadata.Steps | Select-Object Id, Body, Phase, Status)
    } | ConvertTo-Json -Depth 5 -EscapeHandling EscapeNonAscii
    return
}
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
$progress = Get-PlanProgress -Metadata $metadata

$baseline = $null
$baselineError = $null
try {
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference $PlanId
}
catch {
    $baselineError = $_.Exception.Message
}

$appDecisionHistory = [ordered]@{
    Source = 'assets/unattended-decissions.md'; Text = $null; Error = $null; Missing = $false
}
try {
    $stream = Open-ConfinedPlanFile -Context $context -Path (Join-Path $plan.Path $appDecisionHistory.Source)
    try {
        if ($stream.Length -gt 65536) { throw 'App decision record exceeds the bounded metadata limit.' }
        $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
        try { $historyText = $reader.ReadToEnd() }
        finally { $reader.Dispose() }
    }
    finally { $stream.Dispose() }
    if ([string]::IsNullOrWhiteSpace($historyText)) { throw 'App decision record is empty.' }
    if (@(Find-HighConfidenceSecret -Value $historyText).Count) {
        throw 'App decision history withheld: sensitive content detected by the existing secret guard.'
    }
    # Preserve Markdown history; validate existing structured fences without binding them to a run.
    $blocks = [regex]::Matches($historyText, '(?ms)^```requirement-disposition[ \t]*\r?\n(?<json>.*?)^```[ \t]*\r?$')
    if ([regex]::Matches($historyText, '(?m)^```requirement-disposition\b').Count -ne $blocks.Count) {
        throw 'App disposition record contains an incomplete block.'
    }
    foreach ($block in $blocks) {
        $item = $block.Groups['json'].Value | ConvertFrom-Json -AsHashtable -NoEnumerate -ErrorAction Stop
        if ($item -isnot [System.Collections.IDictionary]) { throw 'App disposition record must contain a JSON object.' }
    }
    $appDecisionHistory.Text = $historyText
}
catch [System.Management.Automation.ItemNotFoundException], [IO.FileNotFoundException], [IO.DirectoryNotFoundException] {
    $appDecisionHistory.Missing = $true
}
catch { $appDecisionHistory.Error = "Ordinary App decision history could not be read: $($_.Exception.Message)" }

$runs = @()
$run = $null
$runError = $null
try {
    $assetDirectory = Join-Path $plan.Path 'assets'
    if (Test-Path -LiteralPath $assetDirectory) {
        $null = Resolve-ConfinedPlanPath -Context $context -Path $assetDirectory -PathType Container
        $runs = @(Get-ChildItem -LiteralPath $assetDirectory -Filter 'coordination-*.jsonl' -File -ErrorAction Stop |
            Where-Object Name -CMatch '^coordination-[A-Za-z0-9][A-Za-z0-9._-]{0,95}\.jsonl$' |
            Sort-Object Name | ForEach-Object {
                [ordered]@{ RunId = $_.BaseName.Substring(13); File = $_.Name }
            })
    }
    if ($RunId) {
        if (@($runs | Where-Object RunId -CEQ $RunId).Count -ne 1) {
            throw 'Selected recorded run is missing. Choose a run again.'
        }
        Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
        $stream = Open-ConfinedPlanFile -Context $context -Path (Join-Path $assetDirectory "coordination-$RunId.jsonl")
        try {
            if ($stream.Length -gt 8MB) { throw 'Recorded journal exceeds the 8 MiB metadata limit.' }
            $bytes = [byte[]]::new($stream.Length)
            $stream.ReadExactly($bytes)
        }
        finally { $stream.Dispose() }
        $records = @(Read-CiJournalTransport -Content $bytes)
        $header = $records[0]
        if ($header.PlanId -cne $PlanId -or $header.RunId -cne $RunId) {
            throw 'Recorded journal does not match the selected plan and run.'
        }
        $events = @($records | Select-Object -Skip 1)
        $run = [ordered]@{
            RunId = $RunId; WriterId = $header.WriterId
            Runtime = $header.Identity.Runtime
            CriteriaMatches = $null -ne $baseline -and $header.CriteriaCommit -ceq $baseline.BaselineCommit
            EventCount = $events.Count
            Events = @($events | Select-Object -Last 20 |
                Select-Object TimeUtc, Kind, Outcome, SliceId, Reason)
            Assignments = @(
                foreach ($slice in $header.Slices) {
                    $stepId = $slice.PSObject.Properties['StepId']
                    $step = @(if ($stepId) { $metadata.Steps | Where-Object Id -CEQ $stepId.Value })
                    $dispatch = $events | Where-Object { $_.SliceId -ceq $slice.Id -and $_.Kind -ceq 'dispatch' } | Select-Object -Last 1
                    $sessions = @(if ($dispatch) { $dispatch.References | Where-Object { $_.Kind -ceq 'session' -and $_.Available } })
                    $latest = $events | Where-Object SliceId -CEQ $slice.Id | Select-Object -Last 1
                    $integration = $events | Where-Object {
                        $_.SliceId -ceq $slice.Id -and $_.Kind -ceq 'integrate' -and $_.Outcome -ceq 'success' -and
                        $dispatch -and $_.Sequence -gt $dispatch.Sequence
                    } | Select-Object -Last 1
                    $commits = @(if ($integration) { $integration.References | Where-Object { $_.Kind -ceq 'commit' -and $_.Available } })
                    [ordered]@{
                        SliceId = $slice.Id
                        StepId = if ($step.Count -eq 1) { $step[0].Id } else { $null }
                        SessionId = if ($sessions.Count -eq 1 -and $header.Identity.Runtime -ceq 'app' -and
                            $sessions[0].Value -cmatch '^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$') { $sessions[0].Value } else { $null }
                        Latest = $latest | Select-Object TimeUtc, Kind, Outcome, Reason
                        ResultCommit = if ($commits.Count -eq 3) { $commits[1].Value } else { $null }
                        IntegrationCommit = if ($commits.Count -eq 3) { $commits[2].Value } else { $null }
                    }
                }
            )
        }
    }
}
catch { $runError = $_.Exception.Message }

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
    Stage = $markers.CipStage
    Scope = $markers.Scope
    Baseline = $baseline
    BaselineError = $baselineError
    Intent = $intent
    IntentError = $null
    Planning = $planning
    ReturnReferences = @($returnReferences | Sort-Object Source, Id -Unique)
    Progress = $progress
    Phases = @(
        foreach ($title in ($metadata.PhaseSteps.Keys | Sort-Object { [int]([regex]::Match($_, '\d+').Value) })) {
            $steps = @($metadata.PhaseSteps[$title])
            [ordered]@{ Title = $title; Total = $steps.Count; Completed = @($steps | Where-Object Status -EQ 'x').Count }
        }
    )
    Steps = @($metadata.Steps | Select-Object Id, Body, Phase, Role, After, Status)
    Runs = $runs
    Run = $run
    RunError = $runError
    AppDecisionHistory = $appDecisionHistory
    Reviews = $reviews
    SavedReviews = $savedReviews
    SavedReviewsError = $savedReviewsError
    Execution = $execution
} | ConvertTo-Json -Depth 10 -EscapeHandling EscapeNonAscii
