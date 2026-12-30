---
name: pw-config
description: "Show the personal wiki selection, or explicitly set up, attach, or switch its local Markdown vault."
argument-hint: "show | setup [absolute folder] | attach <absolute folder> | switch <absolute folder>"
user-invocable: true
---

# Personal wiki configuration

Resolve `<plugin-root>` two directories above this loaded native skill. Run its packaged
helper directly. Do not fall back to a checkout, create configuration on load, or use raw
filesystem writes. Use literal argument values (PowerShell single quotes, doubling any
embedded apostrophe), not interpolated commands.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig
```

Default to `ShowConfig`; report the current root and settings path or, before setup, the
proposed `PersonalWiki` folder in the user profile. This is read-only. Report an invalid or
missing selected vault as an error, not as permission to use the default.

For requested setup, attachment or switching, preview the selected path. Omit `-VaultPath`
only when proposing first-time default setup; take the absolute path from the successful
preview, even when it came from the default.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewConfig -VaultPath '<absolute folder>'
```

Show the exact resolved `VaultRoot`, whether `Setup` initializes it or `Attach` recognizes
it, and that switching leaves old files in place. Ask for explicit confirmation using the
host's input tool. A missing, ambiguous or declined answer is not confirmation. Apply only
the previewed mode, root and, for `Attach`, `VaultId`; do not turn a rejected attachment into
setup or try another folder on error.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action SetConfig -VaultPath '<preview VaultRoot>' -Mode Setup -Confirmed
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action SetConfig -VaultPath '<preview VaultRoot>' -Mode Attach -ExpectedVaultId '<preview VaultId>' -Confirmed
```

Report the selected folder and any error. This skill manages the personal vault only.
