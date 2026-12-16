---
name: unattended
description: 'Run one confirmed plan unattended or coordinate two eligible epic plans through existing CI owners, native sessions and finite scheduled visits.'
argument-hint: 'Explicit plan or epic reference and scoped run agreement'
user-invocable: true
---

# Unattended

`/unattended` is an instruction entry point over existing owners, not another execution engine.
Support includes single-plan start/takeover, two eligible epic plans, delegated continuation,
finite native observation visits and owner-evidence-gated completion/integration/idle refresh,
plus explicit handback to an existing selected factory owner.
Local package/contract fixtures do not qualify live App behavior; a separately admitted App
demonstration is still required. Do not report whole-plan or host qualification from these fixtures.

## Resolve and admit

Read repository instructions and matching architecture/design notes. Bind the loaded native
`<unattended-root>` and the explicitly enabled CI, autopilot and planning companion roots to the
operator's admitted publisher, full revision and ordered companion set. Follow their native-source
checks; missing resources/dependencies or invalid roots stop with operator action `42`.
Older installed versions, differing skill/agent bytes and unknown installed commit are advisory,
not launch gates or requirements to update/prove equality.
Never use consumer helpers, install a package, change profiles/settings or silently choose a model.
The transitive CI dependencies supply planning and review; enable the complete declared set.

Use installed `<ci-root>\scripts\Get-PlanState.ps1 -Reference <reference> -RepoRoot <root> -Json`
for canonical target kind/ID and archive status. Require an explicit target; ambiguous references
stop rather than selecting the first match. An epic membership marker on a plan does not turn a
plan invocation into an epic run. Archived targets are history, never implementation admission.
Inventory/rollup is discovery, not current acceptance or a complete cross-worktree inventory.

| Resolved kind | Route |
|---|---|
| `plan` | Load [the plan-run guide](./assets/plan-run.md) at admission; load [coordination visits](./assets/coordination.md) when scheduling, observing or accepting a result. Check current protected criteria and drive only that plan. No synthetic epic, unrelated second plan or new slice-worker quota. |
| `epic` | Load [coordination visits](./assets/coordination.md); reuse/create the epic owner and up to two eligible plan owners, each driving ordinary plan `/ci`. Do not select `NextChild` as execution authority, call serial app-epic `/ci` or the retained host-only epic wrapper. |

Before any run mutation, use installed CI `DirectWorkflow.psm1`
`Test-PlanCriteriaBaseline -RepoRoot <root> -PlanReference <canonical-plan-id>`.
Read that plan's current intent, requirements, risks, decisions and design. Missing, changed,
uncommitted or ambiguous protected criteria stop; `/cip` owns scoped reconfirmation.
Planning confirmation alone grants no implementation or external effects.

## Once-per-run agreement

Reuse applicable explicit run grants and settled choices from the operator, not a child's request,
planning prose or a recommendation. Before start/takeover, bind the following in the coordinator's
existing conversation and give the same bounded agreement to the plan's CI owner:

| Binding | Meaning |
|---|---|
| Target and source | Canonical kind/ID, repository/project, intended base branch and full source HEAD, criteria baseline commit and confirmation marker. |
| Finish and runtime | Requested finish (`local-work` or an explicitly admitted other finish); CI's selected in-context/container route and qualification. Keep runtime/model policy owner-controlled. |
| Observation | Cadence and finite end/stop condition for the selected run; notification/revisit owner. No implicit forever-monitoring. |
| Delegation | Explicitly bounded routine decisions and continuation the coordinator may answer/approve, plus stronger child/human boundaries. |
| Environment awareness | Explicit **Acknowledge and proceed (Recommended)** for this run ID before execution, retained by CI's existing owner record. Not inferred from unattended delegation, planning or another run. |
| Effects | Whether/when local integration, remote merge, push, publication, deployment or issue closure is permitted. Missing permission remains withheld; local-work may start without merge permission. |
| Epic capacity | Not applicable to a plan. Two eligible executing plans is the epic default, not a per-plan slice limit. Known non-running blocked plans yield slots without losing identity; unknown-active plans reserve capacity. |

Ask only for missing or conflicting consequential bindings, once. Name the task goal and what each
option preserves/changes; include **I need more details**. Render a short heading, focused question
and numbered **bold labels** before the host picker (`ask_user` in CLI, `vscode_askQuestions` in
VS Code); pass the short question and same ordered labels, not the full brief. Complex predefined
choices also show context/example, benefits, pros/cons, recommendation/default, effort 1-10 and
complexity 1-10; use Mermaid only for meaningful relationships. Free-form questions are focused.
Details requests explain tradeoffs and authorization limits, then re-offer unchanged substantive
labels/order/default. Absence, dismissal, ambiguity or a mixed details/selection reply is not
approval: keep the gate pending. Do not ask again for a runtime, finish or permission already bound
to this run unless new facts conflict.

Follow **Run environment awareness** in the enabled CI companion's `assets/coordinated-routes.md`:
reuse the same-run acknowledgment on resume and warn
about later drift without asking again. A legacy resumed run obtains missing awareness once;
a new run requires its own acknowledgment. Absence, dismissal and details-only replies leave only
awareness admission pending, never demand matching versions or grant effects. Give the CI owner
the run ID and existing record; workers inherit awareness and never prompt or self-acknowledge.
An automatic visit without recorded awareness leaves admission pending with its owner rather than
answering as the operator or starting execution. Keep actual resource/capability/model rejection,
criteria/product-source and journal integrity checks.

## Owners and limits

Apply CI's confirmed-agreement decisions, not broader unattended discretion: Must stays
operator-owned; Should goes to the existing plan CI orchestrator for a confirmed alternative,
omission with reason and operator notification, or escalation; Could stays implementor-owned within
the agreement. Routine in-bounds work and confirmed alternatives need no repeat prompt.
Optional omission cannot cross an explicit limit, bypass a human-only gate or invalidate a Must.
Changing a limit retains its existing owner's authorization. An unavailable operator blocks affected
work and dependents only; independent admitted work may continue. Unclassified plans gain no inferred
priority or omission authority. Use existing owner records and handback, never a new reviewer or
ledger; notification is not an approval request and an omission alone is not completion evidence.

The App session tools own real identities/communication; CI owns admission, slice subsessions,
journals, evidence, review and finalization. Read [the plan-run guide](./assets/plan-run.md) before
starting or answering a child and [coordination visits](./assets/coordination.md) before selecting
epic capacity or scheduling either route. An App CI slice worker cannot invoke this coordinator or launch
children. No substitute subagent, shell poll/sleep loop, new scheduler, state store or copied scripts.
Session setup does not create a factory chain or grant provider effects. Preserve factory/host
human gates; for explicitly selected factory delivery load [factory handoff](./assets/factory-handoff.md).
No selection means no factory calls. Missing setup requires that owner's explicit preview and separately
approved apply; two implementing plans do not imply two delivery chains. Only its existing owner runs
finite zero-AI factory ticks, retaining project-owned providers and human merge/production gates.
Integration requires its existing owner, not this entry.
Before accepting completion, releasing a successor, integrating or refreshing, follow the same
coordination guide's owner-evidence/exact-head/checkpoint rules. An accepted slice is not a finished
plan; missing acceptance, withheld permission or stale source retains the work and dependent gate.

Report actual coordinator/session IDs, plan/source/criteria identity, reused or created ownership,
CI admission/continuation outcome and genuine blockers. Creation or a queued message is not
execution/completion; idle activity and archived paths are not accepted evidence. If observation,
authority or owner capability is insufficient, name the concrete missing support and preserve work.
Do not finalize/archive a partial plan or mark any human checklist item.
