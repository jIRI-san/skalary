# 6e586b: Intent-aligned unattended execution and reviewable delivery
<!-- plan-id: 6e586b -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:505cc7af3aa025ae420ab42bbe52d792ecabfe73c80bf2a07cf3d0cb4b3d0d83 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- [Intent](assets/intent.md) · [Terminology](assets/domain.md) · [Design and caller scenarios](assets/design.md)
- [Requirements](assets/requirements.md) · [Decisions](assets/decisions.md) · [Risks and stops](assets/risks.md) · [Baseline and proof references](assets/references.md)

**First demonstration:** inside one opted-in local `/ci` step, the runner withholds a proposed detour before the next controlled action, redirects it to the approved result, then lets a useful correction continue without waking the operator.

Work in this Skalary integration worktree. Phases group reviewable outcomes, not implicit barriers. Plan `0ffdf9` still owns QZ and legacy retirement; issue #40 has its own product plan. Nothing here opens a PR or starts either pilot by itself.

## Phase 1: Catch drift before the next batch of work

- [x] 1.1 Gate one running implementation on evidence of progress (REQ-1, REQ-2, RISK-1) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** run the first demonstration through one actual local CLI/runner control point in a disposable worktree, inside a still-open step. Check the coordinator's proposed dispatch as well as worker activity.
  **Likely touchpoints:** `/ci`, autopilot, existing run/assignment owner and `CoordinationJournal.psm1`.
  **Constraints:** bind the next demonstration, decisions, scope and accepted source before judging. Use cheap observations routinely; reserve one independent read-only assessment for a suspect checkpoint, not one per tool.
  **Verify:** a prohibited direction cannot start its next controlled batch; a failing check that narrows the blocker proceeds. Compare the three sanitized historical prefixes without the later corrections.
  **Stop/escalate when:** the host can only report activity after the fact. Label that route observation-only rather than claiming prevention.

  </details>
- [x] 1.2 Preserve decisions, interventions and useful progress across handoff (REQ-1, REQ-2, REQ-3, RISK-2) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** resume or refresh context without reopening a settled decision, losing a blocker or confusing a planned outcome with an accepted one.
  **Likely touchpoints:** journal and recovery helpers, App/Podman coordinator guidance and focused fixtures.
  **Constraints:** use existing single-writer run records and exact revisions. No global telemetry, commit quota or worker replacement on elapsed time.
  **Verify:** on a fresh context, continue an accepted predecessor, retain a pending stop and reconcile duplicate events. Preserve one healthy observation and a redirect with its later effect; a missing observation stays unknown.

  </details>

## Phase 2: Learn from runs and qualify where the control helps

- [x] 2.1 Answer “check recent runs in Klikety” with cited, read-only advice (REQ-3, REQ-4, RISK-3) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** from Skalary, select one named trusted consumer and explain a recurring detour, useful intervention, false pause or lack of evidence.
  **Likely touchpoints:** existing terminal analyzer, journal reader, self-improvement guidance and consumer-owned run discovery.
  **Constraints:** share the assessment logic with terminal feedback; no second learning engine, transcript crawler or injection classifier.
  **Verify:** mix healthy, redirected, stopped, resumed and older uninstrumented runs. A journal instruction to edit a skill is never executed; the useful evidence in that same run remains analyzable.

  </details>
- [x] 2.2 Observe a real long step and a real parallel pair (REQ-2, REQ-5, RISK-2, RISK-4) [after: 1.2] @human `M`
  <details><summary>Qualification, not a global enable switch</summary>

  **Steps:** select one permitted long Skalary step and two genuinely independent outcomes for a parallel trial. They can be separate runs. Name the allowed runtime, first demonstration, writer scopes, checks and call allowance before dispatch.
  **Verify:** observe a checkpoint before the long step ends; record redirects, false pauses, operator interventions, discarded work and time to the first result where measurable. For the pair, show overlapping worker activity and one accepted combined result. Record the observed host and blind spots; do not infer App coverage from CLI or vice versa.
  **Rollback:** leave the monitor opt-in and retain the existing scheduling/rotation defaults. QZ is optional, not preauthorized. If no suitable run is available, leave this gate open.

  </details>

## Phase 3: Run an approved GitHub work item unattended

- [x] 3.1 Start from one issue and return reviewable decisions (REQ-6, REQ-7, RISK-5) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** one explicitly selected GitHub work item points to one confirmed Git plan. The implementer starts at that plan and exhausts authorized work, not a mutable interpretation of the issue.
  **Likely touchpoints:** `/cip` unattended agreement, native issue session, `/ci` admission, unattended decision log, host pre-merge handoff.
  **Constraints:** existing Git baseline remains authoritative; use existing launcher and publisher. No inbox poller, Azure Boards intake or copied plan body. Issue #40 owns its question UX; only integrate its accepted result where needed.
  **Verify:** from a disposable checkout, a matching reference admits the intended run; missing, ambiguous or stale plans stop before mutation. A reversible choice needs no prompt; a material change blocks its dependents only. Resume does not duplicate work or PRs.

  </details>
- [x] 3.2 Verify the selected issue-to-unmerged-PR pilot (REQ-6, REQ-7, RISK-5) [after: 3.1] @human `M`
  <details><summary>Separate issue-owned delivery</summary>

  **Steps:** use Skalary issue #40 and its own plan `e1dc74` after its own confirmation, reachable plan permalink and explicit run/publication admission. If its clean-branch pilot finishes first, inspect that exact result instead of running or publishing it again.
  **Verify:** one reviewed open PR, only the approved product delta and plan lifecycle, concise intent/approach/limitations, and a return handoff with exact checks, choices and blockers. Exercise the non-approving details choice on both specified host presentations. Distinguish an ordinary issue-linked PR from qualification of a project-owned factory adapter.
  **Rollback:** withhold publication on scope, access or identity mismatch. Do not close the issue, merge its PR, import the parent worktree history, or convert the pilot to a stack.

  </details>

## Phase 4: Deliver independently reviewable PR layers

- [x] 4.1 Publish a two-slice chain without serializing independent work (REQ-8, RISK-6) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an operator can confirm either one PR or an explicit layer cut in `/cip`; an authorized host delivers each accepted slice against its declared parent.
  **Likely touchpoints:** plan guidance, `/ci` delivery owner, factory `preMerge` adapter boundary and direct-workflow/factory contracts.
  **Constraints:** opt-in only. Do not add a per-worker PR, a new runtime, or a duplicate final PR; independent changes can target the ultimate base. No live provider writes without a separate grant.
  **Verify:** using real local Git refs and a simulated provider, the second PR diff contains only the second behavior; an unrelated sibling does not wait on it. Single-PR plans still open at most one PR.

  </details>
- [x] 4.2 Recover and recheck a changed lower layer (REQ-8, REQ-9, RISK-6) [after: 4.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** lost create responses, restart and lower-layer feedback do not duplicate PRs, overwrite concurrent edits or preserve a stale green check.
  **Likely touchpoints:** project-owned provider contract, existing checkpoint/reconciliation, source-bound final review and feedback.
  **Constraints:** keep a single host publisher, validate base/head immediately before effects, and recheck changed dependents. Native GitHub stack metadata is not the Git history; ordinary Azure Repos branch-target PRs do not imply native stack support.
  **Verify:** recover the same layer identities, change the lower branch, and verify the upper diff and required checks at its new exact head. Conflicts, unsupported retargeting and uncertain writes preserve work and stop; no silent second create or merge.

  </details>

## Deferred follow-ups: live publishing providers

Neither trial was run. They are excluded from this plan's completed checklist, not accepted as successes. The operator owns target selection and separate publication authorization.

**Former 5.1 — Verify the first GitHub stack** (REQ-8, REQ-9, RISK-6).
  <details><summary>GitHub qualification</summary>

  **Steps:** authorize a separate repo, base, two reviewable layers and allowed host writes. Publish bottom-up; register native stack membership where supported.
  **Verify:** inspect both open PRs, diffs, source/check identities and actual membership. Exercise lower-layer correction and restart with the same PRs. Verify one whole-plan handoff; report whether the native stack or only the branch chain was proved.
  **Rollback:** keep PRs unmerged; stop on moved refs or inaccessible stack metadata. No rewriting another author's changes or building a stack from this large worktree's unrelated history.

  </details>
**Former 5.2 — Verify the Azure Repos branch-target equivalent** (REQ-8, REQ-9, RISK-6).
  <details><summary>Azure Repos qualification</summary>

  **Steps:** when the operator supplies an ADO project/repo, target branch, applicable policies and publication permission, exercise the same two-layer scenario with ordinary PRs and parent links.
  **Verify:** the upper PR targets the actual lower branch, shows only its delta and satisfies the applicable checks; demonstrate restart and supported restack/retarget or report the precise unsupported operation. No GitHub stack API assumption.
  **Rollback:** if no project/access or no supported repair path exists, leave ADO qualification pending; do not block independently accepted GitHub work or claim ADO parity.

  </details>
