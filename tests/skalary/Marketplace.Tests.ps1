#requires -Version 7.0

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Copilot CLI marketplace' {
    BeforeAll {
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        $script:buildScript = Join-Path $script:repoRoot 'scripts/skalary/Build-Marketplace.ps1'
        $script:marketplacePath = Join-Path $script:repoRoot '.github/plugin/marketplace.json'
        $script:tempRoots = [System.Collections.Generic.List[string]]::new()

        # Documented GitHub Copilot CLI marketplace.json field set.
        $script:topLevelFields = @('name', 'owner', 'metadata', 'plugins')
        $script:entryFields = @(
            'name', 'source', 'description', 'version', 'author', 'homepage', 'repository',
            'license', 'keywords', 'category', 'tags', 'commands', 'agents', 'skills',
            'hooks', 'mcpServers', 'lspServers', 'strict'
        )

        function New-MarketFixture {
            param([string[]]$Name = @('alpha', 'beta'))
            $root = Join-Path ([System.IO.Path]::GetTempPath()) ('market-' + [guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path $root -Force | Out-Null
            git init -q $root 2>$null | Out-Null
            $script:tempRoots.Add($root)
            foreach ($plugin in $Name) {
                $pdir = Join-Path $root "plugins/$plugin"
                New-Item -ItemType Directory -Path (Join-Path $pdir 'skills/x') -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $pdir 'skills/x/SKILL.md') -Value "---`nname: x`n---`n# x" -Encoding utf8NoBOM
                $manifest = [ordered]@{
                    name = $plugin; version = '1.0.0'; description = "d $plugin"; author = 'x'; license = 'MIT'
                    tags = @('skill'); dependencies = @()
                    files = @(@{ src = 'skills/x/SKILL.md'; dest = "skills/$plugin/SKILL.md" })
                }
                Set-Content -LiteralPath (Join-Path $pdir 'plugin.json') -Value ($manifest | ConvertTo-Json -Depth 10) -Encoding utf8NoBOM
            }
            return $root
        }
    }

    AfterAll {
        foreach ($r in $script:tempRoots) {
            Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'test:Marketplace.Generate emits a valid, idempotent marketplace.json' {
        $root = New-MarketFixture
        & $script:buildScript -RepoRoot $root *> $null

        $mp = Join-Path $root '.github/plugin/marketplace.json'
        Test-Path -LiteralPath $mp -PathType Leaf | Should -BeTrue

        $doc = Get-Content -LiteralPath $mp -Raw | ConvertFrom-Json
        [string]$doc.name | Should -Be 'skalary'
        [string]$doc.owner.name | Should -Not -BeNullOrEmpty
        @($doc.plugins).Count | Should -Be 2

        $alpha = @($doc.plugins | Where-Object { [string]$_.name -eq 'alpha' })
        $alpha.Count | Should -Be 1
        [string]$alpha[0].source | Should -Be 'plugins/alpha'
        [bool]$alpha[0].strict | Should -BeFalse

        $first = Get-Content -LiteralPath $mp -Raw
        & $script:buildScript -RepoRoot $root *> $null
        (Get-Content -LiteralPath $mp -Raw) | Should -Be $first
    }

    It 'test:Marketplace.Drift -WhatIf passes in sync and throws on drift' {
        $root = New-MarketFixture
        & $script:buildScript -RepoRoot $root *> $null
        { & $script:buildScript -RepoRoot $root -WhatIf *> $null } | Should -Not -Throw

        $pj = Join-Path $root 'plugins/alpha/plugin.json'
        $m = Get-Content -LiteralPath $pj -Raw | ConvertFrom-Json
        $m.version = '2.0.0'
        Set-Content -LiteralPath $pj -Value ($m | ConvertTo-Json -Depth 10) -Encoding utf8NoBOM
        { & $script:buildScript -RepoRoot $root -WhatIf *> $null } | Should -Throw -ExpectedMessage '*drift*'
    }

    It 'test:Marketplace.CopilotFields the generated marketplace conforms to the Copilot CLI field set' {
        Test-Path -LiteralPath $script:marketplacePath -PathType Leaf | Should -BeTrue
        $doc = Get-Content -LiteralPath $script:marketplacePath -Raw | ConvertFrom-Json

        # Required top-level fields present, and nothing outside the documented set.
        [string]$doc.name | Should -Not -BeNullOrEmpty
        [string]$doc.owner.name | Should -Not -BeNullOrEmpty
        @($doc.plugins).Count | Should -BeGreaterThan 0
        foreach ($prop in $doc.PSObject.Properties.Name) {
            $script:topLevelFields | Should -Contain $prop
        }

        foreach ($entry in $doc.plugins) {
            foreach ($prop in $entry.PSObject.Properties.Name) {
                $script:entryFields | Should -Contain $prop
            }
            [string]$entry.name | Should -Not -BeNullOrEmpty
            [string]$entry.source | Should -Match '^plugins/'
            [bool]$entry.strict | Should -BeFalse

            # source resolves to a real, installable plugin directory.
            $sourceDir = Join-Path $script:repoRoot ([string]$entry.source)
            Test-Path -LiteralPath (Join-Path $sourceDir 'plugin.json') -PathType Leaf | Should -BeTrue
        }
    }

    It 'orders the native catalog identically under Czech and English collation' {
        $root = New-MarketFixture -Name chata, cukr, hrad
        $culture = [Globalization.CultureInfo]::CurrentCulture
        try {
            foreach ($locale in 'cs-CZ', 'en-US') {
                [Globalization.CultureInfo]::CurrentCulture = [Globalization.CultureInfo]::new($locale)
                & $script:buildScript -RepoRoot $root *> $null
                $catalog = Get-Content (Join-Path $root '.github/plugin/marketplace.json') -Raw | ConvertFrom-Json
                @($catalog.plugins.name) | Should -Be @('chata', 'cukr', 'hrad')
            }
        }
        finally { [Globalization.CultureInfo]::CurrentCulture = $culture }
    }

    It 'refuses a <Field> outside its publisher boundary before writing a partial catalog' -ForEach @(
        @{ Field = 'src'; Value = '../beta/skills/x/SKILL.md' }
        @{ Field = 'dest'; Value = '../consumer.md' }
    ) {
        $root = New-MarketFixture
        $path = Join-Path $root 'plugins/alpha/plugin.json'
        $manifest = Get-Content $path -Raw | ConvertFrom-Json
        $manifest.files[0].$Field = $Value
        $manifest | ConvertTo-Json -Depth 10 | Set-Content $path
        { & $script:buildScript -RepoRoot $root } | Should -Throw
        Test-Path (Join-Path $root '.github/plugin/marketplace.json') | Should -BeFalse
    }

    It 'refuses to publish through a linked catalog directory without touching its target' {
        $root = New-MarketFixture
        $outside = Join-Path $TestDrive 'outside-catalog'
        $github = Join-Path $root '.github'
        [void](New-Item -ItemType Directory -Path $github, $outside)
        $type = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
        $link = New-Item -ItemType $type -Path (Join-Path $github 'plugin') -Target $outside
        try {
            { & $script:buildScript -RepoRoot $root } | Should -Throw
            Test-Path (Join-Path $outside 'marketplace.json') | Should -BeFalse
        }
        finally { Remove-Item -LiteralPath $link.FullName -Force }
    }

    It 'test:NativePlugins.ManagerFree publishes retained native entrypoints without manager commands, registry or receipts' {
        $catalog = Get-Content -LiteralPath $script:marketplacePath -Raw | ConvertFrom-Json
        $names = @($catalog.plugins.name)
        foreach ($name in @('autopilot', 'continue-implementation', 'create-implementation-plan',
                'design-review', 'code-review', 'factory-loop')) {
            $names | Should -Contain $name
        }
        $names | Should -Not -Contain 'plugin-manager'
        foreach ($relative in @('plugins/plugin-manager', 'registry.json', 'registry-retirements.json',
                '.github/skills', '.github/agents', '.github/prompts', 'scripts/skalary/Sync-Dogfood.ps1',
                'schemas/registry/registry.schema.json', 'schemas/registry/plugin-retirement.schema.json',
                'scripts/skalary/bootstrap.ps1', 'scripts/skalary/Build-Registry.ps1',
                'scripts/skalary/Install-Plugin.ps1', 'scripts/skalary/Get-Plugin.ps1',
                'scripts/skalary/Find-Plugin.ps1', 'scripts/skalary/Remove-Plugin.ps1',
                'scripts/skalary/Update-Plugin.ps1', 'scripts/skalary/Test-Registry.ps1')) {
            Test-Path -LiteralPath (Join-Path $script:repoRoot $relative) | Should -BeFalse -Because $relative
        }
        foreach ($entry in $catalog.plugins) {
            $manifest = Get-Content -LiteralPath (Join-Path $script:repoRoot $entry.source 'plugin.json') -Raw |
                ConvertFrom-Json
            $entry.version | Should -BeExactly $manifest.version
            @($manifest.dependencies) | Should -Not -Contain 'plugin-manager'
            @($manifest.files.src) -join "`n" | Should -Not -Match '(?m)^skills/(?:install|list|update|uninstall)-plugins?/'
        }
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $publisher = Join-Path $TestDrive 'native-publisher'
        git init --quiet $publisher
        Copy-NativePluginFixture -RepoRoot $script:repoRoot -Destination (Join-Path $publisher 'plugins') -Name code-review
        & $script:buildScript -RepoRoot $publisher
        $generated = Get-Content (Join-Path $publisher '.github/plugin/marketplace.json') -Raw | ConvertFrom-Json
        @($generated.plugins.name) | Should -Be @('code-review')

        $consumer = Join-Path $TestDrive 'native-consumer'
        git init --quiet $consumer
        Set-Content (Join-Path $consumer 'consumer.txt') 'selected consumer scope'
        git -C $consumer add -- consumer.txt
        $scope = Join-Path $publisher $generated.plugins[0].source 'agents/scripts/Get-ReviewScope.ps1'
        @(& $scope -Mode paths -Paths consumer.txt -RepoRoot $consumer) | Should -Be @('consumer.txt')
        Test-Path (Join-Path $consumer '.github') | Should -BeFalse
    }
}
