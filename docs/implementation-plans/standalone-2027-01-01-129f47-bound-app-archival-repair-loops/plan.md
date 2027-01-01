# 129f47: Bound App archival repair loops
<!-- plan-id: 129f47 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:cbcfc8027a54d70c6251f802f9a00e0cdf72eef7071f7e1dd19ae5cc58e5ffc7 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
  Summarize the operator's request; do not copy chat or retain sensitive details.
  Preserve the original meaning and intent, including scope, constraints and decisions.
  Capture needed outcomes and acceptable simpler alternatives before stricter design; distinguish
  optional quality improvements and planner-added precision from operator intent.
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Begin as an evolving RFC: present feasible approaches and relevant sketches in the conversation
  before detailed criteria/steps; retain tradeoffs, operator feedback and the selected direction here.
  Selection guides drafting; the normal final confirmation remains required.
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
  Inventory existing plan-level estimates in this RFC. Use estimated AI usage instead of human
  implementation hours/days: a rounded low-high AI-credit range, confidence, assumed model mix,
  pricing source/date, token-scenario or comparable-run basis, scope/exclusions and main range drivers.
  Include remaining implementation, orchestration, verification, reviews and likely fix/retry passes;
  exclude planning already spent. Follow CIP's calculation/calibration guidance; missing usage or an
  unsupported estimate is unknown, not zero. Preserve historical estimates as history without silently
  rewriting confirmed assets. Keep separate complexity (1-10 with integration/uncertainty rationale).
  These are advisory planning prose, not measured spend, spending caps, model settings, runtime budgets
  or admission gates; existing step sizes and decision-option `effort: <1-10>` retain their meanings.
- Requirements — [assets/requirements.md](assets/requirements.md)
  Final review presents every REQ ID, outcome, acceptable alternatives, validation and explicit
  operator-assigned Must/Should/Could priority. Missing/ambiguous priority or details-only answers
  leave confirmation pending; revisions return to the same final confirmation.
  Keep the first four columns and append `Operator priority`. Explicit acceptance branches use
  `Delivered: ...`, `Alternative: ...`, `Omitted: ...`, separated by `<br>`; every functional branch
  needs typed evidence. A priority alone grants no omission branch; unlabelled legacy criteria stay strict.
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
  Record relevant change impacts, applicable limits with source/owner and selected plan-local bounds.
  Examples are not blanket bans; a plan cannot silently override a separately owned project limit.
- References — [assets/references.md](assets/references.md)
- Saved reviews, when needed — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Bound archival sign-off
<!-- worktree: (recorded by /ci when worktree is created) -->
<!-- First slice: its default acceptance boundary is one runnable, usable end-to-end behavior in a
     permitted environment and its observable result. Include only work necessary for that behavior;
     do not put separate speculative prerequisites before it. If no runnable behavior is feasible,
     name the concrete blocker and make the first step the smallest action that removes it. Use a
     distinct requirement and narrow proof where needed so later scope does not gate this slice. -->
<!-- Steps with no [after:] annotation can start immediately, including later phases.
     The coordinator declares disjoint write paths before parallel dispatch; shared/unknown writers wait.
     A human gate blocks its explicit dependents, not unrelated later work. -->
<!-- Roles: @ai-agent (default, not annotated) or @human (explicit). Put any required human action
     in the slice it gates; Test-Plan.ps1 requires Steps, Verify, and Rollback in its details.
     Nontrivial AI steps carry a compact details block with Outcome, Likely touchpoints, Constraints,
     Verify, and—when uncertain or high risk—Stop/escalate when. Omit it for self-explanatory S work. -->
<!-- Sizes: S (< 30 min) · M (30 min – 2 h) · L (2 h+) -->
<!-- Point legend: S=1, M=2, L=3 (phase-budget cap comes from the phase-budget-points marker; default 6) -->

- [x] 1.1 Run one bounded automatic repair and sign-off retry (REQ-1, RISK-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** a local App coordinator can recover from one failed sign-off without a second prompt; exhausted attempts stop before a new worker starts.

  **Likely touchpoints:** App coordinator guidance, existing finalization admission and owner handoff, `CiCoordination.Tests.ps1`, direct-workflow notes.

  **Constraints:** preserve live exact-source review, criteria, runtime checks and effect permissions. Reuse existing owner context and observed review references; no mandatory journal, new service or history-as-approval.

  **Verify:** `test:CiCoordinator.BoundedArchiveRetry` in `tests\skalary\CiCoordination.Tests.ps1`, using disposable Git sources and the actual App admission check with simulated review results and dispatch.

  **Stop/escalate when:** a prior review may still be active, the owner cannot establish consumed attempts or authorization from inspected records, or the repair changes a confirmed promise.

  </details>
- [x] 1.2 Surface an evidence-backed exhaustion decision (REQ-3, RISK-2, RISK-3) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the operator sees what passed, what failed and why, and chooses one bounded continuation, plan inspection, or stop.

  **Likely touchpoints:** App coordinator and existing decision/handback interface; `CiCoordination.Tests.ps1`.

  **Constraints:** planning inspection is read-only until the operator approves a specific criteria change; retain working source and passed evidence.

  **Verify:** `test:CiCoordinator.ArchiveExhaustionDecision` in `tests\skalary\CiCoordination.Tests.ps1`.

  **Stop/escalate when:** there is no credible new repair hypothesis, required evidence is unavailable, or confirmation would alter a separate human/effect gate.

  </details>

## Phase 2: Catch and reuse boundary lessons
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Carry focused contract proof from implementor to sign-off (REQ-2, RISK-4) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a handback for a changed shared boundary names its affected paths and includes a focused negative case or an explicit coverage gap. Exact-source sign-off receives the relevant added regressions.

  **Likely touchpoints:** existing local implementor and App coordinator guidance, assignment and handback fixtures.

  **Constraints:** do not widen a slice unilaterally, duplicate compatible proof, or require a model review or a blanket matrix.

  **Verify:** `test:CiCoordinator.ArchiveContractProof` in `tests\skalary\CiCoordination.Tests.ps1`.

  </details>
- [ ] 2.2 Reuse exhaustion cases in future planning (REQ-4, RISK-3) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a later planner can turn one cited case into a narrower boundary risk or proof suggestion, without treating historical advice as policy.

  **Likely touchpoints:** existing owner handback, native terminal feedback guidance, CIP historical-intent guidance, and focused advice fixture.

  **Constraints:** read selected allowed evidence only; no automatic receiver enrollment, criteria edits, or new store.

  **Verify:** `test:RunAdvice.ArchivePlanningLesson` in `tests\skalary\RunAdvice.Tests.ps1`.

  </details>
