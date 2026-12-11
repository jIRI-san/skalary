# Requirements

Acceptance agreement confirmed by the operator on 2026-12-11; all eight requirements are required
for completion. New test IDs below name required focused cases to add, not existing passing proof.
QZ and live Kubernetes qualification are excluded.

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Explicit consumer-owned setup for Docker and Kubernetes | Preview is read-only and names only selected missing consumer files; digest-bound apply preserves existing edits. Two disposable consumers use different runtime/acceptance configurations without coordinator edits or shared state. Missing required inputs and changed preview block use. `test:FactoryIntegration.Setup`, `test:FactoryIntegration.ConsumerIsolation`; retain `test:FactoryLoop.Setup`, `test:FactoryLoop.GlobalLayout`. | 1.1, 2.2 |
| REQ-2 | Integrated test-only lifecycle with unchanged defaults | Public start/tick and the existing owner exercise merge verification -> immutable artifact/image binding -> test deploy/read -> acceptance -> bounded observation -> test-accepted. Opt-in is part of the immutable original request; no retroactive default-chain upgrade. Missing authoritative human-merge/source evidence blocks deployment. Default live pre-merge and loopback retain their behavior. The new path never dispatches production, merge, issue writes, repair or publication. `test:FactoryIntegration.TestLifecycle`, `test:FactoryIntegration.HumanAndProductionGates`; retain `test:FactoryLoop.LiveReadyForMerge`, `test:FactoryLoop.MergeGate`, `test:FactoryLoop.ProductionApproval`. | 1.1, 1.3, 2.3 |
| REQ-3 | Real Docker test deployment, identity and recovery | The Docker command starts/observes only the explicitly configured application resources on the selected daemon/context and verifies the actual running immutable image against the merge-derived artifact mapping. Same-operation restart adopts exactly one matching resource; lost response does not trigger a second create. Wrong context/image, conflicting ownership and inaccessible state block. `test:FactoryIntegration.DockerContract`, `test:FactoryIntegration.Restart`, `test:FactoryIntegration.RealDockerDemo`. | 1.1, 1.3, 2.3 |
| REQ-4 | Kubernetes Deployment adapter without premature qualification | Real command implementation targets an explicit context/namespace/Deployment and immutable image. Offline command-boundary fixtures cover rollout pending/success/failure, actual pod image identity, multiple replicas, replacement/previous-container gaps, access denial and ambiguous recovery. No fallback to current context, arbitrary namespace or latest tag. Public factory integration uses the configured consumer command. `test:FactoryIntegration.KubernetesContract`, `test:FactoryIntegration.KubernetesLifecycle`. Documentation explicitly says live Kubernetes is unqualified. | 2.1, 2.2, 2.3 |
| REQ-5 | Functional acceptance distinct from runtime observation | A consumer-owned command receives the bound deployed target and artifact identity and reports expected versus actual behavior. The demo proves one request/job reaches the expected completed result; an accepted request or HTTP status alone does not pass. Wrong-target evidence, a deliberately wrong result and acceptance-command failure cannot pass. QZ status/job examples are documented but not run. `test:FactoryIntegration.Acceptance`, `test:FactoryIntegration.RealDockerDemo`. | 1.1, 1.3, 2.2 |
| REQ-6 | Bounded, honest runtime observations | Observation retains the configured interval/window, enumerates the selected workload instances and binds results to the same deployment/image/window. Failed/error/critical events fail. Missing access, unknown signal mapping, truncated output, lost instance history, malformed output, unprovable time coverage and stale identity are blocked/inconclusive; an empty log result alone cannot pass. Persist only bounded allowlisted metadata; raw logs remain local and are cleaned up. `test:FactoryIntegration.Observations`, `test:FactoryIntegration.EvidenceHygiene`, `test:FactoryIntegration.RealDockerDemo`. | 1.1, 1.3, 2.1, 2.3 |
| REQ-7 | Required real disposable proof and explicit qualification limits | With separately selected host/resources, run public installed setup/start/tick using actual Docker commands and a disposable sample application. Show success, wrong functional result and missing observation coverage; retain exact source/image/window identities and cleanup results. Simulated PR/Git-provider events and offline Kubernetes tests are labeled separately from real Docker effects. Missing runtime/access leaves this requirement incomplete, never substituted by mocks. `test:FactoryIntegration.RealDockerDemo`, `file:docs/factory-loop/repository-integrations.md#exists`. | 1.2, 1.3, 2.2 |
| REQ-8 | Discoverable practical use cases, limits and regression preservation | Document setup/rerun, supported runtime actions, consumer ownership, lifecycle/identity/failure mapping, QZ status and completed-job examples, observation limitations, recovery and later QZ/Kubernetes pilot prerequisites. Update factory architecture/design/operator guidance and native package contents without copying plugin internals into consumers. Whole-plan review covers the new opt-in boundary and preserved defaults. `test:FactoryIntegration.InstalledConsumer`, `file:docs/factory-loop/repository-integrations.md#exists`, `review:cr`. | 2.2, 2.3 |

## Focused validation selectors

Use the existing supervisor, not a new test runner:

`scripts\skalary\Run-UnitTests.ps1 -TestPath <selected file> -TestName '*test:<ID> *' -EvidenceTestId '<ID>'`.

Add fast cases to `tests\factory-loop\FactoryLoop.Tests.ps1` where practical; a focused
`tests\factory-loop\RepositoryIntegrations.Tests.ps1` is justified if it separates the real-Docker
opt-in fixture from default offline tests. Each case name includes its `test:FactoryIntegration.*`
ID above, followed by a space and its scenario. For example, REQ-1 selects
`-TestName '*test:FactoryIntegration.Setup *' -EvidenceTestId 'FactoryIntegration.Setup'`;
other IDs substitute exactly the table's suffix after `test:`. Resolve the selected file before
running; select only affected cases and existing regressions. Keep offline checks under the
existing supervisor timeout.

The real Docker demonstration is explicitly opt-in. Before running, select the exact named case,
host/resources and narrow invocation; measure setup through cleanup. Target five minutes total.
If required proof cannot fit the normal budget, report the criterion, alternatives and actual blocker
before exceeding ten minutes; do not extend the supervisor or substitute a success-shaped skip.
Reuse current compatible results across requirements. No paid evals or live QZ/Kubernetes queries.
