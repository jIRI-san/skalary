---
name: pw-overview
description: "Open Wiki Overview for local topics, meeting review, tasks and the saved morning brief."
argument-hint: "personal | work"
user-invocable: true
---

# Open Wiki Overview

Open the native `wiki-overview` canvas with `open_canvas`; use a stable instance handle
for this vault scope. Default to the selected personal vault. The panel reads local records
on open and on **Refresh**. It does not configure vaults or automation.
Use **Search topics** to filter the topic tree by name, path, or description without reading notes.
Both topic searches try typo-tolerant matching locally if there are no literal matches.
In the topic sidebar, use Up/Down to focus a search result and Enter or Space to open it.
Use the **Clear** button (X) in the search field or press Escape to return to the topic tree.
In an opened note, the HTTPS **Source** link opens in a new tab. Other Markdown stays as text.
In the personal view, open an Inbox note, search or browse its destination picker, and choose
**Move to topic**. The picker's **Clear** button (X) resets the search and any selected destination.
Use **Open in VS Code** to open the selected vault folder in a new editor window.
On an open personal topic or reference note, **Edit in VS Code** opens that exact Markdown file.
**Edit** changes the title and description or summary in place, preserving line breaks in the
description or summary. Use VS Code for other Markdown changes. An inline save does not change
topic ancestry or saved links and refuses stale files.

For an explicitly requested work view, resolve this loaded plugin's root two directories
above the skill. Run its `scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig -Scope Work`
read-only. Show the selected root and require explicit authorization to display and update
local work meeting decisions there. Do not equate configuration with authorization.
After confirmation, open the panel with `{"workVaultKey":"<returned VaultKey>"}` and a
different instance handle than the personal view. If the root or identity changes, use a
fresh panel and bind the newly confirmed vault. Never send absolute paths as canvas input.

Use the system local zone unless the operator names another; pass it as `timeZone` in
the canvas input. Personal task rows can be marked done or edited in place; refresh if
the source Markdown changed. Work tasks and saved briefs are read-only.
Use the meeting panel controls for explicit select, dismiss or topic choice.
Saving a decision does not file a meeting, call Work IQ, or approve provider access.
Filing still requires normal approved intake with matching source evidence. Do not open a
browser substitute or an unapproved vault if the native panel or local access is unavailable.
