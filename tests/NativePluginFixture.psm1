#requires -Version 7.0
Set-StrictMode -Version Latest

function Copy-NativePluginFixture {
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][string]$Destination,
        [Parameter(Mandatory)][string[]]$Name
    )

    $catalog = Get-Content -LiteralPath (Join-Path $RepoRoot '.github/plugin/marketplace.json') -Raw |
        ConvertFrom-Json
    foreach ($plugin in $Name) {
        $entry = @($catalog.plugins | Where-Object name -CEQ $plugin)
        if ($plugin -cnotmatch '^[a-z0-9]+(?:-[a-z0-9]+)*$' -or $entry.Count -ne 1 -or
            $entry[0].source -cne "plugins/$plugin") { throw "Invalid native catalog entry: $plugin" }
        $source = Join-Path $RepoRoot $entry[0].source
        $target = Join-Path $Destination $plugin
        $manifest = Get-Content -LiteralPath (Join-Path $source 'plugin.json') -Raw | ConvertFrom-Json
        if ($manifest.name -cne $plugin) { throw "Native manifest mismatch: $plugin" }
        $copied = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($relative in @('plugin.json') + @($manifest.files.src)) {
            if (-not $copied.Add($relative)) { continue }
            if ($relative -match '[:\\]|(^|/)\.{0,2}(/|$)') {
                throw "Invalid native resource: $plugin/$relative"
            }
            $file = [IO.Path]::Combine($target, $relative)
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
            [IO.File]::Copy([IO.Path]::Combine($source, $relative), $file)
        }
    }
}

function New-NativePublisherFixture {
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][string]$Publisher,
        [Parameter(Mandatory)][string[]]$Name
    )
    Copy-NativePluginFixture -RepoRoot $RepoRoot -Destination (Join-Path $Publisher 'plugins') -Name $Name
    $catalog = '.github/plugin/marketplace.json'
    [void][IO.Directory]::CreateDirectory((Join-Path $Publisher '.github/plugin'))
    [IO.File]::Copy((Join-Path $RepoRoot $catalog), (Join-Path $Publisher $catalog))
    git -C $Publisher init -q
    git -C $Publisher config core.autocrlf false
    git -C $Publisher add -- plugins $catalog
    git -C $Publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm native-source
    if ($LASTEXITCODE) { throw 'Native publisher fixture commit failed.' }
    return git -C $Publisher rev-parse HEAD
}

function Confirm-NativeFixturePlan($PlanFile, $Consumer, $Plugins) {
    Import-Module (Join-Path $Plugins 'continue-implementation/skills/ci/scripts/PlanState.psm1') -DisableNameChecking
    $digest = Get-PlanningContextDigest -PlanDir (Split-Path $PlanFile)
    $plan = (Get-Content $PlanFile -Raw).Replace('planning-confirmed: pending', "planning-confirmed: sha256:$digest")
    Set-Content $PlanFile $plan -NoNewline
    git -C $Consumer add -- docs/implementation-plans
    git -C $Consumer -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm confirmed
    if ($LASTEXITCODE) { throw 'Fixture plan confirmation commit failed.' }
}

Export-ModuleMember -Function Copy-NativePluginFixture, New-NativePublisherFixture, Confirm-NativeFixturePlan
