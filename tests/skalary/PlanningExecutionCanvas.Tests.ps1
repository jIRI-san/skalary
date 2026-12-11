#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Describe 'Native planning canvas slice' {
    BeforeAll {
        $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
        Import-Module (Join-Path $PSScriptRoot '..\NativePluginFixture.psm1') -DisableNameChecking
        . (Join-Path $PSScriptRoot 'fixtures\IntentMonitorFixture.ps1')
        $packages = Join-Path $TestDrive 'native'
        Copy-NativePluginFixture -RepoRoot $repoRoot -Destination $packages -Name 'planning-execution-canvas'
        $package = Join-Path $packages 'planning-execution-canvas'
        $reader = Join-Path $package 'skills\planning-execution-canvas\scripts\Read-PlanningCanvas.ps1'
        $nodeFixture = Join-Path $repoRoot 'scripts\skalary\Test-PlanningCanvas.mjs'
    }

    It 'test:CanvasPlanScopeAndBaseline retains confined draft and rejects missing identity' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'draft') -SourceOnly
        $path = Join-Path $fixture.Plan 'plan.md'
        Set-Content $path ((Get-Content $path -Raw).Replace(
            'planning-confirmed: sha256:' + ('a' * 64), 'planning-confirmed: pending')) -NoNewline
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.PlanId | Should -BeExactly abc123
        $result.Slug | Should -BeExactly intent
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Match 'no valid planning-confirmed marker'
        $result.Intent | Should -Match 'Show one authorized local result'
        { & $reader -RepoRoot $fixture.Root -PlanId ffffff } | Should -Throw
        { & $reader -RepoRoot $fixture.Root -PlanId '../abc123' } | Should -Throw
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanScopeAndBaseline verifies Git criteria rather than a marker' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'verified') -SourceOnly
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline.Status | Should -BeExactly ready
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Steps.Count | Should -Be 3
        $result.Steps[1].After | Should -Contain '1.1'
        $result.Progress.Completed | Should -Be 0
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanScopeAndBaseline reports changed criteria as unverified while retaining intent' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'changed') -SourceOnly
        Add-Content (Join-Path $fixture.Plan 'assets\requirements.md') 'Changed protected requirement.'
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Match 'criteria|Requirements'
        $result.Intent | Should -Match 'Show one authorized local result'
    }

    It 'test:CanvasPlanScopeAndBaseline reads archived history without claiming live work' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'archived') -SourceOnly
        $archive = Join-Path $fixture.Root 'docs\implementation-plans\archived'
        [void](New-Item -ItemType Directory $archive)
        Move-Item -LiteralPath $fixture.Plan -Destination $archive
        Invoke-IntentFixtureGit $fixture.Root @('add', '--', 'docs') | Out-Null
        Invoke-IntentFixtureGit $fixture.Root @('commit', '-qm', 'Archive fixture') | Out-Null
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.IsArchived | Should -BeTrue
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Intent | Should -Match 'Show one authorized local result'
    }

    It 'test:CanvasPlanScopeAndBaseline refuses a linked asset directory outside the plan' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'confined') -SourceOnly
        $assets = Join-Path $fixture.Plan 'assets'
        $outside = Join-Path $TestDrive 'outside-assets'
        Move-Item -LiteralPath $assets -Destination $outside
        [void](New-Item -ItemType Junction -Path $assets -Target $outside)
        try {
            { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw
        }
        finally {
            Remove-Item -LiteralPath $assets -Force
        }
    }

    It 'test:CanvasHumanPlanReferences renders canonical ID plus slug and disables active content' {
        $output = & node $nodeFixture references $package $TestDrive 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
    }

    It 'test:CanvasNativePackage contains its reader closure and opens a disposable SDK fixture' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'provider') -SourceOnly
        $sdkRoot = if ($env:COPILOT_CANVAS_SDK_ROOT) { $env:COPILOT_CANVAS_SDK_ROOT } else {
            Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\copilot-sdk'
        }
        (Join-Path $sdkRoot 'extension.js') | Should -Exist
        $manifest = Get-Content (Join-Path $package 'plugin.json') -Raw | ConvertFrom-Json
        foreach ($file in $manifest.files) {
            (Join-Path $package $file.src) | Should -Exist
            if ($file.src -match '/scripts/(?<name>[^/]+\.psm?1)$') {
                (Get-FileHash (Join-Path $package $file.src)).Hash |
                    Should -BeExactly (Get-FileHash (Join-Path $repoRoot "scripts\skalary\$($Matches.name)")).Hash
            }
        }
        (Join-Path $fixture.Root 'scripts') | Should -Not -Exist
        (Join-Path $fixture.Root '.github\extensions') | Should -Not -Exist
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $output = & node $nodeFixture provider $package $fixture.Root $sdkRoot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        Write-Host "SDK callback/loopback fixture elapsed: $($clock.Elapsed.TotalSeconds.ToString('F2'))s; not native App installation/rendering qualification."
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }
}
