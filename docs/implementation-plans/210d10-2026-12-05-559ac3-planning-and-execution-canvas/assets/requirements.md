# Requirements

Scoped December 10 revision, confirmed by the operator. REQ-1 through REQ-7 retain the original
read-only outcomes. Clarifications below distinguish archived/historical inputs, owner transfers and
document authority. REQ-8 makes the selected native host and its human qualification explicit.
`test:` IDs name proposed focused checks, not existing or passing evidence.

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Resolve a plan and distinguish verified confirmation | Select the plan by authorized workspace/root and canonical plan ID. Read structure/checklist through `Get-PlanState -Json`, phase/step role/`After` through `Get-PlanMetadata`, and verified baseline status only through a current `Test-PlanCriteriaBaseline` result. If verification is unavailable or the plan is a draft, continue to display confined content with an explicit unverified/draft label; do not imply confirmation from a marker. A scope/confinement failure still stops the read. `test:CanvasPlanScopeAndBaseline` | 1.1, 3.1 |
| REQ-2 | Present available planning records | From confined assets, show captured wording/interpretation, settled decisions, RFC and existing diagrams with correct draft/confirmed context and REQ-1 baseline status. The RFC and capture are context, not protected criteria; baseline success does not independently approve their current contents. Use the existing Capture asset resolver for pending/disposed follow-ups. Show a pending point only when present in an existing owner record; distinguish it from recorded decisions. Missing content is not synthesized. Render Markdown/diagrams as inert content, with executable HTML/links disabled. `test:CanvasPlanningProjection` | 1.2 |
| REQ-3 | Return a planning question or decision to its owner | Use the original live owner picker when available; otherwise use ordinary `/cip` with canonical plan and decision/criterion reference. A plan reference does not promise a deep link or decision handler. No answer/edit transport; confirmed-promise changes require scoped reconfirmation. `test:CanvasPlanningReturn` | 1.2, 3.1 |
| REQ-4 | Show known-run assignments, progress and observations without inferring completion | Require a known owner-supplied run/journal/issue handback; a plan alone selects no run. Show owner-bound child-to-step/slice assignments, recorded decisions and affected blocker scope where present. Show structural/checklist state separately from exact-source checked integration acceptance. Recovered or archived acceptance is historical, not current proof. Matched live App/runtime observation may report activity or pending input, never acceptance. Retained decisions/blockers are history, not live status. Unmatched assignments and unavailable blocker scope remain explicit. Missing, stale, terminal and inaccessible evidence stays explicit as supported by its source. A viewer cannot create/resume a journal writer to read; owner-result transfer is transient presentation input, not new authority. `test:CanvasExecutionProjection` | 2.1, 3.1 |
| REQ-5 | Report only directly attributable Podman status | Show container status only from an allowed live observation explicitly matching container and engine to the known run. `DockerImageId`, attempt exit, blocker, container name or default engine does not establish a running/stopped container or accepted progress. Otherwise show unavailable/unverified. `test:CanvasPodmanObservation` | 2.2, 3.1 |
| REQ-6 | Preserve workflow authority, source boundaries and snapshot freshness | View and navigation do not confirm, accept evidence, change criteria/checklist/decisions or start/resume work. Each view is a snapshot. Manual refresh re-reads supported selected sources and revalidates plan/run bindings; supplied host observations without a re-observation path become stale/unverified, not fresh merely because disk reads succeeded. No polling, subscription or telemetry store. On refresh failure retain only a visibly stale/unverified snapshot of the same selection; switching plan/root/run clears the previous selection's data. Reconnect re-resolves input and cannot recover absent transient owner observations as live. While connected, change an owner source and verify changes appear only after manual refresh. `test:CanvasReadOnlyBoundary` | 1.1, 1.2, 2.1, 2.2, 3.1 |
| REQ-7 | Pair every generated human-facing plan reference with its canonical six-character plan ID and readable slug (inherited from `0ebae0` REQ-9 / DEC-6) | Check representative generated references in conversation/handoff, logs, documentation and UI text include both, e.g. `0ebae0 — planning-execution-workflow`. ID-only, slug-only or shortened references fail. The ID is the plan ID, not a commit or digest. Machine identifiers, command arguments and dependency markers retain their exact existing formats; ID-only `/ci` input still resolves. Do not introduce an alias, schema or identity store. `test:CanvasHumanPlanReferences` | 1.1, 1.2, 2.1, 2.2, 3.1 |
| REQ-8 | Deliver through native plugins in the selected local App | Ship the extension and required read-only resources in `plugins/planning-execution-canvas`, using native distribution and declared resource closure. No consumer `.github` copies or global SDK dependency installation. A clean consumer without the Skalary authoring tree can discover/open the plugin, read its own selected draft/confirmed plan, refresh and reconnect. Unsupported/disabled provider leaves normal `/cip` and `/ci` usable. `test:CanvasNativePackage` covers package/closure and callback behavior. Human step 3.2 separately requires observation of the exact installed revision, rendered planning/execution cases, inert diagram, refresh, reconnect and explicit unavailable observation path; the automated marker cannot complete that step. | 1.1, 3.1, 3.2 |

### Exact selectors and evidence ownership

Implement the seven `Canvas*` behavioral IDs above plus `CanvasNativePackage` in
`tests/skalary/PlanningExecutionCanvas.Tests.ps1`, reusing the existing Pester wrapper and a
bounded disposable fixture; private JavaScript behavior may be exercised through Node's built-in
test runner invoked by those cases. Do not add a test framework or run unrelated suites.

Run a step's IDs with:

```powershell
.\scripts\skalary\Run-UnitTests.ps1 -TestPath 'tests\skalary\PlanningExecutionCanvas.Tests.ps1' -TestName '*test:CanvasPlanScopeAndBaseline*','*test:CanvasHumanPlanReferences*','*test:CanvasNativePackage*'
```

Step 1.2 selects `*test:CanvasPlanningProjection*` and `*test:CanvasPlanningReturn*`;
step 2.1 selects `*test:CanvasExecutionProjection*`; step 2.2 selects
`*test:CanvasPodmanObservation*`; step 3.1 selects `*test:CanvasReadOnlyBoundary*` plus only
affected earlier IDs. Split expensive fixture cases rather than increasing the 60-second timeout.
The current prerequisite regression selectors are `*test:PlanWorkflow.ReadOnlySources*` and
`*test:PlanWorkflow.HumanPlanReferences*` in `tests/skalary/PlanWorkflow.Tests.ps1`; they are not
canvas proof. Human qualification uses the existing human-step confirmation path, not a new
typed marker or a stored report reused as evidence in a later run. Final code review retains the
normal `review:cr` route; it cannot substitute for human step 3.2.

### Focused proof budget

Proposed elapsed times include setup and waits for each check; measure them in the qualified
environment and report actuals. Reuse the same disposable plan/run fixture. No full suite is needed
for these criteria unless a focused failure warrants it.

| Check | Narrow evidence | Elapsed estimate |
|---|---|---:|
| Owner projection fixtures | Compare planning source records, verified/unverified baseline, structural vs checked acceptance, owner-bound assignment/step/slice, decision, affected blocker scope, unavailable mappings and missing/stale/terminal examples; assert no workflow mutations and canonical ID+slug references. | 60 s |
| Local App smoke | Human step 3.2: on an explicitly enabled native install in a disposable worktree, discover/open, verify planning/execution fixtures, RFC/diagram and ordinary `/cip` reference, then change a known source while connected. Verify manual refresh and reconnect without owner mutations. | 2 min after installation |
| Live observation path, if owner-qualified | Verify an explicitly matched live child/container observation; otherwise verify the view reports the unsupported/missing association and does not infer a container from image ID or status from history. | 1–2 min |

Ready-environment target: 4–5 minutes including shared fixture selection. Building an image or
provisioning an engine is not evidence for the view itself. If no prepared owner-matched live
observation exists, report that behavior unqualified; do not manufacture a probe. Justify any
proposed run above 10 minutes with the specific missing evidence and why no shorter check can
obtain it. A fixture cannot substitute for App rendering, native install, or real source matching.
## Confirmed App Open follow-up

- REQ-1 addition: An omitted or empty Open input uses only the current App worktree's confined
  `docs/implementation-plans` inventory. Display ID plus slug; require explicit selection before
  loading plan contents. Confine corpus and candidate metadata reads before inventory, including
  direct resolution. Distinguish inaccessible inventory from empty inventory. Reject incomplete
  explicit input, and keep complete root-and-ID opens.
- REQ-8 addition: Extend `test:CanvasNativePackage` with the input-free selector and failure cases
  specified in the RFC. Implement and verify the fixture in 3.3; verify the actual App Open button
  separately in human step 3.2.
