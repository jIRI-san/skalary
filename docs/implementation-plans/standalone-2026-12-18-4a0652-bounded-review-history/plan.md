# 4a0652: Keep review history usable within its view budget
<!-- plan-id: 4a0652 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:e2da3bb1542a33a0600087f90001b4dbc1391e878ebc0047606e53a18af8f2fd -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: none -->

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
  Capture needed outcomes and acceptable simpler alternatives before stricter design; distinguish
  optional quality improvements and planner-added precision from operator intent.
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Begin as an evolving RFC: present feasible approaches and relevant sketches in the conversation
  before detailed criteria/steps; retain tradeoffs, operator feedback and the selected direction here.
  Selection guides drafting; the normal final confirmation remains required.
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
- Saved reviews, when needed — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Usable bounded history projection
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

- [x] 1.1 Display a bounded recent subset with explicit omissions and retained files (REQ-1, RISK-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an over-budget valid repository history remains useful in the existing drawer: recently updated records fit within 8 MiB, omitted count and storage access are explicit, and every stored file is unchanged by reading.

  **Likely touchpoints:** scripts/skalary/ReviewHistory.ps1 and Read-PlanningCanvas.ps1; canvas renderer.mjs; existing Pester/Node fixtures; canvas/review design notes; native bundle generator and affected package/catalog metadata.

  **Constraints:** retain current storage, 1 MiB per-run and 8 MiB view budgets, secret/path guards and error separation. Select by file-update recency with deterministic ties before deserializing the chosen subset; expose omissions and do not claim omitted files were validated. No deletion, database, cache service, background compaction, in-canvas older-run browser or live App qualification.

  **Verify:** add `test:CanvasReviewHistoryBoundedView` to the existing fixture route, covering below/at/above budget, updated old runs, ties, omitted counts, unchanged file hashes and selected corrupt/unsafe records. Run `.\scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\PlanningExecutionCanvas.Tests.ps1 -TestName '*test:CanvasReviewHistoryBoundedView*'`; run existing `'*test:CanvasReviewHistory *'` separately if the combined selector exceeds the existing focused limit. Reuse one result only where it proves each criterion at compatible
  current source and scope. Target five minutes total elapsed including setup and waits; handback
  reports actual elapsed and limitations. Before exceeding ten elapsed minutes, name the criterion,
  shorter alternatives and why none can obtain required proof, or report evidence incomplete.
  This is authoring/reporting guidance, not timeout extensions or agent cancellation signals;
  preserve deterministic command timeouts, current typed evidence, required review and human/publication gates.

  **Stop/escalate when:** the subset requires weakening a secret/path guard, silently skipping a selected invalid record, changing the budgets or adding a persistence/navigation subsystem. Coordinate the shared renderer/test files with plan 3c134f instead of overwriting concurrent edits.

  </details>
