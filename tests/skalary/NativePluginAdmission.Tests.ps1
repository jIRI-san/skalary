#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'native publisher revision admission' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -Force
        $repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
        $script:nativeNames = 'autopilot', 'continue-implementation', 'create-implementation-plan', 'design-review', 'code-review'
        $script:publisher = Join-Path $TestDrive 'publisher'
        $script:nativeRevision = New-NativePublisherFixture -RepoRoot $repo -Publisher $script:publisher -Name $script:nativeNames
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
}
