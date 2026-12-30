# 35cc83: Personal wiki document capture and Teams intake
<!-- plan-id: 35cc83 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:cba93ce7204db7f1a8dfd891fc66a0ad2b080e6a1bdcf3d549d9262abd265998 -->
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

## Phase 1: Save guides and route them to repository-bound topics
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

- [x] 1.1 Save a selected guide and its attachments into an explicit wiki destination (REQ-1, RISK-2, RISK-4) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the native save path copies one guide/explanation with an image into an
  explicitly chosen existing topic or Inbox. It remains readable after temporary source
  files are removed. This is the first usable slice, not whole-plan completion.

  **Likely touchpoints:** new `plugins/personal-wiki/skills/pw-save/SKILL.md`, the shared
  helper and a focused plugin-owned capture file if useful, native manifest/catalog,
  `tests/skalary/PersonalWiki.Tests.ps1`, and the personal-wiki design note.

  **Constraints:** DEC-2, DEC-4, DEC-6, DEC-9. Preserve original bytes or selected Markdown
  explanation and explicitly associated attachments; use local links. Keep existing
  captures and hand edits. Report unavailable inputs and incomplete results explicitly.
  No new provider access, binary renderer, full-conversation export or external crawler.

  **Verify:** add `test:PersonalWiki.DocumentCapture` in the existing native-package fixture.
  Run `scripts/skalary/Run-UnitTests.ps1 -TestPath tests/skalary/PersonalWiki.Tests.ps1
  -TestName '*test:PersonalWiki.DocumentCapture*'`. Include original bytes, selected
  explanation, attachment relocation, unchanged/changed repeats and unavailable input.
  Target five minutes elapsed including setup; before ten minutes report missing proof
  and shorter alternatives rather than widen the test route. Retain focused command
  timeouts and report actual elapsed/selectors in the implementation handback.

  **Stop/escalate when:** selected content cannot be identified, required files cannot be
  read through the host's permitted route, or a proposed shortcut loses included
  attachments or crosses the selected scope.

  </details>
- [x] 1.2 Bind topics to repositories and offer top-level destinations on no unique match (REQ-2, RISK-3) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** saves from either repository bound to a topic route there. Unmatched or
  ambiguous saves ask for an existing top-level topic or Inbox.

  **Likely touchpoints:** `pw-topic`, `pw-save`, topic catalog/metadata and capture helper,
  native manifest as needed, existing personal wiki fixtures and design note.

  **Constraints:** DEC-1, DEC-2, DEC-5, DEC-9, DEC-10. Keep legacy topic headers and
  unbound topics readable. Explicit destination overrides a match without changing
  bindings. Use sanitized origin identity, not local folder names or branch names.
  Selection does not create a topic or switch personal/work scopes.

  **Verify:** add `test:PersonalWiki.ProjectRouting`; run the same focused runner/file
  with `-TestName '*test:PersonalWiki.ProjectRouting*'`. Cover multiple repositories,
  equivalent origins/worktrees, explicit override, no/ambiguous match, top-level unbound
  topic and Inbox selection, legacy topic, and changed destination.

  **Stop/escalate when:** repository identity requires a new authentication/provider
  subsystem or reliable routing would require a breaking topic migration.
  </details>

## Phase 2: Find saved documents
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Expose captured guides through existing local search and Wiki Overview (REQ-3, RISK-6) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a saved guide appears in title/summary search and in its topic or Inbox
  browse view, with a durable original/attachment location.

  **Likely touchpoints:** shared search reader, `WikiOverview.ps1`, existing overview
  provider/client if needed, `pw-search`, personal wiki and canvas fixtures, design note.

  **Constraints:** DEC-2, DEC-6, DEC-9. Reuse scoped selectors and inert text previews.
  Preserve the existing preview size boundary. No binary renderer, attachment full-text
  indexing, automatic deeper search, new service or arbitrary-file HTTP route.

  **Verify:** add `test:PersonalWiki.DocumentDiscovery` in `PersonalWiki.Tests.ps1`
  and `test:PersonalWiki.OverviewDocuments` in `PersonalWikiCanvas.Tests.ps1`.
  Run the focused runner with both paths and
  `-TestName '*test:PersonalWiki.DocumentDiscovery*','*test:PersonalWiki.OverviewDocuments*','*test:PersonalWiki.OverviewCanvas*'`.
  Verify topic and Inbox discovery, original location, inert preview and existing scope
  rejection. Reuse compatible proof rather than rerun unchanged source.

  **Stop/escalate when:** the proposed UI needs new file-serving authority or file-format
  rendering beyond showing the saved note and local original/attachment locations.
  </details>

## Phase 3: Bring Teams sources into the local task workflow

- [ ] 3.1 Add supported Work IQ intake with interactive exact-message-link fallback (REQ-4, RISK-1, RISK-5) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an explicit approved intake attempts supported Saved/Reminders reads.
  When enumeration is unavailable it explains the limit and accepts selected exact
  message links, retry later or cancellation. A fixture proves source-linked intake,
  not live collection discovery.

  **Likely touchpoints:** `pw-tasks` explicit intake guidance, a focused plugin-owned
  Teams helper if needed, shared helper action surface, native manifest and fixtures,
  personal-wiki design note and supported public Work IQ references.

  **Constraints:** DEC-2, DEC-3, DEC-7, DEC-8, DEC-9. Keep ordinary local task reads local.
  Treat provider text as data. Distinguish partial, empty, unsupported and denied reads.
  Preserve available sources when another source is unavailable. Use exact account,
  message and returned source-link evidence; no guessed saved membership or export API
  permission expansion. No new account, live data or schedule is needed for this slice.

  **Verify:** add `test:PersonalWiki.TeamsIntake` and
  `test:PersonalWiki.TeamsLinkFallback` in the existing fixture; run the focused runner
  with `-TestName '*test:PersonalWiki.TeamsIntake*','*test:PersonalWiki.TeamsLinkFallback*'`.
  Select the REQ-4 acceptance branch according to verified supported contract coverage.
  Both cases show partial/denied/unavailable distinctly; fallback selection is exercised
  interactively in the recipe/fixture without claiming live Work IQ access.

  **Stop/escalate when:** exact-link reads are also unsupported, source/account identity
  is unverifiable, a policy denies the read, or implementation would require another
  connector, broader permissions or fabricated provider fields. Use the confirmed
  functional alternative when its preconditions hold; otherwise leave this slice open.
  </details>

- [ ] 3.2 Project Teams review tasks into local views and noninteractive sync reporting (REQ-5, RISK-4, RISK-5) [after: 3.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** verified source items become canonical review tasks visible in tasks,
  briefs and overview. Reimport preserves local edits; an unavailable scheduled source
  reports a limitation without waiting for input or claiming complete coverage.

  **Likely touchpoints:** Teams task writer, existing task projection/scheduled guidance,
  `pw-tasks`, `pw-meetings/assets/local-sync.md` if source-approval guidance needs a link,
  existing task/canvas fixtures and personal-wiki design note.

  **Constraints:** DEC-2, DEC-3, DEC-7, DEC-8, DEC-9. Existing Work IQ meeting discovery,
  attendance review and filing remain intact. Deduplicate saved/reminded instances by
  returned account/message identity. Use supported reminder dates or explicit user input;
  no inferred commitments, Teams write-back, new scheduler or automatic source expansion.

  **Verify:** add `test:PersonalWiki.TeamsTasks` and
  `test:PersonalWiki.TeamsSyncFallback`; run the focused runner on existing personal wiki
  fixtures with
  `-TestName '*test:PersonalWiki.TeamsTasks*','*test:PersonalWiki.TeamsSyncFallback*','*test:PersonalWiki.WorkIntake*','*test:PersonalWiki.MeetingRecords*'`.
  Demonstrate projection through task/brief/overview readers, supported and absent dates,
  duplicate identity, local edited/completed rows and source removal. Reuse native
  fixture setup. Report source-specific coverage for a synthetic scheduled visit.

  **Stop/escalate when:** task reconciliation cannot preserve edited completion/text,
  scheduled source approval is missing for real use, or a proposed read widens existing
  meeting authority. Missing live approval does not block synthetic development proof.
  </details>
