#requires -Version 7.0
function Invoke-IntentFixtureGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -c core.fsmonitor=false -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Intent fixture Git failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

function New-IntentFixture {
    param([string]$Root, [switch]$Recovery, [switch]$Unattended, [switch]$MissingDependency,
        [switch]$SingleIssueStep, [switch]$SourceOnly)
    $repo = Join-Path $Root 'owner'
    $worker = Join-Path $Root 'worker'
    $plan = Join-Path $repo 'docs\implementation-plans\standalone-2026-12-03-abc123-intent'
    $assets = Join-Path $plan 'assets'
    New-Item -ItemType Directory -Path $assets -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $plan 'plan.md') @'
# abc123: One running implementation
<!-- plan-id: abc123 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa -->

## Assets

- [Intent](assets/intent.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)

## Phase 1: Demonstrate one result

- [ ] 1.1 Run the local proof `S`
- [ ] 1.2 Later recovery [after: 1.1] `S`
- [ ] 1.3 Independent outcome `S`
'@
    Set-Content -LiteralPath (Join-Path $assets 'intent.md') @'
# Intent

## Goal

Show one authorized local result before adding more foundations.

## Desired outcome

Keep useful implementation moving in the disposable worker.

## Non-goals

No host test, live credential, publication, proxy service or paid reviewer.
'@
    Set-Content -LiteralPath (Join-Path $assets 'requirements.md') @'
# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|---|---|---|---|
| REQ-1 | Exact context | Observe source | 1.1 |
| REQ-2 | Progress | Demonstrate a local result | 1.1 |
'@
    Set-Content -LiteralPath (Join-Path $assets 'risks.md') @'
# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|---|---|---|---|---|---|
| RISK-1 | Reminder mistaken for control | High | High | Withhold actual command | 1.1 |
'@
    Set-Content -LiteralPath (Join-Path $assets 'decisions.md') '# Decisions', '', '- DEC-1: Trust the local worker; only host publishes.'
    if ($Unattended) {
        Add-Content -LiteralPath (Join-Path $assets 'decisions.md') '- DEC-2: Finish local work unattended. Delegate reversible implementation choices; no merge, deploy, issue close, human steps or publication. Preserve unaffected work on a material ambiguity.'
        Add-Content -LiteralPath (Join-Path $assets 'decisions.md') @'

```unattended-agreement
{"Decision":"DEC-2","Finish":"local-work","Delegated":["reversible implementation choices"],"HumanOnly":["merge","deploy","issue-close","human-steps","publication"]}
```
'@
        if ($SingleIssueStep) {
            $planFile = Join-Path $plan 'plan.md'
            Set-Content -LiteralPath $planFile ((Get-Content -LiteralPath $planFile -Raw) -replace
                '(?ms)^- \[ \] 1\.1 .*', '- [ ] 1.3 Independent outcome `S`') -NoNewline
        }
        else { Add-Content -LiteralPath (Join-Path $plan 'plan.md') '- [ ] 1.4 Human acceptance @human `S`' }
        Add-Content -LiteralPath (Join-Path $assets 'intent.md') "`n## Success signals`n`nOne exact accepted result survives restart.`n`n## Definition of done`n`nExhaust admitted independent work; return the material blocker."
        Set-Content -LiteralPath (Join-Path $assets 'design.md') @'
# Design

## Components and boundaries

The existing CI owner admits a Git pointer, owns the journal and integrates scoped worker results.

## Program flow

```mermaid
flowchart LR
  I[Selected issue] --> P[Confirmed Git plan] --> C[Ordinary CI] --> H[Decision handback]
```
'@
        $confirm = Join-Path $PSScriptRoot '..\..\..\scripts\skalary\Set-PlanStage.ps1'
        & $confirm -PlanFile (Join-Path $plan 'plan.md') -Stage drafted -ConfirmPlanningContext | Out-Null
    }
    if ($MissingDependency) {
        $planFile = Join-Path $plan 'plan.md'
        Set-Content -LiteralPath $planFile ((Get-Content -LiteralPath $planFile -Raw).Replace(
            '<!-- cip-stage: drafted -->', "<!-- cip-stage: drafted -->`n<!-- depends-on: def456 -->")) -NoNewline
    }
    Set-Content -LiteralPath (Join-Path $repo '.gitattributes') '* text=auto eol=lf'
    Set-Content -LiteralPath (Join-Path $repo 'implementation.txt') 'start'
    Set-Content -LiteralPath (Join-Path $repo 'app.ps1') '[pscustomobject]@{ Ready = $false; Value = 0 }'
    Invoke-IntentFixtureGit $repo @('init', '-q', '--initial-branch=main') | Out-Null
    Invoke-IntentFixtureGit $repo @('config', 'user.name', 'Intent fixture') | Out-Null
    Invoke-IntentFixtureGit $repo @('config', 'user.email', 'fixture@example.invalid') | Out-Null
    Invoke-IntentFixtureGit $repo @('add', '--', '.gitattributes', 'implementation.txt', 'app.ps1', 'docs') | Out-Null
    Invoke-IntentFixtureGit $repo @('commit', '-qm', 'Confirmed fixture') | Out-Null
    $base = Invoke-IntentFixtureGit $repo @('rev-parse', 'HEAD')
    if ($SourceOnly) {
        return [pscustomobject]@{ Root = $repo; Worker = $null; Base = $base; Set = $null; Plan = $plan }
    }
    Invoke-IntentFixtureGit $repo @('worktree', 'add', '-q', '-b', 'worker', $worker, $base) | Out-Null
    $slices = @(
        @{ Id = 'gate'; StepId = '1.1'; Repo = 'local'; Dependencies = @()
            WritePath = @('implementation.txt', 'app.ps1'); InterfaceOwner = 'local' }
        @{ Id = 'independent'; StepId = '1.3'; Repo = 'local'; Dependencies = @()
            WritePath = @('independent.txt'); InterfaceOwner = 'local' }
    )
    if ($Recovery) {
        $slices += @{ Id = 'recovery'; StepId = '1.2'; Repo = 'local'; Dependencies = @('gate')
            WritePath = @('implementation.txt', 'app.ps1'); InterfaceOwner = 'local' }
    }
    if ($SingleIssueStep) { $slices = @($slices | Where-Object Id -CEQ independent) }
    $set = New-CiRevisionSet -Owner local -PlanReference abc123 `
        -Repository @(@{ Id = 'local'; Root = $repo; Branch = 'main'; Base = $base }) `
        -Slice $slices -Verification 'local proof'
    [pscustomobject]@{ Root = $repo; Worker = $worker; Base = $base; Set = $set; Plan = $plan }
}

function New-IntentFixtureGate {
    param($Fixture)
    New-CiIntentGate -RevisionSet $Fixture.Set -SliceId gate -WorkRoot $Fixture.Worker `
        -ExpectedStartCommit $Fixture.Base -NextProof 'local proof'
}
