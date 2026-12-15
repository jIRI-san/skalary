# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- Epic decision, 2026-12-10: operator confirmed the five-child cut in 244119 - skill-evolution.
  This child reviews actual safeguards first and tightens demonstrated gaps; implementation depends
  on 7f4904 - planning-agreement's priority/constraint interface.
- The incident is operator-reported and its source is missing. Current runner behavior is not
  evidence of universal harness coverage. No time/token cap or elapsed-time cancellation is selected.
- Historical context extends 6e586b - intent-aligned-factory-execution and
  367e9a - simple-review-to-plan-workflow; current intent/contracts take precedence.
- Child requirements, selected runtime, recovery bounds and any boundary changes await `/cip`.
  This record is provenance for the cut, not implementation approval.

## DEC-1: Clarify material ambiguity before expanding work

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Confirm this behavior — recommended".
- Condition: two plausible readings of an ambiguous requirement would materially change the work,
  such as immediate push-based operation status versus periodic refresh with an acceptable delay.
- Behavior: `/cip` clarifies the acceptable result before developing the more demanding design.
  During `/ci`, discovering that ambiguity pauses the affected tangent for clarification, not
  independent work.
- Exception: follow the existing confirmed tolerance and delegated discretion without asking again
  when the agreement already settles the choice.
- Boundary: this does not authorize dropping requirements or define the priority/constraint interface
  owned by 7f4904. The example's tolerance is illustrative, not a global freshness limit.
- Status: operator-selected planning decision; requirements, implementation approach, actual runtime
  coverage and whole-plan confirmation remain pending. No new limiter or execution is approved.

## DEC-2: Bounded correction at an observable checkpoint

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Checkpoint, allow one correction, then pause — recommended".
- Condition: at a coordinator-observable proof/result boundary, work has not demonstrated progress
  toward the confirmed outcome or appears to have moved into a low-value tangent.
- Behavior selected: check evidence and direction, allow one goal-aligned correction, then pause the
  affected slice if it still does not demonstrate progress; independent work may continue.
- Boundary: does not interrupt an opaque action, define a timer/token budget, or specify how
  intermediate checkpoints are triggered. DEC-3 selects the cooperative worker-yield mechanism.
- Status: recovery behavior selected in the interview. Signal definitions, exact checkpoint scope,
  CI integration and whole-plan confirmation remain pending.

## DEC-3: Cooperative intermediate App checkpoints

- Source: operator in the bda2c6 planning interview, 2026-12-11, after reviewing the POC result:
  "ok, then that answers the question, we go with A."
- Selection: add intermediate proof checkpoints using the existing App session mechanism:
  worker reports a result and ends its turn; coordinator inspects the actual evidence; an explicit
  continuation resumes the same session. This resolves the POC condition, not whole-plan confirmation.
- Scope: cooperative checkpoints within a worker step, not only the final worker result, and not
  per-tool approval. No new scheduler or interruption mechanism is selected.
- Trigger selection, operator on 2026-12-11: "Use proof-or-blocker checkpoints (Recommended)".
  Before a batch, the coordinator names a small useful next proof. The worker yields when it reaches
  that proof or encounters a blocker requiring a changed approach or materially wider solution.
  Routine in-scope edits and testing within the batch do not require individual permission.
- Evidence: the positive-path App session experiment in `assets/design.md` demonstrated
  yield/inspection/continuation. Its limitations remain: no automatic tangent detection, guaranteed
  compliance by a worker that fails to yield, opaque-action interruption or exact CI integration proof.
- Remaining planning work: bounded correction/pause scenarios and integration with 7f4904's
  confirmed priority/constraint interface. DEC-4 records the selected useful-progress definition.
  No execution or plan confirmation is granted by this interview choice.

## DEC-4: Evidence-backed progress tied to the outcome

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Use evidence-backed progress (Recommended)".
- Useful progress is demonstrated outcome improvement or verified narrowing of a relevant blocker,
  provided the next direction still serves the agreed outcome and constraints.
- A failed experiment can count when it rules out a specific approach and changes the justified
  next action. Repeating the same failure, editing more files, or passing tests for an unnecessary
  subsystem does not count by itself.
- The coordinator checks actual evidence and relevance rather than accepting a worker's progress
  claim. This is existing-owner judgment, not a new scalar score or semantic classifier.
- Boundary: priority, omission and constraint authority belong to 7f4904. This definition does not
  authorize a changed limit, criterion downgrade, arbitrary new experiment or unlimited correction.
  Whole-plan confirmation remains pending.

## DEC-5: Reconcile exact checkpoint state before resuming

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Revalidate and resume the same worker — recommended".
- After interruption, the coordinator rechecks the exact route-specific worker/owner, assignment/step,
  current criteria baseline, worktree/source, acknowledged proof checkpoint and correction state.
- Resume only that same route-specific worker/owner from the exact intact checkpoint (the App session
  for In context; retained container/run and delegate assignment for Container). If status, source,
  proof, checkpoint acknowledgement or correction usage is missing, moved or ambiguous, preserve the
  work and pause that slice for the operator; do not redispatch/replay an unknown action. Independent
  admitted work may continue.
- Use existing run/session/recovery ownership; no second journal. Conversation text alone is not
  recovery authority. A checkpoint does not complete or accept a step; normal exact-source proof
  and integration remain required.
- Status: selected planning behavior. The POC did not test restart recovery, durable checkpoint
  state, or lost-message behavior. Define focused recovery proof and limitations before final
  confirmation; no implementation is authorized.

## DEC-6: Qualify both Copilot App CI modes separately

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected "Both App modes".
- Scope: assess both **In context** and **Container** App `/ci` routes; preserve each route's
  separate owner, worker, observation and recovery contract. Evidence from one mode does not qualify
  the other.
- Evidence boundary: the session yield/inspect/continue POC covers only an isolated local App
  project session, not the exact In-context CI worker settings and not the whole-container CLI route.
- Status: route scope selected. Whether the same checkpoint/recovery behavior is feasible in each
  mode remains to be established independently. Do not start a live container or infer its behavior
  from the local session POC.
- Route-equivalence selection, operator on 2026-12-11: "Allow route-specific weaker Container coverage".
  DEC-7 records that route-specific support may differ; assess the existing Container boundaries and
  state any residual gap rather than forcing identical machinery. This does not authorize a new
  fallback route, container execution, or a claim that Container matches In-context protection.

## DEC-7: Allow route-specific checkpoint coverage

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Allow route-specific weaker Container coverage".
- In-context remains the target for the cooperative intermediate proof-or-blocker checkpoint and
  one-correction/pause behavior.
- Assess Container against its existing retained CLI parent, native task delegates, owner journal and
  result/recovery boundaries. It may retain coarser coverage if intermediate yielding cannot be
  demonstrated within that owner. Document precisely what the route can observe/control and the
  residual risk; do not claim DEC-2/DEC-3 parity or universal App protection.
- This is permission to report a route-specific gap, not permission to ignore an in-scope,
  demonstrated fix. No live container qualification or new infrastructure is authorized.
- Status: selected scope interpretation; route-specific proof and whole-plan confirmation remain pending.

## DEC-8: Require one bounded In-context App trial

- Source: operator in the bda2c6 planning interview, 2026-12-11; selected
  "Require one bounded App trial (Recommended)".
- Original selection: during implementation, use one disposable App worktree and the actual In-context CI worker
  kickoff with scratch artifacts. Observe the worker yield, coordinator inspection of current
  evidence before continuation, and continuation in the same worker session. Keep correction and
  recovery edge cases in focused local checks; the trial need not replay them.
- Original stop: if the exact kickoff or required observation is unavailable, leave that proof open and report
  the gap. Do not substitute the generic POC, repeat the trial automatically, replay the Klikety
  incident, or use live Container.
- Status: selected verification scope; whole-plan confirmation and execution remain pending.

- Scoped reconfirmation, 2026-12-14: the operator selected "Adapt the plan for local dogfooding
  (Recommended)" and confirmed the scoped change. Supersede the original exact native-plugin kickoff proof
  with one new disposable App dogfood trial using operator-approved, untracked local candidate
  skill and agent copies. Verify their bytes against one named candidate revision, and observe
  their startup instruction markers without providing the expected markers or yield procedure in
  the kickoff prompt. The owner names a small proof, inspects it at the expected source while the
  same worker is idle, confirms the second artifact is absent, then explicitly continues that worker
  and inspects the second artifact. Preserve the earlier attempt only as partial evidence.
- The marker is a self-report, not host attestation or proof of native-plugin loading. Local-copy
  approval does not waive workflow admission. If the workflow cannot admit this route, or a required
  observation is unavailable, stop and leave the proof open; do not retry automatically.
