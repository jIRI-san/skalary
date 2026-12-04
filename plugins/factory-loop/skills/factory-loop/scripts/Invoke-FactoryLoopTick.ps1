#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [hashtable]$Feedback
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
Invoke-FactoryLoopTick -RepoRoot $RepoRoot -Feedback $Feedback | ConvertTo-Json -Depth 20 -Compress
