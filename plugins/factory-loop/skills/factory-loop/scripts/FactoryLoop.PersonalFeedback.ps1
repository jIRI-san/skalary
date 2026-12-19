#requires -Version 7.0

function Invoke-FactoryLoopPersonalFeedback {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Scope,
        [Parameter(Mandatory)][System.Collections.IDictionary]$PinnedPullRequest,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Feedback,
        [Parameter(Mandatory)][AllowEmptyString()][string]$FeedbackText,
        [System.Collections.IDictionary]$Acknowledgment
    )

    if (-not (Test-FactoryLoopPersonalIds $Scope @('providerId', 'repositoryId', 'ownerActorId')) -or
        -not (Test-FactoryLoopPersonalIds $PinnedPullRequest @('pullRequestId', 'headSha')) -or
        $PinnedPullRequest['headSha'] -cnotmatch '\A(?:[a-f0-9]{40}|[a-f0-9]{64})\z') {
        throw 'Personal factory feedback requires configured provider, repository, owner and a pinned PR ID and head.'
    }
    $root = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($RepoRoot))
    $statePath = Resolve-FactoryLoopConsumerPath -RepoRoot $root -RelativePath '.factory-loop/personal-feedback.json'
    $factIds = @('providerId', 'repositoryId', 'objectType', 'objectId', 'actorId',
        'revision', 'creationRevision', 'currentRevision')
    $linkIds = @('pullRequestId', 'headSha', 'threadId')
    if (-not (Test-FactoryLoopPersonalIds $Feedback $factIds) -or $Feedback['objectType'] -cne 'review-feedback') {
        return New-FactoryLoopPersonalResult block blocked 'invalid-feedback-facts'
    }
    $relationship = $Feedback['relationship']
    if ($Feedback['providerId'] -cne $Scope['providerId'] -or $Feedback['repositoryId'] -cne $Scope['repositoryId'] -or
        -not (Test-FactoryLoopPersonalIds $relationship $linkIds) -or
        $relationship['pullRequestId'] -cne $PinnedPullRequest['pullRequestId'] -or
        $relationship['headSha'] -cne $PinnedPullRequest['headSha']) {
        return New-FactoryLoopPersonalResult block blocked 'feedback-outside-pinned-pr'
    }
    if ((Get-FactoryLoopPersonalOrigin $Feedback) -cne 'non-automation') {
        return New-FactoryLoopPersonalResult block blocked 'feedback-provenance-ineligible'
    }
    if ($Feedback['revision'] -cne $Feedback['currentRevision']) {
        return New-FactoryLoopPersonalResult block blocked 'feedback-stale'
    }

    $ackId = $null
    $reason = 'owner-feedback'
    if ($Feedback['actorId'] -cne $Scope['ownerActorId']) {
        if (-not $PSBoundParameters.ContainsKey('Acknowledgment')) {
            return New-FactoryLoopPersonalResult wait waiting 'owner-acknowledgment-required'
        }
        if (-not (Test-FactoryLoopPersonalIds $Acknowledgment $factIds) -or
            $Acknowledgment['objectType'] -cne 'review-acknowledgment' -or
            $Acknowledgment['providerId'] -cne $Scope['providerId'] -or
            $Acknowledgment['repositoryId'] -cne $Scope['repositoryId'] -or
            $Acknowledgment['actorId'] -cne $Scope['ownerActorId'] -or
            (Get-FactoryLoopPersonalOrigin $Acknowledgment) -cne 'non-automation') {
            return New-FactoryLoopPersonalResult block blocked 'acknowledgment-ineligible'
        }
        $ackLink = $Acknowledgment['relationship']
        if (-not (Test-FactoryLoopPersonalIds $ackLink ($linkIds + @('feedbackId', 'feedbackRevision'))) -or
            $ackLink['pullRequestId'] -cne $relationship['pullRequestId'] -or
            $ackLink['headSha'] -cne $relationship['headSha'] -or
            $ackLink['threadId'] -cne $relationship['threadId'] -or
            $ackLink['feedbackId'] -cne $Feedback['objectId'] -or
            $ackLink['feedbackRevision'] -cne $Feedback['revision'] -or
            $Acknowledgment['revision'] -cne $Acknowledgment['creationRevision'] -or
            $Acknowledgment['revision'] -cne $Acknowledgment['currentRevision']) {
            return New-FactoryLoopPersonalResult block blocked 'acknowledgment-stale-or-unbound'
        }
        $ackId = 'acknowledgment:' + (Get-FactoryLoopPersonalKey @($Acknowledgment['objectId']))
        $reason = 'owner-acknowledgment'
    }
    else {
        if ($Feedback['revision'] -cne $Feedback['creationRevision']) {
            return New-FactoryLoopPersonalResult block blocked 'owner-feedback-edited'
        }
        if ($PSBoundParameters.ContainsKey('Acknowledgment')) {
            return New-FactoryLoopPersonalResult block blocked 'acknowledgment-requires-third-party-feedback'
        }
    }

    $operationId = 'personal-feedback:' + (Get-FactoryLoopPersonalKey @(
        $Scope['providerId'], $Scope['repositoryId'], $Feedback['objectId'], $Feedback['revision']))
    switch -CaseSensitive (Save-FactoryLoopPersonalDecision $root $Scope $statePath 'Personal factory feedback' `
            $operationId $ackId) {
        'recorded' {
            return [pscustomobject]@{
                status = 'allow'
                outcome = 'review-feedback'
                reason = $reason
                operationId = $operationId
                feedback = [pscustomobject]@{
                    providerId = $Scope['providerId']
                    repositoryId = $Scope['repositoryId']
                    pullRequestId = $relationship['pullRequestId']
                    headSha = $relationship['headSha']
                    threadId = $relationship['threadId']
                    objectId = $Feedback['objectId']
                    revision = $Feedback['revision']
                    body = $FeedbackText
                }
            }
        }
        'duplicate-decision' { return New-FactoryLoopPersonalResult block blocked 'feedback-already-admitted' $operationId }
        'duplicate-authority' { return New-FactoryLoopPersonalResult block blocked 'acknowledgment-already-used' }
        default { throw 'Unexpected personal factory feedback state result.' }
    }
}

function Format-FactoryLoopPersonalReplyBody {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Body)

    $content = $Body -creplace '\A(?:GHC: )+', ''
    if ([string]::IsNullOrWhiteSpace($content)) {
        throw 'A reply body must contain text after the GHC prefix.'
    }
    return "GHC: $content"
}
