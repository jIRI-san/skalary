#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$NativeRoot,
    [Parameter(Mandatory)][string]$Consumer
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Consumer) { throw 'Demo consumer must not already exist.' }
New-Item -ItemType Directory -Path $Consumer | Out-Null
$planner = Join-Path $NativeRoot 'create-implementation-plan\skills\cep\scripts\New-Plan.ps1'
$ci = Join-Path $NativeRoot 'continue-implementation\skills\ci\scripts'
Import-Module (Join-Path $ci 'CiCoordination.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ci 'CoordinationJournal.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ci 'DirectWorkflow.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ci 'PlanState.psm1') -Force -DisableNameChecking

function Invoke-DemoGit([string[]]$Arguments) {
    $output = @(& git -C $Consumer @Arguments 2>&1)
    if ($LASTEXITCODE) { throw "Demo Git failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

$created = & $planner -Title 'Synthetic status agreement' -Slug agreement -PlanId abc130 -RepoRoot $Consumer
$planDir = Split-Path $created.PlanFile
$protocol = Get-Content (Join-Path $NativeRoot 'create-implementation-plan\skills\cip\assets\decision-protocol.md') -Raw
$replay = [regex]::Match($protocol,
    '(?s)### Disposable planning agreement replay\r?\n(?<body>.*?)## Planning follow-ups').Groups['body'].Value
$table = @([regex]::Matches($replay, '(?m)^\|.*\|\r?$') |
    ForEach-Object { $_.Value.TrimEnd("`r") }) -join "`n"
if (-not $table) { throw 'Packaged planning replay table is missing.' }
Set-Content (Join-Path $planDir 'assets\requirements.md') "# Requirements`n`n$table"
Set-Content (Join-Path $planDir 'assets\intent.md') @'
# Synthetic operator input, not a real approval
Delayed status on refresh is enough; realtime would be nice to have.
Explicit fixture priorities: REQ-1 Must, REQ-2 Should, REQ-3 Could.
'@
Set-Content (Join-Path $planDir 'assets\decisions.md') @'
# Synthetic selected limits
- DEC-1: Fixture project operator owns "no new dependencies"; no exception is granted.
- DEC-2: Keep the current status UI. Refresh is accepted; no large custom push replacement.
'@
Set-Content $created.PlanFile @'
# abc130: Synthetic status agreement
<!-- plan-id: abc130 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: pending -->

## Phase 1: Status
- [ ] 1.1 Refresh status (REQ-1) `S`
- [ ] 1.2 Optional enhancements (REQ-2, REQ-3) [after: 1.1] `S`
'@
$pending = (Get-Content $created.PlanFile -Raw) -match 'planning-confirmed: pending'
$syntheticAnswers = @('I need more details', 'Revise agreement: retain refresh and selected limits', 'Confirm plan')
Invoke-DemoGit @('init', '-q', '--initial-branch=main') | Out-Null
Invoke-DemoGit @('config', 'core.fsmonitor', 'false') | Out-Null
$digest = Get-PlanningContextDigest -PlanDir $planDir
Set-Content $created.PlanFile ((Get-Content $created.PlanFile -Raw).Replace(
    'planning-confirmed: pending', "planning-confirmed: sha256:$digest")) -NoNewline
Invoke-DemoGit @('add', '--', 'docs') | Out-Null
Invoke-DemoGit @('-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.invalid',
    'commit', '-qm', 'Synthetic confirmation') | Out-Null
$base = Invoke-DemoGit @('rev-parse', 'HEAD')
$set = New-CiRevisionSet -Owner demo -PlanReference abc130 `
    -Repository @(@{ Id = 'demo'; Root = $Consumer; Branch = 'main'; Base = $base }) `
    -Slice @(
        @{ Id = 'refresh'; StepId = '1.1'; Repo = 'demo'; InterfaceOwner = 'demo'
            Dependencies = @(); WritePath = @('status.txt'); Verification = @('test:status-refresh') }
        @{ Id = 'enhancements'; StepId = '1.2'; Repo = 'demo'; InterfaceOwner = 'demo'
            Dependencies = @('refresh'); WritePath = @('indicator.txt'); Verification = @('test:status-refresh') }
    ) -Verification test:status-refresh
$identity = [pscustomobject]@{
    Runtime = 'app'; HostVersion = 'synthetic'; CliVersion = 'synthetic'
    CliSha256 = '1' * 64; NativeRevision = $base; NativeCompanions = @('continue-implementation')
    NativePayloadSha256 = '2' * 64; DockerImageId = ''
}
$journal = Open-CiCoordinationJournal -RevisionSet $set -RunId synthetic-status `
    -WriterId fixture-owner -Identity $identity
$metadata = Get-PlanMetadata -Path $created.PlanFile -RepoRoot $Consumer
$selections = @(
    @{ Id = 'REQ-1'; Step = '1.1'; Outcome = 'delivered'; Role = 'implementor'
        Reason = 'Read refreshed local fixture status.'; Consequence = 'Required refresh result remains available.' }
    @{ Id = 'REQ-2'; Step = '1.2'; Outcome = 'alternative'; Role = 'orchestrator'
        Reason = 'The proposed library conflicts with DEC-1; use the confirmed simpler result.'
        Consequence = 'No new library or custom push transport; realtime is not delivered.' }
    @{ Id = 'REQ-3'; Step = '1.2'; Outcome = 'omitted'; Role = 'implementor'
        Reason = 'Keep the selected UI bounds without the optional indicator.'
        Consequence = 'Indicator is not delivered or tested; required refresh remains available.' }
)
$record = @('# Synthetic ordinary-App owner decisions; not a production authority.')
foreach ($selection in $selections) {
    $branch = @($metadata.Requirements[$selection.Id].Branches |
        Where-Object Outcome -CEQ $selection.Outcome)
    if ($branch.Count -ne 1) { throw "Packaged example lacks the selected $($selection.Id) branch." }
    $decision = [pscustomobject]@{
        RequirementId = $selection.Id; StepId = $selection.Step; Outcome = $selection.Outcome
        Role = $selection.Role; Branch = $branch[0].Text
        Reason = $selection.Reason; Consequence = $selection.Consequence
    }
    $record += '```requirement-disposition', ($decision | ConvertTo-Json), '```'
}
Set-Content (Join-Path $planDir 'assets\unattended-decissions.md') ($record -join "`n")

# A file stands in for the existing status endpoint; this is not a product status implementation.
Set-Content (Join-Path $Consumer 'status.txt') 'running'
$before = (Get-Content (Join-Path $Consumer 'status.txt') -Raw).Trim()
Set-Content (Join-Path $Consumer 'status.txt') 'complete'
$refreshed = (Get-Content (Join-Path $Consumer 'status.txt') -Raw).Trim()
$proof = @{ 'status-refresh' = ($before -ceq 'running' -and $refreshed -ceq 'complete') }
Set-Content $created.PlanFile ((Get-Content $created.PlanFile -Raw).Replace('- [ ]', '- [x]')) -NoNewline
$completion = Get-CiRequirementCompletion -Journal $journal -TestResult $proof
if (-not $completion.IsComplete) { throw 'Synthetic agreement did not resolve with current refresh proof.' }
[pscustomobject]@{
    Label = 'Synthetic operator inputs; observed local Git and packaged-helper outputs. No live-model or other-host qualification.'
    SyntheticAnswers = $syntheticAnswers
    PendingBeforeSyntheticConfirmation = $pending
    Requirements = $table
    LibraryDecision = $selections[1].Reason
    StatusBefore = $before
    StatusAfterRefresh = $refreshed
    ConfirmationCommit = $base
    IsComplete = $completion.IsComplete
    Delivered = @($completion.Delivered.RequirementId)
    Alternative = @($completion.Alternative.RequirementId)
    Omitted = @($completion.Omitted.RequirementId)
    Evidence = @($completion.Evidence | Select-Object Marker, Status)
    Dispositions = @($completion.Requirements | Select-Object RequirementId, Outcome, Decision)
    CompetingJournalDispositions = @(Get-Content $journal.Path | ConvertFrom-Json |
        Where-Object { $_.PSObject.Properties.Name -contains 'RequirementDisposition' }).Count
}
