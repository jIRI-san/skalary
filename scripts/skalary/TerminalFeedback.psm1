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
            $path = Join-Path $owner.Root $reference.Path
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { $result.Reason = 'Authorized artifact is unavailable locally.'; return $result }
            Resolve-ConfinedPlanPath -Context $Journal.Context -Path $path -PathType Leaf | Out-Null
            $type = @(& git -C $owner.Root ls-tree -r --format='%(objectmode) %(objecttype)' `
                $reference.Commit -- $reference.Path 2>$null)
            if ($LASTEXITCODE -ne 0) { $result.Reason = 'Authorized artifact Git identity is unavailable.'; return $result }
            if ($type.Count -eq 0) { $result.Reason = 'Authorized artifact is absent from the snapshot.'; return $result }
            if ($type.Count -ne 1 -or ($type -join '') -cnotin @('100644 blob', '100755 blob')) {
                throw 'Feedback references must be regular Git blobs, never links.'
            }
            $size = @(& git -C $owner.Root cat-file -s "$($reference.Commit):$($reference.Path)" 2>$null)
            if ($LASTEXITCODE -ne 0 -or [long]($size -join '') -gt 1MB) { $result.Reason = 'Authorized artifact size is unavailable or exceeds the limit.'; return $result }
            $text = @(& git -C $owner.Root cat-file blob "$($reference.Commit):$($reference.Path)" 2>$null)
            if ($LASTEXITCODE -ne 0) { $result.Reason = 'Authorized artifact Git content is unavailable.'; return $result }
            if (@(Find-HighConfidenceSecret ($text -join "`n")).Count) {
                throw 'Feedback artifact contains sensitive material; handoff refused.'
            }
            if ($reference.Path.EndsWith("/assets/coordination-$($header.RunId).jsonl", [StringComparison]::Ordinal)) {
                $snapshot = @(Read-CiJournalTransport -Content ([Text.Encoding]::UTF8.GetBytes(($text -join "`n") + "`n")))
                if ((ConvertTo-Json $snapshot[0] -Depth 40 -Compress) -cne
                    (ConvertTo-Json $header -Depth 40 -Compress) -or
                    -not @($terminalEvents | Where-Object {
                        $terminalEvent = ConvertTo-Json $_ -Depth 20 -Compress
                        @($snapshot | Select-Object -Skip 1 | Where-Object {
                            (ConvertTo-Json $_ -Depth 20 -Compress) -ceq $terminalEvent
                        }).Count
                    }).Count) {
                    throw 'Feedback artifact snapshot does not contain this observed terminal journal.'
                }
            }
        }
    }
    if (-not $pending.Count) {
        Assert-CiFeedbackCriteria $owner.Root $header
        Add-CiJournalEvent $Journal -EventId $eventId -Kind feedback -Outcome waiting `
            -Reason "Advisory request $requestHash pending." -Reference @(
                @{ Kind = 'session'; Value = $grant.Destination }
            ) | Out-Null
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
            $assessmentJson = ConvertTo-Json $assessment -Depth 10 -Compress
            if (@('Conclusion', 'Cause', 'Reason', 'Evidence', 'Proposal', 'Replay' | Where-Object {
                $_ -cnotin $assessment.PSObject.Properties.Name
            }).Count -or $assessment.Conclusion -cnotin @('fix', 'no-change', 'insufficient-evidence') -or
                $assessment.Cause -cnotin @('product', 'operator', 'machinery', 'unknown') -or
                [string]::IsNullOrWhiteSpace($assessment.Reason) -or
                ($assessment.Conclusion -ceq 'fix' -and
                    ($assessment.Cause -cne 'machinery' -or -not $assessment.Evidence.Count -or
                        [string]::IsNullOrWhiteSpace($assessment.Proposal) -or
                        [string]::IsNullOrWhiteSpace($assessment.Replay))) -or
                [Text.Encoding]::UTF8.GetByteCount($assessmentJson) -gt 16384 -or
                @(Find-HighConfidenceSecret $assessmentJson).Count) {
                throw 'Feedback assessment must be bounded evidence-backed advice, no-change or insufficient evidence.'
            }
            foreach ($evidence in $assessment.Evidence) {
                if (-not @($references | Where-Object {
                    $_.Repo -ceq $evidence.Repo -and $_.Commit -ceq $evidence.Commit -and $_.Path -ceq $evidence.Path
                }).Count) { throw 'Feedback assessment cites an unauthorized artifact.' }
            }
            $result.Assessment = $assessment
        }
        if (-not $admitted.Count) {
            Assert-CiFeedbackCriteria $owner.Root $header
            Add-CiJournalEvent $Journal -EventId "$eventId-admitted" -Kind feedback -Outcome success `
                -Reason 'Authorized session admitted the keyed read-only advisory request.' `
                -Reference @(@{ Kind = 'session'; Value = $grant.Destination }) | Out-Null
        }
        $result.Status = $observation.Status
    }
    return $result
}

Export-ModuleMember -Function Invoke-CiTerminalFeedback
