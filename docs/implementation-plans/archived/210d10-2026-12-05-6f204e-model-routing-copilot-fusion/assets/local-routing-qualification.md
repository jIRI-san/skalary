# Step 4.2: Local deterministic routing qualification

## Result: passed

December 9, 2026; run `app-6f204e-20261209-qualification-repair`, step `4.2`
only. One fresh Pester 5.7.1 run selected 26 cases: **26 passed, 0 failed,
0 skipped, 0 inconclusive, 77 not run**. Installed `Invoke-DirectEvidence`
consumed the same in-memory results: **10 markers passed, 0 failed**.
Prerequisites 3.1, 3.2 and 4.1 were checked before execution. Only checkbox
4.2 is completed; this is not whole-plan acceptance or a terminal review.

The sole test correction replaces the obsolete App-guide expectation
`kickoff.model: "gpt-6.1-sol"` with `kickoff.model: "auto"` and an explicit
`auto_tier: "hydrafusion"` assertion, matching REQ-5/DEC-6. Native direct
bindings, effort/context assertions and all other-host assertions are unchanged.
No product source, generated policy or caller-visible behavior changed.

## Prior failed qualification: preserved

Commit `6e0d0d4ade95724f9881ab22271199b305046144` retains the failed asset from
run `app-6f204e-20261209-best-effort-high`, tested source
`5d5a1654248b736a13c52c8cc6b50c5ca0b711d3`. It remains **25 passed, 1 failed**,
with **9 direct-evidence markers passed, 1 failed**; Pester took
100.1194933 seconds and qualification took 101.4512141 seconds.
The failed `ModelRouting.NativeDispatch` case required the obsolete App
direct-model pin despite the accepted separate App High request. Its native
task retention assertions were not the defect. The earlier worker correctly
stopped outside its admitted write scope.

That commit was read with:

```powershell
git --no-pager show 6e0d0d4ade95724f9881ab22271199b305046144:docs/implementation-plans/210d10-2026-12-05-6f204e-model-routing-copilot-fusion/assets/local-routing-qualification.md
```

The earlier result is not erased, reclassified, merged or used as current
acceptance. The fresh coordinator journal admits only this coupled correction
and qualification; its existing source, criteria, history and journals remain
unchanged.

## Admission and provenance

- Initially clean distinct worktree:
  `C:\Users\jiri\root\dev\copilot-worktrees\skalary\jiri-san-automatic-robot`;
  work branch `jiri-san-app-assertion-qualification-repair`.
- Exact starting HEAD: `70901b4e0bf9a47dc0e745d6951f89a2bc0d36db`, dispatched
  from integration `jiri-san-model-routing-implementation`. Qualification
  tested that source plus only the App assertion correction. The final atomic
  commit also contains this record and checkbox 4.2.
- Installed CI `Test-PlanCriteriaBaseline` returned `ready` before mutation
  and again before recording completion: baseline
  `6f7dbd36c7f414a5ee4e0de40cb0960117c9f3c3`,
  marker `sha256:2f7fcc1719a4ad5ba53fc124437636845f9f9624cc80819463e8b9c5313f8883`.
- The fresh read-only journal
  `assets\coordination-app-6f204e-20261209-qualification-repair.jsonl`
  declares exactly the ten markers below and the three changed paths. Its
  admission/history is not current test authority; no worker journal write
  occurred.
- The serving App tool returned version `1.6.2`, not a local source build.
  Installed `Get-CiRuntimeIdentity` checked the actual executing split-runtime
  ancestry and loaded sibling `runtime.node`: stamped CLI `1.0.119-3`,
  combined SHA256
  `bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`;
  native revision `fbdca837f29d0807e2e7a06a5dd19f416ac50604`,
  payload `e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`,
  empty image identity. These match the fresh journal.
- Admitted publisher:
  `C:\Users\jiri\.copilot\session-state\9130faad-8d61-4c58-88f3-222f7d26933e\files\native-publisher-6f204e`.
  The revision exists as a Git commit. All 155 resource files in sibling
  snapshot `skalary-native-903bd32061414b07be16f6ae95549fd9` match their
  installed counterparts. Ordered companions:
  `autopilot,continue-implementation,create-implementation-plan,code-review,design-review`.
- Execution retained the admitted direct Sol/high/default/interactive request,
  not the product's App Fusion request. No settings were changed; deterministic
  request proof does not establish this or another session's effective routing.

## Current commands and measurements

Existing Pester 5.7.1 was imported by exact manifest path. No dependency was
installed. The focused run began at `2026-12-09T19:59:33.2494103+01:00`
and completed at `2026-12-09T20:00:18.7951569+01:00`.
Pester reported **45.0117131 seconds**. Pester plus in-memory marker reduction
and installed direct evidence took **45.5415811 seconds**, below five minutes.
There was one run, no retry and no broadened suite.

```powershell
Import-Module 'C:\Users\jiri\.copilot\installed-plugins\skalary\continue-implementation\skills\ci\scripts\DirectWorkflow.psm1' -DisableNameChecking
Test-PlanCriteriaBaseline -RepoRoot $PWD.Path -PlanReference '6f204e'
Import-Module 'C:\Users\jiri\Documents\PowerShell\Modules\Pester\5.7.1\Pester.psd1'
$header = Get-Content 'docs\implementation-plans\210d10-2026-12-05-6f204e-model-routing-copilot-fusion\assets\coordination-app-6f204e-20261209-qualification-repair.jsonl' -TotalCount 1 | ConvertFrom-Json
$markers = @($header.Slices[0].Verification)
$c = New-PesterConfiguration
$c.Run.Path = @(
    'tests\skalary\ModelAllowlist.Tests.ps1',
    'tests\autopilot\ModelConfiguration.Tests.ps1',
    'tests\skalary\AppCi.Tests.ps1',
    'tests\skalary\SkalaryConfig.Tests.ps1'
)
$c.Run.PassThru = $true
$c.Run.Exit = $false
$c.Filter.FullName = @($markers | ForEach-Object { "*$_ *" })
$c.Output.Verbosity = 'Normal'
$r = Invoke-Pester -Configuration $c
$verdict = @{}
foreach ($marker in $markers) {
    $id = $marker.Substring(5)
    $m = @($r.Tests | Where-Object {
        $_.Name -cmatch ('^test:' + [regex]::Escape($id) + '(?:\s|$)')
    })
    $passed = @($m | Where-Object Result -CEQ 'Passed').Count
    $verdict[$id] = ($m.Count -gt 0 -and $passed -eq $m.Count)
}
Invoke-DirectEvidence -RepoRoot $PWD.Path -Marker $markers -TestResult $verdict
```

| Marker (`test:` prefix) | Passed / selected | Direct evidence |
|---|---|---|
| `ModelRouting.FusionTierBindings` | 2 / 2 | passed |
| `ModelRouting.NativeDispatch` | 1 / 1 | passed |
| `ModelRouting.AutopilotInvocation` | 3 / 3 | passed |
| `ModelRouting.UnsupportedRuntimeStop` | 3 / 3 | passed |
| `ModelRouting.VSCodeInstructions` | 1 / 1 | passed |
| `ModelAllowlist.RoleEffort` | 1 / 1 | passed |
| `ModelAllowlist.SameModelUnavailable` | 1 / 1 | passed |
| `ModelAllowlist.GeneratedConsumers` | 1 / 1 | passed |
| `AppCi.WorkerKickoff` | 1 / 1 | passed |
| `ModelRouting.EffectiveSettings` | 12 / 12 | passed |

These independent read-only checks ran alongside Pester:

```powershell
.\scripts\skalary\Sync-ModelBindings.ps1 -RepoRoot . -Check
.\scripts\skalary\Test-ModelAllowlist.ps1 -RepoRoot .
.\scripts\skalary\Build-Marketplace.ps1 -RepoRoot . -WhatIf
.\scripts\validate.ps1 -Path @(
    'tests\skalary\ModelAllowlist.Tests.ps1',
    'tests\autopilot\ModelConfiguration.Tests.ps1',
    'tests\skalary\AppCi.Tests.ps1',
    'tests\skalary\SkalaryConfig.Tests.ps1',
    'scripts\skalary\Sync-ModelBindings.ps1',
    'scripts\skalary\Test-ModelAllowlist.ps1',
    'plugins\skalary-config\skills\skalary-config\scripts\Read-SkalaryConfig.ps1'
)
git --no-pager diff --check
```

All five commands returned zero. Binding sync reported changed file count 0
(1.059572 seconds). Direct allowlist validation passed for 3 agents and
2 Autopilot configs (0.9084954 seconds). Marketplace reported no drift
(1.470302 seconds). Focused syntax validation parsed 7 PowerShell files and
passed (1.0328333 seconds). Combined auxiliary checks took 4.8481458 seconds;
this parallel duration is not added to Pester's duration.

## Documentation and limits

Current `autopilot-execution.design.md`, `skalary-config.design.md` and
`arch-direct-workflow.md` already describe the distinct CLI Fusion, native
direct-retention and best-effort App High routes, separate effort/context and
source-qualified reporting. No behavior or documentation contract needed a
redesign. The config view's validator-availability metadata is not an executed
validator; the allowlist command above was run directly.

Deterministic checks prove selected request/retention, field preservation,
generated policy, Waza, instructions and source-qualified reporting only.
Effective App tier, effort/context, full-kickoff host handling, Native and
Autopilot effective routing, provider fallback, delegation, VS Code effective
tier and unobserved container/Sandbox executables remain unknown.
Expected rejection/retention messages came from deterministic fixtures, not a
live routed call. No live/paid model, UI probe, settings/credential/provider
action, install/rebind, delegate, journal write, push, publication, terminal
review, compaction, archive or finalization occurred.
