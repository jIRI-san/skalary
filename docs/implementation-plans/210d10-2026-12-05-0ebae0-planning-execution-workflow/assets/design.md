# Draft Design

Status: operator-confirmed design context; not a canvas implementation. See
[requirements](requirements.md) and [decisions](decisions.md).

## Outcome and proposed behavior

Start with one usable handoff: in disposable local Git, inspect a confirmed plan's standalone
review patch and a subsequent code-only review delta from the established plan base. Then cover
resumable follow-ups, practical estimates, observable progress, focused proof and scoped recovery.
Implementation estimate: **3–7 hours** for instructions, existing fixture extensions and related
docs, assuming no new provider, runtime or reader. **Complexity: 5/10** because planning and
execution routes have different owners, visibility and immutable boundaries.

## Existing behavior and evidenced gaps

| Area | Retain | Gap to address |
|---|---|---|
| Plan review | `/cip` commits confirmed criteria before `/ci`; single implementation PR and opt-in vertical review layers already exist. | The planning handoff has no separate plan-only publication contract, diff boundaries or refusal for a mixed requested review. |
| Planning follow-up | `intent.md` separates wording and interpretation; `decisions.md` holds confirmed choices. The decision protocol already preserves a pending gate after a details request. `PlanState.psm1` knows optional `Capture` at `assets/logs/capture.md`. | No current CIP instruction says what durable, bounded follow-up to leave for a later visit or where a material pending/clarified point belongs. |
| Estimates | Existing complex-choice briefs carry 1–10 effort and complexity. Plan steps have S/M/L estimates and phase points. | No plan-level effort/complexity pair in the current RFC scaffold or final handoff; do not repeat existing per-choice scoring or invent phase metrics. |
| Execution follow-up and infeasibility | `/ci` already refuses material intent changes, returns `42`, and requires scoped CIP reconfirmation. App keeps `assets/unattended-decissions.md`; issue admission records typed owner-journal decisions and scoped blockers. The opted-in local intent runner can withhold a batch. | The general handback does not consistently name failed approach/evidence, affected dependencies and accepted vs. salvageable work, or what contextual follow-up to capture on other routes. No new blocking or admission mechanism is needed. |
| Progress | Existing observation/redirect/replacement limits and owner acceptance already distinguish activity from proof; App sessions and native subagents are different resources. | No cross-route authoring guidance says which observed transitions warrant a brief outward update or what to report during an opaque call. |
| Validation | `Invoke-DirectEvidence` checks current typed results. Focused scripts have a 30-second target and 60-second timeout; broad/premium runs remain separate. | No plan/run handoff convention maps each acceptance to the smallest available check and accounts for total elapsed setup/waits and a necessary long-proof exception. |

The paths and behavior above are supported by [local references](references.md), not a claim of
live host/provider qualification. Update the owning guidance first; exercise existing code paths
with focused evidence rather than adding an enforcement mechanism.

## Components and boundaries

The existing `/cip` owner writes confirmed plan assets and the Git marker; the existing `/ci`
owner reads those criteria and owns current execution proof and accepted progress. Existing
publisher authorization remains separate. Existing conversation references identify the plan for
the operator; machine arguments and dependency markers remain canonical machine values.

The canvas is read-only and receives no authority from these prose conventions. It consumes the
selected plan/root and owner-supplied run/host observations where available. No caller-visible
service, schema, registry or approval boundary is proposed.

## Caller-visible interface changes

| Caller -> owner | Rough flow and success | Failure, guard and owner responsibilities |
|---|---|---|
| Operator -> `/cip` and separately authorized publisher (REQ-1, DEC-1) | Requested plan publication takes selected plan ID and actual base/head; shows only its plan directory and planning assets. The next implementation diff uses a base with that plan already present, without replaying the initial plan delta; normal `/ci` checklist/progress may still change. | Mixed plan/product or execution progress, changed or unprovable base/head: identify mismatch, no publication. Owner handles local diff comparison and rechecks before any separately authorized effect. No new remote gate, history repair, stack, or provider rules. |
| Returning operator -> original `/cip` or `/ci` owner (REQ-2, REQ-4, REQ-5, DEC-2) | Read the selected plan and, if relevant, known run. A concise follow-up gives context/evidence, affected ID, pending or settled outcome, and next owner/action. A recovery handback identifies what is accepted versus usable only for recovery. The owner chooses the existing storage route. | Details/non-response leaves the gate untouched. Evidence outside confirmed criteria/discretion pauses affected steps and dependents; return to scoped `/cip` with an explicit stop. Unknown or sensitive detail is withheld, not copied into protected assets or evidence. |
| Operator observing a workflow -> coordinating `/cip` or `/ci` (REQ-3, REQ-6, REQ-7, DEC-3/4) | See a draft estimate; during a run, coalesced observation plus next action, followed by a small evidence selection and actual elapsed time. For example: "2.1 reported the named check failed; 2.2 remains eligible and the owner is checking retained work." | Unchanged activity is quiet; opaque internal state is marked unavailable. Preserve role/wait/timeouts and required evidence. Owner reports a necessary long selection or incomplete proof; timing does not grant acceptance. |
| Canvas -> matched plan and current owner observation, read-only (REQ-8/9, DEC-5/6) | Given an already selected workspace/plan and optional known run, show confined plan content and matched observed events. Distinguish planned, marked, accepted and historical facts. Every displayed human-facing plan reference includes canonical plan ID plus readable slug. | Missing/mismatched data stay unavailable or stale; neither repo text nor UI actions authorize a decision. Confirmation, run checks, correlation, acceptance and decisions stay with existing owners, not the view. Machine IDs, arguments and dependency markers are unchanged. |

## Canvas read contract (draft)

This describes available inputs, not a new payload. Read only the selected plan/root and already
known run from the host/owner. A plan ID alone does not identify a workspace or a run.

| Area | Exists today and precedence | Proposed change or unavailable |
|---|---|---|
| Plan identity and confirmation | `Get-PlanState.ps1 -Reference <id> -RepoRoot <root> -Json` exposes `PlanId`, path, archive flag, `Markers` (epic, stage, confirmation, depends-on), `PlanningContext`, `Admission`, `Progress`, and `NextStep`. `Test-PlanCriteriaBaseline` is the separate Git check for unique `BaselineCommit` and `Marker` with protected asset matches. The owner supplies the result for the selected source. | Human-facing generated references show the canonical six-character `PlanId` and readable slug together (REQ-9/DEC-6). This display does not change `PlanId`, route arguments or persisted marker formats. A pending marker is draft; a present marker or `PlanningContext.IsConfirmed` is not proof of Git baseline. Treat legacy structural status and an unavailable baseline as unverified, not approval. |
| Intent, decisions, open points and design | Confined `assets/intent.md` preserves wording vs. interpretation; `assets/decisions.md` contains planning records; `assets/design.md` is the linked RFC. `Get-PlanMetadata`/`Resolve-PlanSection` expose canonical records; use `Resolve-PlanAssetPath`/`Open-ConfinedPlanFile` for allowed text. The Git baseline governs effective protected choices; RFC/other notes are context. | Proposed: make material open/settled follow-ups visible in existing assets or the optional capture surface, using prose and existing `REQ`/`DEC`/step refs. There is no general open-point parser, stable question ID, status field or canonical timestamp. |
| Phases, steps and proof | `Get-PlanMetadata` supplies `PhaseSteps` and `Steps` (ID, phase, status, role and explicit `After`); markers expose plan dependencies. `Progress` is a checklist projection. `Get-PlanExecutionWave` considers supplied active IDs/write scope; it is not live worker discovery. The coordinator's checked exact accepted refs and recorded integrations outrank worker boxes, Git churn or idle. | No new progress store. Display marked and owner-accepted separately; if exact acceptance is unavailable, do not infer it from the checklist or from runtime state. |
| Run identity, assignments and autonomy | Known journal `assets/coordination-<run-id>.jsonl`: scope by owner, `PlanId`, `CriteriaCommit`, `Marker`, `RunId`, `WriterId`, runtime identity and declared repo bases/slices. `Read-CiCoordinationJournal -ReadOnly` takes an existing owner-supplied journal handle; issue runs also have read-only `Get-CiIssueHandback` for a known owner/plan/run. Declared slices map `Id`/`StepId`/repo/dependencies. Dispatch events may refer to an exact session; the owner's App `get_session`/`get_sessions_status` observations report matched activity or pending input. Non-issue App decisions use `assets/unattended-decissions.md`; issue handback exposes typed decisions and blockers. | Proposed: more explicit handback context/brief updates, not new events, APIs or formats. No mapping from plan alone to sessions; delegated subagent detail exists only as the owner observes it. Handback blockers can include historical events, not necessarily current waits. |
| Container and terminal | For admitted Podman runs the journal records `Identity.Runtime` and `Identity.DockerImageId`; known host invocation/recovery provides run/attempt, actual owned runtime observation, exact exit, blocker and `Accepted = false` when stopped. Verified return/recorded terminal outcome and archive explicitly describe past facts; journal/reports alone are not current review authority. | A journal image ID is not a live container ID/status. An unobserved container, missing blocker, or stale assignment stays unavailable/stale. No container inventory, age heuristic or guessed live state; a known terminal/archived run is historical, not resumable from the view. |
| Return to a decision | A still-pending live host question stays in its original owner session/picker under existing permissions. Its live request identity is not a durable handle from plan text. Use an owner session link only when supplied by the host. Otherwise refer to plan ID plus the existing decision/criterion or question wording in normal `/cip` conversation; reconsider a confirmed promise via scoped `/cip` and its Git baseline. | No generic deep link, resumable question identifier for disk notes, answer/edit transport, response replay or approval path. A historical question/event does not recreate a picker. |

For disagreement, first match the selected workspace/plan and, when present, recorded criteria
commit/marker, run and exact source/assignment. Show draft plan content as draft; verify Git before
claiming effective confirmation; use the run owner's checked acceptance for accepted work and
native observation only for matching live activity. Do not present mismatched sources as one
current state. If an observation is missing, stale or opaque, label it; do not turn unknown into
idle, waiting, clean evidence or operator action.

## Program flow

```mermaid
flowchart TD
    Operator -->|plan reference: ID + slug| CIP["/cip: existing plan owner"]
    CIP -->|confirmed criteria + Git baseline| Plan["plan assets and Git"]
    Operator -->|explicit plan publication request only| Publisher["existing authorized publisher"]
    Plan -->|plan-only diff| Publisher
    Plan -->|ID-only input remains valid| CI["/ci: existing execution owner"]
    CI -->|current proof, accepted refs, bounded run context| View["read-only canvas consumer"]
    View -->|open question: original conversation| Operator
    CI -->|material scope change| CIP
```

`/cip` records material context in existing assets, estimates and proof, and follows its normal
review and confirmation. A separately authorized plan publication uses its isolated review diff
only on explicit request; implementation admission stays unchanged. `/ci` verifies the Git
baseline, proceeds within scope and reports from observable points. If an approach is infeasible,
record evidence, affected steps and reusable work. Try an alternative only when outcome, acceptance,
interface and authority still match; otherwise use the existing affected-step stop and scoped
planning route. The view reads selected-plan and known owner context, or reports what is missing;
it never writes state.

## Tradeoffs and bounded discretion

- DEC-1 selects request-triggered plan publication, not a new approval gate. Planning handoff
  stays local by default. Unresolved actual base/head stops publication only.
- DEC-6 requires an ID-plus-slug pair in generated human-facing references only. Existing machine
  identities and ID-only `/ci` arguments remain unchanged.
- DEC-2 through DEC-6 are operator-confirmed. Prefer concise human-readable guidance over new
  orchestration, log/consent schema or projection store. Reuse existing records; only add behavior
  for an evidenced gap. The canvas child alone owns presentation/interaction.
- Proof targets in the checklist add to **255 seconds**, leaving **45 seconds** for common
  setup/waits under a five-minute budget. These are estimates, not observations. Select separate
  narrow checks under existing supervision if needed; report the actual total including setup/waits.
  Beyond ten elapsed minutes name the criterion and why no shorter proof suffices; keep separate
  live/provider qualification out of scope.

## Optional call stacks

The three owner flows above are sufficient; no new call stack is proposed.
