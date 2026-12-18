# Design RFC

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- REQ-1 replaces whole-view refusal for an otherwise valid cumulative store above 8 MiB with a useful bounded subset and explicit omissions.

## Components and boundaries

- Keep the existing ReviewHistory local store and 1 MiB run/8 MiB view budgets. Select from regular candidate files by most-recent filesystem update before deserializing the chosen subset; use deterministic tie-breaking.
- Transport minimal additive total/omitted metadata through the existing reader; render a notice and existing local directory path beside the cards.
- Retain current per-record secret/path checks and independent plan/session error handling. Omitted contents are not parsed or represented as validated.
- Edit the shared canonical script in scripts/skalary and regenerate its existing native bundles through Sync-PluginScripts; follow plugin-registry ownership for affected package/catalog metadata.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- Caller: canvas provider -> Read-PlanningCanvas -> ReviewHistory -ReadOnly. Existing Runs/Error/Directory fields stay compatible; additive counts support the partial-view notice (REQ-1, DEC-1).
- Success below budget: all records remain available. Success above budget: recent updated files fit the same byte budget, count and path expose omissions, and bytes on disk stay unchanged.
- Selected unsafe/corrupt/secret-bearing input: existing explicit history error; do not silently substitute older healthy files. Omitted contents remain unexamined, with no inferred approval.
- UI: existing drawer and filters remain; filters operate on the displayed subset, not the whole retained store. No new older-run navigation is promised.

## Program flow

```mermaid
flowchart TD
    A[Enumerate existing local files] --> B[Select recent subset within byte budget]
    B --> C[Validate and read selected records]
    C --> D[Existing cards plus omission notice]
    C --> E[Explicit selected-record error]
    D --> F[Retain all stored bytes]
```

## Tradeoffs and open choices

- Selected: bounded recent view with local access to omitted records; this is the smallest useful reader/renderer change.
- Existing all-or-nothing refusal stays a valid simpler baseline but becomes unhelpful after normal accumulated growth; the operator selected improvement rather than retention of that choice.
- A complete in-canvas historical browser needs additional navigation and on-demand loading; deferred, not silently included.
- File-update ordering is not review-start ordering and can change after filesystem timestamp edits. The operator accepted this tradeoff after details.
- Plans 3c134f and 4a0652 share renderer/tests/design-note touchpoints; sequence or merge their local edits through the existing execution owner. There is no functional prerequisite and no cross-plan dependency marker.

## Planning estimates

**Rough implementation effort:** 1-3 hours, assuming the existing reader contract can accept small additive count fields and current focused fixtures cover the path/secret boundary. Planning estimate, not measured duration.

**Complexity:** 3/10. Selection, transport, UI notice and generated native copies must agree without changing stored data or weakening errors. **Effort:** 3/10.

## Optional call stacks

The Mermaid flow is sufficient; no new persistence or background owner is introduced.
