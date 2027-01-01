---
description: Implementation guidance for the local-first, restartable factory-loop plugin and its project-owned adapter boundary
globs:
  - plugins/factory-loop/**
  - tests/factory-loop/**
---

# Factory Loop

The skill loads the operator-guide section for the selected action. Loopback demos do not load live
provider contracts or establish live permissions.

## Purpose and boundaries

Factory-loop runs one bounded issue-to-delivery chain for an explicitly selected repository. The
plugin is the only orchestration component: local scripts and checkpoint files own the state; the
operator supplies personal scheduling and project-owned live provider commands. Do not add hosted
Skalary workflows, services, databases, agent swarms, or cross-plugin path frameworks.

Loopback adapters and demo providers are simulated and cannot represent live deployments. Live ADO and GitHub PR/deployment integrations are not bundled. The native skill owns shared
GitHub issue and Azure Boards discovery/authoring and lifecycle comments; see below. Explicit setup can create consumer-owned Podman
and Kubernetes test starters; their offline fixtures do not qualify a live host. A project-owned adapter is an explicit command
configured by the consumer and must honor the shared JSON contract in the operator guide.
The adapter keeps operational evidence separate from the PR description: the reviewer needs the
intent, the broad technical approach, and any relevant limitation, not the checkpoint contents.

## Runtime flow

Implementation/repair tradeoffs retain the [planning agreement](plan-workflow.design.md) owners:
Must -> operator, Should -> existing implementation orchestrator, Could -> implementor within
confirmed branches. A deterministic tick never becomes a decision owner. Reasoned/notified optional
omission avoids conflicting work, not a limit, human merge/production gate or required dependency.
Unavailable operator input leaves only affected work/dependents blocked; confirmed alternatives
and routine in-bounds work need no repeat prompt. Existing owner capture/handback records suffice.
This guidance changes neither repair success/evidence nor checkpoint/completion readers; structural
contracts do not establish live factory compliance.

Setup writes only missing project-owned configuration, adapter and acceptance files. The criteria
and secret-guard closure stays in native `skills/ci/scripts` (or the retained manager payload's
plugin-owned `dependencies/ci/scripts`), never copied into the consumer. Runtime, repair admission
and evidence publication import that same closure. Repair declares autopilot as a native companion
and the launcher binds both plugins to the coordinator's exact publisher revision.

Selected setup is create-missing/preserve-existing, not a runtime migration or automatic update.
The bundled [setup checklist](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#install-and-bootstrap)
owns the order of operations and links to the existing contracts. The repository
[integration notes](../../factory-loop/repository-integrations.md) cover runtime configuration. Native fixture
proof copies manifest `files[].src` and executes public setup/start/tick for independent Podman and
Kubernetes Git consumers with distinct acceptance results. After real start admission, that focused
case seeds an offline acceptance-stage checkpoint; separate lifecycle cases cover merge/build/deploy
and observation. It checks consumer state isolation and unchanged installed payload, without copying
baseline helpers into either consumer. These remain
offline command fixtures. Real Podman qualification requires the separately authorized demo,
not setup or offline lifecycle proof.

`Start-FactoryLoopChain.ps1` validates one confirmed plan through `Test-PlanCriteriaBaseline`, binds
the full source SHA and stable chain ID, and initializes a confined consumer checkpoint. A finite
`Invoke-FactoryLoopTick.ps1` call advances one checkpoint stage with zero AI calls; a personal
scheduler invokes it at the configured interval. A lock enforces one active chain per project.

Every mutation persists a stable operation ID before dispatch and reconciles that same ID after a
restart. Unknown or malformed outcomes stop as blocked/inconclusive rather than retrying blindly.
Start and tick share the consumer lock. Same-key start compares `originalRequest`: consumer root,
mode/provider/repository/required check, command path/hash, work item, plan, original branch/head and
criteria commit/marker. Later progress does not replace those fields; old checkpoints cannot invent them.
Fresh admission verifies the actual local branch/head before any checkpoint write. Identical originals
retain later progress; live tick rejects a copied checkpoint's changed consumer root before dispatch.

Default live mode requires explicit `preMerge` configuration and a confined project-owned PowerShell command.
Only PR reconcile/open/checks are reachable; the full simulated loopback path remains the default.
Reconciliation requires authoritative coverage and exactly one original operation/branch/head identity,
or an authoritative absence before the first dispatch. Durable intent precedes that first open.
Lost responses recover by read-only adoption; a dispatched operation with no recoverable PR stops,
even if no PR was created. No blind retry or reset. Required checks bind PR provider ID, PR ID,
current open head and configured check name. Green requires both the passed check and an `ok` envelope;
waiting-envelope green is a contradiction, not success. Green completes as `ready-for-human-merge`; failures
terminate without repair, merge, deployment, closing links or work-item closure.

### Shared skill-owned issues

`FactoryLoop.AzureBoards.ps1` uses the bundled `AzureBoards.psm1` transport for project-scoped
WIQL and paginated comment reads. The operator can select a separate `-BoardsProject` (organization/project)
for discovery and publication without a Git association. A nondefault target participates in the
operation key and personal scope digest; default targets retain their original keys.
`Publish-FactoryLoopAzureBoardsIssue` previews by default.
Creation tags and Markdown comment markers bind operation identity; `.factory-loop/boards-issues.json`
retains hashed scope, request, actor and receipt identities. Pending creations and known automation
feed the same personal-intake checks as GitHub. Never copy live provider details into repository artifacts.

The operator selected shared skill ownership rather than per-consumer issue orchestration.
`/factory-loop issues` discovers and selects work, authors populated issues from a known goal,
and reports evidence-backed pickup, PR readiness, blockage, human merge, test acceptance or
confirmed regression. Native instructions use paginated GitHub reads and existing personal intake
before ordinary CIP/CI admission. Unknown authorship is not inferred from a matching account.
Build, PR delivery, deployment and telemetry adapters remain project-owned.

`Publish-FactoryLoopGitHubIssue.ps1` calls the exported native publisher; no consumer copy or
adapter is required. Default is an effect-free proposal. `-Publish` is used only with delegated
repository/run publication authority, not a new per-comment digest gate. A comment gets one
`GHC: ` prefix and appends to the issue without editing its body. The skill verifies stage
evidence; the publisher cannot turn proposed text into readiness or deployment proof.

Reuse `loop.lock`, path confinement and the existing atomic personal state writer.
`.factory-loop/github-issues.json` binds root/provider/repository/owner, records the exact request
hash and authenticated publisher before POST, and retains the returned object ID/URL.
Operation markers bind stable run/issue/stage/evidence keys. Reconciliation checks all pages,
including closed issues, against exact content and account. Lost responses adopt one original
object; absent, edited or conflicting results stop without another POST. Local trusted records
are operational deduplication and provenance, not a tamper-proof provider audit. They must survive
restart; do not reset known attempted operations or mint new keys to retry them.

Personal intake also checks shared issue publication state: unresolved creations block; recorded
automation issues require independent owner approval even if caller facts claim owner creation.
For `github.com` intake with a numeric repository ID, use the trusted scope's verified,
case-exact `repositoryFullName` to derive the existing `github` publication key. This lookup
does not rewrite the ledger or change the issue, approval, incident, or admission scope.
Publication and comments never grant implementation, merge, deployment, repair or closure.
Legacy deterministic ticks/checkpoints are unchanged; there is no new polling service.
Installed-payload CLI fixtures cover publication, restart, comments, scope and intake separation,
not live GitHub/consumer qualification.

### Opt-in personal intake

`Invoke-FactoryLoopPersonalIntake` accepts normalized current issue and optional approval facts
from a trusted consumer. It admits a non-automation owner creation or an unedited exact owner
approval event linked to the current issue. Classify publication from durable caller records;
the same account and command text do not establish origin. An unresolved issue or approval
blocks even when the actor matches. See the [input contract](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-offline-personal-issue-intake).

Use the existing consumer path guard and `loop.lock`. Persist one hashed operation per scoped
issue and consume the stable approval event identity in the same atomic write to
`.factory-loop/personal-intake.json`. The root/provider/repository/owner binding prevents a copied
file from authorizing another consumer. Replay is never a fresh admission; only the original
operation ID is returned on an eligible repeat. Do not persist bodies or modify the legacy
checkpoint, setup, start, or tick. The policy has no provider, scheduler, or worker access.

### Opt-in personal review feedback

Qualify current, unedited non-automation feedback from the configured owner on an independently
pinned PR/head. Third-party input can be edited, but only its current revision is eligible and it
needs a separate, current, unedited non-automation owner acknowledgment of the same PR/head/thread
and exact item revision. The trusted caller verifies the submitted revision's provenance and
linkage; text cannot supply either. Return the body unchanged only on a fresh admission to scoped
review, never to an effect runner.

Reuse the personal decision write under `loop.lock`; `.factory-loop/personal-feedback.json`
records hashed item/revision and consumed acknowledgment IDs, not bodies. The same revision stays
blocked across PR head changes and replacement acknowledgments; a current edited third-party
revision can enter once with its own fresh acknowledgment. Format a proposal with one leading
literal `GHC: ` before any release approval, without importing GitHub transport or changing the
interactive gates.
See the [feedback input contract](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-offline-personal-review-feedback).

### Opt-in personal combined-tree readiness

Bind the local consumer, approved PR/branch/criteria, and independently accepted source head to
trusted current open-PR observations. The caller determines the actual base, combined Git tree,
validation inputs and check identity outside the policy. Only matched proof of the exact
operation and current tuple can report `ready-for-human-merge`; it is advisory, not authority to
merge or deliver. See the [readiness contract](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-offline-combined-tree-readiness).

Persist one active reservation and one latest observed target identity under `loop.lock` in
`.factory-loop/personal-readiness.json`. A matched terminal A result with C now current is
historical and selects C, not intervening B. An unmatched result does not release an active
reservation or retire current readiness. A conflicting terminal result for the exact current
operation and saved target retires its completion even when some current validation facts are
missing. Partial facts never make a new target ready. The most recent matched result can support
readiness only while its operation is current and the caller supplies matching fresh evidence.
Observed target drift requires a fresh check, not cross-revision proof reuse. Persist
the verified refs and validation facts so partial in-scope observations can invalidate current
readiness when a known fact has changed.
Missing or unverified facts alone do not invalidate it. Keep the active operation for exact
reconciliation; returning to the earlier target cannot restore its readiness. No legacy checkpoint
or route changes.

### Opt-in personal conflict resolution

Bind the same consumer, pinned open PR/branch/criteria, and accepted head to a trusted current
head/base conflict observation. Keep one durable alert and at most one attempt per tuple in
`.factory-loop/personal-conflict.json` under `loop.lock`. Persist each reservation and the used
owner event before returning it. The caller verifies the exact emitted alert's provenance and
current ID/revision before normalizing a dedicated `Resolve and resume` command linked to that
alert and tuple. Account and text cannot substitute for this link.

On restart reconcile only the original operation/target and independently observed alert or
worker identity. An uncertain effect blocks new reservations even on a newer tuple; a matched
historical result does not authorize work on that tuple. Clear or changed accepted refs retire
the old alert without erasing its deduplication or event history. A manual edit or worker
candidate must still pass independent source acceptance and fresh combined-tree validation.
The policy does not run workers, write Git refs, or grant effect permissions.
See the [conflict input contract](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-offline-conflict-resolution).

### Opt-in personal test handoff

A separately verified owner merge must match the current durable passed readiness operation,
approved PR/branch/criteria, raw Git parents (approved base first, accepted head second), and
tested tree. Require the full merge commit object ID, not an alias that resolves to it. Inspect
the local commit and tree without replacement or fetch. Reserve one
immutable test-only deployment operation; snapshot materialization and effects belong to the
independently authorized consumer, never the policy.

Pin the verified deployment's actual immutable artifact, workload/runtime, target and required
UTC observation window independently of the worker report. Missing or mismatched identity or
incomplete coverage blocks both acceptance and regression. The terminal verdict and any incident
intent share `.factory-loop/personal-test-handoff.json` and `loop.lock`. Deduplicate by scoped
deployment operation and stable regression ID, not telemetry text or a poll. An unresolved
publication keeps personal intake blocked under the same lock until exact authoritative
reconciliation. The resulting issue is factory-origin even if it shares the owner's account.
Require separate owner approval; no legacy checkpoint, release, or closure changes.
See the [handoff contract](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-offline-test-handoff-and-regression-intake).

### Opt-in Podman test delivery

`Setup-FactoryLoop.ps1 -Runtime podman` previews only the missing selected config, PR adapter stub,
Podman entry command and acceptance stub. The digest includes the selected runtime/root and current
file hashes; apply uses create-new writes and preserves edits. Empty target/access/behavior inputs
remain unusable. Native workflow helpers stay in the plugin, never in the consumer.

Start's `-TestDelivery` pins the entire config plus entry/PR/acceptance command hashes, target and
explicit `buildContextPath` in `originalRequest`. It cannot upgrade a default chain or combine with
review layers. Missing paths and changes to a pinned selection stop; there is no migration.
Pre-merge readiness keeps the chain active at `awaiting-test-merge`. Tick's explicit
`-ContinueTestDelivery` verifies authoritative human merge metadata and a real two-parent Git merge
whose second parent is the reviewed source. Unsupported squash/rebase mappings block rather than
substitute ancestry assertions. The same lock/checkpoint then owns snapshot, build, container
reconcile/read, functional acceptance and bounded observations. Criteria/config are rechecked;
the criteria leaf loop reuses its already-resolved confinement context instead of rescanning inventory.

`FactoryLoop.TestDelivery.ps1` is an internal part of the existing runtime, not another owner.
The shipped consumer command uses real `podman --remote=false` or
`podman --remote=true --connection <name>`. Connection-list URI and optional machine
name/state/SSH identity are verified alongside `info` host, graph root, socket and rootless identity.
No machine start/create, image pull, default connection, Docker alias or fallback exists.
`build --iidfile --pull=never` consumes only the immutable snapshot's `Containerfile`; image and
container inspect normalize native unprefixed 64-hex IDs to `sha256:` image IDs, separately from
the application digest. Container names have no Docker-style leading slash. Run uses a selected
network and explicit CPU/memory/PID ceilings. Stable operation labels locate candidates, but actual
image, name, network and instance checks decide adoption. Uncertain create reconciles exactly one
container; missing/conflicting state stops. Uncertain build/acceptance stops without repeating effects.

Consumer acceptance returns bounded scenario/expected/actual fields and exact image/container
identity. Only the verdict is retained, not functional payloads. Observation requires one continuously
running, unrestarted instance and effective unlimited `k8s-file` logging (`inspect` size `-1B`).
Do not pass `--log-opt=max-size=-1`: Podman 6.2.0 rejects negative size input. Omit the option and
inspect the effective fallback limit; a finite limit still blocks, without changing host configuration.
The offline fixture rejects the invalid flag and retains finite-limit coverage.
At most 256 timestamped, mapped application signals must bracket the full window; empty, capped,
malformed, unordered, rotated or missing history blocks. Query captures no raw log files and persists
only window/instance/image/count metadata. Error/failed status or critical severity fails independently
of acceptance. This limited signal grammar is consumer-owned, not universal application health.
The once-only pre-merge feedback keeps its original readiness outcome throughout test delivery.
`test-accepted`, `test-failed` or `blocked` never enters production, repair, evidence publication or
issue closure.

Native field mapping is checked against Podman 5.7 reference/source, not a qualified version range:
[inspect](https://docs.podman.io/en/v5.7.0/markdown/podman-container-inspect.1.html),
[machine](https://docs.podman.io/en/v5.7.0/markdown/podman-machine-inspect.1.html),
[info](https://docs.podman.io/en/v5.7.0/markdown/podman-info.1.html) and
[log-size serialization](https://github.com/containers/podman/blob/v5.7.0/libpod/container_inspect.go).
The opt-in `tests/factory-loop/Invoke-RealPodmanDemo.ps1` copies the current native manifest payload
and runs public setup/start/tick with real Podman/local Git; PR-provider events remain simulated.
Each separately selected scenario explicitly requests DEC-9's 120-second allowance from the existing
supervisor. Ordinary offline checks remain capped at 60 seconds. A failed case stops the visit.
The outer helper retains phase timings and failed-attempt identities, then removes only owned
containers, new labeled images and its new temporary root. The 2026-12-11 DEC-9 visit passed all
three scenarios on client 6.2.0/server 6.2.1 in 211.62 seconds including cleanup. Success covered a
one-second window; wrong results failed and empty logs blocked. Every scenario finished below
60 seconds, so earlier timing failures do not establish host overhead or the longer limit as cause.
Qualification is limited to this disposable sample; remote providers, QZ and live Kubernetes remain
separate work.

### Opt-in Kubernetes test mapping (offline-tested only)

`Setup-FactoryLoop.ps1 -Runtime kubernetes` selects a consumer-owned command using the same
test-delivery checkpoint. Configuration pins context, API server, existing namespace, Deployment,
one application container, 1-16 replicas and immutable image repository. Every kubectl call names
context/namespace and a bounded request timeout; context resolution must still match the selected
server. No ambient target, apply/update, provisioning, Helm or production action exists.

Kubernetes cannot build images. The confined, hash-pinned `buildCommand` receives the verified
merge snapshot and must build it with the consumer's qualified builder/registry, returning the
actual registry digest plus artifact/merge/repository binding. Its starter throws until implemented;
resolving a tag, copying a label or returning a preselected digest is not a build. Offline fixtures
simulate this command, not registry publication or source-to-image qualification. The owner still
checks snapshot integrity afterward and stops on uncertain build, without replaying it.

Create records the existing durable operation before `kubectl create -f`. Name and operation-label
queries must agree on exactly one Deployment; annotations are compared with the full operation and
artifact. Reconciliation adopts its UID without another create. The owner's read stage waits for
observed generation and all replica counters; failed rollout conditions block. Generation changes,
conflicting ownership and image changes block. Ready pods must belong to its sole ReplicaSet and
report the exact immutable registry image in native `imageID`, not only pod spec/labels. Unknown
CRI image-ID shapes and manifest-list/platform-digest mismatches remain unsupported and block.

Read binds sorted pod UID/container-ID pairs for functional acceptance and observation. Every
replica must remain running, unrestarted and unchanged before/after collection; replacement pods,
previous-container history, missing/extra pods and young instances block. Timestamped mapped signals
from each current log file must bracket the full window. Empty, capped, rotated-away, unordered,
unmapped or inaccessible history is inconclusive; no previous-log recovery or collector is invented.
At most 256 normalized events across replicas are retained; only instance/window/count metadata
persists. Failure events from any replica retain existing failed/error/critical semantics.

All Kubernetes tests are offline command fixtures. Live cluster/version, registry/builder and
application acceptance qualification are explicitly absent.

Human merge is required before artifact creation. One exporter reads trees and raw blobs from the
actual merge without a checkout or archive attributes. `.` selects the root; a canonical Git
directory selects only that subtree, and loopback uses `application` explicitly. The existing
digest/store and builder payload are unchanged. Reuse checks the tracked layout and executable
bits as well as the digest; Windows refuses Git executable entries it cannot preserve. Unsupported
entries and aliases block before build. Deployment, acceptance, telemetry, approval, and evidence
all refer to the same digest.

Test acceptance precedes a bounded telemetry observation. Production triggering requires a fresh
operator approval for the exact accepted digest, then production identity and acceptance checks.
Missing access, stale identity, uncertain query coverage, or unverified deployment-trigger exclusion
are blockers—not success-shaped defaults.

## Review-layer publication

Single PR remains unchanged without a protected `review-layers` block. Opt-in start pins the cut,
actual ultimate base and explicit publication owner in `originalRequest`; layer state stays inside
the same checkpoint/lock. `Invoke-FactoryLoopReviewLayer` consumes the CI accepted revision set and
current proof through bundled `CiCoordination.psm1`, then reuses `Invoke-FactoryLoopPreMergeTick` and
the project-owned `preMerge` command. The command receives layer-specific title/body, exact head and
`baseBranch`/`baseSha`, and echoes target identity in every returned PR. It must compare provider refs
immediately before effects. Run/layer operation keys isolate PR reconciliation without a new publisher.

The lower PR targets the ultimate base, the upper its accepted predecessor branch, and independent
siblings can publish without the upper. Default tick waits for the host layer owner instead of opening
an aggregate PR. Worker/container callers are refused; verified container return can be published by
the separately admitted host. Per-layer checks return `WholePlanReady: false`; terminal feedback still
needs the existing combined-source completion boundary. Current Git criteria and the incoming accepted
set must both retain the original chain's criteria commit/marker; reconfirming the same cut is not a
new grant on that chain. Changed cut, refs, proof, acceptance or uncovered product ranges stop before
publication.

The host prepares and integrates source-preserving Git corrections; the runtime never rewrites,
pushes, retargets or merges provider branches. `Update-CiReviewLayerRevision` reaccepts one existing
slice after current proof, clean integration, exact previous acceptance and ancestry checks.
When its parent changes, the old and new binary incremental patches must match exactly. Conflicting
or concurrent upper edits remain intact and unaccepted. Multi-range repair and changed target
branches remain unsupported; preserve them for explicit reconciliation.

`Invoke-FactoryLoopReviewLayer -ReconcileChangedSource` retains the original PR/operation/provider
identity and immutable cut/prose, invalidates the layer and all descendants before dispatch, and
adopts only authoritative current refs on that same PR. No second create after known publication
or uncertain dispatch. A repaired request remains resumable after checkpoint persistence. Layer
checks bind actual base branch/SHA as well as head; refs are checked again after provider reads.
`-Recheck` refreshes a completed layer rather than trusting its saved green.

`Test-FactoryLoopReviewLayers` refreshes every existing PR, runs actual combined verification via
`Test-CiRevisionSet`, requires the active clean CR at the exact owner commit with scope
`plan:<id>`, and rechecks layer refs after the combined callback. It cannot publish a missing layer.
It reads the actual owner plan and refuses every unfinished step, including human gates and AI work
omitted from the revision set; it never completes those steps. This readiness route requires one
repository and a cut covering every declared slice.
Restart restores original journal acceptance and reapplies feedback checks bottom-up against current
checkpoint refs; old journal integration records remain immutable. Invalidation never reopens an
already blocked descendant.
Successful readiness persists the exact combined source and layer head/base bindings. Optional
`Feedback` calls the existing opted-in terminal owner for one plan-level handoff, not one per PR.
Ordinary ticks resume that owner without publishing or polling an aggregate PR; they recheck plan
completion, original criteria, exact refs and clean product source. Only the bound feedback journal
may be dirty. Repeated/fresh-process ticks reconcile the original journal/key, never resend.
After binding a handoff, source repair is refused; changed source requires explicit reconciliation.
Readiness itself requires a clean checkout: use ticks, not another readiness scan, to retry a handoff
whose journal has changed. Missing transport/access leaves feedback pending, not silently delivered.
These are offline branch-chain proofs, not native membership, remote ref-write support or
GitHub/ADO qualification.

## Repairs

Initial implementation follows ordinary `/ci` admission after initial plan confirmation. The
existing launcher accepts narrowly scoped repair mode only after an identified failed build or
confirmed deployed defect. Repair revalidates the immutable original criteria, reserves before
invocation, and cannot write requirements or confirmation/checklist state.

Each corrective attempt uses a separate `factory-repair/<incident>/<attempt>` branch and successor
PR. Admission is capped at two PRs per incident and two corrective calls per stable build lineage.
Repair PRs still require checks and human merge; the new artifact repeats test, telemetry,
artifact-specific production approval, production deployment, and production acceptance. Bug closure
requires the repair artifact to pass its original reproducer and evidence publication.

## Evidence and safety

Opted-in pre-merge feedback belongs to the factory terminal owner, not the earlier implementation
coordinator. The native CI terminal-feedback helper binds the original run, exact source set,
authorized read-only plan/journal snapshots and existing Skalary session. The default implementation
caller stage suppresses both success and failure. The pre-merge owner observes emitted failure facts
or readiness, records its terminal observation and uses `-CallerStage factory` for one assessment.
Uncertain session delivery reconciles the same key and never republishes a PR or changes delivery.
The public tick binds the first admitted journal header/run and complete source set to its chain.
Chain and run IDs are independent; a second valid journal cannot produce another assessment.
Terminal metadata records only observed PR identity and named check/outcome, with existing redaction,
never provider payloads. The bundled native Phase 6 owner derives a journal-only snapshot from the
admitted committed bases using a private Git index and local keyed ref. It also commits dispatch
intent before the existing transport and observed admission afterward. Product heads and unrelated
index content remain untouched; immutable request refs retain the first terminal snapshot.
No operator Git step, new sender, receiver grant or publication is inferred. Snapshot retargeting
or journal rollback refuses replay; outages remain pending with delivery unchanged. No feedback at
pending CI. Disposable project commands exercise actual setup/start/tick and the native owner path;
live QZ/analyzer qualification remains a separate planned gate.
Retained loopback/deployment semantics are unchanged.

Evidence is allowlisted metadata bound to the validated merge/artifact and committed in a separate
worktree/branch. It excludes raw logs and customer payloads and runs the existing repository
`SecretGuard`. The project owner must verify that the evidence branch cannot trigger deployment;
the runtime requires explicit acknowledgement rather than pretending to inspect arbitrary CI
configuration. Evidence filenames are derived from hashed chain, work-item, and artifact identity;
path creation rejects symlink/reparse-point traversal. The recording timestamp is checkpointed
before commit so crash recovery reuses the same immutable record. Evidence publication and each
close operation have separate replay checkpoints.

Local validation slot retirement is separate from test completion. The
[operator guide](../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#recycle-a-local-validation-slot)
defines consumer-owned preview, exact approval, and a verified-empty receipt before reuse.
Active runs or unresolved operations block retirement; no native tick performs it.

## Tests

`RepositoryIntegrations.Tests.ps1` uses a short private temporary root, tiny committed criteria and
an offline `podman` command fixture. `FactoryIntegration.TestLifecycle` runs actual public
setup/start/tick and a real Git merge-to-artifact build path; it does not mock criteria validation.
Negative command cases avoid Git admission; owner failure/recovery cases restore named stages of
one freshly admitted fixture, without claiming another end-to-end proof. Run each typed ID or named
case through `Run-UnitTests.ps1 -TestPath tests\factory-loop\RepositoryIntegrations.Tests.ps1
-TestName '*test:FactoryIntegration.<ID> <scenario>*'`. Keep the full lifecycle and each human-gate
case in separate invocations under the unchanged 60-second supervisor.

Kubernetes mapping shares these fixtures, intercepting `kubectl` only inside a bounded test scope.
Run `KubernetesLifecycle public*`, `KubernetesLifecycle adopts*` and `KubernetesLifecycle refuses*`
as separate `-TestName '*test:FactoryIntegration.<selector>'` invocations. The public case owns the
real Git merge-to-acceptance flow; restored-stage cases prove recovery without duplicating setup.
Do not combine them through `-EvidenceTestId`: it selects the whole marker group. The direct
Kubernetes/Podman observation cases and owner failure case together prove `FactoryIntegration.Observations`.

`tests/factory-loop/FactoryLoop.Tests.ps1` exercises the real local Git demo and code-level
acceptance with injected clocks and simulated provider boundaries. Pre-merge cases copy
`fixtures/PreMergeProvider.ps1` into a disposable consumer and use public setup/start/tick, not an
injected live runner. Lost before/after responses, original-identity mismatch, changed heads,
stale/wrong checks, missing access, ambiguous adoption and terminal feedback replay remain offline.
`ReviewLayers.Recovery.Tests.ps1` and `ReviewLayers.Terminal.Tests.ps1` cases run individually with `Run-UnitTests.ps1 -TestName` under the
unchanged 60-second supervisor; do not aggregate the file. Restart uses real public create/adoption.
Repair cases restore an already-published checkpoint and accepted source ranges over real local
refs, then exercise public feedback acceptance, reconciliation and new checks independently.
They preserve actual concurrent Git work and reject stale parent-check identity.
Terminal cases check actual returned readiness, local callback effects and fresh-process adoption,
using synthetic exact-source review protocol data, never a performed review/model call.
Installed global and repository
layouts must remain confined to the explicit consumer; global project actions never mutate the
plugin payload. Waza cases are optional, describe-only, and not part of deterministic acceptance.

## Dubious decisions

The MVP accepts project-owned scripts and a personal scheduler instead of adding native provider
connectors or a hosted orchestrator. This keeps credentials, permissions, and scheduling within
the consumer's existing controls, at the cost of requiring the operator to author and validate each
live adapter.
Pre-merge command execution shares the trusted operator's process and credentials, not an isolation
boundary. The project owner must qualify the command's actual privileges and downstream trigger
exclusions before any live use; the runtime's narrow dispatch is not a sandbox or permission grant.
Podman observation disables runtime log rotation for the selected disposable container and bounds the
read instead. The operator owns cleanup/storage; quiet or high-volume applications may remain
inconclusive. External log deletion or runtime compromise is outside this trusted-local proof.
Revisit only with a separately confirmed stronger collector requirement, not an invented coverage flag.
