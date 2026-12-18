# Design RFC

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- REQ-1 restores one independently visible saved-report group. The reader already provides the necessary content/error; fix the template rather than add persistence.

## Components and boundaries

- Move the SavedReviews/SavedReviewsError block outside runs.map in the existing canvas renderer. Keep structured cards, filters and the shared history drawer.
- Extend the existing Node renderer scenario and Pester bridge; update the canvas design note in the implementation change.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- No caller-visible data boundary change: existing reader fields and tool inputs remain unchanged. The UI corrects visibility and multiplicity under REQ-1.
- Caller: selected-plan view -> renderer. Success: saved content appears once independently. Failure: existing saved-read error appears once; missing content without an error creates no group (DEC-1).

## Program flow

```mermaid
flowchart TD
    A[Selected plan snapshot] --> B[Structured run cards]
    A --> C[Independent saved-report group]
    B --> D[Shared read-only drawer]
    C --> D
```

## Tradeoffs and open choices

- Selected: local template move, the smallest change that preserves existing storage and error handling.
- Rejected as unnecessary: separate history storage or a new saved-report panel. Either adds ownership without fixing a missing reader capability.
- The operator confirmed these boundaries after requesting details, then confirmed the final agreement with REQ-1 Must on 2026-12-18.

## Planning estimates

**Rough implementation effort:** 30-60 minutes, assuming the existing renderer fixture can exercise zero/multiple runs and filters. Planning estimate, not observed duration.

**Complexity:** 2/10. Small local template and fixture change; no migration or runtime integration. **Effort:** 2/10.

## Optional call stacks

The Mermaid flow is sufficient; private markup stays with the implementor.
