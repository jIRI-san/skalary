# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- DEC-1: Operator selected maintenance option 3 and, after details, confirmed a bounded recent subset ordered by most recently updated files, an omitted-count/local-store notice, retention of every file and explicit selected-invalid-record errors on 2026-12-18. Omitted contents are not validated or treated as resolved; older reports require local access.
- DEC-2: Preserve existing repository-owned limits: 1 MiB per run, 8 MiB projection, inert Markdown, secret/path guards and advisory evidence separation (docs/design-notes/architecture/planning-execution-canvas.design.md:44-52; docs/architecture-notes/arch-direct-workflow.md:126-142). Follow Simplicity First: no database, cache service, background compaction or storage migration.
- DEC-3: Keep original reader fields compatible; small additive count metadata and private deterministic ordering are delegated. Canonical scripts are edited in scripts/skalary; existing native generator/catalog ownership applies. Coordinate shared renderer/test writes with plan 3c134f; no functional cross-plan dependency is inferred.
- DEC-4: Local deterministic reader/renderer proof is the selected acceptance environment, not live App qualification or a broad/premium audit. Operator answer "Confirm all as Must" on 2026-12-18 confirms this agreement and assigns REQ-1 Must. No omission branch or implementation/publication/merge authority is granted by this planning choice.
