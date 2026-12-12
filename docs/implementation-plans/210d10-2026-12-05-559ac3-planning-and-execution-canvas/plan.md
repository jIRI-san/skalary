# 559ac3: Planning and execution canvas
<!-- plan-id: 559ac3 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:8f82932e33e54315605c3d70d39b5696cbd51ff451340bfbffbf74f7fd6defcf -->
<!-- epic: 210d10 -->
<!-- depends-on: 0ebae0 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->

## Assets

**Scoped refresh of `559ac3 — planning-and-execution-canvas`, December 10, 2026.**
The original eight-file plan is restored at `e40c365f451cda71a81b41d05c1954815ac74834`.
The operator confirmed the revised intent, requirements, decisions and risks on December 10.
The script-owned confirmation marker and committed Git baseline govern these criteria.
The prerequisite `0ebae0 — planning-execution-workflow` is integrated and archived.
Keep its dependency and the archived `210d10 — skalary-workflow-follow-ups` provenance;
execute this plan individually, without reopening the epic.

The selected delivery is one read-only native plugin canvas in the local Windows Copilot App.
No implementation, installation, publication or unattended execution is authorized by this visit.
See [decisions](assets/decisions.md) and [current source comparison](assets/references.md#current-source-comparison-2026-12-10).

**December 12 follow-up:** The operator confirmed the execution-dashboard requirements, DEC-10,
RISK-8 and REQ priorities. Step 2.3 remains pending implementation; step 3.2 remains a human-only
App qualification gate. This planning confirmation authorizes the updated criteria baseline, not
implementation, installation, publication, merge or deployment.

- [Intent](assets/intent.md)
- [Domain model](assets/domain.md)
- [Design / RFC and estimates](assets/design.md)
- [Requirements and exact check selectors](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions and dependency handoff](assets/decisions.md)
- [References and host observations](assets/references.md)

## Phase 1: Planning view

- [x] 1.1 Deliver the native plan-view slice (REQ-1, REQ-2, REQ-7, REQ-8, RISK-1, RISK-2, RISK-7) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Smallest usable slice: select workspace/root and canonical plan ID, open the
  packaged canvas and see the plan's identity, metadata and intent. Demonstrate the real
  provider open callback, loopback page and selected fixture data in a disposable local SDK/test
  harness first; human App rendering/install qualification belongs to 3.2, not this fixture.
  If a current
  `Test-PlanCriteriaBaseline` verifies the baseline, show that result; otherwise show the confined
  plan as draft/unverified without implying confirmation. Every human-facing reference shows ID and
  readable slug.

  **Likely touchpoints:** `plugins/planning-execution-canvas/plugin.json`,
  its `com.github.copilot/extensions/planning-execution-canvas/` entry/activation/renderer assets,
  a thin read-only PowerShell adapter and the existing readers, confinement and baseline checker.
  Canonical PowerShell belongs under `scripts/skalary`; bundle via `Sync-PluginScripts.ps1` and
  regenerate the marketplace via `Build-Marketplace.ps1`. Reuse declared native companion resources
  or generated closures, never consumer-checkout scripts. Keep the existing conversation usable.

  **Constraints:** `Get-PlanProgress` and `Get-PlanMetadata` provide owner-parsed structural/checklist
  and phase/step state; displayed
  markers alone do not prove confirmation. A baseline failure with a confined draft is an
  unverified status, not a reason to hide that draft. Never infer a run/session from a plan. The
  caller supplies an authorized repository root and plan ID. Use current SDK docs for
  request-driven activation and `ctx.session`/`ctx.workingDirectory`; no fixed path into this
  machine's installed cache. No changes to global SDK/dependencies, automatic installation,
  new source-state schema or consumer mirror.

  **Verify:** `test:CanvasPlanScopeAndBaseline`, `test:CanvasHumanPlanReferences` and
  `test:CanvasNativePackage`, using the exact selectors in requirements. Cover draft, verified,
  changed criteria, archived plan, missing ID and confinement refusal; load the package without
  authoring-tree helpers. Open a loopback page backed by a selected disposable plan and inspect
  its rendered identity/intent. Record what the harness proves separately from App qualification.

  **Stop/escalate when:** Plan scope cannot be confined or its identity cannot be resolved. If
  confirmation cannot be verified, retain the draft with explicit unverified status; do not infer
  confirmation from a marker or add a consumer copy or fallback authority. If native package
  discovery/resource closure requires a different installation route or producer change, stop
  affected work for scoped `/cip` rather than silently switching distribution.

  </details>
- [x] 1.2 Show planning records and return through existing `/cip` (REQ-2, REQ-3, REQ-7, RISK-2, RISK-4) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Show captured wording and interpretation, protected criteria state, recorded decisions,
  explicitly captured pending questions and the existing RFC/diagrams. Use the original live owner
  picker when available; otherwise return through ordinary `/cip` with the plan and decision/criterion.

  **Likely touchpoints:** confined `intent.md`, `decisions.md`, `design.md`, Capture resolved
  through `Resolve-PlanAssetPath`, current baseline verification and existing planning conversation.

  **Constraints:** Do not invent generic open-point IDs, timestamps, deep links, decision APIs or
  return tokens. Read a pending question only when it exists in an existing owner record. A recorded
  decision/history is not a live question or approval. No answer or edit transport.

  **Verify:** Exercise captured wording, a verified and unverified baseline, an existing pending
  question and a settled decision. Verify the owner picker or normal `/cip` reference and unchanged
  criteria. A plan with no pending-question record does not fabricate one.

  **Stop/escalate when:** A return would require answering, editing, unverified context or an invented
  identifier; show a copyable ordinary `/cip` reference instead. Never submit that reference
  or an answer automatically. A current baseline protects criteria, not mutable RFC/capture prose.

  </details>

## Phase 2: Execution view

- [x] 2.1 Show explicitly selected run progress, assigned sessions and available activity/credit observations (REQ-4, REQ-7, RISK-2, RISK-3, RISK-6, RISK-7) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Require explicit selection from confined journal identities for recorded history.
  Preserve the distinct transient known-owner input from DEC-7; it may display only already
  owner-checked, exact-source acceptance under its existing bindings. The two inputs are mutually
  exclusive, and changing the input clears the previous source's data.
  Show structural phase/step state separately from exact-source checked integration acceptance,
  owner-recorded decisions and affected blocker scope. For journal-bound child sessions, show current
  App status/attention and current busy period, and reconcile worker-local checklist marks against
  the parent without merging. Show current runtime-agent tasks, latest activity, reported active
  time, result and viewing-session AI credits when the host reports them. Distinguish viewer-session
  and configured-agent usage from per-worker/task credits; the latter remain unavailable when the API
  does not expose them.

  **Likely touchpoints:** `Get-PlanProgress`/`Get-PlanMetadata`, known-owner journal or issue handback,
  exact-source integration result, and matched read-only App observations. Use existing owner
  results for ordinary runs and the recorded read-only `Get-CiIssueHandback` path for explicit
  issue runs. A read-only canvas action may receive the owner's existing result as transient input;
  it does not collect sessions or recreate live acceptance.

  **Constraints:** A plan alone maps to no run/session. Do not choose the newest journal or issue
  handback implicitly, treat history or an unmatched child as live, or treat checklist state, `Accepted=false`,
  child activity/pending input, attempt exits, or blocker records as acceptance. Show the owner
  relationship from child to its known step/slice; unmatched assignments stay unavailable. Keep
  missing, stale, terminal and inaccessible evidence distinct when its source establishes that
  distinction. Do not call `Open-CiCoordinationJournal`/resume or write journal state just to read.
  A historical accepted revision is labeled historical; a later source or restored journal does
  not inherit fresh review. `/unatended` may coordinate owners, but the canvas introduces no new
  epic scheduler, run selector or factory controls.

  **Verify:** Use a known-owner fixture with planned/checklist progress, an exact-source accepted
  integration, an owner-bound child-to-step/slice assignment, recorded decision, affected blocker
  scope and matched activity/pending input. Include an unassigned child, unavailable blocker,
  independent step and missing/stale/terminal examples; verify unavailable mappings remain explicit
  and only checked integration is accepted. Verify both the explicitly selected recorded-history
  input and the transient known-owner input, including that only the latter can preserve existing
  exact-source acceptance and that refresh/reconnect cannot make a transient observation fresh.
  Verify viewer credits preserve billing completeness,
  configured-agent totals are not added twice, and unavailable child/task credits are not estimated.
  `test:CanvasExecutionProjection` also covers archived acceptance, mismatched source/run, missing
  repository roots, and a supplied host observation that cannot be re-observed on refresh.
  `test:CanvasActivity samples read-only APIs, reconciles marks and preserves auto-refresh state`
  and `test:CanvasActivity observes worker progress without merging and refuses the primary checkout`
  cover the current session/task, credit and worker projections.

  **Stop/escalate when:** Run/journal/writer/revision or child assignment cannot be matched from owner
  evidence. Display unavailable rather than infer status or progress.

  </details>
- [x] 2.2 Show Podman state only from a matched live observation (REQ-5, REQ-7, RISK-3, RISK-5) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Show a container status only when a read-only live observation explicitly matches the
  known run and engine. Otherwise state that container status is unavailable/unverified.

  **Likely touchpoints:** owner-supplied run/runtime identity and current matched App/runtime
  observation, if one establishes a live container.

  **Constraints:** `Identity.DockerImageId` identifies an image, not a live container. Owner attempt
  and recovery observations can report exits/blockers, not acceptance. Do not probe a default engine,
  infer from a name, or reveal unrelated inventory or raw inspect output.

  **Verify:** Test explicit exact-run/engine match and missing, mismatched and unavailable observations.
  A matching image alone never renders a running/stopped state. No live engine trial unless authorized
  observation already binds the container to the run. `test:CanvasPodmanObservation` exercises the
  positive/negative projection using scoped data. No container creation, engine start or inventory
  scan is part of this step.

  **Stop/escalate when:** Run-to-container identity is not directly established by an allowed owner
  observation; do not manufacture Podman telemetry.

  </details>
- [ ] 2.3 Read ordinary App decision history as a separate source (REQ-4, REQ-7, RISK-8) [after: 2.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Show entries from the selected plan's existing confined
  `assets/unattended-decissions.md` decision log as separately labeled ordinary App history.
  Never attribute an entry to a selected journal/run without an exact identity binding.

  **Likely touchpoints:** Existing confined plan-asset reader, execution projection,
  `tests/skalary/PlanningExecutionCanvas.Tests.ps1`, and directly related operator/design docs.

  **Constraints:** Reuse the read path and log format; add no producer, ledger, identity schema or
  writer access. Keep the log separate from selected journal events and current status. A missing,
  unreadable or malformed log is a source-specific error, not empty success or grounds to suppress
  other valid sources.

  **Verify:** Cover a log-only decision, missing/read/parse errors and no exact run identity.
  Confirm history is separately labeled, never implies acceptance/live status, and leaves the source
  unchanged. Update only directly related docs.
  `test:CanvasActivity reads confined ordinary App decision history without run attribution`.

  **Stop/escalate when:** The log cannot be read within plan confinement or entries need inferred
  run identity; report the error without widening scope.

  </details>

## Phase 3: Boundary checks

- [x] 3.1 Verify boundaries and document the installed workflow (REQ-1, REQ-3, REQ-4, REQ-5, REQ-6, REQ-7, REQ-8, RISK-1, RISK-2, RISK-3, RISK-4, RISK-5, RISK-6, RISK-7) [after: 1.2, 2.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Cross-check plan references, records, acceptance, worker/session observations and
  failures; verify the viewer makes no changes to workflow state. Default-on bounded auto-refresh
  and manual refresh use the same read-only source path and revalidate the selected bindings.

  **Likely touchpoints:** `tests/skalary/PlanningExecutionCanvas.Tests.ps1`, the native package
  and directly related design/operator docs. Add a canvas design note and root-index entry;
  update plan-workflow/native-distribution notes and the operator guide for manual open/refresh
  and limits. Retain the single existing authority boundaries.

  **Constraints:** Provider availability is not source freshness. Label displayed data as a snapshot;
  before a successful read it is unverified and may be stale. After a successful manual or scheduled
  read, do not claim freshness beyond what the owner source itself establishes. On read failure retain
  only an explicitly stale/unverified same-selection snapshot and expose the source error. Refresh
  at only the selected 1/2/5/10-minute interval, defaulting on at one minute; skip hidden pages and
  overlapping reads. Do not add a subscription or persistent telemetry state. Fixture proof is not
  host or engine qualification. All human-facing plan references show canonical ID and readable slug.

  **Verify:** Use the bounded checks in [requirements](assets/requirements.md), including draft vs
  verified baseline, planned vs checked progress, assignment/blocker mappings, missing/stale/terminal
  observations, image ID vs live container, and ID+slug references.   Verify explicit journal selection,
  no inferred newest run, parent/worker separation, reported vs unavailable credits, all auto-refresh
  intervals and off/manual behavior. Change an owner source while the panel remains connected; verify
  it changes only on a successful scheduled or manual read and owner records stay unchanged. Use
  `test:CanvasReadOnlyBoundary` plus affected earlier IDs. Cover disabled provider, rehydrate without
  transient observations, source switch, malicious Markdown/diagram content and no automatic
  submission of a return reference.

  **Stop/escalate when:** A view claims confirmation, acceptance, live status or freshness without
  its authoritative source, or any interaction mutates criteria or execution.

  </details>
- [x] 3.3 Enable direct App Open with a confined plan selector (REQ-1, REQ-6, REQ-7, REQ-8, RISK-1, RISK-2) [after: 3.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** An input-free App open lists ID-and-slug choices from the current worktree. Only an
  explicit choice loads the plan. Explicit root-and-ID opens continue to load the requested plan.

  **Likely touchpoints:** Canvas declaration, provider/renderer, plan reader, native package fixture,
  and operator guide. Reuse existing confinement checks before inventory reads and on selection.

  **Constraints:** No alternate locations, file picker, inferred run, or workflow writes. A new
  selection cannot carry the previous plan's execution state.

  **Verify:** `test:CanvasNativePackage` with omitted/empty input, explicit selection and direct
  caller, no workspace or plans, linked corpus/candidate, inaccessible enumeration and stale
  selection. If confinement or runtime workspace identity cannot be established, report the error
  without reading outside the current worktree or treating the failure as an empty result.

  </details>

- [ ] 3.2 Qualify planning-execution-canvas 1.0.6 and its execution dashboard in the local App (REQ-1, REQ-2, REQ-3, REQ-4, REQ-5, REQ-6, REQ-7, REQ-8, RISK-1, RISK-3, RISK-5, RISK-8) @human [after: 2.3, 3.3] `S`
  <details><summary>Human App qualification</summary>

  **Steps:**
  1. Review the exact implementation/package revision and install/enable it through the normal
     native client in a disposable consumer with prepared draft, confirmed and known-run fixtures.
     This step requires the operator's installation permission; planning approval is not that permission.
  2. Discover/open the canvas, inspect identity, planning records and an inert diagram, then view
     checklist versus accepted/historical progress, decisions and unavailable worker/container state.
     If an already authorized owner-matched live observation exists, inspect it without expanding scope.
  3. Verify auto-refresh is enabled at one minute by default and the picker offers 1, 2, 5 and
     10 minutes. Change a fixture source while connected and verify one real scheduled one-minute
     refresh updates it; turn auto-refresh off and use manual Refresh. Fixture-controlled checks,
     not human wall-clock waits, verify the other interval delays and timer behavior. Reload/reconnect
     and verify the default-on one-minute setting and that lost transient observations do not
     reappear as live.
     Use the copyable `/cip` reference or an actually supplied owner link; answer no question in canvas.
  4. Disable/close the provider and confirm normal conversation `/cip` and `/ci` remain usable
     without starting an implementation run.

  **Verify:** Use the App Open button with no preselected plan; confirm it asks for a choice and
  renders the chosen plan. Verify ordinary App decision history is labeled separately and is not
  attributed to the selected run without an exact identity binding. Select a recorded run explicitly;
  verify assignment/session status, current
  activity, attention/result fields, parent-versus-worker checklist marks and available credits. Confirm
  unsupported child/task credit totals are labeled unavailable, not estimated. Through the existing
  human-step confirmation, record the actual installed revision, consumer/host, observed rendering,
  scheduled/manual refresh and reconnect, read-only owner-file comparison and any unavailable live
  paths. Fixtures establish rendering, not real live worker/container qualification.
  No unsupported provider or stale/changed package can satisfy this step. Keep it open if the
  operator cannot perform the check; independent already-admitted implementation can be preserved.

  **Rollback:** Close the panel, disable/remove only the trial plugin through the native client,
  and remove only the explicitly selected disposable fixture. Restore its prior enabled state if
  changed. Do not modify real plans, journals, unrelated plugins or the archived epic.

  </details>
