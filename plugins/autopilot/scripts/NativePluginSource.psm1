#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function New-NativePluginSource {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Publisher,
        [Parameter(Mandatory)][string]$Revision,
        [Parameter(Mandatory)][string[]]$Companions,
        [string]$LauncherPath
    )

    if ($Revision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'Native revision must be an exact lowercase Git commit id.'
    }
    $publisherRoot = (Resolve-Path -LiteralPath $Publisher -ErrorAction Stop).Path
    $resolved = git -C $publisherRoot rev-parse --verify "$Revision`^{commit}" 2>$null
    if ($LASTEXITCODE -ne 0 -or $resolved -cne $Revision) {
        throw "Native publisher does not contain approved revision '$Revision'."
    }
    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($name in $Companions) {
        if ($name -cnotmatch '^[a-z0-9]+(?:-[a-z0-9]+)*$' -or -not $names.Add($name)) {
            throw "Invalid or duplicate native companion '$name'."
        }
    }
    foreach ($required in @('autopilot', 'continue-implementation')) {
        if (-not $names.Contains($required)) { throw "Missing native companion '$required'." }
    }
    $materializedRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('skalary-native-' + [guid]::NewGuid().ToString('N'))
    $archive = "$materializedRoot.zip"
    try {
        $paths = @('.github/plugin/marketplace.json') + @($Companions | ForEach-Object { "plugins/$_" })
        git -C $publisherRoot archive --format=zip "--output=$archive" $Revision -- @paths
        if ($LASTEXITCODE -ne 0) { throw 'Unable to materialize the approved native plugin source.' }
        Expand-Archive -LiteralPath $archive -DestinationPath $materializedRoot
        $source = [pscustomobject]@{
            Publisher = $publisherRoot
            Revision = $Revision
            Companions = @($Companions)
            Root = $materializedRoot
        }
        if ($LauncherPath) {
            $launchers = @($LauncherPath, (Join-Path $source.Root 'plugins/autopilot/scripts/launch.ps1'))
            foreach ($path in $launchers) {
                $file = Get-Item -LiteralPath $path -ErrorAction Stop
                if ($file -isnot [IO.FileInfo] -or $file.LinkType) { throw 'Native launcher must be a regular file.' }
            }
            try { $hashes = @($launchers | ForEach-Object { (Get-FileHash -LiteralPath $_ -ErrorAction Stop).Hash }) }
            catch {
                $hashes = @()
                Write-Warning 'Native launcher fingerprint unavailable; source resources remain validated.'
            }
            if ($hashes.Count -eq 2 -and $hashes[0] -cne $hashes[1]) {
                Write-Warning 'Native launcher bytes differ from the selected publisher revision; source resources remain validated.'
            }
        }
        $catalog = Get-Content (Join-Path $materializedRoot '.github/plugin/marketplace.json') -Raw | ConvertFrom-Json
        foreach ($name in $Companions) {
            $pluginRoot = Join-Path $materializedRoot "plugins/$name"
            $manifest = Get-Content (Join-Path $pluginRoot 'plugin.json') -Raw | ConvertFrom-Json
            $entry = @($catalog.plugins | Where-Object name -CEQ $name)
            if ($manifest.name -cne $name -or $entry.Count -ne 1 -or
                $entry[0].source -cne "plugins/$name") {
                throw "Native catalog/source mismatch for '$name'."
            }
            foreach ($dependency in $manifest.dependencies) {
                if (-not $names.Contains($dependency)) {
                    throw "Missing native companion '$dependency' required by '$name'. Enable the declared set explicitly."
                }
            }
            foreach ($file in $manifest.files) {
                $path = Join-Path $pluginRoot $file.src
                if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
                    (Get-Item -LiteralPath $path -Force).LinkType) {
                    throw "Missing or linked native resource '$name/$($file.src)'."
                }
            }
        }
        $source | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $materializedRoot 'native-source.json') -Encoding utf8
        foreach ($resource in Get-ChildItem -LiteralPath $materializedRoot -Recurse -File -Force) {
            $resource.IsReadOnly = $true
        }
        return $source
    }
    catch {
        if (Test-Path -LiteralPath $materializedRoot) { Remove-Item -LiteralPath $materializedRoot -Recurse -Force }
        throw
    }
    finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive -Force }
    }
}

Export-ModuleMember -Function New-NativePluginSource
