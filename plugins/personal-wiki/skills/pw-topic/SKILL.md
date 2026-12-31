---
name: pw-topic
description: "Create or browse wiki topics and manage their optional repository bindings."
argument-hint: "list | create <title or topic path> | open <topic> | repos <topic> | bind <topic> <repository URL(s)>"
user-invocable: true
---

# Wiki topics

Resolve `<plugin-root>` two directories above this loaded native skill. Use the packaged
helper directly and pass literal argument values (PowerShell single quotes; double embedded
apostrophes). Do not write a topic or change its bindings unless requested.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ListTopics
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action NewTopic -Title '<title>' -Description '<short description>' -Aliases '<alias one>','<alias two>'
```

In the selected wiki, `create <title>` registers a project root (`ParentId` empty).
Description and aliases are optional for this single-title route; do not infer them.
For explicit hierarchy creation, inspect `ShowConfig`, bind its root and ID, and use
`-TopicPath` with the literal operator-supplied names instead of `-Title`, `-Description`,
or `-Aliases`. The helper reuses sibling names or aliases and creates missing levels up
to four, including the root. Return the leaf `Path`, whether created or already present.

```powershell
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action ShowConfig
<plugin-root>/scripts/Invoke-PersonalWiki.ps1 -Action NewTopic -ExpectedVaultRoot '<root>' -ExpectedVaultId '<id>' -TopicPath @('Atlas', 'API', 'Authentication')
```

For `open`, resolve a topic from the list by ID or by following `ParentId` for a qualified path such as
`Atlas / API / Authentication`. Match each child only within its named parent. Do not guess
when no entry fits or multiple entries fit, and never create topics to satisfy `open`.
Return the resolved Markdown page link (`Path`). On an
unconfigured vault, direct the user to `/pw-config`; do not initialize it here.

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

All topics share the selected wiki, including meeting destinations. Do not ask for a
personal/work scope. An explicitly requested manual hierarchy belongs to `/pw-meetings`,
which checks eligible evidence and saved review choices before creating topics. Do not
pre-create topics for it or create topics for inferred or scheduled meeting routing.
