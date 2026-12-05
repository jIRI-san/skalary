#requires -Version 7.0

function Copy-SkalaryFixtureTree {
    <#
    .SYNOPSIS
        Copies a directory tree, dot-prefixed entries included, onto a path that must not exist.
    .DESCRIPTION
        `Copy-Item -Recurse` measured no cheaper than rebuilding the fixture from scratch,
        which would have made the per-case copy a rename rather than a saving (RISK-11).
        Enumerating with System.IO and copying file by file is several times cheaper.

        The destination must not already exist. That is the RISK-1 guarantee stated where a
        test can reach it: a case is only ever handed a root nothing else has written to.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Source,

        [Parameter(Mandatory)]
        [string]$Destination
    )

    if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
        throw "Fixture template not found: '$Source'."
    }
    if (Test-Path -LiteralPath $Destination) {
        throw "Refusing to reuse an existing fixture root: '$Destination'."
    }

    $separator = [System.IO.Path]::DirectorySeparatorChar
    $sourceRoot = [System.IO.Path]::GetFullPath($Source).TrimEnd($separator)
    $destinationRoot = [System.IO.Path]::GetFullPath($Destination).TrimEnd($separator)

    [void][System.IO.Directory]::CreateDirectory($destinationRoot)
    try {
        foreach ($directory in [System.IO.Directory]::EnumerateDirectories($sourceRoot, '*', [System.IO.SearchOption]::AllDirectories)) {
            [void][System.IO.Directory]::CreateDirectory($destinationRoot + $directory.Substring($sourceRoot.Length))
        }
        foreach ($file in [System.IO.Directory]::EnumerateFiles($sourceRoot, '*', [System.IO.SearchOption]::AllDirectories)) {
            [System.IO.File]::Copy($file, $destinationRoot + $file.Substring($sourceRoot.Length), $true)
        }
    }
    catch {
        # A half-copied root is never returned to the caller, so no AfterAll can reclaim it.
        # Cleaning up here is the only chance to keep a failed copy from leaking into TEMP.
        Remove-Item -LiteralPath $destinationRoot -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
}

Export-ModuleMember -Function Copy-SkalaryFixtureTree
