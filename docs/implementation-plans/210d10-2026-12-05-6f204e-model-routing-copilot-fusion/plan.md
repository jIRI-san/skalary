# 6f204e: Model routing and Copilot Fusion
<!-- plan-id: 6f204e -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:2f7fcc1719a4ad5ba53fc124437636845f9f9624cc80819463e8b9c5313f8883 -->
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
- Design — [assets/design.md](assets/design.md)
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

- [x] 1.1 Record CLI, native dispatch, and Autopilot request shapes and limits (REQ-1, REQ-2, REQ-4, RISK-1, RISK-3, RISK-4) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** reuse existing exact CLI/native evidence and inspect current source to record expressible requests, retained direct bindings, and unknown runtime behavior for every Autopilot mode. This supplies the request/retention choices needed by step 2.1 and the local invocation demonstration in step 2.2; missing live qualification is not a completion blocker.

  **Likely touchpoints:** installed CLI help, native task request contracts, `/cip`, `/ci`, `/cr`, and `/dr` dispatch guidance, and Autopilot's ordinary host/container/sandbox, whole-container `ci-plan`, and retained App phase/finalization entrypoints.

  **Constraints:** no live model invocation, UI probe, container/Sandbox launch, install, or paid validation solely to clear qualification unknowns. Inspect native task request shapes separately from CLI flags; preserve direct native bindings where no exact tier request exists. Distinguish `.autopilot.json` settings for ordinary launches from existing high-effort/default-context overrides in whole-container and retained App launchers. Do not alter source/runtime/image admission or infer support from a UI picker. App-created session workers remain separately gated in 1.3.

  **Verify:** record exact source/version provenance, evidenced model/tier request shapes, effort/context ownership, each mode's argument/environment handoff, unexpressible paths with retained bindings, and missing runtime evidence in the `/ci` plan log. Identify focused tests of emitted requests and retention without running a model; historical evidence is not live qualification or current acceptance.

  **Stop/escalate when:** work would require an invented request, changing effort/context ownership, bypassing admission, or another unapproved behavior. If a request cannot express the tier, record and retain its existing binding under DEC-4 and continue; missing qualification alone does not reopen that choice. Preserve old evidence and journal records.

  </details>
- [x] 1.2 Deliver VS Code tier instructions and focused checks (REQ-1, REQ-2, REQ-4, RISK-1, RISK-4) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** deliver the first independently usable VS Code behavior: existing agent/skill and operator guidance instructs Fusion Standard for low work and High for mid/high work, with manual Copilot UI selection as a fallback. Focused deterministic checks pass without waiting for the blocked shared-policy work.

  **Likely touchpoints:** existing VS Code-facing agent/skill guidance, `docs/operator-guide/configuration.md`, current Skalary agent declarations, focused tests under `tests/skalary`, and the plan log.

  **Constraints:** preserve agent model, effort, and context fields, including absence, unless exact host support for a change is independently established and approved effort/context behavior is preserved. Do not add an unqualified machine binding or claim instructions, a UI selection, or shared harness names prove effective routing. Make clear when an existing direct-model alias can take precedence over the instructions. The operator accepts unknown effective tier, delegated inheritance, and provider fallback; do not require another UI probe, sign-in, or model invocation solely to resolve them.

  **Verify:** focused deterministic tests compare the instructions with the existing role-to-alias levels: Routine/low recommends Standard; Standard/mid and Deep/Independent/high recommend High. Check the manual fallback, disclosure of existing direct bindings, and unchanged agent model/effort/context fields or an independently supported change. Record the sourced UI observation separately from the unknown effective tier; do not claim a live route was tested.

  **Stop/escalate when:** a focused check fails or the work requires an unqualified binding, a credential action, a paid model probe, or a change to another runtime's confirmed contract. Preserve the existing qualification stop and evidence; after scoped confirmation and separately admitted execution, the accepted VS Code unknowns alone do not block this step.

  </details>
- [ ] 1.3 Establish the best-effort App worker request (REQ-2, REQ-4, REQ-5, RISK-1, RISK-4) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** record the exact local App `/ci` worker request for Fusion High and distinguish the evidenced selector from unknown host handling of effort/context. This unblocks step 3.2's deterministic kickoff demonstration.

  **Likely touchpoints:** the exact Copilot App `/ci` worker creation contract and `plugins/continue-implementation/skills/ci/assets/app-coordinator.md`.

  **Constraints:** use the App-specific `create_session` schema and observed local `auto`/`hydrafusion` High request. Preserve explicit high effort/default context and the existing agent and admission settings in the proposed full request. Do not infer other selectors or treat the picker observation as proof of full-kickoff support. No new live invocation solely to remove accepted unknowns.

  **Verify:** record exact selector and API evidence, the proposed full worker request, omitted fields in the experiment, and the limits of available readback in the `/ci` plan log.

  **Stop/escalate when:** the exact local High selector is unavailable or the pathway is known to reject the required worker request. Unknown host handling of effort/context alone is accepted under DEC-6; do not omit fields to bypass a known incompatibility.

  </details>

## Phase 2: Update shared policy and Autopilot
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Express Fusion tiers in the canonical policy and preserve Waza bindings (REQ-1, REQ-2, REQ-4, RISK-1, RISK-2, RISK-4) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the six aliases express the desired tier mapping in the existing model-policy owner. Host-specific request bindings and native dispatch guidance agree with step 1.1's evidenced request/retention choices; Waza's eval executor/judge continue to resolve to their current direct model.

  **Likely touchpoints:** `tools/model-allowlist.psd1`, `scripts/skalary/Sync-ModelBindings.ps1`, `scripts/skalary/Test-ModelAllowlist.ps1`, generated `model-aliases.psd1` assets, `/cip`, `/ci`, `/cr`, and `/dr` dispatch guidance, and `tests/skalary/ModelAllowlist.Tests.ps1`.

  **Constraints:** low aliases express desired Fusion Standard; mid/high aliases express desired Fusion High; do not use Fusion Max. Preserve role aliases, `ReasoningEffort`, `Fallback`, and all current Waza `gpt-6.1-sol` bindings. Preserve VS Code agent model, effort, and context fields unless exact host support for a change is independently established and approved effort/context behavior is preserved. Keep native/API consumers on their existing direct binding when no exact tier request is available, even if a CLI binding changes; do not route them through a CLI-only model ID or invent a task field. App-created worker pins remain separately gated. Keep desired Fusion selection distinct from the actual host request and a concrete model name; use the existing policy/generator, not a second settings file.

  **Verify:** focused tests prove all six desired tier mappings, exact expressible native requests or unchanged direct requests with explicit limitations, role effort/context invariants, generated consumer parity, and unchanged Waza model/judge bindings. Test that CLI-only settings do not leak into native tasks or App session pins. Run the binding generator in check mode; parity alone is not dispatch or effective-routing proof.

  **Stop/escalate when:** the existing policy/generator cannot represent Fusion selection and Waza's direct exception without a parallel policy or a behavior change outside DEC-1 through DEC-5.

  </details>
- [x] 2.2 Emit evidenced Autopilot Fusion requests and retain unexpressible bindings (REQ-1, REQ-2, REQ-4, RISK-3, RISK-4) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** in the permitted local deterministic demonstration, a caller's low or mid/high alias produces the evidenced Standard or High CLI request with separate effort/context. Each Autopilot mode emits that request where expressible or retains its direct binding with an explicit limitation. Container/Sandbox live behavior remains unknown; this is not an execution grant.

  **Likely touchpoints:** `plugins/autopilot/scripts/launch.ps1`, `launch-host.ps1`, `launch-container.ps1`, `launch-sandbox.ps1`, `container-entrypoint.sh`, `ci-container-entrypoint.sh`, `prepare-env-file.ps1`, and focused Autopilot/App tests.

  **Constraints:** use the exact request-shape evidence and retention choices recorded in step 1.1; do not require live qualification of isolated executables solely to implement/test the local handoff. Ordinary configured launches retain `.autopilot.json` alias, effort, and context; whole-container `ci-plan` and retained App phase/finalization launchers retain their high-effort/default-context ownership and admission guards. App-created session workers are excluded. An unexpressible request stays on its existing direct binding with a visible limitation; an actual rejected Fusion call fails visibly without a direct-model retry.

  **Verify:** capture ordinary launcher invocations: low requests Fusion Standard and mid/high requests Fusion High, with configured effort/context separate. Check local host/container/Sandbox argument/environment propagation and whole-container/retained-App High requests with high/default overrides where expressible; check unchanged direct bindings and explicit limitations otherwise. Exercise invalid selections and visible failures without fallback. No live Copilot model call; a passed handoff check does not qualify an unobserved executable or effective tier.

  **Stop/escalate when:** a deterministic check fails, a proposed change drops/conflates tier, effort, or context, or requires an unapproved setting-format or admission change. Missing live qualification and disclosed retention alone do not block this step.

  </details>

## Phase 3: Update qualified interactive consumers

- [x] 3.1 Reconcile VS Code instructions with the shared policy (REQ-1, REQ-2, REQ-4, RISK-1, RISK-4) [after: 1.2, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** after the shared policy changes, VS Code's best-effort tier instructions and manual fallback remain consistent with the role mapping and preserve agent fields unless an independently supported change retains approved effort/context behavior.

  **Likely touchpoints:** existing VS Code-facing agent/skill and operator guidance, `tools/model-allowlist.psd1`, `scripts/skalary/Sync-ModelBindings.ps1`, and focused host-aware model tests.

  **Constraints:** preserve the existing explicit host map and validation. Do not add an unqualified per-agent tier binding, infer that instructions or UI selection apply to an agent, or claim delegation inheritance or host fail-closed enforcement.

  **Verify:** rerun the focused instruction/config consistency and host-validation checks after the shared-policy change, including unchanged VS Code agent fields or an independently supported change. No deterministic check claims the effective tier from instructions or a UI selection.

  **Stop/escalate when:** consistency requires an unqualified agent binding, changing an unrelated agent workflow, or claiming unsupported automatic routing. Accepted VS Code runtime unknowns do not themselves block this step.

  </details>
- [ ] 3.2 Apply the best-effort High request to local App `/ci` workers (REQ-1, REQ-2, REQ-4, REQ-5, RISK-1, RISK-4, RISK-5) [after: 1.3, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a local deterministic check shows that an App `/ci` coordinator requests Fusion High with separate high/default request fields and the existing worker guards. Source-qualified reporting labels the request separately from unknown effective tier, effort and context.

  **Likely touchpoints:** `plugins/continue-implementation/skills/ci/assets/app-coordinator.md`, its direct tests and distribution, the existing config view and focused tests, and the directly affected architecture/design notes.

  **Constraints:** use only the evidenced local High selector for this fixed-High route; keep exact `reasoning_effort`, `context_tier`, and the existing plugin-qualified agent, worktree, source and admission guards. Do not add a Standard mode, infer runtime values, or change native task, CLI launcher, Waza or VS Code routing.

  **Verify:** focused tests validate the exact kickoff, preserved fields, and stop/no-substitution guidance; the config view distinguishes present/absent admitted request evidence and unknown effective values. No live invocation or claim that the host honors the effort/context fields.

  **Stop/escalate when:** the contract no longer exposes the evidenced selector, a known incompatibility prevents the required kickoff, or the host reports rejection or tier fallback. Stop visibly without retrying with changed settings, model or runtime.

  </details>

## Phase 4: Expose effective routing and qualify

- [x] 4.1 Show effective model policy by task and runtime (REQ-3, REQ-4, RISK-5, RISK-6) [after: 2.1, 2.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the existing read-only configuration command distinguishes desired checkout policy from the actual admitted runtime selection after mode overrides, with source/revision and qualification status. For VS Code, distinguish recommended tier from UI selection and effective tier; label the latter two separately as unknown when the view lacks evidence.

  **Likely touchpoints:** `plugins/skalary-config/skills/skalary-config/scripts/Read-SkalaryConfig.ps1`, its existing `models-reviews`/`autopilot` views, and focused configuration tests.

  **Constraints:** use explicitly supplied admitted-source evidence; when it or mode information is unavailable, report effective values as unknown rather than inferring them from checkout policy. Do not inspect the live VS Code UI automatically or infer an effective tier from a visible selection. No automatic source discovery, cache, new settings file, or mutating configuration path. Show unsupported/unqualified routes explicitly and equal aliases as no availability fallback.

  **Verify:** focused tests cover the low/standard and mid/high tiers, role effort values, VS Code's recommendation versus unknown UI selection/effective tier, unchanged agent fields or independently supported changes without inventing per-step values, direct Waza state, and unqualified routes. In a checkout-Fusion/admitted-Sol mismatch, show both sources and the actual mode settings; when admitted evidence is missing, show unknown.

  **Stop/escalate when:** reporting an evidenced effective value would require inventing a second authority. Reporting unknown when evidence is unavailable is an allowed result.

  </details>
- [ ] 4.2 Run focused deterministic qualification (REQ-1, REQ-2, REQ-3, REQ-4, REQ-5, RISK-2, RISK-4) [after: 3.1, 3.2, 4.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** one focused local check proves the evidenced Native/Autopilot request mappings or explicit direct-binding retention, exact best-effort App worker request, preserved effort/context request fields, VS Code best-effort instructions and field preservation or an independently supported change, Waza exception, generated-file consistency, and source-qualified config output. It does not claim unobserved effective settings.

  **Likely touchpoints:** `tests/skalary/ModelAllowlist.Tests.ps1`, `tests/autopilot/ModelConfiguration.Tests.ps1`, `tests/skalary/AppCi.Tests.ps1`, focused native dispatch and configuration tests, `scripts/skalary/Sync-ModelBindings.ps1 -Check`, `scripts/skalary/Test-ModelAllowlist.ps1`, and design notes covering changed behavior.

  **Constraints:** target less than five minutes elapsed with dependencies already present; do not install packages, run broad suites, or invoke a paid model. Report measured elapsed time. If required evidence takes more than ten minutes, identify why the shorter check is insufficient before continuing.

  **Verify:** focused Pester tests pass, the generated binding check reports no drift, and `.\scripts\skalary\Test-ModelAllowlist.ps1 -RepoRoot .` reports success. Treat the config reader's `models-reviews` validate response only as validator-availability metadata. Directly affected design notes reflect the implemented behavior. Record exact commands and elapsed duration in the plan log.

  **Stop/escalate when:** a declared prerequisite remains incomplete or a deterministic check fails. Accepted App, Native/Autopilot and VS Code runtime unknowns are not additional blockers; do not replace a missing check with a live model call.

  </details>
