# 04acc4: Repository-owned factory integrations
<!-- plan-id: 04acc4 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:c6767ce79e5fe1535a54d15ce8e2189dd7d7cd837a2bf02dd9d3f3c82a1e6946 -->
<!-- epic: 244119 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

Planning agreement confirmed by the operator on 2026-12-11; the scoped Podman replacement was
reconfirmed the same day. All eight requirements remain required. The earlier Docker attempt is
unaccepted; current execution progress is recorded below. Step 1.2's scoped demonstration
authorization is recorded in `assets/unattended-decissions.md`; it grants no publication or
production operation.

The DEC-9 timing amendment was reconfirmed on 2026-12-11: only the selected real
Podman scenario may explicitly request 120 seconds; ordinary focused tests remain capped at 60.
One new attempt is authorized after the amended baseline is committed and admitted; completion
still requires all current-source proof.

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
  Inventory existing plan-level estimates in this RFC; preserve them and add only missing estimates:
  rough implementation effort (time range, assumptions and rationale) and separate complexity
  (1-10 score and integration/uncertainty rationale). See the CIP planning estimates example.
  These are planning prose, not measured duration, model settings, runtime budgets or admission gates;
  existing step sizes and decision-option estimates retain their meanings.
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
- References — [assets/references.md](assets/references.md)
- Review results — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: First usable Podman test delivery

The smallest useful outcome is a real disposable container deployment, functional result and
bounded observation through public factory entrypoints. The current live path cannot reach
deployment, so 1.1 supplies that prerequisite; 1.2 admits only the selected demonstration resources.
No QZ changes, private telemetry or live Kubernetes calls occur.

- [x] 1.1 Add the opt-in test lifecycle and consumer-owned Podman slice (REQ-1, REQ-2, REQ-3, REQ-5, REQ-6, RISK-1, RISK-2, RISK-3, RISK-4, RISK-7, RISK-9, RISK-10) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** selected consumer setup and public start/tick can dispatch the Podman implementation
  through the existing command boundary; the explicit test path verifies merge/artifact identity,
  runs acceptance and observation, and stops at test-accepted or an actionable failure. Offline
  command fixtures prove the flow; 1.3 supplies required real runtime proof.

  **Likely touchpoints:** factory `Setup-FactoryLoop.ps1`, `FactoryLoop.psm1`,
  `FactoryLoop.Runtime.psm1`, public start/tick, selected templates and focused factory tests.
  Update the factory architecture/design boundary with this opt-in behavior.

  **Constraints:** DEC-1, DEC-3, DEC-5 through DEC-8. Reuse one checkpoint/lock, existing envelopes and
  durable recovery. Bind the explicit Podman connection or local runtime; no Docker fallback.
  No provider catalogue or second orchestrator. Default pre-merge and loopback
  stay unchanged; no production/repair/publication action on the new route. Raw logs remain local.

  **Verify:** `test:FactoryIntegration.Setup`, `test:FactoryIntegration.TestLifecycle`,
  `test:FactoryIntegration.HumanAndProductionGates`, `test:FactoryIntegration.PodmanContract`,
  `test:FactoryIntegration.Acceptance`, `test:FactoryIntegration.Observations`.
  Use the focused selectors in requirements; offline public-entrypoint fixtures are not real
  deployment proof. Retain the selected default pre-merge/gate regressions.

  **Stop/escalate when:** source-to-image identity or observation coverage cannot be established;
  merge evidence would be replaced by an assertion; a new service/collector, lifecycle or widened
  provider grant is needed. Leave affected criteria open rather than substitute simulated success.

  </details>
- [x] 1.2 Select and authorize only the disposable Podman demonstration (REQ-7, RISK-8) [after: 1.1] @human `S`
  <details><summary>Details</summary>

  **Steps:**
  1. Review the exact demo invocation, Podman host/connection or local runtime, machine if applicable,
     temporary consumer root, image source, expected resources and resource limits.
     Select an isolated target; exclude QZ and shared apps.
  2. Approve only those demo effects and its explicit local fixture merge/continuation. Remote
     PR-provider events remain simulated; no real PR, cluster, production or private-log access.
  3. If runtime access/image availability is missing, defer the demo; do not approve installation,
     machine creation/start or another host implicitly.

  **Verify:** the selected scope and actual operator approval are recorded before any container
  mutation. The invocation targets exactly those resources. No inferred approval from this plan.

  **Rollback:** withdraw authorization before execution; if started, stop only this demo's known
  process/resources and retain the incomplete result. Never prune shared Podman state.

  </details>
- [ ] 1.3 Demonstrate real Podman success and failure through the installed boundary (REQ-2, REQ-3, REQ-5, REQ-6, REQ-7, RISK-2, RISK-4, RISK-7, RISK-8, RISK-11) [after: 1.1, 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the actual disposable sample image runs; the expected request completes, the
  observation window is evidenced, and distinct wrong-result/missing-coverage cases cannot pass.
  The handback separates real Podman effects from simulated PR-provider events.

  **Likely touchpoints:** opt-in factory demo fixture, sample application, installed consumer
  integration tests and a sanitized local execution handback. DEC-9 also covers
  `scripts/skalary/Run-UnitTests.ps1`, its directly needed supervision helper, focused command
  contract tests and `docs/design-notes/project/ci-gates.design.md`.

  **Constraints:** use only 1.2's selected resources, real public setup/start/tick and actual Podman
  commands. Measure setup through cleanup; no hidden live calls in default offline tests.
  DEC-9 allows an explicit 120-second ceiling only for each selected real-demo scenario;
  ordinary tests retain 60 seconds. Keep the existing supervisor, all assertions, cleanup and
  overall stop before ten minutes. No automatic retry or broad-suite workaround.

  **Verify:** `test:FactoryIntegration.RealPodmanDemo` at the current source, exact image and
  selected environment. Preserve source/merge/artifact/image and observation-window metadata.
  Cleanup removes only named demo resources and reports failures; no raw logs enter Git.
  For DEC-9, select affected `test:FocusedCommands.Contract` and
  `test:FocusedCommands.SupervisionIsNotSelectable` cases covering ordinary limits, exceptional
  scope admission/refusal and unchanged bounded termination. Offline proof is not real demo proof.

  **Stop/escalate when:** the selected environment is unavailable, proof exceeds the stated budget,
  required behavior fails or cleanup cannot identify its resources. Missing proof leaves REQ-7
  incomplete, not skipped/passed. Independent offline work in phase 2 may continue.

  </details>

## Phase 2: Kubernetes mapping, consumer setup and boundary regressions

- [x] 2.1 Implement Kubernetes test-deployment and observation mapping (REQ-4, REQ-6, RISK-2, RISK-3, RISK-4, RISK-5, RISK-10) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** consumer-owned Kubernetes commands implement Deployment rollout/read/reconciliation
  and bounded pod observations through the same public factory path, with offline coverage.

  **Likely touchpoints:** factory runtime templates and `tests/factory-loop/` command fixtures.

  **Constraints:** explicit context/namespace/workload, actual image identity and initial Deployment
  scope. No cluster provisioning, Helm, Kubernetes calls or claim of live qualification.

  **Verify:** `test:FactoryIntegration.KubernetesContract`,
  `test:FactoryIntegration.KubernetesLifecycle`, `test:FactoryIntegration.Observations`.
  Include replacement pods, previous-container gaps, multiple replicas, denied access, wrong
  identity, rollout failure and uncertain-create recovery.

  **Stop/escalate when:** the selected CLI contract cannot establish required identity/coverage or
  requires a new collector/cluster feature. Keep the case blocked and limits visible; do not
  fabricate complete history.

  </details>
- [x] 2.2 Finish practical setup, use-case guidance and installed consumer isolation (REQ-1, REQ-4, REQ-5, REQ-7, REQ-8, RISK-5, RISK-6, RISK-7, RISK-10) [after: 1.1, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** operators can select and own either runtime integration, preserve edits on rerun,
  identify unsupported operations and understand exactly what the first demo proves.

  **Likely touchpoints:** factory setup/templates/native packaging, operator and acceptance guides,
  `docs/factory-loop/repository-integrations.md`, factory architecture/design notes and tests.

  **Constraints:** no plugin-per-query or install-time consumer changes. QZ examples are recipe/
  scenario guidance only; no QZ writes or claiming its existing tests validate a deployed artifact.

  **Verify:** `test:FactoryIntegration.Setup`, `test:FactoryIntegration.ConsumerIsolation`,
  `test:FactoryIntegration.InstalledConsumer`,
  `file:docs/factory-loop/repository-integrations.md#exists`, and current
  `test:FactoryLoop.Setup` / `test:FactoryLoop.GlobalLayout` results. Two separate consumers
  demonstrate different commands/results without coordinator edits or shared state.

  **Stop/escalate when:** packaging requires consumer copies of plugin-owned internals or setup
  would overwrite existing files/configuration. Preserve the owner-edited files.

  </details>
- [ ] 2.3 Verify recovery, preserved gates and whole-plan outcome (REQ-2, REQ-3, REQ-4, REQ-6, REQ-8, RISK-1, RISK-3, RISK-6, RISK-9) [after: 1.3, 2.1, 2.2] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** current-source proof covers uncertain effects, identity/config drift, evidence hygiene,
  default behavior and test-only termination; final review sees the complete selected outcome.

  **Likely touchpoints:** focused factory regressions and ordinary plan execution handback.

  **Constraints:** reuse compatible proof, rerun affected cases after source drift, leave missing
  real Podman proof open. No broad suite, paid evals, provider writes or review-driven new framework.

  **Verify:** `test:FactoryIntegration.Restart`, `test:FactoryIntegration.EvidenceHygiene`,
  `test:FactoryIntegration.HumanAndProductionGates`; selected existing
  `test:FactoryLoop.LiveReadyForMerge`, `test:FactoryLoop.MergeGate`,
  `test:FactoryLoop.ProductionApproval`; `review:cr` for the whole plan at current source.

  **Stop/escalate when:** defaults/gates regress, a stale result is the only evidence, or intent
  changes are needed. Reconfirm affected criteria instead of weakening acceptance.

  </details>
