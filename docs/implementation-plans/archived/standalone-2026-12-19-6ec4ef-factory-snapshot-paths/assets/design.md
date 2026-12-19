# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Export a root or subtree build context directly from the verified merge's Git objects. Keep
  one exporter, including loopback; do not create a linked worktree for artifact snapshots.

## Components and boundaries

- The factory owner pins the path with the original test-delivery request and resolves it in the
  merge tree at the existing post-human-merge build stage.
- Materialize into confined clean staging. Reuse the artifact store, digest and integrity checks.
  Reject symlinks and gitlinks from Git tree metadata even if the OS represents them as ordinary
  paths. A plain Git archive is not sufficient evidence: export attributes can omit or alter files.
- Update create-missing Podman/Kubernetes starter JSON and repository fixtures that author their
  own config. No migration and no modifications to any installed plugin or existing consumer config.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Consumer -> factory admission (REQ-1, REQ-2, DEC-1):** require a `testDelivery.buildContextPath`
  string for `-TestDelivery`. `.` means repository root; `build/app` means that directory within
  the merge. Plain pre-merge does not gain a setting. Loopback passes `application` internally.
- **Factory -> builder (REQ-1, REQ-3, DEC-2):** payload unchanged: `artifactPath`, `artifactDigest`,
  `mergeCommit`, and `sourceSha`. The context holds the merged Dockerfile and sources (root) or
  contains only the selected subtree's files.
- **Failure (REQ-2):** missing or invalid config refuses admission; drift refuses same-key start
  and blocks resumed delivery before dispatch. An invalid tree, unsafe export, or artifact mismatch
  blocks without calling the builder.

## Program flow

```mermaid
flowchart TD
    A["Start: validate and pin buildContextPath"] --> B["Existing human merge verification"]
    B --> C["Select and export the verified Git tree"]
    C --> D["Verify and store the immutable snapshot"]
    D --> E["Existing artifactPath and digest to offline builder"]
    C -->|"Invalid or unsafe tree"| F["Block before build"]
```

## Tradeoffs and open choices

- Selected: one Git tree export, explicit live config, no migration. Raw tracked bytes are the
  input, not checkout-converted or smudged bytes. Exact Git plumbing remains an implementation choice.
- Rejected: a tracked-only temporary checkout. Smaller diff, but retains checkout conversions,
  metadata exclusions and the worktree lifecycle. Direction was revised when the operator clarified
  there are no onboarded repositories and no need for backward compatibility.

## Planning estimates

**Rough implementation effort:** 3-5 hours. Assumes existing Git tooling, artifact store and
offline Git fixtures can be reused with no packages or migration. Not a measured duration.

**Complexity:** 5/10. One owner, but exact tree materialization and path/mode checks cross Git
and filesystem semantics on Windows and Unix.

## Optional call stacks

The flow above is sufficient; no new caller or operation-stage hierarchy.
