#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$PullRequest,
    [string]$RepoRoot = (Get-Location).Path,
    [Parameter(Mandatory)][string]$WorktreePath,
    [switch]$NoEditor
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'ReviewPr.psm1')
$metadata = Get-ReviewPrGitHubMetadata -PullRequest $PullRequest
$review = Initialize-ReviewPrWorktree -RepoRoot $RepoRoot -Metadata $metadata -WorktreePath $WorktreePath
Open-ReviewPrWindow -Review $review -NoEditor:$NoEditor
