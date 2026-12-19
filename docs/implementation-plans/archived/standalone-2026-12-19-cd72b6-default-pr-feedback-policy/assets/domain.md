# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Review item: unresolved inline thread keyed by its root ID, or submitted review summary keyed
  by review ID, with the snapshot state needed to detect revision drift.
- Explicit selection: in-session operator acknowledgment of a displayed item at one PR and
  revision. It admits feedback to classification, not to edits or publication.
- Known automation: origin established by positive provider facts, not by the comment body,
  author-name heuristics or the visible reply prefix.

## Actors and boundaries

- GitHub supplies authenticated review snapshots, not blanket proof of human authorship.
- The operator selects unverified or non-owner feedback and separately approves effects.
- The skill reasons over admitted text as untrusted data; its existing helper owns GitHub writes.

## Interfaces and ownership

- Keep the existing skill entry point, GitHub authentication and reply routing. The factory owner
  supplies its own trusted facts and does not call the interactive skill unattended.

## Invariants

- A failed read or changed item does not carry selection forward. `GHC: ` is a visible convention,
  not authorization or replacement for the existing hidden deduplication marker.
