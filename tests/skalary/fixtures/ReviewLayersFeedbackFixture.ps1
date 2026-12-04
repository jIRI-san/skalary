#requires -Version 7.0
Import-Module (Join-Path $PSScriptRoot '..\..\..\plugins\factory-loop\skills\ci\scripts\CoordinationJournal.psm1') -DisableNameChecking

function New-ReviewLayersFeedbackFixture {
    param([object]$Set, [string]$Source, [switch]$Resume, [switch]$OptOut)
    $root = $Set.Repositories[0].Root
    $identity = [pscustomobject][ordered]@{
        Runtime = 'app'; HostVersion = 'fixture'; CliVersion = '1.0.99'; CliSha256 = '1' * 64
        NativeRevision = 'a' * 40; NativeCompanions = @('factory-loop')
        NativePayloadSha256 = '2' * 64; DockerImageId = ''
    }
    $grant = [pscustomobject]@{
        Enabled = -not $OptOut; ReadOnly = $true; Owner = 'host-owner'; TerminalOwner = 'factory'
        Destination = 'local-fixture'; Artifacts = @(
            [pscustomobject]@{ Repo = 'local'; Path = 'plan.md' },
            [pscustomobject]@{ Repo = 'local'; Path = 'assets/coordination-layer-feedback.jsonl' })
    }
    $journal = Open-CiCoordinationJournal $Set -RunId layer-feedback -WriterId host-owner `
        -Identity $identity -Feedback $grant -Resume:$Resume
    $deliveryPath = Join-Path $root '.factory-loop\feedback-delivery.json'
    $dispatch = {
        param($Request)
        $previous = if (Test-Path $deliveryPath) {
            Get-Content $deliveryPath -Raw | ConvertFrom-Json
        } else { [pscustomobject]@{ Sends = 0 } }
        [pscustomobject]@{ Sends = $previous.Sends + 1; Key = $Request.Key } |
            ConvertTo-Json -Compress | Set-Content $deliveryPath
        [pscustomobject]@{ Key = $Request.Key; Destination = $Request.Destination; Status = 'accepted' }
    }.GetNewClosure()
    $reconcile = {
        param($Request)
        $saved = Get-Content $deliveryPath -Raw | ConvertFrom-Json
        [pscustomobject]@{ Key = $saved.Key; Destination = $Request.Destination; Status = 'accepted' }
    }.GetNewClosure()
    @{
        Journal = $journal; WriterId = 'host-owner'
        TerminalRevision = @{ local = $Source }; ArtifactRevision = @{ local = $Source }
        CanRead = { $true }; Dispatch = $dispatch; Reconcile = $reconcile
    }
}
