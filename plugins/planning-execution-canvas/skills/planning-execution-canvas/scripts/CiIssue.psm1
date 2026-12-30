#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking

function ConvertTo-CiIssueAgreement {
    param([hashtable]$Agreement)
    $fields = @('Decision', 'Finish', 'Delegated', 'HumanOnly')
    if (@($Agreement.Keys | Where-Object { $_ -cnotin $fields }).Count -or
        @($fields | Where-Object { -not $Agreement.ContainsKey($_) }).Count) {
        throw 'Unattended agreement must declare exactly Decision, Finish, Delegated and HumanOnly.'
    }
    [pscustomobject][ordered]@{
        Decision = $Agreement.Decision; Finish = $Agreement.Finish
        Delegated = @($Agreement.Delegated); HumanOnly = @($Agreement.HumanOnly)
    }
}

function Read-CiIssueGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Issue Git identity check failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

function Get-CiBoardsBinding {
    param([string]$Value)
    'boards:' + [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($Value))).ToLowerInvariant()
}

function Get-CiBoardsOrigin {
    param([string]$Origin)
    $part = '[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*'
    if ($Origin -match "^https://(?:[A-Za-z0-9._-]+@)?dev\.azure\.com/([A-Za-z0-9-]+)/($part)/_git/($part)/?$" -or
        $Origin -match "^https://([A-Za-z0-9-]+)\.visualstudio\.com/($part)/_git/($part)/?$" -or
        $Origin -match "^(?:git@ssh\.dev\.azure\.com:v3/|ssh://git@ssh\.dev\.azure\.com/v3/)([A-Za-z0-9-]+)/($part)/($part)$") {
        return Get-CiBoardsBinding "$($Matches[1])/$($Matches[2])/$($Matches[3])".ToLowerInvariant()
    }
    throw 'Selected Azure Boards work item requires an Azure Repos origin.'
}

function Get-CiIssuePlanPath {
    param([string]$Body, [string]$Repository, [string]$PlanCommit)
    $text = [Net.WebUtility]::HtmlDecode($Body)
    # Count Git file pointers before validating their revisions, not wiki or search results.
    $links = @([regex]::Matches($text, 'https://(?:github\.com|dev\.azure\.com)/[^\s<>"''()\[\]]+', 'IgnoreCase') |
        Where-Object {
            $_.Value -match '^https://github\.com/[^/?#]+/[^/?#]+/blob/[^?#]+/plan\.md(?:[?#]|$)' -or
            $_.Value -match '^https://dev\.azure\.com/[^/?#]+/[^/?#]+/_git/[^/?#]+\?(?:[^&#]*&)*path=[^&#]*(?:/|%2F)plan\.md(?:[&#]|$)'
        })
    if ($links.Count -ne 1) { throw 'Issue must contain exactly one immutable Git plan permalink.' }
    $link = $links[0].Value
    $path = 'docs/implementation-plans/[A-Za-z0-9_./-]+/plan\.md'
    if ($Repository.Split('/').Count -eq 3) {
        $org, $project, $repo = $Repository.Split('/')
        $base = [regex]::Escape("https://dev.azure.com/$org/$project/_git/$repo")
        $link = $link -replace '%2[fF]', '/'
        $pattern = "^$base\?(?:path=/(?<path>$path)&version=GC(?<commit>[a-f0-9]{40})|version=GC(?<commit>[a-f0-9]{40})&path=/(?<path>$path))(?:&_a=contents)?$"
        if ($link -cnotmatch $pattern) { throw 'Issue must contain exactly one immutable Git plan permalink.' }
    }
    elseif ($link -cnotmatch "^https://github\.com/(?<repo>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)/blob/(?<commit>[0-9a-f]{40}|[0-9a-f]{64})/(?<path>$path)$" -or
        $Matches.repo -cne $Repository) {
        throw 'Issue must contain exactly one immutable Git plan permalink.'
    }
    if ($Matches.commit -cne $PlanCommit -or $Matches.path.Split('/') -contains '..') {
        throw 'Issue permalink repository or commit differs from explicit run admission.'
    }
    $Matches.path
}

function Assert-CiIssueSource {
    param($RevisionSet, $Admission, [switch]$Handback)
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId
    if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
        throw 'Issue criteria authority changed.'
    }
    $origin = Read-CiIssueGit $owner.Root @('remote', 'get-url', 'origin')
    if ($Admission.Repository.StartsWith('boards:')) {
        if ((Get-CiBoardsOrigin $origin) -cne $Admission.Repository) {
            throw 'Selected issue repository is not this checkout origin.'
        }
    }
    elseif ($origin -inotmatch ('^(?:https://github\.com/|git@github\.com:)' +
            [regex]::Escape($Admission.Repository) + '(?:\.git)?$')) {
        throw 'Selected issue repository is not this checkout origin.'
    }
    Read-CiIssueGit $owner.Root @('merge-base', '--is-ancestor', $baseline.BaselineCommit, $Admission.PlanCommit) | Out-Null
    Read-CiIssueGit $owner.Root @('merge-base', '--is-ancestor', $Admission.PlanCommit, 'HEAD') | Out-Null
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    if ($plan.IsArchived -and -not $Handback) { throw 'An archived issue plan cannot start another run.' }
    $relative = [IO.Path]::GetRelativePath($owner.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
    if (-not $plan.IsArchived -and $Admission.PlanPath -cne $relative) { throw 'Issue permalink names a different plan path.' }
    $content = Read-CiIssueGit $owner.Root @('show', "$($Admission.PlanCommit):$($Admission.PlanPath)")
    $markers = Get-PlanHeaderMarkers -Content $content
    if ($markers.PlanningConfirmed -cne $baseline.Marker -or $markers.PlanId -cne $baseline.PlanId) {
        throw 'Issue permalink is stale or does not name this confirmed plan.'
    }
    foreach ($kind in @('Intent', 'Requirements', 'Risks', 'Decisions')) {
        $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind $kind
        $asset = [IO.Path]::GetRelativePath($owner.Root, $path).Replace('\', '/')
        $insidePlan = [IO.Path]::GetRelativePath($plan.Path, $path).Replace('\', '/')
        $originalAsset = $Admission.PlanPath.Substring(0, $Admission.PlanPath.LastIndexOf('/')) + "/$insidePlan"
        $linked = Read-CiIssueGit $owner.Root @('rev-parse', "$($Admission.PlanCommit):$originalAsset")
        $current = Read-CiIssueGit $owner.Root @('hash-object', '--', $asset)
        if ($linked -cne $current) { throw 'Issue permalink has different confirmed criteria.' }
    }
    $decisions = Get-Content -LiteralPath (Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Decisions) -Raw
    if ($decisions -cnotmatch ('(?<![A-Za-z0-9-])' + [regex]::Escape($Admission.Agreement.Decision) + '(?![A-Za-z0-9-])')) {
        throw 'Unattended agreement must cite a protected planning decision.'
    }
    $blocks = @([regex]::Matches($decisions, '(?ms)^```unattended-agreement[ \t]*\r?\n(?<json>.*?)^```[ \t]*\r?$'))
    if ($blocks.Count -ne 1) { throw 'Issue plans require one protected unattended-agreement JSON block in decisions.md.' }
    $confirmed = ConvertTo-CiIssueAgreement ($blocks[0].Groups['json'].Value | ConvertFrom-Json -AsHashtable)
    if (($confirmed | ConvertTo-Json -Depth 6 -Compress) -cne
        ($Admission.Agreement | ConvertTo-Json -Depth 6 -Compress)) {
        throw 'Unattended finish or boundaries differ from the protected planning agreement.'
    }
}

function Open-CiIssueRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][string]$SelectedIssue,
        [Parameter(Mandatory)][string]$Repository,
        [Parameter(Mandatory)][ValidatePattern('^(?:[0-9a-f]{40}|[0-9a-f]{64})$')][string]$PlanCommit,
        [Parameter(Mandatory)][hashtable]$Agreement,
        [scriptblock]$ReadIssue,
        [object]$Feedback,
        [switch]$Resume
    )
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $issueBinding = $SelectedIssue
    $repoBinding = $Repository
    if ($Repository -cmatch '\A[A-Za-z0-9-]+(?:/[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*){2}\z') {
        if ($SelectedIssue -cnotmatch '\Ahttps://dev\.azure\.com/[A-Za-z0-9-]+/[A-Za-z0-9_-](?:[A-Za-z0-9_.-]|%20)*/_workitems/edit/[1-9][0-9]*\z') {
            throw 'Select one canonical Azure Boards work item URL.'
        }
        $repoBinding = Get-CiBoardsBinding $Repository.ToLowerInvariant()
        $issueBinding = Get-CiBoardsBinding $SelectedIssue
        if ((Get-CiBoardsOrigin (Read-CiIssueGit $owner.Root @('remote','get-url','origin'))) -cne $repoBinding) {
            throw 'Selected issue repository is not this checkout origin.'
        }
    }
    elseif ($Repository -cnotmatch '\A[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+\z' -or
        $SelectedIssue -cnotmatch ('\Ahttps://github\.com/' + [regex]::Escape($Repository) + '/issues/[1-9][0-9]*\z')) {
        throw 'Selected issue belongs to a different repository.'
    }
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    if ($plan.IsArchived) { throw 'An archived issue plan cannot start another run, including implementation resume.' }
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
        if ($admission.IssueUrl -cne $issueBinding -or $admission.Repository -cne $repoBinding -or
            $admission.PlanCommit -cne $PlanCommit -or
            ($admission.Agreement | ConvertTo-Json -Depth 6 -Compress) -cne
            ((ConvertTo-CiIssueAgreement $Agreement) | ConvertTo-Json -Depth 6 -Compress)) {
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
        $admission = [pscustomobject][ordered]@{
            IssueUrl = $issueBinding; Repository = $repoBinding; PlanCommit = $PlanCommit
            PlanPath = Get-CiIssuePlanPath $response[0].Body $Repository $PlanCommit
            Agreement = ConvertTo-CiIssueAgreement $Agreement
        }
    }
    Assert-CiIssueSource $RevisionSet $admission
    if (-not $Resume -and ($owner.Base -cne $PlanCommit -or
        (Read-CiIssueGit $owner.Root @('rev-parse', 'HEAD')) -cne $PlanCommit -or
        (Read-CiIssueGit $owner.Root @('status', '--porcelain', '--untracked-files=all')))) {
        throw 'Fresh issue admission requires the clean exact plan permalink commit as its authorized start.'
    }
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
    [CmdletBinding(DefaultParameterSetName = 'Run')]
    param(
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Run')]$Run,
        [Parameter(Mandatory, ParameterSetName = 'Recorded')][string]$OwnerRoot,
        [Parameter(Mandatory, ParameterSetName = 'Recorded')][string]$PlanReference,
        [Parameter(Mandatory, ParameterSetName = 'Recorded')]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [hashtable]$RepositoryRoot
    )
    if ($PSCmdlet.ParameterSetName -ceq 'Run') {
        $owner = @($Run.Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Run.Journal.Header.Owner)[0]
        $OwnerRoot = $owner.Root; $PlanReference = $Run.Journal.Header.PlanId; $RunId = $Run.Journal.Header.RunId
        $RepositoryRoot = @{}
        foreach ($repo in $Run.Journal.RevisionSet.Repositories) { $RepositoryRoot[$repo.Id] = $repo.Root }
    }
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $OwnerRoot
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $OwnerRoot
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $stream = Open-ConfinedPlanFile -Context $context -Path $path
    try {
        if ($stream.Length -gt 8MB) { throw 'Journal transport must be bounded metadata.' }
        $buffer = [IO.MemoryStream]::new()
        try { $stream.CopyTo($buffer); $all = @(Read-CiJournalTransport -Content $buffer.ToArray()) }
        finally { $buffer.Dispose() }
    } finally { $stream.Dispose() }
    $header = $all[0]
    if ($header.PlanId -cne $plan.Id -or $header.RunId -cne $RunId -or
        $header.PSObject.Properties.Name -cnotcontains 'IssueAdmission' -or
        ($PSCmdlet.ParameterSetName -ceq 'Run' -and
            ($header | ConvertTo-Json -Depth 40 -Compress) -cne ($Run.Journal.Header | ConvertTo-Json -Depth 40 -Compress))) {
        throw 'Read-only issue handback identity differs from the recorded run.'
    }
    if ($null -eq $RepositoryRoot -and $header.Repositories.Count -eq 1) {
        $RepositoryRoot = @{ $header.Owner = $OwnerRoot }
    }
    if ($null -eq $RepositoryRoot -or $RepositoryRoot.Count -ne $header.Repositories.Count -or
        @($RepositoryRoot.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        (Resolve-Path -LiteralPath $RepositoryRoot[$header.Owner]).Path -ne (Resolve-Path -LiteralPath $OwnerRoot).Path) {
        throw 'Read-only handback requires the exact recorded repository roots and owner.'
    }
    $repositories = @($header.Repositories | ForEach-Object {
        @{ Id = $_.Id; Root = $RepositoryRoot[$_.Id]; Branch = $_.Branch; Base = $_.Base }
    })
    $slices = @($header.Slices | ForEach-Object {
        @{ Id = $_.Id; StepId = $_.StepId; Repo = $_.Repo; Dependencies = @($_.Dependencies)
            WritePath = @($_.WritePath); InterfaceOwner = $_.InterfaceOwner; Verification = @($_.Verification) }
    })
    $live = $PSCmdlet.ParameterSetName -ceq 'Run' -and -not $plan.IsArchived
    $set = if ($live) { $Run.Journal.RevisionSet } else {
        New-CiRevisionSet -Owner $header.Owner -PlanReference $header.PlanId -Repository $repositories `
            -Slice $slices -Verification $header.Verification -Resume
    }
    if ($set.CriteriaCommit -cne $header.CriteriaCommit -or $set.Marker -cne $header.Marker) {
        throw 'Recorded issue handback criteria changed.'
    }
    Assert-CiIssueSource $set $header.IssueAdmission -Handback
    $journal = [pscustomobject]@{ Path = $path; Context = $context; Header = $header; RevisionSet = $set }
    if (-not $live) { Restore-CiJournalAcceptance $journal -ReadOnly | Out-Null }
    $records = @($all | Select-Object -Skip 1)
    $accepted = @($set.Accepted | ForEach-Object SliceId)
    [pscustomobject]@{
        RunId = $header.RunId; Admission = $header.IssueAdmission
        SourceCommit = Read-CiIssueGit $OwnerRoot @('rev-parse', 'HEAD')
        Decisions = @($records | Where-Object { $_.PSObject.Properties.Name -contains 'UnattendedDecision' })
        RequirementDispositions = @(Get-CiRequirementDisposition -Journal $journal)
        Demonstrated = @($records | Where-Object { $_.Kind -cin @('verification', 'integrate') })
        Blockers = @($records | Where-Object {
            $_.Outcome -ceq 'needs-human' -or
            ($_.Outcome -cin @('failure', 'refused') -and (-not $_.SliceId -or $_.SliceId -cnotin $accepted))
        })
        Evidence = @($records | ForEach-Object References)
        Accepted = @($set.Accepted)
        RemainingSlices = @($set.Slices.Id | Where-Object { $_ -cnotin $accepted })
        PublicationAuthorized = $false; RequiresCurrentEvidenceAndScopeReview = $true
    }
}

Export-ModuleMember -Function Open-CiIssueRun, Add-CiIssueDecision, Get-CiIssueHandback
