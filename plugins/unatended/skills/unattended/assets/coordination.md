# Capacity and finite coordination visits

Use the bound run agreement, actual native owner IDs and current installed CI/planning helpers.
This is instruction-only choreography, not a scheduler, acceptance engine or recovery store.
Each notification or scheduled wake performs one finite visit and returns. Never execute this
guide from an App CI slice worker; only the admitted plan/epic coordinator owns these actions.

## Deadline gate before automatic effects

At visit entry and immediately before each automatic effect, compare current host time with the
admitted finite end. Recheck after owner/status inspection and between effects; a visit that began
before the end does not retain permission past it. This gate applies to every automatic action in
this guide, including delegated answers/approvals, owner or worker creation/continuation, integration,
idle refresh and schedule creation/renewal.

At or after the finite end, perform only owned-schedule cleanup/readback and handback: no new
automatic effects. Inspect only what cleanup/reporting needs, retain pending gates and source, and
do not stop existing children. If current time or the end binding cannot be established, withhold
automatic effects and report the missing evidence; do not extend or renew the schedule.
Later direct operator responses remain governed by their original handler's separate permission
and time checks, not this automatic-visit gate.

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

1. Apply the deadline gate, then inspect current target/source/criteria, known owners, pending forms,
   slice activity and schedule.
   Reuse the exact run binding; lost authority or unsupported recovery stops affected action.
2. Recheck the deadline after inspection and immediately before each effect.
   Answer only real current delegated questions/continuations through plan-session setup's
   host forms, with the exact request IDs. Leave human/material/host gates pending.
3. Ask CI to continue only newly eligible admitted work. In plan mode stay within that plan;
   in epic mode reconcile reservations, then admit eligible plans into free slots.
   Send a child a message only if it must do something different; unchanged visits create no
   workers, repeat approvals, replay kickoffs or spam reports.
4. Use owner-established current evidence for results and stopping, not activity or conversation
   claims. Return actual identities, changed facts, consequential choices and actionable blockers.
   Then return control; no `Start-Sleep`, busy loop, shell poller or scheduled child swarm.

During a scheduled or otherwise finite visit, never call `relay_session_input` or any
other blocking user-input relay/wait. Keep human/material/host gates pending in the owning session.
Surface the exact gate to the coordinator/user without answering it: owning session ID, current
request ID, affected criterion/question, choices, practical consequence and missing operator/host
action. Apply the stop rules below before returning from the visit; a pending gate must not hold
the visit open. In particular, do not postpone owned-schedule cleanup at the admitted deadline
until a user responds; otherwise retain only the admitted schedule within its finite end.

| Current stop facts | Owned schedule and handback |
|---|---|
| Existing owners establish verified requested finish, with all required gates met | Clear only the run-owned schedule via `save_session_automation` with tool input `clear: true` and the inspected owner/automation identity; report that verified finish. |
| Every remaining obligation is operator-blocked (including dependents), no eligible admitted AI work, and no running or unknown-active plan/slice | Clear only the owned schedule; report incomplete with retained owners/gates and the next operator action. |
| Admitted finite end is reached | Clear only the owned schedule; report current partial/verified state and remaining work. Do not stop active children or discard source. |
| A gate exists but independent work is ready/running, or activity/effects are unknown | Do not claim all-operator-blocked or completion. Continue only admitted work/observation within the finite end; unknown reserves capacity. |

Cancellation failure stays visible as an active/uncertain schedule; never claim it stopped.
No stop condition authorizes archive, cleanup, merge, provider effects or a human checklist mark.
Clearing the owned monitoring schedule alone retains pending gates; it neither cancels nor satisfies
them. Do not send a broader stop to their owners merely because monitoring ended. A later direct
operator response returns to the original owner's handler and its existing exact-source, permission
and time checks; active monitoring is not an added prerequisite. Cleanup grants no permission,
restores no prior automatic authority, extends no expired bound and overrides no explicit operator
cancellation. Do not restart scheduling without applicable admission.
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
| One non-issue plan | Its CI coordinator records through the existing confined, secret-screened `assets/unattended-decissions.md` and journal interfaces, committing only between worker intervals. `/unattended` does not write another owner's files. |
| Existing issue-linked CI run | Its CI owner uses `Add-CiIssueDecision` and `Get-CiIssueHandback`; do not duplicate that typed owner-journal record in a new log. This entry admits no issue run. |
| Cross-plan capacity/reporting choice | This epic coordinator's existing conversation, with the affected plan IDs/criteria, reason, consequence, authority and actual owner/evidence references. No common ledger or new epic journal. |

Example: replacing known-blocked A with eligible C records DEC-3/REQ-4, retained A owner/gate,
observed B occupancy and C's actual admission, why C is independent, and the bounded run agreement.
If C's receipt is uncertain, record uncertainty, reserve capacity and stop affected creation.
A proposal outside delegated choices, changed material criteria or a stronger human gate leaves
the affected action/dependents pending with `42`; only independently admitted unaffected work
continues. `/cip` owns scoped reconfirmation. Never clear a dispatch, overwrite criteria or treat
an unattended decision record as approval to mark human work.

## Completion is an owner-established result, not activity

Apply this section to both routes: one selected plan or each epic child. Reuse its existing CI
owner, original run/criteria binding and admitted finish; do not construct an epic acceptance object.

| Fact | What it establishes |
|---|---|
| Native idle/status, queued message, success prose, timeout or partial checklist | Activity/progress only. None is accepted whole-plan completion or permission to release a successor. |
| Exact worker result accepted by CI | Only its assigned slice. Passing slice checks or an exhausted AI wave does not complete a plan with remaining tests, review, human gates or finalization. |
| Fresh single-repository App `local-work` finish | CI accepted the exact locally integrated result, required checks and human steps. This route needs no archive or new terminal review. |
| Existing CI owner establishes the requested whole-plan finish | Required steps/tests, the applicable exact-source whole-plan review and finalization are complete, including human gates. A human-blocked plan remains incomplete. |
| Archive directory or committed archive move | History only unless the existing owner verifies its original accepted source/run and supported finalization. An archive without supported acceptance cannot release dependencies. |
| Explicit scoped integration permission | Authority for that named effect/target only, independent of evidence. It cannot waive a stronger human/host/factory boundary or grant remote merge/publication. |

Ask the existing CI owner for its supported current acceptance/finalization, not another review.
For ordinary App local work, use the accepted commit and outcome from `assets/local-implementor.md`
in the enabled CI companion; do not require a separate worker review or archive.
Use installed CI `Test-AppCiWorkerResult.ps1` / `Test-CiSliceResult` for exact assignment/source facts
and `Test-CiRevisionSet` for current required or combined evidence. These checks do not certify model
obedience, grant permission or establish whole-plan finish by themselves. CI retains its original
live review binding; a saved report or journal event cannot reconstruct it. Missing/stale review
stops acceptance, not an automatic replay to manufacture a new finish.

Before successor admission require owner-established completion of every required plan prerequisite
and its required actual integration. Bind the successor's verified full starting HEAD to the intended
base containing those exact accepted results; an accepted result on another branch is insufficient.
Its CI owner rereads protected criteria and uses its existing readiness/current prerequisite checks.
Do not release a dependent because a blocked plan yielded capacity, a slice completed, a message
arrived or local rollup reports an archive. Independent already-admitted work remains eligible.

## Serial exact-result integration

Use the existing sole integration owner and the run's explicit target/effect permission. Plan CI
owns slice integration on its branch; any epic/main integration belongs to its separately authorized
owner. Local integration is distinct from remote main/PR merge, push, publication and deployment.
Withheld permission leaves verified work ready but not integrated; preserve both heads and withhold
successors requiring that integration. A stronger human-only merge boundary still blocks the effect.

The owner follows installed CI's app-coordinator acceptance path:

1. Inspect the known result/session, original dispatch/run/criteria, clean owned target and exact full
   source/target heads. Repeat `Test-PlanCriteriaBaseline`; verify declared scope, ancestry and current
   tests/interface promises. Bind any `Test-CiSliceResult` result to the expected result HEAD as well
   as current integration HEAD; a helper reading a newer worker head does not admit that new source.
2. Obtain required current evidence through `Invoke-DirectEvidence` and the existing owner acceptance
   path. A moved head invalidates the candidate. Only the owner may revalidate the new exact combined
   source, original promises and accepted sibling scope with fresh checks; a worker cannot bless it.
   `RequiresIntegrationRevalidation` is not acceptance authority.
3. Recheck both exact heads, cleanliness, activity/ownership and applicable permission immediately
   before integration. Use `git merge --ff-only <verified-full-head>` where possible. An ordinary
   local sibling merge needs that owner's authority and fresh combined checks on the merged revision.
   Conflicts preserve both heads and conflicted work for the owner; stop affected integration.
4. After actual integration, the CI journal owner uses `Add-CiJournalIntegration` with the live checked
   result, exact integrated head and current evidence references. The existing unjournaled
   `Add-CiAcceptedSlice` route applies only where that owner already uses it. `/unattended` neither
   appends another owner's journal nor fabricates an integrated/refused event.
   Recheck current exact heads and `Test-CiRevisionSet` before releasing required successors.

Failed combined checks retain integrated work but withhold acceptance/dependents. Do not report a
merge command, ancestry alone or an old integration event as current verified whole-plan completion.
If an exact result is already integrated, have its owner reconcile original acceptance and fresh
evidence; do not merge, dispatch or create an attempt again merely because a visit resumed.

## Refresh only an owner-approved idle checkpoint

Inspect each known worktree and its CI owner; no blanket merge-main-back operation. Busy, unknown
activity/effects or dirty worktrees are untouched. Clean/idle alone is insufficient: require the
child owner's explicit safe-checkpoint approval for its current full HEAD, incoming accepted head,
run/criteria and intended target, plus applicable local integration permission.
Do not interrupt active commands/slices to obtain a checkpoint or infer approval from idle status.

At the approved checkpoint the owner rechecks both exact heads, tracked/untracked cleanliness,
pending gates and source/criteria. Use a non-destructive fast-forward when possible; an ordinary
merge requires its owner to handle the combined candidate and current evidence. On conflict, head
movement or unknown effects retain both branches and work; stop, never stash, reset, force or silently
resolve. After success verify actual HEAD/ancestry and current criteria/checks before new CI admission.
Do not transplant prior evidence onto refreshed source or rewrite the historical dispatch base.
A successor must start from the verified integrated dependency base, not the pre-refresh head.

## Reconcile without rewriting history

The existing plan CI owner alone resumes its original journal through
`Resume-CiCoordinationJournal`, with current environment observations, original run/writer and exact
repository mappings. Version, byte and provenance drift warn after the recorded once-per-run
awareness; do not ask again or demand a matching install. Supported resume rechecks accepted
commits/criteria and preserves outstanding dispatch, not lost live review authority.
Missing/disputed acceptance, changed run/writer/mode, changed criteria, incompatible source or uncertain effects
stop affected actions and dependents with `42`, retaining exact results, original records and gates.
Report the concrete mismatch to the owner; do not duplicate the separate journal-lifecycle repair.

Never invent a refusal to clear dispatch, erase historical dispatch, truncate a journal, rewrite a
marker, start a fresh run to evade history or launch a duplicate attempt. Only a supported observed
disposition by the CI owner can retire an assignment. Known non-running operator-blocked plans may
yield epic executable capacity while historical dispatch remains active; unknown activity/effects
still reserve it. See [the slot rules](./coordination.md); neither case releases
dependencies. Takeover/resume reuses the same owners, not a new recovery subsystem.

Local fixtures exercise native discovery/criteria/slice helpers and this written contract.
They do not execute model decisions, App notifications/automations or live integration.
Real-Git result/refresh scenarios exercise disposable local branches and native facts/refusals.
Permission, busy activity and checkpoint approval are explicit fixture inputs/contract assertions,
not native-helper enforcement or live App proof. [Factory handoff](./factory-handoff.md) binds an
explicitly selected chain to its separate native owner; no new scheduler, store, review or worker
engine is shipped here.
