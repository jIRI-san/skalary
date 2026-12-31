---
name: pw-config
description: "Show, set up, attach, or switch the local wiki vault and manage its meeting rules."
argument-hint: "show | setup <folder> | attach <folder> | switch <folder> | rules [list | add | edit | pause | resume]"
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

## Manage meeting rules

Get the selected `VaultKey` from `ShowConfig`. For `/pw-config rules` or `rules list`,
list the rules read-only, with their names, stable IDs, prompts and enabled/paused states:

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ListMeetingRules -VaultKey '<VaultKey>'
```

For `/pw-config rules add <name>`, use the operator's prompt for what discussion to review.
For `rules edit`, `rules pause`, or `rules resume` with a name or ID, resolve one existing
rule from the list and use its ID. An edit preserves any field the operator did not ask to change:
pass the existing value for that field. Copy the exact stored ID; do not normalize or reconstruct it.
Preview the exact operation:

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewMeetingRule -VaultKey '<VaultKey>' -RuleChange Add -Title '<name>' -RulePrompt '<prompt>'
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewMeetingRule -VaultKey '<VaultKey>' -RuleChange Edit -RuleId '<existing ID>' -Title '<name>' -RulePrompt '<prompt>'
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewMeetingRule -VaultKey '<VaultKey>' -RuleChange Pause -RuleId '<existing ID>'
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PreviewMeetingRule -VaultKey '<VaultKey>' -RuleChange Resume -RuleId '<existing ID>'
```

Show the selected wiki and the exact proposed change, including the name, prompt and pause state.
Explain that the next previously approved transcript-rule visit uses the new set. Pausing
excludes the rule from future classification; resuming re-enables it under the same ID.
Previous tasks and their saved labels stay untouched. Saving changes local settings only;
it does not qualify Work IQ, approve or enable a visit, or backfill settled meetings.
Render the question in Markdown with this numbered list:

1. **Save this change** - Apply the exact preview to the selected wiki.

2. **Do not save** - Leave the current rules unchanged.

3. **I need more details** - Explain the effect before choosing.

Use the host's input tool when available, with **Do not save** as the default. Without a
picker, keep the rendered list and accept only the number or exact label. Details are not
consent; explain the existing visit's scope and re-offer the same choices. Missing, ambiguous
or declined responses never save. Only explicit selection of **Save this change** authorizes
applying the exact preview:

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action AddMeetingRule -VaultKey '<preview VaultKey>' -Title '<preview Name>' -RulePrompt '<preview Prompt>' -ExpectedInputId '<preview InputId>' -Confirmed
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action EditMeetingRule -VaultKey '<preview VaultKey>' -RuleId '<preview RuleId>' -Title '<preview Name>' -RulePrompt '<preview Prompt>' -ExpectedInputId '<preview InputId>' -Confirmed
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action PauseMeetingRule -VaultKey '<preview VaultKey>' -RuleId '<preview RuleId>' -ExpectedInputId '<preview InputId>' -Confirmed
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ResumeMeetingRule -VaultKey '<preview VaultKey>' -RuleId '<preview RuleId>' -ExpectedInputId '<preview InputId>' -Confirmed
```

Report a rejected stale preview, changed wiki or duplicate name without retrying the mutation.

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
