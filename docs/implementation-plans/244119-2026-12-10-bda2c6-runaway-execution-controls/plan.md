# bda2c6: Runaway-execution review and targeted controls
<!-- plan-id: bda2c6 -->
<!-- depends-on: 7f4904 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:21b23a070631cc17c332e3e4a88281236a146a82756e79208e262aeda541dac4 -->
<!-- epic: 244119 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: none -->

## Assets

Draft for `/cip` review and operator confirmation. `7f4904 - planning-agreement` is confirmed for
planning; the delivered interface remains an execution prerequisite.

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
  Inventory existing plan-level estimates in this RFC; preserve them and add only missing estimates:
  rough implementation effort (time range, assumptions and rationale) and separate complexity
  (1-10 score and integration/uncertainty rationale). See the CIP planning estimates example.
  These are planning prose, not measured duration, model settings, runtime budgets or admission gates;
  existing step sizes and decision-option estimates retain their meanings.
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
- References — [assets/references.md](assets/references.md)
- Review results — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Establish coverage and demonstrate a cooperative checkpoint
<!-- worktree: (recorded by /ci when worktree is created) -->
<!-- First demonstration: name the smallest usable end-to-end behavior in Outcome and the permitted
     environment and observable result in Verify (or in the step text for a small change).
     If a prerequisite comes first, name what it unblocks. -->
<!-- Steps with no [after:] annotation can start immediately, including later phases.
     The coordinator declares disjoint write paths before parallel dispatch; shared/unknown writers wait.
     A human gate blocks its explicit dependents, not unrelated later work. -->
<!-- Roles: @ai-agent (default, not annotated) or @human (explicit).
     Nontrivial AI steps carry a compact details block with Outcome, Likely touchpoints, Constraints,
     Verify, and—when uncertain or high risk—Stop/escalate when. Omit it for self-explanatory S work. -->
<!-- Sizes: S (< 30 min) · M (30 min – 2 h) · L (2 h+) -->
<!-- Point legend: S=1, M=2, L=3 (phase-budget cap comes from the phase-budget-points marker; default 6) -->

- [ ] 1.1 Identify existing safeguards and demonstrated gaps (REQ-1, RISK-1, RISK-2, RISK-7) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Evidence-backed map of each App route's actual coverage and the gap the In-context checkpoint addresses.

  **Likely touchpoints:** existing App and Container coordinator guides, intent runner and Container fixtures.

  **Constraints:** Distinguish source, fixture and synthetic POC evidence from the missing incident. Leave unsupported Container coverage explicit; no live Container run, new fallback or unrelated control.

  **Verify:** `review:dr` for route claims; `test:CiContainer.SingleRunReview` for local result handling only. Reuse existing evidence only at compatible source and scope.

  **Stop/escalate when:** evidence contradicts the assumed In-context gap or the proposed change no longer fits the existing owner.

  </details>
- [ ] 1.2 Demonstrate an In-context proof handoff (REQ-2, RISK-2, RISK-5, RISK-6) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** The existing App coordinator verifies a named scratch proof from an idle worker and then continues that same worker; the second artifact exists only after continuation.

  **Likely touchpoints:** App coordinator/worker instructions and existing App CI tests.

  **Constraints:** Existing session messages and owner only; no new schema or polling. Keep final result acceptance unchanged.

  **Verify:** `test:AppCi.ProofCheckpoint` and one disposable App trial using the candidate revision's actual In-context CI kickoff and checkpoint protocol (DEC-8).

  **Stop/escalate when:** The exact kickoff or required observation is unavailable. Leave the proof open; do not substitute the planning POC.

  </details>

## Phase 2: Bound correction and recover without replay
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Bind evidence judgment and bounded correction to the agreement (REQ-3, RISK-3, RISK-6) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** The owner continues relevant progress, rejects irrelevant churn, and pauses the affected slice after one unsuccessful correction while preserving its work.

  **Likely touchpoints:** App coordinator guidance, delivered planning-agreement consumer and existing App CI tests.

  **Constraints:** Reuse the delivered agreement and disposition semantics; no new policy owner, limits or escalation for routine in-bounds work.

  **Verify:** `test:AppCi.CheckpointIntervention` using a local baseline/candidate comparison with identical scenario and source inputs, plus scoped pause, authorized omission and legacy behavior.

  **Stop/escalate when:** The delivered dependency interface is absent on the execution baseline, or applying it would change a confirmed promise or limit.

  </details>
- [ ] 2.2 Reconcile interruption before resuming the same worker (REQ-4, RISK-4) [after: 2.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** The current owner resumes only a reconciled acknowledged checkpoint; ambiguous or changed state leaves work intact and does not replay the prior action.

  **Likely touchpoints:** Existing App recovery handoff and focused App CI tests.

  **Constraints:** Preserve current source binding and correction history; no new journal or fallback route.

  **Verify:** `test:AppCi.CheckpointRecovery` reconstructs the existing owner records for an acknowledged proof awaiting its first continuation, an attempted continuation with unknown effect, changed bindings and retained correction usage; preserve final exact-source acceptance separately.

  **Stop/escalate when:** The existing recovery owner cannot establish checkpoint or correction state. Pause the affected slice rather than guessing or constructing a new storage system.

  </details>
