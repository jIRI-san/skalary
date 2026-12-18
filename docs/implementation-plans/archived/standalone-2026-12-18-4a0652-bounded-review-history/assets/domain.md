# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Retained history: all existing per-run JSON files in the repository-scoped local store.
- View subset: records selected by filesystem update recency within the existing 8 MiB raw-file budget.
- Omitted record: retained file not read into this projection; its validity and disposition are not inferred.

## Actors and boundaries

- ReviewHistory owns storage validation and selection. Read-PlanningCanvas transports the projection. The renderer owns the read-only notice and cards.

## Interfaces and ownership

- Existing Runs/Error/Directory remain; minimal additive counts may expose selected versus omitted records. Existing callers continue reading the original fields.

## Invariants

- A view does not delete/rewrite files, confer approval or restore live review evidence; selected invalid records produce explicit errors.
