#requires -Version 7.0
param([Parameter(Mandatory)][string]$PayloadJson)
$ErrorActionPreference = 'Stop'
# Check completed application behavior on the payload's exact target, image and instances.
# Return deploymentId, imageId, scenario, expected and actual; never return raw application data.
throw 'Configure consumer-owned Kubernetes functional acceptance before using test delivery.'
