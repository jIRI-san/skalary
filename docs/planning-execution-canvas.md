# Planning and execution canvas

The optional native `planning-execution-canvas` plugin is a read-only viewer for a selected plan in
the local Windows Copilot App. It does not start `/ci`, confirm criteria, answer questions, or edit
owner records. The exact installed package still requires human App qualification.

## Open and refresh

1. In a disposable local worktree, select the intended Skalary catalog revision in the normal
   native client and install/enable `planning-execution-canvas` when authorized. Verify version
   `1.0.1` or later in **Customize → Installed** in the App; the CLI profile can differ. Version
   `1.0.0` could be enabled without discovering the canvas because its manifest omitted the
   extension directory. The package bundles its readers and uses the App SDK; do not install an
   SDK package or copy an extension into the consumer's `.github/`.
2. With version `1.0.3` or later, **Open** without input lists plans from the current Git worktree's
   `docs/implementation-plans`, including archived history. Choose an ID-and-slug button even when
   only one plan is listed. Starting with `1.0.5`, open **Choose a plan** and search by ID or name.
   The filter starts at **Active**; choose **Archived** or **All** to view
   history. After selection, the picker collapses under **Change plan** and the loaded plan receives
   focus. No contents or run are selected automatically; there is no file picker
   or alternate-folder search. Missing worktree/corpus, empty inventory, inaccessible or unsafe
   sources are shown separately. Refresh the list and choose again if a candidate changed or moved.
   Explicit callers can still supply an absolute authorized `root` and canonical `planId` to
   `planning-execution-canvas`; for example, select **abc123 — intent** with
   `{"root":"C:\\work\\consumer","planId":"abc123"}`. A plan alone selects no run. Check its
   Git baseline status separately from its recorded stage, RFC, Capture and checklist.
3. Use **Refresh** in the open panel after the owner changes a selected source. The panel re-reads
   the selected plan and, if supplied, a known issue journal. Displayed data is a snapshot, not live
   monitoring. A failed read is labeled stale/unverified or unavailable for the affected source;
   switching sources does not carry over the previous plan or run. A bare-open panel keeps its
   plan-choice buttons; selecting another clears the previous data, including on failure. For an
   explicit-input panel or a different root, close the panel and open the new selection. Focusing
   the same instance does not change its open input.
4. On reconnect, the provider re-resolves the open plan input. A former owner transfer or live
   observation is not restored. Bare-open panels return to the list and require another choice.
   If the provider is disabled, unavailable or unsupported, continue
   with the normal `/cip` or `/ci` conversation. Use the original owner picker if it exists; otherwise
   copy the selectable `/cip` reference and submit it yourself. A reference does not open a picker or
   bypass reconfirmation.

## Reading artifacts

Version `1.0.5` adds document tiles and a phase/step overview. Expand a phase to see its steps and
pending, in-progress or done marks. Counts reflect the recorded checklist, not execution acceptance;
empty phases are not counted as complete.

Click a document tile to open its contents in a read-only side pane **inside the canvas**, not a
separate editor. On narrow panels the reader appears above the overview. **On this page** lists
document headings; **Close document** returns focus to its tile. Refresh keeps the open document,
while changing plans clears it. **Source and checklist details** holds secondary metadata.

Markdown headings, lists, tables, quotes and code are formatted for reading. Checkboxes are disabled.
HTML comments stay hidden and plain implementation-contract disclosures can expand; other raw HTML
is displayed as text. Artifact links and images do not navigate or load remote content, and diagrams
remain code. Only the viewer's generated contents links navigate.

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

Packaged fixtures cover the readers, loopback refresh and lifecycle callbacks. They do not prove
installation, in-App rendering/reconnect, or live worker/Podman matching. For local App qualification,
use the exact intended revision in a disposable consumer; check draft/verified and known-run views,
inert Markdown/diagrams, a source change followed by Refresh, reconnect without transfers, unchanged
owner files, and ordinary `/cip` and `/ci` availability when the provider is disabled. Do not treat
fixture observations, engine availability or an image ID as qualification of a real live path.
