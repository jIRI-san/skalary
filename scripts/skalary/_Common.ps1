#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Resolve-RepoRoot {
    [CmdletBinding()]
    param(
        [string]$StartPath = $PSScriptRoot
    )

    $candidateStartPath = [System.IO.Path]::GetFullPath($StartPath)
    if (Test-Path -LiteralPath $candidateStartPath -PathType Leaf) {
        $candidateStartPath = Split-Path -Parent $candidateStartPath
    }

    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $repoRoot = git -C $candidateStartPath rev-parse --show-toplevel 2>$null
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = $previous
    if ($exitCode -eq 0 -and -not [string]::IsNullOrWhiteSpace($repoRoot)) {
        return [System.IO.Path]::GetFullPath($repoRoot.Trim())
    }

    $current = $candidateStartPath
    while ($true) {
        if (Test-Path -LiteralPath (Join-Path $current '.git')) {
            return $current
        }

        $parent = Split-Path -Parent $current
        if ([string]::IsNullOrWhiteSpace($parent) -or $parent -eq $current) {
            throw "Unable to resolve repository root from '$StartPath'."
        }
        $current = $parent
    }
}

function Get-PluginManifestPath {
    param([Parameter(Mandatory)][string]$PluginsRoot)

    if (-not (Test-Path -LiteralPath $PluginsRoot -PathType Container)) {
        throw "Plugins directory not found: $PluginsRoot"
    }
    Assert-UnlinkedPublisherPath -Root $PluginsRoot -Path $PluginsRoot
    $manifests = @(foreach ($dir in (Get-ChildItem -LiteralPath $PluginsRoot -Directory)) {
        $path = Resolve-PluginConstrainedPath -PluginRoot $PluginsRoot -RelativePath "$($dir.Name)/plugin.json"
        if (Test-Path -LiteralPath $path -PathType Leaf) { Get-Item -LiteralPath $path }
    })
    if (-not $manifests.Count) { throw "No plugin manifests found under '$PluginsRoot'." }
    Sort-Ordinal -InputObject $manifests -Property FullName
}

function Test-GithubRelativePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        return $false
    }

    if ($RelativePath.StartsWith('/') -or $RelativePath.StartsWith('\')) {
        return $false
    }

    if ($RelativePath -match '^[A-Za-z]:') {
        return $false
    }

    if ($RelativePath -match '\\\\') {
        return $false
    }

    if ($RelativePath.Contains(':')) {
        return $false
    }

    $segments = ($RelativePath -replace '\\', '/').Split('/', [System.StringSplitOptions]::RemoveEmptyEntries)
    $meaningfulSegments = @($segments | Where-Object { $_ -ne '.' })
    if ($meaningfulSegments.Count -eq 0 -or $meaningfulSegments[0] -ieq 'workflows') {
        return $false
    }
    foreach ($segment in $segments) {
        if ($segment -eq '..') {
            return $false
        }
    }

    return $true
}

function Resolve-GithubConstrainedPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$RepoRoot,

        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    if (-not (Test-GithubRelativePath -RelativePath $RelativePath)) {
        throw "Path '$RelativePath' is not a valid .github-relative destination."
    }

    $githubRoot = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot '.github'))
    $relativeSystemPath = ($RelativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $candidate = [System.IO.Path]::GetFullPath((Join-Path $githubRoot $relativeSystemPath))

    $separator = [System.IO.Path]::DirectorySeparatorChar
    $githubRootWithSeparator = $githubRoot.TrimEnd($separator) + $separator
    if (-not $candidate.StartsWith($githubRootWithSeparator, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Resolved path '$candidate' escapes .github root '$githubRoot'."
    }

    Assert-UnlinkedPublisherPath -Root $githubRoot -Path $candidate
    return $candidate
}

function Resolve-PluginConstrainedPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$PluginRoot,

        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        throw 'Source path is empty.'
    }

    if ($RelativePath.StartsWith('/') -or $RelativePath.StartsWith('\')) {
        throw "Source path '$RelativePath' must be relative."
    }

    if ($RelativePath -match '^[A-Za-z]:') {
        throw "Source path '$RelativePath' cannot be drive-relative or absolute."
    }

    if ($RelativePath -match '\\\\') {
        throw "Source path '$RelativePath' cannot be UNC."
    }

    if ($RelativePath.Contains(':')) {
        throw "Source path '$RelativePath' cannot contain ':'."
    }

    $segments = ($RelativePath -replace '\\', '/').Split('/', [System.StringSplitOptions]::RemoveEmptyEntries)
    foreach ($segment in $segments) {
        if ($segment -eq '..') {
            throw "Source path '$RelativePath' cannot traverse parent directories."
        }
    }

    $normalizedRoot = [System.IO.Path]::GetFullPath($PluginRoot)
    $normalizedRelativePath = ($RelativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $candidate = [System.IO.Path]::GetFullPath((Join-Path $normalizedRoot $normalizedRelativePath))
    $separator = [System.IO.Path]::DirectorySeparatorChar
    $rootWithSeparator = $normalizedRoot.TrimEnd($separator) + $separator
    if (-not $candidate.StartsWith($rootWithSeparator, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Source path '$RelativePath' resolves outside plugin root '$normalizedRoot'."
    }

    Assert-UnlinkedPublisherPath -Root $normalizedRoot -Path $candidate
    return $candidate
}

function Get-FileSha256 {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "File not found: $Path"
    }

    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function ConvertTo-SemVer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Version
    )

    $semverPattern = '^(?<major>0|[1-9]\d*)\.(?<minor>0|[1-9]\d*)\.(?<patch>0|[1-9]\d*)(?:-(?<pre>[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+(?<build>[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$'
    if ($Version -notmatch $semverPattern) {
        throw "Invalid semantic version '$Version'."
    }

    return [pscustomobject]@{
        Original = $Version
        Major = [int]$Matches.major
        Minor = [int]$Matches.minor
        Patch = [int]$Matches.patch
        PreRelease = if ($Matches.ContainsKey('pre')) { $Matches.pre } else { $null }
        Build = if ($Matches.ContainsKey('build')) { $Matches.build } else { $null }
    }
}

function Compare-PreRelease {
    [CmdletBinding()]
    param(
        [AllowNull()]
        [string]$Left,

        [AllowNull()]
        [string]$Right
    )

    if ([string]::IsNullOrWhiteSpace($Left) -and [string]::IsNullOrWhiteSpace($Right)) {
        return 0
    }
    if ([string]::IsNullOrWhiteSpace($Left)) {
        return 1
    }
    if ([string]::IsNullOrWhiteSpace($Right)) {
        return -1
    }

    $leftParts = $Left.Split('.')
    $rightParts = $Right.Split('.')
    $max = [Math]::Max($leftParts.Count, $rightParts.Count)

    for ($index = 0; $index -lt $max; $index++) {
        if ($index -ge $leftParts.Count) { return -1 }
        if ($index -ge $rightParts.Count) { return 1 }

        $leftPart = $leftParts[$index]
        $rightPart = $rightParts[$index]

        $leftNumeric = $leftPart -match '^[0-9]+$'
        $rightNumeric = $rightPart -match '^[0-9]+$'

        if ($leftNumeric -and $rightNumeric) {
            $comparison = [int]$leftPart - [int]$rightPart
            if ($comparison -ne 0) {
                return [Math]::Sign($comparison)
            }
            continue
        }

        if ($leftNumeric -and -not $rightNumeric) { return -1 }
        if (-not $leftNumeric -and $rightNumeric) { return 1 }

        $stringComparison = [string]::CompareOrdinal($leftPart, $rightPart)
        if ($stringComparison -ne 0) {
            return [Math]::Sign($stringComparison)
        }
    }

    return 0
}

function Compare-SemVer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Left,

        [Parameter(Mandatory)]
        [string]$Right
    )

    $leftVersion = ConvertTo-SemVer -Version $Left
    $rightVersion = ConvertTo-SemVer -Version $Right

    foreach ($part in 'Major', 'Minor', 'Patch') {
        if ($leftVersion.$part -lt $rightVersion.$part) { return -1 }
        if ($leftVersion.$part -gt $rightVersion.$part) { return 1 }
    }

    return Compare-PreRelease -Left $leftVersion.PreRelease -Right $rightVersion.PreRelease
}

function Sort-Ordinal {
    <#
    .SYNOPSIS
        Sorts strings, or objects by string properties, with an explicit comparer.
    .DESCRIPTION
        `Sort-Object` compares strings through the current culture, so the order it
        produces is a property of the host rather than of the input: cs-CZ reads the
        digraph `ch` as one letter placed after `h`, and sorts accented letters apart
        from the base letter en-US folds them onto. Generated catalogs are compared
        byte-for-byte by the drift gates, so any list that reaches a generated file has
        to be ordered by a comparer the build carries with it (REQ-7, D8).
    .PARAMETER Property
        Property names to sort by, most significant first. Omit to sort the inputs
        themselves as strings.
    .PARAMETER Comparer
        Defaults to ordinal. Callers pass it explicitly where the choice is part of the
        contract the file documents.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [string[]]$Property,

        [switch]$Descending,

        [System.StringComparer]$Comparer = [System.StringComparer]::Ordinal
    )

    $items = @($InputObject | Where-Object { $null -ne $_ })
    if ($items.Count -le 1) {
        return $items
    }

    $decorated = [object[]]@(
        foreach ($item in $items) {
            # Assigned inside each branch rather than from the `if` statement's value:
            # statement output is enumerated, so a single-element key array would arrive
            # as a bare string and index by character.
            [string[]]$keys = @()
            if ($Property) {
                $keys = [string[]]@($Property | ForEach-Object { [string]$item.$_ })
            }
            else {
                $keys = [string[]]@([string]$item)
            }
            [pscustomobject]@{ Item = $item; Keys = $keys }
        }
    )

    $activeComparer = $Comparer
    $sign = if ($Descending) { -1 } else { 1 }
    # Sign-flipped rather than reversed: [array]::Sort with a Comparison is unstable, so
    # reversing its output would scramble entries whose keys compare equal.
    $comparison = [System.Comparison[object]] {
        param($left, $right)

        $leftKeys = $left.Keys
        $rightKeys = $right.Keys
        $sharedCount = [Math]::Min($leftKeys.Length, $rightKeys.Length)
        for ($index = 0; $index -lt $sharedCount; $index++) {
            $result = $activeComparer.Compare($leftKeys[$index], $rightKeys[$index])
            if ($result -ne 0) {
                return ($sign * [Math]::Sign($result))
            }
        }
        return ($sign * [Math]::Sign($leftKeys.Length - $rightKeys.Length))
    }

    [array]::Sort($decorated, $comparison)
    # Enumerated rather than returned as one array value: every call site wraps the result
    # in @(), which would otherwise nest the array inside a single-element array.
    return @($decorated | ForEach-Object { $_.Item })
}

function ConvertTo-SortedObject {
    [CmdletBinding()]
    param(
        [AllowNull()]
        $InputObject
    )

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        $ordered = [ordered]@{}
        foreach ($key in (Sort-Ordinal -InputObject @($InputObject.Keys))) {
            $ordered[$key] = ConvertTo-SortedObject -InputObject $InputObject[$key]
        }
        return [pscustomobject]$ordered
    }

    if ($InputObject -is [pscustomobject] -and -not ($InputObject -is [string])) {
        $ordered = [ordered]@{}
        foreach ($property in (Sort-Ordinal -InputObject @($InputObject.PSObject.Properties.Name))) {
            $ordered[$property] = ConvertTo-SortedObject -InputObject $InputObject.$property
        }
        return [pscustomobject]$ordered
    }

    if ($InputObject -is [System.Collections.IEnumerable] -and -not ($InputObject -is [string])) {
        $items = @()
        foreach ($item in $InputObject) {
            $items += , (ConvertTo-SortedObject -InputObject $item)
        }
        return , ([object[]]$items)
    }

    return $InputObject
}

function Read-JsonFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "JSON file not found: $Path"
    }

    return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -Depth 100
}

function Write-JsonFileStable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        $InputObject
    )

    $sorted = ConvertTo-SortedObject -InputObject $InputObject
    $json = $sorted | ConvertTo-Json -Depth 100
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    $directory = Split-Path -Parent $fullPath
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        throw "JSON destination directory not found: $directory"
    }
    $tempPath = Join-Path $directory (".$([System.IO.Path]::GetFileName($fullPath)).$([guid]::NewGuid().ToString('N')).tmp")
    $stream = $null
    try {
        $bytes = [System.Text.UTF8Encoding]::new($false).GetBytes("$json`n")
        $stream = [System.IO.File]::Open(
            $tempPath,
            [System.IO.FileMode]::CreateNew,
            [System.IO.FileAccess]::Write,
            [System.IO.FileShare]::None)
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Flush($true)
        $stream.Dispose()
        $stream = $null
        [System.IO.File]::Move($tempPath, $fullPath, $true)
    }
    finally {
        if ($null -ne $stream) {
            $stream.Dispose()
        }
        if (Test-Path -LiteralPath $tempPath -PathType Leaf) {
            Remove-Item -LiteralPath $tempPath -Force
        }
    }
}

function Assert-UnlinkedPublisherPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Path
    )

    $relative = [System.IO.Path]::GetRelativePath($Root, $Path)
    if ($relative -match '^\.\.(?:[/\\]|$)' -or [System.IO.Path]::IsPathRooted($relative)) {
        throw "Publisher path '$Path' escapes '$Root'."
    }

    $current = [System.IO.Path]::GetFullPath($Root)
    foreach ($segment in (@('.') + $relative.Split([System.IO.Path]::DirectorySeparatorChar))) {
        if ($segment -ne '.') { $current = [System.IO.Path]::Combine($current, $segment) }
        try { $attributes = [System.IO.File]::GetAttributes($current) }
        catch [System.IO.FileNotFoundException] { break }
        catch [System.IO.DirectoryNotFoundException] { break }
        if ($attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            throw "Publisher path traverses a link or reparse point at '$current'."
        }
    }
}
