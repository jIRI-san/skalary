# Step 2.2: Autopilot emitted Fusion requests

## Scope and admission

December 6, 2026; worker `e5ce18fc-351d-4875-b276-041e46370ab8`.
Distinct worktree `jiri-san-sturdy-parakeet`, branch
`jiri-san-autopilot-fusion-requests`, exact clean parent
`8a4226853799f2c985e9a2b87e71be1093c54e70`.
Only step 2.2 and the paths declared in
`coordination-app-6f204e-20261206-autopilot-fusion.jsonl` were edited.
All journals, protected criteria, other checklist marks and saved configurations are unchanged.

Installed Autopilot `Test-PlanCriteriaBaseline` returned `ready` before mutation
and after focused checks: criteria
`fcf5df98a5a4e9473a89c07916101ed60ec19bdb`, marker
`sha256:bd66e61a4a823000e26635a26262e296c6a3cd6d5dc16bc12716b3c2ea5e2dc8`.
Installed CI `Get-CiRuntimeIdentity` matched the admitted journal tuple:
App `1.6.2`, executing runtime `1.0.119-3`,
CLI SHA256 `bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`,
native revision `fbdca837f29d0807e2e7a06a5dd19f416ac50604`,
payload SHA256 `e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`,
empty Docker image identity.

The supplied publisher/snapshot and ordered companions
`autopilot,continue-implementation,create-implementation-plan,code-review,design-review`
matched all 51/32/33/20/19 installed files and explicit publisher Git blobs.
Publisher HEAD was not used. Loaded resources were not installed, rebound or edited;
checkout launchers are the delivered source, not the executing native revision.

## Request demonstration

The existing `DesiredFusionTier` policy supplies low/Standard and mid-high/High.
`fusionTier` is transient launcher dispatch data, not a new configuration owner.
Canonical direct aliases, native tasks, App-created-session pins and Waza remain unchanged.

| Path | Actual local construction captured |
|---|---|
| Ordinary host | All six aliases, executable/PowerShell/cmd/bat `ProcessStartInfo` branches: explicit `--model fusion --fusion-tier standard|high`, independent medium effort and `long_context`, admitted plugin arguments and working directory. |
| Ordinary container | Real temporary ACL-restricted env writer, Podman argument construction, Bash model arguments and actual entrypoint CLI command against a local rejecting function: model/tier, separate configured effort/context, expected start and env-file handoff. |
| Generated Sandbox | Parsed generated bootstrap, executed model-array construction and both actual CLI command ASTs against a local capture function: all six aliases with separate configured effort/context. |
| Retained App CLI phase/finalization | Ordinary low/mid/high inputs overridden in memory to primary high/Fusion High, high effort/default context; container env/args and generated Sandbox arguments retain the bounded target and isolation/lifecycle guards. Saved configuration is not rewritten. |
| Whole-container `ci-plan` | Executed the entrypoint's PowerShell policy expression against checkout policy, then its Bash argument constructor with the resolved process-boundary output: Fusion High/high/default, independent of ordinary config. Exact-image/source/capability and resume guards are untouched. |
| Old admitted policy | Missing desired tier retains direct Sol with a visible limitation; Bash direct model arguments carry no Fusion tier. Whole-container direct retention also warns. No checkout-to-installed/image substitution. |
| Rejection | Blank/unsupported aliases and invalid effort/context stop before runtime/auth; missing/Max/conflicting tier/model pairs stop; whole-container policy process rejection returns 42. A real local fake host executable returns 23 after exactly one invocation, without a direct-model retry. Container fake CLI requests also return 23. |

Host construction tests extract the real function up to process creation.
Sandbox tests execute generated call ASTs, not the full bootstrap.
Container tests source pure helpers and run only the real CLI command against a
local function. Whole-container tests replace only the policy path/process boundary,
not image admission. None is a live runtime qualification or reusable acceptance receipt.
Direct diff inspection checked mode ownership, admitted-source boundaries, rejection,
phase/completion call sites and generated packaging; no delegate or terminal review ran.

## Focused current evidence

Pester 5.7.1, final exact selection:

```powershell
$c = New-PesterConfiguration
$c.Run.Path = @(
    'tests\autopilot\ModelConfiguration.Tests.ps1',
    'tests\skalary\ModelAllowlist.Tests.ps1',
    'tests\skalary\AppCiRuntime.Tests.ps1'
)
$c.Filter.FullName = @(
    '*test:ModelRouting.AutopilotInvocation*',
    '*test:ModelRouting.UnsupportedRuntimeStop*',
    '*test:ModelAllowlist.RoleEffort*',
    '*test:ModelAllowlist.SameModelUnavailable*',
    '*test:ModelAllowlist.GeneratedConsumers*',
    '*refuses altered settings*',
    '*parses the generated Sandbox bootstrap*'
)
$c.Run.PassThru = $true
$c.Output.Verbosity = 'None'
$watch = [Diagnostics.Stopwatch]::StartNew()
$r = Invoke-Pester -Configuration $c
$watch.Stop()
```

**11 passed, 0 failed, 0 skipped, 46 not run; 116.071 seconds** around
`Invoke-Pester`. All five assigned `test:` markers passed installed
`Invoke-DirectEvidence` using the actual in-memory test results, not this log.

Additional current checks:

```powershell
.\scripts\skalary\Sync-ModelBindings.ps1 -RepoRoot . -Check
.\scripts\skalary\Test-ModelAllowlist.ps1 -RepoRoot .
.\scripts\skalary\Build-Marketplace.ps1 -RepoRoot . -WhatIf
git --no-pager diff --check
```

Generator reported zero changes; model allowlist passed; catalog reported no drift.
Changed PowerShell scripts parsed; `bash -n` passed both entrypoints.
Autopilot manifest/catalog version is `1.3.74`; no other package changed.

The earlier broader selection included all model configuration/App runtime tests,
container env-writer tests, the three allowlist markers and
`CiContainer.SingleRunReview`: **43 passed, 1 failed, 0 skipped; 240.770 seconds**.
The unrelated failure was `AppCi.PreservationBoundaries`:
`Headless skips PFB` is absent from the unchanged App coordinator guide.
Both the assertion and missing text were verified at the exact starting commit.
It was not fixed, hidden or counted as successful. All five assigned markers passed
in that run too; the final narrower selection verifies the assigned outcome.

## Limitations

This proves emitted requests, not effective Fusion tier, live account availability,
provider fallback, delegated inheritance, or an unseen executable's acceptance.
The executing admitted native snapshot still has direct bindings; checkout changes
do not update that source. Exact container/Sandbox qualification and the separate
App-created-worker gate remain unresolved.

No live Copilot model/UI/Podman/Sandbox calls, installs, paid probes, real credential,
profile/settings changes, pushes, publication, integration or finalization occurred.
Tests used disposable fixture publishers/repos, dummy process credentials and
local capture/rejection functions; temporary env files were deleted.
Only the assigned 2.2 checkbox advances; no phase is closed.
