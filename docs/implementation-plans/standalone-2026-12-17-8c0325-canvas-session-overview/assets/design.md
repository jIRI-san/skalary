# Design / RFC

## Outcome and proposed behavior

Add a **Session overview** to the existing Planning and execution canvas, visible on open
beside the plan picker and with any selected plan. Use small cards or compact grouped rows.
The viewing session has a status summary. App children follow their coordinator, with
attention visible before working or idle status. Runtime agents and configured usage remain
separately labeled. A long result or error detail stays in its own disclosure instead of
requiring the whole agent section to be opened first.

Example: a parent card with its reported credits, a child card marked **Needs input**, a second
marked **Working · 35s**, and a runtime-agent card whose model and latest activity are visible
with its longer result closed. The selected plan's checklist remains a separate section.

## Components and boundaries

- The existing provider samples app-owned status and existing runtime observations, using the
  hosting session's SDK context. The scaled-down view model is transient and panel-owned.
- The renderer displays scoped status and task cards; plan and journal facts stay with the
  existing confined readers and are never inferred from live activity.

## Caller-visible interface changes

| Caller and owner | Sketch | Success and failure | Binding acceptance |
|---|---|---|---|
| App canvas provider -> host's offered `get_sessions_status` via `ctx.session.rpc.tools.execute` | `{}` -> session rows with App ID, coordinating parent ID, state, attention and optional busy seconds. The provider owns a small, transient projection rooted at `ctx.session.sessionId`. | Open/refresh discovers matching rows without a run or pre-supplied child IDs. Use one snapshot; validate identities and ancestry before reducing fields. No offered tool, permission refusal, timeout, malformed result or unverified parent leaves availability explicit. Never expose raw rows or prompts. | REQ-1, REQ-2; DEC-1, DEC-2 |
| Panel open/refresh -> existing provider and renderer | Existing bare or explicit open input and private refresh route; separate transient session and plan/run results on the returned page. | Bare open shows the session overview and still requires explicit plan selection. Failure of either read does not make the other appear empty or stale. Reconnect starts with a fresh observation, not a carried-over claim. | REQ-1, REQ-2; DEC-2, DEC-3 |
| Viewer -> existing runtime observation and renderer | Viewing-session metrics/activity and runtime tasks feed distinct cards; configured-agent totals remain scoped to the viewer. | Status and supported summary data are visible by default. Longer output stays accessible and escaped; missing data is labeled, not invented. Existing journal/rendering/owner behavior stays intact. | REQ-3; DEC-1, DEC-4 |

No new public schema, action, route, host permission or provider dependency. The observation
adapter hides SDK result decoding, lineage validation and safe status projection. Reuse the
per-panel bounded reads, only the offered App capability, and existing plan/run owner adapters.

## Program flow

```mermaid
flowchart LR
    A[Canvas open or refresh] --> B[App status and current runtime observations]
    A --> C[Existing inventory or selected plan and run]
    B --> D[Scoped status and agent cards]
    C --> E[Plan and recorded execution]
    D --> F[One canvas]
    E --> F
```

## Tradeoffs and limits

- Reuse snapshots and the existing auto-refresh controls rather than adding push. One App
  snapshot can include unrelated work; filter at the provider before rendering or counting.
  Traverse only known coordination chains from the parent, so missing ancestors can reduce
  coverage. No separate child status or credit probes are needed for the hierarchy.
- Avoid duplicating runtime observation work to render the same viewing-session data twice.
  Keep journal-bound worker detail reads unchanged unless reuse is exact-source equivalent.
- App deep links, prompts and full raw diagnostics are not needed for this outcome. The
  current document reader remains inert and admission/acceptance remain with the workflow.
- The temporary parent-canvas probe verified the local status API with direct children.
  Nested visibility, packaged rendering, refresh failure handling and the new UI are not
  qualified by that probe.

## Planning estimates

**Rough implementation effort:** 4-7 hours, assuming the existing provider, renderer, packaged
fixture and native App installation route can be reused. Includes a focused App walkthrough;
excludes waiting for operator availability or a new host capability.

**Complexity:** 5/10. The host read already worked; the main uncertainty is separating plan and
status refresh lifetimes and preserving the visible hierarchy through partial or changing data.

The flow diagram is sufficient; no additional call stack or storage design is needed.
