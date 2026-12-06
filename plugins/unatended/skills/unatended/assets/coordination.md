# Capacity and finite coordination visits

Use the bound run agreement, actual native owner IDs and current installed CI/planning helpers.
This is instruction-only choreography, not a scheduler, acceptance engine or recovery store.
Each notification or scheduled wake performs one finite visit and returns. Never execute this
guide from an App CI slice worker; only the admitted plan/epic coordinator owns these actions.

## Reconcile owners before capacity

For a plan, retain only the selected canonical plan and its suitable CI coordinator; use
[plan-session setup](./plan-run.md) without a wrapper or synthetic epic. CI may advance
independent admitted slices while a human/dependent slice waits. The two-plan quota never applies
to slice workers; do not select an unrelated plan to fill a slot.

For an epic, inspect native discovery/status, this session and known epic/plan owners before
creation. Prefer the suitable current epic coordinator. Otherwise reuse a coordinated matching
owner or create only the required native coordinator under explicit session-start authority,
record its receipt, then inspect exact project, target, base/source, agreement and settings.
Do not send a message to self. Unknown creation/takeover or an uncoordinated existing owner stops
the affected route with `42`; never create a competing owner or blindly repeat a kickoff.

Read installed CI `Get-PlanState.ps1` / `PlanState.psm1` `Get-EpicRollup` for current membership and
dependency facts. Local rollup is not a full cross-worktree inventory, current acceptance or
dispatch permission. Do not use `NextChild`, a first human `NextStep`, checklist completion or
archive existence to decide execution readiness. Inspect each known plan CI owner and its slice
sessions using actual IDs and supported CI reconciliation. A child at a human gate may still
have independent admitted AI work; only its CI owner selects that wave.

Maintain the canonical plan ID -> existing CI owner/session, branch/full head, criteria/run and
actual dispatch/evidence references in this coordinator's existing conversation. CI journals stay
with their sole plan owner. Takeover sends only changed reporting/delegation information to
coordinated owners, not another kickoff or an interruption of active work.
One coordinator per plan and one integration writer per branch: plan CI owners use their own
isolated branches; they cannot concurrently write a shared epic/main integration branch.
Conflicting or inaccessible owners stop affected dispatch; retain independently admitted work.

## Epic executable slots

Default to at most two eligible executing plans, not two total retained sessions or two slices.
Before any candidate start, its CI owner repeats `Test-PlanCriteriaBaseline`, loads protected
criteria and checks current source, required completed/integrated prerequisites, run delegation
and non-conflicting writers. Discovery of an unconfirmed plan does not admit `/cip` or execution.
Never infer integration or waive a stronger child gate to make a candidate eligible.

| Observed plan | Capacity and action |
|---|---|
| Known running plan or CI slice | Reserve one slot for that plan. Observe its existing owner; no duplicate start. |
| Unknown-active, missing/inaccessible activity, or unreconciled dispatch with unknown activity/effects | Reserve one slot until supported owner reconciliation. This includes uncertain creation effects; idle, timeout, absent message or elapsed time cannot release it. |
| Known non-running plan, no running/unknown slices, and CI confirms only operator-blocked work remains, even with historical dispatch still active | Yield its executable slot, retaining plan/session/run identity, unfinished source, pending gates and dispatch history. Historical dispatch stays active until a supported disposition; yielding is not completion, refusal or abandonment. |
| Independently eligible ready plan, with a free slot | Reuse/create its one CI owner through plan-session setup; start ordinary `/ci <plan-id>` once under its agreement. Record and inspect actual receipt/source before claiming execution. |
| Unconfirmed plan, unmet prerequisite, missing source/authority, or conflicting writer | Withhold start and report the specific gate. Do not use it as replacement work. |

Example at one epic visit (owner facts must be observed, not inferred):

| Plan | Current owner facts | Visit disposition |
|---|---|---|
| A | Confirmed; human-blocked; no running/unknown slices; historical dispatch still active | Retain A's owner and gate; yield its executable slot without clearing dispatch history. |
| B | Confirmed; running under its CI owner | Keep B in one slot; do not message unchanged work. |
| C | Confirmed; independent; ready source/authority/writer | Admit C through its CI owner into the free slot. |
| D | Unconfirmed, even if rollup calls it unblocked | Withhold D until its separate planning confirmation/admission. |
| E | Depends on A; A is not accepted/integrated complete | Withhold E; a yielded slot does not release dependencies. |

If A becomes unknown-active while B runs, A and B reserve both slots and C waits.
When a blocked A becomes ready while B and C occupy both slots, retain A's same owner and wait;
do not preempt B/C or create a third executing plan. Reconcile capacity before every start,
including a notification/resume, not once at initial setup.

## Native wakeups, no polling loop

Reuse the run's admitted cadence and finite end/stop condition; ask only for a missing/conflicting
binding. Before scheduling, inspect `get_session_automation` for this coordinator (or an existing
coordinated owner) and reconcile any returned automation ID and ownership. Use
`save_session_automation` to wake that same session with existing context at the bound cadence.
Use its existing ID when required by the host; never replace another owner's schedule.
Do not use app-wide `save_workflow`, which creates a new session per run, or create a duplicate
automation. If an existing schedule conflicts or a scheduling response is uncertain, inspect
the same owner/ID; unresolved effects stop with `42`, not another create/send.

The wake prompt identifies the canonical target, same run/coordinator and agreement/end condition;
it requests a finite current reconciliation, not a new admission or worker kickoff. Retain
actual automation/owner receipts in the conversation. Notifications and scheduled wakes use
the same visit; neither starts a new owner/journal or grants permission.

Each visit:

1. Inspect current target/source/criteria, known owners, pending forms, slice activity and schedule.
   Reuse the exact run binding; lost authority or unsupported recovery stops affected action.
2. Answer only real current delegated questions/continuations through plan-session setup's
   host forms, with the exact request IDs. Leave human/material/host gates pending.
3. Ask CI to continue only newly eligible admitted work. In plan mode stay within that plan;
   in epic mode reconcile reservations, then admit eligible plans into free slots.
   Send a child a message only if it must do something different; unchanged visits create no
   workers, repeat approvals, replay kickoffs or spam reports.
4. Use owner-established current evidence for results and stopping, not activity or conversation
   claims. Return actual identities, changed facts, consequential choices and actionable blockers.
   Then return control; no `Start-Sleep`, busy loop, shell poller or scheduled child swarm.

| Current stop facts | Owned schedule and handback |
|---|---|
| Existing owners establish verified requested finish, with all required gates met | Clear only the run-owned schedule via `save_session_automation` with tool input `clear: true` and the inspected owner/automation identity; report that verified finish. |
| Every remaining obligation is operator-blocked (including dependents), no eligible admitted AI work, and no running or unknown-active plan/slice | Clear only the owned schedule; report incomplete with retained owners/gates and the next operator action. |
| Admitted finite end is reached | Clear only the owned schedule; report current partial/verified state and remaining work. Do not stop active children or discard source. |
| A gate exists but independent work is ready/running, or activity/effects are unknown | Do not claim all-operator-blocked or completion. Continue only admitted work/observation within the finite end; unknown reserves capacity. |

Cancellation failure stays visible as an active/uncertain schedule; never claim it stopped.
No stop condition authorizes archive, cleanup, merge, provider effects or a human checklist mark.
A later explicitly admitted resume inspects the same owners, run/criteria and schedule first;
lost bindings stop visibly instead of reconstructing authority from history.

## Consequential decisions remain with existing owners

Routine reversible choices within delegation proceed without a new prompt. For a consequential
choice record the affected plan/step/criterion, choice, rationale, practical consequence,
authority source (run agreement/protected decision or exact operator response) and actual evidence
references. Missing evidence is explicitly missing; historical records are not current permission.
Coalesce unchanged genuine blockers and report new actionable facts, not repeated questions.

| Decision scope | Existing record owner |
|---|---|
| One non-issue plan | Its CI coordinator records through the existing confined, secret-screened `assets/unattended-decissions.md` and journal interfaces, committing only between worker intervals. `/unatended` does not write another owner's files. |
| Existing issue-linked CI run | Its CI owner uses `Add-CiIssueDecision` and `Get-CiIssueHandback`; do not duplicate that typed owner-journal record in a new log. This entry admits no issue run. |
| Cross-plan capacity/reporting choice | This epic coordinator's existing conversation, with the affected plan IDs/criteria, reason, consequence, authority and actual owner/evidence references. No common ledger or new epic journal. |

Example: replacing known-blocked A with eligible C records DEC-3/REQ-4, retained A owner/gate,
observed B occupancy and C's actual admission, why C is independent, and the bounded run agreement.
If C's receipt is uncertain, record uncertainty, reserve capacity and stop affected creation.
A proposal outside delegated choices, changed material criteria or a stronger human gate leaves
the affected action/dependents pending with `42`; only independently admitted unaffected work
continues. `/cip` owns scoped reconfirmation. Never clear a dispatch, overwrite criteria or treat
an unattended decision record as approval to mark human work.

Local fixtures exercise native discovery/criteria/slice helpers and this written contract.
They do not execute model decisions, App notifications/automations or live integration.
Exact-result integration/refresh and factory handoff remain with their separate owner capabilities;
no new scheduler, store, review or worker engine is shipped here.
