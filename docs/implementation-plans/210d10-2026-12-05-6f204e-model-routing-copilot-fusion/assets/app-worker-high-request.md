# Step 1.3: Best-effort local App High request

## Scope and current provenance

December 9, 2026; plan `6f204e`, step `1.3`, run
`app-6f204e-20261209-best-effort-high`. This records request evidence under
REQ-2/REQ-4/REQ-5 and DEC-6; applying the kickoff and adding its deterministic
checks belong to step 3.2. No live Fusion worker or effective routing is claimed.

This evidence worker executes on the admitted direct Sol binding, not the
proposed Fusion request. Its distinct worktree is
`C:\Users\jiri\root\dev\copilot-worktrees\skalary\jiri-san-automatic-eureka`,
starting at `b373db5db086bbabc01421b1990c6e3477b6378b` from integration branch
`jiri-san-model-routing-implementation`. The worktree was clean at admission.
Installed, qualified `DirectWorkflow.psm1` reports `ready`, baseline
`6f7dbd36c7f414a5ee4e0de40cb0960117c9f3c3`, confirmation
`sha256:2f7fcc1719a4ad5ba53fc124437636845f9f9624cc80819463e8b9c5313f8883`.

The serving desktop `get_app_info` reports App `1.6.2`. The admitted installed
CI helper `Get-CiRuntimeIdentity` verifies executing process ancestry, the loaded
split runtime, and native payload:

- CLI `1.0.119-3`; combined executable/runtime SHA256
  `bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`.
- Publisher
  `C:\Users\jiri\.copilot\session-state\9130faad-8d61-4c58-88f3-222f7d26933e\files\native-publisher-6f204e`,
  revision `fbdca837f29d0807e2e7a06a5dd19f416ac50604` (Git commit object exists;
  this synthetic publisher has no `HEAD`).
- Read-only snapshot at the publisher's sibling
  `skalary-native-903bd32061414b07be16f6ae95549fd9`; ordered companions
  `autopilot,continue-implementation,create-implementation-plan,code-review,design-review`.
  All 155 snapshot resource files match their installed counterparts.
- Native payload SHA256
  `e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`;
  Docker image identity is empty. No container or Sandbox is admitted here.

The current checkout's
`plugins\continue-implementation\skills\ci\assets\app-coordinator.md`
still requests `gpt-6.1-sol`, high/default, `autopilot:autopilot`, interactive,
with explicit integration branch and worktree isolation. This asset does not
change that guide, installed resources, settings, or any other route.

## Current App-specific API contract

Source: the actual `functions.create_session` schema supplied to this worker,
read December 9, 2026, separately from CLI flags and native `task` arguments.
The relevant fields are top-level `project_id`, `execution_location`,
`workspace_type`, `base_branch`, `coordinate_with_creator`, and the nested
`kickoff` object; `kickoff` is not a bare prompt string.

| Field | Contract and bounded interpretation |
|---|---|
| `kickoff.model` | Explicit model override; omission inherits the creator's model/provider. Use `"auto"` for this proposed App High request, not the CLI's `"fusion"`. |
| `kickoff.auto_tier` | Only applies to `"auto"`. The App contract accepts an available Auto/Fusion tier ID; the evidenced local High selector is `"hydrafusion"`. Omission can inherit the creator's effective tier. Set it explicitly. |
| `kickoff.reasoning_effort` | Separate optional request field, with supported values depending on the selected model. Preserve explicit `"high"`; schema exposure does not prove independent Auto/Fusion handling. |
| `kickoff.context_tier` | Separate `"default"` or `"long_context"` request. Preserve explicit `"default"` rather than inherited long context; effective host handling with Auto/Fusion is unknown. |
| `kickoff.agent` | Preserve plugin-qualified `"autopilot:autopilot"`, not the display name. |
| `kickoff.mode` | Preserve `"interactive"`, not the ordinary prompt-bearing default of plan mode. |
| Local source controls | Preserve current project, explicit `"local"` execution, `"worktree"` isolation, the admitted integration `base_branch`, and coordination with the creator. Bind and verify full source HEAD in the kickoff prompt; branch selection alone is not an immutable source pin. |

This is the App-specific request contract, not evidence that the full combination
has run. The schema warns that an unavailable Auto tier can fall back on remote
or cloud creation and report it. That is not permission to change placement or
accept fallback on this local route. No App Standard selector is established or
needed for the existing fixed-High worker.

## Historical local experiment: narrower evidence

The coordinator supplied the December 9 disposable local experiment record:
session `d954373c-67de-4943-98c6-8b6864d199b8` requested `model: "auto"` and
`auto_tier: "hydrafusion"` in interactive mode. It did **not** specify an
`agent`, `reasoning_effort`, or `context_tier`. It did not use the complete
App CI worker kickoff or demonstrate its admission and execution controls.

The original operator observation is independently present in local history:
creator session `b2d7a872-b9d0-4340-94a9-d9228e798b28`, turn `382`:
`ok, progress, it opened as high`.
The disposable session's turn `0` contains only the settings-inspection prompt
and reply `Ready for verification.`; it explicitly prohibited tools, file edits,
and starting agents. These history reads do not independently recover creation
arguments; those arguments remain attributed to the supplied experiment record.

This supports the local High selector and an observed opening selection only.
It is not proof of effective tier, inherited/default effort or context, routing,
delegation, provider behavior, or support for the proposed complete kickoff.
The current `get_session` metadata has no effective tier, reasoning-effort, or
context readback. Inspecting this worker confirms its path/branch/coordination,
not any effective model settings. An accepted creation or picker label cannot
close that evidence gap. No new experiment was run.

## Proposed complete kickoff: not invoked

Illustration at this slice's admitted start, not a dispatch instruction or a new
execution grant. Step 3.2 owns applying this shape. Before a future dispatch the
coordinator must resolve its current ready step, exact full integration HEAD,
write scope, and admitted runtime/native identity; stale values below are not
authority. Only the model selection changes from the current worker contract:
fixed High pair, separate high/default, unchanged agent/mode and local controls.

```json
{
  "project_id": "af98c813-a623-4b53-9158-239547d59982",
  "name": "App High request evidence",
  "execution_location": "local",
  "workspace_type": "worktree",
  "base_branch": "jiri-san-model-routing-implementation",
  "coordinate_with_creator": true,
  "notify_on_idle": "once",
  "kickoff": {
    "model": "auto",
    "auto_tier": "hydrafusion",
    "reasoning_effort": "high",
    "context_tier": "default",
    "agent": "autopilot:autopilot",
    "mode": "interactive",
    "prompt": "App CI slice worker, plan 6f204e, step 1.3 only, run app-6f204e-20261209-best-effort-high. Expected start b373db5db086bbabc01421b1990c6e3477b6378b from integration branch jiri-san-model-routing-implementation. Verify a distinct clean local worktree and exact full HEAD before mutation. Load the current plan and DEC-6; repeat installed Test-PlanCriteriaBaseline before mutation, requiring baseline 6f7dbd36c7f414a5ee4e0de40cb0960117c9f3c3 and marker sha256:2f7fcc1719a4ad5ba53fc124437636845f9f9624cc80819463e8b9c5313f8883. Verify App 1.6.2, split CLI 1.0.119-3, combined CLI digest bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5 and empty image identity. Use qualified installed resources from publisher C:\\Users\\jiri\\.copilot\\session-state\\9130faad-8d61-4c58-88f3-222f7d26933e\\files\\native-publisher-6f204e at fbdca837f29d0807e2e7a06a5dd19f416ac50604, sibling snapshot skalary-native-903bd32061414b07be16f6ae95549fd9, payload e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f, ordered companions autopilot,continue-implementation,create-implementation-plan,code-review,design-review. Confirmed scope: only docs\\implementation-plans\\210d10-2026-12-05-6f204e-model-routing-copilot-fusion\\plan.md checkbox 1.3 and assets\\app-worker-high-request.md in that plan. Record API evidence and historical experiment limits separately from this proposed full kickoff. Run test:AppCi.WorkerKickoff in tests\\skalary\\AppCi.Tests.ps1 and installed direct file checks for auto_tier, hydrafusion, reasoning_effort, context_tier and autopilot:autopilot. Commit only both declared paths atomically and report exact HEAD, current evidence and blockers; leave clean. No child sessions, delegation, PR, push, live/paid Fusion probe, settings or provider action, journal writes, approvals, whole-plan loop or finalization. On known incompatibility, rejection or reported tier fallback, stop visibly without retrying with omitted/changed fields, another model or runtime. Unknown effective tier, effort and context remain unknown under DEC-6."
  }
}
```

Tier, effort, and context above are **requested** settings, not verified host
controls or per-step values. Neither the historical experiment nor this Sol
evidence worker demonstrates this full request. No known rejection of this exact
combination was established by the available evidence; absence of evidence is
not proof that the host accepts or honors it.

Known incompatibility, host rejection, or reported tier fallback stops the
affected dispatch visibly (`42` for operator action). Do not omit/change
effort/context, replace High with another tier, retry on a direct model, or
switch runtime. Silent host behavior remains unknown; no fail-closed host
guarantee is claimed.

## Focused acceptance scope

Run only the existing Sol kickoff guard:

```powershell
.\scripts\skalary\Run-UnitTests.ps1 -TestPath 'tests\skalary\AppCi.Tests.ps1' -TestName '*test:AppCi.WorkerKickoff *'
```

That selection checks the current guide's Sol pin and preserved worker settings,
not construction or execution of the proposed Fusion request. Step 3.2 must
replace that old request assertion with the exact High kickoff and stop guidance.
Installed `Invoke-DirectEvidence` checks `test:AppCi.WorkerKickoff` using this
current test verdict and the five `file:` markers for this asset:
`contains:auto_tier`, `contains:hydrafusion`, `contains:reasoning_effort`,
`contains:context_tier`, and `contains:autopilot:autopilot`. File markers establish
recorded content only, not request dispatch or effective routing. No evidence
receipt, journal write, live probe, Standard mapping, or whole-plan acceptance
belongs to this slice.

Current result: the selected Pester case passed (1 passed, 0 failed, 34 not run;
Pester 3.94 seconds, supervised command 10.477 seconds). Installed direct evidence
passed the current test verdict and all five file markers. The proposed JSON
also parses with the explicit High pair, high/default, qualified agent and
interactive mode intact. These are local deterministic documentation/retention
checks only, not new-request or effective-runtime proof.
