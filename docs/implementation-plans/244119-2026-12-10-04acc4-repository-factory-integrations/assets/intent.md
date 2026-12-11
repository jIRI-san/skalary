# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation or authorization to publish, deploy, query private telemetry or install integrations.

## Goal

Let multiple consumer repositories use the same factory loop while owning their deployment,
telemetry and acceptance behavior through explicit local integration.

## Desired outcome

Make repository-specific configuration and adapter ownership practical and discoverable. Reuse the
existing project-owned command boundary so the generic loop coordinates lifecycle while each repo
supplies its deployment, telemetry and acceptance operations.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Original operator wording: "We will need per-query plugin model for the factory so we can customize generic loop for different purposes"
- Operator clarification: "lets say i use the factory loop, and i will use it on multiple repos. we need a way to let each repo to handle it's own deployments, telemetry etc."
- Confirmed interpretation: repository-specific factory integration, not a freshly installed plugin
  per query. Extend or clarify existing consumer-owned setup and adapters before adding machinery.
- Scope/exception: preserve the shared loop's ownership, explicit consumer roots, durable operation
  identity, restart reconciliation and human merge/artifact-specific production gates. Existing
  simulated deployments are not proof of a qualified live integration.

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
- Deferred choices, owner `/cip`: first consumer/provider and demonstration target, precise extension
  points needing implementation versus documentation, required/optional operations, existing-config
  handling and permitted live side effects. Select these before promising live deployment coverage.

## Definition of done

- Demonstrate the confirmed repository-owned integration through the existing loop, preserve its
  identity/restart/human-gate boundaries, and document setup and supported/unsupported behavior.
  The scope and authority of any live demonstration remain pending child confirmation.
