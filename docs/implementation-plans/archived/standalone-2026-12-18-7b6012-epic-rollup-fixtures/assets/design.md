# Design RFC

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- REQ-1 restores the eight existing rollup cases without changing production behavior.

## Components and boundaries

- Edit only the stale successful setup calls in Epic.Tests.ps1's rollup context; mirror the neighboring working AppCi.EpicBlockedSibling setup.
- Preserve test bodies and assertions after setup. Update the plan-workflow note as part of implementation.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- No caller-visible boundary change: production scripts, parameter sets, rollup objects and manual commands stay unchanged.
- Test caller -> New-Epic scaffold -> New-Epic attach -> existing rollup assertion. Invalid production combinations still fail (DEC-1).

## Program flow

```mermaid
flowchart TD
    A[Create child fixture] --> B[Scaffold epic]
    B --> C[Attach children and dependencies]
    C --> D[Run unchanged rollup assertions]
```

## Tradeoffs and open choices

- Selected: separate direct calls, matching shipped admission and the working control fixture.
- Rejected: merging production parameter sets to accommodate tests; that changes the interface instead of repairing stale callers.
- No active ordinary plan overlaps. The old maintenance finding and current reproduction remain historical evidence, not proof of a production rollup defect.

## Planning estimates

**Rough implementation effort:** 30-90 minutes, assuming the eight cases pass once setup is corrected. Planning estimate, not observed duration.

**Complexity:** 1/10. Existing local setup pattern and assertions, with no production interface change. **Effort:** 2/10.

## Optional call stacks

The Mermaid flow is sufficient.
