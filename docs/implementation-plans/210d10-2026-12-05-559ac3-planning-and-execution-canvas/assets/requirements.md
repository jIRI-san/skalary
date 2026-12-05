# Requirements

Candidate criteria. `test:` IDs name proposed focused checks, not existing or passing evidence.

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Resolve a plan and distinguish verified confirmation | Select the plan by authorized workspace/root and canonical plan ID. Read structure/checklist through `Get-PlanState -Json`, phase/step role/`After` through `Get-PlanMetadata`, and verified baseline status only through a current `Test-PlanCriteriaBaseline` result. If verification is unavailable or the plan is a draft, continue to display confined content with an explicit unverified/draft label; do not imply confirmation from a marker. A scope/confinement failure still stops the read. `test:CanvasPlanScopeAndBaseline` | 1.1, 3.1 |
| REQ-2 | Present available planning records | From confined assets, show captured wording/interpretation, settled decisions, RFC and existing diagrams with correct draft/confirmed context and REQ-1 baseline status. Show a pending point only when present in an existing owner record; distinguish it from recorded decisions. Missing content is not synthesized. `test:CanvasPlanningProjection` | 1.2 |
| REQ-3 | Return a planning question or decision to its owner | Use the original live owner picker when available; otherwise use ordinary `/cip` with canonical plan and decision/criterion reference. A plan reference does not promise a deep link or decision handler. No answer/edit transport; confirmed-promise changes require scoped reconfirmation. `test:CanvasPlanningReturn` | 1.2, 3.1 |
| REQ-4 | Show known-run assignments, progress and observations without inferring completion | Require a known owner-supplied run/journal/issue handback; a plan alone selects no run. Show owner-bound child-to-step/slice assignments, recorded decisions and affected blocker scope where present. Show structural/checklist state separately from exact-source checked integration acceptance. Matched live App/runtime observation may report activity or pending input, never acceptance. Retained decisions/blockers are history, not live status. Unmatched assignments and unavailable blocker scope remain explicit. Missing, stale, terminal and inaccessible evidence stays explicit as supported by its source. `test:CanvasExecutionProjection` | 2.1, 3.1 |
| REQ-5 | Report only directly attributable Podman status | Show container status only from an allowed live observation explicitly matching container and engine to the known run. `DockerImageId`, attempt exit, blocker, container name or default engine does not establish a running/stopped container or accepted progress. Otherwise show unavailable/unverified. `test:CanvasPodmanObservation` | 2.2, 3.1 |
| REQ-6 | Preserve workflow authority, source boundaries and snapshot freshness | View and navigation do not confirm, accept evidence, change criteria/checklist/decisions or start/resume work. Each view is a snapshot. A manual read-only refresh re-reads the selected existing sources and revalidates their plan/run bindings; no polling, subscription or telemetry state. Until refreshed, label data as unverified/possibly stale. On refresh failure retain only a visibly stale/unverified snapshot. A successful read does not prove source freshness beyond the owner's evidence. While the panel remains connected, change an owner source and verify the snapshot changes only after manual refresh. `test:CanvasReadOnlyBoundary` | 1.1, 1.2, 2.1, 2.2, 3.1 |
| REQ-7 | Pair every generated human-facing plan reference with its canonical six-character plan ID and readable slug (inherited from `0ebae0` REQ-9 / DEC-6) | Check representative generated references in conversation/handoff, logs, documentation and UI text include both, e.g. `0ebae0 — planning-execution-workflow`. ID-only, slug-only or shortened references fail. The ID is the plan ID, not a commit or digest. Machine identifiers, command arguments and dependency markers retain their exact existing formats; ID-only `/ci` input still resolves. Do not introduce an alias, schema or identity store. `test:CanvasHumanPlanReferences` | 1.1, 1.2, 2.1, 2.2, 3.1 |

### Focused proof budget

Proposed elapsed times include setup and waits for each check; measure them in the qualified
environment and report actuals. Reuse the same disposable plan/run fixture. No full suite is needed
for these criteria unless a focused failure warrants it.

| Check | Narrow evidence | Elapsed estimate |
|---|---|---:|
| Owner projection fixtures | Compare planning source records, verified/unverified baseline, structural vs checked acceptance, owner-bound assignment/step/slice, decision, affected blocker scope, unavailable mappings and missing/stale/terminal examples; assert no workflow mutations and canonical ID+slug references. | 60 s |
| Local App smoke | On a staged native install in a disposable worktree, discover/open, verify the planning view/RFC/diagram and ordinary `/cip` return, then change a known source while the panel stays connected. Verify manual refresh updates the snapshot and leaves owner records unchanged. | 2 min |
| Live observation path, if owner-qualified | Verify an explicitly matched live child/container observation; otherwise verify the view reports the unsupported/missing association and does not infer a container from image ID or status from history. | 1–2 min |

Ready-environment target: 4–5 minutes including shared fixture selection. Building an image or
provisioning an engine is not evidence for the view itself. If no prepared owner-matched live
observation exists, report that behavior unqualified; do not manufacture a probe. Justify any
proposed run above 10 minutes with the specific missing evidence and why no shorter check can
obtain it. A fixture cannot substitute for App rendering, native install, or real source matching.
