# Repository-owned factory integrations

One installed `factory-loop` plugin serves separate consumer repositories. Each consumer owns its
configuration, runtime commands, acceptance and signal policy; the native plugin owns the
coordinator and CI baseline helpers. There is no plugin per query and installation never sets up
a consumer. Start with `/factory-loop setup` and the installed
[consumer setup checklist](../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#install-and-bootstrap).
Use the details below for runtime-specific configuration and the installed
[acceptance guide](../../plugins/factory-loop/skills/factory-loop/assets/acceptance-authoring.md) for pilot checks.

## Select, preview, apply, rerun

Resolve `$factoryScripts` to the enabled native plugin's `skills\factory-loop\scripts`, not to a
consumer copy. Select an existing absolute consumer root and either `podman` or `kubernetes`.

```powershell
$consumer = 'C:\work\my-consumer'
$runtime = 'kubernetes' # or podman
$setup = Join-Path $factoryScripts 'Setup-FactoryLoop.ps1'
$preview = & $setup -Action preview -RepoRoot $consumer -Runtime $runtime | ConvertFrom-Json
$preview.files | Format-Table path, action
# After explicit approval of these files and this digest:
& $setup -Action apply -RepoRoot $consumer -Runtime $runtime -ExpectedDigest $preview.digest
```

Preview writes nothing. Podman selects four files: `.factory-loop\factory-loop.json`, the PR
adapter stub, the Podman command and its acceptance stub under `scripts\factory-loop`.
Kubernetes selects the corresponding command/acceptance plus `KubernetesBuild.ps1` (five files).
Apply creates only missing selected files. Rerun preview/apply to add missing files, never to
upgrade or replace owner edits. Changed files, selected runtime or consumer root invalidate the
preview digest. Review a new preview; never bypass it.

Selecting another runtime does **not** convert an existing configuration: existing files remain
preserved. The owner must reconcile the selected entry command, `testDelivery.runtime` and all
runtime-specific fields before admitting a new chain. Do not edit an active chain's configuration
or commands: their hashes are pinned. Unsupported or unfinished configuration is a visible stop,
not an inferred operational default. Keep credentials in the existing external store.

## Inputs and ownership

Both starters require `preMerge.providerId`, `repositoryId`, `requiredCheck`, an implemented
`pullRequestCommand`, a consumer `acceptanceCommand`, known `signals` and an observation window.
The PR stub does not provide GitHub/ADO integration. Commands must stay confined under
`scripts\factory-loop`; native helpers stay installed, never copied there or into `.github\skills`.

Set `testDelivery.buildContextPath` explicitly: `.` selects the repository root; a slash-separated
directory such as `build/app` becomes the context root without its siblings. Both starters and the
simulated loopback use `application`. The live selection is pinned at start; changing it blocks
replay or continuation. Existing settings and checkpoints are not migrated or given a default.
Only regular files from the verified merge are exported, with their tracked bytes, not checkout
conversions. Invalid paths, links, gitlinks and modes the host cannot preserve block before build.

| Runtime | Explicit consumer inputs | Supported test operations |
|---|---|---|
| Podman | Local runtime or connection/URI; optional machine; host/socket/graphRoot/rootless identity; workload/network and CPU/memory/PID limits; cached base image and snapshot `Containerfile` | Build immutable snapshot, reconcile/create/read one ordinary application container, acceptance, bounded current-instance logs |
| Kubernetes | Context/API server/existing namespace; Deployment/container; 1-16 replicas; image repository; implemented `buildCommand` | Reconcile/create Deployment, read rollout and actual pod images, acceptance, bounded logs from every selected pod/container |

Kubernetes cannot build images. Its builder must use the supplied immutable `artifactPath` with
the consumer's qualified builder/registry and return `artifactDigest`, `mergeCommit`,
`imageRepository` and the actual registry `sha256:` image ID. The starter throws until implemented;
a tag, copied label or preselected digest is not source-to-image proof. Kubernetes acceptance is
also consumer-provided. Neither setup nor a builder path authorizes registry publication.

No cluster/network provisioning, machine creation/start, image pull, Helm, StatefulSets,
database migration, previous-container log recovery, monitoring installation or production
delivery is supplied. Unknown image-ID forms and platform/manifest digest mismatches block.

## Run and recover

An authorized `Start-FactoryLoopChain.ps1 -TestDelivery` binds the confirmed plan, exact reviewed
branch/source and consumer configuration. Ordinary finite ticks run pre-merge work, then retain
the reservation at `awaiting-test-merge`. Human merge is mandatory. Explicit
`Invoke-FactoryLoopTick.ps1 -RepoRoot $consumer -ContinueTestDelivery` verifies authoritative
provider merge metadata and a local two-parent merge with the reviewed source as second parent.
Squash/rebase proof is unsupported. Subsequent ordinary ticks build, deploy/read, check behavior
and observe, ending at `test-accepted`, `test-failed` or a blocked/inconclusive result.

The build context, its digest, the verified merge and reviewed source use the existing builder
payload. The snapshot digest and OCI image identity are distinct; actual runtime image checks
must agree with the merge-derived build. A successful create or ready rollout is not acceptance.
The test route never merges, promotes, repairs, publishes evidence or closes an issue.

Preserve the checkpoint, original request, operation IDs and owned resources after uncertainty.
Resume ordinary ticks only within the original admission: uncertain create is reconciled to
exactly one matching container/Deployment without another create. Missing/conflicting ownership,
changed commands/configuration, unknown build/acceptance outcome or insufficient history stops.
Investigate the recorded reason; do not delete the checkpoint, change the target or replay a create
to manufacture success. Cleanup needs explicit authority and exact owned resource names, never prune.

## Useful acceptance and observation recipes

Acceptance receives the bound deployment/image (and Kubernetes instances). Return one JSON object
with `deploymentId`, `imageId`, `scenario`, `expected`, `actual`. The Kubernetes adapter checks
the supplied `instances` against live pod identities and includes them in its outer envelope.
Query that exact deployment and wait for the bounded expected functional result. An HTTP success,
accepted request or clean logs cannot stand in for completion.

| Recipe | Functional result | Separate observation |
|---|---|---|
| Disposable sample | Correlated request completes with the expected deterministic value | Known signals cover the selected instance/window; wrong value fails even with clean logs |
| Later QZ status pilot | Bound deployment reports the expected cluster membership/status | Known startup, membership and failure signals from every selected instance |
| Later QZ job pilot | Submit a correlated job to that deployment; verify completed state and expected result | Correlate known worker/error signals without persisting payloads or raw logs |

QZ recipes are guidance only. Existing QZ tests may launch a different environment and do not
validate this deployed artifact. No QZ files or services are changed by these instructions.

Map timestamped single-token application signals to `ok`, `failed`, `error` or `critical`.
Signals must bracket the full window for unchanged, continuously running instances. At most 256
normalized events are supported; Podman requires effective unrotated `k8s-file` logging.
The starter omits `--log-opt=max-size=-1`, rejected by Podman 6.2.0, while still requiring effective
inspected size `-1B`. A finite host fallback limit blocks; no host configuration change is supplied.
Kubernetes requires complete current logs for every selected replica. Empty logs, unmapped signals,
rotation/truncation, unavailable access, young/replaced/restarted pods or missing previous history
are inconclusive, never quiet success. Failed/error/critical events fail independently of acceptance.
Raw logs stay ephemeral/local; retain only bounded identity, window, counts and reason metadata.

## Proof and later qualification

Offline fixtures exercise installed setup/start/tick with real local Git merges and simulated
PR/runtime commands. Separate Podman/Kubernetes consumers demonstrate distinct commands and
passing/failing functional results without editing the installed coordinator or sharing state.
The focused isolation case uses real Git/start admission and seeds offline acceptance-stage state;
its public ticks test acceptance dispatch, not duplicate merge/build/deployment/observation proof.
Separate lifecycle cases exercise those upstream and downstream transitions.
They prove boundary behavior, not a working host, cluster, registry or application.

The disposable sample was demonstrated on 2026-12-11 with Podman client 6.2.0/server 6.2.1:
success reached `test-accepted` after a completed-job result and covered one-second observation;
wrong-result reached `test-failed`; missing-coverage reached `blocked` despite passing acceptance.
The single DEC-9 attempt took 211.62 seconds setup through cleanup. All three owned containers,
twelve new image layers and the temporary root were removed; existing image inventory and the
running machine were preserved. Exact source/merge/artifact/image/window identities and phase
timings are in the execution handback. PR-provider events were simulated; Git merges, builds,
containers and application requests were real. This qualifies only the selected disposable fixture,
not a version range, remote PR provider, QZ, live Kubernetes or production.

Earlier attempts did not establish functional/window proof. The first lost native stderr, leaving
its cause unproven; the corrective attempt timed out at functional acceptance. All three scenarios
in the successful visit finished below 60 seconds, so the host-overhead hypothesis remains unproven
and the 120-second allowance is not evidence that a longer deadline caused success.

The opt-in entrypoint is `tests\factory-loop\Invoke-RealPodmanDemo.ps1 -Scenario all -ApprovedScope
04acc4-20261211`. It rechecks the recorded fixed target, versions, cached image and absent names/root,
then runs three sequential scenarios through installed public setup/start/tick. DEC-9 allows each
exact selected scenario to request 120 seconds from the existing supervisor; ordinary offline tests
retain 60 seconds. One failed case stops, never retries. The outer helper preserves phase timings
and source/merge/artifact/image/window identities and cleans only owned resources. Target five minutes
setup through cleanup, stop before ten with cleanup reserve. The helper is not part of offline runs;
its existence and timeout allowance do not authorize a live visit.

Before any real pilot, separately authorize the exact runtime/version/target, disposable resources,
builder/base image, limits and cleanup. Prove the source/artifact/actual-image mapping, completed
behavior, bounded observation and failure cases. Live Kubernetes additionally needs a qualified
cluster/registry/builder and consumer acceptance. QZ needs deployed-target-aware checks. No live
Podman, Kubernetes, QZ, remote PR provider or production qualification follows from this guide.
