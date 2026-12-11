# 7f4904: Planning agreement: priorities and change constraints
<!-- plan-id: 7f4904 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:dd99a7b22997368a82027f9b08702a7db8b6eeb3bccca42fa3a58b8f308bd3fa -->
<!-- epic: 244119 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

Planning confirmed by the operator on 2026-12-11. All six requirements are operator-assigned Must.
This plan records the agreed implementation scope; implementation and publication have not started.
Execution requires its normal separate admission.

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

## Phase 1: Demonstrate the planning agreement

- [x] 1.1 Capture outcome tolerance, priorities, validation and selected limits in one final review (REQ-1, REQ-2, REQ-3, REQ-6, RISK-1, RISK-5) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the smallest usable demonstration: in a disposable local planning fixture, the operator
  sees every requirement, validation and priority, accepts delayed status rather than compulsory
  realtime updates, and sees a proposed library conflict before implementation begins.

  **Likely touchpoints:** native CIP skill/protocol/template, `scripts/skalary/New-Plan.ps1`,
  existing plan requirement reader/validator as needed, and `tests/skalary/PlanIntent.Tests.ps1`.

  **Constraints:** DEC-1/DEC-3/DEC-5; reuse protected assets and existing confirmation. No inferred
  priorities, blanket library bans, extra approval lifecycle or changes to existing confirmed plans.

  **Verify:** `test:agreement-tolerance`, `test:agreement-final-review`, `test:agreement-boundaries`
  and relevant `test:agreement-compatibility` cases through the focused runner paths in requirements.
  Replay one revision and one details-only answer; observe the resulting agreement and pending state.
  Distinguish structural fixtures from actual host behavior; do not claim model compliance from text tests.

  **Stop/escalate when:** the proposed wording changes a confirmed interpretation, an active project
  contract conflicts, or the template/reader would silently assign authority to old unclassified plans.

  </details>

## Phase 2: Consume priority decisions without false completion

- [x] 2.1 Apply the agreement through existing execution decision owners (REQ-3, REQ-4, RISK-2, RISK-4) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Must conflicts reach the operator, Should reaches the existing orchestrator, Could
  stays with the implementor; confirmed alternatives and routine in-bounds work proceed without prompts.

  **Likely touchpoints:** CI skill/coordinator guidance, autopilot guidance, relevant unattended/factory
  handoff guidance, and focused planning/consumer contract tests.

  **Constraints:** DEC-2/DEC-3. No new reviewer, runtime monitor, resource budget or sibling criteria.
  Coordinate shared writes with bda2c6; this step defines decision semantics, not progress intervention.

  **Verify:** `test:agreement-priority-routing` and `test:agreement-boundaries`; include the operator-
  unavailable case, optional omission instead of crossing a limit, and independent admitted work.

  **Stop/escalate when:** implementing the rule would bypass an existing human-only gate, transfer
  a project contract's ownership, or conflict with bda2c6's confirmed consumer interface.

  </details>

- [x] 2.2 Integrate explicit dispositions with truthful completion and resume (REQ-5, REQ-6, RISK-2, RISK-3, RISK-5) [after: 2.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an authorized optional omission can resolve the agreed branch and allow completion,
  while the handback states what was not delivered and required dependent outcomes remain protected.

  **Likely touchpoints:** existing PlanState, CI coordination/decision records, evidence/completion/
  archive readers only where directly needed; current PlanState/PlanningContext/CI tests.

  **Constraints:** DEC-4/DEC-5; no fake passing functional evidence, implicit priority, silent criteria
  rewrite, second disposition ledger or generalized waiver framework. Existing plans retain behavior.

  **Verify:** `test:agreement-dispositions` and `test:agreement-compatibility` in disposable real-Git
  plans. Exercise optional omission, owner mismatch, Must omission refusal, resume, shared steps and
  a Must dependent on omitted functionality; verify final disposition is distinct from test status.

  **Stop/escalate when:** the smallest local integration cannot preserve the existing criteria/
  evidence contract, or the skip invalidates a required outcome with no confirmed alternative.

  </details>

## Phase 3: Publish and demonstrate the complete agreement

- [x] 3.1 Synchronize native consumers, update owning docs and demonstrate the combined behavior (REQ-1, REQ-2, REQ-3, REQ-4, REQ-5, REQ-6, RISK-4, RISK-5, RISK-6) [after: 2.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** affected native packages carry the same agreement; the operator can see the final
  requirement review, priority-specific tradeoffs and a truthful delivered/omitted handback.

  **Likely touchpoints:** `scripts/skalary/Sync-PluginScripts.ps1`, affected native assets, focused
  installed-consumer tests, plan-workflow/autopilot/unattended/factory design notes where affected,
  direct-workflow architecture note and existing operator guide.

  **Constraints:** no plugin shadow copies, real provider changes, paid benchmark or implementation
  of bda2c6 monitoring. Documentation reflects actual supported routes and evidence limitations.

  **Verify:** reuse compatible results for all six `agreement-*` IDs, run focused installed parity
  checks, and observe bounded status/library scenarios in the local App context. Required whole-plan
  review remains `review:cr` under the normal CI owner, not a new approval gate.

  **Stop/escalate when:** native consumer parity, current proof or a supported route remains missing.
  Report the gap rather than claim host-wide behavior from static fixtures.

  </details>

## Validation and delivery boundaries

Use the narrowest affected test selectors in assets/requirements.md and reuse compatible proof.
Target five minutes total selected validation including setup/waits. Before exceeding ten minutes,
identify the affected criterion, shorter alternatives and why they cannot prove it, or report the
evidence incomplete. This does not extend command deadlines or agent budgets.

No human infrastructure step, publication, merge, deployment, paid eval or unattended delivery grant
is requested by this plan. Normal execution admission and whole-plan finalization remain unchanged.
