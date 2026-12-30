# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Project: A root topic that the operator establishes in a vault.
- Area: A named child topic with one parent. The path of names helps the agent interpret it; the stable topic ID selects it.
- Note: A reference captured directly into one topic or the vault Inbox; a note does not add a topic level.
- Evidence: An operator-specified area path or the current capture and a distinct saved capture supporting the same inferred area in one project.

## Actors and boundaries

- Operator controls project roots and may name a destination.
- Capture agent resolves project and area from the allowed source summary, scoped catalog and bounded saved summaries.
- Packaged helper owns selector validation and storage. Overview reads the tree and opens one topic's notes without writing.

## Interfaces and ownership

- Capture and browse continue to use the existing scope-bound local helper. The topic catalog adds its parent relation for both routing and display.

## Invariants

- A branch contains at most four topic levels starting with a project. A child belongs to one existing project, and sibling names/aliases cannot resolve ambiguously.
- Same-named areas can exist under different parents. Explicit valid selection takes precedence over inference.
- Topic and note data do not grant permission, change vault scope, or authorize source reads.
