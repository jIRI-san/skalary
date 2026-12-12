#requires -Version 7.0
<#
.SYNOPSIS
    Projects one local native revision into a fresh, synthetic no-remote benchmark repository.
.DESCRIPTION
    Copies manifest source paths unchanged below .github; logical destinations are not remaps.
    -Verify checks an existing fixture/worktree against the same explicit publisher and revision.
    Neither mode installs plugins, executes projected helpers, registers a project or admits a run.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Publisher,
    [Parameter(Mandatory)][string]$Revision,
    [Parameter(Mandatory)][string[]]$Companions,
    [Parameter(Mandatory)][string]$Destination,
    [switch]$Verify
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = [Text.UTF8Encoding]::new($false)
$required = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
$attributesText = ".github/** -text`nbenchmark-projection.json -text`n.gitattributes -text`n"

function Invoke-FixtureGit {
    param([string]$Root, [string[]]$Arguments)
    $output = @(& git -C $Root @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Fixture Git failed: $($output -join "`n")" }
    return $output
}

function Assert-RegularPath {
    param([string]$Path)
    $cursor = $Path
    while ($cursor) {
        try { $attributes = [IO.File]::GetAttributes($cursor) }
        catch [IO.FileNotFoundException] { $attributes = 0 }
        catch [IO.DirectoryNotFoundException] { $attributes = 0 }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Linked fixture/source path: $cursor"
        }
        $cursor = [IO.Path]::GetDirectoryName($cursor)
    }
}

function Assert-RelativeResource {
    param([string]$Path)
    if (-not $Path -or $Path -cmatch '[^a-zA-Z0-9._/-]' -or
        $Path -match '(^|/)(\.{0,2}|\.git|[^/]*[. ]|(?:CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])(?:\.[^/]*)?)(/|$)' -or
        [IO.Path]::IsPathRooted($Path)) {
        throw "Unsafe native resource path: $Path"
    }
}

function Assert-Projection {
    param([string]$Root, [object[]]$Files)
    $github = Join-Path $Root '.github'
    Assert-RegularPath $github
    $actual = @(Get-ChildItem -LiteralPath $github -Recurse -Force)
    foreach ($item in $actual) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Linked fixture/source path: $($item.FullName)"
        }
    }
    $expected = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($file in $Files) {
        [void]$expected.Add($file.Destination)
        $path = Join-Path $Root $file.Destination
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $file.Sha256) {
            throw "Missing or drifted projected resource: $($file.Destination)"
        }
    }
    foreach ($item in $actual) {
        $relative = [IO.Path]::GetRelativePath($Root, $item.FullName).Replace('\', '/')
        if ($item.PSIsContainer) {
            if (-not @($Files | Where-Object { $_.Destination.StartsWith("$relative/", [StringComparison]::Ordinal) }).Count) {
                throw "Undeclared projected directory: $relative"
            }
        }
        elseif (-not $expected.Contains($relative)) { throw "Undeclared projected resource: $relative" }
    }
}

if (($Companions -join ',') -cne ($required -join ',')) {
    throw "Benchmark companions must be explicitly ordered: $($required -join ',')."
}
if ($Revision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
    throw 'Benchmark revision must be a full lowercase Git commit id.'
}
$publisherRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Publisher)
$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
Assert-RegularPath $publisherRoot
Assert-RegularPath $target
$publisherTop = [string](Invoke-FixtureGit $publisherRoot @('rev-parse', '--show-toplevel'))
if ([IO.Path]::GetFullPath($publisherTop) -ine $publisherRoot) { throw 'Publisher must be a repository root.' }
if ((Invoke-FixtureGit $publisherRoot @('rev-parse', '--verify', "$Revision`^{commit}")) -cne $Revision) {
    throw 'Publisher does not contain the exact benchmark revision.'
}
$parent = Split-Path -Path $target -Parent
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw 'Fixture parent must already exist.' }
if ($Verify) {
    Assert-RegularPath (Join-Path $target '.git')
    $top = [string](Invoke-FixtureGit $target @('rev-parse', '--show-toplevel'))
    if ([IO.Path]::GetFullPath($top) -ine $target -or @(Invoke-FixtureGit $target @('remote')).Count) {
        throw 'Verification requires a dedicated no-remote fixture repository/worktree.'
    }
}
else {
    if (Test-Path -LiteralPath $target) { throw 'Fixture destination already exists; overwrite is forbidden.' }
    $cursor = $parent
    while ($cursor) {
        if (Test-Path -LiteralPath (Join-Path $cursor '.git')) {
            throw 'Fixture destination must be outside existing repositories.'
        }
        $cursor = Split-Path -Path $cursor -Parent
    }
}

# Validate the Git tree before the native archive owner can materialize it.
$sourcePaths = @('.github/plugin/marketplace.json') + @($required | ForEach-Object { "plugins/$_" })
$tree = @{}
foreach ($line in Invoke-FixtureGit $publisherRoot (@('ls-tree', '-r', $Revision, '--') + $sourcePaths)) {
    if ($line -cnotmatch '^(100644|100755) blob ([0-9a-f]+)\t(.+)$') {
        throw "Linked or unsupported native Git resource: $line"
    }
    $path = $Matches[3]
    Assert-RelativeResource $path
    $tree[$path] = $Matches[2]
}

Import-Module (Join-Path $PSScriptRoot '..\..\plugins\autopilot\scripts\NativePluginSource.psm1') -Force
$source = $null
$staging = $null
try {
    $source = New-NativePluginSource -Publisher $publisherRoot -Revision $Revision -Companions $Companions
    $mapping = [Collections.Generic.List[object]]::new()
    $destinations = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $required) {
        $plugin = Join-Path $source.Root "plugins\$name"
        $manifest = Get-Content -LiteralPath (Join-Path $plugin 'plugin.json') -Raw | ConvertFrom-Json
        $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($entry in $manifest.files) {
            $relative = [string]$entry.src
            Assert-RelativeResource $relative
            if ($relative -cnotmatch '^(skills/[a-z0-9-]+/|agents/)' -and
                -not ($name -ceq 'autopilot' -and
                    $relative -cmatch '^(scripts/|schemas/|devcontainer/|\.autopilot(?:\.host)?\.json\.example$)')) {
                throw "Unsupported benchmark resource mapping: $name/$relative"
            }
            if (-not $seen.Add($relative)) { continue } # CIP/CEP logical labels share one native source.
            $destinationPath = ".github/$relative"
            if (-not $destinations.Add($destinationPath)) { throw "Colliding benchmark resource: $destinationPath" }
            $mapping.Add([pscustomobject][ordered]@{
                Source = "plugins/$name/$relative"
                Destination = $destinationPath
                Sha256 = (Get-FileHash -LiteralPath (Join-Path $plugin $relative) -Algorithm SHA256).Hash.ToLowerInvariant()
            })
        }
    }
    foreach ($entrypoint in @('skills/ci/SKILL.md', 'skills/autopilot/SKILL.md',
            'skills/cip/SKILL.md', 'skills/cep/SKILL.md', 'skills/cr/SKILL.md',
            'skills/dr/SKILL.md', 'agents/autopilot.agent.md', 'agents/cr.agent.md', 'agents/dr.agent.md')) {
        if (-not $destinations.Contains(".github/$entrypoint")) { throw "Missing benchmark entrypoint: $entrypoint" }
    }
    # Git attributes must not silently substitute or omit the pinned bytes, including metadata.
    $checkPaths = @('.github/plugin/marketplace.json') +
        @($required | ForEach-Object { "plugins/$_/plugin.json" }) + @($mapping.Source)
    $paths = @($checkPaths | ForEach-Object {
        if (-not $tree.ContainsKey($_)) { throw "Missing declared Git resource: $_" }
        $path = Join-Path $source.Root $_
        Assert-RegularPath $path
        $path
    })
    $objects = @(Invoke-FixtureGit $publisherRoot (@('hash-object', '--no-filters', '--') + $paths))
    for ($i = 0; $i -lt $checkPaths.Count; $i++) {
        if ($objects[$i] -cne $tree[$checkPaths[$i]]) { throw "Drifted native archive resource: $($checkPaths[$i])" }
    }
    $files = @($mapping)
    [Array]::Sort($files, [Comparison[object]]{
        param($left, $right)
        [StringComparer]::Ordinal.Compare($left.Destination, $right.Destination)
    })
    [string[]]$rows = @($files | ForEach-Object { "$($_.Source)>$($_.Destination):$($_.Sha256)" })
    [Array]::Sort($rows, [StringComparer]::Ordinal)
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($utf8.GetBytes($rows -join "`n"))).ToLowerInvariant()
    $record = [ordered]@{
        Kind = 'synthetic-model-harness-fixture'
        LoadMode = 'benchmark-project'
        Revision = $Revision
        Companions = $Companions
        PayloadSha256 = $digest
        Files = $files
    }
    $json = (ConvertTo-Json $record -Depth 6).Replace("`r`n", "`n")
    $recordName = 'benchmark-projection.json'
    if ($Verify) {
        $recordPath = Join-Path $target $recordName
        Assert-RegularPath $recordPath
        if ([IO.File]::ReadAllText($recordPath) -cne $json) { throw 'Missing or drifted benchmark projection identity.' }
        $attributesPath = Join-Path $target '.gitattributes'
        Assert-RegularPath $attributesPath
        if ([IO.File]::ReadAllText($attributesPath) -cne $attributesText) { throw 'Drifted fixture byte-preservation attributes.' }
        Assert-Projection -Root $target -Files $files
    }
    else {
        $staging = Join-Path $parent ('.benchmark-stage-' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($staging)
        foreach ($file in $files) {
            $path = Join-Path $staging $file.Destination
            [void][IO.Directory]::CreateDirectory((Split-Path $path -Parent))
            [IO.File]::Copy((Join-Path $source.Root $file.Source), $path, $false)
            (Get-Item -LiteralPath $path).IsReadOnly = $false
        }
        Assert-Projection -Root $staging -Files $files
        [IO.File]::WriteAllText((Join-Path $staging $recordName), $json, $utf8)
        [IO.File]::WriteAllText((Join-Path $staging '.gitattributes'), $attributesText, $utf8)
        $null = Invoke-FixtureGit $staging @('-c', 'init.templateDir=', 'init', '--quiet')
        if (@(Invoke-FixtureGit $staging @('remote')).Count) { throw 'Synthetic fixture unexpectedly has a remote.' }
        Assert-RegularPath $parent
        [IO.Directory]::Move($staging, $target)
        $staging = $null
    }
    [pscustomobject]@{
        Root = $target; Revision = $Revision; PayloadSha256 = $digest
        Files = $files; Status = if ($Verify) { 'verified' } else { 'prepared' }
    }
}
finally {
    if ($staging -and (Test-Path -LiteralPath $staging)) { Remove-Item -LiteralPath $staging -Recurse -Force }
    if ($source) { Remove-Item -LiteralPath $source.Root -Recurse -Force }
}
