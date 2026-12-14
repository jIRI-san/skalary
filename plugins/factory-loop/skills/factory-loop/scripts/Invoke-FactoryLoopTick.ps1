#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [hashtable]$Feedback,
    [switch]$ContinueTestDelivery
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
Invoke-FactoryLoopTick -RepoRoot $RepoRoot -Feedback $Feedback -ContinueTestDelivery:$ContinueTestDelivery |
    ConvertTo-Json -Depth 20 -Compress
