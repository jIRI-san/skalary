# Approved design

Confirmed by the operator on 2026-12-11, with the scoped Podman replacement reconfirmed the same
day. Interview selections and their supersession are in `intent.md` and `decisions.md`.

## Outcome and proposed behavior

Provide a practical first set of repository-owned Podman and Kubernetes integrations for test
deployment, functional acceptance and bounded observations. QZ supplies the concrete use cases;
the first required demonstration is a disposable application on real Podman, not a live QZ pilot.
Kubernetes is implemented and offline-tested, with live qualification explicitly deferred.

The present code has two materially different routes: the live pre-merge owner supports PR
reconcile/open/checks and then stops, while the broad deployment/telemetry flow uses loopback.
Adding scripts alone would not satisfy this plan. Add one explicit test-delivery opt-in to the
existing owner, reusing its lifecycle, checkpoint/lock and mutation reconciliation. The original
request binds that choice; existing/default chains are not upgraded retroactively.

## Planning estimates

**Rough implementation effort:** 4-7 working days. Assumes reuse of the current lifecycle/helpers,
ordinary Podman/Kubernetes CLI commands, no infrastructure provisioning and one available Podman
host for the separately admitted demonstration. Includes focused failure cases and docs; QZ and
live Kubernetes pilots are excluded. This is a planning estimate, not measured duration.

**Complexity:** 7/10. Small adapter surfaces hide difficult source/image identity, uncertain mutation
recovery and incomplete log coverage; the current live path has no post-merge execution. Missing
runtime evidence can block qualification despite working command plumbing.

## Components and boundaries

- **Existing factory owner:** admits the confirmed criteria and explicit test scope, verifies
  authoritative merge/source evidence, owns finite transitions, artifact identity and recovery.
  Default pre-merge and loopback behavior remain unchanged (REQ-2, DEC-5).
- **Existing setup owner:** extend preview/apply to select Podman or Kubernetes starter files.
  Files become consumer-owned; reruns preserve edits. No installation hooks or overwrites
  (REQ-1, DEC-8).
- **Consumer adapter:** keep one configured entry command. A small runtime-specific implementation
  handles Podman containers or Kubernetes Deployments; no generic plugin registry or provider
  catalogue. It translates native command results into the existing envelope (REQ-3, REQ-4).
- **Consumer acceptance/signal policy:** application behavior stays in the consumer, not in shared
  QZ-specific coordinator code. Runtime adapters collect observations; the consumer maps its known
  application signals to existing failure events (REQ-5, REQ-6).

Initial resource scope is ordinary application containers and existing-namespace Kubernetes
Deployments. Connection secrets remain in existing external credential stores. No cluster setup,
Helm, StatefulSet rollout, database migration, monitoring-stack installation or production support.

The Podman adapter invokes actual `podman` commands. Bind an explicit connection or local runtime,
its machine when applicable, rootless/rootful execution identity and application resources.
Do not translate Docker daemon/context assumptions mechanically, fall back to an ambient connection
or Docker, or install/start a machine implicitly. Actual target and version are selected at step 1.2;
offline fixtures are not host qualification (REQ-3, REQ-7; DEC-3, DEC-4, DEC-6).

## Caller-visible interface changes

### Setup: operator -> existing setup owner

Rough input: explicit repository root + selected runtime + existing preview/apply action and digest.
Output: selected missing configuration/command/acceptance files, or preserve entries for existing
files. Success creates only approved missing files. Failure on stale preview or incomplete/conflicting
configuration changes nothing operational. Owner hides template choice and confinement; consumer
owns subsequent edits (REQ-1; DEC-3, DEC-8).

### Delivery: host -> existing factory owner -> consumer command

Rough call/data sketch (names are illustrative, not a parallel schema):

```text
start(explicit consumer, confirmed plan, reviewed source, test-delivery opt-in,
      runtime target, command/config identity)
  -> existing pre-merge lifecycle
  -> ready for HUMAN merge
  -> explicit continuation after authoritative merged PR/source verification
  -> build/resolve immutable image from merge-derived artifact
  -> command(domain, action, stable operationId, bound payload)
  -> { schemaVersion, domain, action, operationId, status, providerId, data }
  -> acceptance -> bounded observations -> test-accepted / failed / blocked
```

The opt-in preserves one active chain per consumer, including while awaiting merge/continuation;
do not free the reservation at pre-merge readiness if admitted test work remains. Reuse the original
checkpoint instead of introducing a deployment journal. Neither a changed config nor a later flag
may widen an existing original request.

Payload binds the consumer, target environment, merge/source, artifact digest, immutable image and
operation. The runtime adapter owns native command details, runtime-target verification, resource identity,
rollout status and same-operation reconciliation. The generic loop owns sequencing and gates.
Live entrypoints execute the confined consumer command, never injected test runners.

**Success:** a human-merged exact source produces an identified image; the selected runtime reports
that actual image, acceptance reports the expected behavior and observation covers its declared
window/instances. Result is test-accepted, not production delivery.

**Failure:** missing merge proof, wrong image/runtime target, stale commands/config or ambiguous create
results stop before further mutation. A missing resource after uncertain dispatch does not
authorize another create. No automatic repair, issue creation, production approval request or
publication follows failure/success. Preserve the existing once-only pre-merge feedback owner
without sending a second test-delivery handoff (REQ-2, REQ-3, REQ-6; DEC-5, DEC-6).

### Acceptance and observation: factory -> consumer-owned behavior

Acceptance input identifies the deployed endpoint/workload and immutable artifact/image. The output
states scenario, expected and actual functional result. QZ examples are cluster membership and a
correlated job reaching completion; existing QZ test fixtures are references, not automatically
suitable checks of an external deployment.

Observation input includes the deployment, selected instances, requested window and cursor.
Output includes actual coverage bounds, bound instance/image identity and normalized events.
Preserve the current failure meanings: failed/error events or critical severity fail observation.
Do not infer success from no matching text or an empty log stream. Missing signal interpretation,
lost history, truncated output, unavailable previous-container logs or unprovable window coverage
produce an actionable inconclusive result, not fabricated `covered: true`.

Raw logs are temporary local diagnostic input. Return only bounded allowlisted metadata/counts and
reason codes; do not echo provider payloads or raw log lines into persistent evidence/feedback.
The owner hides collection/parsing details; the consumer supplies application-specific assertions
and known signal meanings (REQ-5, REQ-6; DEC-7).

**Success:** expected application result plus observed selected-instance/window coverage.
**Failure:** a deliberately wrong functional result fails independently of clean runtime logs;
missing logs block observation independently of a passing functional check.

## Program flow

This diagram restates the approved caller flow above; it adds no operation or approval.

```mermaid
flowchart TD
    A[Explicit test-delivery admission] --> B[Existing pre-merge lifecycle]
    B --> C[Human merge and explicit continuation]
    C --> D{Authoritative merge and source verified?}
    D -->|No| X[Blocked]
    D -->|Yes| E[Bind immutable artifact and image]
    E --> F[Consumer Podman or Kubernetes test deployment]
    F --> G{Actual deployment identity verified?}
    G -->|No| X
    G -->|Yes| H[Consumer functional acceptance]
    H --> I{Expected result?}
    I -->|No| Y[Failed or blocked]
    I -->|Yes| J[Bounded instance-correlated observation]
    J --> K{Coverage and accepted signals?}
    K -->|Unknown| X
    K -->|Failure| Y
    K -->|Yes| L[Test-accepted and stop]
```

Default pre-merge and loopback routes remain unchanged. No production edge exists in this opt-in path.

## Identity and existing contracts

The existing application snapshot digest is not an OCI image digest. Retain both and verify
their source mapping. Build from the immutable merge-derived snapshot or consume an output whose
source binding can be verified; running image inspection must agree. Tags and self-reported labels
are not sufficient proof. Any unsupported source/image mapping is a visible stop, not a guessed
mapping (REQ-3, REQ-4; RISK-2).

Update `ARCH-Factory-Loop` and the factory design/operator notes in the implementation change to
describe the explicit test-only extension and shipped consumer-owned starter commands. This is a
declared extension of the current pre-merge-only live boundary, not a claim that the old contract
already allows it. Default/live-pre-merge restrictions, human merge and production gates persist.
Native installation confinement remains unchanged.

## First demonstration and proof levels

The first vertical slice is setup -> public factory lifecycle -> real Podman deploy -> acceptance
and observation -> test-accepted, with separate wrong-result and missing-coverage cases. Its
prerequisite is the new explicit test route and Podman implementation; the human step selects the
actual disposable environment before any container effects.

The sample application has a deterministic request/completion result and known diagnostic events.
Use actual Podman commands and actual local Git commits. PR/check/merge provider metadata used by
the disposable fixture is simulated and labeled; it proves gate logic, not a real remote merge.
The operator performs the demo's explicit merge/continuation gate. No live QZ source or services,
private logs or existing application resources are used.

| Evidence | Claim permitted |
|---|---|
| Offline command fixtures | Envelope, failure mapping, gate and restart logic at the tested source |
| Actual disposable Podman run | The named image/application/runtime target worked for the demonstrated cases |
| Kubernetes fixtures | Command mapping and lifecycle logic only; no live cluster qualification |
| QZ inspection | Design input only; no QZ runtime or deployment acceptance |

Cleanup names only demo-created resources, preserving unrelated containers/networks/volumes and
local files. No broad prune, automatic tool installation, implicit machine creation/start or retry
against another connection/runtime.

The earlier Docker-oriented step 1.1 attempt remains unaccepted in its isolated worktree.
Preserve its files and historical journal; do not treat its evidence as Podman proof or resume its
old criteria-bound run under the amended agreement. Reconcile any reused code against the Podman
requirements and obtain fresh current-source evidence before acceptance.

## Tradeoffs and open execution inputs

### Confirmed live-demo timing exception (DEC-9)

The corrective attempt reached actual container creation/read but exhausted the 60-second
end-to-end supervisor budget before functional proof. Host/setup/process overhead is a plausible
cause, not an established diagnosis. Keep phase timings in the existing sanitized execution
handback; do not build a timing service, persistent benchmark system or automatic deadline tuner.

**Caller and owner:** the explicitly admitted demo helper calls the existing unit-test supervisor
with one selected live scenario and an explicit timeout of 120 seconds. Ordinary callers retain
the 60-second default and ceiling. Reuse the current timeout parameter and process supervisor;
guard the exceptional selected scope before child launch. No separate runner or general bypass.

**Rough shape:** approved demo helper -> `Run-UnitTests.ps1` with the exact real-demo file,
one scenario and explicit 120-second limit -> the same supervised Pester child -> current result
or timeout/failure -> ownership-checked cleanup outside that child. Scenarios run sequentially.

**Success:** the same real setup/merge/build/deploy/acceptance/observation assertions finish within
the admitted deadline, retaining exact identities and all three outcomes required by REQ-7.
More elapsed time alone is not evidence. **Failure:** a longer ordinary/mixed-scope request or a
limit above 120 is refused before execution; child timeout still terminates its process tree and
returns failed/incomplete evidence. Cleanup failure remains visible and blocks completion.

**Acceptance and scope:** focused tests prove ordinary limits/refusals and the narrow allowance
without live Podman effects; the separately admitted actual demo proves REQ-7. Update the existing
focused-command guidance and directly affected runner contract tests alongside implementation.
Keep the five-minute overall target and stop before ten minutes, with cleanup time reserved.
No other factory, consumer or human-gate interface changes in this amendment.

- Test-only completion is smaller than production delivery and matches the selected first slice.
- Shipped starter commands trade initial convenience for consumer ownership; no automatic migration.
- Runtime logs are a limited evidence source. A provider without sufficient coverage cannot qualify
  merely because it returns logs. Stop and seek scoped reconfirmation if adequate proof would
  require a collector, application change or stronger observability platform outside this scope.
- Exact CLI compatibility must be established from the selected demo host and adapter fixtures
  before claiming support; no unverified version range. Public official docs may resolve a named
  command uncertainty after local inspection, without exposing private data.
- Select the real demonstration Podman host/connection or local runtime, image source, temporary root
  and resource limits at execution. QZ and live Kubernetes qualification remain later work, not
  unfinished criteria here.

The call sketch and program-flow diagram are sufficient; no additional call-stack detail is needed.
