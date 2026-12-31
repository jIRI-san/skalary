# 134fdb: Ask Copilot about canvas documents
<!-- plan-id: 134fdb -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:0ead6df2accf1880d6bfefba64bd86cee4cf61933af3dc6d596052ab016f75ce -->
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

## Phase 1: Ask from Plan docs
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 1.1 Send a question from a selected Plan docs passage (REQ-1, RISK-1, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** From an open Plan docs Markdown document, select a passage, choose **Ask Copilot**, and send one contextual question to the session already hosting the panel. This is the first usable slice; it does not depend on Wiki Overview.

  **Likely touchpoints:** Planning and execution provider and renderer, `Test-PlanningCanvas.mjs`, `PlanningExecutionCanvas.Tests.ps1`, the planning/execution canvas design note and user guide, and the native package/catalog.

  **Constraints:** Keep rendered plan documents and automatic refresh. Snapshot the selection when composing, keep it attached to the same document, and send nothing until explicit Send. Reuse the owning session SDK and the scoped loopback pattern (DEC-1 through DEC-3).

  **Verify:** Add and run `test:PlanningCanvas.DocumentQuestion` in `tests\skalary\PlanningExecutionCanvas.Tests.ps1` (`-TestName '*test:PlanningCanvas.DocumentQuestion*'`). Drive the packaged reader and observe the SDK request for one selected passage. Assert zero sends on cancel/invalid or stale selection, no silent draft loss on refresh/failure, and one SDK call on repeated submit. The fixture proves the outbound request, not the live App reply.

  **Stop/escalate when:** The target App rejects sending through the owning session or cannot keep a pending draft bound to its source. Do not silently switch to a new session, immediate steering, or copy-to-chat.

  </details>
- [x] 1.1a Send contextual requests with a compact chat label from Plan docs (REQ-1, RISK-1, RISK-2) [after: 1.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** The existing composer queues questions or action requests. Chat displays the typed message and a short filename label; the model still receives the exact quote and full plan file reference as data.

  **Likely touchpoints:** Planning and execution provider and source binding, the existing packaged fixture, and related docs and package metadata.

  **Constraints:** Keep the existing menu, composer, preview, shortcut, and send guards. Use the owning session's separate display text rather than a new attachment or route. The canvas remains read-only.

  **Verify:** Run `test:PlanningCanvas.DocumentQuestion` in `tests\skalary\PlanningExecutionCanvas.Tests.ps1` (`-TestName '*test:PlanningCanvas.DocumentQuestion*'`). Assert the exact `prompt` and `displayPrompt` for an action request and preserve the existing no-send, draft, and retry cases. Live rendering belongs to 1.2.

  **Stop/escalate when:** The App cannot separate display text from the full model context. Do not drop the context or substitute another delivery route.

  </details>
- [x] 1.2 Check the Plan docs interaction in the local Copilot App (REQ-1, RISK-1) @human [after: 1.1a] `S`
  <details><summary>Details</summary>

  **Steps:**
  1. In a disposable local App session, load the exact candidate package through the native route and open a fixture plan. Select a line in a rendered Plan docs file and ask what it means.
  2. Send once and observe the compact message and contextual reply in that same conversation. Note the pending card too if the message waits in the queue. Record the App/package versions, source revision, and observation under **Live App checks** in the existing references asset.

  **Verify:** The message shows only the typed text and `Selected passage · <filename>`. The reply reflects the selected text and correct file reference; the original plan bytes remain unchanged. Mark the live check passed only with the observed reply, not the fixture's queue receipt.

  **Rollback:** Close the disposable panel/session and return to the previously installed package if it changed; the question remains part of that disposable conversation.

  </details>

## Phase 2: Ask from Wiki Overview
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Add the same interaction to the Wiki Overview reader (REQ-2, RISK-1, RISK-2) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Ask about a selected passage in an open Wiki Overview document using the same control and delivery behavior as Plan docs.

  **Likely touchpoints:** Wiki Overview provider and client, `PersonalWikiOverviewFixture.mjs`, `PersonalWikiCanvas.Tests.ps1`, the personal-wiki design note and user docs, and the native package/catalog.

  **Constraints:** Resolve the context against the panel's bound vault and open document, not a caller path. Do not send neighboring notes or follow links to gather context. Retain the existing wiki browsing, editing, filing, tasks and meeting behavior. Both native packages remain installable on their own (DEC-2 and DEC-3).

  **Verify:** Add and run `test:PersonalWiki.DocumentQuestion` in `tests\skalary\PersonalWikiCanvas.Tests.ps1` (`-TestName '*test:PersonalWiki.DocumentQuestion*'`). Use synthetic filed and Inbox notes, verify the exact contextual SDK sends, and assert that switching document/vault, canceling, and repeated submit do not send stale or duplicate requests. Check original note contents and vault files are unchanged.

  **Stop/escalate when:** The reader cannot distinguish the selected source from attachment listings, neighboring notes, or a stale vault. Do not broaden source access to unblock the send.

  </details>
- [x] 2.1a Send contextual requests with a compact chat label from Wiki Overview (REQ-2, RISK-1, RISK-2) [after: 2.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** The existing Wiki reader sends questions or action requests with the same compact display and the full vault-relative source and quote as model context.

  **Likely touchpoints:** Wiki Overview provider, the existing packaged fixture, and related docs and package metadata.

  **Constraints:** Keep the existing menu, composer, preview, shortcut, and vault/revision checks. Sending does not change the vault. No attachment, new read, or direct edit action.

  **Verify:** Run `test:PersonalWiki.DocumentQuestion` in `tests\skalary\PersonalWikiCanvas.Tests.ps1` (`-TestName '*test:PersonalWiki.DocumentQuestion*'`). Assert the exact `prompt` and `displayPrompt` for an action request, including filed and Inbox source coverage. Preserve no-send and no-change cases. Live rendering belongs to 2.2.

  **Stop/escalate when:** The compact label cannot be derived from the verified note binding or the App does not support the display split. Do not expose an absolute path or drop the quote.

  </details>
- [x] 2.2 Check the Wiki Overview interaction in the local Copilot App (REQ-2, RISK-1) @human [after: 2.1a] `S`
  <details><summary>Details</summary>

  **Steps:**
  1. Open a synthetic note in a disposable vault using the exact candidate wiki package. Select a passage and use **Ask Copilot** without opening an editor or switching to another session.
  2. Send a request to turn the selection into a checklist in chat, without editing the note. Observe the compact message and contextual result in the current conversation. Note the pending card too if visible. Record the App/package versions, source revision, and observation under **Live App checks**.

  **Verify:** The message shows only the typed text and `Selected passage · <filename>`. The reply uses the exact selected passage and correct note reference. The note stays unchanged.

  **Rollback:** Close the disposable panel/session and restore the previous package and vault binding if changed; no wiki data migration or note rollback is needed.

  </details>
