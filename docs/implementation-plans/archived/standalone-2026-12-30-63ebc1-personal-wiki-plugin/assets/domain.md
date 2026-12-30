# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- A vault is an explicit local Markdown root. A topic is a user-created subject with a title, short description and optional aliases.
- A reference is a saved source link or meeting occurrence with a short summary and a stable local link. An inbox holds captures that cannot be filed confidently.
- An action is an evidenced commitment assigned to the signed-in operator, with editable status and a date only when the source supports it. An idea is a source-linked suggestion worth exploring, not a commitment.
- A review candidate is an occurrence that cannot be auto-filed because attendance or topic routing is uncertain. A saved disposition confirms or dismisses that occurrence and can select a topic. A morning brief is a derived snapshot of open tasks, not a second task store.

## Actors and boundaries

- Personal files are owned by the operator; the native package is owned by Skalary. Work IQ owns Microsoft 365 reads and reports what this tenant/account exposes.
- Work sources and all derived files are confined to the separately configured, company-approved work vault. A work invocation is explicit and never implicitly widens a personal search.

## Interfaces and ownership

- Skills interpret user intent and organize evidence; shared local helpers own validated vault writes, deduplication, and plain search. Meeting ingestion shares the local write path but acquires evidence through Work IQ.
- The local App scheduler owns wakeups; the same import owner handles manual and scheduled intake. The overview canvas reads vault files and commits explicit meeting decisions through the shared helper. The canvas does not own scheduling, provider authentication or task state.

## Invariants

- Provider-returned meeting occurrence identity is distinct from a calendar invitation or recurring series. Use occurrence/source evidence rather than a title to resolve and deduplicate.
- Missing evidence stays missing. Re-import does not duplicate meeting references, revert manually edited task state, or persist raw transcript text.
- Auto-filing needs supported meeting evidence, verified attendance, and an unambiguous topic. A durable pending or dismissed occurrence is not filed merely because another tick runs. A human disposition resolves only the uncertainty covered by that decision; it cannot waive missing artifacts or access.
