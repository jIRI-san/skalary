#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path,

    [string]$MarketplaceName = 'skalary',

    [string]$Owner = 'jIRI-san'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot '_Common.ps1')

# Catalog ordering is part of the published artifact, not the building host's culture.
$script:CatalogComparer = [System.StringComparer]::Ordinal

$repoRootPath = Resolve-RepoRoot -StartPath $RepoRoot
$pluginsRoot = Join-Path $repoRootPath 'plugins'
$marketplacePath = Resolve-GithubConstrainedPath -RepoRoot $repoRootPath -RelativePath 'plugin/marketplace.json'
$manifestPaths = @(Get-PluginManifestPath -PluginsRoot $pluginsRoot)
$schema = Join-Path $PSScriptRoot '../../schemas/plugin/plugin.schema.json'
$pluginNames = @($manifestPaths | ForEach-Object { $_.Directory.Name })

$pluginEntries = @()
foreach ($manifestPath in $manifestPaths) {
    $raw = Get-Content -LiteralPath $manifestPath.FullName -Raw
    if (-not ($raw | Test-Json -SchemaFile $schema -ErrorAction SilentlyContinue)) {
        throw "Invalid source manifest: '$($manifestPath.FullName)'."
    }
    $manifest = $raw | ConvertFrom-Json -Depth 100
    $pluginName = [string]$manifest.name
    if ($pluginName -cne $manifestPath.Directory.Name) {
        throw "Manifest name '$pluginName' must match its plugin directory '$($manifestPath.Directory.Name)'."
    }
    foreach ($companion in $manifest.dependencies) {
        if ($companion -cnotin $pluginNames) { throw "Plugin '$pluginName' declares missing companion '$companion'." }
    }
    foreach ($file in $manifest.files) {
        $source = Resolve-PluginConstrainedPath -PluginRoot $manifestPath.DirectoryName -RelativePath $file.src
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
            throw "Plugin '$pluginName' references missing file '$($file.src)'."
        }
        if (-not (Test-GithubRelativePath -RelativePath $file.dest)) {
            throw "Plugin '$pluginName' has invalid logical resource destination '$($file.dest)'."
        }
    }

    # Copilot CLI reads the plugin's own plugin.json from `source`; that shared
    # manifest carries skalary-specific fields, so mark the entry strict:false to
    # keep native install/validation relaxed (proven acceptable by the 3.1 spike).
    $pluginEntries += [pscustomobject]([ordered]@{
            name = $pluginName
            source = "plugins/$pluginName"
            description = [string]$manifest.description
            version = [string]$manifest.version
            license = [string]$manifest.license
            tags = @(Sort-Ordinal -InputObject @($manifest.tags) -Comparer $script:CatalogComparer)
            strict = $false
        })
}
$pluginEntries = @(Sort-Ordinal -InputObject $pluginEntries -Property 'name' -Comparer $script:CatalogComparer)

$marketplace = [pscustomobject]@{
    name = $MarketplaceName
    owner = [pscustomobject]@{ name = $Owner }
    metadata = [pscustomobject]@{
        description = 'skalary plugins for GitHub Copilot CLI. Add with `copilot plugin marketplace add jIRI-san/skalary`, then `copilot plugin install <name>@skalary`.'
    }
    plugins = $pluginEntries
}

# Drift check: compare the semantic content (formatting/newline agnostic), never write.
if ($WhatIfPreference) {
    if (-not (Test-Path -LiteralPath $marketplacePath -PathType Leaf)) {
        throw "Marketplace drift: '.github/plugin/marketplace.json' is missing. Run scripts/skalary/Build-Marketplace.ps1."
    }
    $existing = Read-JsonFile -Path $marketplacePath
    $existingComparable = ConvertTo-SortedObject -InputObject $existing | ConvertTo-Json -Depth 100 -Compress
    $expectedComparable = ConvertTo-SortedObject -InputObject $marketplace | ConvertTo-Json -Depth 100 -Compress
    if (-not [string]::Equals($existingComparable, $expectedComparable, [System.StringComparison]::Ordinal)) {
        throw 'Marketplace drift: .github/plugin/marketplace.json differs from plugins/ sources. Run scripts/skalary/Build-Marketplace.ps1.'
    }
    Write-Host 'Marketplace up to date (no drift).'
    return
}

$marketplaceDir = Split-Path -Parent $marketplacePath
if (-not (Test-Path -LiteralPath $marketplaceDir -PathType Container)) {
    [void](New-Item -ItemType Directory -Path $marketplaceDir -Force)
}

Write-JsonFileStable -Path $marketplacePath -InputObject $marketplace
Write-Host "Generated marketplace at '$marketplacePath' with $($pluginEntries.Count) plugin(s)."
