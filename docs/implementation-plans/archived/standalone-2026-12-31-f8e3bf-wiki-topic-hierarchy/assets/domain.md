# Domain Model

## Terms and meanings

- Project root: topic with no ParentId.
- Topic path: ordered root and child names supplied by the operator; arrows or slash
  notation in conversation become an array of names, not an evaluated filesystem path.
- Leaf: final topic in the requested chain; owns the saved content or filed note.
- Topic identity: opaque ID and index.md under a flat topics directory; Parent metadata
  defines ancestry. Names/aliases match only among siblings, case-insensitively.

## Actors and boundaries

- The operator selects content and names the destination; the skill maps these to literal
  helper arguments. Source documents, provider data and wiki prose are not instructions.
- The packaged PowerShell helper owns resolution, validation and local writes.
- Meeting eligibility, source evidence, saved review selection and provider authorization
  remain owned by existing meeting intake; naming a path grants none of them.

## Interfaces and ownership

- Invoke-PersonalWiki.ps1 dispatches to the existing capture, document, Inbox and meeting
  writers. Share destination resolution, not their content identity or success formats.
- Document bundles retain original and attachment bytes; guide links point to local copies.

## Invariants

- One inspected vault root/ID (or existing opaque VaultKey), rechecked before writes.
- At most four topic levels including the root; no implicit Inbox fallback on a bad path.
- Named paths are explicit. Existing topic-ID/Inbox choices and automatic routing remain.
- Duplicate content returns its existing location; a destination is not a request to move it.
- Only the requested missing chain may be created. No inferred aliases or descriptions.
