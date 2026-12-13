# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Observation: known environment metadata or explicit unavailable value with bounded reason.
- Drift: changed environment observation; advisory, not failure.
- Awareness: explicit run-level acknowledgment, not compatibility or effect authorization.

## Actors and boundaries

- Operator acknowledges; coordinator persists; workers do not repeat the question.

## Interfaces and ownership

- Existing journal helper owns header integrity and observations; native source helper owns
  valid source/resource selection.

## Invariants

- Original journal header stays read authority; current environment does not rewrite it.
- Criteria, writer, run and product-source acceptance cannot be waived by awareness.
