# ce2915: Custom Teams meeting rules in pwiki
<!-- plan-id: ce2915 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:9f6c3353d10371cc1d01ac9214df18fe6d5827bc4bd4132bb3ec60e5fe9800ad -->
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

## Phase 1: Rule-generated review tasks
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

- [x] 1.1 Save one chat rule and surface its meeting review task in the morning brief (REQ-1, RISK-1) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** a named rule saved through the `/pw-config` flow produces one undated, source-linked task with a short match note from one eligible synthetic transcript occurrence. The next generated weekday brief includes the task.

  **Likely touchpoints:** `pw-config`, `pw-meetings` scheduled visit guidance, `Invoke-PersonalWiki.ps1`, `ScheduledSync.ps1`, and the packaged `PersonalWiki.Tests.ps1` fixture path.

  **Constraints:** add the rule result to the already approved scheduled transcript path; no new job, provider, or authorization. Validate the result against selected vault, eligible occurrence and exact artifact. Create a canonical Markdown checkbox plus context independently of topic routing; keep ordinary imported actions distinct. Reuse `WriteMorningBrief`; do not rewrite existing snapshots or add due dates.

  **Verify:** Pester `PersonalWiki.Tests.ps1`, `test:PersonalWiki.MeetingRuleTask`. Drive the packaged helper from saved rule to approved synthetic visit to generated brief; verify a readable exact source link and a paraphrase, not a retained transcript.

  **Stop/escalate when:** the documented host route cannot read the exact eligible transcript without saving or attaching raw content. Report the gap; do not route around it with a different evidence source.

  </details>
- [x] 1.2 Manage and apply multiple rules without duplicate tasks or broader access (REQ-2, RISK-1, RISK-2) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** list, add, edit, and pause rules in chat; apply all enabled rules to each admitted transcript; leave existing edited or completed tasks unchanged during overlaps, retries, and renames.

  **Likely touchpoints:** the same config and scheduled path as 1.1; `MeetingRecords.ps1` for coexistence; scheduled fixtures; personal wiki design note.

  **Constraints:** stable rule IDs, pinned rule-set revision, bounded typed outcomes, no backfill of settled meetings, no fabricated negative when an eligible transcript was not evaluated. A stale or unconfirmed result must not be written. Keep checkpoint and ordinary filing semantics as specified in DEC-2 and DEC-4.

  **Verify:** Pester `PersonalWiki.Tests.ps1`, `test:PersonalWiki.MeetingRuleLifecycle` and `test:PersonalWiki.MeetingRuleAdmission`. Cover multiple matches, no match, pause and rename, overlap after task completion, absent approval or unreadable evidence, and stale rule-set rejection.

  **Stop/escalate when:** the existing overlap/settled-record logic would discard a failed rule outcome or an approved recap-only job would be granted transcript access by enabling a rule.

  </details>

## Phase 2: Show why the task exists
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Show saved rule matches in Wiki Overview (REQ-3, RISK-3) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** identify the rule, meeting and short reason together in the bound vault's Meeting review view, including after task completion or a rule rename.

  **Likely touchpoints:** `WikiOverview.ps1`, the native `wiki-overview` provider and renderer, `PersonalWikiCanvas.Tests.ps1`, and the personal wiki design note.

  **Constraints:** project saved local metadata; no provider reads, transcript data, prompt editing, or new top-level canvas. Preserve the existing meeting review controls. Use approved existing source-link handling if linking out.

  **Verify:** Pester `PersonalWikiCanvas.Tests.ps1`, `test:PersonalWiki.MeetingRuleOverview`; drive the native fixture to show two named matches, read saved attribution after a rename and task completion, and verify the existing review still loads without rule configuration.

  </details>
