# Requirements

Acceptance agreement confirmed by the operator on 2026-12-11, including the later scoped Podman
replacement in DEC-3/DEC-4; all eight requirements remain required for completion. Test IDs below
name required focused cases, not existing passing proof. QZ and live Kubernetes qualification
are excluded; prior Docker evidence does not establish Podman acceptance.
The later DEC-9 reconfirmation changes only the selected real-demo timeout allowance below.

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Explicit consumer-owned setup for Podman and Kubernetes | Preview is read-only and names only selected missing consumer files; digest-bound apply preserves existing edits. Two disposable consumers use different runtime/acceptance configurations without coordinator edits or shared state. Missing required inputs and changed preview block use. `test:FactoryIntegration.Setup`, `test:FactoryIntegration.ConsumerIsolation`; retain `test:FactoryLoop.Setup`, `test:FactoryLoop.GlobalLayout`. | 1.1, 2.2 |
| REQ-2 | Integrated test-only lifecycle with unchanged defaults | Public start/tick and the existing owner exercise merge verification -> immutable artifact/image binding -> test deploy/read -> acceptance -> bounded observation -> test-accepted. Opt-in is part of the immutable original request; no retroactive default-chain upgrade. Missing authoritative human-merge/source evidence blocks deployment. Default live pre-merge and loopback retain their behavior. The new path never dispatches production, merge, issue writes, repair or publication. `test:FactoryIntegration.TestLifecycle`, `test:FactoryIntegration.HumanAndProductionGates`; retain `test:FactoryLoop.LiveReadyForMerge`, `test:FactoryLoop.MergeGate`, `test:FactoryLoop.ProductionApproval`. | 1.1, 1.3, 2.3 |
| REQ-3 | Real Podman test deployment, identity and recovery | The actual Podman command starts/observes only the explicitly configured application resources on the selected connection or local runtime and verifies the actual running immutable image against the merge-derived artifact mapping. Bind the effective target, including its machine when applicable and rootless/rootful execution identity; do not assume Docker daemon/context semantics or fall back to Docker or an ambient connection. Same-operation restart adopts exactly one matching resource; lost response does not trigger a second create. Wrong target/image, conflicting ownership and inaccessible state block. `test:FactoryIntegration.PodmanContract`, `test:FactoryIntegration.Restart`, `test:FactoryIntegration.RealPodmanDemo`. | 1.1, 1.3, 2.3 |
| REQ-4 | Kubernetes Deployment adapter without premature qualification | Real command implementation targets an explicit context/namespace/Deployment and immutable image. Offline command-boundary fixtures cover rollout pending/success/failure, actual pod image identity, multiple replicas, replacement/previous-container gaps, access denial and ambiguous recovery. No fallback to current context, arbitrary namespace or latest tag. Public factory integration uses the configured consumer command. `test:FactoryIntegration.KubernetesContract`, `test:FactoryIntegration.KubernetesLifecycle`. Documentation explicitly says live Kubernetes is unqualified. | 2.1, 2.2, 2.3 |
| REQ-5 | Functional acceptance distinct from runtime observation | A consumer-owned command receives the bound deployed target and artifact identity and reports expected versus actual behavior. The demo proves one request/job reaches the expected completed result; an accepted request or HTTP status alone does not pass. Wrong-target evidence, a deliberately wrong result and acceptance-command failure cannot pass. QZ status/job examples are documented but not run. `test:FactoryIntegration.Acceptance`, `test:FactoryIntegration.RealPodmanDemo`. | 1.1, 1.3, 2.2 |
| REQ-6 | Bounded, honest runtime observations | Observation retains the configured interval/window, enumerates the selected workload instances and binds results to the same deployment/image/window. Failed/error/critical events fail. Missing access, unknown signal mapping, truncated output, lost instance history, malformed output, unprovable time coverage and stale identity are blocked/inconclusive; an empty log result alone cannot pass. Persist only bounded allowlisted metadata; raw logs remain local and are cleaned up. `test:FactoryIntegration.Observations`, `test:FactoryIntegration.EvidenceHygiene`, `test:FactoryIntegration.RealPodmanDemo`. | 1.1, 1.3, 2.1, 2.3 |
| REQ-7 | Required real disposable proof and explicit qualification limits | With separately selected host/connection or local runtime and resources, run public installed setup/start/tick using actual Podman commands and a disposable sample application. Show success, wrong functional result and missing observation coverage; retain exact source/image/window identities and cleanup results. Simulated PR/Git-provider events and offline Kubernetes tests are labeled separately from real Podman effects. Missing runtime/access leaves this requirement incomplete, never substituted by mocks or Docker. No implicit machine creation/start or runtime installation. `test:FactoryIntegration.RealPodmanDemo`, `file:docs/factory-loop/repository-integrations.md#exists`. | 1.2, 1.3, 2.2 |
| REQ-8 | Discoverable practical use cases, limits and regression preservation | Document setup/rerun, supported runtime actions, consumer ownership, lifecycle/identity/failure mapping, QZ status and completed-job examples, observation limitations, recovery and later QZ/Kubernetes pilot prerequisites. Update factory architecture/design/operator guidance and native package contents without copying plugin internals into consumers. Whole-plan review covers the new opt-in boundary and preserved defaults. `test:FactoryIntegration.InstalledConsumer`, `file:docs/factory-loop/repository-integrations.md#exists`, `review:cr`. | 2.2, 2.3 |

## Focused validation selectors

Use the existing supervisor, not a new test runner:

`scripts\skalary\Run-UnitTests.ps1 -TestPath <selected file> -TestName '*test:<ID> *' -EvidenceTestId '<ID>'`.

Add fast cases to `tests\factory-loop\FactoryLoop.Tests.ps1` where practical; a focused
`tests\factory-loop\RepositoryIntegrations.Tests.ps1` is justified if it separates the real-Podman
opt-in fixture from default offline tests. Each case name includes its `test:FactoryIntegration.*`
ID above, followed by a space and its scenario. For example, REQ-1 selects
`-TestName '*test:FactoryIntegration.Setup *' -EvidenceTestId 'FactoryIntegration.Setup'`;
other IDs substitute exactly the table's suffix after `test:`. Resolve the selected file before
running; select only affected cases and existing regressions. Keep offline checks under the
existing supervisor timeout.

### Scoped timing allowance (DEC-9; confirmed 2026-12-11)

The real Podman demonstration is explicitly opt-in. Only its selected
`tests\factory-loop\RealPodmanDemo.Tests.ps1` scenario may explicitly request a maximum of
120 seconds through the existing `Run-UnitTests.ps1` supervisor. Keep the 60-second default and
ceiling for ordinary focused tests, including offline factory lifecycle tests. Reject a longer
request for another or mixed test scope before launching a child; reject requests over 120 seconds.
Do not introduce a new runner, broad-suite bypass or automatic timeout escalation.

The demo helper selects success, wrong-result and missing-coverage sequentially, with one scenario
per supervised invocation. Preserve process-tree termination, failure exit/evidence semantics and
cleanup outside the supervised child. Timeout remains failed/incomplete, never passing evidence.
Focused supervisor-contract checks must cover the unchanged ordinary ceiling, rejection outside
the exact demo scope, the explicit live allowance and its bounded termination without waiting for
a full production-duration timeout or requiring Podman effects.

Before running, admit the exact invocation and host/resources; measure setup through cleanup.
Target five minutes total and stop/report before ten minutes, reserving time for cleanup. A larger
per-scenario limit does not enlarge the overall budget or authorize another attempt automatically.
All REQ-7 cases, source/image/window identities and cleanup remain required.
Reuse current compatible results across requirements. No paid evals or live QZ/Kubernetes queries.
