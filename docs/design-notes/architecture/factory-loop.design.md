---
description: Implementation guidance for the local-first, restartable factory-loop plugin and its project-owned adapter boundary
globs:
  - plugins/factory-loop/**
  - tests/factory-loop/**
---

# Factory Loop

## Purpose and boundaries

Factory-loop runs one bounded issue-to-delivery chain for an explicitly selected repository. The
plugin is the only orchestration component: local scripts and checkpoint files own the state; the
operator supplies personal scheduling and project-owned live provider commands. Do not add hosted
Skalary workflows, services, databases, agent swarms, or cross-plugin path frameworks.

Loopback adapters and demo providers are simulated and cannot represent live deployments. Live ADO
or GitHub integrations are deliberately not bundled. A project-owned adapter is an explicit command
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

Live mode requires explicit `preMerge` configuration and a confined project-owned PowerShell command.
Only PR reconcile/open/checks are reachable; the full simulated loopback path remains the default.
Reconciliation requires authoritative coverage and exactly one original operation/branch/head identity,
or an authoritative absence before the first dispatch. Durable intent precedes that first open.
Lost responses recover by read-only adoption; a dispatched operation with no recoverable PR stops,
even if no PR was created. No blind retry or reset. Required checks bind PR provider ID, PR ID,
current open head and configured check name. Green requires both the passed check and an `ok` envelope;
waiting-envelope green is a contradiction, not success. Green completes as `ready-for-human-merge`; failures
terminate without repair, merge, deployment, closing links or work-item closure.

Human merge is required before artifact creation. The artifact is a digest-pinned snapshot derived
from the actual merge commit; deployment, acceptance, telemetry, approval, and evidence all refer
to that same digest.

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

## Tests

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
