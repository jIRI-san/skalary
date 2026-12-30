# ea7639: Project wiki hierarchy and automatic filing
<!-- plan-id: ea7639 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:8bdbbd7b687ff2d0b8fb9bb9000fd8590bf8aa47d884e742fe3791cd78eea133 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context | container -->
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

## Phase 1: Capture into a browsable project tree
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

- [ ] 1.1 File a capture into a named project path and open it in Wiki Overview (REQ-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** In a disposable vault, a capture with an explicit path under an existing project creates the needed child topics; the tree opens that note without mixing in a same-named area from another project.

  **Likely touchpoints:** `Invoke-PersonalWiki.ps1`, `WikiOverview.ps1`, `pw-topic`, `pw-capture`, Wiki Overview assets and native canvas fixture.

  **Constraints:** Keep capture and browsing bound to the selected vault. Enforce the depth limit on writes. Use topic IDs, not paths, in the canvas. No migration or model-inferred branching is needed for this slice.

  **Verify:** `test:PersonalWiki.ProjectTree` through the disposable native canvas fixture.

  </details>

## Phase 2: Automatically file new captures
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Route new captures and create evidenced branches within the chosen project (REQ-2, REQ-3, RISK-1, RISK-2, RISK-3) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Pathless captures file into the deepest clear match, use a distinct saved capture to support an inferred new area, and fall back without creating a speculative branch.

  **Likely touchpoints:** Capture skill guidance, project-scoped summary lookup and capture write helper, native capture fixtures, Personal Wiki design note.

  **Constraints:** Preserve the allowed source read and file only after resolving the vault and project. Do not create project roots, relocate prior captures, or enable work-meeting auto-creation. Reject invalid proposals before any branch or note write.

  **Verify:** `test:PersonalWiki.ProjectRouting`, `test:PersonalWiki.ProjectRoutingGuards`. Use controlled input and verify the capture skill calls the validated write route; fixtures do not measure model accuracy.

  **Stop/escalate when:** The agent cannot obtain bounded candidate summaries through the admitted personal capture path or the write route cannot recheck the source, root and evidence before mutation.

  </details>
