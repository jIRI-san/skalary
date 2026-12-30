---
name: pw-topic
description: "Create or browse topics in the personal wiki or an explicitly approved work vault."
argument-hint: "list [work] | create <title> | open <topic>"
user-invocable: true
---

# Personal wiki topics

Resolve `<plugin-root>` two directories above this loaded native skill. Use the packaged
helper directly and pass literal argument values (PowerShell single quotes; double embedded
apostrophes). Do not write a topic unless the user requested creation.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ListTopics
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action NewTopic -Title '<title>' -Description '<short description>' -Aliases '<alias one>','<alias two>'
```

In the personal vault, `create` registers a project root (`ParentId` empty). For `open`,
resolve a topic from the list by ID or by following `ParentId` for a qualified path such as
`Atlas / API / Authentication`. Match each child only within its named parent. Do not guess
when no entry fits or multiple entries fit. Return the resolved or newly created Markdown
page link (`Path`). Description and aliases are optional; do not infer them. On an
unconfigured vault, direct the user to `/pw-config`; do not initialize it here.

Personal scope is the default. For an explicit work-topic request, get `ShowConfig -Scope
Work`, confirm the approved root and applicable local work-data permission, and add
`-Scope Work -WorkScopeApproved -ExpectedVaultRoot '<approved root>' -ExpectedVaultId '<approved ID>'`.
Never fall back to personal storage or create a missing work topic as part of meeting filing.
