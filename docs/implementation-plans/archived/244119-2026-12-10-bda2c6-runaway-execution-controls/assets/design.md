# Design - unconfirmed preparation

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Planning POC: cooperative App checkpoints

Observed on 2026-12-11 in one isolated local App project session,
`3cb78c08-4d39-470d-9f82-2f3cb0292d06` (`Checkpoint POC`). This is a live session-protocol
experiment with synthetic scratch artifacts, not the Klikety incident or a `/ci` run.
The child used the default agent/inherited session settings, not the exact CI worker kickoff.
Its worktree HEAD remained `a2499ea9679c6a2dfe46fbf16d13412fd5de64bf`.

| Observation | Coordinator verification |
|---|---|
| Worker reported checkpoint 1 and ended its turn | Native `get_session` returned `idle`; the only worktree change was `.poc-checkpoint/phase-1.txt`, containing `phase-1 complete; awaiting coordinator review`. Phase 2 was absent. |
| Coordinator withheld continuation while inspecting the result | File content, status and HEAD were read directly from the isolated worktree before any continuation message. |
| Coordinator sent `CONTINUE POC` using existing session messaging | The worker subsequently reported checkpoint 2. The observed message admission alone was not treated as execution. |
| Worker finished checkpoint 2 and yielded again | Native session status was `idle`; `.poc-checkpoint/phase-2.txt` contained `phase-2 executed after explicit coordinator continuation`. Only the two scratch files existed as worktree changes; HEAD and checkpoint 1's SHA-256 were unchanged. |

Retained checkpoint-1 SHA-256:
`2618F4CA8D93B1F530637D7B6CEAAA29C6FA3AC2697C94398644ADC0BB2E14FD`.
Checkpoint-2 SHA-256:
`908F9DEC619425BA628ED487824D31677BEA3CB736C8F2045A31C3F7E33580B7`.

**Established:** one cooperative App worker can report an intermediate artifact, end its turn,
remain idle during coordinator inspection, and resume in the same session after an explicit
coordinator message. The simple candidate uses existing session turns and messaging rather than
a new scheduler, polling service, interruption mechanism or approval framework.

**Not established:** automatic detection of a useful checkpoint or a low-value tangent; compliance
by a worker that fails to yield; semantic value of the artifact; exact CI-agent/settings integration;
one-correction/pause behavior; restart, lost-message or concurrent-source recovery; interruption
inside a tool call; container coverage; cost savings or incident prevention. No universal or
hard-enforcement claim follows from this single positive-path observation.

## Selected App route scope

The operator selected both public App `/ci` modes (DEC-6), but their owners differ:

| Route | Current owner/worker boundary found in source | POC coverage |
|---|---|---|
| In context | App coordinator uses `create_session` to create isolated native worker sessions/worktrees, checks returned exact-source results and accepts/integrates them. | The session POC demonstrates a cooperative yield/inspect/continue using existing App session tools, but not the exact CI worker agent/settings or result gate. |
| Container | The host invokes autopilot `scripts/launch.ps1 -Mode ci-plan -Runtime container`. One retained whole-container Copilot CLI parent owns the run/journal and uses native CLI task delegates in distinct worktrees. It has separate container recovery/transport and whole-run review; the host does not act as an in-flight App-session observer. Its owner may explicitly route commands through the existing `Invoke-CiIntentRunner.ps1 -Journal` gate, but that controls only submitted commands, not every native delegate action or opaque command. | None. The session POC is not container evidence. Existing local container fixtures are development evidence, not live Podman/runtime qualification. |

Use each route's existing owner. Do not introduce App sessions into the container route, use a container
result to qualify in-context behavior, or claim the host can inspect work while an opaque whole-container
invocation is running. In-context targets cooperative proof-sized worker yields. Container may retain
coarser coverage if intermediate delegate yields cannot be demonstrated within its existing lifecycle;
then state its exact observed boundary and residual risk. Missing proof is not an inferred pass or
permission for fallback. No live container qualification is authorized here.

## Baseline safeguard inventory (step 1.1)

This inventory describes the execution baseline before the cooperative checkpoint implementation.
The current coordinator and worker instructions now specify proof-sized yields, inspection and
same-worker continuation. The bounded local App trial is not host-origin attestation or universal
runtime qualification; the missing incident and Container limitations below remain unchanged.

- **In context:** the existing coordinator dispatches isolated native sessions/worktrees, observes
  session status and messages, and validates returned work against the assigned step, exact source,
  scope and current evidence. These are dispatch/final-acceptance safeguards; the checked-in worker
  kickoff does not yet require the selected proof-sized yield, coordinator inspection and same-worker
  continuation. Shared CI/worker instructions already allow one redirect and one replacement after
  two observation checks without new output, file/commit changes, completed subtasks or blockers,
  then require a visible stop. This is activity-based rather than proof-based—churn counts—and an
  opaque synchronous call is not interrupted. The earlier synthetic/default-agent POC proves only
  that the underlying session turn can yield and resume.
- **Opt-in local runner:** the existing owner can submit commands through `Invoke-CiIntentRunner.ps1`
  and observe a named proof at its scheduled boundaries. It supports one correction followed by a
  scoped pause, but controls only those submitted commands—not ordinary App activity, opaque command
  internals or arbitrary delegate actions. Its command completion is not final plan acceptance.
- **Container:** a retained whole-container CLI parent owns native task delegates, the owner journal,
  integration and whole-run review. It selects dependency-ready slices, checks each delegate's
  source and scope, and integrates serially with current interface and combined evidence.
  Recovery retains the same container, journal and source binding; dirty exports are unaccepted,
  and missing or changed recovery state stops rather than authorizing a replacement or replay.
  The optional runner can control only explicitly routed commands. Host-side observations do not
  make an in-flight container transparent; fixtures are not live Podman qualification.
- **Recovery:** the existing coordinator journal retains source/assignment, accepted results and
  outstanding work. The runner has additional command-cursor checkpoints. Neither establishes an
  App message acknowledgement or proves the effect of an interrupted same-worker continuation;
  that state must be reconciled or the slice paused, never replayed by assumption.
- **Evidence boundary:** repository tests and disposable fixtures demonstrate their tested local
  contracts only. The original Klikety trace remains unavailable, and no existing fixture or POC
  demonstrates the new protocol on the actual In-context CI kickoff or qualifies Container behavior.

**Planning consequence:** session yield/inspection/continuation feasibility passed in the observed
route. After reviewing this narrower result, the operator selected intermediate cooperative
checkpoints on 2026-12-11 (DEC-3). DEC-2 supplies the selected one-correction/pause response.
Neither selection turns the POC into proof of CI integration or confirmed whole-plan criteria.
This draft reflects DEC-1 through DEC-8 and consumes the confirmed `7f4904 - planning-agreement`
interface pinned in the intent asset. Its consumer code is present on the execution baseline; this
does not itself establish that the current In-context flow uses it or prove its runtime behavior.

## Outcome and proposed behavior

In context, use cooperative intermediate checkpoints in the existing App CI worker session. Before
a batch, the coordinator names one small next proof tied to the assigned outcome. The worker yields
when that proof is reached or a blocker would require a changed approach/materially wider solution.
Ordinary in-scope edits and testing stay delegated (DEC-3).

Container uses its retained CLI parent, native task delegates and existing owner journal. Assess
whether that owner can yield and inspect delegates at proof/blocker boundaries. Its optional
intent-runner gate controls only commands explicitly submitted to it, not all delegate work. If the
existing Container owner cannot provide intermediate checkpoints, retain the coarser proven boundary
and document the residual risk (DEC-7); do not add a fallback runtime or claim parity.

At the checkpoint, inspect actual evidence and outcome relevance (DEC-4). A failed investigation
can be useful when it rules out a real candidate approach; source churn or success on an invented
stricter subproblem is insufficient. Apply the selected one-correction/pause response (DEC-2).
An unresolved material ambiguity remains subject to DEC-1 rather than being treated as permission
for a corrective implementation.

## Components and boundaries

| Owner | Responsibility in the candidate design |
|---|---|
| `7f4904 - planning-agreement` | Owns confirmed priority, minimum outcome, acceptable alternatives, selected bounds and omission disposition. This child consumes those inputs and observed outcomes; it does not assign priority or decide omission authority. |
| Existing App CI coordinator/owner | In context: choose the next proof and inspect the yielded App worker result. Container: the retained CLI parent owns delegate yields, proof inspection and the same bounded continuation/correction/pause within its admission. |
| Existing step worker | Work inside the admitted batch; report and end the turn at its proof/blocker boundary; continue in the same session only after coordinator direction. |
| Existing source/evidence and recovery helpers | Preserve exact assignment, source and current evidence; reuse existing accepted-work/recovery ownership. A checkpoint is not a completed step or integration acceptance. |

Likely touchpoints are the App coordinator guide and autopilot worker instructions, with focused
changes to current coordination helpers only where the chosen protocol needs them. No new scheduler,
daemon, per-tool reviewer, numeric progress score or separate state store is selected. The controlled
runner remains a distinct opt-in enforcement route, not a claim about ordinary App actions.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

Proposed instruction-level boundary: **step worker -> existing coordinator -> same step worker**.
The handback names the assigned outcome/next proof, observed result or blocker, evidence location
and source, and proposed next action. Reuse existing messages and plan context, not a new transport
schema. The coordinator hides verification and continuation routing from the worker. Authority
remains with the protected agreement; worker text is evidence to inspect, not authority to change it.

**Success scenario:** a worker demonstrates delayed status using the existing source within an
agreed tolerance, yields, and the coordinator verifies it before admitting the next useful action.
A failed experiment may also qualify if its verified result narrows the actual blocker (DEC-4).

**Failure scenario:** a worker proposes new real-time plumbing although the agreed outcome allows
delay. Tests for that plumbing do not establish relevance. The coordinator withholds that direction,
uses at most the selected correction within existing authority, and pauses the affected slice if
the correction still does not demonstrate progress (DEC-1/DEC-2). Omission or changed constraints
must use the pinned `7f4904 - planning-agreement` contract, not this example.

**Acceptance still to finalize:** demonstrate the exact CI worker setup, real checkpoint inspection,
correction/pause and preserved work. The POC qualifies only the underlying cooperative session
mechanism. Missing status/evidence or source identity prevents claiming that checkpoint was verified.

## Program flow

```mermaid
flowchart TD
    A[Use the selected route's existing owner] --> B[Inspect current proof at the route's supported boundary]
    B --> C{Proof supports continuation?}
    C -->|Yes| D[Record intent and continue the same worker]
    C -->|No| E[Use one correction or pause the affected slice]
    F[Resume after interruption] --> G{Bindings and prior effect reconciled?}
    G -->|Yes| B
    G -->|No| H[Preserve work and pause without replay]
```

1. Resolve the selected route and use only its existing owner.
2. In context, the coordinator admits a small proof, the App worker yields with its result/blocker,
   and the coordinator verifies the session is idle plus actual current source/evidence.
3. In Container, assess only the retained CLI parent, delegate and journal/result boundaries. The
   existing intent runner may control explicitly routed commands, not arbitrary delegate work. If an
   intermediate yield is not demonstrated, report the actual coarser boundary and residual risk;
   never substitute a host status or another runtime.
4. Where a proof checkpoint is supported, the owner explicitly continues the same worker/route,
   gives one bounded correction, or leaves the affected slice paused. No checkpoint report alone
   accepts a checklist step.
5. On restart, revalidate route-specific owner/session, assignment, current criteria baseline, source,
   acknowledged checkpoint and correction state before resuming (DEC-5). Missing or ambiguous state
   preserves work and pauses the affected slice; never infer a replay is safe.
6. Final worker-result validation and integration remain the existing owner's responsibility.
   Independent admitted work remains eligible around a scoped pause.

No background polling loop or interruption of an opaque action follows from this flow.

## Interruption and recovery

The existing App owner journal/session identity and current source state remain the authority; do not
add another journal. A yielded checkpoint is recoverable only when the coordinator can match the same route-specific
worker/owner and assignment to the current confirmed criteria/source and the last acknowledged proof,
including whether the one correction has already been used. That means the exact App session for
In context, or the retained admitted container/run plus delegate assignment for Container. A live
status or worker transcript alone does not prove an artifact/proof is intact. Reinspect the actual
worktree and proof at the exact source before sending continuation.

For In context, use the existing coordinator journal's generic events and existing fields or
references for slice/session, criteria/source, acknowledged proof and correction use (DEC-5, REQ-4).
Do not use the local runner's command cursor as an App acknowledgement. Record continuation intent
in that same owner record before sending. If the checkpoint was acknowledged and no continuation
was attempted, fresh reconciliation can authorize the first send. If intent was recorded but the
effect is unresolved, do not send again: queue admission, idle status, unchanged HEAD or transcript
alone does not reconcile the effect. If the existing owner cannot retain or distinguish these
states, stop the slice rather than adding a journal or schema.

If a turn was interrupted before its checkpoint was acknowledged, or the session, source, evidence,
or correction state cannot be reconciled, preserve the work and stop that slice for operator action.
Do not redispatch the action or repeat a command by assumption. Accepted independent slices still use
their ordinary fresh-source checks; a checkpoint neither completes the step nor grants integration.
The current POC did not exercise owner restart, missing/duplicate messages, source movement or an
unacknowledged in-flight action; these remain planned limitations/proof cases, not demonstrated
behavior.

## Tradeoffs and open choices

Cooperative yielding is simpler than a runtime hook but cannot force a noncompliant worker to yield.
Proof-sized batches can catch a tangent before a full step finishes, but add coordination overhead;
checkpointing every command is not selected. Exact trigger recognition still depends on the worker
and coordinator following the agreed protocol. Container's separate owner may offer only a coarser
boundary; DEC-7 accepts explicit disclosure of that gap, not a parity claim.

Before completing the draft:

- Use the confirmed upstream agreement for drafting. Require its delivered consumer interface on
  the execution baseline before wiring checkpoint decisions to it. Do not duplicate omission
  semantics, infer priorities for legacy plans, or mistake a planning commit for runnable support.
- Demonstrate the checkpoint and recovery contract for In-context. Assess Container's native
  parent/delegate boundary separately; disclose any limit rather than generalizing the POC. The
  initial POC covers only the cooperative App session turn boundary; container-parent/delegate
  yields, intent-runner invocation, journal recovery and restart are unverified, and live
  qualification is not authorized here.
- Verify the existing recovery record can distinguish an unsent continuation from one with unknown
  effect. Exercise reconstruction from actual owner records, not pre-reconciled inputs.
- Map the focused proof cases to exact criteria and selectors. The reconfirmed DEC-8 selects one
  new scratch-only local-dogfood App trial; do not substitute the default-agent POC for it.

## Candidate proof cases

Pair the synthetic delayed-status tangent and useful blocker-narrowing counterexample on immutable
baseline and candidate protocol revisions. Hold assigned source, scenario, outcome/tolerance and
route scope constant; record what each owner would admit or withhold. This is local comparison
evidence, not live model-compliance evidence. Bind DEC-8's new scratch trial to one candidate
checkpoint protocol revision and matching local copies; marker self-reports are not host attestation.

| Scope | Case | What to observe during implementation |
|---|---|---|
| In context | First usable slice: useful proof and continuation (DEC-3/DEC-4/DEC-8) | In one newly authorized disposable App dogfood trial, use candidate-matching temporary local skill/agent copies. Observe startup markers without placing their expected values or the yield procedure in the kickoff prompt. The coordinator names one scratch proof; the worker produces it and yields. The coordinator observes idle and reads the artifact at the expected source before sending continuation. The second artifact is absent before continuation and appears after it in the same worker's worktree. In a separate local check, a failed experiment can earn continuation when it rules out a relevant approach. This does not establish native-plugin loading. |
| In context | Tangent and unsuccessful correction (DEC-1/DEC-2) | With a synthetic outcome that explicitly tolerates delayed status, a proposal for real-time plumbing doesn't earn continuation on its own. After one unsuccessful correction, the affected assignment remains open, its work is preserved, and separately admitted independent work can keep going. Neither a worker report nor a checkpoint counts as final acceptance. |
| In context | Restart and source reconciliation (DEC-5) | At an acknowledged checkpoint, compare the existing record and actual worktree before sending the next authorized action to the same worker. In negative cases (changed source, missing acknowledgement, mismatched worker or unknown correction state), do not redispatch and leave the affected slice open. A known used correction is not reset; it prevents another correction, not valid continuation after verified progress. |
| Container | Retained-owner boundary (DEC-6/DEC-7) | Trace the parent, delegate and journal/result entrypoints. Use bounded existing development fixtures to corroborate the paths they exercise, including recovery or refusal at the retained owner boundary. If intermediate delegate yielding is not established, report the coarser supported boundary and the work it leaves opaque. Neither local fixtures nor an opt-in runner command qualify all delegate work or live Podman. |

For existing runner behavior only, reuse the targeted selectors `test:IntentMonitor.ProgressDecision`,
`test:IntentMonitor.RunnerCorrection`, `test:IntentMonitor.JournalReplay`,
`test:IntentMonitor.UncertainRecovery` and `test:IntentMonitor.SourceBinding`. For existing Container
result handling, use `test:CiContainer.SingleRunReview`. These are source-inspected candidates, not
newly executed proof or App coverage. The App cases above still need dedicated exact selectors in
the draft criteria. The status example is synthetic; the original Klikety trace remains unavailable.

## Planning estimates

**Rough implementation effort:** 6-12 hours, assuming the existing App owner can retain and reconcile
the checkpoint using its current handoff and that Container work is limited to assessing and documenting
its existing boundary with focused fixtures. Includes focused App checkpoint, correction and recovery
proof; excludes the separate 7f4904 work, historical replay and live Container qualification. This is
a draft estimate, not observed duration or a runtime limit.

**Complexity:** 7/10. The checkpoint handback is small; the hard part is reconciling source, worker,
acknowledgement and correction state across interruption without replay, while keeping the two App
routes' evidence separate. If the existing owner cannot establish those facts, stop for a scoped
planning decision rather than adding a second journal or claiming broader coverage.
