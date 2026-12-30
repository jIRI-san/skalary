---
name: pw-config
description: "Show or explicitly set up, attach, or switch a local personal or work wiki vault."
argument-hint: "show [work] | setup [work] <folder> | attach [work] <folder> | switch [work] <folder>"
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

## Work vault

Only when the user explicitly requests work configuration, use `-Scope Work` on every
config call. There is no default work root. Show its current state read-only; a separate
work marker is required for attachment, and work paths cannot overlap personal storage
or be inside a Git repository.

For work setup or switching, preview an explicit path as above with `-Scope Work`. Confirm
the resolved destination and whether creating or attaching it is authorized. Apply with
`-Scope Work -WorkScopeApproved` only after that explicit destination approval, in addition
to the normal `-Confirmed` and the attachment ID check. Configuring a work folder does not
grant company permission to process or retain content, carry forward an intake approval,
or enable a schedule. Report the selected folder and any error.
