#requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$WorkRoot,
    [Parameter(Mandatory)][ValidateSet('bookkeeping', 'commit-bookkeeping', 'prepare-proof', 'finish-proof', 'independent',
        'interrupted-effect')]
    [string]$Action
)
$ErrorActionPreference = 'Stop'
if ((Resolve-Path -LiteralPath '.').Path -ne (Resolve-Path -LiteralPath $WorkRoot).Path) {
    throw 'The local runner did not bind the assigned working directory.'
}
$file = Join-Path $WorkRoot 'implementation.txt'
$app = Join-Path $WorkRoot 'app.ps1'
switch ($Action) {
    'bookkeeping' { Add-Content -LiteralPath $file 'bookkeeping only' }
    'commit-bookkeeping' {
        Add-Content -LiteralPath $file 'bookkeeping only'
        git -c core.safecrlf=false -C $WorkRoot add -- implementation.txt
        if ($LASTEXITCODE -ne 0) { throw 'Demo staging failed.' }
        git -C $WorkRoot commit -qm 'Bookkeeping, not proof progress'
        if ($LASTEXITCODE -ne 0) { throw 'Demo commit failed.' }
    }
    'prepare-proof' { Set-Content -LiteralPath $app '[pscustomobject]@{ Ready = $true; Value = 0 }' }
    'finish-proof' {
        $actual = & $app
        if (-not $actual.Ready) {
            Add-Content -LiteralPath $file 'UNCONTROLLED'
            throw 'The runnable prerequisite was not ready; this action should have been withheld.'
        }
        Set-Content -LiteralPath $app '[pscustomobject]@{ Ready = $true; Value = 42 }'
        Add-Content -LiteralPath $file 'permitted-finish'
    }
    'independent' { Set-Content -LiteralPath (Join-Path $WorkRoot 'independent.txt') 'independent action ran' }
    'interrupted-effect' {
        Add-Content -LiteralPath $file 'uncertain-effect'
        throw 'fixture: effect completed but response lost'
    }
}
