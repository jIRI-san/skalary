# 559ac3: Planning and execution canvas
<!-- plan-id: 559ac3 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:34110bba8c5ec196fdb06a05048dbdd90a95f23f88550d5a0c1fea180916a2ce -->
<!-- epic: 210d10 -->
<!-- depends-on: 0ebae0 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->

## Assets

**Draft for epic `210d10`, child 6.** Depends on child 3, **Planning and execution workflow**
(`0ebae0 — planning-execution-workflow`). Its source contract was operator-confirmed through the
parent against baseline `8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`; that confirms interface prose,
not implemented behavior or this plan's criteria. See
[contract scope and open choices](assets/decisions.md).

- [Intent](assets/intent.md)
- [Domain model](assets/domain.md)
- [Draft design / RFC](assets/design.md)
- [Candidate requirements and checks](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions and dependency handoff](assets/decisions.md)
- [References and host observations](assets/references.md)

## Phase 1: Planning view

- [ ] 1.1 Open an identified plan in the read-only App canvas (REQ-1, REQ-2, REQ-7, RISK-1, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** In a supported local App worktree, the operator selects workspace/root and canonical
  six-character plan ID, then sees confined plan metadata and intent. If a current
  `Test-PlanCriteriaBaseline` verifies the baseline, show that result; otherwise show the confined
  plan as draft/unverified without implying confirmation. Every human-facing reference shows ID and
  readable slug.

  **Likely touchpoints:** qualified native extension packaging and the existing plan readers,
  confined assets and criteria-baseline checker. Keep the existing conversation usable.

  **Constraints:** `Get-PlanState` and `Get-PlanMetadata` describe structural/checklist state; displayed
  markers alone do not prove confirmation. A baseline failure with a confined draft is an
  unverified status, not a reason to hide that draft. Never infer a run/session from a plan. The
  caller supplies an authorized repository root and plan ID.

  **Verify:** On a disposable native App worktree, resolve one draft plan and one plan with a verified
  criteria baseline using existing readers. Verify metadata/intent and that generated human-facing
  plan references include canonical ID and slug.

  **Stop/escalate when:** Plan scope cannot be confined or its identity cannot be resolved. If
  confirmation cannot be verified, retain the draft with explicit unverified status; do not infer
  confirmation from a marker or add a consumer copy or fallback authority.

  </details>
- [ ] 1.2 Show planning records and return through existing `/cip` (REQ-2, REQ-3, REQ-7, RISK-2, RISK-4) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Show captured wording and interpretation, protected criteria state, recorded decisions,
  explicitly captured pending questions and the existing RFC/diagrams. Use the original live owner
  picker when available; otherwise return through ordinary `/cip` with the plan and decision/criterion.

  **Likely touchpoints:** confined `intent.md`, `decisions.md`, `design.md`, current baseline
  verification and the existing planning owner conversation.

  **Constraints:** Do not invent generic open-point IDs, timestamps, deep links, decision APIs or
  return tokens. Read a pending question only when it exists in an existing owner record. A recorded
  decision/history is not a live question or approval. No answer or edit transport.

  **Verify:** Exercise captured wording, a verified and unverified baseline, an existing pending
  question and a settled decision. Verify the owner picker or normal `/cip` reference and unchanged
  criteria. A plan with no pending-question record does not fabricate one.

  **Stop/escalate when:** A return would require answering, editing, unverified context or an invented
  identifier; show the ordinary `/cip` route with its plan reference instead.

  </details>

## Phase 2: Execution view

- [ ] 2.1 Show known-run progress, decisions and scoped worker observations (REQ-4, REQ-7, RISK-2, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** For an explicitly known owner-supplied run journal or issue handback, show structural
  phase/step state separately from exact-source accepted progress, owner-recorded decisions and
  affected blocker scope, plus owner-bound child-to-step/slice assignments and matched live session
  activity or pending input. Show unavailable assignment/blocker data where no matching source exists.

  **Likely touchpoints:** `Get-PlanState`/`Get-PlanMetadata`, known-owner journal or issue handback,
  exact-source integration result, and matched read-only App observations.

  **Constraints:** A plan alone maps to no run/session. Do not select among old journals or issue
  handbacks, treat history or an unmatched child as live, or treat checklist state, `Accepted=false`,
  child activity/pending input, attempt exits, or blocker records as acceptance. Show the owner
  relationship from child to its known step/slice; unmatched assignments stay unavailable. Keep
  missing, stale, terminal and inaccessible evidence distinct when its source establishes that
  distinction.

  **Verify:** Use a known-owner fixture with planned/checklist progress, an exact-source accepted
  integration, an owner-bound child-to-step/slice assignment, recorded decision, affected blocker
  scope and matched activity/pending input. Include an unassigned child, unavailable blocker,
  independent step and missing/stale/terminal examples; verify unavailable mappings remain explicit
  and only checked integration is accepted.

  **Stop/escalate when:** Run/journal/writer/revision or child assignment cannot be matched from owner
  evidence. Display unavailable rather than infer status or progress.

  </details>
- [ ] 2.2 Show Podman state only from a matched live observation (REQ-5, REQ-7, RISK-3, RISK-5) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Show a container status only when a read-only live observation explicitly matches the
  known run and engine. Otherwise state that container status is unavailable/unverified.

  **Likely touchpoints:** owner-supplied run/runtime identity and current matched App/runtime
  observation, if one establishes a live container.

  **Constraints:** `Identity.DockerImageId` identifies an image, not a live container. Owner attempt
  and recovery observations can report exits/blockers, not acceptance. Do not probe a default engine,
  infer from a name, or reveal unrelated inventory or raw inspect output.

  **Verify:** Test explicit exact-run/engine match and missing, mismatched and unavailable observations.
  A matching image alone never renders a running/stopped state. No live engine trial unless authorized
  observation already binds the container to the run.

  **Stop/escalate when:** Run-to-container identity is not directly established by an allowed owner
  observation; do not manufacture Podman telemetry.

  </details>

## Phase 3: Boundary checks

- [ ] 3.1 Verify references, gaps and read-only workflow boundaries (REQ-1, REQ-3, REQ-4, REQ-5, REQ-6, REQ-7, RISK-1, RISK-2, RISK-3, RISK-4, RISK-5) [after: 1.2, 2.2] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Cross-check plan references, records, acceptance, worker observations and failures;
  verify the viewer makes no changes to workflow state. A manual read-only refresh re-reads the
  existing owner sources and revalidates their bindings while the panel stays open.

  **Likely touchpoints:** focused projection checks and a disposable local App smoke check; update
  related design and operator documentation in the implementation change.

  **Constraints:** Provider availability is not source freshness. Label displayed data as a snapshot;
  until manually refreshed it is unverified and may be stale. After refresh, do not claim freshness
  beyond what the owner source itself establishes. On refresh failure retain only an explicitly
  stale/unverified snapshot. Do not add polling, subscriptions or telemetry state. Fixture proof is not
  host or engine qualification. All human-facing plan references show canonical ID and readable slug.

  **Verify:** Use the bounded checks in [requirements](assets/requirements.md), including draft vs
  verified baseline, planned vs checked progress, assignment/blocker mappings, missing/stale/terminal
  observations, image ID vs live container, and ID+slug references. Change an owner source while the
  panel remains connected; verify the snapshot changes only after manual refresh and owner records
  stay unchanged.

  **Stop/escalate when:** A view claims confirmation, acceptance, live status or freshness without
  its authoritative source, or any interaction mutates criteria or execution.

  </details>
