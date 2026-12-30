---
name: pw-topic
description: "Create or browse wiki topics and manage their optional repository bindings."
argument-hint: "list [work] | create <title> | open <topic> | repos <topic> | bind <topic> <repository URL(s)>"
user-invocable: true
---

# Personal wiki topics

Resolve `<plugin-root>` two directories above this loaded native skill. Use the packaged
helper directly and pass literal argument values (PowerShell single quotes; double embedded
apostrophes). Do not write a topic or change its bindings unless requested.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ListTopics
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action NewTopic -Title '<title>' -Description '<short description>' -Aliases '<alias one>','<alias two>'
```

For `open`, resolve the topic from the list and return its Markdown page link (`Path`).
Ask the user when multiple entries fit. Return the new page link after creation. Description
and aliases are optional; do not infer them if the user did not supply them. On an unconfigured
vault, direct the user to `/pw-config`; do not initialize it as part of this action.

For `repos` or `bind`, inspect `ShowConfig` in the selected scope, resolve the existing topic
with `ListTopics`, and bind its ID and the inspected vault root and ID. Do not create a topic.
`GetTopicRepositories` returns its current host/path bindings. `SetTopicRepositories` replaces
the list: keep unrelated entries for an add or remove request, and send `-Repository @()` only
when the user requests clearing all bindings. Ask on ambiguous intent. Use ordinary HTTPS,
`ssh://`, or Git-style `git@host:path` origins. Never echo raw origins with credentials.
To keep an existing `host/path` binding in a replacement list, pass `https://host/path.git`.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action GetTopicRepositories -TopicId '<existing ID>' -ExpectedVaultRoot '<root>' -ExpectedVaultId '<id>'
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action SetTopicRepositories -TopicId '<existing ID>' -ExpectedVaultRoot '<root>' -ExpectedVaultId '<id>' -Repository @('https://example.org/team/guide', 'git@example.org:team/demo.git')
```

Personal scope is the default. For an explicit work-topic request, get `ShowConfig -Scope
Work`, confirm the approved root and applicable local work-data permission, and add
`-Scope Work -WorkScopeApproved -ExpectedVaultRoot '<approved root>' -ExpectedVaultId '<approved ID>'`.
Never fall back to personal storage or create a missing work topic as part of meeting filing.
