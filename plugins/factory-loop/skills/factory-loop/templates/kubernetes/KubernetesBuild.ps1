#requires -Version 7.0
param([Parameter(Mandatory)][string]$PayloadJson)
$ErrorActionPreference = 'Stop'
# Build only payload.artifactPath with the consumer's qualified builder/registry.
# Return artifactDigest, mergeCommit, imageRepository and the actual registry sha256 imageId.
# A configured tag, copied label or preselected digest is not a source-to-image build proof.
throw 'Configure the consumer-owned Kubernetes image builder for the exact merge snapshot; no builder or registry is inferred.'
