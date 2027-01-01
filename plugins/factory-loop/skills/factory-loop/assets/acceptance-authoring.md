# Factory-loop acceptance authoring

Use this guidance when `/cip` turns a factory-loop feature request into a confirmed plan. Keep the
acceptance contract optional and project-owned; it does not replace ordinary plan confirmation or
`/ci` admission.

For an acceptance scenario, name:

- the observable user-facing behavior and its expected result;
- the real command or test that checks it from the built artifact;
- the immutable artifact identity the result applies to;
- any required environment inputs, with secrets read only from the project's existing credential
  store;
- the safe failure result when the behavior, artifact identity, or access cannot be verified.

Prefer small deterministic tests over status flags. In the local demo, write an
`Invoke-Acceptance.ps1` that accepts `-ArtifactRoot` and `-Environment`, executes the built
application, and returns one schema-versioned JSON result with `status`, `scenario`, `expected`, and
`actual`. Run it against the immutable artifact snapshot, not the mutable working tree. Keep
telemetry acceptance separate from functional acceptance and require explicit operator approval
before production promotion.

Never put credentials, customer logs, or raw production data in an acceptance asset. Missing
permissions, query coverage, or artifact identity is blocked/inconclusive, not a passing result.

## Live pilot scenarios

- **Behavior.** Put the scenario, expected result, timeout and failure modes in a named trusted
  consumer profile, not in the generic runner. Use deterministic input; pin any public input data
  and document required egress. For a data job, verify the stored output as applicable: media type,
  exact bytes/digest or bounded metrics. Use a stable scoped idempotency key and read back the
  authoritative job identity. After a lost response or transient not-found, reconcile the original
  submission before taking further action; neither proves there was no effect. Keyed admission does
  not guarantee exactly-once downstream effects.
- **Observation.** Preflight effective log levels, actual formats, coverage anchors and read caps.
  Check the entire bounded window on the same unrestarted pod/container instances. Exercise
  rejection of mixed-instance, unknown or truncated history, replacements and restarts. A
  consumer-defined startup allowance before the window cannot weaken checks inside it or replace
  a valid coverage anchor. Correct output with incomplete coverage is blocked, not accepted or
  a confirmed regression.
- **Evidence.** Keep a credential-free consumer receipt binding the human merge/tree, artifact
  digest, deployment, actual instances, work ID, expected/actual result and observation window.
  A fresh worker should verify it offline against retained trusted evidence and reject mismatched
  or tampered records. Retain bounded proofs rather than raw inputs or logs. This is consumer
  guidance, not a new factory receipt format or a substitute for the selected runtime's contract.

## Podman and Kubernetes test-delivery recipes

These starters use `-PayloadJson`, not the loopback demo's `-ArtifactRoot` interface. Target its
bound deployment and image; return `deploymentId`, `imageId`, `scenario`, `expected`, `actual`.
The Kubernetes adapter separately checks and returns bound `instances`. Implement the actual query/assertion; the shipped
acceptance stubs deliberately throw. Never substitute a check against the mutable checkout or
another environment started by a unit/integration test.

For a status scenario, query the selected deployment's expected cluster membership or status.
For a completed-job scenario, submit a correlated job to that deployment and verify its completed
state and expected result within a bounded wait. An accepted request or HTTP status is insufficient.
These recipes are guidance, not proof of deployed behavior or permission to run a pilot.

Keep runtime observation independent: map known timestamped single-token signals to
`ok`/`failed`/`error`/`critical` and require full selected-instance/window coverage. A wrong result
fails with clean logs; missing history blocks with a correct result. Persist neither job payloads
nor raw logs. See the [operator guide](operator-guide.md) for runtime limits and recovery.
