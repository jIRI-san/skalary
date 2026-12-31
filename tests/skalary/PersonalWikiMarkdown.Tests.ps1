#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Wiki Markdown reading' {
    It 'test:PersonalWiki.Markdown renders inert documents and bounded Mermaid through the native provider' {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        $native = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $native -Name 'personal-wiki'
        $output = & node (Join-Path $PSScriptRoot 'fixtures\PersonalWikiMarkdownFixture.mjs') `
            (Join-Path $native 'personal-wiki') 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }
}
