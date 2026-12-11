# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): clarified repository-owned integration intent.
- [Factory loop](../../../design-notes/architecture/factory-loop.design.md): setup, project commands, live pre-merge and simulated deployment scope.
- [Factory contract](../../../architecture-notes/arch-factory-loop.md): explicit consumer root, operation identity, recovery and human gates.
- [Native distribution contract](../../../architecture-notes/arch-install-confinement.md): consumer setup is separate from plugin enabling.
- Likely touchpoints: `plugins/factory-loop/skills/factory-loop/scripts/Setup-FactoryLoop.ps1`,
  existing factory adapter/operator guidance and `tests/factory-loop/`.
- Consumer: QZ, selected by the operator in this child's interview on 2026-12-11; location resolved
  below. The initial Docker choice was superseded by the later 2026-12-11 scoped confirmation:
  Podman and Kubernetes test adapters plus a disposable real Podman demonstration are now selected.
  Actual demo host/resources await the execution human step.

## Current Skalary boundary

- `plugins/factory-loop/skills/factory-loop/scripts/FactoryLoop.Runtime.psm1`: current live
  dispatch selects pre-merge only; broad post-merge deployment/observation is loopback. The draft
  explicitly proposes a test-only opt-in, not an already-supported live path.
- `plugins/factory-loop/skills/factory-loop/scripts/FactoryLoop.psm1`: preserve-only setup,
  confined consumer paths, content-addressed application snapshots and adapter envelopes.
- `plugins/factory-loop/skills/factory-loop/templates/factory-loop.json`: current observation/
  poll defaults and project-owned command configuration. Image identity is not yet a replacement
  for the application snapshot digest.
- `tests/factory-loop/FactoryLoop.Tests.ps1`: existing public pre-merge, setup, merge/production
  gates, simulated deployment, observation and restart cases. Extend narrow cases; simulated
  deployment assertions do not meet the selected real Podman demonstration.

## QZ read-only baseline, 2026-12-11

These observed filenames remain historical source references; they do not select Docker as the
factory runtime or establish Podman qualification.

- Selected consumer checkout: `C:\Users\jiri\root\dev\qz`, configured repository `jIRI-san/qz`,
  clean at `7374986418a058cc87f9cfb7b510074ec4003ec6`. No QZ files changed, commands executed
  against containers, private logs read, or provider state queried.
- `.docker/docker-compose.yml`: local PostgreSQL, RabbitMQ and Keycloak dependencies; does not
  itself define the QZ application service. `src/Qz/Dockerfile` packages the .NET application.
- `src/Qz.Tests/Infrastructure/Containers/QzApplicationContainerComponent.cs:163-211`:
  existing log retrieval and teardown extraction; missing/stopped containers or extraction errors
  can produce no logs. This cleanup helper is not proof of complete telemetry coverage.
- `src/Qz/Orchestration/OrchestrationApiFeatureApiEndpoints.cs:24-47`: cluster status endpoint
  with conditional Viewer authorization. Useful candidate for topology acceptance, not proof
  that an intended artifact is deployed or a job completed.
- `src/Qz/Scheduling/SchedulingApiFeatureApiEndpoints.cs:26-78`: scheduler routes and asynchronous
  enqueue returning 202. A functional acceptance case must observe completion, not just enqueue.
- Existing candidate scenarios: `src/Qz.Tests/Orchestrator/TwoNodeClusterTests.cs`,
  `src/Qz.Tests/Orchestrator/LeaderFailoverTests.cs`,
  `src/Qz.Tests/Scheduling/Integration/SingleNodeJobTests.cs`. Not executed in planning;
  test-created environments do not automatically validate an independently deployed artifact.
- Relevant QZ notes: `docs/design-notes/testing/container-log-extraction.design.md`,
  `docs/design-notes/testing/test-infrastructure.design.md`,
  `docs/design-notes/orchestration/orchestration-api.design.md`.
- Bounded filename/tracked-path discovery found no Kubernetes manifests or factory setup in this
  checkout. This does not establish absence of external deployment configuration or a cluster.
