# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Move discovery of shared contract defects before final review; use final review to sign off, not as the default diagnostic loop. Ordinary work does not inherit a new checklist.
- Example: the meeting rule flow accepted slice fixtures, but later repairs addressed malformed saved bytes and then unreadable files separately. Trace each affected reader of the record and verify that a bad record leaves valid siblings usable, rather than testing only the latest trigger. This is a workflow example, not new work on that product.

## Components and boundaries

- Implementor owns the affected-boundary trace and focused proof. The coordinator reconciles review starts, batches in-scope corrections, carries relevant proof into the exact-source sign-off, and owns operator questions. The finalizer retains sole authority for its live review. The existing analyzer and historical CIP path can reuse selected evidence but cannot approve or change work.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Implementor -> coordinator (REQ-2):** existing handback gains the affected guarantee, relevant readers/writers or alternate branches, proof refs and any uncovered path. In-scope gaps get repaired before handback; scope expansion goes to the coordinator.
- **Coordinator -> App admission (REQ-1, DEC-1/2/4):** use the existing owner decision, observed starts and current candidate. Return ready, reconcile, or stop with a reason before a declaration or worker launch. Same effort survives new run IDs and ordinary corrections/base merges. Preserve the separate current-source and publication checks.
- **Coordinator -> operator / later CIP (REQ-3/4):** show the current criteria versus outcomes achieved, first failing boundary and trigger, attempted repairs, real evidence and missing coverage. Offer a targeted continuation with one extra attempt and a proof target when viable, inspection/replanning without execution, or stop. Retain the minimal cited case in existing authorized surfaces for later planning.

## Program flow

```mermaid
flowchart TD
    A[Authorize bounded effort once] --> B[Implement and check affected contract]
    B --> C[Exact-source terminal review]
    C -->|Clean| D[Archive under existing permissions]
    C -->|First actionable blocker| E[Batch repair and verify affected proof]
    E -->|Progress and retry available| C
    E -->|No credible progress| F[Explain failure and offer choices]
    C -->|Budget exhausted| F
    F -->|Approve one targeted extension| E
    F -->|Inspect plan| G[Compare criteria and delivered outcomes]
    F -->|Stop| H[Preserve work]
```

## Tradeoffs and open choices

- Guide-only change rejected: it leaves fresh coordinators free to reset the loop accidentally. Per-retry approval rejected for unchanged in-scope repairs. An unlimited automatic loop is also rejected: useful repair work does not require repeated sign-off launches.
- Internal representation is delegated within the existing owner/admission surfaces. If enforcing the bound would require a new store, an unobserved handoff being treated as permission, or a weaker clean-review gate, stop for a scoped design decision. Late/deleted records are not proof no review started.

## Planning estimates

**Estimated AI credits:** Unknown. The configured App mix uses the `primary-model-high` coordinator and `primary-model-mid` implementor/standard review. Verified model/tier token rates and comparable fully metered work were unavailable. The estimate would need implementation, orchestration, focused local replays, review and bounded rework; excludes planning already spent and work on the historical meeting plan.

**Complexity:** 6/10. The main uncertainty is retaining the budget and actual permission across a fresh App coordinator without turning logs into gates. The focused implementor check is a small guide and evidence-flow change.
