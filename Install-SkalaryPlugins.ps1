#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-CopilotJsonList {
    param([string[]]$Arguments)

    $json = copilot @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "copilot $($Arguments -join ' ') failed with exit code $LASTEXITCODE."
    }

    $result = ($json -join "`n") | ConvertFrom-Json -NoEnumerate
    if ($result -isnot [array]) {
        throw "copilot $($Arguments -join ' ') did not return a JSON array."
    }
    return , $result
}

$marketplaces = Get-CopilotJsonList -Arguments @('plugin', 'marketplace', 'list', '--json')
$registered = @($marketplaces | Where-Object { $_.name -eq 'skalary' })
if ($registered.Count -eq 0) {
    copilot plugin marketplace add jIRI-san/skalary
    if ($LASTEXITCODE -ne 0) {
        throw "Could not add the Skalary marketplace (exit code $LASTEXITCODE)."
    }
}
elseif ($registered.Count -ne 1 -or $registered[0].source -ine 'GitHub: jIRI-san/skalary') {
    throw "The registered 'skalary' marketplace does not identify GitHub: jIRI-san/skalary."
}

copilot plugin marketplace update skalary
if ($LASTEXITCODE -ne 0) {
    throw "Could not update the Skalary marketplace (exit code $LASTEXITCODE)."
}

$plugins = Get-CopilotJsonList -Arguments @('plugin', 'marketplace', 'browse', 'skalary', '--json')
if ($plugins.Count -eq 0) {
    throw 'The Skalary marketplace returned no plugins.'
}
foreach ($plugin in $plugins) {
    if ($plugin.marketplace -ne 'skalary' -or $plugin.name -cnotmatch '^[a-z0-9][a-z0-9-]*$') {
        throw 'The Skalary marketplace returned an invalid plugin entry.'
    }
}

$installed = Get-CopilotJsonList -Arguments @('plugin', 'list', '--json')
$installedNames = @($installed | Where-Object {
        $_.source -eq 'installed' -and $_.marketplace -eq 'skalary'
    } | ForEach-Object { $_.name })

foreach ($plugin in $plugins) {
    $name = [string]$plugin.name
    if ($installedNames -contains $name) {
        Write-Host "Already installed (not updated): $name@skalary"
        continue
    }
    copilot plugin install "$name@skalary"
    if ($LASTEXITCODE -ne 0) {
        throw "Could not install $name@skalary (exit code $LASTEXITCODE)."
    }
}

Write-Host 'Done. Run copilot plugin list to check versions and enabled state.'
