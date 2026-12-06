# Step 1.1: Native and Autopilot request evidence

## Disposition and provenance

Step 1.1 records request shapes and compatibility retention under confirmed
REQ-1/REQ-2/REQ-4 and DEC-1/DEC-2/DEC-4. Missing live qualification is an accepted
limitation, not a completion blocker. No live Fusion qualification is claimed.
This asset changes no model binding, launcher, installed resource, or App worker
gate; implementation and emitted-request checks belong to steps 2.1/2.2.

Historical evidence is preserved in Git commit
`f815b726d5260592a69dd2376c4d7212cf06abc2`, asset
`qualification-cli-native-autopilot.md`. Its December 5, 2026 parser observations
are reused without another probe. Its operator-action disposition belongs to the
former criteria baseline; the December 6 Native/Autopilot reconfirmation permits
this record without erasing that stop or any journal. Accepted step 1.2 and the
separate App-created-worker steps 1.3/3.2 remain unchanged.

Current source inspection and read-only preflight: December 6, 2026, worker
`ab3c7884-3296-4cda-b9e3-627685a27c09`, distinct clean worktree
`C:\Users\jiri\root\dev\copilot-worktrees\skalary\jiri-san-probable-sniffle`,
start `1904eac51caebdbd56f7a3660b98f3eef0fa9d70`. Integration branch
`jiri-san-model-routing-implementation` advanced only its preflight journal to
`8815aa798a9e9b5f467f2fecd47bc4bc941804e3` before coordinator release.
Installed Autopilot `DirectWorkflow.psm1` reports criteria `ready`, baseline
`fcf5df98a5a4e9473a89c07916101ed60ec19bdb`, marker
`sha256:bd66e61a4a823000e26635a26262e296c6a3cd6d5dc16bc12716b3c2ea5e2dc8`.

Admitted publisher:
`C:\Users\jiri\.copilot\session-state\9130faad-8d61-4c58-88f3-222f7d26933e\files\native-publisher-6f204e`;
revision `fbdca837f29d0807e2e7a06a5dd19f416ac50604`. Its Git object exists;
the synthetic publisher has no `HEAD`. Read-only sibling snapshot:
`skalary-native-903bd32061414b07be16f6ae95549fd9`. Its `native-source.json`
matches publisher, revision, root and ordered companions
`autopilot,continue-implementation,create-implementation-plan,code-review,design-review`.
All five are enabled at `C:\Users\jiri\.copilot\installed-plugins\skalary`;
their complete inventories (51/32/33/20/19 files) match installed bytes and
publisher blobs, are read-only in the snapshot, and have no file links.

Installed CI `CoordinationJournal.psm1` / `Get-CiRuntimeIdentity` verifies actual
runtime ancestry and reports App `1.6.2`, serving `copilot-runtime` `1.0.119-3`,
combined CLI SHA256
`bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`,
native payload SHA256
`e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`,
and empty Docker image identity. The serving process is
`C:\Users\jiri\AppData\Local\copilot-sdk\cli\1.0.119-3\copilot-runtime.exe`
under `github.exe`; executable file/product versions independently match.
`copilot-runtime --version` reports `copilot-runtime: unsupported argument '--version'`.
Its sibling `copilot.exe --version` reports CLI `1.0.122-1`, not the serving
runtime version; neither executable identity proves Fusion dispatch.

## CLI request syntax: historical parser evidence

The prior worker used standalone `C:\apps\nodejs\copilot.ps1`, CLI `1.0.122-1`,
and the official
[CLI model guide](https://docs.github.com/en/copilot/how-tos/copilot-cli/use-copilot-cli/choose-a-model).
Help/config plus invalid-value and unknown-option controls established these
request shapes, ending in `help config` rather than a model prompt:

```text
copilot --model fusion --fusion-tier standard --effort medium --context default help config
copilot --model fusion --fusion-tier high --effort high --context default help config
copilot --model fusion --fusion-tier high --reasoning-effort high --context long_context help config
```

All three returned 0. Invalid Fusion tier, effort, context and unknown option
returned 1; valid tiers were `standard, high, max`, contexts
`default, long_context`. `--effort` is the `--reasoning-effort` alias.
Skalary selects only Standard/High, never Max. CLI `fusion`/`--fusion-tier`
is not generic `auto`/`autoTier` or proof of any native API's model/tier fields.
These observations establish syntax in that executable, not current account
availability, App-runtime syntax, effective routing, cost, delegation, or
what an underlying routed model honors.

## Native task request: Direct retention

The actual `functions.task` contract supplied to this worker has a closed
`model` enum with direct IDs, `hydrafusion` and `hydrafusion-max`, but no
`fusion` or `auto`, and no `fusion_tier` or `auto_tier` field. It separately
exposes `reasoning_effort` and `context_tier: default | long_context`.
No documented mapping expresses the confirmed Standard/High pair. Do not infer
Standard from another tool's Auto profile or High from an undocumented enum ID.

Retain the existing direct request for `/cip`, `/ci`, `/cr`, `/dr` native
delegation. Example shape only, not invoked:

```json
{
  "agent_type": "design-review:dr",
  "description": "Review confirmed design",
  "name": "design-review",
  "prompt": "<bounded review scope>",
  "model": "gpt-6.1-sol",
  "reasoning_effort": "high",
  "context_tier": "default",
  "mode": "sync"
}
```

Desired Fusion is not applied on this unexpressible native path. Retention is
an explicit compatibility decision, not a failure-time model substitution.
Routine uses low aliases/medium effort; Standard uses mid/high effort; Deep
uses primary high/high effort; Independent uses secondary high/high effort.
All six current aliases resolve to `gpt-6.1-sol`; equal replacement bindings
are not availability fallbacks. An unavailable requested model stops visibly,
without alias-switch retry. Autopilot committed routing uses default context;
ordinary launcher context remains separately configured, including explicit
long-context opt-in. Preserve every existing role's effort/context owner.

Checkout `/cip`, `/ci`, `/cr`, `/dr` guides retain those direct dispatch rules.
They differ from installed guides by accepted VS Code-only instructions, not
native routing. The standalone CLI's native task API was not supplied or
invoked; its task schema remains unknown. App session creation is a distinct
contract: this task schema and retained CLI launchers do not qualify it.

## Autopilot mode handoffs

Source references below are under `plugins\autopilot`. All inspected launcher,
entrypoint, Dockerfile and alias blobs at the worker start match the admitted
publisher revision. `.autopilot.json` selects `primary-model-mid`, medium
effort, default context and container runtime; it is not a special-mode owner.

| Mode | Current model, effort and context handoff | Request/retention choice for 2.1/2.2 |
|---|---|---|
| Ordinary host `next-phase` / `whole-plan`, including retained host factory repair | `scripts\launch.ps1:153-200` resolves the configured alias. `launch-host.ps1:250-331` passes `--effort` / `--context` in executable, PowerShell and cmd branches, with resolved model in `COPILOT_MODEL`; admitted companion arguments use `--plugin-dir`. No `.autopilot.host.json` override exists here. | Historical CLI syntax supports an explicit `--model fusion --fusion-tier standard|high` request with configured effort/context. Current source still sends a direct model without tier; test all three branches when implementing. |
| Ordinary container `next-phase` / `whole-plan` | `scripts\prepare-env-file.ps1:80-82` emits `COPILOT_MODEL`, `COPILOT_CONTEXT`, `COPILOT_REASONING_EFFORT`; `launch-container.ps1:170-178` passes the env file to Podman; `container-entrypoint.sh:530-545` translates to `--model`, `--context`, `--effort`. | Implement/test the evidenced CLI selection through local env/argument capture; current handoff has no tier. Dockerfile defaults CLI to `1.0.119`; its actual executable/parser remains unobserved. |
| Ordinary Sandbox `next-phase` / `whole-plan` | `scripts\launch-sandbox.ps1:288` sets `COPILOT_MODEL`; generated calls at 449/528 explicitly interpolate model, configured context and effort. Bootstrap 255-260 installs unpinned `@github/copilot`. | Implement/test the evidenced CLI shape in generated arguments; current source sends no tier. Actual Sandbox executable version/parser remains unknown. |
| Whole-container `ci-plan` | `scripts\launch.ps1:129-145` dispatches before ordinary config loading; `ci-container-entrypoint.sh:89-90` hard-codes direct Sol/high/default independently of `.autopilot.json`. Declared run/native source and exact-image/capability admission own execution. | CLI shape can express High with high/default for local capture. Current binding remains direct; later implementation must preserve exact-image/capability and stop/resume guards, not launch an unadmitted image. |
| Retained App `app-phase` / `app-finalization`, container | `scripts\launch.ps1:229-245` forces primary high, direct Sol/high/default; `launch-container.ps1:75-80` and `container-entrypoint.sh:428-435` check that binding. The ordinary container env/CLI handoff carries settings. `APP_CI_WORKER`, exact start, distinct branch and phase/finalization own the bounded target. Finalization sets `APP_CI_LIFECYCLE_ONLY=true` at 513-515. | CLI syntax can express High/high/default, but current direct guards reject Fusion. Step 2.2 must keep source/isolation/target and lifecycle-only guards while checking the admitted request, or disclose direct retention if it cannot. No automatic fallback or duplicate review. |
| Retained App `app-phase` / `app-finalization`, Sandbox | Same forced settings; `scripts\launch-sandbox.ps1:63-72` checks direct Sol/high/default and exact source/branch/target. Bootstrap sets `APP_CI_WORKER`; calls 449/528 carry independent settings. Finalization sets lifecycle-only at 522. | Same High/high/default CLI shape and current direct-guard limitation. Preserve bounded phase/finalization, isolation, lifecycle and no-publication ownership; do not infer executable support or App session-creation support. |

Each CLI mode has an evidenced selection shape for deterministic implementation,
not a live execution grant. Where a request cannot express the tier without
changing protected ownership/admission, retain and disclose its direct binding.
An actual rejected Fusion call must fail visibly without retrying a direct model.
Waza remains direct `gpt-6.1-sol`; this slice changes no policy/generated binding.

## Current evidence and follow-on checks

Pester 5.7.1, existing `tests\skalary\ModelAllowlist.Tests.ps1` only:

```powershell
$config = New-PesterConfiguration
$config.Run.Path = @('tests\skalary\ModelAllowlist.Tests.ps1')
$config.Filter.FullName = @(
    '*test:ModelAllowlist.RoleEffort *',
    '*test:ModelAllowlist.SameModelUnavailable *'
)
$config.Run.PassThru = $true
$config.Output.Verbosity = 'Detailed'
Invoke-Pester -Configuration $config
```

Current run: **2 passed, 0 failed, 0 skipped, 21 not run; 1.754 seconds**
measured around `Invoke-Pester`. Installed `Invoke-DirectEvidence` passed both
`test:ModelAllowlist.RoleEffort` and `test:ModelAllowlist.SameModelUnavailable`
using the actual in-memory test results. Installed file evidence checks this
asset's existence and its retention, provenance, mode and unknowns text. This
asset is a scoped plan log, not a persisted acceptance receipt.

Follow-on deterministic checks, not current passing Fusion checks:
`ModelRouting.NativeDispatch` captures the actual closed task schema, unchanged
direct model/effort/context and no CLI-only field leakage;
`ModelRouting.AutopilotInvocation` captures low/Standard and mid-high/High
arguments/env for every mode, all host branches, configured long-context opt-in
and special high/default overrides;
`ModelRouting.UnsupportedRuntimeStop` separates explicit retention from invalid
selections and visible call rejection without direct-model retry. Retain
`ModelAllowlist.RoleEffort`, `ModelAllowlist.SameModelUnavailable`, generated
consumer/Waza checks and generator check mode when shared bindings change.

Missing evidence: live model/effective Fusion tier, delegated inheritance,
provider behavior/fallback, account availability, exact container image/parser
and Sandbox executable/parser. No image was admitted or launched; no Sandbox,
UI, sign-in, settings/profile/credential change, install, paid call, recursive
worker, publication, integration or finalization occurred. These unknowns do
not block this Native/Autopilot record. The separate App-created-worker gate
remains unchanged.
