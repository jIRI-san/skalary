# Draft RFC: Planning and execution canvas

**Status:** Refined against the operator-confirmed child 3 source contract at baseline
`8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`. Confirmation establishes source-contract prose, not
implemented behavior or approval of this RFC/criteria. Host/distribution qualification and plan
confirmation remain pending.

## Outcome and proposed behavior

Use one discoverable panel with planning and execution views. Select a plan by authorized
workspace/root and canonical plan ID. Read its structural/checklist state using `Get-PlanState
-Json`, phase/step role and dependencies using `Get-PlanMetadata`, and show verification from a
current `Test-PlanCriteriaBaseline` result rather than displayed markers alone. Read captured
wording/interpretation from confined intent, planning decisions from `decisions.md`, and RFC/diagrams
from the existing design asset. Show pending questions only when captured by an existing owner
surface; do not synthesize open-question IDs or timestamps.

An execution view requires a known owner-supplied run/journal/issue handback; a plan does not select
its run. Present structural/planned checklist state separately from accepted progress, which comes
only from exact-source checked integrations. A known owner's record provides decisions, blockers,
run/writer/runtime and slice context. Matched live App/runtime observations add activity or
pending-input status, never acceptance. Retained issue handback/ordinary App logs are history, not
evidence of live state. Distinguish missing, stale, inaccessible and terminal information to the
extent the owner can establish it.

Show Podman status only when an allowed live observation explicitly matches the container to the
run and engine. An image ID or owner-reported attempt exit/blocker does not establish a live
container or accepted work. Otherwise show that status is unavailable/unverified.

Return a pending or revisited planning topic through the original live owner picker when available;
otherwise use normal `/cip` with the plan and decision/criterion reference. No return deep link,
generic decision ID, answer/edit transport or criteria side effect is implied. Every human-facing
plan reference uses canonical six-character ID plus readable slug. Keep `/cip` and `/ci` usable
without a canvas.

Each view is a snapshot of its existing sources. A manual **Refresh** re-reads only the selected,
authorized plan/run sources and revalidates their bindings. Do not infer source freshness when the
owner provides no freshness evidence. Until refreshed, label displayed data as a snapshot whose
freshness is unverified; on refresh failure, retain only a visibly stale/unverified snapshot. Do
not add polling, subscriptions, timestamps, or a persistent snapshot store.

## Components and boundaries

- **Copilot runtime and App:** discovery, open/focus, provider reconnect and renderer availability.
  The installed SDK supports a runtime-declared web canvas; the loaded plugin catalog proves the
  current App can discover and introspect one. `ready` describes the provider only.
- **Viewer:** read and render within the selected plan/run scope; on reconnect resolve again using
  the owner reference. Use transient panel state only for view behavior. Render plan and journal text
  as data; do not execute embedded content or give an iframe access to workflow operations.
- **Workflow and observation owners:** existing readers and owner-supplied records define what can
  be read and what it means. App agent status tooling is not a privileged iframe API. Podman
  client/engine availability and image identity are not a run/container association.

## Caller-visible interface changes

| Caller -> owner | Conceptual exchange and hidden complexity | Success / failure and candidate acceptance |
|---|---|---|
| Operator -> confined plan readers | Supply workspace/root and canonical plan ID; the current baseline checker verifies confirmation separately from metadata and displayed markers. Readers hide artifact resolution and parsing. | Correct plan and baseline status; unverified markers remain unverified. Human-readable references contain ID plus slug. REQ-1, REQ-7. |
| Viewer -> existing planning assets | Read captured wording/interpretation, actual decisions, any existing pending-question capture and RFC/diagram. Assets retain their current authority and draft/confirmed meaning. | No generic open point is created when no source record exists; no design is represented as approved without a verified baseline. REQ-2. |
| Operator -> known owner execution records | Select only a known owner-supplied journal or issue handback. Records bind the run/revision/writer/runtime/slices and history; the view does not discover a run from plan ID. | Structural checklist differs from exact-source accepted integration. Missing owner record means no selected run, not an idle run. REQ-4. |
| Viewer -> matched live host/runtime observations | Combine owner-matched observations for assigned children; activity/pending input augments but never replaces acceptance. The owner hides source matching and lifecycle semantics. | Show current activity only when matched; stale, missing, inaccessible and terminal records retain distinct source-backed meaning. REQ-4, REQ-6. |
| Viewer -> owner-approved Podman observation | Observe only if the existing owner evidence matches a live container and engine to the known run. | Show status only for an exact live match; image ID, exit, blocker, name or default engine cannot imply it. REQ-5. |
| Plan author -> original owner picker or ordinary `/cip` | Return to the live owner picker when available; otherwise route with plan and decision/criterion reference. | Correct existing workflow receives context. No deep link, answer/edit transport or confirmation bypass. REQ-3, REQ-6. |
| Operator -> selected owner sources via manual **Refresh** | Re-read the selected source set and revalidate its plan/run identity and assignments. The view owns no subscription or durable snapshot. | Changed owner facts appear only after a successful refresh. An error keeps prior content visibly stale/unverified; successful read claims only what its source proves. REQ-4, REQ-6. |

## Program flow

```mermaid
flowchart LR
    Plan["Root + canonical plan ID"] --> Readers["Existing plan readers + confined assets"]
    Readers --> View["Read-only App canvas"]
    Owner["Known run owner journal / issue handback"] -->|Run-bound records| View
    Live["Matched App/runtime observation"] -->|Activity, never acceptance| View
    Checked["Exact-source checked integrations"] -->|Accepted progress| View
    View -->|Picker when live; else normal /cip reference| Flow["Original owner conversation"]
    Flow --> Owner
```

## Tradeoffs and open choices

- The source contract identifies owners, not live canvas integration or App distribution. Qualify
  the native route and supported host before implementation; no consumer install fallback or
  cross-host promise is selected.
- Plan-only and journal-only views do not infer session/run identity. A linked live owner picker is
  preferred; without one, ordinary `/cip` reference is the confirmed fallback. It does not promise
  deep-link targeting or auto-populate a decision handler.
- Observation freshness and terminal meaning are limited to what each matched source provides.
  Manual refresh is the only requested in-panel update path; do not add polling, subscriptions,
  timestamps or a telemetry schema to compensate. Existing RFC diagrams are rendered from their
  source; no second design authority.
- Identity display is human-facing only: canonical six-character plan ID plus readable slug. Exact
  machine ID, CLI argument and dependency marker formats are preserved.

## Optional call stacks

The diagram shows ownership and evidence provenance; native provider calls remain a private
implementation choice. No caller-facing state schema or mutation API is proposed.
