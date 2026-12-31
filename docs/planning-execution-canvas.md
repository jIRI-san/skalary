# Planning and execution canvas

The optional native `planning-execution-canvas` plugin shows App session status and selected plans
in the local Windows Copilot App. It can queue an explicit question about a selected passage;
the owning conversation answers it. It does not start `/ci`, confirm criteria, or edit owner
records. Native package `1.0.7` was human-qualified on local Windows
Copilot App `1.7.0`;
see the [exact revision, observations and limits](implementation-plans/archived/210d10-2026-12-05-559ac3-planning-and-execution-canvas/assets/references.md#human-app-qualification-2026-12-12).
That record does not qualify a different installed package or a live worker/container path.

## Open and refresh

After `/cip` confirms a plan or the owning local App session starts an admitted `/ci` plan, the
workflows can open or focus an installed canvas that supports auto-open. The resolved plan is
the initial selection; **Change plan** remains available and no run is selected. If auto-open
is off, or the plugin is missing or unavailable, the workflow proceeds normally. A manual open
is unaffected by the preference. Where Copilot supplies a session workspace, a successful
workflow open remembers the plan privately for the next manual open in that session and worktree.
Changing the plan in the picker does not change the workflow link. In the canvas footer, use
`/skalary-config disable planning canvas auto-open` or
`/skalary-config enable planning canvas auto-open` to preview and apply the personal preference.

1. In a disposable local worktree, select the intended Skalary catalog revision in the normal
   native client and install/enable `planning-execution-canvas` when authorized. Verify version
   `1.0.1` or later in **Customize → Installed** in the App; the CLI profile can differ. Version
   `1.0.0` could be enabled without discovering the canvas because its manifest omitted the
   extension directory. The package bundles its readers and uses the App SDK; do not install an
   SDK package or copy an extension into the consumer's `.github/`.
2. With version `1.0.3` or later, **Open** without input lists plans from the current Git worktree's
   `docs/implementation-plans`, including archived history. If there is no valid session link,
   choose an ID-and-slug button even when only one plan is listed. Open **Choose a plan** or
   **Change plan** and search by ID or name. Exact matches rank first; the picker also
   matches partial terms and tolerates one typo per name term of at least four characters.
   **Clear** resets the text and keeps the selected filter. From the search field, use ↑/↓
   to focus a result or Enter to select the top match for a typed query. In the list, use
   ↑/↓ or Home/End to move and Enter to select. Esc closes the picker and returns focus.
   The filter starts at **Active**; choose **Archived** or **All** to view
   history. After selection, the picker collapses under **Change plan** and the loaded plan receives
   focus. No document or run is selected automatically; there is no file picker
   or alternate-folder search. Missing worktree/corpus, empty inventory, inaccessible or unsafe
   sources are shown separately. Refresh the list and choose again if a candidate changed or moved.
   Explicit callers can still supply an absolute authorized `root` and canonical `planId` to
   `planning-execution-canvas`; for example, select **abc123 — intent** with
   `{"root":"C:\\work\\consumer","planId":"abc123"}`. A plan alone selects no run. Check its
   Git baseline status separately from its recorded stage, RFC, Capture and checklist.
3. Use **Refresh** to update **Sessions**, with or without a plan. The panel also re-reads
   any selected plan and explicitly selected recorded run, plus their available observations.
   **Auto-refresh** starts enabled at **1 minute**. Use **Refresh settings** for **1, 2, 5 or 10 minutes**,
   or turn the switch off for manual updates. It runs only while the page is visible, skips overlapping
   reads, and resets to enabled at one minute on reconnect. Refresh retains the open document,
   reader/page position, disclosures, search and filter. Displayed data is a timestamped observation,
   not real-time monitoring. A failed read is labeled stale/unverified or unavailable for the affected source;
   switching sources does not carry over the previous plan or run. A bare-open panel keeps its
   plan-choice buttons; selecting another clears the previous data, including on failure. For an
   explicit-input panel or a different root, close the panel and open the new selection. Focusing
   the same instance does not change its open input.
4. On reconnect, the provider re-resolves the open plan input. A former owner transfer or live
   observation is not restored. Bare-open panels reuse a valid workflow link, otherwise they return to the list.
   If the provider is disabled, unavailable or unsupported, continue
   with the normal `/cip` or `/ci` conversation. Use the original owner picker if it exists; otherwise
   copy the selectable `/cip` reference and submit it yourself. A reference does not open a picker or
   bypass reconfirmation.
   Re-enabling the plugin can leave its request-activated provider dormant and an existing panel
   showing the stale/unverified warning. Open the canvas again to activate the provider and reconnect;
   enabling alone is not proof that the retained page is usable.

## Session overview

The sticky header keeps the plan picker, checklist count, and refresh controls available.
**Checklist**, **Sessions**, **Plan docs**, and **History** show one section at a time. Selecting
a plan opens **Checklist** for phase progress; refresh stays on the current tab. **Sessions**
and **History** are available without a selected plan.
**Needs attention** lists reported session blockers and can point to the next human checklist
step without declaring the run blocked or complete. The viewing-session tile shows App
activity and reported AI credits before or after selecting a plan or run. Visible descendants
get their own tiles, nested by coordinator. Collapse **Coordinated sessions** to hide the tree
without hiding its count or the separate **Needs attention** list. Refresh keeps it collapsed.
Within each group, sessions with an attention badge such as **Needs input** appear first. Tiles
show branch, mode and current busy time when reported, without exposing questions or error text.
Idle does not mean work is done.

**Runtime subagents** are tasks in this conversation, not separate App sessions or plan-step
assignments. Each card shows the agent name, status, and a short activity excerpt. Open
**Agent details** for reported active time, model, longer activity, latest result, and errors.
The runtime subagent section is inside the current-session tile and distinguishes no reported
agents from unavailable status. Click a child tile to focus its session when the App offers
navigation. An explicit assignment or timestamped report supplied by the coordinator appears
on that child tile, not as inferred activity or a transcript excerpt. Under **Viewing session details**,
**Credits by configured agent** aggregates
invocations by name and is already included in the viewing-session total. Partial billing is labeled as a reported
subtotal; unavailable billing is not zero. App child-session and runtime invocation credits are
unavailable; the viewing-session total is not an estimate of plan cost.

The session observation has its own timestamp. **No visible coordinated sessions** means the
status read succeeded; unavailable or stale status does not mean there are no descendants. The
canvas does not guess missing relationships from the plan, journal, or repository. A failed
plan read does not hide a successful session observation, and unavailable session status does
not discard a successful plan read.

## Reading artifacts

**Reviews** is one compact tile under **History**, not a row of cards for every review. Open it for repository-wide
DR/CR history, then filter by review type or **Needs decision / unfinished runs**. Expand a run to
read its scope/source, full report, all findings, and the agent's or operator's recorded decisions
and reasons. **Decision trail** preserves earlier dispositions when a choice changes. It records
routine accepted/rejected/deferred advice too, not only findings raised to you. Nothing in this
drawer answers a pending question or grants approval.

New review workflows record starts and results even for chat-only and live CI reviews. A start
without a result stays unfinished; missing history never means a clean review. Earlier saved plan
reports are available separately under **Saved plan reports**; old chat-only reviews and unrecorded
reasons cannot be reconstructed. This requires the updated canvas and review/workflow plugins.
Refresh re-reads the history while keeping the open review, filters and disclosures.

History is saved locally outside Git under
`$COPILOT_HOME/extensions/planning-execution-canvas/artifacts/reviews/` (default `~/.copilot`).
Linked worktrees share it through their Git common-directory identity. It survives sessions but is
not synced to another machine; moving the repository changes that identity. Logging failures are
shown and reported, without blocking review or execution. Saved history never restores live evidence.

Phases start expanded so their steps and pending, in-progress or done marks are visible. You can
collapse a phase, and refresh preserves that choice. Counts reflect the recorded checklist, not
execution acceptance; empty phases are not counted as complete.

In **Plan docs**, click a document tile to open its contents in a read-only side pane **inside the canvas**, not a
separate editor. On narrow panels the reader appears above the overview. **On this page** lists
document headings; **Close document** returns focus to its tile. Refresh keeps the open document,
while changing plans clears it. **Source and checklist details** holds secondary metadata.

Markdown headings, lists, quotes and code are formatted for reading. In **Plan docs**, each
table row becomes a bullet with bold column labels (such as **ID**, **Requirement** and
**Acceptance Criteria**) and values that wrap to fit the pane. The source Markdown stays unchanged.
Checkboxes are disabled.
HTML comments stay hidden and plain implementation-contract disclosures can expand; other raw HTML
is displayed as text. Mermaid fences render locally as static diagrams and switch with the App's
light or dark theme without a refresh. Expand **Mermaid source** to read the original code. If a
preview cannot render, the canvas shows its source instead. Artifact and diagram links are inactive,
and images do not load remote content.
Only the viewer's generated contents links navigate.

Select text in an open Markdown document, right-click inside the selection, and choose **Ask Copilot**.
The reader toolbar offers the same action from the keyboard. The composer previews the quote and
its source. Type a question or action request and choose **Send**, or press **Ctrl+Enter** from
the question field, to queue it in this panel's conversation without interrupting current work.
**Enter** alone adds a newline. **Cancel** or **Esc** before sending queues nothing. The quote
is limited to 4,000 characters and the request to 1,000; no file is attached or edited.

The chat message shows what you typed, followed by `Selected passage · <filename>`.
Copilot also receives the quote and full plan file reference as context.

Refresh keeps a draft for the same source. If the document changes or can't be refreshed, the
composer keeps the draft and blocks sending against the old snapshot. If queuing can't be
confirmed, the draft stays open and isn't retried; check the conversation before sending again.
A queued status confirms submission, not an answer.

## Execution at a glance

Under **History**, choose a run to inspect its journal in the selected plan's `assets` directory. Even a
single journal needs an explicit choice; no newest-run guess is made. This does not resume the run.
The last run record and recent journal timeline expose dispatch, decisions, waits, verification,
integration and terminal outcomes as history, not new approvals or current gates.

**Plan decision history** separately shows the selected plan's existing
`assets/unattended-decissions.md`, even without a selected run. Its entries have no exact run
identity binding and are not attributed to the selected journal. They do not establish acceptance,
current status or a live question. A missing file shows **No assets/unattended-decissions.md found.**
without an error; missing optional documents show **No &lt;document&gt; found.** Unreadable or malformed
history still shows an error in that section; valid plan documents and journal history remain
available. Refresh re-reads this source without changing it or creating a log.
Both histories open in the full-height right drawer; **Esc**, **Close**, or a click on the dimmed
area dismisses it. Decision summaries are readable on open, with the original selected criteria
and rationale under **Decision details**. Plan documents still open beside the overview.

Each recorded assignment shows its step and App session, observed status/attention flags, worker
and parent checklist marks, current busy-period duration, latest journal activity and recorded result.
Worker marks are read from the session's own linked worktree; they do not require a merge to appear.
**Done - not reflected in parent** means the worker checked the step but the parent still has not.
It does not mean the result was accepted. The coordinator still owns evidence checks and integration.
An idle session is not necessarily finished, and its present activity may concern later work.
Unavailable sessions, changed checklist structures and inaccessible worktrees remain explicit.

Refresh samples up to 16 uniquely assigned App sessions for a selected run and up to 20 runtime
agents for the viewing-session overview, two detail reads at a time. RPC observation calls have a
10-second timeout and pending requests are not duplicated. Worker checklists use the existing
bounded reader, never the primary checkout or another repository.
Hosts without the offered App `get_session` tool keep session details unavailable; no fallback starts
or reconnects another session. Session reads use the normal native tool permission pipeline.

## Optional known execution source

Ask Copilot to use the canvas's `show_execution` action only when the owner has already supplied
one exact run. The action takes `source` with `kind`, `runId`, `writerId`, `journalPath`, and the
exact `repositoryRoots` map. For `ordinary`, supply the owner's existing read-only `ownerResult`
(`Records`, `Accepted`, `SourceCommit`, `RequiresCurrentEvidenceAndScopeReview`). A recovered result
is historical. For `issue`, supply the identity of the explicitly selected recorded issue run;
the viewer uses the existing handback reader. Do not start/resume a writer to obtain data.

Optional `observations` supply already matched worker assignment status, activity and pending-input
status, not question text. An existing `podmanObservation` needs the matching `source.podmanTarget`
with the exact Podman engine, connection and container ID, as well as the same run/source binding.
There is no discovery or engine probe. After the action, focus the same canvas instance to show the
new transfer; the action does not push into an open page. **Refresh** checks bindings but cannot
re-observe activity or container state, or refresh an ordinary owner result. The old observations
become stale or unavailable and checked ordinary acceptance is shown only as history.
This transferred acceptance view is separate from recorded-run history. Selecting a recorded run
clears a prior owner transfer; supplying another owner transfer clears the recorded-run selection.

Packaged fixtures cover the readers, loopback refresh and lifecycle callbacks. They do not prove
installation, in-App rendering/reconnect, or live worker/Podman matching. For local App qualification,
use the exact intended revision in a disposable consumer; check draft/verified and known-run views,
inert Markdown and static Mermaid previews, a source change followed by Refresh, reconnect without transfers, unchanged
owner files, and ordinary `/cip` and `/ci` availability when the provider is disabled. Do not treat
fixture observations, engine availability or an image ID as qualification of a real live path.
