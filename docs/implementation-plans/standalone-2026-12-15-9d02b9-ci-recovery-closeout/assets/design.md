# Design: history-only CI recovery closeout

Confirmed on 2026-12-15 by `Confirm all four as Must (Recommended)`. The operator selected
closeout only, REQ-1 through REQ-4 as Must, the risks and DEC-1 through DEC-4.
This confirms planning, not implementation, installation or trials.

## Outcome and proposed behavior

The current catalog source and offline proof are complete. Normal journal resume refuses its
owner-completed 7.2 because that step deliberately has no accepted worker reference. That guard
is correct for execution. The missing capability is an honest way to finish history without
claiming ordinary acceptance.

Add a small metadata-only operation to the existing journal module. It validates the explicit
owner/run binding, current protected criteria and exact available Git references, then reuses
the current confined event append. It records terminal `refused`: the ordinary worker attempt
was refused, while separately authorized owner delivery is described by existing exact refs.
It returns a history-only summary, never a resumed journal/revision set or ready status.
Normal resume remains refused afterward. See REQ-1/2 and DEC-1.

## Components and boundaries

- Canonical journal module owns opening/validation/locking/idempotent append; add no parallel
  parser, store or receipt. A narrow operation may reuse private declaration reconstruction,
  but must not call failed ordinary acceptance "restored" or expose a bypass-capable handle.
- Existing real-Git tests model checked owner progress with no accepted worker slice, and prove
  both the positive closeout and continuing execution refusal. Reuse normal rejection coverage.
- Existing native synchronization distributes the helper source. Coordinator/worker guidance
  states who must hold required review live, which report paths are writable and when an
  incompatible assignment stops. This is not a general solution to every atomic-review workflow.
- The original owner applies the real catalog closeout between accepted 1.1 and dispatch of 1.2.
  A worker never edits a foreign plan's journal. DEC-3 names the owning boundary and stop condition.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

**Caller:** sole original App coordinator. **Owner:** existing journal module.
**Rough input:** owner root, plan/run ID, writer ID, actual runtime identity, explicit repository
root map, stable event ID, bounded reason and exact commit/artifact references.
The exact command name/private organization is delegated; an existing helper extension or one
focused exported operation is acceptable. No generic "ignore acceptance" switch.

**Success:** `{ Status: closed-history-only, RunId, EventId }`, or an equivalent explicit summary.
No accepted-source list, mutable journal, revision set, evidence receipt or executable status.
The recorded kind/outcome is always terminal/refused for this operation. REQ-1/2 bind this promise.

**Failure:** use current explicit errors and append nothing for owner/run mismatch, criteria
drift, malformed/interrupted history, unavailable/unrelated refs, conflicting replay or archived
mutation. Do not silently fall back to ordinary resume or raw file writes. Exact duplicate
redelivery is idempotent through existing event identity.

**Hidden complexity:** confined file access, original-header preservation, identity comparison,
Git ancestry/ref availability and exclusive append belong inside the current journal owner.
The caller supplies actual identity and intent; text or stored review output cannot supply them.

**Acceptance:** real-Git positive/negative checks and packaged operation, plus the original owner's
observed closeout and exact history marker. Architecture guidance must state that this path cannot
release work; existing ordinary resume and barrier contracts remain unchanged.

## Program flow

```mermaid
flowchart TD
    A[Explicit original owner] --> B[History-only operation]
    B --> C[Validate identity, criteria, refs and journal]
    C --> D[Append terminal refused metadata]
    D --> E[Return history-only summary]
    A --> F[Ordinary execution resume]
    F --> G[Unaccepted completed step still refused]
```

## Tradeoffs and open choices

- **Chosen minimum:** close history, preserve strict execution acceptance. It fixes the bookkeeping
  gap without creating another way to complete or dispatch work.
- **Broader option not selected:** resumable owner acceptance; earlier estimate 1-2 days,
  effort 7/10, complexity 6/10. That requires separate acceptance-policy design and fresh proof.
- **Native limitation:** regenerated source and packaged fixtures are not installation or live
  App qualification. No plugin refresh or trial is part of this plan.
- **Review ownership limitation:** clarify the exact worker obligations before dispatch; if they
  cannot satisfy required review and atomic completion, stop then. Do not promise that guidance
  alone eliminates future interruptions.
- **Confirmed:** all four requirements are Must, with the risks and bounded decisions as written.
  No omission/alternative branch is authorized. Execution requires a separate request.

## Exact original-run application

After 1.1 is accepted and the owner checkout is clean, the existing owner uses the admitted updated
helper for `f98613-catalog-20261215`, writer `d47beafd-6a00-43fb-ba46-b4a238e70761`.
Check both current criteria baselines and that all declared 7.2 product paths still match reviewed
source `b827572334e698c0c20aced90322ff0f21a1b084`.
Use stable event ID `closeout-owner-recovery-7.2`; reference that source, original source-only
result `d290087ef0f724b5976b6adc65e10311ed131c07`, completion metadata
`f7eb77d2cb2486a18b64fe1cbf30171a86462b97` and the existing owner log.
Preserve the current journal bytes before calling, then verify the exact appended event, refused
outcome, original identities and refs, unchanged prior prefix and unchanged task/criteria/progress.
Commit only original owner journal/handback metadata before dispatching 1.2.
If any check fails, 1.1 remains usable and 1.2 stays blocked; never manufacture a normal slice
integration or reconstruct the old review. This operation is not performed during planning.

## Planning estimates

**Rough implementation effort:** 2-4 hours, assuming the current event/confinement helpers and
real-Git fixtures are reusable, the original owner remains available and no acceptance/schema change
is needed. Includes focused proof, bundle synchronization and one owner metadata application.
Excludes permission waits, native installation/qualification and future trials.
This preserves the estimate presented for the selected option; it is not measured duration.

**Complexity:** 4/10, effort 4/10. The implementation is local, but history/authority separation and
the worker/coordinator handoff must be explicit. A requirement for ordinary resumability invalidates
this design and returns to planning rather than extending it.
