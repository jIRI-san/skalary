#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-CanvasAutoOpenState {
    $homePath = if ($env:COPILOT_HOME) { $env:COPILOT_HOME } else {
        Join-Path ([Environment]::GetFolderPath('UserProfile')) '.copilot'
    }
    if (-not [IO.Path]::IsPathFullyQualified($homePath)) {
        throw 'COPILOT_HOME must be absolute.'
    }
    $path = Join-Path ([IO.Path]::GetFullPath($homePath)) 'skalary-canvas.json'
    $text = $null
    foreach ($candidate in @((Split-Path -Parent $path), $path)) {
        try { $item = Get-Item -LiteralPath $candidate -Force -ErrorAction Stop }
        catch [System.Management.Automation.ItemNotFoundException] { $item = $null }
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Refusing a linked Skalary canvas preference.'
        }
    }
    $enabled = $true
    if (Test-Path -LiteralPath $path) {
        $item = Get-Item -LiteralPath $path -Force
        if ($item -isnot [IO.FileInfo] -or $item.Length -gt 1024) {
            throw 'Invalid Skalary canvas preference file.'
        }
        $text = [IO.File]::ReadAllText($path, [Text.UTF8Encoding]::new($false, $true))
        try { $value = $text | ConvertFrom-Json -AsHashtable -NoEnumerate -ErrorAction Stop }
        catch { throw 'Skalary canvas preference must be a JSON object with one Boolean autoOpen field.' }
        if ($value -isnot [System.Collections.IDictionary] -or $value.Count -ne 1 -or
            @($value.Keys)[0] -cne 'autoOpen' -or $value['autoOpen'] -isnot [bool]) {
            throw 'Skalary canvas preference must be a JSON object with one Boolean autoOpen field.'
        }
        $enabled = $value['autoOpen']
    }
    $material = "$path`n$(if ($null -eq $text) { 'absent' } else { "present`n$text" })"
    [pscustomobject]@{
        Path = $path
        AutoOpen = $enabled
        IsDefault = $null -eq $text
        SourceDigest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
                [Text.Encoding]::UTF8.GetBytes($material))).ToLowerInvariant()
    }
}

function Set-CanvasAutoOpenState {
    param([bool]$Enabled, [string]$ExpectedDigest)
    $state = Get-CanvasAutoOpenState
    if ($state.SourceDigest -cne $ExpectedDigest) {
        throw 'SourceChanged: Canvas preference changed; preview again before Apply.'
    }
    $directory = Split-Path -Parent $state.Path
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        throw 'Copilot configuration directory is missing. Start Copilot before setting its canvas preference.'
    }
    $temporary = Join-Path $directory ("skalary-canvas.$([Guid]::NewGuid().ToString('N')).tmp")
    try {
        [IO.File]::WriteAllText($temporary, ((@{ autoOpen = $Enabled } | ConvertTo-Json -Compress) + "`n"),
            [Text.UTF8Encoding]::new($false))
        if ((Get-CanvasAutoOpenState).SourceDigest -cne $ExpectedDigest) {
            throw 'SourceChanged: Canvas preference changed; preview again before Apply.'
        }
        [IO.File]::Move($temporary, $state.Path, $true)
    }
    finally {
        if (Test-Path -LiteralPath $temporary -PathType Leaf) { Remove-Item -LiteralPath $temporary }
    }
}

Export-ModuleMember -Function Get-CanvasAutoOpenState, Set-CanvasAutoOpenState
