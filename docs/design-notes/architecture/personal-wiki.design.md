---
description: One wiki for local capture, search, meeting records, editable tasks, briefs, and Wiki Overview.
globs:
  - plugins/personal-wiki/**
  - tests/skalary/PersonalWiki*.Tests.ps1
---

# Unified wiki

One selected vault supports every feature. The operator owns work/personal separation and
storage policy; local wiki actions do not infer a content classification or require a work
scope approval. Provider reads, meeting/Teams retention, and schedules keep their explicit
request, account, destination and capability approvals. Package and `pw-*` names stay stable.

| Boundary | Invariant |
|---|---|
| `/pw-config` | Inspect and preview without writes. Offer `PersonalWiki` under the profile on first use. Applied setup or attachment names the confirmed absolute path and mode; attachment also binds the recognized ID. |
| Local settings | `skalary-personal-wiki.json` under `COPILOT_HOME` or the profile's `.copilot`; one `vaultRoot`/`vaultId` pair. Git placement is operator-owned. A single legacy personal or work pair reads without mutation. Two legacy pairs block ordinary use until an explicitly previewed and confirmed attachment selects one; no automatic merge, move or deletion. Applied selection writes only the unified pair. Legacy `-Scope Personal/Work` arguments select no separate storage or features. Missing, invalid, overlapping or linked destinations do not fall back. |
| Local vault | New vaults use `.wiki` for the stable ID. Recognize `.personal-wiki` and `.work-wiki` without rewriting them; reject invalid or conflicting markers. Topic folders are flat and ID-keyed under `topics/`; child `index.md` pages declare `Parent: <topic ID>`. A topic without a parent is a manually created project root. `inbox/` keeps unfiled notes readable. An unmarked nonempty folder is not a vault. |
| `/pw-capture` | Inspect before reading one operator-designated public HTTPS source. The host owns the permission and safe network read; the helper never fetches. Treat source text as data and do not follow embedded links. An explicit destination wins; otherwise resolve one clear project before comparing areas, or save to Inbox. Unreadable sources write nothing. |
| Explicit topic path | Pass `-TopicPath @('Atlas', 'API', 'Authentication')` for an operator-named root-to-leaf destination. `Capture`, `SaveDocument`, `MoveInboxNote`, `NewTopic`, and manual `WriteMeetingRecords` share the writer-locked resolver: match names and aliases only within each parent, reject ambiguity or more than four levels, and create only missing levels. Capture also retains the existing project-ID and child-names route (`-ProjectId`, `-TopicPath 'API','Authentication'`). Do not pass inferred names, reparent topics, or move already-filed notes. |
| `/pw-topic` creation | A single `-Title` still creates a project root with optional description and aliases. Explicit `-TopicPath` binds the inspected vault root/ID, cannot take single-topic metadata, and returns the leaf ID and page whether created or reused. Listing, opening and repository bindings never create topics. |
| Inferred routing | `PrepareCaptureRouting` returns one bound project's topic metadata and up to 12 recent saved summaries (each at most 1000 characters), not paths, URLs or note bodies. The agent chooses the deepest clear topic. `Capture -ProjectId -TopicId` checks its lineage. Add `-NewTopicTitle -EvidenceId` only for a new child supported by the current capture and a distinct saved summary; otherwise use a clear existing ancestor. The helper rechecks the current source and draft, project ancestry, depth, sibling names and aliases, and the same-project evidence selector before writing. It does not score semantic agreement or move the prior note. |
| Capture identity | Bind the inspected root and ID before writing. The canonical URL (without fragment) supplies the digest and stable `ref-<digest>` note ID. New filed filenames are `ref-<topic-slug>-<digest>.md`, using the destination's existing topic ID slug; Inbox uses `ref-<digest>.md`. Read both formats without migrating old files. Reject an explicit path mixed with a topic ID, Inbox or inferred evidence even for a saved URL. Otherwise the root-wide lookup returns the existing note without resolving the path, overwriting hand edits or refiling it. |
| Inbox filing | `/pw-file` and **Move to topic** on an open Inbox note pass the bound vault key, Inbox reference ID, and an existing topic ID. Only `/pw-file` can instead pass an explicit named path; recheck the Inbox selection and source identity before creating missing levels. The Overview picker only filters existing topics; typing does not choose, create or move. Preserve the bytes and note ID, give the file the destination's slug, and link it from the destination index. Never overwrite, fetch the source, or move a filed note. |
| VS Code | `/pw-open` and **Open in VS Code** request a new local editor window for the bound vault. **Edit in VS Code** opens the selected topic's `index.md` or the selected reference Markdown in its exact topic or Inbox. Resolve IDs in the current bound vault; never accept browser paths. The `code` launcher and desktop must be available. A successful request does not prove the window appeared. |
| `/pw-topic` repository bindings | An explicit edit replaces the selected topic's optional `repositories.txt`, one sanitized host/path per line. No topic page or legacy header changes. HTTPS and ordinary SSH origins share a lowercased host and case-preserved path without `.git`; user info is never kept. |
| `/pw-save` | Bind the inspected vault root/ID. An explicit named path, existing topic ID or Inbox overrides repository detection. Otherwise read only the source checkout's local Git `origin`; exactly one bound topic in that vault routes automatically without creating topics. No unique match returns all top-level topics and Inbox without writing, including when a checkout path does not exist below a regular file. No classification-specific approval gate. Missing or unreadable declared inputs, including paths below a regular file, return `incomplete`; linked or disallowed paths are rejected. Only the operator can exclude an attachment. |
| Explicit save path | Preflight content and check duplicates before resolving or creating topics under the writer lock. Return a duplicate at its original location without unused topics. Store either an original or explanation at the requested leaf using the existing flat IDs and `Parent:` metadata. |
| Document bundles | `doc-<digest>/guide.md` links to the unchanged original or `explanation.md` and to the copied attachments. Explanation links use `attachments/<1-based position>/<URI-escaped basename>`, relative to the bundle. The selected payload names and bytes (including attachment order, which fixes link slots) identify the bundle across topics and Inbox, not temporary paths or editable guide metadata. Repeats return the existing link; changed payloads leave prior edits intact. Search and Overview derive local file locations from the fixed bundle layout, never from editable Markdown links. |
| `/pw-search` | Read topic metadata, reference headers and saved guide title/summary in the selected wiki, including Inbox when not topic-scoped. Check root/ID when supplied. Never combine or fall back to another vault. Literal phrase and term matches come first. With Node.js 18+ on PATH, the bundled runner appends Fuse.js typo matches using only metadata from that same selection. Missing or unsupported Node returns `plain` with `PlainReason`; runner errors never silently fall back. Report the total when returning only the first 20 links. Return matched guides with local original/explanation and attachment locations; never index bundle payloads or trigger deeper search automatically. |
| Explicit deeper search | Rank locally, then pack at most 20 topic descriptions and 12 note summaries into one UTF-8 JSON packet of at most 6 KiB, including packet syntax. No note bodies, file paths or fetched source content enter the packet. One Copilot relevance pass returns IDs only; the resolver binds them to the same vault, query and prepared candidates, independent of legacy scope labels. Report included versus available counts; a capped result is not a vault-wide match or miss. |
| `/pw-meetings` | Require explicitly approved provider processing and retention bound to the exact selected wiki root/ID and a named-zone window. Screen the authenticated Outlook calendar read before Teams artifact lookup. Only completed, fully contained Teams occurrences qualify. Provider account and exact Outlook occurrence IDs identify candidates; a series ID or reused join link does not. |
| Work review | `meeting-review.json` retains only local review metadata and dispositions. An invite is not attendance. Positive and negative attendance require one known string evidence kind and string event and account IDs that match the screened IDs ordinally; otherwise attendance stays unknown. Calendar status, artifact status and available artifact kind must also be single exact strings. Only verified participation or explicit selection from the unchanged review batch can make an occurrence with an available artifact eligible. Selection unblocks attendance, never artifact access. Unknown topic routing stays pending until an existing wiki topic resolves it. |
| Work filing | Recheck eligibility and match the exact occurrence and available artifact IDs; file only with a concise draft and returned user-facing source link. One occurrence ID links `topics/<topic>/meeting-<id>.md`, `tasks/meeting-<id>.md`, and `ideas/meeting-<id>.md`. Tasks are Markdown checkboxes and only explicitly supported owners matching the work account are retained. The optional `(Due: YYYY-MM-DD)` suffix is present only for a supported date. No raw material or provider writes. |
| Explicit manual meeting path | Only manual `WriteMeetingRecords` accepts `-TopicPath`, instead of `-TopicId`. Bind the approved window and wiki, and check eligibility, existing records, source link and draft before creating topics. A saved `SelectedTopicId` requires an already-existing leaf with that exact ID; a conflicting or missing path returns to review. Inferred, scheduled and Overview routes cannot create topics. |
| Repeat protection | Look up the occurrence across topics before routing. Return the existing linked set without rewriting any record files, including hand-edited checkbox state. An incomplete set is an error, not permission to rebuild or overwrite it. |
| Scheduled work sync | Approved local App job only. Recheck exact selected wiki root/ID before every stage; bind the expected account, read capabilities and named zone. One four-hour window with overlap from the last successful end, or carry forward the incomplete window if no visit has succeeded. Clip to 24 hours and at most 20 new/recheck occurrences per visit. `meeting-sync.json` stores coverage/checkpoint metadata, never provider bodies, and only a fully evaluated window advances last success. |
| Scheduled reuse | Skip existing complete records and explicit dismissals before artifact reads. Reuse an unresolved review only when the provider revision and local disposition match, the saved artifact is still available, and no explicit topic is set. With no active rules, a valid former rule revision does not force an artifact recheck. With active rules, pending-topic reuse requires the current rule revision. Without provider revision, recheck within the cap and report the gap. |
| Meeting rule intake | `/pw-config rules` lists up to ten named prompts for the selected vault key. Add, edit, pause and resume apply only an exact confirmed preview against the profile-side rule set, separate from wiki selection. Edits and pause/resume keep stable IDs. Only a separately opted-in scheduled visit with approved exact transcript access uses enabled rules, with one assessment pass per eligible transcript. The existing receipt binds the rule-set revision, vault, account, occurrence and artifact. Accept one bounded typed outcome per enabled rule before filing; missing, ineligible or rejected evidence is not a negative and cannot settle the occurrence. A match writes its own undated `tasks/meeting-rule-<digest>.md` keyed by account, occurrence and rule, with an exact source and saved label. It does not depend on topic routing or change ordinary action ownership. Overlap and rename preserve existing task bytes, including task completion. The existing unchanged-review shortcut for unresolved routing also requires the evaluated rule revision when rules are active. Filed and dismissed meetings stay settled. Fixture proof does not qualify the App, tenant or transcript access. |
| `/pw-tasks` | One selected vault per read. Project open top-level `- [ ]` rows from `tasks/*.md`; dates are explicit `(Due: YYYY-MM-DD)` suffixes and completed rows stay out. Use a Monday-to-Sunday week in the named time zone and keep overdue, today, later this week, and undated separate. A missing task directory means no tasks; bad input or unreadable lists are errors, not an empty view. |
| Explicit Teams intake | Bind approved wiki root/ID, authenticated profile ID, source and all deduplicated selected message identities, including an explicit link `tenantId` when present. Work IQ 3.7.3 does not establish supported Saved or native Reminders collection reads; report unsupported per source, not empty. Denied sources do not offer links. When selected explicit tenants conflict for one exact path, mark all selections for that path unverified before any message read. For admitted paths, check returned chat/channel identity, link and any conflicting explicit tenant. Do not infer a tenant for a link that omits it. Preserve other verified targets on partial batches. No inferred membership/dates, provider writes or schedule effects. |
| Teams review tasks | An approved import rechecks that same link batch before creating `tasks/teams-<digest>.md` with a returned source link and one review checkbox. The filename binds account, container and message independently of the selected source category. Reimport leaves the existing file untouched, including local text/date/completion; absent sources do not reconcile by deletion. The canonical task readers need no Teams-specific path. Exact links are undated unless the user chooses a calendar date. A separately verified reminder timestamp would be retained as text and projected in the selected named zone; tested synthetically, not exposed by exact-link reads. |
| Scheduled Teams coverage | Requires its own explicitly approved source list, work binding and account. Reports unsupported/denied per approved source without reads, link questions, or checkpoint writes. The separately scoped meeting visit and its checkpoint remain unchanged. |
| Morning brief | An explicitly approved Local App job may refresh `briefs/YYYY-MM-DD.md` at 08:00 weekdays. Bind root/ID before writing. Store date, zone and generation time, and link back to canonical task lists. A same-date repeat updates one snapshot; `ShowMorningBrief` distinguishes the requested date and zone from the validated saved date, zone and generation time. Missing or invalid snapshots never fall back to yesterday. No provider, synthesis, delivery or task-state writes. |
| `/pw-overview` | One request-activated native `wiki-overview` type, one selected wiki per panel, no personal/work view. Input `vaultKey` binds root/ID; legacy `workVaultKey` means the same binding, not a feature gate. Without input, pin the first successful result's key until close. Browse topic/Inbox references, meeting notes and saved guides in the same reader. Preview only the selected Markdown note under the 64 KiB cap. Notes and guides default to rendered Markdown; Source/Preview switches between unchanged text and reading without requests or writes. Guide original and attachment locations stay inert, their payload files are never served, and guides are not eligible for reference-specific inline editing or Inbox moving. The same open-task projection covers day/week. The brief shows saved date, zone and generation time. Missing and invalid data are explicit. |
| Overview topic and reference edits | Edit only the title and description or summary in place. Descriptions and summaries keep line breaks; their header ends at the blank line before `Aliases:` or the source link. Use VS Code for other Markdown changes. Resolve the selected topic or reference by ID, reject a conflicting sibling topic name or alias, and compare exact-file revisions under the capture writer mutex and again before replacement. Keep the ID, parent, aliases, links, other Markdown, encoding, and line endings outside the edited field. A rejected save keeps the form draft. No inline meeting note writes. |
| Overview task edits | All open tasks, including meeting and Teams tasks, have a completion checkbox and inline text/date editor. Resolve the opaque list/line selector inside the current bound vault. Compare the exact source file revision before editing and again before replacing. Update the one Markdown row, preserving encoding, line endings, meeting links and other rows. Saved briefs remain read-only. Conflicts ask for refresh; an unconfirmed save keeps the form draft or restores the checkbox. |
| Overview transport | Serve fixed assets and JSON through a private, ephemeral IPv4 loopback route. Require the exact host and scoped route; use bounded JSON and generated controls. The provider renders the selected note's Markdown with bundled Marked and headless Mermaid, retaining original Text separately from generated Html. Escape raw HTML, omit comments, disable ordinary links and external images; allow only generated disclosures, disabled checkboxes and inert data-SVG diagrams. A standalone HTTPS Source link without credentials opens only on user activation, in a new tab without a referrer or opener; saved-guide links stay inactive. CSP permits images from data only. Requests contain selectors and validated edit fields, not file paths. Closing the panel retires its route; rehydrate binds the input key without restoring transient selections. Saves, Inbox moves and editor launches require explicit controls. No provider or schedule actions, and no display data returned to the model through canvas actions. |
| Overview document questions | Select text inside the visible rendered preview or Markdown source, not topic summaries, attachment lists or other controls. **Ask Copilot** previews the exact quote and vault-relative note reference. Only **Send** posts the bounded draft to the private route. The provider rechecks the panel's vault and the selected file's exact revision, then queues the request and reference data through the owning session SDK. An unchanged refresh keeps the draft; a stale source cannot be retargeted. Cancel sends nothing, and an unconfirmed send keeps the draft without retrying. No attachments, linked content, vault writes or separate question store. |
| Overview meeting decisions | Compare the wiki binding and current `meeting-review.json` row revision inside the shared meeting writer lock. Local review needs no separate work gate. Pick only pending records with available artifacts; dismiss eligible review rows; accept an existing topic only for a row awaiting routing. Keep choices in the canonical queue, not panel state. A saved topic bypasses the scheduled unchanged-review shortcut but still needs exact artifact, source and ownership evidence to file. Refresh after stale or replaced state; no write on rejection. |
| Overview rule matches | Meeting review fetches saved matches separately from the ordinary review queue. Read at most 100 canonical tasks per page, in filename order, so the response stays below the canvas helper's output limit without hiding older matches. Replay and Overview share the same 64 KiB record cap and validate the first 11 lines, including the source link and nonempty open or completed checkbox. Show the saved label, meeting title/time and context as plain text, independent of live rules and checkbox edits. No source body, prompt, or task/path selector is sent to the canvas. Invalid records produce a page warning; unavailable or empty match history leaves ordinary review controls intact. |

On Windows, the shared path guard accepts Cloud Files reparse tags on local files and
folders, including a OneDrive vault's parents and synced marker. It reads tag metadata rather
than assuming every reparse point redirects the path. Junctions, symlinks, other reparse tags
and network paths remain unsupported. OneDrive owns replication and file availability; wait
for the vault to sync before explicitly attaching its local copy on each machine.

Use the packaged PowerShell helper and manifest-source layout. Enabling or loading the native
package does not write settings or create a vault. Local chat search optionally invokes
`scripts/Search-Wiki.mjs` with a UTF-8 stdin JSON projection of searchable fields, never paths
or note bodies. Guides send only title and summary, not their bundle IDs. Resolve returned indices
against the same local records. The package vendors
the unmodified Fuse.js 7.1.0 basic ESM build and Apache-2.0 license under `scripts/vendor/`; no npm or
runtime download. Source: `https://registry.npmjs.org/fuse.js/-/fuse.js-7.1.0.tgz`,
SHA-512 integrity `trLf4SzuuUxfusZADLINj+dE8clK1frKdmqiJNb1Es75fmI5oY6X2mxLVUciLLjxqw/xr72Dhy+lER6dGd02FQ==`.
Fuse uses threshold 0.3, ignores match location, and weights titles and aliases above other
fields. Literal hits always come first; deeper candidate preparation/resolution stays literal
and does not depend on Node. A permitted capture reader must enforce the
public-only, single-source boundary; without one, report unreadable instead of issuing a fallback
request. `PersonalWiki.VaultConfig`, `PersonalWiki.CaptureLocal`, `PersonalWiki.DocumentCapture`,
`PersonalWiki.ExplicitHierarchySave`, `PersonalWiki.ExplicitHierarchyCommands`, `PersonalWiki.ExplicitHierarchyGuards`,
`PersonalWiki.ExplicitHierarchyContracts`, `PersonalWiki.ProjectRouting`, `PersonalWiki.ProjectRoutingGuards`,
`PersonalWiki.InboxMove`,
`PersonalWiki.OpenEditor`, `PersonalWiki.DocumentDiscovery`, `PersonalWiki.SearchModes`,
`PersonalWiki.TeamsIntake`, `PersonalWiki.TeamsLinkFallback`, `PersonalWiki.TeamsTasks`,
`PersonalWiki.TeamsSyncFallback`, `PersonalWiki.WorkIntake`,
`PersonalWiki.MeetingRecords`, `PersonalWiki.ExplicitHierarchyMeetings`, `PersonalWiki.ScheduledSync`,
`PersonalWiki.MeetingRuleTask`, `PersonalWiki.MeetingRuleLifecycle`, `PersonalWiki.MeetingRuleAdmission`, and
`PersonalWiki.MorningBrief` use a native-package copy and disposable profile.
`PersonalWiki.OverviewDocuments` covers scoped guide selection, locations and size limits.
The same JSON reader preserves timestamp-like text and rejects duplicate fields at every level
of calendar, artifact/attendance, routing, record drafts and rule input before filing. New or renamed
rule labels use the same single-line spacing in preview, storage, uniqueness checks and saved
attribution. Prompts stay unchanged. Validate text as strict UTF-8 before preview, and use one
80 KiB read/write cap sized for ten maximum rules, including serialized escapes and final newline.
Legacy rules keep their IDs and stored names until renamed, even if two legacy names now display
alike; select them by ID. Rule selectors, scheduled account IDs, calendar duplicate projections,
and filing draft identities and action owners compare ordinally. Group calendar rows by exact
event ID before screening: conflicting or malformed peers block that occurrence, while exact
repeats collapse and unaffected occurrences remain usable. Occurrence types and action
ownership/date statuses must be exact strings; a supplied all-day flag must be Boolean.
Before projection, require non-null subjects to be strings and require a valid scalar
series ID on recurring occurrences or whenever one is supplied.
Trim meeting titles to the display cap without splitting a Unicode surrogate pair. Scheduled
receipts bind the screened provider projection, including evidence revisions. Excess results for
a known candidate leave only that candidate incomplete. An eligible occurrence without a usable
source cannot file, publish a match, or cache a result, even when no rule applies. Older eligible
reuse revisions that did not require a source are rechecked.
Match tasks publish by same-directory
no-overwrite move; validate every enabled rule's existing task before creating any match task
for the occurrence. Replay and Overview strictly decode the entire bounded 64 KiB record before
checking its first 11 lines. BOM-marked Unicode edits remain readable. Locked, unreadable or
damaged records stay untouched and block their occurrence on replay without blocking valid siblings.
The preview uses the same numbered confirmation choices without a picker.
`PersonalWiki.MeetingRuleOverview` covers saved attribution after filing, task completion and rename,
plus read-only paging through history too large for one canvas helper response.
`PersonalWiki.DocumentQuestion` drives the packaged filed and Inbox readers and checks the exact
owning-session SDK `prompt` and `displayPrompt`, stale-source refusals, and unchanged vault files.
A fixture receipt does not qualify message display or reply in the App.

**Ask Copilot** is available only from the context menu. Right-click inside a selected passage,
or press **Shift+F10** or the **Context Menu** key with the reader focused. Outside a valid
selection, the normal context menu remains available. The menu captures the quote before focus
changes and closes on Escape, outside clicks, navigation, refresh, or switching Source/Preview.
Closing the draft restores focus to the reader without scrolling.
**Ctrl+Enter** from the question field uses the same guarded send path as the
right-aligned **Send** button. Plain Enter adds a newline; IME composition and repeated keys do not submit.
The SDK `displayPrompt` contains the typed question or action request and the inline-code label
`Selected passage · <filename>`. The filename comes from the revalidated vault-relative note
path, not the title or browser input. The model-facing prompt frames the typed request
separately from the exact quote and full note reference as JSON reference data. The provider
does not read any additional content or attach the note.

Overview reads show a spinner beside the live status. Writes put it on the action used to save,
complete, move or decide, so it stays visible when the header is offscreen. Content is busy and
view/refresh controls stay disabled until success or failure. Reduced-motion mode keeps a static indicator.
Top-right header zoom-out/in icons, a percentage and **Reset**, at 75% control size, apply CSS `zoom` to the content from 50% to
200% in 10-point steps, leaving the header unscaled. Zoom survives navigation, refresh and edits
in the same page, resets on reopening and never sends requests or changes vault files.
Rendered diagrams scale with the note. Source mode and all editors show plain text.
Source view uses monospace text at 85% of the reading size; rendered Markdown keeps its normal size.
Only the selected browse document is parsed; topic descriptions and saved morning briefs keep their
existing text projections. Source mode starts off for each opened document and never edits its bytes.
Native wiki packages carry the same MIT Marked 15.0.12 and headless Mermaid 13.0.0 vendor bytes
and licenses as the planning canvas, without a plugin dependency or runtime download. Mermaid uses
strict mode, no image labels or external link schemes, 12,000 source characters and 200 edges per
diagram. Light/dark variants are inert data-SVG images selected through the mirrored App theme
attributes. A failed or oversized diagram shows a reason and its source; valid previews retain an
expandable Mermaid source disclosure. `PersonalWiki.Markdown` exercises the staged native renderer,
provider projection and CSP. The overview DOM fixture covers the Source toggle and unchanged editing.
Overview tabs appear in this order: Tasks and brief, Meeting review, Wiki. Wiki remains the
default view. Overview views, All topics/Inbox, and Day/Week use underlined tab strips with the
selected state exposed through `aria-pressed`. On wide panels, an expandable project tree stays
on the left and the reader on the right shows the selected topic or inbox's note list, then the
selected note. Note rows show a document icon before their titles. The breadcrumb shows the
selected lineage, and notes stay scoped to the exact topic ID. Narrow panels show one pane at
a time. Back to notes keeps the current topic or inbox;
Back to topics appears only on narrow panels when the topic list is hidden. Navigation focuses
the destination heading and uses the same scoped reads as refresh. Refresh remains a separate
action button with a decorative icon.
Search topics filters the loaded topic catalog as the user types, matching case-insensitive terms
against paths and descriptions without reading notes. Both topic searches keep literal matches
as-is. If nothing matches, the locally bundled Fuse.js 7.2.0 basic build allows typos in terms of
4 to 32 characters; all terms must match, and the Inbox picker still searches only paths. The
library is served from the private loopback route, not a CDN. Results show full paths. In the
sidebar, Up/Down move through results without opening them; Enter or Space opens a focused
result. Clear or Escape restores the expandable tree and focuses the field. The query stays in
the panel until cleared or the vault changes.
The Inbox destination picker gives the scrollable results a visible boundary. Clear resets the
query and selection, disables Move, and returns focus to the field without closing the picker.
Up/Down move focus through results without selecting; Tab follows the native focus order,
Enter or Space chooses a focused result, and Escape closes the list and returns focus to its summary.
`PersonalWiki.OverviewCanvas` and `PersonalWiki.ProjectTree` drive the staged native provider
through installed SDK canvas callbacks, the loopback route and the renderer's DOM calls. They do
not qualify App discovery, iframe behavior or the host's vault permissions.
Work intake and filing use synthetic projections of the pinned Work IQ
3.7.3 read contracts. The host owns account, permissions and source reads; the helper
owns the window, review, eligibility and local filing.
[Teams source intake](../../../plugins/personal-wiki/skills/pw-tasks/assets/teams-intake.md)
records the pinned public route evidence. The fixture drives the exact-link alternative
with synthetic chat and root-channel projections; it cannot qualify live collection or link access.
These fixtures prove local behavior, not live provider access, App discovery, model relevance
or billing. [Local sync setup](../../../plugins/personal-wiki/skills/pw-meetings/assets/local-sync.md)
requires explicit approval and separate App-local/tenant qualification before enabling an actual schedule.

## Dubious decisions

The wiki no longer enforces work/personal segregation or bans Git storage. The operator
explicitly owns separation and retention policy. Local search and editing may therefore
include both kinds of content; provider permissions and schedule authorization remain.
Revisit only if the product must enforce organizational data boundaries for other operators.

Path checks reject existing symlinks/junctions and mapped network drives on Windows. The helper is
for one operator; there is no lock against someone concurrently repointing the filesystem or
mounting a remote filesystem at an otherwise local path. File writes use no-clobber creation or
same-folder replacement, not a transaction across a note, topic link, and meeting lists. A
failed write can leave a partial set; the error is surfaced, not silently retried or overwritten.
Document capture checks for an existing bundle, publishes the staged copy, and appends its link to
the current topic index under the selected vault's shared writer mutex. If index replacement fails,
the unchanged retry adds a missing link in the bundle's owning topic without rewriting the guide,
refiling it, or duplicating an existing link, including one with an optional Markdown title.
If a declared input disappears or becomes unreadable during copying, the save reports it as
incomplete. A staging write failure surfaces as an error. Both remove the stage without publishing
a bundle, but newly created empty topics may remain.
It cannot rewrite an original file's internal links without violating byte preservation; the
guide links directly to each durable copy instead.
Repository routing recognizes ordinary HTTPS/SSH syntax, not Git URL rewrites, local/file
remotes, custom ports, or SSH host aliases that require looking up another hostname. When a
source cannot be identified uniquely, select the topic explicitly instead of resolving credentials
or probing a server.
Plugin-owned meeting writes share a short nonblocking mutex for the selected vault, and
scheduled commits recheck the checkpoint. The local host must still prevent overlapping provider
work. Explicit manual meeting paths take the meeting mutex first, then the wiki writer mutex
through topic resolution and record filing. ID-based and scheduled meeting writes keep their
existing lock. Reference and document captures, Inbox moves and personal inline edits share the
vault-scoped mutex so their writes to the selected vault do not race. A move tries to return the note to
Inbox if the destination index update fails; both failures are surfaced if the return also fails.
External file edits do not participate in either lock. The inline revision recheck immediately before
replacement is not a cross-editor atomic compare-and-swap.
