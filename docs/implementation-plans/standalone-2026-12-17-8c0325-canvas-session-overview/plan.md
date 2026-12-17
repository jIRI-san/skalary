# 8c0325: Canvas session overview
<!-- plan-id: 8c0325 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:70b7fe55793e7bcd66201e96cfb7b1ace9f43aa41fbd94f51f68b87f86161ffd -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

- [Intent](assets/intent.md), [Domain](assets/domain.md), [Design / RFC](assets/design.md)
- [Requirements](assets/requirements.md), [Risks](assets/risks.md), [Decisions](assets/decisions.md)
- [References](assets/references.md)

## Phase 1: Session status on open

- [x] 1.1 Show current session and direct children on open (REQ-1, RISK-1, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** An input-free canvas shows the current session and its direct coordinated children
  before any plan or run selection. A manual refresh reflects a child's change from working to
  needing input without involving the chat agent. This is the first usable slice.

  **Likely touchpoints:** Existing canvas provider, observation adapter, overview renderer and
  `Test-PlanningCanvas.mjs` provider fixture wrapped by the existing Pester suite.

  **Constraints:** Bind to the hosting session and the offered read-only App status tool. Filter by
  coordinating parent, not repo, branch, display name or journal. Keep current bare/explicit open
  inputs, private refresh route and owner data unchanged.

  **Verify:** `test:CanvasSessionOverviewOpen` opens a packaged fixture without a plan, observes
  both scoped child states and refreshes changed status. It also checks the no-run selected-plan
  view and excludes the unrelated row. No nested tree or native installation is needed for this slice.

  **Stop/escalate when:** The target host doesn't offer the expected tool, its data cannot establish
  the hosting parent identity, or it requires an unapproved access path. Don't read App internals.

  </details>

- [ ] 1.2 Show coordinated descendants and handle independent refresh failures (REQ-2, RISK-1, RISK-2, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The overview includes all descendants visible through intact coordinating-parent
  chains, marks attention clearly, and distinguishes a successful empty result from unavailable
  status. A failed plan read does not hide a successful session read, or vice versa.

  **Likely touchpoints:** Scoped observation projection, existing refresh and status rendering,
  packaged canvas fixtures.

  **Constraints:** Use one offered bulk snapshot per read, no per-descendant fan-out. Treat
  missing, invalid and cyclic ancestry as unverified, not permission to infer kinship. Keep
  question/error text out of the renderer. Preserve the existing visible-only refresh schedules,
  no-overlap behavior and independent recorded-run source semantics.

  **Verify:** `test:CanvasSessionOverviewScope` exercises a nested child, excluded peers,
  attention state, successful empty and failed reads, and independent source failures. Reuse
  the existing `test:CanvasActivity` selector for refresh controls and journal/checklist separation.

  **Stop/escalate when:** Expected descendants can't be linked with the offered snapshot or safe
  rendering would require retaining raw app-wide results, bypassing normal permissions or adding
  a separate status service.

  </details>

## Phase 2: Scannable session and agent cards

- [ ] 2.1 Replace the text-heavy agent expander and update the canvas guide (REQ-3, RISK-3, RISK-4) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The current session and runtime agents have compact at-a-glance summaries, with
  longer results available on demand. Configured-agent usage is clearly labeled, not mistaken
  for an individual agent or App child. The plan overview, child status and agent groups coexist
  without horizontal scrolling at a narrow panel width.

  **Likely touchpoints:** Overview renderer and existing theme styles, canvas fixture, operator
  guide and `planning-execution-canvas.design.md`.

  **Constraints:** Keep only high-signal data visible by default. Retain the meaning, existing
  reporting bounds and availability of current credits, durations, model, errors and results.
  Leave the run picker, journal, plan progress, owner acceptance and document reader alone.

  **Verify:** `test:CanvasSessionOverviewAgentCards` verifies visible summaries, detail access
  and unchanged credit attribution with populated and missing values.

  </details>

- [ ] 2.2 Observe the candidate in the local Copilot App (REQ-2, REQ-3, RISK-1, RISK-4) [after: 2.1] @human `S`
  <details><summary>Local App walkthrough</summary>

  **Steps:** Using the exact candidate through the authorized native plugin route in a disposable
  local Windows App session, open the canvas before selecting a plan. Use a parent with a direct
  child and a visible nested child; have one wait on a synthetic question. Refresh, clear the test
  prompt in its owning session, then refresh again. Select a plan without a run, inspect the agent
  cards and their details at normal and narrow widths, and open the plan document reader.

  **Verify:** The live states and ancestry match the App, the prompt is status-only, unrelated
  sessions don't appear, and the cards are readable with the detail text closed. Verify the plan
  reader and owner files are unaffected. Record exact candidate revision, App build, observed
  scenarios, and limits in [References](assets/references.md), with
  `file:docs/implementation-plans/standalone-2026-12-17-8c0325-canvas-session-overview/assets/references.md#contains:Native App walkthrough passed`
  only after observing the result. Fixture output or the earlier scratch probe cannot substitute.

  **Rollback:** Clear only the synthetic prompt, close the candidate canvas, restore the previous
  plugin version or enablement if changed, and discard the disposable fixture when safe. Do not
  publish a package or update an operator installation as part of this walkthrough.

  </details>
