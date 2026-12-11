# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Requirement: operator-selected outcome with acceptance, validation technique and priority.
- Acceptable alternative: explicitly agreed simpler outcome, not a runtime weakening of acceptance.
- Planner addition: consequential proposed scope or precision not supplied by the operator.
- Explicit limit: applicable project/plan constraint with an identifiable authority/source.
- Disposition: delivered result, acceptable alternative or authorized omission; distinct from test status.

## Actors and boundaries

- Operator assigns priority, owns Must omission/downgrade and authorizes changes to explicit limits.
- Existing orchestrator owns Should tradeoffs and decides whether operator input is needed.
- Implementor owns Could tradeoffs within confirmed discretion, not orchestrator powers.
- Independent admitted work remains independent of an operator-blocked tangent.

## Interfaces and ownership

- CIP -> protected requirements/decisions -> existing CI/autopilot owner -> existing record/handback.
- 7f4904 owns agreement/disposition; bda2c6 consumes it for runtime value/progress intervention.
- Project policy retains its owner; plan-local bounds are not implicit overrides.

## Invariants

- Must is not silently downgraded. Should omission is orchestrator-authorized (DEC-2).
- An omission does not prove functionality, satisfy a missing dependency or authorize a limit change.
- Existing final confirmation and scoped reconfirmation remain the planning approval flow.
