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

For an explicitly requested work view, resolve this loaded plugin's root two directories
above the skill. Run its `scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig -Scope Work`
read-only. Show the selected root and require explicit authorization to display and update
local work meeting decisions there. Do not equate configuration with authorization.
After confirmation, open the panel with `{"workVaultKey":"<returned VaultKey>"}` and a
different instance handle than the personal view. If the root or identity changes, use a
fresh panel and bind the newly confirmed vault. Never send absolute paths as canvas input.

Use the system local zone unless the operator names another; pass it as `timeZone` in
the canvas input. Use the panel controls for explicit select, dismiss or topic choice.
Saving a decision does not file a meeting, call Work IQ, or approve provider access.
Filing still requires normal approved intake with matching source evidence. Do not open a
browser substitute or an unapproved vault if the native panel or local access is unavailable.
