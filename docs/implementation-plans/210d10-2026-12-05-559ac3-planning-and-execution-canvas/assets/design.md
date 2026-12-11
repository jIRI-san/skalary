# RFC: Planning and execution canvas

**Status:** December 10 scoped refresh confirmed by the operator. Original confirmation is
preserved in Git. The prerequisite is now delivered, while this canvas has no implementation.
Selected scope: local Windows Copilot App, one native plugin, read-only views and manual refresh.
Binding promises remain in requirements/decisions; this mutable RFC is explanatory context.

## Fit with current changes

The original separation of presentation from workflow authority still fits. Current sources now
document and exercise the prerequisite's draft/verified baseline, read-only journal/issue handback,
historical acceptance and missing-observation distinctions. Archive support means the view can show
historical plans without treating them as executable. `/unatended`, review layers and factory
handoffs remain their owners' concerns: the canvas displays existing selected facts, not their controls.

Three assumptions need updating: the prerequisite is no longer only a proposed sibling contract;
native plugin-owned canvases have a current marketplace example; agent-visible App tools still do
not establish extension access to live sessions or Podman. Preserve the unavailable path rather than
adding another producer or claiming a live integration.

## Planning estimates

**Rough implementation effort:** 16-28 hours, plus operator availability for native App qualification.
Assumes current PowerShell readers and fixtures can be reused, native extension discovery accepts
the normal plugin layout, and observations arrive through existing owner results. The work includes
one small provider/renderer, source adapters, focused proof and documentation. No prior plan-level
estimate existed. This is a planning estimate, not measured execution time.

**Complexity:** 7/10. Most rendering is local, but native resource closure, read-only owner transfers,
historical versus live semantics and reconnect behavior cross SDK and workflow boundaries. If native
packaging or an expected owner read is unavailable, the stop/reconfirmation condition applies;
the estimate is not permission to build replacement infrastructure.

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

Expose an actually supplied owner-conversation link when available so the operator can use its
original picker; otherwise show a copyable `/cip` command and plan/decision/criterion context.
The canvas does not invoke a picker, submit a message or answer a question. No invented return deep link,
generic decision ID, answer/edit transport or criteria side effect is implied. Every human-facing
plan reference uses canonical six-character ID plus readable slug. Keep `/cip` and `/ci` usable
without a canvas.

Each view is a snapshot of its existing sources. A manual **Refresh** re-reads only the selected,
authorized plan/run sources and revalidates their bindings. Do not infer source freshness when the
owner provides no freshness evidence. Until refreshed, label displayed data as a snapshot whose
freshness is unverified; on refresh failure, retain only a visibly stale/unverified snapshot. Do
not add polling, subscriptions, fabricated observation timestamps, or a persistent snapshot store.
Host observations supplied once cannot become live again merely because disk records refreshed.
On source selection change, clear the former plan/run data rather than retaining it under a new
heading. On reconnect, re-resolve the selected input; lost transient observations become unavailable.

## Native package and private read path

Use `plugins/planning-execution-canvas` with the existing Skalary manifest/inventory, plus
`com.github.copilot/extensions/planning-execution-canvas/extension.mjs`, an activation sidecar
and renderer assets. Current installed SDK docs support `schemaVersion: 1`,
`initialization: module`, canvases/actions and `ctx.session`/`ctx.workingDirectory`. These are
SDK metadata, not a workflow state schema. Resolve SDK imports through the host, not a new global
package installation. Inspect the SDK again at implementation; do not code against stale examples.

Use the native scaffolder in an explicitly disposable staging scope when implementing, then publish
the extension's source only in its plugin. Staging is not a consumer fallback or acceptance proof;
the normal installed plugin is qualified separately. Do not write a project/user extension mirror.
Canonical PowerShell adapters belong under `scripts/skalary`; bundle existing reader closures via
the publisher generator, or resolve an explicitly declared native companion at the admitted revision.
No hard-coded installed-cache path, import from the consumer's `scripts` directory or directory scan
to guess a companion. The smallest package/closure proof precedes expanding the renderer.

One thin adapter calls existing plan resolution, confinement, metadata and baseline functions with
bound arguments. Keep projection objects transient/private. Do not expose a general command runner,
shell text, arbitrary file URL, writer operation or new public workflow API through the renderer.
Bind the HTTP server to loopback; render Markdown/diagrams without executing embedded scripts/HTML,
external resource fetches or arbitrary links. Ordinary presentation buttons use the same read path.
Return explicit per-source errors and keep unrelated selected sections readable where their scopes
remain valid. Confinement/identity failure stops that read, not a success-shaped empty plan.

### Rough call and data sketches

```text
open({ root, planId, optional knownOwnerReference, optional ownerObservations })
  -> resolve confined selected plan via existing packaged readers
  -> read intent / decisions / RFC / Capture; verify protected criteria separately
  -> render { identity, criteriaStatus, planningContext, checklist, sourceErrors }

owner supplies existing read-only result for one exact plan/run/source
  -> validate selected identity and provenance; retain transient display fields
  -> show { historicalAcceptance, assignments, decisions, blockers, observedActivity }
     with unavailable sections where the existing owner cannot establish a fact

manual Refresh / provider rehydrate
  -> re-resolve input and re-read supported selected disk sources
  -> revalidate owner bindings; invalidate observations that cannot be re-observed
  -> render new snapshot or same-selection stale/error state
```

These shapes illustrate canvas input, not a second authority/schema or generic event-ingestion system.
An ordinary run uses its existing owner's read-only result; do not manufacture a journal handle or
call `Open-CiCoordinationJournal` to obtain one. A selected issue run can use the existing recorded
`Get-CiIssueHandback -OwnerRoot ... -PlanReference ... -RunId ... -RepositoryRoot ...` path.
The result's `RequiresCurrentEvidenceAndScopeReview` is respected: rehydrated acceptance is history,
not a substitute for the live owner's current exact-source acceptance/review.

No automatic native tool invocation is assumed from an iframe or SDK callback. An owner/agent may
explicitly pass an existing matched observation through a narrow read-only action. This refreshes
presentation only and cannot create approval or prove freshness beyond that supplied observation.
Positive projection cases are deterministic fixtures; real live matching remains visibly unqualified
unless an authorized live observation is actually supplied.

## Components and boundaries

- **Copilot runtime and App:** discovery, open/focus, provider reconnect and renderer availability.
  The current SDK and discovered marketplace plugin support this route. Skalary's package still needs
  installed qualification. `ready` describes the provider only.
- **Viewer:** read and render within the selected plan/run scope; on reconnect resolve again using
  the owner reference. Use transient panel state only for view behavior. Render plan and journal text
  as data; do not execute embedded content or give an iframe access to workflow operations.
- **Workflow and observation owners:** existing readers and owner-supplied records define what can
  be read and what it means. App agent status tooling is not a privileged iframe API. Podman
  client/engine availability and image identity are not a run/container association.

## Caller-visible interface changes

| Caller -> owner | Conceptual exchange and hidden complexity | Success / failure and candidate acceptance |
|---|---|---|
| Operator -> confined plan readers | Supply workspace/root and canonical plan ID; the current baseline checker verifies confirmation separately from metadata and displayed markers. Readers hide artifact resolution and parsing. | Draft or archived content remains readable with its explicit status. Wrong ID/confinement refuses the affected read. Human-readable references contain ID plus slug. REQ-1, REQ-7. |
| Viewer -> existing planning assets | Read captured wording/interpretation, actual decisions, resolved pending-question capture and RFC/diagram. Assets retain their authority and contextual meaning. | No pending record means no synthesized question. A verified baseline does not certify mutable RFC/capture prose; executable content is not run. REQ-2. |
| Operator -> known owner execution records | Select only a known owner-supplied read-only result or issue handback. Owners bind run/revision/writer/runtime/slices and history; the view does not discover a run or resume its writer. | Structural checklist differs from exact-source accepted integration. Missing owner record means no selected run, not an idle run. Recovered acceptance is historical, not current proof. REQ-4, DEC-7. |
| Viewer -> matched live host/runtime observations | Combine owner-matched observations for assigned children; activity/pending input augments but never replaces acceptance. The owner hides source matching and lifecycle semantics. | Show current activity only when matched; stale, missing, inaccessible and terminal records retain distinct source-backed meaning. REQ-4, REQ-6. |
| Viewer -> owner-approved Podman observation | Observe only if the existing owner evidence matches a live container and engine to the known run. | Show status only for an exact live match; image ID, exit, blocker, name or default engine cannot imply it. REQ-5. |
| Plan author -> original owner conversation or ordinary `/cip` | Expose a host-supplied link, or copyable plan/decision/criterion reference; the operator uses the existing picker or sends `/cip`. | No invented link or auto-submit. Missing/stale link leaves the copyable route; this does not claim delivery to a handler. REQ-3, REQ-6. |
| Operator -> selected owner sources via manual **Refresh** | Re-read the selected source set and revalidate its plan/run identity and assignments. The view owns no subscription or durable snapshot. | Changed owner facts appear only after a successful refresh. An error keeps prior content visibly stale/unverified; successful read claims only what its source proves. REQ-4, REQ-6. |
| Operator -> native plugin provider | Native client owns installation/enablement, SDK owns callbacks and reconnect. Provider hides loopback/rendering and packaged reader resolution. | Normal clean-consumer install opens the panel; disabled/unsupported provider leaves conversation intact, without another installation route. REQ-8, DEC-3. |

## Program flow

```mermaid
flowchart LR
    Plan["Root + canonical plan ID"] --> Readers["Existing plan readers + confined assets"]
    Readers --> View["Read-only App canvas"]
    Owner["Known run owner journal / issue handback"] -->|Run-bound records| View
    Live["Matched App/runtime observation"] -->|Activity, never acceptance| View
    Checked["Exact-source checked integrations"] -->|Accepted progress| View
    View -->|Supplied link or copyable /cip reference| Flow["Original owner conversation"]
    Flow --> Owner
```

## Tradeoffs and execution stops

- Native local App is the selected route. Step 1.1 proves the smallest packaged slice; step 3.2
  qualifies actual App rendering/install/reconnect. If a normal package cannot load, stop rather than
  broadening the repository manifest or introducing alternative distribution without a concrete need.
- Plan-only and journal-only views do not infer session/run identity. A linked live owner picker is
  preferred; without one, ordinary `/cip` reference is the confirmed fallback. It does not promise
  deep-link targeting or auto-populate a decision handler.
- Observation freshness and terminal meaning are limited to what each matched source provides.
  Manual refresh is the requested in-panel update path; an explicit owner action can supply a new
  existing observation, but no polling, subscriptions or telemetry schema is added. Existing RFC
  diagrams are rendered inertly from their source; no second design authority.
- Identity display is human-facing only: canonical six-character plan ID plus readable slug. Exact
  machine ID, CLI argument and dependency marker formats are preserved.

## Optional call stacks

The diagram shows ownership and evidence provenance; native provider calls remain a private
implementation choice. No caller-facing state schema or mutation API is proposed.
## Scoped follow-up: opening from the App

The UI's Open command may supply no input. The provider owns resolution from the runtime-supplied
working directory to the current worktree. Adapt the local inventory path to apply existing
confinement checks before enumerating the corpus or reading candidate metadata, including when
resolving a direct open. Distinguish inaccessible enumeration from an empty
`docs/implementation-plans`. Return ID-and-slug labels, not plan contents or run data. Even one
candidate requires a choice. The existing direct caller may still send `{root, planId}`; partial or
invalid explicit input must not fall through to inventory mode.

The in-panel selection sends only an inventory identity, never a path. The provider revalidates the
identity and containment before invoking the existing plan reader. No workspace, no candidates,
unsafe inventory, and removed or replaced selections have visible states and do not show a different
plan. Changing selection clears prior execution data; reconnect does not restore an in-panel choice
or owner transfer from a bare open. No alternate-folder search, file picker, run inference, or
workflow writes. The binding change is limited to REQ-1, REQ-8 and proposed DEC-9; REQ-6 and REQ-7
still apply.

Verify a true omitted-input App open in human step 3.2 and use the native fixture for omitted/empty
input, one or more candidates, explicit choice, missing workspace, linked corpus/candidate,
inaccessible inventory, stale selection and explicit root-and-ID opens. The Unicode writer repair
has no caller-visible boundary change:
the same decoded fields travel as ASCII-safe JSON from the hidden PowerShell reader.
