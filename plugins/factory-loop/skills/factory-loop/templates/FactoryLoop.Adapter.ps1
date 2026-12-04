#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('work-item', 'pull-request', 'deployment', 'version', 'acceptance', 'telemetry', 'evidence')]
    [string]$Domain,
    [Parameter(Mandatory)][ValidateSet('read', 'find', 'create', 'update', 'open', 'checks', 'trigger', 'run', 'query', 'publish', 'close', 'reconcile')]
    [string]$Action,
    [Parameter(Mandatory)][string]$OperationId,
    [string]$PayloadJson = '{}'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Live pre-merge dispatch uses only pull-request reconcile/open/checks.
# Reconcile must report authoritative query coverage and zero or one matching PR.
throw "Project adapter '$Domain/$Action' is not configured. Replace this scaffold with a project-owned command that honors operation ID '$OperationId' and emits the documented JSON contract."
