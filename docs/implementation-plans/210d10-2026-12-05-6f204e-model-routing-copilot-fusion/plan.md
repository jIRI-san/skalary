# 6f204e: Model routing and Copilot Fusion
<!-- plan-id: 6f204e -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:cf4b2910ffaf732ef728b25327e272251814bcb0ae29a4d0e07fa2d8e6561858 -->
<!-- epic: 210d10 -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: none -->

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
- References — [assets/references.md](assets/references.md)
- Review results — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Qualify runtime contracts
<!-- worktree: (recorded by /ci when worktree is created) -->
<!-- First demonstration: name the smallest usable end-to-end behavior in Outcome and the permitted
     environment and observable result in Verify (or in the step text for a small change).
     If a prerequisite comes first, name what it unblocks. -->
<!-- Steps with no [after:] annotation can start immediately, including later phases.
     The coordinator declares disjoint write paths before parallel dispatch; shared/unknown writers wait.
     A human gate blocks its explicit dependents, not unrelated later work. -->
<!-- Roles: @ai-agent (default, not annotated) or @human (explicit).
     Nontrivial AI steps carry a compact details block with Outcome, Likely touchpoints, Constraints,
     Verify, and—when uncertain or high risk—Stop/escalate when. Omit it for self-explanatory S work. -->
<!-- Sizes: S (< 30 min) · M (30 min – 2 h) · L (2 h+) -->
<!-- Point legend: S=1, M=2, L=3 (phase-budget cap comes from the phase-budget-points marker; default 6) -->

- [ ] 1.1 Qualify CLI, native dispatch, and Autopilot modes (REQ-1, REQ-2, REQ-4, RISK-1, RISK-3, RISK-4) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** exact CLI arguments, native skill task requests, and model/effort/context sources for each Autopilot execution mode are evidenced before changing their bindings. This unblocks the first local demonstration in step 2.2.

  **Likely touchpoints:** installed CLI help, native task request contracts, `/cip`, `/ci`, `/cr`, and `/dr` dispatch guidance, and Autopilot's ordinary host/container/sandbox, whole-container `ci-plan`, and retained App phase/finalization entrypoints.

  **Constraints:** no live model invocation or paid validation. Qualify native task APIs separately from CLI flags. Distinguish `.autopilot.json` settings for ordinary launches from existing high-effort/default-context overrides in whole-container and retained App modes; do not alter admission or infer support from a UI picker.

  **Verify:** record supported model/tier request shapes, effort/context ownership, each mode's argument/environment handoff, and unsupported paths in the `/ci` plan log. Identify focused tests that prove each request without running a model.

  **Stop/escalate when:** a CLI, native task, or Autopilot mode cannot express the mapping with independent effort/context, or its contract conflicts with documented flags. Leave the affected binding unchanged and return the evidence for scoped `/cip` reconfirmation; independent qualified paths remain eligible.

  </details>
- [ ] 1.2 Qualify the VS Code agent contract (REQ-2, REQ-4, RISK-1) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** evidence establishes whether VS Code agent bindings can select the confirmed Fusion tier using unversioned `auto` and `hydrafusion` IDs while preserving existing agent effort settings and context behavior.

  **Likely touchpoints:** VS Code agent model frontmatter/schema and current Skalary agent assets.

  **Constraints:** visible model-picker availability is not proof of programmatic agent support. Do not infer agent frontmatter from CLI syntax.

  **Verify:** record the schema evidence, exact setting shape, existing agent-effort settings, and context ownership in the `/ci` plan log.

  **Stop/escalate when:** VS Code lacks a supported explicit mapping. Leave its binding unchanged and return it for scoped `/cip` reconfirmation; continue other qualified paths.

  </details>
- [ ] 1.3 Qualify the App-created worker contract (REQ-2, REQ-4, RISK-1) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** evidence establishes whether App `/ci` worker creation can select the confirmed Fusion tier while preserving effort and context.

  **Likely touchpoints:** the exact Copilot App `/ci` worker creation contract and `plugins/continue-implementation/skills/ci/assets/app-coordinator.md`.

  **Constraints:** visible model-picker availability is not proof of session-creation support. Do not translate generic Auto tiers, including `hydrafusion`, into Fusion Standard or High without an explicit contract.

  **Verify:** record the API evidence, exact setting shape, and whether reasoning effort/context are independently expressible in the `/ci` plan log.

  **Stop/escalate when:** the exact session-creation pathway lacks a supported explicit mapping or is ambiguous. Leave the App binding unchanged and return it for scoped `/cip` reconfirmation; continue other qualified paths.

  </details>

## Phase 2: Update shared policy and Autopilot
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Express Fusion tiers in the canonical policy and preserve Waza bindings (REQ-1, REQ-2, REQ-4, RISK-1, RISK-2, RISK-4) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the six aliases carry the confirmed tier mapping in the existing model-policy owner, qualified native skill dispatch guidance and generated bindings agree, and Waza's eval executor/judge continue to resolve to their current direct model.

  **Likely touchpoints:** `tools/model-allowlist.psd1`, `scripts/skalary/Sync-ModelBindings.ps1`, `scripts/skalary/Test-ModelAllowlist.ps1`, generated `model-aliases.psd1` assets, `/cip`, `/ci`, `/cr`, and `/dr` dispatch guidance, and `tests/skalary/ModelAllowlist.Tests.ps1`.

  **Constraints:** low aliases map to Fusion Standard; mid/high aliases map to Fusion High; do not use Fusion Max. Preserve role aliases, `ReasoningEffort`, `Fallback`, and all current Waza `gpt-6.1-sol` bindings. Do not change a native consumer's binding until its host request is qualified. Keep Fusion selection distinct from a concrete model name; do not add a second settings file.

  **Verify:** add/update focused tests proving all six tier mappings, native task request tier/effort/context, role effort invariants, generated consumer parity, and unchanged Waza model/judge bindings. Run the binding generator in check mode; parity alone is not dispatch proof.

  **Stop/escalate when:** the existing policy/generator cannot represent Fusion selection and Waza's direct exception without a parallel policy or a behavior change outside DEC-1 through DEC-5.

  </details>
- [ ] 2.2 Route qualified Autopilot modes through Fusion (REQ-1, REQ-2, REQ-4, RISK-3, RISK-4) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** each qualified Autopilot mode passes its Fusion model/tier while preserving its own existing effort and context ownership.

  **Likely touchpoints:** `plugins/autopilot/scripts/launch.ps1`, `launch-host.ps1`, `launch-container.ps1`, `launch-sandbox.ps1`, `container-entrypoint.sh`, `ci-container-entrypoint.sh`, `prepare-env-file.ps1`, and focused Autopilot/App tests.

  **Constraints:** use only the syntax qualified in step 1.1. Ordinary configured launches retain `.autopilot.json` alias, effort, and context; whole-container `ci-plan` and retained App phase/finalization modes retain their own high-effort/default-context overrides and admission guards. Do not fall back to a direct model on unsupported tiers.

  **Verify:** in local deterministic tests, capture ordinary launcher invocations: a low alias selects Fusion Standard and a mid/high alias selects Fusion High, with effort and context separate. Check host/container/sandbox propagation and whole-container/App mode-specific Fusion High requests with their high/default overrides. No live Copilot model call.

  **Stop/escalate when:** any Autopilot runtime drops or conflates tier, effort, or context, or requires an unapproved setting-format change.

  </details>

## Phase 3: Update qualified interactive consumers

- [ ] 3.1 Apply the mapping to qualified VS Code agents (REQ-1, REQ-2, REQ-4, RISK-1, RISK-4) [after: 1.2, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** VS Code agent files that can express the confirmed Fusion mapping use unversioned `auto` for low and `hydrafusion` for mid/high, with existing agent effort settings and context behavior preserved; unsupported agents remain unchanged pending reconfirmation.

  **Likely touchpoints:** the qualified `model` frontmatter and its owner/generator in `tools/model-allowlist.psd1`, `scripts/skalary/Sync-ModelBindings.ps1`, and the focused host-aware model tests.

  **Constraints:** preserve the existing explicit host map and validation. Do not infer a frontmatter value from CLI syntax or silently replace a direct model with generic Auto.

  **Verify:** validate generated files against the qualified VS Code schema and add a focused test that checks per-alias tier selection, host validation, unchanged agent reasoning-effort settings, and preserved context behavior.

  **Stop/escalate when:** the qualified VS Code contract cannot encode the mapping or requires changing an unrelated agent workflow.

  </details>
- [ ] 3.2 Apply the mapping to qualified App `/ci` workers (REQ-1, REQ-2, REQ-4, RISK-1, RISK-4) [after: 1.3, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** App `/ci` workers use Fusion only if their exact session-creation pathway accepts the confirmed tier and retains independent effort/context.

  **Likely touchpoints:** `plugins/continue-implementation/skills/ci/assets/app-coordinator.md` and the session-creation contract used by that workflow.

  **Constraints:** do not map generic `auto_tier` values to Fusion tiers. If the current contract cannot select Fusion, preserve the explicit model pin; do not change it to Auto, an alias, or another model as a substitute.

  **Verify:** when supported, test or statically validate the exact worker request shape and preserved effort/context. When unsupported or ambiguous, record the contract evidence, leave the pin unchanged, and block only this route for scoped `/cip` reconfirmation.

  **Stop/escalate when:** Fusion cannot be selected through the exact App worker API without substituting a generic tier or losing effort/context.

  </details>

## Phase 4: Expose effective routing and qualify

- [ ] 4.1 Show effective model policy by task and runtime (REQ-3, REQ-4, RISK-5, RISK-6) [after: 2.1, 2.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the existing read-only configuration command distinguishes desired checkout policy from the actual admitted runtime selection after mode overrides, with source/revision and qualification status.

  **Likely touchpoints:** `plugins/skalary-config/skills/skalary-config/scripts/Read-SkalaryConfig.ps1`, its existing `models-reviews`/`autopilot` views, and focused configuration tests.

  **Constraints:** use explicitly supplied admitted-source evidence; when it or mode information is unavailable, report effective values as unknown rather than inferring them from checkout policy. No automatic source discovery, cache, new settings file, or mutating configuration path. Show unsupported/unqualified routes explicitly and equal aliases as no availability fallback.

  **Verify:** focused tests cover the low/standard and mid/high tiers, role effort values, unchanged VS Code agent effort settings without inventing per-step values, direct Waza state, and unqualified routes. In a checkout-Fusion/admitted-Sol mismatch, show both sources and the actual mode settings; when admitted evidence is missing, show unknown.

  **Stop/escalate when:** effective values cannot be reported from admitted source and mode evidence without inventing a second authority.

  </details>
- [ ] 4.2 Run focused deterministic qualification (REQ-1, REQ-2, REQ-3, REQ-4, RISK-2, RISK-4) [after: 3.1, 3.2, 4.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** one focused local check proves the confirmed mapping, preserved effort/context settings including unchanged VS Code agent effort, Waza exception, generated-file consistency, and effective config output.

  **Likely touchpoints:** `tests/skalary/ModelAllowlist.Tests.ps1`, `tests/autopilot/ModelConfiguration.Tests.ps1`, focused native dispatch and configuration tests, `scripts/skalary/Sync-ModelBindings.ps1 -Check`, `scripts/skalary/Test-ModelAllowlist.ps1`, and design notes covering changed behavior.

  **Constraints:** target less than five minutes elapsed with dependencies already present; do not install packages, run broad suites, or invoke a paid model. Report measured elapsed time. If required evidence takes more than ten minutes, identify why the shorter check is insufficient before continuing.

  **Verify:** focused Pester tests pass, the generated binding check reports no drift, and `.\scripts\skalary\Test-ModelAllowlist.ps1 -RepoRoot .` reports success. Treat the config reader's `models-reviews` validate response only as validator-availability metadata. Directly affected design notes reflect the implemented behavior. Record exact commands and elapsed duration in the plan log.

  **Stop/escalate when:** a required target runtime remains blocked or a deterministic check fails; do not claim whole-plan completion or replace a missing runtime check with a live model call.

  </details>
