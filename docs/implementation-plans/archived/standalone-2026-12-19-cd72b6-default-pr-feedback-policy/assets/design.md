# Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Make eligibility the default before classification, then run the existing propose, prepare
  and publish flow on the admitted items. Normalize the visible reply prefix before approval.

## Components and boundaries

- Reuse the GitHub snapshot and branch safety helpers. Keep selection within the current visit,
  using the skill's existing host-equivalent choices. Do not add shared runtime state.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Operator -> `/process-pr-comments` (REQ-1; DEC-1):** Show selectable feedback with its current
  PR, item key/revision and origin status. An explicit selection admits that revision. A changed
  or unavailable binding stops processing that input; do not silently transfer the selection.
  If the route lacks positive proof of human-owner origin, use the selection path; don't add a new
  provenance collector.
- **Skill -> reply helper (REQ-2; DEC-2):** Pass the approved, already prefixed body for the
  admitted item. Preserve exact preview, existing marker, target/review recheck, routing and
  safe deduplication. No write on absent approval, stale snapshot or unresolved push outcome.

## Program flow

```mermaid
flowchart TD
    A[Current GitHub review snapshot] --> B[Exclude known automation and select eligible feedback]
    B --> C[Check selection and propose fixes]
    C --> D[Approved edits and exact GHC reply preview]
    D --> E[Release approval and fresh snapshot]
    E --> F[Existing push and reply helpers]
```

## Tradeoffs and open choices

- Default-only keeps one flow; ordinary visits may need selection more often because provider
  author metadata is not trusted evidence of same-account human origin. Opt-in would preserve
  automatic broad classification for ordinary visits, but leaves two policy paths; not selected.
- The approved route allows explicit selection when origin is unknown; known automation is excluded.
  This is operator selection of data, not proof of human origin or a substitute for factory policy.

## Planning estimates

**Rough implementation effort:** 1-2 working days, assuming reuse of the existing GitHub helpers,
selection UI and mocked Pester fixtures. Excludes the later factory implementation.

**Complexity:** 5/10. The change is local, but thread revision drift and exact reply approval
span both skill instructions and helper behavior.

## Optional call stacks

The flow above is sufficient; private helper calls are delegated.
