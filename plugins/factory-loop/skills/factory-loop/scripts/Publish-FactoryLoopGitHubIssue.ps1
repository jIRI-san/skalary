#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][string]$Repository,
    [Parameter(Mandatory)][string]$OwnerActorId,
    [string]$Hostname = 'github.com',
    [Parameter(Mandatory)][string]$OperationId,
    [Parameter(Mandatory)][ValidateSet('issue', 'comment')][string]$Kind,
    [string]$Title,
    [Parameter(Mandatory)][string]$Body,
    [int]$IssueNumber,
    [switch]$Publish
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FactoryLoop.Runtime.psm1') -Force -DisableNameChecking
Publish-FactoryLoopGitHubIssue @PSBoundParameters | ConvertTo-Json -Depth 8
