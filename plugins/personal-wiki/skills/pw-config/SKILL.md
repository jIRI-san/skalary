---
name: pw-config
description: "Show or explicitly set up, attach, or switch the local wiki vault."
argument-hint: "show | setup <folder> | attach <folder> | switch <folder> | rules add <name>"
user-invocable: true
---

# Wiki configuration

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

## Add a meeting rule

For `/pw-config rules add <name>`, use the operator's prompt for what discussion to review.
Get the selected `VaultKey` from `ShowConfig`. Preview the exact name and prompt:

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewMeetingRule -VaultKey '<VaultKey>' -Title '<name>' -RulePrompt '<prompt>'
```

Show the selected wiki, proposed name and prompt, and explain that the next previously
approved transcript-rule visit can use the rule to create an undated review task. Saving
changes local settings only; it does not qualify Work IQ or approve or enable a visit.
Render **Save this rule**, **Do not save**, and **I need more details** in that order, then
use the host's input tool with **Do not save** as the default. Details are not consent;
explain the existing visit's scope and re-offer the same choices. Only explicit **Save this
rule** authorizes adding the exact preview:

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action AddMeetingRule -VaultKey '<preview VaultKey>' -Title '<preview Name>' -RulePrompt '<preview Prompt>' -ExpectedInputId '<preview InputId>' -Confirmed
```

A stale preview, changed wiki, or existing rule is not overwritten. Report the refusal.

## One wiki

The selected vault supports capture, guides, topics, search, editing, meetings, tasks and
briefs. Do not ask for a personal/work scope. The operator owns content separation and
storage choices, including Git. Configuration does not approve provider access or schedules.

On Windows, a local OneDrive-synced folder can contain the vault. Use its absolute local
path, not a OneDrive URL. On another machine, let OneDrive sync the vault, then preview
and attach that machine's local copy. Symlinks and junctions are not supported.

Existing `.personal-wiki` and `.work-wiki` vaults can be attached without rewriting their
markers or content. A single legacy selection remains usable. If both legacy selections
exist, report both configured destinations from the error and ask which absolute folder
to attach; never choose, merge, or move their files automatically. Confirm attachment using
the same preview flow above. New vaults use `.wiki`; the settings file keeps its existing name.
