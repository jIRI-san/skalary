# f98613: Model and harness comparison benchmark
<!-- plan-id: f98613 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:2f62ea7d4c99c658772cdf739eca7d7fc389b787d9d223b06e25edf0b3d6825c -->
<!-- epic: 244119 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

Planning state is determined by the header markers, advanced only by the installed owner after the
normal review and operator confirmation. Interview selections alone are not an execution baseline.

- [Intent and selected operator wording](assets/intent.md)
- [Domain](assets/domain.md)
- [Design and estimates](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References](assets/references.md)

This planning conversation authorizes no paid run, skill edit, model binding change or `/ci` execution.
First demonstration: an offline, explicitly synthetic comparison report. Real App qualification
and pilot proof remain dependent outcomes, never inferred from offline replay.

## Phase 1: Qualify the boundary and freeze the task

- [ ] 1.1 Establish App admission facts without paid execution (REQ-1, REQ-5, REQ-7, RISK-1, RISK-2, RISK-6, RISK-7) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** name an evidenced existing App route for per-arm skill isolation, test-only operator
  interaction, disposable write containment, exact usage attribution and enforceable credit bounds,
  or report the concrete unsupported prerequisite. This unblocks live admission, not offline work.

  **Likely touchpoints:** existing App/native plugin interfaces, current model/configuration owner,
  operator guide qualification section, focused offline admission tests.

  **Constraints:** no paid smoke, global setting mutation, installed-cache surgery, SDK substitution
  or new budget/control-plane service. Coordinate shared runner changes rather than making them.

  **Verify:** `test:ModelHarnessBenchmark.Admission` and `test:ModelHarnessBenchmark.Budget`
  cover rejected/incomplete evidence offline; `review:dr` checks the actual named host evidence,
  without mistaking fixtures for runtime support.

  **Stop/escalate when:** any live prerequisite is unsupported or unobservable. Leave live admission
  blocked; independent 1.2 and Phase 2 remain permitted after normal plan confirmation.
  </details>

- [ ] 1.2 Build the frozen task, answer card, rubric and outcome checks (REQ-2, REQ-4, RISK-2, RISK-4, RISK-5) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** one runnable offline Node task tracker and exact initial task truth, fixed scripted
  answers, independent outcome checks and evaluator-only synthetic/reference artifacts.

  **Likely touchpoints:** `tests/evals/fixtures/model-harness-benchmark/`,
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`.

  **Constraints:** dependency-free; freeze task and rubric before any measured run. Reference
  solutions/withheld tests stay out of agent inputs. Simulated decisions confer no real authority.

  **Verify:** `test:ModelHarnessBenchmark.Fixture` proves reference success and seeded bad behavior
  rejection; `test:ModelHarnessBenchmark.ScriptedOperator` proves fixed answers and unknown-question
  stops. Use the existing focused Pester runner with these exact selectors and Node built-in tests.

  **Stop/escalate when:** proposed task truth or permitted script answers would change the confirmed
  agreement. Reconfirm affected criteria instead of making an easier fixture.
  </details>

## Phase 2: Demonstrate comparison without model calls

- [ ] 2.1 Implement the small offline comparison/report owner (REQ-3, REQ-4, REQ-5, REQ-7, RISK-3, RISK-4, RISK-7) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** first usable end-to-end demo: explicit synthetic trial records produce a readable
  comparison with scores, outcome failures, cost completeness, cumulative usage and clear limitations.
  Invalid/incompatible evidence fails explicitly rather than passing.

  **Likely touchpoints:** `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`, focused test file
  and synthetic recordings. Reuse existing suitable parsing/accounting helpers, not migration internals.

  **Constraints:** no LLM/auth/provisioning calls or build/test premium wiring. Private minimal record,
  no schema registry or general runner. Usage must be attributed, deduplicated and labelled synthetic
  or live; aggregate totals cannot impersonate per-trial evidence.

  **Verify:** `test:ModelHarnessBenchmark.Comparability`, `test:ModelHarnessBenchmark.QualityReport`,
  `test:ModelHarnessBenchmark.Budget`, `test:ModelHarnessBenchmark.OfflineBoundary`. Cover identity
  drift, mixed changes, no results, conflicting scores, failed tests, missing/duplicate usage and
  attempted fourth-trial admission. A synthetic report is not actual model-performance evidence.

  **Stop/escalate when:** required input cannot come from an existing qualified owner, or a proposed
  shared runner change overlaps 5bcf79. Report that boundary instead of adding an adapter framework.
  </details>

- [ ] 2.2 Document the native procedure and demonstrate offline handback (REQ-4, REQ-6, REQ-7, REQ-8, RISK-5, RISK-7) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** an operator can prepare the same task, interpret the synthetic comparison and see
  precisely why a live route is admitted or blocked. Include baseline/candidate/adaptation/retest
  procedure, later setup comparison, budget accounting and publication/non-promotion boundaries.

  **Likely touchpoints:** `docs/operator-guide/model-harness-benchmark.md`,
  `docs/design-notes/architecture/plugin-evals.design.md`, report fixture.

  **Constraints:** no second-setup coverage or App/CLI parity claim. Retain task truth when generated
  plans are flawed. No unrequested seeded live trial, paid rerun or automatic candidate edit.

  **Verify:** `file:docs/operator-guide/model-harness-benchmark.md#exists`; reuse compatible current
  `test:ModelHarnessBenchmark.QualityReport` / `test:ModelHarnessBenchmark.Comparability`;
  `review:cr` checks guide/report alignment with criteria.

  **Stop/escalate when:** documentation would promise unsupported host controls or treat mock
  approvals as real authorization.
  </details>

## Phase 3: Human-authorized, bounded App pilot

- [ ] 3.1 Authorize a qualified App pilot (REQ-1, REQ-5, RISK-1, RISK-2, RISK-6) [after: 1.1, 2.2] @human `S`
  <details><summary>Human admission</summary>

  **Steps:**
  1. Review actual qualification evidence, disposable execution boundary and unchanged High setup.
  2. Confirm exact frozen task/skill revisions, accountable child/grader/adaptation costs and supported
     enforcement within 10,000 credits. Unknown or soft-only enforcement cannot be accepted as proof.
  3. Explicitly authorize up to three individual trials; no publication, installation or deployment.

  **Verify:** actual App controls support every prerequisite and the operator grants run authority.
  An unavailable prerequisite leaves this step pending and requires scoped CIP to change the promise.

  **Rollback:** withdraw authorization before spending; preserve offline work. Already incurred
  charges cannot be reversed. Stop admitted work through its supported owner, not a new trial.
  </details>

- [ ] 3.2 Run skill-free and current-skill trials sequentially (REQ-3, REQ-4, REQ-5, REQ-6, RISK-3, RISK-5, RISK-8) [after: 3.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** up to two real App planning-to-implementation results on the frozen setup, each with
  plan/diff/outcome evidence, scores and settled per-trial/cumulative AI-credit spend reported before
  the next paid action. Failure remains evidence, not a retry invitation.

  **Likely touchpoints:** disposable trial workspaces and the explicit local campaign directory.

  **Constraints:** use qualified existing App routes; no actual benchmark implementation in Skalary's
  product tree. Retain genuine skill isolation and fixed answer card. Charge all nested/grader work.

  **Verify:** live evidence reviewed under `review:cr`; offline comparison checks current records
  using the same tested rules. Report exact usage sources and unexercised defect-handling coverage.

  **Stop/escalate when:** real gate/unknown question, changed setup, unknown usage, enforcement loss
  or insufficient remaining budget occurs. Count started failed/interrupted trials; no replacement.
  </details>

- [ ] 3.3 Select an evidence-led candidate adaptation or leave the slot unused (REQ-6, REQ-8, RISK-4, RISK-8) [after: 3.2] @human `S`
  <details><summary>Human adaptation choice</summary>

  **Steps:**
  1. Review baseline/current evidence and the smallest proposed skill adaptation.
  2. Select its exact bounded scope for a disposable candidate revision, or decline adaptation.
  3. Check remaining trial/credit allowance, including adaptation and grading costs; do not reset it.

  **Verify:** the selected change has observed rationale and explicit authority, or the handback
  states no justified/authorized adaptation and leaves the third slot unused without claiming retest.

  **Rollback:** decline candidate edits; retain both earlier results. No production skill promotion
  or model-binding change follows from this choice.
  </details>

- [ ] 3.4 Measure the selected adaptation and deliver honest handback (REQ-3, REQ-4, REQ-5, REQ-6, REQ-8, RISK-3, RISK-4, RISK-8) [after: 3.3] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** if selected and admissible, one isolated candidate revision and its final App trial;
  otherwise an explicit unused-slot handback. Report every trial, campaign cost, evidence limits,
  regressions and observed skill contribution without statistical superiority or automatic promotion.

  **Likely touchpoints:** disposable candidate skills/fixture and local campaign report; no model policy.

  **Constraints:** no fourth trial or unaccounted retry. Preserve initial task/rubric/setup and
  current production skills. A future model/harness campaign needs its own explicit budget decision.

  **Verify:** `review:cr` inspects candidate scope and current evidence; `review:dr` checks handback
  against the selected agreement. Record actual charged review/grader work. Offline report success
  never substitutes for missing live qualification or adaptation/retest.

  **Stop/escalate when:** the selected adaptation touches another owner's scope, changes task truth,
  cannot stay in the cap, or lacks a supported App installation/isolation route.
  </details>

## Validation scope

Implement proposed test IDs in the one focused Pester file; use
`scripts/skalary/Run-UnitTests.ps1 -TestPath tests/evals/ModelHarnessBenchmark.Tests.ps1`
with exact `-EvidenceTestId` selectors for affected criteria. Keep deterministic checks offline and
within existing command deadlines. Reuse compatible current evidence, not repeated model runs.
Target five minutes total selected validation including setup; before ten minutes, explain why
shorter checks cannot provide required proof or report incomplete evidence. No deadline extension.
