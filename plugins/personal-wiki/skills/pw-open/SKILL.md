---
name: pw-open
description: "Open the selected personal wiki folder in a new local VS Code window for browsing and editing."
user-invocable: true
---

# Open the personal wiki in VS Code

When the operator requests the personal wiki in VS Code, resolve `<plugin-root>` two
directories above this loaded native skill. Run the packaged helper directly.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig
```

If the personal vault is unconfigured or invalid, report it. Do not choose a different
vault, configure one, or open the repository. Use the returned personal `VaultKey`.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action OpenPersonalWiki -VaultKey '<VaultKey>'
```

Report that VS Code was asked to open the selected folder if the helper returns
`requested`. If the launcher is unavailable, report the error and show the validated
personal vault path for **File > Open Folder**. Do not install VS Code or change settings.
