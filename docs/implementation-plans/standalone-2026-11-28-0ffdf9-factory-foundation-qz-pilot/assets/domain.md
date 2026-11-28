# Domain Model

## Terms and meanings
- **Plan**: one approved outcome, immutable criteria and caller-facing interface decisions, anchored in one declared planning repo.
- **Slice**: an independently verifiable outcome, with dependencies, a declared repo and base. For the new coordinator a phase is a checkpoint: its number is neither a runtime selection nor an implicit dependency.
- **Revision set**: named repositories and their exact commits, including unchanged dependencies needed for the integration check; not a single cross-repository SHA.
- **Terminal revision**: the identified result set at completion or failure, not the later journal/archive commit; a human pause is nonterminal.

## Actors and boundaries

- Operator owns scope, interfaces, permissions, budgets and merge. Coordinator owns admission, bounded decisions, dispatch and integration. A worker owns one writable checkout by assignment, not by OS isolation. In-container siblings and test processes share a trust boundary. The PR publisher and deployment authority remain outside. A reviewer challenges the result; it cannot change the approved criteria.
- Consumer owns remote facts, PR publication and checks. Skalary analyzer has authorized read access to selected artifacts and emits advisory proposals only.

## Interfaces and ownership

- Binding caller-visible behavior: [decisions](decisions.md). Rough calls and end-to-end flow: [design](design.md). Use one writer per integration branch, not one worker per project.

## Invariants

- Simulation and evidence of live execution are distinct. Receipt of a message is not completion. Delivery and feedback have separate outcomes.
- Validate the result against the starting identity, accepted revision set and current scope. Do not recover approval from an old review report, overwrite unrelated work, or copy publisher credentials into the worker runtime or journal. Refuse work whose trust assumptions exceed the effective restrictions.
