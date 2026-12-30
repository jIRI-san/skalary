# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1: Project-root hierarchy.** The operator establishes roots; the cap of four topic levels includes the root but not notes. Use parent IDs on topic records and keep the reader project-scoped. Do not make hierarchy depend on physical folder nesting. Same-named areas under different parents are valid.
- **DEC-2: Bounded automatic child creation.** Reuse the deepest clear existing match. Create missing children under a known project only from an explicit operator-directed area or from two distinct captures supporting the same new area, including the current capture. A clear ancestor is the destination when new-area evidence is insufficient. If no project is clear, use Inbox. Prior captures used as evidence stay where filed. This is a scoped exception to Personal Wiki capture's current prohibition on implicit topic creation, not a change to the manual topic command or work-meeting policy.
- **DEC-3: Greenfield personal capture only.** The operator reports no installed base and excludes backward-compatibility work. Do not add migration, reclassification, parallel data formats, new dependencies, or background processing. Retain the design note's selected-vault binding, authorized source read and inert Overview rendering limits.
