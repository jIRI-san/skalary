# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Build context: the root or one subtree of the verified Git merge, with paths relative to that
  selected directory, not a path into the developer checkout.
- Artifact: an immutable, content-addressed snapshot of those files.

## Actors and boundaries

- The consumer configures the context. The native owner verifies, pins, exports, and checks it.
  The existing project-owned builder consumes the resulting artifact.

## Interfaces and ownership

- `originalRequest.testDelivery` owns the live selection alongside configuration and command hashes.
  The builder still receives `artifactPath`, `artifactDigest`, `mergeCommit`, and `sourceSha`.

## Invariants

- The verified human merge and reviewed source remain authoritative. The export admits only regular
  tracked content within the selected tree. Unsupported contents or drift are a visible stop.
