# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Scaffold parameter set: Title/Slug/EpicId create an epic index.
- Attach parameter set: Epic/ChildPlan/DependsOn update membership and ordering.

## Actors and boundaries

- Epic.Tests owns synthetic successful setup; New-Epic owns production parameter admission.

## Interfaces and ownership

- A synthetic fixture calls Scaffold, then Attach, then the existing rollup/state reader.

## Invariants

- Deliberate invalid calls remain rejection tests; successful setup does not mix disjoint parameter sets.
