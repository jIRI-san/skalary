# a74026: Terminal feedback analyzer agent
<!-- plan-id: a74026 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:4fbcd860126792060af197851dcf5098ec4b088871a102505e71ba32f850b55d -->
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

## Phase 1: Run the existing handoff with a dedicated analyzer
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

- [x] 1.1 Run one live disposable App handoff through the installed profile (REQ-1, RISK-1, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The operator-selected, authorized analyzer session returns one validated assessment for one terminal feedback request generated from disposable evidence.

  **Likely touchpoints:** `plugins/continue-implementation/agents/terminal-feedback-analyzer.agent.md`, CI plugin manifest/catalog, and the existing `terminal-feedback.md` contract and admission guidance.

  **Constraints:** Keep one shared analyzer contract and existing receiver invocation. Preserve the approved destination and authorized exact artifact refs. Use the existing reader and validator; no provider writes, delegated agents, or mutation authority. Tool filtering is not a sandbox for shell commands.

  **Verify:** `file:docs/implementation-plans/standalone-2026-12-31-a74026-terminal-feedback-analyzer/assets/logs/live-app-handoff.md#exists` with host-observed loaded profile and destination, disposable ref identities, one keyed admission, and one matching validator-accepted assessment. Fixture callbacks, self-report alone, and queue admission alone do not pass.

  **Stop/escalate when:** The App cannot expose the installed profile or its loaded identity, disposable receiver and exact reads are not authorized, or no matching assessment can be observed. Leave the live criterion open; do not stand in a generic receiver or resend.

  </details>
- [ ] 1.2 Confirm transport compatibility and update operating guidance (REQ-2, RISK-2) [after: 1.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Guidance shows how to select the new profile for new opt-ins and explains what stays unchanged for admitted runs and on-demand advice.

  **Constraints:** No migration, schema change, new permission grant, status change, or model routing change. Preserve pending and reconciliation behavior.

  **Verify:** `test:FactoryFeedback.TerminalReplay` via the matching Pester cases in `tests/skalary/TerminalFeedback.Tests.ps1`, including unauthorized refs and uncertain delivery; inspect the unchanged on-demand path and update the terminal advice design note.

  </details>
