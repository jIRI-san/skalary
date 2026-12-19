# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Provider observation:** IDs and revisions for a provider, repository, actor and object, plus trusted relationship and publication provenance. Issue/review bodies are separately carried untrusted data.
- **Readiness tuple:** accepted PR head, current target base, and the tested combined Git tree, with the pinned validation inputs and result identity.
- **Conflict authorization:** one eligible owner event, exact active alert and repository/PR/head/base. A changed tuple or consumed event invalidates the attempt authority.
- **Delivery handoff:** verified owner merge, actual merge commit/tree and readiness binding. A worker verdict identifies what ran and what was observed in a bounded window.

## Actors and boundaries

- **Operator:** configures the owner, grants live effects separately, decides scope changes, and performs the final merge.
- **Skalary factory owner:** decides policy and records stable keys in the existing consumer-owned state boundary; never calls a provider or runs candidate code on this route.
- **Qz caller:** observes provider/Git/worker facts; a trusted project-side publisher carries out permitted effects and reports exact identities. Candidate code and agentic conflict workers have no publisher credentials.

## Interfaces and ownership

- The Qz/fixture caller exchanges normalized observations and operation-bound decisions with Skalary, then reconciles effects back to the same operation. A separate test worker takes the immutable merge handoff and returns a normalized verdict. See the design sketch.

## Invariants

- Text, display labels, prefix and hidden markers do not establish provenance. Same account ID is necessary for owner actions but does not establish a browser-human origin.
- An allow result is not a write capability. The effect owner checks separately authorized scope and current identity before dispatch.
- No inferred approval from stale evidence, missing provenance, unresolved effects, or incomplete observation.
