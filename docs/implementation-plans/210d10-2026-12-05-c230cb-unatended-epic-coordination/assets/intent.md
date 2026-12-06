# Intent

Confirmed planning context for the existing eighth epic child. On December 6, 2026,
the operator selected "Confirm plan only (Recommended)" for the revised plan/epic scope.
This confirms the planning baseline, not implementation or effect authority.

## Goal

Add the `/unatended` skill to run a plan or coordinate an epic while the operator is away,
using the current manual coordination workflow as the starting example. It sets up,
starts and coordinates sessions and subsessions, rather than requiring an already-running epic.

## Desired outcome

Take over reporting from child sessions, make decisions within delegated authority,
retain a reviewable decision log and monitor periodically. For an epic, keep two
ready plans in flight when eligible work exists. For a single plan, run that plan
unattended through existing /ci/autopilot, handling routine delegated decisions and
follow-through without repeated operator approval. After verified completion and with applicable
merge authority, merge finished work into `main`, synchronize other worktrees at
safe checkpoints, and, in epic mode, start the next ready plan. Blocked work should
not prevent unrelated admitted work within the selected plan/epic from progressing.

### Selected operator wording and confirmed interpretation

- Source/date: Direct operator request, December 5, 2026, in the coordinating
  conversation for `210d10 — skalary-workflow-follow-ups`.
- Operator wording (command spelling retained):

  > we will add plan to the epic for implementation of the /unatended skill

  Supplied example:

  > i switched you to autopilot copilot mode, you will be coordinating work on this epic, your goal is to lead it as far as possible without my interaction. i will be away for several hours. inform subsessions that you are taking over, that they should report to you, and you will make decisions for them and log them so i can review them later. monitor state of the subsessions periodically. we want to have 2 plans in flight at the same moment, so you will observe when running plans are finished, then merge them to main, merge main back to worktrees and run the next plan. if plan is blocked on something, you can run the next plan which is ready for execution.

- Confirmed scope: Add this planning child to the epic. No implementation or
  changed execution authority is granted by adding the scaffold.
- Selected policy, December 6, 2026, supplied in this planning assignment:
  **Confirm once per run**. Establish epic, concurrency, delegated decisions and
  explicit whether/when merge permission applies at each future run's start.
  Reuse existing explicit authorization without routine prompts. Runs may start
  without merge permission; this selection grants no merge permission now,
  globally or for current epic children. Child-specific human limits still control.
- Current scope clarification, December 6, 2026, relayed by parent session
  `b2d7a872-b9d0-4340-94a9-d9228e798b28` (summary, not a verbatim user quote):
  the small entry point sets up sessions AND subsessions, starts and coordinates
  them, and fits the existing software-factory concept.
- Direct operator revision at the final confirmation gate, December 6, 2026:

  > we want to use this for both epics and plans. so we need to cover them both by the skill. for epic, keep 2 plans in flight, for plan just run the plan in the unattended mode. we already have some of that in autopilot, but i still need to do lot of approving and manual steps there, thus this skill

- Confirmed target interpretation: accept either an epic or an individual plan.
  Epic mode keeps two eligible plans moving; plan mode drives only the selected plan.
  Reuse existing autopilot execution rather than duplicating it. Reduce routine
  delegated approval/coordination work; this does not remove explicit human-only
  checklist, material-intent, factory, provider or host permission gates.
- Confirmed interpretation: reuse/create a native epic coordinator and child plan
  sessions; delegate execution and slice subsessions to existing /ci. Two means
  eligible executing child plans, not a new per-plan worker limit. Reuse existing
  scheduling and integration owners. Factory compatibility is an explicit bounded
  handoff, not a second delivery engine or automatic factory-chain setup.
  For a plan, reuse the suitable current plan coordinator whenever possible instead
  of adding a wrapper session. /ci retains ownership of any slice subsessions.
- Historical reconciliation: the December 5 open-policy record is superseded by
  the supplied December 6 selection. Epic `210d10`, Goal and Decomposition notes
  item 8, remains this child's provenance; its stale open-policy sentence is
  historical context, not a veto. No epic/sibling records are rewritten here.

## Success signals

- In epic mode, children report to the coordinator; two
  eligible plans progress concurrently; a blocked plan is replaced by ready
  independent work; consequential decisions and their reasons are reviewable.
- A single-plan invocation runs only that plan; routine questions already answerable
  within the run agreement are handled without a user roundtrip. Genuine human/
  material gates are surfaced with the unresolved decision, not repeatedly re-asked.
- Completion is distinguished from idle activity. An authorized integration
  advances the intended main branch and synchronizes worktrees without discarding
  local changes or publishing unrelated work.
- Native scheduled visits resume the same coordinator without duplicate dispatch.
  The run agreement names cadence and stop condition. Stop monitoring when every
  remaining item needs operator action and no child is running.

## Non-goals

- Replacing `/ci`, changing existing child criteria, or treating logged decisions
  as permission to complete human-only steps.
- A new orchestration service, approval system, credential flow, or state store
  merely to reproduce behavior already available through host tools.
- Implementing a canvas, changing model routing, deployment, or issue closure.
- Repairing current epic children or the separate journal-lifecycle workstream;
  changing journal identity/acceptance semantics to force recovery.
- A generic scheduler, new persistent state format, provider adapter, automatic
  factory setup, production automation or live provider qualification.
- Claiming support without required session/observation/scheduling capabilities,
  or qualifying an App through fixture tests alone.

### Delegated discretion and deferred choices

- Authorized now: draft this existing plan, run its bounded planning review and
  request normal final confirmation. No implementation, install, worker launch,
  automation, provider writes, push or merge is authorized.
- Confirmed implementation discretion for a later admitted run: private guide layout, focused fixtures and
  native package wiring within the promised behavior. No new framework.
- Future run admission binds target kind/ID, repository/base, finish, epic concurrency
  (two by default; not applicable to a standalone plan), runtime, cadence/end condition, delegated decisions and
  integration/merge/publication permissions. Reuse applicable explicit grants;
  missing permissions remain withheld, not inferred.
- Resolve-or-stop: missing host capability/ownership, material criteria drift,
  missing/disputed acceptance, uncertain effects and conflicting factory chains
  stop affected work. Independent admitted work may continue; dependent work waits.
- Existing active coordination keeps its separately granted authority. This new
  plan neither expands that authority nor stops independent admitted child work.

## Definition of done

- For this visit: preserve the complete revised criteria and explicit final confirmation
  in the script-owned marker and a local Git planning baseline; do not start implementation.
- For implementation: the native skill, documentation and focused acceptance cover
  setup, takeover, scheduling, blockers, decisions, integration, safe resume and
  factory handoff. A separately authorized local App demonstration proves real host
  behavior; missing qualification remains an open human step.
