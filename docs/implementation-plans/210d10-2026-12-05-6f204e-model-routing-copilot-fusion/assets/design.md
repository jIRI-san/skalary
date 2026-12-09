# Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Binding behavior is in Requirements and Decisions and takes effect through the child plan's
normal confirmation.
-->

## Outcome and proposed behavior

- Keep `tools/model-allowlist.psd1` as the single policy authority. Express desired Fusion Standard for low aliases and High for mid/high separately from reasoning effort. Native/Autopilot consumers emit evidenced request shapes; if no exact request can express the tier, retain and disclose the existing direct binding rather than inventing syntax.
- Preserve the existing Routine medium and Standard/Deep/Independent high reasoning-effort assignments and current context settings. Preserve VS Code agent model, effort, and context fields, including fields already absent, unless exact host support for a change is independently established and approved effort/context behavior is preserved; do not infer Fusion's effective per-step effort. Do not equate Fusion tier with model reasoning effort.
- Keep `.autopilot.json` as the ordinary Autopilot launcher configuration. Its stable role alias resolves through the admitted native policy to the CLI request; the launcher retains configured reasoning effort/context. Deterministically check whole-container and retained App launcher requests separately, preserving high-effort/default-context overrides and all admission guards. Missing live/container/Sandbox qualification is accepted, not erased or replaced by a mock success.
- Inspect exact native `/cip`, `/ci`, `/cr`, and `/dr` task request contracts independently of the CLI. Where no explicit tier request exists, keep the current direct binding and explain the limitation. CLI-only IDs/flags must not leak into a native task or App session request through a shared alias.
- Provide best-effort VS Code-facing agent/skill and operator instructions for Standard on low work and High on mid/high work; offer manual Copilot UI selection as a fallback. Do not claim instructions or UI selection automatically reach agents, survive delegation, or make the host fail closed. Request High for the fixed-High local App worker route under DEC-6, without promising independent host handling of effort/context.
- Keep Waza on its current direct `gpt-6.1-sol` binding. The shared policy/generator must preserve that exception until epic child 5 migrates Waza to Vally and confirms Fusion there.
- Extend the existing read-only configuration view to distinguish desired checkout policy from the actual admitted runtime selection after mode overrides. Show model, Fusion tier (or direct model), reasoning effort, context, fallback, and source/revision when supported by evidence; report effective values as unknown otherwise.

## Components and boundaries

- **Policy owner:** `tools/model-allowlist.psd1` retains six public aliases, task roles, host mapping, and fallback relationship. Keep desired Fusion tier separate from each consumer's actual request binding and from reasoning effort. A missing native tier shape retains its existing direct model even when the CLI requests Fusion. Exact fields remain implementation detail; prefer a small explicit host mapping in the current owner, not runtime discovery or another settings system. VS Code instructions do not establish an automatic agent binding.
- **Generated consumers:** `scripts/skalary/Sync-ModelBindings.ps1` updates only declared generated assets and eval bindings. Waza's direct model remains an explicit policy-owned value rather than inheriting the interactive Fusion tier.
- **Autopilot:** ordinary launches use `.autopilot.json` and the admitted native alias policy. Whole-container `ci-plan` and retained App phase/finalization launchers have separate entrypoints and high/default overrides; check their request handoffs without changing admission. Existing exact CLI evidence supports `--model fusion --fusion-tier standard|high` with separate effort/context. It supports implementing and testing that CLI shape, not claiming an unobserved image/Sandbox executable accepts it or authorizing a launch. Preserve direct bindings where a request cannot be expressed; actual failures remain visible.
- **Native task dispatch:** stable aliases resolve to the consumer's evidenced request shape or retained direct binding. The observed App-native `task` API has no explicit Standard/High pair or tier field; retain the direct pin rather than inventing one. Missing qualification does not block documenting/testing this compatibility case. Generated parity is not proof that a host receives a Fusion tier.
- **VS Code instructions and Copilot UI:** agent/skill and operator guidance specify the role-based tier; the operator can select it manually as a fallback. Preserve existing agent model, effort, and context fields, including absent fields, unless the exact relevant host support for a change is independently established and approved effort/context behavior is preserved. A visible selection is an observation, not proof of effective tier; an explicit agent model could still take precedence. The operator accepts that per-agent routing, delegated inheritance, and provider fallback may require a later fix.
- **App `/ci`:** the local coordinator owns the kickoff request and replaces only the direct model selection with the evidenced App-specific High selector. Keep effort/context and agent explicit. Document the request at its existing owner; do not create a new role mapping or settings source.
- **Configuration view:** reuse `Read-SkalaryConfig.ps1` and its existing `models-reviews`/`autopilot` categories. Use explicitly supplied admitted-source evidence where available, including mode overrides. Distinguish VS Code's recommended tier from UI selection and effective runtime tier; label the latter two separately as unknown when the view lacks evidence. A sourced UI observation may be recorded separately; do not discover the live UI, add a settings source, or cache a second authority.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Caller:** an operator inspecting Skalary configuration or launching a task role.
- **Owner and shape:** role + consumer -> existing policy owner -> desired tier plus exact emitted request or retained direct binding, with separate effort/context and a disclosed limitation. For CLI, the local shape is `--model fusion --fusion-tier standard|high` plus the existing effort/context flags. For a native API lacking tier fields, the shape remains its existing direct `model`/effort/context request, not an invented Fusion field. VS Code guidance retains its existing boundary.
- **Success:** deterministic capture shows a Routine CLI request for Standard with medium effort, or Standard/Deep for High with current effort; ordinary launcher configuration and special-mode overrides remain distinct. An unexpressible native route still produces the existing direct request and reports that desired Fusion is not applied. Both are valid Native/Autopilot implementation outcomes; neither proves live effective routing. Accepted VS Code instructions and Waza behavior remain unchanged.
- **Failure:** an unexpressible Native/Autopilot tier keeps the current direct binding and reports the limitation without blocking independent work. An actual attempted Fusion request rejected by a runtime fails visibly without a direct-model retry. Invalid policy selections still fail deterministic validation. In VS Code, an unavailable/overridden selection may not fail closed; that accepted risk is unchanged. Missing runtime evidence makes effective values unknown in the config view, not inferred from requested or checkout values.
- **Local App worker boundary (REQ-5, DEC-6):** the `/ci` coordinator emits `create_session` kickoff `{ model: "auto", auto_tier: "hydrafusion", reasoning_effort: "high", context_tier: "default", agent: "autopilot:autopilot" }` with existing local worktree/source admission. Success is construction of that request and ordinary handling of an admitted worker, not proof of effective routing. Known request incompatibility, rejection or host-reported tier fallback stops that worker dispatch without changed fields/model/runtime. The coordinator still owns host-specific selection, lifecycle and failure handling; a caller need not supply them. Focused tests assert the exact request and stop guidance. The existing config view displays the admitted request only from matching evidence; effective values remain unknown.
- **VS Code behavior:** the caller may observe a UI selection, but an existing agent model field, provider behavior, or delegation may prevent that selection from establishing the effective tier. Preserve agent model, effort, and context fields unless a supported change is independently established and approved effort/context behavior is preserved; report the effective tier as unknown without runtime evidence.
- **Divergent revisions:** if checkout policy selects Fusion but the admitted publisher still selects Sol, the view shows each with its source/revision and the runtime's mode overrides; it does not call the checkout value effective.
- **Acceptance:** `REQ-1` binds desired alias/tier mapping and exact request/retention behavior; `REQ-2` binds effort/context, mode compatibility and separate App-worker qualification; `REQ-3` keeps effective values source-qualified; `REQ-4` binds visible limitations/failures and unchanged admission boundaries. `DEC-4` removes Native/Autopilot missing qualification alone as a blocker, not as an unknown.
- **Complexity hidden by owner:** host-specific programmatic selection syntax, generated alias assets, CLI argument translation, and Waza's temporary direct-model exception. The caller sees an effective selection only when evidence supports it.

## Program flow

```mermaid
flowchart TD
    A[Task role and runtime] --> B[Canonical model policy]
    B --> C{Consumer}
    C -->|CLI / Autopilot / native task| D[Evidenced tier request or disclosed direct retention]
    D --> I[Effective tier unknown without runtime evidence]
    C -->|Local App-created worker| E[Evidenced High request with best-effort effort/context]
    E --> I
    C -->|VS Code| H[Best-effort tier instructions and manual UI fallback]
    H --> I[Effective tier unknown without runtime evidence]
    C -->|Waza eval| F[Direct model binding retained]
    B --> G[Read-only effective settings]
```

## Tradeoffs and open choices

- A shared policy avoids duplicated defaults. Native/Autopilot needs exact request syntax and deterministic evidence, not another live qualification gate. Direct retention can leave some tasks on Sol rather than Fusion; that limitation is visible and accepted, not called routing success.
- The CLI exposes Fusion through `--model fusion --fusion-tier ...`; do not assume the same field names work in VS Code agent frontmatter or App worker creation.
- Native task, CLI, and App session APIs differ. Keep their bindings distinct; reuse the existing native request evidence, retain unsupported pins, and do not repeat a live test to prove a missing field.
- Fusion availability can vary with account/organization policy. The Native/Autopilot relaxation accepts unknown live availability, delegation and provider behavior; account/UI claims and local argument tests do not prove them. App-created-worker contract qualification remains separate.
- VS Code instructions and a manual fallback avoid an unqualified frontmatter mapping, but do not guarantee that agents use the intended tier or fail closed. The operator accepts possible misbehavior and a later fix; the prior `auto`/`hydrafusion` proposal is not applied without independently established support.
- The current VS Code alias bindings name `GPT-6.1 Sol (copilot)`. An unchanged explicit binding can continue to select a direct model despite the tier instructions or UI selection; the guidance does not override it without independently established support.
- The exact App `create_session` schema and disposable local launch evidence establish the `auto`/`hydrafusion` High selector. Neither establishes host handling of the worker's full kickoff. DEC-6 accepts that unknown for the explicit effort/context fields, not known incompatibility or silent Skalary fallback. An App Standard selector is not needed for the existing fixed High workers.
- The Waza policy currently derives eval model names from shared aliases. Preserving its direct-model behavior may require a Waza-specific binding in the existing policy/generator; keep this local and temporary rather than adding a second settings system.
- The checkout and admitted publisher may be at different revisions. Reporting the checkout's desired value as the runtime's effective value would be misleading; unavailable admission evidence is reported as unknown.
- No paid model invocation is required for this Native/Autopilot completion path. Any later live investigation requires separate approval; explain deterministic validation exceeding the agreed budget. The accepted step 1.2, old stops/journals, native source admission, and step dependencies are preserved; the new baseline needs a new admitted run, not a rewrite of old acceptance.

## Optional call stacks

The Mermaid flow is sufficient.
