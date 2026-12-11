# b9df62: Agent tool adequacy and repository setup
<!-- plan-id: b9df62 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:1301836b5dc9ddf826798284a83e20c294d2289a2fd086c53b260dd389a87c97 -->
<!-- epic: 244119 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

Operator-confirmed planning agreement, 2026-12-11. Only this plan's assets have been authored;
implementation has not started. Confirmation does not authorize publication or start `/ci`.

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Confirmed design — [assets/design.md](assets/design.md)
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

## Phase 1: Assess skills and improve tool guidance
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 1.1 Assess every published skill and show a useful local navigation example (REQ-1, REQ-4, RISK-1, RISK-3) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the operator can find each skill's useful tools, fallback and change/no-change rationale
  in a compact Tool adequacy section. First demonstration: trace one real Skalary helper definition/
  usage with existing local read/search tools and record the result beside its applicable skills.

  **Likely touchpoints:** manifest-declared native skills/agents and
  `docs\operator-guide\configuration.md`; bounded read-only Klikety/QZ source/configuration context.

  **Constraints:** DEC-1/DEC-2/DEC-4. Group repeated tool needs, not skill coverage. No exhaustive
  host/worker matrix or automatic MCP discovery/installation. Consumer instructions apply to reads.

  **Verify:** `file:docs/operator-guide/configuration.md#contains:Tool adequacy`; compare the current
  manifest skill list to named assessment rows. Inspect the selected definition and usage source,
  record exact path/revision and what the lookup establishes. Final `review:cr` checks REQ-1/REQ-4;
  no extra interim review is required.

  **Stop/escalate when:** task context requires secret access or consumer mutation. Report missing
  context for the affected recommendation; continue independent source-backed assessment.

  </details>
- [ ] 1.2 Improve affected native guidance and explain existing setup owners (REQ-2, REQ-3, REQ-5, RISK-2, RISK-5, RISK-6) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** affected skills have concise useful-tool/fallback guidance. Setup documentation
  distinguishes declared, exposed, permitted and demonstrated access across known App/CLI/VS Code
  surfaces. Existing supported declarations change only for an evidenced omission.

  **Likely touchpoints:** affected native SKILL.md/local assets, thin agents, existing configuration
  guide and `docs\design-notes\project\copilot-customizations.design.md`.

  **Constraints:** DEC-1 through DEC-5. No blanket tool list, new owner, new dependency or permission
  expansion. Do not copy guidance into every skill when it adds no benefit; record no-change reasons.
  Keep parent/worker unknowns explicit and all existing required helper/runtime/model rules intact.

  **Verify:** REQ-2/REQ-3 scenarios against the edited text; focused SkillContracts metadata and
  `test:review-direct-contract` selector from requirements. Check references against installed package
  ownership; run conditional payload checks only when relevant. Final `review:cr` covers semantics.

  **Stop/escalate when:** the proposed improvement requires unsupported configuration, new access,
  consumer writes or weakening an existing workflow promise. Retain owner guidance instead of a
  speculative setting; material scope changes return to the operator.

  </details>
- [ ] 1.3 Exercise bounded reference-task examples and record limitations (REQ-4, RISK-1, RISK-2, RISK-4) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** navigation and integration recommendations have source-backed examples and honest
  availability/fallback limitations, not configured-equals-working claims.

  **Likely touchpoints:** the existing Tool adequacy guide section; read-only selected source in
  Skalary/Klikety/QZ and a relevant issue/PR read through an already-permitted integration.

  **Constraints:** reuse the 1.1 example where it fits. Select exact tasks from current sources;
  use suitable exposed LSP/MCP if available, otherwise existing local tools/gh or explicit missing
  evidence. No application/service launch, worker/container campaign, credentials or provider writes.

  **Verify:** REQ-4's current source/host/task/result fields, source inspection after lookup, and
  explicit unavailable/untested states. Review missing, denied and insufficient-fallback handling
  against DEC-3 without provoking a denied operation or changing permissions. Final `review:cr`
  checks the recorded observations; static scenarios are not called live tests.

  **Stop/escalate when:** an example needs access outside the selected read-only scope. Record the
  limitation and owner action; do not weaken another task's acceptance or broaden the campaign.

  </details>

## Phase 2: Verify the confined change
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Verify coverage, distribution and final scope (REQ-1, REQ-2, REQ-3, REQ-4, REQ-5) [after: 1.3] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** the complete Skalary-only change is ready for ordinary final implementation review.

  **Likely touchpoints:** affected plugin payloads/manifests, guide/design notes and focused existing
  checks. Run normal publisher generators only if changed payloads require them.

  **Constraints:** reuse still-current focused results. No paid evals, broad suite, sibling edits
  or changes to consumer repositories. No publication or `/ci` execution from planning.

  **Verify:** requirement selectors, skill-to-assessment comparison and complete Git diff.
  Current `review:cr` belongs to the existing sole terminal implementation review, not an extra pass.
  Report actual validation elapsed time, reused evidence and limitations; target five minutes,
  justify before ten minutes or leave the affected evidence incomplete.

  </details>
