#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native prompt retirement' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:pluginsRoot = Join-Path $script:repoRoot 'plugins'
        $script:fixtureRoot = Join-Path $TestDrive 'native-plugins'
        $script:packages = @('architecture-notes', 'code-review', 'design-review', 'design-notes')
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination $script:fixtureRoot -Name $script:packages
    }

    It 'test:PromptRetirement.PublisherAndPackages leaves no publisher or packaged prompt entry point' {
        $trackedPrompts = @(git -C $script:repoRoot ls-files -- '*.prompt.md')
        if ($LASTEXITCODE -ne 0) { throw 'Unable to refresh tracked prompt inventory.' }
        @($trackedPrompts | Where-Object {
                Test-Path -LiteralPath (Join-Path $script:repoRoot $_) -PathType Leaf
            }) | Should -BeNullOrEmpty
        @(Get-ChildItem -LiteralPath $script:pluginsRoot -Recurse -File -Filter '*.prompt.md') |
            Should -BeNullOrEmpty

        foreach ($manifestPath in Get-ChildItem -LiteralPath $script:pluginsRoot -Recurse -File -Filter 'plugin.json') {
            $manifest = Get-Content -LiteralPath $manifestPath.FullName -Raw | ConvertFrom-Json
            @($manifest.files | Where-Object {
                    [string]$_.src -match '(^|/)prompts/|\.prompt\.md$' -or
                    [string]$_.dest -match '(^|/)prompts/|\.prompt\.md$'
                }) | Should -BeNullOrEmpty -Because "$($manifest.name) must not ship a prompt entry point"
        }

        $catalog = Get-Content -LiteralPath (
            Join-Path $script:repoRoot '.github\plugin\marketplace.json'
        ) -Raw | ConvertFrom-Json
        foreach ($package in $script:packages) {
            $installed = Join-Path $script:fixtureRoot $package
            $manifest = Get-Content -LiteralPath (Join-Path $installed 'plugin.json') -Raw | ConvertFrom-Json
            $entry = @($catalog.plugins | Where-Object name -CEQ $package)
            $entry.Count | Should -Be 1
            $entry[0].version | Should -BeExactly $manifest.version
            $entry[0].description | Should -BeExactly $manifest.description
            @(Get-ChildItem -LiteralPath $installed -Recurse -File -Filter '*.prompt.md') |
                Should -BeNullOrEmpty
            @(Get-ChildItem -LiteralPath $installed -Recurse -File | Where-Object {
                    $_.Name -match '^(?:can|uan|cdn|udn)\.(?:prompt|agent)\.md$' -or
                    ($_.Name -eq 'SKILL.md' -and $_.Directory.Name -in @('can', 'uan', 'cdn', 'udn'))
                }) | Should -BeNullOrEmpty
        }
        foreach ($mirror in @('skills', 'agents', 'prompts')) {
            Test-Path -LiteralPath (Join-Path $script:repoRoot ".github\$mirror") | Should -BeFalse
        }
    }
}
