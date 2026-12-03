#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking

function Assert-CiFeedbackCriteria {
    param([string]$Root, [object]$Header)
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $Root -PlanReference $Header.PlanId
    if ($baseline.BaselineCommit -cne $Header.CriteriaCommit -or $baseline.Marker -cne $Header.Marker) {
        throw 'Feedback criteria authority changed before mutation.'
    }
}

function Invoke-CiFeedbackGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Native feedback snapshot Git failed: $($output -join ' ')" }
    return ($output -join "`n").Trim()
}

function Save-CiFeedbackJournalSnapshot {
    param([object]$Journal, [string]$Key, [string]$Base)
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
    Assert-CiFeedbackCriteria $owner.Root $Journal.Header
    Resolve-ConfinedPlanPath -Context $Journal.Context -Path $Journal.Path -PathType Leaf | Out-Null
    $records = @(Read-CiCoordinationJournal $Journal)
    $content = [IO.File]::ReadAllText($Journal.Path)
    if ([Text.Encoding]::UTF8.GetByteCount($content) -gt 1MB -or @(Find-HighConfidenceSecret $content).Count) {
        throw 'Native feedback snapshot requires bounded, secret-screened journal metadata.'
    }
    $path = [IO.Path]::GetRelativePath($owner.Root, $Journal.Path).Replace('\', '/')
    $ref = "refs/skalary/feedback/$Key"
    $tip = @(& git -C $owner.Root rev-parse --verify --quiet "$ref^{commit}" 2>$null)
    if ($LASTEXITCODE -notin @(0, 1)) { throw 'Native feedback snapshot reference is unavailable.' }
    $existing = $LASTEXITCODE -eq 0
    $parent = if ($existing) { $tip -join '' } else { $Base }
    if ($existing) {
        [void](Invoke-CiFeedbackGit $owner.Root @('merge-base', '--is-ancestor', $Base, $parent))
        $changed = Invoke-CiFeedbackGit $owner.Root @('diff', '--name-only', $Base, $parent)
        if (@($changed.Split("`n") | Where-Object { $_ -and $_ -cne $path }).Count) {
            throw 'Native feedback reference contains changes outside its admitted journal.'
        }
        $saved = Invoke-CiFeedbackGit $owner.Root @('cat-file', 'blob', "$parent`:$path")
        $prior = @(Read-CiJournalTransport -Content ([Text.Encoding]::UTF8.GetBytes($saved + "`n")))
        if ($prior.Count -gt $records.Count) { throw 'Native feedback journal regressed; reconcile its committed metadata.' }
        for ($i = 0; $i -lt $prior.Count; $i++) {
            if ((ConvertTo-Json $prior[$i] -Depth 40 -Compress) -cne
                (ConvertTo-Json $records[$i] -Depth 40 -Compress)) {
                throw 'Native feedback journal changed its committed run or events.'
            }
        }
    }
    $index = [IO.Path]::GetTempFileName()
    Remove-Item -LiteralPath $index
    $previousIndex = $env:GIT_INDEX_FILE
    try {
        # A private index commits only the journal, without moving the product ref or staging unrelated work.
        $env:GIT_INDEX_FILE = $index
        [void](Invoke-CiFeedbackGit $owner.Root @('read-tree', $parent))
        $blob = Invoke-CiFeedbackGit $owner.Root @('hash-object', '-w', '--no-filters', '--', $Journal.Path)
        [void](Invoke-CiFeedbackGit $owner.Root @('update-index', '--add', '--cacheinfo', "100644,$blob,$path"))
        $tree = Invoke-CiFeedbackGit $owner.Root @('write-tree')
        if ($tree -ceq (Invoke-CiFeedbackGit $owner.Root @('rev-parse', "$parent^{tree}"))) { return $parent }
        $commit = Invoke-CiFeedbackGit $owner.Root @('commit-tree', $tree, '-p', $parent, '-m',
            "Record admitted factory journal metadata`n`nCo-authored-by: Copilot App <223556219+Copilot@users.noreply.github.com>")
        $old = if ($existing) { $parent } else { '0' * $commit.Length }
        [void](Invoke-CiFeedbackGit $owner.Root @('update-ref', $ref, $commit, $old))
        return $commit
    }
    finally {
        $env:GIT_INDEX_FILE = $previousIndex
        foreach ($temporary in @($index, "$index.lock")) {
            if (Test-Path -LiteralPath $temporary -PathType Leaf) { Remove-Item -LiteralPath $temporary }
        }
    }
}

function Read-CiFeedbackArtifact {
    param([string]$Root, [object]$Context, [object]$Reference, [int]$MaxBytes = 1MB, [switch]$GitSnapshot)
    if ($GitSnapshot) {
        if ($Reference.Commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            $Reference.Path -cnotmatch '^docs/implementation-plans/(?:[A-Za-z0-9._-]+/)+(?:plan\.md|assets/(?:(?:intent|requirements|risks|decisions|design)\.md|coordination-[A-Za-z0-9][A-Za-z0-9._-]{0,95}\.jsonl))$' -or
            @($Reference.Path.Split('/') | Where-Object { $_ -in @('.', '..') }).Count) {
            throw 'Snapshot feedback references must be exact commits and allowlisted plan artifacts.'
        }
    }
    else {
        $path = Join-Path $Root $Reference.Path
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            return [pscustomobject]@{ Content = $null; Problem = 'Authorized artifact is unavailable locally.' }
        }
        Resolve-ConfinedPlanPath -Context $Context -Path $path -PathType Leaf | Out-Null
    }
    $type = @(& git -C $Root ls-tree -r --format='%(objectmode) %(objecttype)' `
        $Reference.Commit -- $Reference.Path 2>$null)
    if ($LASTEXITCODE -ne 0 -or $type.Count -eq 0) {
        return [pscustomobject]@{ Content = $null; Problem = 'Authorized artifact is absent or unavailable at the snapshot.' }
    }
    if ($type.Count -ne 1 -or ($type -join '') -cnotin @('100644 blob', '100755 blob')) {
        throw 'Feedback references must be regular Git blobs, never links.'
    }
    $size = @(& git -C $Root cat-file -s "$($Reference.Commit):$($Reference.Path)" 2>$null)
    if ($LASTEXITCODE -ne 0 -or [long]($size -join '') -gt $MaxBytes) {
        return [pscustomobject]@{ Content = $null; Problem = 'Authorized artifact size is unavailable or exceeds the limit.' }
    }
    $start = [Diagnostics.ProcessStartInfo]::new('git')
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = [Text.UTF8Encoding]::new($false, $true)
    foreach ($arg in @('-C', $Root, 'cat-file', 'blob', "$($Reference.Commit):$($Reference.Path)")) {
        $start.ArgumentList.Add($arg)
    }
    $process = [Diagnostics.Process]::Start($start)
    try {
        $errorText = $process.StandardError.ReadToEndAsync()
        $text = $process.StandardOutput.ReadToEnd()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            return [pscustomobject]@{ Content = $null; Problem = 'Authorized artifact Git content is unavailable.' }
        }
        [void]$errorText.GetAwaiter().GetResult()
    }
    finally { $process.Dispose() }
    if (@(Find-HighConfidenceSecret $text).Count) {
        throw 'Feedback artifact contains sensitive material; handoff refused.'
    }
    [pscustomobject]@{ Content = $text; Problem = $null }
}

function Get-CiFeedbackArtifactProblem {
    param([object]$Journal, [object]$Reference, [object[]]$TerminalEvent = @())
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
    $artifact = Read-CiFeedbackArtifact -Root $owner.Root -Context $Journal.Context -Reference $Reference
    if ($artifact.Problem) { return $artifact.Problem }
    if ($TerminalEvent.Count -and
        $Reference.Path.EndsWith("/assets/coordination-$($Journal.Header.RunId).jsonl", [StringComparison]::Ordinal)) {
        $snapshot = @(Read-CiJournalTransport -Content ([Text.Encoding]::UTF8.GetBytes($artifact.Content)))
        if ((ConvertTo-Json $snapshot[0] -Depth 40 -Compress) -cne
            (ConvertTo-Json $Journal.Header -Depth 40 -Compress) -or
            -not @($TerminalEvent | Where-Object {
                $event = ConvertTo-Json $_ -Depth 20 -Compress
                @($snapshot | Select-Object -Skip 1 | Where-Object {
                    (ConvertTo-Json $_ -Depth 20 -Compress) -ceq $event
                }).Count
            }).Count) {
            throw 'Feedback artifact snapshot does not contain this observed terminal journal.'
        }
    }
    return $null
}

function Assert-CiFeedbackAssessment {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Assessment, [object[]]$Artifact = @())
    $assessmentJson = ConvertTo-Json $Assessment -Depth 10 -Compress
    if (@('Conclusion', 'Cause', 'Reason', 'Evidence', 'Proposal', 'Replay' | Where-Object {
        $_ -cnotin $Assessment.PSObject.Properties.Name
    }).Count -or $Assessment.Conclusion -cnotin @('fix', 'no-change', 'insufficient-evidence') -or
        $Assessment.Cause -cnotin @('product', 'operator', 'machinery', 'unknown') -or
        [string]::IsNullOrWhiteSpace($Assessment.Reason) -or
        ($Assessment.Conclusion -ceq 'fix' -and
            ($Assessment.Cause -cne 'machinery' -or -not $Assessment.Evidence.Count -or
                [string]::IsNullOrWhiteSpace($Assessment.Proposal) -or
                [string]::IsNullOrWhiteSpace($Assessment.Replay))) -or
        [Text.Encoding]::UTF8.GetByteCount($assessmentJson) -gt 16384 -or
        @(Find-HighConfidenceSecret $assessmentJson).Count) {
        throw 'Feedback assessment must be bounded evidence-backed advice, no-change or insufficient evidence.'
    }
    foreach ($evidence in $Assessment.Evidence) {
        if (-not @($Artifact | Where-Object {
            $_.Repo -ceq $evidence.Repo -and $_.Commit -ceq $evidence.Commit -and $_.Path -ceq $evidence.Path
        }).Count) { throw 'Feedback assessment cites an unauthorized artifact.' }
    }
}

function Invoke-CiTerminalFeedback {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Journal,
        [Parameter(Mandatory)][hashtable]$TerminalRevision,
        [Parameter(Mandatory)][hashtable]$ArtifactRevision,
        [Parameter(Mandatory)][ValidateSet('complete', 'terminal-failure', 'ready-for-human-merge',
            'pause', 'pending-ci')][string]$Terminal,
        [Parameter(Mandatory)][string]$WriterId,
        [ValidateSet('implementation', 'factory')][string]$CallerStage = 'implementation',
        [scriptblock]$CanRead,
        [scriptblock]$Dispatch,
        [scriptblock]$Reconcile,
        [switch]$BeginDispatch,
        [switch]$ReadAccessVerified,
        [object]$Observation
    )
    $records = @(Read-CiCoordinationJournal $Journal)
    $header = $records[0]
    if ($WriterId -cne $header.WriterId) { throw 'Only the admitted terminal owner may hand off feedback.' }
    if ($header.PSObject.Properties.Name -cnotcontains 'Feedback' -or -not $header.Feedback.Enabled) {
        return [pscustomobject]@{ Status = 'opted-out'; DeliveryChanged = $false }
    }
    $grant = $header.Feedback
    if ($Terminal -cin @('pause', 'pending-ci') -or
        ($grant.TerminalOwner -ceq 'factory' -and
            ($CallerStage -ceq 'implementation' -or $Terminal -ceq 'complete'))) {
        return [pscustomobject]@{ Status = 'suppressed'; DeliveryChanged = $false }
    }
    if ($grant.TerminalOwner -ceq 'implementation' -and
        ($CallerStage -ceq 'factory' -or $Terminal -ceq 'ready-for-human-merge')) {
        throw 'Pre-merge terminal belongs to the admitted factory owner.'
    }
    if ($TerminalRevision.Count -ne $header.Repositories.Count -or
        $ArtifactRevision.Count -ne $header.Repositories.Count -or
        @($ArtifactRevision.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        @($TerminalRevision.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count) {
        throw 'Feedback must bind the complete declared terminal revision set.'
    }
    $revisions = foreach ($repo in $header.Repositories) {
        $commit = [string]$TerminalRevision[$repo.Id]
        if ($commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Feedback requires exact terminal commits.' }
        [pscustomobject][ordered]@{ Repo = $repo.Id; Commit = $commit }
    }
    $identity = ConvertTo-Json -InputObject ([ordered]@{ Run = $header.RunId; Revisions = @($revisions) }) -Compress
    $key = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($identity))).ToLowerInvariant()
    $eventId = "feedback-$key"
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $header.Owner)[0]
    $plan = Resolve-Plan -Reference $header.PlanId -RepoRoot $owner.Root
    $relative = [IO.Path]::GetRelativePath($owner.Root, $plan.Path).Replace('\', '/')
    $terminalEvents = @($records | Select-Object -Skip 1 | Where-Object {
        $_.Kind -ceq 'terminal' -and $_.Outcome -ceq $(if ($Terminal -ceq 'terminal-failure') { 'failure' } else { 'success' })
    })
    $terminalEvents = @($terminalEvents | Where-Object {
        $event = $_
        -not @($revisions | Where-Object {
            $revision = $_
            -not @($event.References | Where-Object {
                $_.Kind -ceq 'commit' -and $_.Repo -ceq $revision.Repo -and
                $_.Value -ceq $revision.Commit -and $_.Available
            }).Count
        }).Count
    })
    if ($CallerStage -ceq 'factory') {
        $ArtifactRevision = $ArtifactRevision.Clone()
        $snapshotId = "$eventId-snapshot"
        $snapshot = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $snapshotId)
        if ($snapshot.Count) {
            $refs = @($snapshot[0].References)
            if ($refs.Count -ne 2 -or @($refs | Where-Object {
                $_.Kind -cne 'commit' -or $_.Repo -cne $header.Owner -or -not $_.Available
            }).Count -or $ArtifactRevision[$header.Owner] -cnotin $refs.Value) {
                throw 'Factory feedback snapshot was retargeted or lost its admitted identity.'
            }
            $ArtifactRevision[$header.Owner] = [string]$refs[1].Value
        }
        else {
            if (-not $terminalEvents.Count) { throw 'Feedback requires the observed terminal journal event and exact revision refs.' }
            $base = [string]$ArtifactRevision[$header.Owner]
            if ($base -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
                throw 'Factory feedback requires an exact admitted artifact base commit.'
            }
            $null = & git -C $owner.Root merge-base --is-ancestor $TerminalRevision[$header.Owner] $base 2>$null
            if ($LASTEXITCODE -ne 0) { throw 'Factory snapshot base does not descend from its accepted terminal source.' }
            foreach ($artifact in @($grant.Artifacts | Where-Object {
                $_.Path -cne "assets/coordination-$($header.RunId).jsonl"
            })) {
                $candidate = [pscustomobject]@{ Commit = $base; Path = "$relative/$($artifact.Path)" }
                $problem = Get-CiFeedbackArtifactProblem $Journal $candidate
                if ($problem) { throw $problem }
            }
            $ArtifactRevision[$header.Owner] = Save-CiFeedbackJournalSnapshot $Journal $key $base
            Add-CiJournalEvent $Journal -EventId $snapshotId -Kind feedback -Outcome success `
                -Reason 'Native owner committed the observed terminal journal-only snapshot.' -Reference @(
                    @{ Kind = 'commit'; Repo = $header.Owner; Value = $base },
                    @{ Kind = 'commit'; Repo = $header.Owner; Value = $ArtifactRevision[$header.Owner] }
                ) | Out-Null
        }
        if ($terminalEvents.Count) {
            [void](Save-CiFeedbackJournalSnapshot $Journal $key $ArtifactRevision[$header.Owner])
        }
    }
    $references = foreach ($artifact in $grant.Artifacts) {
        if ($ArtifactRevision[$artifact.Repo] -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            throw 'Feedback requires the exact terminal artifact snapshot, not a later moving head.'
        }
        [pscustomobject][ordered]@{ Repo = $artifact.Repo; Commit = $ArtifactRevision[$artifact.Repo]
            Path = "$relative/$($artifact.Path)" }
    }
    $request = [pscustomobject][ordered]@{
        Schema = 'skalary/terminal-feedback@1'; Key = $key; RunId = $header.RunId
        PlanId = $header.PlanId; Terminal = $Terminal; Destination = $grant.Destination
        ReadOnly = $true; Revisions = @($revisions); Artifacts = @($references)
    }
    $requestHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $request -Depth 10 -Compress)))).ToLowerInvariant()
    $pending = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $eventId)
    if ($pending.Count -and $pending[0].Reason -cne "Advisory request $requestHash pending.") {
        throw 'Terminal feedback key was reused with changed outcome, artifacts or destination.'
    }
    if (-not $terminalEvents.Count) { throw 'Feedback requires the observed terminal journal event and exact revision refs.' }
    $result = [pscustomobject]@{ Status = 'pending'; Key = $key; Request = $request
        DeliveryChanged = $false; Assessment = $null; Attempted = $false; ReadyToSend = $false; Reason = $null }
    $started = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ "$eventId-start")
    $admitted = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ "$eventId-admitted")
    $result.Attempted = $started.Count -gt 0
    if ($admitted.Count) { $result.Status = 'accepted' }
    if (-not $started.Count) {
        foreach ($revision in $revisions) {
            $repo = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $revision.Repo)[0]
            $null = & git -C $repo.Root merge-base --is-ancestor $revision.Commit $ArtifactRevision[$revision.Repo] 2>$null
            if ($LASTEXITCODE -ne 0) { $result.Reason = 'Terminal source is not in the artifact snapshot ancestry.'; return $result }
        }
        # Check immutable Git blobs and physical confinement; never send their contents.
        foreach ($reference in $references) {
            $problem = Get-CiFeedbackArtifactProblem $Journal $reference $terminalEvents
            if ($problem) { $result.Reason = $problem; return $result }
        }
    }
    if (-not $pending.Count) {
        Assert-CiFeedbackCriteria $owner.Root $header
        Add-CiJournalEvent $Journal -EventId $eventId -Kind feedback -Outcome waiting `
            -Reason "Advisory request $requestHash pending." -Reference @(
                @{ Kind = 'session'; Value = $grant.Destination }
            ) | Out-Null
    }
    if ($CallerStage -ceq 'factory') {
        [void](Save-CiFeedbackJournalSnapshot $Journal $key $ArtifactRevision[$header.Owner])
    }
    if ($admitted.Count -and $null -eq $Observation -and $null -eq $Reconcile) {
        $result.Status = 'accepted'; return $result
    }
    if ($started.Count) {
        if ($null -ne $Observation) { $Reconcile = { param($Request) $Observation }.GetNewClosure() }
        if ($null -eq $Reconcile) { return $result }
        $transport = $Reconcile
    }
    else {
        if ($BeginDispatch) {
            if (-not $ReadAccessVerified) { throw 'Native session dispatch requires observed authorized read access.' }
            $CanRead = { $true }
        }
        elseif ($null -eq $CanRead -or $null -eq $Dispatch -or $null -eq $Reconcile) {
            $result.Reason = 'Authorized feedback transport is unavailable.'; return $result
        }
        try { $canReadResult = & $CanRead $request }
        catch {
            Write-Warning 'Authorized feedback artifact access is unavailable; feedback remains pending.'
            return $result
        }
        if ($canReadResult -isnot [bool] -or -not $canReadResult) {
            $result.Reason = 'Authorized feedback read access is unavailable.'; return $result
        }
        Assert-CiFeedbackCriteria $owner.Root $header
        $reservation = Add-CiJournalEvent $Journal -EventId "$eventId-start" -Kind feedback -Outcome started `
            -Reason 'One keyed session handoff attempted; reconcile before any further action.' -IfNew
        $result.Attempted = $true
        if ($null -eq $reservation) { return $result }
        if ($CallerStage -ceq 'factory') {
            [void](Save-CiFeedbackJournalSnapshot $Journal $key $ArtifactRevision[$header.Owner])
        }
        if ($BeginDispatch) { $result.ReadyToSend = $true; return $result }
        $transport = $Dispatch
    }
    try { $observation = & $transport $request }
    catch {
        Write-Warning 'Feedback session delivery is uncertain; retain pending refs and reconcile, never resend.'
        return $result
    }
    if ($null -eq $observation -or
        @('Key', 'Destination', 'Status' | Where-Object { $_ -cnotin $observation.PSObject.Properties.Name }).Count -or
        $observation.Key -cne $key -or
        $observation.Destination -cne $grant.Destination -or
        $observation.Status -cnotin @('accepted', 'assessed', 'unavailable', 'unknown', 'not-dispatched')) {
        Write-Warning 'Feedback session returned no matching keyed observation; feedback remains pending.'
        return $result
    }
    if ($observation.Status -cin @('accepted', 'assessed')) {
        if ($observation.Status -ceq 'assessed') {
            if ($observation.PSObject.Properties.Name -notcontains 'Assessment' -or $null -eq $observation.Assessment) {
                throw 'Feedback assessment is missing.'
            }
            $assessment = $observation.Assessment
            Assert-CiFeedbackAssessment -Assessment $assessment -Artifact $references
            $result.Assessment = $assessment
        }
        if (-not $admitted.Count) {
            Assert-CiFeedbackCriteria $owner.Root $header
            Add-CiJournalEvent $Journal -EventId "$eventId-admitted" -Kind feedback -Outcome success `
                -Reason 'Authorized session admitted the keyed read-only advisory request.' `
                -Reference @(@{ Kind = 'session'; Value = $grant.Destination }) | Out-Null
            if ($CallerStage -ceq 'factory') {
                [void](Save-CiFeedbackJournalSnapshot $Journal $key $ArtifactRevision[$header.Owner])
            }
        }
        $result.Status = $observation.Status
    }
    return $result
}

Export-ModuleMember -Function Invoke-CiTerminalFeedback, Read-CiFeedbackArtifact, Assert-CiFeedbackAssessment
