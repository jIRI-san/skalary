#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking

function Read-CiIssueGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Issue Git identity check failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

function Assert-CiIssueSource {
    param($RevisionSet, $Admission)
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId
    if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
        throw 'Issue criteria authority changed.'
    }
    $origin = Read-CiIssueGit $owner.Root @('remote', 'get-url', 'origin')
    if ($origin -inotmatch ('^(?:https://github\.com/|git@github\.com:)' +
            [regex]::Escape($Admission.Repository) + '(?:\.git)?$')) {
        throw 'Selected issue repository is not this checkout origin.'
    }
    Read-CiIssueGit $owner.Root @('merge-base', '--is-ancestor', $baseline.BaselineCommit, $Admission.PlanCommit) | Out-Null
    Read-CiIssueGit $owner.Root @('merge-base', '--is-ancestor', $Admission.PlanCommit, 'HEAD') | Out-Null
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    if ($plan.IsArchived) { throw 'An archived issue plan cannot start another run.' }
    $relative = [IO.Path]::GetRelativePath($owner.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
    if ($Admission.PlanPath -cne $relative) { throw 'Issue permalink names a different plan path.' }
    $content = Read-CiIssueGit $owner.Root @('show', "$($Admission.PlanCommit):$relative")
    $markers = Get-PlanHeaderMarkers -Content $content
    if ($markers.PlanningConfirmed -cne $baseline.Marker -or $markers.PlanId -cne $baseline.PlanId) {
        throw 'Issue permalink is stale or does not name this confirmed plan.'
    }
    foreach ($kind in @('Intent', 'Requirements', 'Risks', 'Decisions')) {
        $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind $kind
        $asset = [IO.Path]::GetRelativePath($owner.Root, $path).Replace('\', '/')
        $linked = Read-CiIssueGit $owner.Root @('rev-parse', "$($Admission.PlanCommit):$asset")
        $current = Read-CiIssueGit $owner.Root @('hash-object', '--', $asset)
        if ($linked -cne $current) { throw 'Issue permalink has different confirmed criteria.' }
    }
    $decisions = Get-Content -LiteralPath (Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Decisions) -Raw
    if ($decisions -cnotmatch ('(?<![A-Za-z0-9-])' + [regex]::Escape($Admission.Agreement.Decision) + '(?![A-Za-z0-9-])')) {
        throw 'Unattended agreement must cite a protected planning decision.'
    }
}

function Open-CiIssueRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][ValidatePattern('^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/issues/[1-9][0-9]*$')][string]$SelectedIssue,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$')][string]$Repository,
        [Parameter(Mandatory)][ValidatePattern('^(?:[0-9a-f]{40}|[0-9a-f]{64})$')][string]$PlanCommit,
        [Parameter(Mandatory)][hashtable]$Agreement,
        [scriptblock]$ReadIssue,
        [object]$Feedback,
        [switch]$Resume
    )
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    if ($SelectedIssue -cnotmatch ('^https://github\.com/' + [regex]::Escape($Repository) + '/issues/[1-9][0-9]*$')) {
        throw 'Selected issue belongs to a different repository.'
    }
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $owner.Root
    if ($Resume) {
        $stream = Open-ConfinedPlanFile -Context $context -Path $path
        try {
            $buffer = [IO.MemoryStream]::new()
            try { $stream.CopyTo($buffer); $records = @(Read-CiJournalTransport -Content $buffer.ToArray()) }
            finally { $buffer.Dispose() }
        } finally { $stream.Dispose() }
        if ($records[0].PSObject.Properties.Name -cnotcontains 'IssueAdmission') {
            throw 'Resume requires the original issue admission.'
        }
        $admission = $records[0].IssueAdmission
        if ($admission.IssueUrl -cne $SelectedIssue -or $admission.Repository -cne $Repository -or
            $admission.PlanCommit -cne $PlanCommit -or
            ($admission.Agreement | ConvertTo-Json -Depth 6 -Compress) -cne
            ([pscustomobject][ordered]@{
                Decision = $Agreement.Decision; Finish = $Agreement.Finish
                Delegated = @($Agreement.Delegated); HumanOnly = @($Agreement.HumanOnly)
            } | ConvertTo-Json -Depth 6 -Compress)) {
            throw 'Resume cannot replace the original issue, plan or unattended agreement.'
        }
    }
    else {
        if (Test-Path -LiteralPath $path) { throw 'Existing issue run requires explicit resume; do not read a later issue edit.' }
        if ($null -eq $ReadIssue) { throw 'An explicitly selected read-only issue provider is required.' }
        $response = @(& $ReadIssue $SelectedIssue)
        if ($response.Count -ne 1 -or $response[0].Url -cne $SelectedIssue -or
            $response[0].Body -isnot [string] -or $response[0].Body.Length -gt 65536) {
            throw 'Issue provider returned a different issue or invalid bounded body.'
        }
        # The body supplies only a pointer. No other ticket text reaches execution.
        $links = @([regex]::Matches($response[0].Body, 'https://github\.com/[^\s<>()\[\]]+/blob/[^\s<>()\[\]]*plan\.md[^\s<>()\[\]]*'))
        if ($links.Count -ne 1 -or $links[0].Value -cnotmatch
            '^https://github\.com/(?<repo>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)/blob/(?<commit>[0-9a-f]{40}|[0-9a-f]{64})/(?<path>docs/implementation-plans/[A-Za-z0-9_./-]+/plan\.md)$') {
            throw 'Issue must contain exactly one immutable Git plan permalink.'
        }
        if ($Matches.repo -cne $Repository -or $Matches.commit -cne $PlanCommit) {
            throw 'Issue permalink repository or commit differs from explicit run admission.'
        }
        $admission = [pscustomobject][ordered]@{
            IssueUrl = $SelectedIssue; Repository = $Repository; PlanCommit = $PlanCommit; PlanPath = $Matches.path
            Agreement = [pscustomobject][ordered]@{
                Decision = $Agreement.Decision; Finish = $Agreement.Finish
                Delegated = @($Agreement.Delegated); HumanOnly = @($Agreement.HumanOnly)
            }
        }
    }
    Assert-CiIssueSource $RevisionSet $admission
    $state = (& (Join-Path $PSScriptRoot 'Get-PlanState.ps1') -Reference $RevisionSet.PlanId -RepoRoot $owner.Root -Json) | ConvertFrom-Json
    if (-not $state.PlanningContext.CanProceed) { throw 'Issue plan is not currently confirmed for ordinary CI admission.' }
    if (-not $state.Admission.CanProceed -and -not ($Resume -and $state.Progress.IsComplete)) {
        throw "Ordinary CI admission refused: $($state.Admission.Reason)"
    }
    $journal = Open-CiCoordinationJournal -RevisionSet $RevisionSet -RunId $RunId -WriterId $WriterId `
        -Identity $Identity -IssueAdmission $admission -Feedback $Feedback -Resume:$Resume
    if ($Resume) { Restore-CiJournalAcceptance $journal | Out-Null }
    [pscustomobject]@{
        Journal = $journal; Admission = $admission; State = $state
        PublicationAuthorized = $false
    }
}

function Add-CiIssueDecision {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Run,
        [Parameter(Mandatory)][string]$EventId,
        [Parameter(Mandatory)][string]$SliceId,
        [Parameter(Mandatory)][string]$Criterion,
        [Parameter(Mandatory)][string]$Choice,
        [Parameter(Mandatory)][string]$Assumption,
        [Parameter(Mandatory)][string]$Rationale,
        [Parameter(Mandatory)][string]$Consequence,
        [Parameter(Mandatory)][ValidateSet('delegated', 'needs-human')][string]$Disposition
    )
    Assert-CiIssueSource $Run.Journal.RevisionSet $Run.Admission
    $owner = @($Run.Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Run.Journal.RevisionSet.Owner)[0]
    $plan = Resolve-Plan -Reference $Run.Journal.RevisionSet.PlanId -RepoRoot $owner.Root
    $kind = switch -Regex ($Criterion) { '^REQ-' { 'Requirements' }; '^RISK-' { 'Risks' }; '^DEC-' { 'Decisions' }; default { throw 'Unknown decision criterion.' } }
    $criteria = Get-Content -LiteralPath (Resolve-PlanAssetPath -PlanDir $plan.Path -Kind $kind) -Raw
    if ($criteria -cnotmatch ('(?<![A-Za-z0-9-])' + [regex]::Escape($Criterion) + '(?![A-Za-z0-9-])')) {
        throw 'Unattended choice names an unknown protected criterion.'
    }
    Add-CiJournalEvent -Journal $Run.Journal -EventId $EventId -Kind decision -SliceId $SliceId `
        -Outcome $(if ($Disposition -ceq 'needs-human') { 'needs-human' } else { 'success' }) `
        -Reason 'Consequential unattended choice; recorded claims are not approvals.' `
        -UnattendedDecision ([pscustomobject][ordered]@{
            Criterion = $Criterion; Choice = $Choice; Assumption = $Assumption; Rationale = $Rationale
            Consequence = $Consequence; Disposition = $Disposition
        })
}

function Get-CiIssueHandback {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Run)
    Assert-CiIssueSource $Run.Journal.RevisionSet $Run.Admission
    $records = @(Read-CiCoordinationJournal $Run.Journal | Select-Object -Skip 1)
    $owner = @($Run.Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Run.Journal.RevisionSet.Owner)[0]
    $accepted = @($Run.Journal.RevisionSet.Accepted | ForEach-Object SliceId)
    [pscustomobject]@{
        RunId = $Run.Journal.Header.RunId; Admission = $Run.Admission
        SourceCommit = Read-CiIssueGit $owner.Root @('rev-parse', 'HEAD')
        Decisions = @($records | Where-Object { $_.PSObject.Properties.Name -contains 'UnattendedDecision' })
        Demonstrated = @($records | Where-Object { $_.Kind -cin @('verification', 'integrate') })
        Blockers = @($records | Where-Object {
            $_.Outcome -ceq 'needs-human' -or
            ($_.Outcome -cin @('failure', 'refused') -and (-not $_.SliceId -or $_.SliceId -cnotin $accepted))
        })
        Evidence = @($records | ForEach-Object References)
        Accepted = @($Run.Journal.RevisionSet.Accepted)
        RemainingSlices = @($Run.Journal.RevisionSet.Slices.Id | Where-Object {
            $_ -cnotin @($Run.Journal.RevisionSet.Accepted | ForEach-Object SliceId)
        })
        PublicationAuthorized = $false; RequiresCurrentEvidenceAndScopeReview = $true
    }
}

Export-ModuleMember -Function Open-CiIssueRun, Add-CiIssueDecision, Get-CiIssueHandback
