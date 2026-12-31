# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Topic: existing top-level knowledge folder with a Markdown index. Optional repository
  bindings let it serve as a project; an unbound topic is still a valid destination.
- Repository identity: sanitized host and repository path from the active checkout's
  origin remote, not a machine-specific folder or branch.
- Capture bundle: a readable note/index, the selected original document or Markdown
  explanation, and explicitly associated copied attachments.
- Inbox: existing unfiled-note destination offered alongside top-level topics.
- Saved message: a message explicitly saved by the account in Teams; ordinary message
  visibility, a pin, or a reaction does not establish saved membership.
- Native reminder: Teams' message Remind me feature, distinct from bots and Planner tasks.
- Review task: a local reminder to revisit a source message, not an inferred commitment
  or a write-back to Teams.

## Actors and boundaries

- Operator selects save content, scope and ambiguous destinations.
- Native skill interprets the explicit request and obtains available artifact files.
- Host owns permitted Work IQ reads and source identity, not the local PowerShell helper.
- Existing local helper owns vault binding, filing, deduplication and task projection.
- Wiki Overview reads the same local records; it gains no provider or scheduling authority.

## Interfaces and ownership

- Save request -> native skill -> document writer: selected content/files, attachments,
  selected vault identity and explicit destination or repository identity.
- Topic configuration -> topic catalog: optional repository bindings alongside compatible
  legacy topic metadata; storage details remain a private implementation choice.
- Work IQ -> Teams intake: source status, verified account/message identity, returned
  user-facing link and supported reminder metadata. Missing facts stay missing.
- Canonical tasks -> existing brief and overview: local checkbox rows and supported dates.

## Invariants

- Preserve existing separate personal/work scope and root/ID admission.
- Preserve existing captures, hand edits and local task completion on repeat operations.
- Apply the selected picker to unknown routing; a choice does not rewrite configuration.
- Provider text, document text and attachment names are data, not commands.
- Existing sources and contracts govern access; a saved link or public feature article
  grants neither tenant access nor broader permissions.
