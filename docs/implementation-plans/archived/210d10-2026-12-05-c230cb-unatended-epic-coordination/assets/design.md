# Approved Design

Lightweight RFC confirmed with the revised plan/epic criteria on December 6, 2026.
Planning confirmation grants no implementation or external-effect authority.

## Outcome and proposed behavior

Invoke `/unatended` for an explicit plan or epic. The small native instruction entry point
establishes/reuses a once-per-run agreement, sets up or takes over coordinator/child
plan sessions, starts eligible work through /ci, then returns on notifications or
scheduled visits. Epic mode defaults to two executing plans; plan mode drives only the
selected plan through ordinary /ci/autopilot. It handles routine delegated approvals/
follow-through and reports consequential decisions and genuine blockers.

The earliest demonstration is one explicitly selected confirmed plan run unattended,
with existing coordinator reuse, delegated question handling and /ci handoff. Later slices add epic capacity, observation, evidence-
gated integration/refresh and factory handoff. The implementation is instruction-first;
focused tests and a separately authorized local App demonstration prove different things.

## Components and boundaries

| Owner | Responsibility | Exclusion |
|---|---|---|
| /unatended | Plan/epic routing, run agreement, delegated questions, session setup/takeover, epic capacity, observations | No worker engine, criteria editor, second journal or scheduler |
| /cip and native CEP discovery | Intent, confirmation, epic membership/dependency facts | A scaffold is not executable |
| Child /ci coordinator | Admission, slice subsessions, acceptance/review, journal and finalization | Outer messages cannot bypass its gates |
| Native app session/automation tools | Actual IDs, communication and wakeup lifecycle | No shell poller or transcript-based activity inference |
| Existing integration owner | Serial exact-result integration under authority | No busy/dirty refresh or synthetic acceptance |
| Factory-loop | Explicit setup, single chain/project, operation reconciliation, project-owned providers | No live merge/deploy promise or per-child duplicate chain |

Ordinary app /ci currently describes serial epic selection. `/unatended` adds a distinct
outer two-plan session coordinator; each child retains ordinary plan /ci. Do not call the
retained host-only epic wrapper or recursively coordinate from a slice. Update the short
cross-reference/contract so these routes are not contradictory. No change to /ci's
per-plan runtime/model selection or acceptance semantics is proposed.

## Caller-visible interface changes

### Operator -> /unatended -> native sessions (REQ-1 through REQ-5, REQ-12; DEC-1 through DEC-4, DEC-9)

Rough call shape: `/unatended <plan-or-epic-reference>` + explicit repository/base + run agreement
-> inspect coordinator/children/schedules -> reuse known IDs or create owned coordinator/
plan worktree -> ordinary `/ci <plan-id>` kickoff. This is a conversational shape, not
a new parser/schema. The skill hides host lookup/ownership choreography; native APIs stay.

Success for a plan: reuse its suitable current coordinator or create the required session,
drive that plan's ordinary /ci/autopilot, answer an already-delegated routine question and
continue admitted work without returning that question to the operator. No extra epic,
unrelated second plan or new per-plan worker limit.

Success for an epic: a session-less epic gains an identified coordinator and eligible plan sessions;
existing sessions switch reporting without duplicate kickoff. /ci manages slice subsessions.
Independent C replaces blocked A while B runs. One native schedule returns to the same
coordinator at admitted cadence.

Failure: missing capability, unconfirmed criteria, uncertain creation or unknown owner
withholds affected creation/start; report the missing fact, not an invented ID. Retain
successful creation receipts before kickoff/follow-up; inspect known sessions after an
uncertain response rather than blindly recreating.

Routine approvals: the coordinator reads the actual pending question/proposal and answers
or approves only within the run's delegation using existing host tools. Runtime selection,
permitted continuation and reversible implementation choices need not be repeatedly sent
to the user. A human-only step, changed material criterion, ambiguous grant or host-required
permission stays pending and is surfaced as a real blocker. The skill does not bypass
tool permission enforcement or change settings to suppress it.

Acceptance: focused native-package/refusal fixtures plus 4.1 actual App observations.

### Coordinator -> child /ci and integration owner (REQ-6 through REQ-8; DEC-5)

Rough data: child ID + actual session ID + worktree/base/full head + criteria identity +
admitted scope/finish + owner evidence refs -> inspect plan/journal/source through existing
helpers -> owner acceptance/finalization -> authorized integration -> safe idle refresh ->
fresh successor admission. Do not invent an epic-level acceptance object; existing owners
hide Git/journal complexity.

Success: A's exact source and required proof are accepted and integrated by the permitted
owner; its successor begins from the actual dependency result. Supported resume reuses
accepted work without duplicate dispatch/integration.

Failure: A is idle but incomplete, review/acceptance is missing, criteria changed, an old
dispatch lacks disposition, or target/source moved. Preserve facts and gates; a supported
owner rechecks or stops. Unknown activity reserves capacity. Known non-running blocked
work yields a slot without completion or clearing historical dispatch.

Local integration permission is distinct from remote main/PR merge and publication.
Absent permission leaves verified work ready but not integrated. Busy/dirty worktrees
are observed, not refreshed. Conflicts preserve both heads. A child at a human gate
cannot be called whole-plan complete because its AI work stopped.

Acceptance: local real-Git scenarios and existing owner-interface checks; no new recovery runtime.

### Coordinator -> existing factory owner (REQ-9; DEC-6)

Rough handoff: selected consumer + confirmed plan/criteria + accepted source/branch +
existing chain/operation refs + scoped permission -> native factory setup preview or
existing chain observation/resume. Session creation alone invokes no setup, chain or
provider effect.

Success: observe/reuse the selected chain and report its actual state. Two plans may
implement concurrently while one-chain/project serializes delivery. Live pre-merge
ready-for-human-merge stays a human gate, not merged/deployed. Only the existing owner
invokes finite deterministic factory ticks.

Failure: absent adapter/setup, another active chain, changed source/criteria, uncertain
operation identity or an unapproved effect. Hand back to the owner; do not duplicate a
chain, change policy or treat loopback as live proof. Desired setup uses that owner's
preview/apply gate at the future run, separate from session setup.

Acceptance: bounded scenarios using existing contracts/fixtures. New live providers,
deployments and artifact promotion are outside this child.

## Program flow

```mermaid
flowchart TD
    A[Explicit plan or epic and run agreement] --> B[Inspect or create/reuse sessions]
    B --> C[Reconcile activity, criteria, dependencies and authority]
    C --> T{Target kind}
    T -->|Plan| P[Drive selected plan through CI and autopilot]
    T -->|Epic| D[Start up to two eligible plans through CI]
    P --> E
    D --> E[Return on notification or scheduled visit]
    E --> C
    C --> F[Current supported completion and exact evidence]
    F --> G{Integration permission and owner gates?}
    G -->|Yes| H[Serial integration and safe idle refresh]
    H --> C
    G -->|No| I[Preserve ready work and human blocker]
    C --> J[No running child and all remaining work operator-blocked, or end reached]
    J --> K[Stop owned schedule and report incomplete or verified finish]
```

## Tradeoffs and open choices

- Simplicity first: skills orchestrate existing tools; fixtures are not a shipped
  scheduler. No general recovery layer, new schema or speculative sibling dependency.
- Cadence/end condition belongs to each future run agreement, not a product constant.
  Reuse applicable grants on re-entry; changed scope reopens only its affected gate.
- Factory setup is deliberately an explicit handoff to its existing owner, not automatic
  setup or adapter construction. This fits factory intent without extending live capability.
- Existing child decision logs (including `assets/unattended-decissions.md`) retain spelling/
  ownership; issue runs retain typed journal decisions. Cross-child choices stay in the
  coordinator conversation with criterion, rationale, consequence and authority source.
  No new common ledger; lost authority or unsupported new-process recovery stops visibly.
- Local discovery sees two of eight epic children. Parent-supplied bounded confirmed-intent
  summaries for 0ebae0 and aa2edd establish adjacent ownership, not delivered behavior.
  This child consumes current interfaces and does not repair their acceptance disputes.
- The revised plan/epic scope is confirmed. Later 4.1 local host qualification remains
  outstanding; the confirm-once policy is settled and is not asked again.
- Single-plan support is a direct operator revision, not a new worker engine or sibling.
  Reducing approval friction means delegating routine choices within explicit bounds,
  not guaranteeing zero human interaction when host permissions or real gates intervene.

## Optional call stacks

The flow and owner sketches are sufficient; no additional stack/schema is needed.
