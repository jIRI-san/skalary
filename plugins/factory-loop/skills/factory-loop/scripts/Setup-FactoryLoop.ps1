#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('preview', 'apply')][string]$Action,
    [Parameter(Mandatory)][string]$RepoRoot,
    [string]$ExpectedDigest,
    [ValidateSet('default', 'podman', 'kubernetes')][string]$Runtime = 'default'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'FactoryLoop.psm1') -Force -DisableNameChecking
$result = Invoke-FactoryLoopSetup -Action $Action -RepoRoot $RepoRoot -ExpectedDigest $ExpectedDigest -Runtime $Runtime
$result | ConvertTo-Json -Depth 12
