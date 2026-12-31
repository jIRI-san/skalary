---
name: pw-overview
description: "Open Wiki Overview for local topics, meeting review, tasks and the saved morning brief."
argument-hint: ""
user-invocable: true
---

# Open Wiki Overview

Open the native `wiki-overview` canvas with `open_canvas`; use a stable instance handle
for this vault. Use the one selected wiki for every feature. The panel reads local records
on open and on **Refresh**. It does not configure vaults or automation.
Use **Search topics** to filter the topic tree by name, path, or description without reading notes.
Both topic searches try typo-tolerant matching locally if there are no literal matches.
In the topic sidebar, use Up/Down to focus a search result and Enter or Space to open it.
Use the **Clear** button (X) in the search field or press Escape to return to the topic tree.
Notes and saved guides open as rendered Markdown, including Mermaid diagrams. **Source** shows
the unchanged Markdown; **Preview** returns to reading mode. Edits remain plain text.
The standalone HTTPS source link opens in a new tab. Other links, images and raw HTML stay inactive.
Select a passage in the visible preview or Markdown source. Right-click inside the
selection, or press **Shift+F10** or the **Context Menu** key with the reader focused,
then choose **Ask Copilot**.
Review the quote and note reference, then type a question or action request. Choose **Send**
or press **Ctrl+Enter** from the question field to queue it in this conversation. **Enter** alone
adds a newline; **Cancel** sends nothing. Chat shows the typed message followed by
`Selected passage · <filename>`. Copilot also receives the quote and full vault-relative note
reference as context. Topic descriptions, attachment lists, tasks, and briefs are not sources.
An unchanged refresh keeps the draft. For a stale selection, refresh and select the passage again.
If queuing is unconfirmed, check the conversation before trying again.
Open an Inbox note, search or browse its destination picker, and choose
**Move to topic**. The picker's **Clear** button (X) resets the search and any selected destination.
Use **Open in VS Code** to open the selected vault folder in a new editor window.
On an open topic or reference note, **Edit in VS Code** opens that exact Markdown file.
**Edit** changes the title and description or summary in place, preserving line breaks in the
description or summary. Use VS Code for other Markdown changes. An inline save does not change
topic ancestry or saved links and refuses stale files.

Resolve this loaded plugin's root two directories above the skill. Run its
`scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig` read-only and open the panel with
`{"vaultKey":"<returned VaultKey>"}`. No personal/work picker or separate local approval.
If the root or identity changes, reopen the panel for the newly selected vault.
Never send absolute paths as canvas input.

Use the system local zone unless the operator names another; pass it as `timeZone` in
the canvas input. Task rows, including meeting tasks, can be marked done or edited in place;
refresh if the source Markdown changed. Saved briefs remain read-only.
Use the meeting panel controls for explicit select, dismiss or topic choice.
Saving a decision does not file a meeting, call Work IQ, or approve provider access.
Filing still requires normal approved intake with matching source evidence. Do not open a
browser substitute or an unapproved vault if the native panel or local access is unavailable.
