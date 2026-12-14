#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native publisher revision admission' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $script:repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:nativeNames = 'autopilot', 'continue-implementation', 'create-implementation-plan', 'design-review', 'code-review'
        $script:publisher = Join-Path $TestDrive 'publisher'
        $script:nativeRevision = New-NativePublisherFixture -RepoRoot $script:repo -Publisher $script:publisher -Name $script:nativeNames
        $scripts = Join-Path $script:publisher 'plugins/autopilot/scripts'
        $script:launcher = Join-Path $scripts 'launch.ps1'
        Import-Module (Join-Path $scripts 'NativePluginSource.psm1') -Force
    }

    AfterEach {
        git -C $script:publisher reset --quiet --hard $script:nativeRevision
        if ($LASTEXITCODE) { throw 'Failed to restore isolated publisher revision.' }
    }

    It 'test:VersionAdvisory.Boundaries test:NativePlugins.CleanConsumer.SourceRefusal rejects missing companions, invalid revisions and native payload gaps' {
        $set = @($script:nativeNames | Where-Object { $_ -cne 'design-review' })
        { New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision -Companions $set } |
            Should -Throw "*Missing native companion 'design-review'*"
        { New-NativePluginSource -Publisher $script:publisher -Revision ('f' * 40) -Companions $script:nativeNames } |
            Should -Throw '*does not contain approved revision*'
        $refusal = & pwsh -NoProfile -File $script:launcher -PlanSlug native-refusal -Mode next-phase `
            -NativePublisher $script:publisher -NativeRevision ('f' * 40) -NativeCompanions ($script:nativeNames -join ',') 2>&1
        $LASTEXITCODE | Should -Be 42
        $refusal -join "`n" | Should -Match 'Native source admission failed:'
        $wrongLauncher = Join-Path $TestDrive 'wrong-launcher.ps1'
        Set-Content $wrongLauncher '# wrong installed revision'
        $source = New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision `
            -Companions $script:nativeNames -LauncherPath $wrongLauncher -WarningVariable drift
        try {
            $drift | Should -Match 'Native launcher bytes differ'
            $source.Revision | Should -BeExactly $script:nativeRevision
        } finally { Remove-Item -LiteralPath $source.Root -Recurse -Force }
        { New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision `
            -Companions $script:nativeNames -LauncherPath (Join-Path $TestDrive 'missing.ps1') } | Should -Throw
        git -C $script:publisher rm --quiet -- plugins/code-review/agents/scripts/Get-ReviewScope.ps1
        git -C $script:publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm missing-helper
        $badRevision = git -C $script:publisher rev-parse HEAD
        { New-NativePluginSource -Publisher $script:publisher -Revision $badRevision -Companions $script:nativeNames } |
            Should -Throw '*Missing or linked native resource*Get-ReviewScope.ps1*'
    }

    It 'test:VersionAdvisory.NativeParity admits the selected source despite older manifests, different instructions and unknown installed commit' {
        $installedRoot = Join-Path $TestDrive 'installed'
        $plugins = Join-Path $installedRoot 'plugins'
        Copy-NativePluginFixture -RepoRoot $script:repo -Destination $plugins -Name $script:nativeNames
        $olderVersions = @{
            'continue-implementation' = '1.0.213'; autopilot = '1.3.77'
            'create-implementation-plan' = '1.0.135'; 'code-review' = '1.0.101'; 'design-review' = '1.0.101'
        }
        foreach ($name in $script:nativeNames) {
            $path = Join-Path $plugins "$name\plugin.json"
            $manifest = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            [version]$manifest.version | Should -BeGreaterThan ([version]$olderVersions[$name])
            $manifest.version = $olderVersions[$name]
            $manifest | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path
        }
        $installedLauncher = Join-Path $plugins 'autopilot\scripts\launch.ps1'
        Add-Content -LiteralPath $installedLauncher '# Earlier launcher bytes'
        $instructions = 'continue-implementation\skills\ci\SKILL.md', 'autopilot\agents\autopilot.agent.md'
        foreach ($relative in $instructions) {
            Add-Content -LiteralPath (Join-Path $plugins $relative) '<!-- Earlier instruction bytes -->'
        }
        Get-ChildItem -LiteralPath $plugins -Recurse -File | ForEach-Object { $_.IsReadOnly = $true }

        $source = New-NativePluginSource -Publisher $script:publisher -Revision $script:nativeRevision `
            -Companions $script:nativeNames -LauncherPath $installedLauncher -WarningVariable launcherDrift
        try {
            $launcherDrift | Should -Match 'Native launcher bytes differ'
            $source.Revision | Should -BeExactly $script:nativeRevision
            foreach ($relative in $instructions) {
                (Get-FileHash -LiteralPath (Join-Path $source.Root "plugins\$relative")).Hash |
                    Should -Not -Be (Get-FileHash -LiteralPath (Join-Path $plugins $relative)).Hash
            }
            Import-Module (Join-Path $plugins 'continue-implementation\skills\ci\scripts\CoordinationJournal.psm1') -Force
            $cli = Join-Path $TestDrive 'copilot-version.ps1'
            Set-Content -LiteralPath $cli "'1.0.99'; exit 0"
            $parameters = @{
                Runtime = 'app'; HostVersion = 'fixture'; CliPath = $cli
                NativePublisher = $script:publisher; NativeRevision = $script:nativeRevision
                NativeCompanions = $script:nativeNames
            }
            $original = Get-CiRuntimeIdentity @parameters -NativeRoot $source.Root
            $current = Get-CiRuntimeIdentity @parameters -NativeRoot $installedRoot -WarningVariable unavailable
            $original.NativeRevision | Should -BeExactly $script:nativeRevision
            $current.NativeRevision | Should -BeNullOrEmpty
            $current.UnavailableReasons.NativeRevision | Should -Match 'unavailable'
            $unavailable | Should -Match 'NativeRevision'
            $current.NativePayloadSha256 | Should -Not -Be $original.NativePayloadSha256
            Compare-CiRuntimeIdentity -Original $original -Current $current -WarningVariable drift
            $drift | Should -Match 'original run authority is retained'
        } finally { Remove-Item -LiteralPath $source.Root -Recurse -Force }
    }

    It 'test:NativePlugins.CleanConsumer.ChangedRevision transports the approved revision rather than dirty publisher or earlier staged bytes' {
        $relative = 'plugins/create-implementation-plan/skills/cip/assets/plan-template.md'
        $template = Join-Path $script:publisher $relative
        Add-Content $template '<!-- native-source-revision: second -->'
        git -C $script:publisher add -- $relative
        git -C $script:publisher -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm second-revision
        $revision = git -C $script:publisher rev-parse HEAD
        Add-Content $template '<!-- native-source-revision: unapproved -->'
        foreach ($pin in $script:nativeRevision, $revision) {
            $source = New-NativePluginSource -Publisher $script:publisher -Revision $pin -Companions $script:nativeNames
            try {
                $bytes = Get-Content (Join-Path $source.Root $relative) -Raw
                $bytes.Contains('native-source-revision: second') | Should -Be ($pin -ceq $revision)
                $bytes | Should -Not -Match 'native-source-revision: unapproved'
                $source.Revision | Should -BeExactly $pin
            }
            finally { Remove-Item -LiteralPath $source.Root -Recurse -Force }
        }
    }

    Describe 'native advisory guidance and helper parity' {
        It 'test:VersionAdvisory.NativeParity ships canonical helper copies and guides that preserve original run authority' {
            Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
            $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
            $native = Join-Path $TestDrive 'advisory-native'
            $bundles = @{
                'continue-implementation' = 'ci'; autopilot = 'autopilot'
                'factory-loop' = 'ci'; 'planning-execution-canvas' = 'planning-execution-canvas'
            }
            Copy-NativePluginFixture -RepoRoot $repo -Destination $native -Name (@($bundles.Keys) + 'unatended')
            foreach ($name in $bundles.Keys) {
                foreach ($file in 'CoordinationJournal.psm1', 'CiContainer.psm1') {
                    $canonical = Join-Path $repo "scripts\skalary\$file"
                    $bundled = Join-Path $native "$name\skills\$($bundles[$name])\scripts\$file"
                    (Get-FileHash -LiteralPath $bundled).Hash |
                        Should -BeExactly (Get-FileHash -LiteralPath $canonical).Hash -Because "$name ships $file"
                }
            }

            $app = Get-Content -LiteralPath (Join-Path $native 'continue-implementation\skills\ci\assets\app-coordinator.md') -Raw
            $app | Should -Match '(?s)unknown installed provenance never block launch.*?warn and record an unavailable observation.*?without rewriting the original header'
            $app | Should -Not -Match 'Changed CLI/native bytes/revisions/image or writer|still cannot resume a journal pinned'
            $container = Get-Content -LiteralPath (Join-Path $native 'continue-implementation\skills\ci\assets\container-coordinator.md') -Raw
            $container | Should -Match '(?s)same-engine image-selection drift only warn.*?original declaration, engine, session, container.*?still stops.*?lost container is not replaced'
            $worker = Get-Content -LiteralPath (Join-Path $native 'autopilot\agents\autopilot.agent.md') -Raw
            $worker | Should -Match '(?s)different skill/agent bytes and unknown installed commit are advisory.*?once-per-run awareness.*?never prompt'
            $unattended = Get-Content -LiteralPath (Join-Path $native 'unatended\skills\unattended\assets\coordination.md') -Raw
            $unattended | Should -Match '(?s)drift warn after the recorded once-per-run\s+awareness; do not ask again or demand a matching install'
        }
    }
}
