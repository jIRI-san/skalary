#requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$RepoRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\..\..\plugins\factory-loop\skills\factory-loop\scripts\FactoryLoop.Runtime.psm1') -DisableNameChecking
. (Join-Path $PSScriptRoot 'ReviewLayersFeedbackFixture.ps1')
$saved = Get-Content (Join-Path $RepoRoot '.factory-loop\feedback-replay.json') -Raw | ConvertFrom-Json
$feedback = New-ReviewLayersFeedbackFixture -Set $saved.Set -Source $saved.Source -Resume -OptOut:$saved.OptOut
$result = Invoke-FactoryLoopTick -RepoRoot $RepoRoot -Feedback $feedback
$delivery = Get-Content (Join-Path $RepoRoot '.factory-loop\feedback-delivery.json') -Raw | ConvertFrom-Json
[pscustomobject]@{
    Outcome = $result.outcome; Feedback = $result.feedback.Status; Sends = $delivery.Sends; Key = $result.feedback.Key
} | ConvertTo-Json -Compress
