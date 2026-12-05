# Domain Model

## Terms and meanings

- **Plan review:** separately authorized review of one plan directory's planning diff. Distinct
  from internal pre-confirmation review, plan confirmation and implementation review.
- **Planning baseline:** unique Git commit introducing the current confirmation marker, with
  protected intent, requirements, risks and decisions. A PR's state does not establish this baseline.
- **Follow-up:** a material clarification, pending question, discussion outcome, or run observation
  that changes a plan or handoff. Not a transcript.
- **Observed vs. accepted:** dispatch/activity/recoverable results are observations. The owner
  accepts exact source and current evidence through the existing execution gate.
- **Infeasible approach:** concrete evidence disproves the planned route under admitted constraints.
  Another route may still satisfy the same promise.

## Actors and boundaries

- Operator owns material scope, publication and human gates. `/cip` owns confirmation mechanics
  and pre-confirmation review. `/ci` or its authorized coordinator owns execution and acceptance.
- A worker supplies scoped observations or results; the owner integrates and records acceptance.
  The canvas displays bounded owner state and sends no approvals.

## Interfaces and ownership

- `plan.md` and confined assets supply plan identity, content and checklist. Git supplies history
  and baseline truth. Existing App session tools and owned container/run journal supply runtime
  facts where visible. Mutable capture/decision notes supply context, not approval.

## Invariants

- Local planning remains available. No publication, proof, scope change or completed step can be
  inferred from a status message, plan review, unaccepted worker checkbox or intended target.
- Scope stops follow dependencies. Unaffected admitted steps do not wait because they share a
  phase or run with a blocked step.
