# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- DEC-1: Operator selected maintenance option 1 and confirmed the expanded boundaries on 2026-12-18. Move the existing saved-report group outside structured cards; do not reconstruct absent history.
- DEC-2: Repository-owned limits apply: Simplicity First (docs/design-notes/project/simplicity-first.design.md:9-17), inert read-only history and separate evidence ownership (docs/design-notes/architecture/planning-execution-canvas.design.md:30-52). Preserve those boundaries; use canonical publisher sources and existing distribution tooling if needed.
- DEC-3: Local renderer/fixture proof is the acceptance environment; no premium audit, new dependency or live App qualification is required. Operator answer "Confirm all as Must" on 2026-12-18 confirms this agreement and assigns REQ-1 Must, with no omission branch. It grants no implementation, publication or merge authority.
