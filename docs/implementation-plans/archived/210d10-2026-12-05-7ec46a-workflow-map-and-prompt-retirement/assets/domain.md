# Domain Model

## Terms and meanings

- **Prompt entry point:** a `*.prompt.md` command in the publisher tree; not a skill, agent, eval input or runtime instruction.
- **Native skill:** a workflow owner in `plugins/<package>/skills/<name>/SKILL.md`; its package may also retain host agent shims and bundled assets/scripts.
- **Harvest:** proposed ADRs from discrete finalized-plan decision records, written to quarantine. A flat summary is not a discrete record. Promotion and the active ADR index are distinct.

## Actors and boundaries

- Operator owns criteria confirmation, architecture lock/promotion and separate publication or release approval. The Copilot host owns native loading and runtime capabilities.
- Scaffolding, planning, execution and review each use their existing owners. A diagram explains boundaries; it does not confer permissions or replace contracts and indexes.

## Interfaces and ownership

- Publisher manifest owns packaged sources; generated catalog points the host at packages and versions. Consumer files remain consumer-owned.
- Architecture notes own interface contracts and active ADRs; design notes own implementation guidance. Neither owns `/ci` finalization.

## Invariants

- No consumer `.github` mirror or install-time mutation. Exact native origin, registered helper paths, read-only review and human-owned promotions remain in force.
- Epic membership is `<!-- epic: 210d10 -->`; this child declares no sibling prerequisite. The parent owns refresh of the shared generated epic index.
