# 9d02b9: CI recovery closeout
<!-- plan-id: 9d02b9 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:2cc292298927c5a2d2a0f5fb9203d2dff4fb7383f7ef8d632eaffabb31d5e0f9 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: none -->

## Archival disposition

Archived as unfinished on 2026-12-18 at the operator's explicit selection of
**Archive as unfinished (Recommended)**. This removes the plan from active work;
it does not claim successful finalization or resolution of the two findings in
[the final review](assets/reviews/final.md).

Outstanding findings: valid owner checklist progress can block history closeout,
and history validation does not enforce the accepted slice's repository binding.
Preserve the completed-step marks, protected criteria, review and journal as history.
No fixes, renewed review, execution acceptance or publication are authorized by this archival.

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
  Capture needed outcomes and acceptable simpler alternatives before stricter design; distinguish
  optional quality improvements and planner-added precision from operator intent.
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
- Review results — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: History-only recovery closeout
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 1.1 Deliver the usable history-only closeout operation (REQ-1, REQ-2, RISK-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** first runnable usable slice: an ordinary App recovery fixture with a checked owner
  step and no accepted worker slice can append a truthful terminal/refused closeout and return
  history-only status. Ordinary resume still refuses. No real catalog mutation gates this slice.

  **Likely touchpoints:** canonical `scripts/skalary/CoordinationJournal.psm1`,
  existing `tests/skalary/CiCoordination.Tests.ps1` and `tests/skalary/AppCi.Tests.ps1`,
  declared generated script bundles, and directly affected journal/interface notes.

  **Constraints:** reuse existing declaration/confinement/append validation; return no executable
  handle or accepted state. Preserve strict ordinary resume, atomic worker acceptance, human gates,
  archived read-only behavior and the original journal prefix. No arbitrary repair/source-only
  acceptance switch, new event schema, store, dependency or installed-copy edit. Regenerate affected
  script bundles through `scripts/skalary/Sync-PluginScripts.ps1`; no installation.

  **Verify:** add `test:CiCoordinator.RecoveryCloseout` and
  `test:CiCoordinator.RecoveryCloseoutBoundary` for positive closeout, exact prefix preservation,
  idempotence/conflict and focused integrity/refusal cases. Reuse
  `test:CoordinationJournal.ResumeAndRedaction` and `test:CiCoordinator.SliceScope`.
  Add `test:AppCi.RecoveryCloseoutNative` to exercise the shipped helper from a disposable native
  fixture, not an installed consumer. Select only these named cases in the existing focused runner.

  **Stop/escalate when:** success requires restored acceptance, a changed criteria/authority promise,
  a returned writer/revision-set handle, a new receipt/schema, weakened normal guards, or unadmitted
  source. Preserve useful source and return to scoped planning instead of expanding the operation.

  </details>
- [x] 1.2 Close original history and align the handoff guidance (REQ-2, REQ-3, REQ-4, RISK-1, RISK-2, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation and owner-handoff contract</summary>

  **Outcome:** the original catalog run has an honest history-only terminal refusal, and native
  coordinator/worker instructions consistently describe review ownership, atomic progress and
  confined temporary test outputs without creating a resumable owner-acceptance pathway.

  **Owner prerequisite before worker dispatch:** after 1.1 is accepted and committed, the original
  coordinator alone performs the exact REQ-4 application described in `assets/design.md`.
  Recheck both criteria baselines, original source invariance and writer identity; use the admitted
  updated helper, verify its actual result and exact appended event, then commit the original
  journal/handback metadata. This is owner journal maintenance, not a worker assignment.
  Do not dispatch 1.2 until that record exists and the owner checkout is clean.

  **Likely touchpoints:** `plugins/continue-implementation/skills/ci/assets/app-coordinator.md`,
  `plugins/autopilot/agents/autopilot.agent.md`, relevant CI/autopilot guidance only where needed,
  `tests/skalary/AppCi.Tests.ps1`, declared generated bundles and directly related design/architecture
  notes. The worker may read the recorded catalog closeout but never write that foreign journal.

  **Constraints:** name same-context review ownership and report write scope before dispatch.
  Preserve source/progress atomicity and source-only refusal; stop incompatible assignments rather
  than borrowing the owner's live review. A paired temporary evidence-result file is not a workflow
  authority receipt. No new role, install, settings change, publication, benchmark retry or live run.

  **Verify:** `test:AppCi.WorkerKickoff`, `test:AppCi.RecoveryCloseoutNative`, compatible
  `test:CiCoordinator.RecoveryCloseoutBoundary` and `test:CiCoordinator.SliceScope`.
  Check the exact REQ-4 history marker and original owner/run/source refs. These are current
  fixture/text/history observations, not live model compliance or old-review authority.

  **Stop/escalate when:** original owner/source/admitted helper checks fail, actual closeout is
  absent, the old journal requires execution acceptance, or a proposed guidance change changes
  proof ownership beyond this bounded contract. Retain accepted 1.1 and keep 1.2 open.

  </details>

## Validation and finalization

Use the existing `scripts/skalary/Run-UnitTests.ps1` with exact evidence selectors, grouped by the
two affected test files. Pair `-EvidenceTestId` with a confined ignored temporary
`-EvidenceResultPath`; inspect and remove the exact output. Reuse compatible current results.
Target five minutes total selected validation including setup; record actual elapsed and scope.
Before exceeding ten minutes, explain the missing criterion and shorter alternatives or stop
incomplete. Keep existing command deadlines.

No separate per-step live review is added. Normal `/ci` whole-plan finalization still requires
current evidence and one source-bound `review:cr` of this fix. The original catalog review is
unchanged history and is not rerun or reconstructed. No benchmark-plan archive, trial, publication,
native installation or future-campaign admission is part of completion.
