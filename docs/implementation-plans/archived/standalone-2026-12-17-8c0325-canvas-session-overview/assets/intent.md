# Intent

## Goal

Give the coordinator one readable view of the current session, its subsessions and its agents
without opening each conversation or choosing a recorded execution run.

## Desired outcome

### Operator request summary and confirmed interpretation

- Source/date: Parent session overview conversation, 2026-12-17.
- Request summary: give the parent session one view of its coordinated child sessions and their progress.
- Canvas request: add a visual overview of parent and child session status, and replace text-heavy agent expanders with more readable cards.
- Confirmed placement: "Show status on open". The status area appears before a plan is selected
  and remains available when viewing a plan. Selecting a plan or run is not needed to see status.
- Confirmed interpretation: Show current App activity and visible coordinated
  descendants in the same canvas. Make state and attention visible without opening anything.
  Replace the existing viewing-session and runtime-agent wall of text with short cards; compact
  grouped rows are acceptable if the same information is visible. Keep long results on demand.
- Needed outcome: The parent can distinguish working, needs input and idle at a glance and see
  changes on refresh. Reuse existing auto-refresh rather than promising push or a new timing SLA.
- Confirmed planner-added precision: follow only intact App coordination relationships, order
  attention first, show freshness separately from plan data, and verify in the native App.
- December 17 final confirmation: the operator approved the plan and assigned Must to REQ-1, REQ-2 and REQ-3.
  All three outcomes are required, with the compact-row alternative for REQ-3 preserving the
  same outcome. This confirms the local plan criteria, not implementation or a permission grant.

## Success signals

- Open from a parent with no selected plan; spot a working child and one waiting for input.
- Refresh after the test question is withdrawn and see it clear without treating idle as done.
- See a visible nested child under its coordinator, and distinguish no children from unknown.
- Read session and agent summaries with details closed; inspect longer output when needed.

## Non-goals

- Monitoring unrelated or detached sessions, reading transcripts, showing pending question text,
  navigating or answering on behalf of the operator, or adding any workflow controls.
- Redesigning the plan, artifact reader, recorded-run journal or checklist/acceptance view.
- Reconstructing missing lineage or billing; new telemetry, state store, push transport, or
  cross-host support.

### Delegated discretion and deferred choices

- Use the existing canvas layout, theme and controls; exact card grid, density and styling are
  delegated within the readability and data-meaning criteria.
- Opening App deep links from the iframe is deferred. The live probe established link metadata,
  not navigation support, and navigation is not needed to monitor status.
- If an offered tool cannot supply scoped ancestry or status safely, stop affected work for
  scoped reconfirmation; preserve the independent plan/run viewer.

## Definition of done

Focused provider/render evidence and a native App walkthrough show current-session monitoring
and readable agent summaries without changing any planning/execution owner state. Planning
confirmation does not authorize implementation, installation, publication or merge.
