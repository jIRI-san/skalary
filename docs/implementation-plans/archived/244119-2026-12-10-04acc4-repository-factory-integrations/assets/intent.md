# Intent

Confirmed planning context from epic 244119 - skill-evolution and this child's planning interview.
Final child confirmation and a later scoped Podman replacement were selected on 2026-12-11.
Neither authorizes publication, deployment, private telemetry queries or integration installation;
the demo retains its execution human gate.

## Goal

Let multiple consumer repositories use the same factory loop while owning their deployment,
telemetry and acceptance behavior through explicit local integration.

## Desired outcome

Make repository-specific configuration and adapter ownership practical and discoverable. Reuse the
existing project-owned command boundary so the generic loop coordinates lifecycle while each repo
supplies its deployment, telemetry and acceptance operations.

### Selected operator wording and confirmed interpretation

The original interview below is historical provenance. The later scoped confirmation explicitly
supersedes its Docker runtime/demo choices with Podman; unchanged promises remain effective.

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Original operator wording: "We will need per-query plugin model for the factory so we can customize generic loop for different purposes"
- Operator clarification: "lets say i use the factory loop, and i will use it on multiple repos. we need a way to let each repo to handle it's own deployments, telemetry etc."
- Confirmed interpretation: repository-specific factory integration, not a freshly installed plugin
  per query. Extend or clarify existing consumer-owned setup and adapters before adding machinery.
- Scope/exception: preserve the shared loop's ownership, explicit consumer roots, durable operation
  identity, restart reconciliation and human merge/artifact-specific production gates. Existing
  simulated deployments are not proof of a qualified live integration.
- Source/date: operator, this child's planning interview, 2026-12-11.
- Selected operator wording: "we will start with qz, as i would like to use it for pilot once we are done with changes here"
- Interpretation of the explicit selection: QZ is the first consumer and intended later pilot.
  This selects the planning target, not a provider, live demonstration scope or execution permission.
  Child criteria and confirmation remain pending.
- Follow-up source/date: operator, this child's planning interview, 2026-12-11.
- Selected operator wording: "there are probably just logs which can be extracted from containers.
  what we need to is kind of define what would be useful for different cases and then create the
  first set of adapters. look at the qz, we are running the apps in containers, we will move to
  kubernetes cluster not that far in the future, so having those somehow covered would be good."
- Interpretation: use read-only QZ inspection to identify useful
  deployment, observation and acceptance cases, then plan the initial repository-owned adapters.
  Container logs are a starting source, not a selected monitoring service or sufficient acceptance
  proof. The operator subsequently selected implemented Docker and Kubernetes adapters as recorded
  below. No live operations are granted.
- Scope answer, 2026-12-11: "Docker and Kubernetes adapters (Recommended)".
- Confirmed scope interpretation: implement both runtime mappings behind the existing factory
  interface. Kubernetes gets offline contract checks initially; those checks do not qualify a
  live cluster. Overall child planning confirmation remains pending.
- Demonstration answer, 2026-12-11: "Disposable Docker demo; QZ pilot later (Recommended)".
- Confirmed demonstration interpretation: require real deployment of an identified container image,
  functional acceptance, bounded observations and a failure result in an isolated disposable Docker
  environment. QZ and live Kubernetes qualification are later pilots, not completion requirements
  for this child. This selects future proof, not permission to execute it during planning.
- Release-scope answer, 2026-12-11: "Test environments first (Recommended)".
- Confirmed release interpretation: the new integrated path deploys to explicitly selected test
  targets, runs acceptance and observation, then stops at test-accepted. It rejects production
  requests. Production promotion is a later extension; existing human merge and artifact-specific
  production-approval rules are retained.
- Final confirmation, 2026-12-11: the operator selected
  "Confirm plan — all eight requirements required (Recommended)" after the complete draft and
  planning review. This confirms REQ-1 through REQ-8, risks, design boundaries and DEC-1 through
  DEC-8 together. Earlier pending statements above describe the interview at that point; this
  selection resolves the planning gate without authorizing execution or provider effects.
- Runtime correction, operator in this conversation, 2026-12-11:
  "so we want to use podman rather than docker. we need to update the plan if we mentinon docker there"
- Scoped reconfirmation answer, 2026-12-11: "Confirm Podman replacement (Recommended)".
- Confirmed interpretation: replace the Docker adapter and required disposable demo with Podman,
  not add another supported runtime. Use actual Podman commands and bind the selected connection
  or local runtime explicitly instead of assuming Docker daemon/context semantics; no Docker
  fallback. Rename runtime evidence to `FactoryIntegration.PodmanContract` and
  `FactoryIntegration.RealPodmanDemo`. Preserve all eight requirements, Kubernetes scope, deferred
  QZ pilot, source/image identity, recovery, functional acceptance, observation coverage, test-only
  termination and human gates. This confirms the affected intent, requirements, risks and decisions
  together; the user authorized updating and committing the plan only.
- Consequence: DEC-3/DEC-4 now select Podman. Original quotations, observed QZ paths and old execution
  journals remain unchanged historical records. The uncommitted Docker attempt remains unaccepted
  and stopped; its previous criteria-bound admission and evidence do not qualify Podman.

### Scoped timing amendment confirmed on 2026-12-11

- Source/date: operator, this conversation, 2026-12-11, after the corrective real demo timed out.
- Selected wording: "ok, let's do that fo rnow. but note that it might be that on this host 60sec is just too short for all that to be done. we will see, i guess"
- Selected proposal: allow 120 seconds per live Podman scenario, keeping ordinary focused tests
  at 60 seconds and the overall stop before ten minutes. Preserve all assertions and cleanup.
- Interpretation: 60 seconds may be insufficient for this host's complete setup/merge/build/
  deploy/acceptance/observation path. This is a plausible explanation, not a confirmed root cause
  or a promise that 120 seconds will pass. Do not generalize it into a longer limit for all tests.
- Scoped final reconfirmation: "Confirm 120 seconds and one attempt (Recommended)".
  This confirms DEC-9, the focused-validation amendment and RISK-11 with the current intent,
  requirements, risks and decisions. Preserve completed checklist items and all eight functional
  requirements. Admit one new three-scenario attempt only after committing the amended baseline;
  unchanged target/resources and cleanup remain governed by the recorded execution scope.

## Success signals

- Two distinct consumer configurations can supply different integration behavior to the same loop
  without editing the shared coordinator or leaking state between repos.
- A selected end-to-end demonstration distinguishes simulated versus live behavior and binds
  deployment/telemetry/acceptance results to the intended source/artifact.
- Missing or uncertain adapter results produce actionable blocked/inconclusive outcomes; restarting
  does not duplicate an uncertain side effect.

## Non-goals

- A plugin per query, general workflow engine, new scheduler or provider catalogue.
- Implicit deployment/telemetry credentials, unattended production approval or automatic human merge.
- Consumer setup as a side effect of enabling/installing a native plugin.
- Replacing existing adapter boundaries merely to rename them.
- Live QZ or Kubernetes qualification, production promotion, automatic repair/issue publication,
  database migration, cluster provisioning, monitoring-stack installation or a new provider catalogue.
- Universal application health from quiet logs. Observation is limited to declared instances,
  signals and a bounded window; functional acceptance remains separate.

### Delegated discretion and deferred choices

- Independent child. Existing factory/CI interfaces are its baseline, not outputs of another child.
- Interface: shared factory checkpoint/lifecycle -> confined project-owned commands/configuration ->
  provider results. Keep repo-specific details behind this existing boundary.
- Observed starting point: the current live pre-merge route handles PR publication/checks and ends
  ready for human merge. Broader loopback deployment/telemetry behavior is simulated; do not assume
  a working live provider extension exists because the lifecycle and JSON contract are documented.
- Requirement candidates: explicit repository integration contract/setup; deployment/telemetry/
  acceptance ownership; reusable generic coordination; separate consumer state; failure/restart
  behavior; a clearly labeled selected demonstration.
- Risks: missing provider capabilities; ambiguous telemetry coverage; stale/wrong artifact results;
  credentials crossing roots; adapters bypassing human gates; uncertain mutation outcomes; consumer
  configuration drift. `/cip` routes each into criteria, mitigation or an explicit non-goal.
- Selected first consumer: QZ; see the 2026-12-11 interview decision in `decisions.md`.
- Deferred deployment inputs: operator selects the disposable Podman host/connection or local runtime,
  machine when applicable, temporary root,
  image source and resource limits before the demonstration step. Missing inputs or denied authority
  block that step, not independent offline implementation. No QZ consumer setup is authorized here.
- Confirmed bounded implementation discretion: local names/helpers and fixture arrangement within the
  existing factory owner; consumer-owned starter commands for Podman containers and Kubernetes
  Deployments. Preserve existing consumer files and default pre-merge/loopback behavior. Broader
  workload kinds, new services or a different lifecycle/approval boundary return to the operator.
- Interview question disposition: the operator described container logs and current container
  applications, requested read-only QZ inspection, and identified a future Kubernetes move.
  No hosted telemetry service, cluster, live target or observation threshold was selected.
- Runtime-scope question disposition: the original Docker choice is superseded by the confirmed
  Podman replacement; Kubernetes is unchanged. See `decisions.md`. This does not select credentials,
  a connection/machine, a cluster or permission to operate one.
- Demonstration question disposition: require disposable Podman proof under the scoped confirmation.
  The QZ pilot remains later; no completion claim may imply live QZ or Kubernetes qualification.
- Release-scope question disposition: resolved by the explicit test-environments-first selection.
- Planning gate disposition: the operator confirmed requirements, failure semantics, starter workload
  limits, risks and design together on 2026-12-11, then reconfirmed only the affected Podman replacement
  later that day. No implementation checklist item is complete.

## Definition of done

- Demonstrate the confirmed repository-owned integration through the existing loop, preserve its
  identity/restart/human-gate boundaries, and document setup and supported/unsupported behavior.
  The disposable Podman demonstration scope is confirmed; its actual host/resources and authority
  remain subject to the execution human step. QZ and live Kubernetes qualification remain deferred.
