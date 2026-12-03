# Domain Model

## Terms and meanings

- **Demonstration:** what the caller can do next, where it is allowed to run, and the observation that proves it.
- **Checkpoint:** an observation of work in flight, not an accepted implementation step or a replacement for final review.
- **Review layer:** a human-reviewable delta against a named base. A phase, worker, layer and PR need not be one-to-one.

## Actors and boundaries

- Operator owns intent, permission, scope changes and merge. The coordinator owns assignments, current acceptance, redirects and serial integration. The independent assessor advises; the runner controls whether another batch is dispatched.

## Interfaces and ownership

- Consumer owns its records and project publication adapter. Skalary reads only admitted evidence for the named consumer. The host publisher owns authorized remote writes; the worker, monitor and analyzer do not inherit that authority.

## Invariants

- Separate the approved plan, current assignment and accepted result. A report, test count, Git diff, ticket description or journal entry alone cannot promote one to another.
- A human pause is not a terminal failure. A resumed run is not another run; another layer is not another plan or feedback assessment.
