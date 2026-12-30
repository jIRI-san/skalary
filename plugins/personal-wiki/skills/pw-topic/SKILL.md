---
name: pw-topic
description: "Create or browse topics in the configured personal Markdown wiki."
argument-hint: "list | create <title> | open <topic>"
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

For `open`, resolve the topic from the list and return its Markdown page link (`Path`).
Ask the user when multiple entries fit. Return the new page link after creation. Description
and aliases are optional; do not infer them if the user did not supply them. On an unconfigured
vault, direct the user to `/pw-config`; do not initialize it as part of this action.
