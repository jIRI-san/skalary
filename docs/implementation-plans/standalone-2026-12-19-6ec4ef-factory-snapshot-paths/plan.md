# 6ec4ef: Factory snapshot paths
<!-- plan-id: 6ec4ef -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:e2ce701cb1e9efaee849997473d4e9393178c59117730ef8d74a9f5c25b728a8 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
  Capture needed outcomes and acceptable simpler alternatives before stricter design; distinguish
  optional quality improvements and planner-added precision from operator intent.
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Begin as an evolving RFC: present feasible approaches and relevant sketches in the conversation
  before detailed criteria/steps; retain tradeoffs, operator feedback and the selected direction here.
  Selection guides drafting; the normal final confirmation remains required.
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
  Inventory existing plan-level estimates in this RFC; preserve them and add only missing estimates:
  rough implementation effort (time range, assumptions and rationale) and separate complexity
  (1-10 score and integration/uncertainty rationale). See the CIP planning estimates example.
  These are planning prose, not measured duration, model settings, runtime budgets or admission gates;
  existing step sizes and decision-option estimates retain their meanings.
- Requirements — [assets/requirements.md](assets/requirements.md)
  Final review presents every REQ ID, outcome, acceptable alternatives, validation and explicit
  operator-assigned Must/Should/Could priority. Missing/ambiguous priority or details-only answers
  leave confirmation pending; revisions return to the same final confirmation.
  Keep the first four columns and append `Operator priority`. Explicit acceptance branches use
  `Delivered: ...`, `Alternative: ...`, `Omitted: ...`, separated by `<br>`; every functional branch
  needs typed evidence. A priority alone grants no omission branch; unlabelled legacy criteria stay strict.
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
  Record relevant change impacts, applicable limits with source/owner and selected plan-local bounds.
  Examples are not blanket bans; a plan cannot silently override a separately owned project limit.
- References — [assets/references.md](assets/references.md)
- Saved reviews, when needed — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Build from the selected merge tree

- [x] 1.1 Deliver a pinned Git-tree build context to the offline builder (REQ-1, REQ-2, REQ-3, RISK-1, RISK-2, RISK-3) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Public start and tick reach the existing build action with a repo-root Dockerfile
  and `src/Qz/` fixture files from a verified merge. The same source path supports a selected
  subtree and the built-in `application` demos.

  **Likely touchpoints:** `FactoryLoop.Runtime.psm1`, `FactoryLoop.TestDelivery.ps1`, existing
  snapshot integrity helpers, Podman/Kubernetes starter JSON, their fixtures, and the affected
  operator, integration, design, and architecture notes.

  **Constraints:** One Git tree exporter, no checkout fallback. Use the pinned config and
  existing builder payload/store; keep the actual verified merge, human merge gate, local test
  boundary, and existing restart operation IDs. DEC-1 through DEC-4 apply.

  **Verify:** Select `tests\factory-loop\RepositoryIntegrations.Tests.ps1` and
  `tests\factory-loop\FactoryLoop.Tests.ps1` with `scripts\skalary\Run-UnitTests.ps1 -TestPath`.
  Use `-TestName` `*test:FactorySnapshot.BuildContext*`, `*test:FactorySnapshot.Admission*`,
  `*test:FactoryIntegration.TestLifecycle*`, and `*test:FactoryLoop.DeploymentIdentity*`, with those four
  `-EvidenceTestId` values. Use disposable real Git and offline adapters only. Target five
  minutes including setup, with the ordinary 60-second runner cap; report timing and evidence.

  **Stop/escalate when:** The exporter cannot establish the exact selected tree or content-store
  reuse would expose different files or relevant modes under the same identity. Do not silently
  accept a lossy archive, use a checkout fallback, or widen the artifact contract.

  </details>
