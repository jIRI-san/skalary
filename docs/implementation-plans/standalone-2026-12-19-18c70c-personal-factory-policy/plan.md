# 18c70c: Personal factory policy
<!-- plan-id: 18c70c -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:8fb2d92818e6237b84f972df1dc2e0c880d3e6a8b287c21278800e500441201a -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Design — [assets/design.md](assets/design.md)
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md)
- References — [assets/references.md](assets/references.md)

## Phase 1: Decide what may enter
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 1.1 Admit an authorized issue through an offline consumer (REQ-1, RISK-1) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** A disposable consumer submits normalized issue and provenance facts and sees one stable admission for an eligible owner issue. Unauthorized and ambiguous facts cannot start work.

  **Likely touchpoints:** Factory policy beside `FactoryLoop.Runtime.psm1`, the consumer operator guide, and `tests/factory-loop/FactoryLoop.Tests.ps1`.

  **Constraints:** Preserve ordinary start/tick defaults. No provider client, host scheduler or model call. This slice needs no PR or deployment.

  **Verify:** `test:PersonalFactory.Intake`.

  **Stop/escalate when:** Inputs cannot represent scoped owner facts and durable publication provenance without treating text or account ID alone as proof.

  </details>
- [x] 1.2 Qualify feedback and preserve interactive approvals (REQ-2, RISK-1, RISK-2) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Owner review feedback and precisely acknowledged third-party revisions reach bounded review once. Factory reply proposals and approved ordinary `/process-pr-comments` replies show the `GHC: ` prefix.

  **Likely touchpoints:** Factory policy, `process-pr-comments/SKILL.md` and its `GitHubPr.psm1` reply path, related design notes, and focused factory and pprc fixtures.

  **Constraints:** Feedback cannot authorize privileged effects. Preserve interactive edit approval, exact reply preview, publication approval, freshness checks and existing reply reconciliation.

  **Verify:** `test:PersonalFactory.Feedback` and `test:PersonalFactory.InteractiveReview`.

  **Stop/escalate when:** The acknowledged thread and revision cannot be verified, or applying an admitted request would change confirmed scope.

  </details>

## Phase 2: Readiness for human merge
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Keep only current combined-tree readiness (REQ-3, RISK-3, RISK-6) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** A fixture PR becomes ready for the owner's Merge click only with proof for `{headSha, baseSha, testedTree}`; with A in flight and B then C arriving, the next validation targets C.

  **Likely touchpoints:** Existing checkpoint/lock and pre-merge helpers, local Git fixtures, and the architecture/operator contract for the selected route.

  **Constraints:** A finite decision call does not run candidate code or merge. Preserve approved criteria and branch boundaries; stale proof does not authorize readiness or a write.

  **Verify:** `test:PersonalFactory.Readiness` and `test:FactoryLoop.LiveReadyForMerge`.

  **Stop/escalate when:** The trusted consumer cannot bind proof to the currently reviewed source and actual current base, or a required input changed without new proof.

  </details>
- [x] 2.2 Reconcile conflicts and authorize one resolution attempt (REQ-4, RISK-2, RISK-4) [after: 2.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** One pinned conflict produces a deduplicated alert. Only a fresh owner event bound to that alert and exact PR revision can authorize one isolated attempt. A manual branch edit returns to fresh validation.

  **Likely touchpoints:** Factory decision/state helpers and mock publisher/worker fault fixtures, using the existing write-before-dispatch convention.

  **Constraints:** Never push or merge from the candidate or policy. The result is evidence for the owner and trusted caller, not a bypass of source validation or live authorization.

  **Verify:** `test:PersonalFactory.Conflict`.

  **Stop/escalate when:** Alert linkage, authorization, current refs, operation identity, or the outcome of a possible write cannot be reconstructed unambiguously. Never replay an uncertain write or transfer authorization to another revision.

  </details>

## Phase 3: Handoff and observed outcome

- [ ] 3.1 Hand off the verified merge and gate regression intake (REQ-5, RISK-1, RISK-5, RISK-6) [after: 2.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** The same offline scenario accepts a verified owner merge, hands its exact identity to a separate bounded consumer, and distinguishes acceptance, blocked observation, and a deduplicated regression issue awaiting explicit approval.

  **Likely touchpoints:** Factory merge/test-delivery identity helpers and operation state, focused Git/mock-worker fixtures, and existing architecture/design/operator notes.

  **Constraints:** Preserve the pinned snapshot and match the actual two-parent merge and reviewed tree. No Qz adapter, build, cluster, logging transport, production, repair, or issue closure. No migration or fallback path for existing runs.

  **Verify:** `test:PersonalFactory.TestHandoff` and `test:FactoryLoop.MergeGate`.

  **Stop/escalate when:** Actual merge parents/tree differ from the approved tuple, artifact/runtime binding or observation coverage is missing, or incident publication cannot be reconciled. Do not create an issue from an inconclusive observation.

  </details>
