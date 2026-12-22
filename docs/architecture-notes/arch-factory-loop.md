---
contract_id: ARCH-Factory-Loop
title: Bounded issue-to-production factory loop
maturity: provisional
applies_to:
  - plugins/factory-loop/**
---

# ARCH-Factory-Loop

## Contract

- The selected consumer repository is explicit on every command; plugin installation roots are
  never inferred as consumer state.
- Explicit runtime setup creates only missing consumer-owned files under digest-bound approval.
  Reruns preserve existing configuration/commands, not migrate them. Native baseline/coordinator
  internals stay installed; independent consumers own separate runtime/acceptance policy and state.
  Unfinished/unsupported configuration remains a visible stop. Offline installed-consumer proof
  and QZ recipe guidance grant no live qualification.
- One local plugin and checkpoint/lock own one active chain per project. A finite poll is
  deterministic and zero-AI; the operator owns scheduling.
- Project-owned scripts remain the live PR/build/deployment/telemetry boundary. The explicitly
  selected native agent workflow owns shared GitHub issue discovery, authoring and lifecycle
  comments through `gh`; this is not part of the zero-AI delivery tick. Loopback is clearly simulated;
  no hosted Skalary service, database, or agent swarm.
- A repository/run-scoped publication delegation covers routine issue lifecycle comments without
  per-comment digest approval. It is separate from processing admission, plan confirmation,
  merge and deployment authority. Native publication records durable intent before POST and
  reconciles the original account/object/content on replay; uncertainty stops without resend.
  Agent-created issues retain automation provenance and require separate owner processing approval.
  Issue comments preserve author content and distinguish pickup, PR readiness, blockage, verified
  human merge, test acceptance and confirmed regression using actual owner evidence. No automatic
  closure, scheduler, or inference of successful delivery from a PR-ready result.
- A mutation has a durable operation ID before dispatch. Restart reconciliation must recover the
  same provider identity or stop visibly as inconclusive.
- Explicit personal intake shares the selected consumer's local owner and lock without changing
  legacy start/tick state. The trusted caller supplies scoped, current identities and durable
  publisher provenance. Only verified non-automation owner creation or a separate exact current
  owner approval event can admit; account identity, text alone, unresolved publication and
  replay cannot. Shared GitHub publication records also block pending creation and identify known
  automation issues independently of a caller's proposed origin. Record one stable admission per
  issue before returning it. An intake decision does not grant provider effects or start a chain.
- Personal review feedback is scoped to the pinned factory PR/head. Only current, unedited
  non-automation owner feedback or the exact current third-party item/revision linked to a trusted
  current, unedited owner acknowledgment enters review once per item/revision. An acknowledgment
  does not transfer to an edit. Bodies and reply proposals are data, not authority for edits or
  publication. Existing interactive selection, freshness, edit and release gates remain.
- Explicit personal readiness is advisory for a pinned PR/branch/criteria and currently accepted
  `{headSha, baseSha, testedTree}` with trusted matching validation-input and check evidence.
  One active reservation and one latest pending target share the consumer lock. A superseded
  result is historical, not readiness or dispatch authority. The trusted caller verifies current
  refs and proof; the policy does not run validation, merge, publish or deliver.
- Explicit personal conflict policy reserves one alert and at most one isolated attempt for the
  pinned current PR/head/base. Only a fresh, unedited, non-automation owner command linked by
  trusted facts to that exact emitted alert can reserve the attempt. Record intent before effects;
  reconcile only original identity and stop visibly on uncertainty, including after ref drift.
  Manual edits still need fresh validation. Neither the policy nor an isolated worker result
  grants authority to update refs, publish, or merge.
- Explicit personal test handoff requires a separately verified owner merge of the current
  approved base and accepted head, in that parent order, and the passed readiness tree.
  Only proof matching the immutable test deployment, artifact, target, workload/runtime and
  bounded window can classify acceptance or regression. A confirmed regression may reserve
  one incident for its deployment/regression identity. An uncertain publication blocks potential
  intake until exact reconciliation; the recorded factory issue needs separate owner approval.
  No policy result performs or authorizes provider, deployment, or closure effects.
- Explicit live pre-merge mode dispatches only one project-owned PR publisher/check reader.
  Same-key start compares the immutable original consumer/provider/branch/head/criteria request;
  progress never resets that identity. An uncertain create is reconciled, never blindly repeated.
  The configured required check identifies that exact open PR/head. Green is terminal readiness
  for human merge, with no deployment, repair, auto-merge, closing links or item closure.
  Fresh admission verifies the local branch/head; tick cannot execute a copied checkpoint in another root.
  A waiting provider envelope cannot establish green readiness.
- The default is still one PR. An explicitly confirmed review-layer cut reuses that same authorized
  host owner, lock, checkpoint and project command, with stable run/layer operation identities.
  Each accepted layer binds current head, accepted product ranges, actual parent target and focused proof
  before effects. Current criteria commit/marker must match the original chain, even after reconfirmation;
  independent siblings need not wait for higher dependent layers. The adapter verifies head and target
  immediately before effects. No aggregate final PR, per-worker publication, container live export,
  terminal feedback from layer checks or inferred whole-plan readiness. Source-preserving repair
  keeps the same PR/operation/provider identity, invalidates descendants, and checks current parent
  and head. Unknown reconciliation never opens a replacement PR. Combined readiness needs fresh
  layer checks, actual combined checks, every actual owner-plan step/human gate completed and one
  active exact-source whole-plan review. Optional readiness feedback and ordinary terminal retries
  use the existing owner once for the plan, bound to the original run and unchanged source/base refs;
  no aggregate PR or feedback from unfinished gates. Ref rewriting, multi-range repair,
  retargeting, native membership and live provider-specific policies are not inferred.
- Confirmed plan criteria are immutable. Initial admission follows ordinary `/ci`; preauthorized
  repair is bounded, uses a distinct successor PR, and cannot edit criteria or confirmation state.
- An original-request `TestDelivery` opt-in extends a single live chain only to test acceptance.
  Keep its reservation at human-merge readiness; explicit continuation verifies authoritative human
  merge metadata and the actual two-parent merge's reviewed source before snapshot/build/deploy.
  Consumer-owned Podman commands bind an explicit local runtime or connection/URI, optional machine,
  host/storage/socket and rootless/rootful identity. No ambient target or Docker fallback.
  Pin the explicit `testDelivery.buildContextPath` at start (`.` or a Git-relative directory).
  One exporter supplies only regular tracked files from that verified merge tree, rooted at the
  selection; loopback selects `application`. Unpinned, unsafe, changed or unverifiable contexts
  block before build, with no migration or fallback. The existing artifact store, digest and builder
  identity contract remain unchanged.
  Build from the immutable merge snapshot, inspect the resulting image and actual running container;
  labels alone are not source-to-image proof. Reconcile uncertain create once, never blindly retry.
  Functional results and bounded instance/window observations are separate. Missing coverage blocks;
  failed/error/critical events fail. Test completion cannot enter production, repair, publication,
  merge or issue closure and does not create another terminal feedback event.
- Kubernetes test delivery uses that same owner and consumer-command boundary, with explicit
  context/server/namespace and Deployment identity. A pinned consumer builder must bind the actual
  immutable registry image to the merge snapshot; the unconfigured starter refuses. Rollout
  readiness and actual pod images are checked separately from create/adoption. Acceptance and
  observation bind every selected pod/container instance; missing history, replacements or uncertain
  coverage block. Offline fixtures do not qualify a live cluster, builder or registry. No second
  orchestrator, collector, provisioning, implicit image publication or production route is added.
- Human PR merge and fresh artifact-specific production approval remain mandatory. Production
  validation and evidence must identify the same immutable merge-derived artifact.
- Opted-in pre-merge runs own their terminal advisory handoff: readiness for human merge or terminal
  failure, never an implementation-stage success/failure notification or pending CI.
  The factory owner may observe emitted implementation failure facts and hand off once.
  Existing authorized session/trigger delivery
  reconciles one run/revision key; missing analysis access leaves feedback pending and delivery unchanged.
  One chain binds one admitted journal run. The native owner commits bounded observed PR/check metadata
  and dispatch intent without moving product heads or staging unrelated content. Snapshot creation
  does not grant access or publication; terminal replay cannot retarget or discard an attempted handoff.
  Advice grants no edits, publication, merge or deployment authority.
- Evidence is sanitized, secret-screened, separate from deployment-triggering branches, and
  published before issue closure. Unverified access or branch exclusion blocks progress.
- Deterministic tests use actual local Git/code acceptance, injected clocks, and simulated providers;
  Waza evaluations are opt-in and never run as a deterministic gate.
- The separately authorized real Podman demo uses installed public setup/start/tick, actual local
  merges/build/container/application effects and explicitly simulated PR-provider events. Its
  success/wrong-result/missing-coverage cases retain exact identity, window and cleanup evidence.
  DEC-9 permits only each exact selected demo case to request 120 seconds through the existing
  supervisor; ordinary offline tests remain capped at 60. Failure stops the attempt; outer cleanup
  preserves unrelated resources. This does not qualify QZ, Kubernetes or production.

## Change control

Changing these boundaries requires explicit operator confirmation and an update to the confirmed
implementation plan. A behavior change must not be smuggled in through repair, adapter defaults, or
evidence serialization.
