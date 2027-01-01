# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Archival effort:** one operator-authorized local App archival goal for a confirmed plan, spanning related finalization attempts.
- **Attempt:** one observed whole-plan terminal review start on the bound source. Preflight alone and internal delegated tasks are not separate attempts.
- **Shared contract:** an invariant used by multiple branches or components, such as a persisted record accepted by more than one reader.

## Actors and boundaries

- The implementor owns in-scope fixes and proof; the App coordinator owns attempt decisions; the finalizer owns the live review; the operator owns extensions, material promise changes and effect grants.

## Interfaces and ownership

- Use current owner decisions and observed review history to reconcile the budget. Reuse existing handoff and analyzer contracts for read-only lessons.

## Invariants

- The budget is independent of run IDs. Historical evidence cannot grant permission or prove a clean current review. Inspected plan context and retrospective lessons do not change protected criteria.
