---
description: Read when changing the native planning and execution canvas, its owner adapters, or its refresh and lifecycle fixtures.
globs:
  - plugins/planning-execution-canvas/**
  - scripts/skalary/{Read-PlanningCanvas.ps1,Read-CanvasExecution.ps1,Test-PlanningCanvas.mjs}
  - tests/skalary/PlanningExecutionCanvas.Tests.ps1
  - docs/planning-execution-canvas.md
  - scripts/skalary/ReviewHistory.ps1
---

# Planning and execution canvas

## Architecture

| Input | Read boundary |
|---|---|
| Omitted, null or empty Open input | Resolve the runtime working directory to its current Git worktree, then list only its normal active/archived plan inventory. A recorded workflow link may prefill a unique match for the same App session and worktree; otherwise require explicit selection even for one candidate. No alternate locations or file picker. |
| Explicit repository root and canonical plan ID | `Read-PlanningCanvas.ps1` resolves the selected plan and confined assets. `Get-PlanMetadata`, `Get-PlanHeaderMarkers` and `Get-PlanProgress` provide structure; `Test-PlanCriteriaBaseline` alone verifies protected criteria. RFC, diagrams and Capture remain contextual. |
| Workflow-triggered `autoOpen` | The owning local App workflow passes its resolved root and plan ID only after successful `/cip` confirmation or `/ci` admission. The provider checks the personal `skalary-canvas.json` Boolean, matches the current worktree and unique inventory entry, and prefills the plan without dropping the selector. It can remember the link in the session workspace's `files` directory. No run is selected. Missing plugin, opt-out or failure does not gate workflow work. |
| Optional known run via `show_execution` | `Read-CanvasExecution.ps1` checks plan, criteria, run, writer, repository roots and source commit. Ordinary runs use the owner's existing read-only result; issue runs use the explicit recorded `Get-CiIssueHandback` path. A plan alone maps to no run. |
| Optional matched observations | Worker activity and pending-input status require an exact assignment and source match. Podman status requires the exact run, engine, connection and container, not the image or an attempt. Observations never supply acceptance. Recovered acceptance and recorded blockers remain history. |
| Explicit recorded-run selection | List `assets/coordination-*.jsonl` identities only, then validate the selected confined bytes through `Read-CiJournalTransport`. Project history and latest dispatch mappings; never recover current acceptance or choose the newest run. |
| Ordinary App decision history | Read the selected plan's `assets/unattended-decissions.md` through `Open-ConfinedPlanFile`, independently of journal/owner input. Display its existing Markdown as plan-level history, with no inferred run attribution, acceptance or current status. |
| App session overview | Open and refresh read one bounded, offered `get_sessions_status` snapshot through `ctx.session.rpc.tools.execute`, without plan or run selection. Require a unique row matching `ctx.session.sessionId`; traverse descendants only along exact, unique `coordinating_creator_session_id` edges. |
| Runtime observations | `ctx.session.rpc` reads current conversation usage/activity/tasks for the overview, with or without a plan. The offered App `get_session` tool runs separately through `tools.execute`, only for unique UUID session references in an App journal. Worker checklist reads require a distinct linked worktree in the selected Git repository. |
| Review history | `ReviewHistory.ps1 -ReadOnly` reads local, repository-scoped DR/CR records independently of plan/run selection. The offered `record_review_history` tool is a separate advisory writer, never an iframe endpoint. Existing selected-plan Markdown reviews remain confined and secret-screened. |
| Plan docs question | The fixed reader script captures a selection within the open rendered Markdown. Explicit **Send** posts a bounded JSON request to the private panel route; the provider matches its document binding against the latest snapshot and calls the owning `ctx.session.send` with `mode: "enqueue"`. No target argument, extra file read, attachment or workflow write. |

## Design decisions

- One **Reviews** tile under **History** opens the existing drawer, rather than adding a tile per invocation.
  DR/CR and needs-decision/unfinished filters narrow collapsed run cards. Each card exposes source,
  scope, plan/session references, a collapsed full report, all findings, the latest recorded disposition
  and its complete reason trail. A decision is not a fix or execution acceptance. Unassessed findings
  and `needs-operator` are labeled as awaiting a decision; no missing choice becomes approval.
  Filters, run disclosures and the open drawer survive refresh. With no selected plan, the drawer
  still works. The selected plan's saved reports and read error share one collapsed group outside
  the structured run cards, independent of run count and filters. No group appears when both are
  absent. Unknown review type and absent historical reasons are not fabricated.
- The reviewer/calling owner starts every invocation before dispatch, records the complete result,
  then the deciding owner appends all finding dispositions, including routine rejected/deferred advice.
  Native tool and bundled script use the same writer. CIP's read-only reviewer returns advice to
  its recording planner; live CI results retain their original evidence owner.
  This is explicit workflow recording, not transcript scraping or automatic recovery of old runs.
  A stopped start is unfinished; logging failure is visible but adds no workflow gate.
- Local review records live under `$COPILOT_HOME/extensions/planning-execution-canvas/artifacts/reviews/`
  (default `~/.copilot`), keyed by a SHA-256 of the normalized Git common-directory path.
  Linked worktrees/sessions therefore share history without tracked writes at exact-source review.
  Moving the repository changes the key; records are machine-local, not synced or committed.
  Each run is one atomically replaced JSON file; its result cannot be replaced and its decisions append.
  Reader/writer screen secrets, refuse linked storage descendants/files, and bound a run to 1 MiB and
  the read projection to 8 MiB. The reader selects a newest-first prefix by file modification time
  (ordinal filename breaks ties) before parsing any record. A disposition update can bring an old run
  forward. Filters apply to this subset. The drawer reports the omitted count and local path;
  omitted contents are not checked and every file is retained. A selected invalid record fails the
  history read visibly without hiding independent plan/session sources.
  Selection still checks fit at zero remaining bytes: an empty record fits and must fail validation.
  Total/omitted counts include file candidates, not directories; selected unsafe paths still fail.
  Saved plan Markdown is bounded to 64 KiB per document and 1 MiB total. The provider allows 32 MiB
  reader output for escaped JSON. The shared drawer retains only generated controls and inert Markdown.

- The native provider holds one transient selection and snapshot per open panel. A focus reads the
  cached loopback page; **Refresh**, labeled with text and a decorative icon, posts only to its
  private route, without a body or selectors.
  The provider reuses the bounded readers for that selection. A fixed CSP-hashed script replaces the
  read-only snapshot, not the panel. No privileged iframe bridge, subscription, push or state store.
  Recorded-run discovery is confined to the selected plan and never selects a run.
- Plan selection, recorded-run selection and refresh show a spinner beside the live status and mark
  the snapshot busy until success or failure. Reduced-motion mode keeps a static indicator.
  Document tiles and history links remain document-opening actions, not tab controls.
- Top-right header zoom-out/in icon buttons, a percentage and **Reset**, at 75% control size,
  scale the snapshot with CSS `zoom`
  from 50% to 200% in 10-point steps. Text and rendered Mermaid images scale together; the header
  stays unscaled. Zoom survives refresh, plan/run selection and document navigation in the same page,
  but resets on reopening. It is local display state, with no provider requests or saved preference.
- The reader preflights the corpus, archive directory, candidate directories and regular plan files
  with existing confinement helpers before the normal inventory reader consumes metadata, including
  direct root-and-ID opens. Enumeration errors stop the read rather than becoming an empty list.
  Inventory returns identities only. Selection posts a canonical ID to the private route; the
  provider rechecks unique membership and the confined plan-file digest before reading assets.
  Missing, empty, unsafe, inaccessible and stale selection states remain explicit.
  Archived inventory preflight reuses its validated archive-directory context for listed candidates
  and their stable file handles, rejecting linked candidate/archive directories. Active candidates
  and selected documents still use a context rooted at the exact plan. This avoids resolving
  repository ancestors again for every archived inventory entry. Refresh candidate directory
  attributes before enumeration; the stable file reader performs physical path confinement.
  Do not separately resolve every archive candidate path: that repeats archive enumeration.
- Refresh rechecks selected disk sources and bindings. It does not re-observe transferred activity;
  earlier ordinary acceptance becomes historical. The separate recorded-run reader rereads selected
  journal bytes as history only, with no recovered authority or acceptance.
  A failed plan read retains only labeled stale plan content, without the prior execution projection.
  It reports the underlying read error, including the unchanged 30-second reader deadline.
  A failed run read leaves that section explicitly unavailable, missing, stale or inaccessible.
- Closing the panel retires its route. Bare-open panels allow another explicit inventory choice;
  that choice clears previous plan and execution data before reading, even on failure. Explicit
  root-and-ID panels need a fresh open to switch. A different root always needs a fresh open.
  `show_execution` replaces the selected run before reading it; a superseded request cannot restore
  the old run. Rehydrate reads the open input again and cannot restore transfers. Provider
  availability does not establish source freshness.
- Bare-open rehydrate uses the owner workflow link if it remains valid, or returns to the selector.
  The in-panel choice and owner run are not persisted. Incomplete explicit input is rejected rather
  than silently entering discovery.
- The compact picker button opens a searchable dropdown with a bounded, scrolling list.
  Search ranks exact ID/name before prefix and substring matches; name terms of at least four
  characters allow one insertion, deletion, substitution or adjacent swap. IDs do not get typo
  matching. Ties and empty search preserve inventory order. Clear refocuses search without
  changing the Active (default), Archived or All filter. Arrow keys move actual focus among
  visible result buttons, Enter from a nonempty search selects the top match, and Escape
  returns focus to the picker trigger. Matching never reads or selects a plan on its own.
  Choosing a plan collapses the picker immediately so
  the loading indicator remains visible. Success keeps it collapsed under **Change plan** and
  focuses the loaded plan heading. Failed reads reopen the picker alongside the error. Refresh
  retains the filter and search.
- The overview groups clickable document tiles for the plan, intent, domain, decisions, requirements,
  risks, RFC, references and captured follow-ups. Return references and execution are separate tiles.
  A click opens one read-only document in a side pane inside the canvas; narrow panels place it above
  the overview. Heading-based contents links navigate within that document. Closing restores focus to
  its tile; refresh retains the document choice, while switching plans clears it.
- Right-click inside a valid selected passage to open a canvas-local **Ask Copilot** menu;
  right-click elsewhere retains the normal menu. Escape, outside clicks, navigation, and refresh
  dismiss the menu without opening a draft. The toolbar remains the keyboard fallback. The menu
  snapshots the quote and source before focus changes; both entries use the same composer.
  Closing a contextual draft restores reader focus without changing scroll position. The
  right-aligned **Send** button and **Ctrl+Enter** in the composer use the same send path.
  Plain Enter edits the draft; IME composition and repeated key events do not submit. The
  transient draft lives outside the replaced snapshot, and same-document refresh keeps it. The
  binding covers the worktree, plan folder and artifact identity, source label, and Markdown content.
  Changed or unavailable bindings block the draft without retargeting it. The send accepts only
  the bound source key, attempt ID, excerpt (4,000 characters) and question (1,000 characters).
  It uses the existing loopback host/route checks, a dedicated header and a bounded JSON body.
  The SDK `displayPrompt` contains the typed question or action request plus a code-formatted
  `Selected passage · <filename>` label. The filename comes from the same provider-owned
  binding as the full source; legacy sections use `plan.md`. The model-facing prompt frames
  the typed request separately from the exact quote and full source as JSON reference data.
  No extra reads or attachments are needed. A per-panel replay guard consumes the attempt
  before the SDK call, even if delivery is uncertain. A confirmed SDK receipt closes the
  composer; a refused or uncertain send preserves it. A client deadline reports uncertainty without cancelling or
  retrying SDK delivery. The interaction stores nothing outside the normal conversation.
  Phase totals and completed counts come from owner-parsed `PhaseSteps`; empty phases are not complete.
  Step totals use owner checklist progress. Per-phase lists start expanded, preserve
  pending/in-progress/done marks, and retain manual collapse state on refresh.
  These are structural counts, never execution acceptance. File metadata is collapsed separately.
  Artifact Markdown renders headings, lists, tables, quotes, disabled checkboxes and code with a
  vendored MIT Marked 15.0.12 parser (`marked@15.0.12`, `lib/marked.esm.js` plus `LICENSE.md`).
  Plan docs project parsed table rows to bullets with stacked label/value pairs in column order,
  so requirements and risks wrap within the reader without changing owner Markdown or criteria
  parsing. Labels and values use the same inert inline renderer; header-only and review tables
  retain the table view.
  No runtime package installation or CDN is needed. HTML comments are hidden; bare details/summary
  contract wrappers render as generated disclosures with escaped summary text. Other raw HTML is
  escaped; artifact links and images render as text without URLs. Mermaid fences render headlessly
  with the vendored MIT `mermaid@13.0.0` standalone `dist/mermaid.min.js` (third-party notices
  included in the bundle) and its `LICENSE`. Preload bundled diagram types and the dark palette.
  Mermaid runs in strict mode with image labels and external link schemes disabled. The canvas
  embeds light and dark variants as `data:` SVG images, never as active markup. CSS uses the
  App's mirrored `data-theme-tone` (or `data-color-mode` when no tone is supplied) to switch
  variants without reloading or rereading plan data. Source remains expandable, and unrenderable
  fences display as code with an error label. Rendering limits are 12,000 source
  characters and 200 edges per diagram. Only generated TOC fragment links navigate, with
  document-scoped IDs.
  Generated plan labels pair ID and slug; machine IDs stay unchanged.
  The PowerShell reader escapes non-ASCII characters in JSON so a hidden Windows child process
  cannot change smart quotes or other Unicode before Node parses the snapshot.
  Return references are selectable text only. No `session.send`, writer resume, approval, or answer
  transport.
- The execution overview separates parent checklist marks, worker-local marks, journal integration
  references, and observed session state. It never merges for display. Existing worker acceptance
  validates permitted checklist changes and evidence before the coordinator integrates them; a local
  `[x]` or idle worker does not perform that acceptance. Match child step ID, body and phase before
  showing its mark; mismatches, missing worktrees and read failures remain unknown. Worker reads
  reject the primary checkout and different Git common directories before reading the plan corpus.
  Worker reads use the owner's `CanonicalIdFilter` for matching modern folders (plus legacy
  candidates whose ID lives in the header), rather than reading unrelated worker-plan contents.
- App activity belongs to the session now, not necessarily its historical assignment. Busy duration
  is the current busy period, not lifetime active time. Latest recorded activity/results come from
  the journal; runtime subagent intent/activity and active time come from `tasks.list/getProgress`
  and are separately labeled, without inferred step links. Timelines show the latest 20 events.
- The overview holds only scoped display fields: escaped names, activity, fixed attention labels,
  reported busy seconds, and nesting depth. Omit detached, ambiguous and orphaned chains; a cycle
  through the viewing session makes the snapshot unavailable. Within each sibling group, put
  attention first. Never retain the bulk snapshot, pending questions, or raw status errors.
  Session and plan reads refresh independently inside the same non-overlapping request; each shows
  its own result. Session observation time is separate from plan freshness. A provider transport
  failure hides earlier status rows and explicitly labels the overview stale.
- Ordinary App decision history has its own drawer view outside journal events and session status.
  Preserve the existing Markdown log rather than inventing entry identities or a second ledger.
  Use the owner's 64 KiB bound, strict text decoding and existing secret guard; existing
  `requirement-disposition` fences must be complete JSON objects. A missing history file is an
  explicit empty state (`No assets/unattended-decissions.md found.`), not a read error.
  Missing optional documents likewise show `No <document> found.`, including intent.
  Unreadable, empty, malformed or unsafe history has a source-specific error and no displayed history text.
  Other valid plan/journal sources remain readable. The viewer never calls the disposition owner
  to infer slice/run identity or turn historical decisions into completion evidence.
- Actual viewing-session credits use `usage.getMetrics().totalNanoAiu / 1e9`, retaining
  `aiCreditsStatus` complete/partial/unavailable. The subtotal includes other plans and runtime
  subagents, never separate App child sessions. App inspection has no credit field; name-aggregated
  runtime usage cannot identify an invocation. Those rows show unavailable; no token-price estimate,
  premium-request conversion, account-wide attribution or double-counted plan total.
  Configured-agent credit groups are shown separately across invocations, already included in the
  session total; completeness follows their per-model billing availability.
- The overview keeps plan identity and refresh controls in the sticky header and **Needs attention**
  above the tabs. **Checklist**, **Sessions**, **Plan docs** and **History** show one section at a
  time. Without a selected plan, **Sessions** and **History** remain available. New selections start
  on **Checklist**; refresh preserves the active tab. Tabs switch locally by click or keyboard,
  without re-reading sources. **History** groups reviews, plan decisions, journals and recorded
  assignments. Compact document tiles reflow independently of the session cards.
  The first dependency-ready human checklist step is
  labeled structural, not execution admission. Child navigation uses the offered App `navigate_to` only for an
  explicit click on a freshly revalidated descendant; it sends no prompts. The transient
  `show_child_progress` action accepts bounded, explicit reports scoped to verified descendants.
  Child titles, status and attention badges lead; optional branch and mode come from bulk status.
  Nest the child lists, not the tiles. One disclosure collapses the entire coordinated tree without
  hiding its count or the separate attention list; refresh preserves the disclosure state.
  The runtime empty and unavailable states use one compact tile.
  Runtime agent identity, status and a short activity excerpt stay inside the current-session tile,
  with reported model, active duration, error and
  bounded longer fields under one disclosure per task. Disclosure state follows the task ID across
  refresh. Configured usage is separately labeled in the viewing-session details, not App child or
  individual task billing. Switching plan/run does not reattribute the viewing-session snapshot.
  Run history and plan decision summaries open in the native dialog drawer, separate from the
  document side reader. Esc, Close, and a backdrop click return focus. Both views keep raw data inert;
  structured decision rows present summaries first, while their reasons and criteria stay on demand.
- Observations use only the live-qualified App tool name/schema, no guessed host aliases. Up to 16
  unique journal-assigned App sessions and 20 runtime tasks are read, with two concurrent detail
  reads. Each RPC observation times out at 10 seconds; a pending RPC is not duplicated. PowerShell
  readers retain their 30-second bound. Errors are visible and old observations are not reused.
  Run switches clear prior observation and owner-transfer data; supplying an owner transfer clears
  the independently selected recorded run. Neither path silently changes authority.
- Auto-refresh defaults on per panel at one minute, with a 1/2/5/10-minute picker and an off switch.
  Changing either control replaces the timer; changing the interval while off does not start it.
  It runs only while visible, skips busy reads, does not wake sessions, and uses the same read-only
  endpoint as Refresh. Reconnect resets it to enabled at one minute.
  Refresh preserves selected document, reader/page scroll, open disclosures, filter/search and focus;
  switching plan still clears the document. A network failure hides observations and labels the
  retained plan stale. The last successful check is shown, not a promise of real-time state.
  The reader reuses its parsed metadata for progress instead of calling `Get-PlanState` again:
  that command rereads the corpus and computes execution admission the viewer never consumes.

## Qualification

The history-retention reader/renderer case and native review-tool writer case are separately
selectable `test:CanvasReviewHistory` checks. Each uses fresh repository and local-history state;
run them separately to retain all assertions within the unchanged focused 60-second ceiling.

The operator completed human qualification of native package **1.0.7**, publisher revision
`0391e001783ee90a6d905479664c12c69ba43e8c`, on Windows Copilot App **1.7.0** on December 12, 2026.
The [qualification record](../../implementation-plans/archived/210d10-2026-12-05-559ac3-planning-and-execution-canvas/assets/references.md#human-app-qualification-2026-12-12)
separates actual App observations, disposable consumer fixtures, owner-file integrity and unqualified
live paths. Re-enabling left the request-activated provider dormant; opening the same stale panel
activated it. This observed recovery is documented in the operator guide, not treated as automatic
reconnection or a reason to trust retained content.

`CanvasReadOnlyBoundary` exercises the connected refresh path through the native package fixture and
verifies that owner files are not changed by the viewer. This is not App installation, App rendering
or live observation qualification. See the [operator guide](../../planning-execution-canvas.md).
`PlanningCanvas.DocumentQuestion` drives the exported native package's reader and loopback route
with synthetic Markdown and a fixture owning-session send. It proves the exact queued request,
cancel/invalid/stale refusal, duplicate suppression, and draft retention. A live App reply
requires a separate human walkthrough.
Selector fixtures split omitted input, empty/null input, source switches, inventory errors and
confinement into focused cases to stay within the existing 60-second command limit.
Ordinary App history proof likewise runs its main read/render selector separately from missing-file
empty states, read/parse errors, malformed/encoding cases and link/size refusal; combining their repeated owner reads exceeds
that deadline. All use the same packaged reader, without a writer or inferred run identity.
The App session RPC probe qualified `metadata.activity`, `tasks.list`, `usage.getMetrics` and offered
`get_session` execution from a session-scoped canvas against the installed SDK/runtime. Child credit
and lifetime-active-time APIs were not available through App inspection. This is capability evidence,
not by itself completion of `559ac3 — planning-and-execution-canvas` human App qualification.
`CanvasSessionOverviewOpen` and `CanvasSessionOverviewScope` cover packaged open, refresh, scoped
nesting, and independent failures with a fixture App status response. `CanvasSessionOverviewAgentCards`
covers visible card summaries, per-task disclosures, credit attribution and plan reader preservation
with fixture runtime observations. The earlier parent probe qualified the offered bulk call, not the
packaged overview.
The source preview also exercised actual journal selection, App child inspection, worker/parent
checklists and one real 60-second refresh in Edge, preserving document selection, scroll and
disclosures. Desktop/mobile rendering remained within the viewport. This does not qualify an
installed update or grant human acceptance; the separate operator confirmation above supplies that gate.
