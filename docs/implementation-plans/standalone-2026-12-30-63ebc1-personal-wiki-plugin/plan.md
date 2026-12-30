# 63ebc1: Personal wiki plugin
<!-- plan-id: 63ebc1 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:2d616e87b651fdd25045b1bacdf94359bae19feba6d1d4ffe3f11f5a6eb8c389 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context | container -->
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

## Phase 1: Usable personal wiki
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

- [x] 1.1 Set up a local vault and capture a readable topic note (REQ-1, RISK-3) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** confirm a vault folder through `/pw-config`, create a topic, and open the captured fixture link's topical summary from that folder.

  **Likely touchpoints:** native personal-wiki manifest and config/topic/capture skills, shared PowerShell settings and vault helper, generated marketplace, subsystem design note and focused fixtures.

  **Constraints:** use disposable home and vault fixtures; no install-time vault creation. A confirmed root is required for capture; repointing changes selection without migrating data (DEC-10). Fetch only the designated allowed source, treat content as untrusted data, and keep notes usable in a regular editor.

  **Verify:** `test:PersonalWiki.VaultConfig` for read-only inspection, default/custom setup, attachment and switching without moving notes; `test:PersonalWiki.CaptureLocal` for the native-payload capture through the selected vault. Keep deterministic storage/packaging proof separate from any live model judgement.

  **Stop/escalate when:** the path or source cannot be confined without broadening the requested access, or native loading would require a development mirror.

  </details>
- [x] 1.2 Find saved notes using plain search and an explicit deeper pass (REQ-2, RISK-1) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** return linked exact and meaning-based results via their respective modes.

  **Likely touchpoints:** search entry point, shared vault reader, bounded topic/candidate view.

  **Constraints:** no new model dependency, automatic delegation, or generated answer by default. Apply DEC-2's context limits and explicit mode selection.

  **Verify:** `test:PersonalWiki.SearchModes`, exact match, miss, and a paraphrase scenario with bounded synthetic Copilot input/output and no unintended model dispatch. Report fixture scope; do not claim live relevance or provider billing from it.

  **Stop/escalate when:** useful paraphrase evidence cannot be produced under the agreed limits without a new dependency or wider data access.

  </details>

## Phase 2: Work meeting capture, fixture-qualified
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Find eligible occurrences and review attendance gaps (REQ-3, RISK-2, RISK-3) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** obtain a scoped, inspectable set of eligible or reviewable occurrences with real blockers labeled.

  **Likely touchpoints:** import skill and official Work IQ read guidance, durable review queue, synthetic candidate/artifact responses, work-root admission check.

  **Constraints:** explicit approved work root and request window; use known capability and identity from the provider, not guessed scope. No live provider credentials in development.

  **Verify:** `test:PersonalWiki.WorkIntake`, including a confirmed occurrence, an invitation-only candidate, a selected uncertain candidate, denied/unavailable artifacts, a recurring occurrence and a blocked work root.

  **Stop/escalate when:** provider identity, supported permissions, or permitted work content handling cannot be established. Keep synthetic qualification distinct.

  </details>
- [x] 2.2 File approved meeting evidence with linked actions and ideas (REQ-4, RISK-2, RISK-3, RISK-4) [after: 2.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** turn one eligible synthetic meeting into a reference, editable tasks and ideas, and re-import safely.

  **Likely touchpoints:** shared vault writer, import/actions skills, meeting record fixtures, subsystem design note and relevant packaging documentation.

  **Constraints:** separate work root; no raw recording or transcript persistence, guessed ownership/deadline, or overwrite of edits. Calibrate summary and source-link behavior with synthetic inputs.

  **Verify:** `test:PersonalWiki.MeetingRecords`, fixture import plus re-import with edited status and a mixture of clear actions, unowned statements and ideas.

  **Stop/escalate when:** occurrence identity is ambiguous, access is denied, or the chosen output would leak protected information. Document later live qualification without making it a gate for the agreed fixture deliverable.

  </details>

## Phase 3: Best-effort scheduled sync and morning brief
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 3.1 Run bounded meeting intake on a local App schedule (REQ-5, RISK-2, RISK-3, RISK-5) [after: 2.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** a synthetic tick files one clear occurrence and queues one uncertain occurrence; a repeat tick produces no duplicate and retains pending or dismissed states.

  **Likely touchpoints:** import entry point, existing review queue and work record writer, local automation setup guidance and synthetic tick/catch-up fixtures.

  **Constraints:** no timer in the extension, cloud fallback, installation side effect or live credentials in development. Keep the real job off pending explicit owner approval and scheduled-session qualification. Match the configured root to the approved destination before provider access or vault writes (DEC-10). Follow DEC-6 for bounded retries/catch-up, local-only effects, freshness and cost.

  **Verify:** `test:PersonalWiki.ScheduledSync`, with a clear new occurrence, unknown attendance or topic, repeat/dismissal, missed ticks, blocked access, and a changed work root that blocks the previously approved job without calling the provider or writing a vault. Distinguish injected visits from observed App scheduling and separately report live prerequisites.

  **Stop/escalate when:** local scheduled sessions cannot be bound to the intended account, tools or approved root, or reliably changing occurrences cannot be distinguished without unbounded provider reads. Manual use and synthetic verification remain independent.

  </details>
- [ ] 3.2 Derive one morning brief from the local tasks (REQ-6) [after: 2.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a same-day snapshot lists overdue, due today and due later through Friday, with undated separately.

  **Likely touchpoints:** shared local due-date projection, stable per-day brief, documented local morning trigger.

  **Constraints:** no model synthesis, Work IQ call, external delivery, or source task mutation for the brief. Work in the selected vault only; retain as-of date rather than presenting stale output as current.

  **Verify:** `test:PersonalWiki.MorningBrief`, repeat an injected morning and check due-date boundaries and excluded completed tasks.

  </details>

## Phase 4: Native overview
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 4.1 Browse the wiki and manage meeting review in one canvas (REQ-7, RISK-3, RISK-6) [after: 3.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** one App canvas browses scoped topics, persists an explicit meeting review decision, and shows day/week tasks and the morning brief.

  **Likely touchpoints:** native packaged SDK extension, confined loopback renderer, shared Markdown reader and decision owner, targeted provider fixture.

  **Constraints:** use the installed SDK and plugin packaging pattern, no new install-time user state. Treat source HTML/text as inert; do not accept arbitrary paths, initiate provider reads, or write a second task copy. Persist review decisions under the selected vault identity, not the pane instance. Show stale or unavailable state and actionable errors.

  **Verify:** `test:PersonalWiki.OverviewCanvas`, targeted provider fixture for scoped display, revisions and a durable decision; spot-check actual App open, review and refresh using the same synthetic inputs. A fixture alone does not establish App rendering or interaction.

  **Stop/escalate when:** the provider cannot be discovered through the native package or the App cannot authorize the chosen vault; do not substitute a developer mirror or bypass a filesystem policy.

  </details>
