#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native current-session context compaction' {
    BeforeAll {
        $root = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        $packages = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $root -Destination $packages -Name 'continue-implementation'
        $package = Join-Path $packages 'continue-implementation'
    }

    It 'test:ContextCompaction.NativePayload declares the packaged request-activated tool' {
        $manifest = Get-Content (Join-Path $package 'plugin.json') -Raw | ConvertFrom-Json
        $manifest.extensions | Should -BeExactly './com.github.copilot/extensions'
        $extension = Join-Path $package 'com.github.copilot\extensions\context-compaction'
        $activation = Get-Content (Join-Path $extension 'extension.json') -Raw | ConvertFrom-Json
        $activation.initialization | Should -BeExactly module
        $activation.tools.Count | Should -Be 1
        $activation.tools[0].name | Should -BeExactly compact_current_context
        $activation.tools[0].parameters.additionalProperties | Should -BeFalse
        @($activation.tools[0].parameters.properties.PSObject.Properties).Count | Should -Be 0
        $entry = Get-Content (Join-Path $extension 'extension.mjs') -Raw
        $entry | Should -Match 'joinSession'
        $entry | Should -Match 'createCompactionTool\(\(\) => session\)'
        $entry | Should -Not -Match 'createSession|resumeSession|skipPermission'
    }

    It 'test:ContextCompaction.Runtime handles native outcomes and preserves current-session ownership' {
        $output = & node (Join-Path $PSScriptRoot 'fixtures\context-compaction.mjs') $package 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }
}
