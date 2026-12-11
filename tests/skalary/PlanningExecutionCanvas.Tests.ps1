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

    It 'test:CanvasPlanningProjection shows recorded context without approving mutable RFC or capture' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        $capture = @'
Selected wording: "Show one result"; interpretation: preserve the existing local proof.
Open question: Should the proof include a second result?
Owner: /cip original planning conversation. Affected: REQ-1, DEC-1.
Disposition: open. No answer or approval recorded.
Earlier question: Should the host publish? Disposition: resolved by DEC-1.
'@
        $design = @'
# RFC
Mutable explanation, not a confirmed promise.
```mermaid
flowchart LR
  Caller --> Owner
  click Owner "javascript:alert(1)"
```
<script>globalThis.compromised=true</script>
[execute](command:danger)
'@
        Set-Content (Join-Path $logs 'capture.md') $capture -NoNewline
        Set-Content (Join-Path $fixture.Plan 'assets\design.md') $design -NoNewline
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline.BaselineCommit | Should -BeExactly $fixture.Base
        $result.Planning.Capture.Source | Should -BeExactly 'assets/logs/capture.md'
        $result.Planning.Capture.Text | Should -BeExactly $capture
        $result.Planning.Design.Text | Should -BeExactly $design
        $result.Planning.Decisions.Text | Should -Match 'DEC-1: Trust the local worker; only host publishes'
        $result.ReturnReferences.Id | Should -Contain 'DEC-1'
        $result.ReturnReferences.Id | Should -Contain 'REQ-1'
        $result.ReturnReferences.Id | Should -Not -Contain 'REQ-99'
        $snapshot = Join-Path $TestDrive 'planning.json'
        $result | ConvertTo-Json -Depth 10 | Set-Content $snapshot
        $output = & node $nodeFixture planning $package $snapshot 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($output -join "`n")
        Write-Host ($output -join "`n")
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
        (Get-Content (Join-Path $logs 'capture.md') -Raw) | Should -BeExactly $capture
        (Get-Content (Join-Path $fixture.Plan 'assets\design.md') -Raw) | Should -BeExactly $design
    }

    It 'test:CanvasPlanningProjection keeps unverified decisions and missing follow-ups distinct' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-unverified') -SourceOnly
        Add-Content (Join-Path $fixture.Plan 'assets\decisions.md') '- DEC-2: Proposed, unconfirmed change.'
        $before = Invoke-IntentFixtureGit $fixture.Root @('diff', 'HEAD', '--')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Baseline | Should -BeNullOrEmpty
        $result.BaselineError | Should -Not -BeNullOrEmpty
        $result.Planning.Decisions.Text | Should -Match 'DEC-2: Proposed, unconfirmed change'
        $result.Planning.Capture.Text | Should -BeNullOrEmpty
        $result.Planning.Capture.Source | Should -BeNullOrEmpty
        $result.Planning.Design.Text | Should -BeNullOrEmpty
        (Invoke-IntentFixtureGit $fixture.Root @('diff', 'HEAD', '--')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanningProjection uses legacy capture and inline decision references' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-legacy') -SourceOnly
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'assets\requirements.md')
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'assets\decisions.md')
        Add-Content (Join-Path $fixture.Plan 'plan.md') @'

## Requirements
| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Exact context | Observe source | 1.1 |

## Decisions
- **DEC-7 - Recorded choice:** Preserve the original owner.
```text
- DEC-99: An example is not a recorded decision.
```
'@
        Set-Content (Join-Path $fixture.Plan 'capture.md') 'Open question: Which proof? Affected: REQ-1. Disposition: open.'
        $before = Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Planning.Capture.Source | Should -BeExactly 'capture.md'
        $result.Planning.Capture.Text | Should -Match 'Which proof'
        $result.Planning.Decisions.Source | Should -BeExactly 'plan.md ## Decisions'
        $result.ReturnReferences.Id | Should -Contain 'DEC-7'
        $result.ReturnReferences.Id | Should -Contain 'REQ-1'
        $result.ReturnReferences.Id | Should -Not -Contain 'DEC-99'
        (Invoke-IntentFixtureGit $fixture.Root @('status', '--porcelain')) | Should -BeExactly $before
    }

    It 'test:CanvasPlanningProjection refuses split capture and linked capture scope' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-scope') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        Set-Content (Join-Path $logs 'capture.md') 'Current recap.'
        Set-Content (Join-Path $fixture.Plan 'capture.md') 'Conflicting recap.'
        { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw '*both*'
        Remove-Item -LiteralPath (Join-Path $fixture.Plan 'capture.md')
        $outside = Join-Path $TestDrive 'outside-capture'
        Move-Item -LiteralPath $logs -Destination $outside
        [void](New-Item -ItemType Junction -Path $logs -Target $outside)
        try {
            { & $reader -RepoRoot $fixture.Root -PlanId abc123 } | Should -Throw
        }
        finally {
            Remove-Item -LiteralPath $logs -Force
        }
    }

    It 'test:CanvasPlanningProjection withholds sensitive capture without hiding other records' {
        $fixture = New-IntentFixture -Root (Join-Path $TestDrive 'planning-sensitive') -SourceOnly
        $logs = Join-Path $fixture.Plan 'assets\logs'
        [void](New-Item -ItemType Directory $logs)
        $sensitive = '-----BEGIN ' + 'PRIVATE KEY-----' + "`nfixture`n" + '-----END ' + 'PRIVATE KEY-----'
        Set-Content (Join-Path $logs 'capture.md') $sensitive -NoNewline
        $result = & $reader -RepoRoot $fixture.Root -PlanId abc123 | ConvertFrom-Json
        $result.Planning.Capture.Text | Should -BeNullOrEmpty
        $result.Planning.Capture.Error | Should -Match 'Capture withheld'
        $result.Planning.Decisions.Text | Should -Match 'DEC-1'
        $result.Baseline.Status | Should -BeExactly ready
        (Get-Content (Join-Path $logs 'capture.md') -Raw) | Should -BeExactly $sensitive
    }

    It 'test:CanvasPlanningReturn exposes only copyable ordinary references without submission' {
        $output = & node $nodeFixture return $package $TestDrive 2>&1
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
