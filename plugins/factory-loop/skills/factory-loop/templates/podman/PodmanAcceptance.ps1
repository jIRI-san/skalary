#requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$PayloadJson)

$ErrorActionPreference = 'Stop'
$payload = ConvertFrom-Json $PayloadJson -AsHashtable
if ($payload.environment -cne 'test' -or $payload.runtime -cne 'podman') {
    throw 'Acceptance requires the bound Podman test deployment.'
}
throw 'Author consumer acceptance against payload.target, deploymentId and imageId; return one JSON object with deploymentId, imageId, scenario, expected and actual completed functional result. HTTP success alone is not acceptance.'
