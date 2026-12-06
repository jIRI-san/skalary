# Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Binding behavior is in Requirements and Decisions and takes effect through the child plan's
normal confirmation.
-->

## Outcome and proposed behavior

- Keep `tools/model-allowlist.psd1` as the single policy authority. Extend its existing host-aware bindings to express the confirmed Fusion tier separately from reasoning effort on qualified programmatic paths. Low aliases select Fusion Standard; mid/high aliases select Fusion High.
- Preserve the existing Routine medium and Standard/Deep/Independent high reasoning-effort assignments and current context settings. Preserve VS Code agent model, effort, and context fields, including fields already absent, unless exact host support for a change is independently established and approved effort/context behavior is preserved; do not infer Fusion's effective per-step effort. Do not equate Fusion tier with model reasoning effort.
- Keep `.autopilot.json` as the ordinary Autopilot launcher configuration. Its stable role alias resolves through the admitted native policy to the CLI selection and Fusion tier; the launcher retains its configured reasoning effort and context. Qualify whole-container and retained App modes separately, preserving their existing high-effort/default-context overrides.
- Qualify the exact host task requests used by native `/cip`, `/ci`, `/cr`, and `/dr` before changing the aliases they consume. Update their dispatch guidance only for qualified paths.
- Provide best-effort VS Code-facing agent/skill and operator instructions for Standard on low work and High on mid/high work; offer manual Copilot UI selection as a fallback. Do not claim instructions or UI selection automatically reach agents, survive delegation, or make the host fail closed. Update App worker settings only where the exact session-creation contract supports the confirmed tier.
- Keep Waza on its current direct `gpt-6.1-sol` binding. The shared policy/generator must preserve that exception until epic child 5 migrates Waza to Vally and confirms Fusion there.
- Extend the existing read-only configuration view to distinguish desired checkout policy from the actual admitted runtime selection after mode overrides. Show model, Fusion tier (or direct model), reasoning effort, context, fallback, and source/revision when supported by evidence; report effective values as unknown otherwise.

## Components and boundaries

- **Policy owner:** `tools/model-allowlist.psd1` retains the six public aliases, task roles, host mapping, and fallback relationship. Exact field names remain implementation detail, but a programmatic mapping must represent a Fusion selection plus tier without overloading the existing reasoning-effort field. VS Code's best-effort instructions do not establish an automatic agent binding.
- **Generated consumers:** `scripts/skalary/Sync-ModelBindings.ps1` updates only declared generated assets and eval bindings. Waza's direct model remains an explicit policy-owned value rather than inheriting the interactive Fusion tier.
- **Autopilot:** ordinary configured launches use `.autopilot.json` and the admitted native alias policy. Whole-container `ci-plan` and retained App phase/finalization modes have separate entrypoints and high-effort/default-context overrides; qualify and update each without applying ordinary launcher values to those modes or changing their admission rules. A documented CLI invocation uses `--model fusion --fusion-tier standard|high`; verify the installed CLI's exact flags before changing a launcher.
- **Native task dispatch:** `/cip`, `/ci`, `/cr`, and `/dr` resolve stable aliases before delegating. Qualify each host's actual task request shape and independently preserved effort/context; do not assume generated policy parity proves that a host can receive a Fusion tier.
- **VS Code instructions and Copilot UI:** agent/skill and operator guidance specify the role-based tier; the operator can select it manually as a fallback. Preserve existing agent model, effort, and context fields, including absent fields, unless the exact relevant host support for a change is independently established and approved effort/context behavior is preserved. A visible selection is an observation, not proof of effective tier; an explicit agent model could still take precedence. The operator accepts that per-agent routing, delegated inheritance, and provider fallback may require a later fix.
- **App `/ci`:** verify the supported model and tier representation for App-created worker sessions before replacing explicit model pins. Do not translate generic Auto tiers into Fusion tiers.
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
- **Owner and shape:** the existing model policy maps each qualified programmatic alias to a host selection and optional Fusion tier; role reasoning effort remains separate. A native task caller supplies its role and host to the existing dispatch path, which selects the qualified model/tier and preserves effort/context. VS Code-facing instructions specify the intended tier and offer manual UI selection as a fallback; no unqualified agent binding is added. The config view labels desired checkout and admitted runtime values separately by task/runtime.
- **Success:** a Routine CLI task resolves to Fusion Standard while retaining medium reasoning effort; a Standard or Deep task resolves to Fusion High while retaining its current effort. VS Code instructions state the same mapping, focused checks confirm instruction/config consistency and field preservation, and an operator can use manual selection if needed. This does not prove what a custom or delegated agent uses. The configuration view exposes evidenced selections and Waza's direct-model exception.
- **Failure:** a programmatic runtime cannot represent the confirmed Fusion tier or its applicable effort/context behavior. The owner stops before changing that binding, reports the unsupported contract, and does not fall back silently to a direct model. In VS Code, an unavailable or overridden selection may not fail closed; the operator accepts that risk and a later fix without blocking the instruction/test outcome. If the admitted runtime cannot be established, the view reports its effective settings as unknown rather than presenting checkout settings as effective.
- **VS Code behavior:** the caller may observe a UI selection, but an existing agent model field, provider behavior, or delegation may prevent that selection from establishing the effective tier. Preserve agent model, effort, and context fields unless a supported change is independently established and approved effort/context behavior is preserved; report the effective tier as unknown without runtime evidence.
- **Divergent revisions:** if checkout policy selects Fusion but the admitted publisher still selects Sol, the view shows each with its source/revision and the runtime's mode overrides; it does not call the checkout value effective.
- **Acceptance:** `REQ-1` binds the alias/tier mapping, `REQ-2` binds native dispatch and mode-specific compatibility, `REQ-3` binds source-qualified configuration visibility, and `REQ-4` binds unsupported-route stops.
- **Complexity hidden by owner:** host-specific programmatic selection syntax, generated alias assets, CLI argument translation, and Waza's temporary direct-model exception. The caller sees an effective selection only when evidence supports it.

## Program flow

```mermaid
flowchart TD
    A[Task role and runtime] --> B[Canonical model policy]
    B --> C{Consumer}
    C -->|CLI / Autopilot mode| D[Qualified model and tier with mode settings]
    C -->|Native task / App| E[Qualified host-specific request]
    C -->|VS Code| H[Best-effort tier instructions and manual UI fallback]
    H --> I[Effective tier unknown without runtime evidence]
    C -->|Waza eval| F[Direct model binding retained]
    B --> G[Read-only effective settings]
```

## Tradeoffs and open choices

- A shared policy avoids duplicated defaults, but each host still requires explicit syntax and support qualification.
- The CLI exposes Fusion through `--model fusion --fusion-tier ...`; do not assume the same field names work in VS Code agent frontmatter or App worker creation.
- A host's native task API can have a different model/tier contract from its CLI or App session API. Qualify each dispatch path before changing its consumed binding.
- Fusion availability can vary with account/organization policy. The operator confirms Standard and High are available and Max is inactive; per-runtime API support still requires proof.
- VS Code instructions and a manual fallback avoid an unqualified frontmatter mapping, but do not guarantee that agents use the intended tier or fail closed. The operator accepts possible misbehavior and a later fix; the prior `auto`/`hydrafusion` proposal is not applied without independently established support.
- The current VS Code alias bindings name `GPT-6.1 Sol (copilot)`. An unchanged explicit binding can continue to select a direct model despite the tier instructions or UI selection; the guidance does not override it without independently established support.
- The Copilot App UI exposes Fusion, but the current `create_session` contract lists concrete model IDs and Auto tiers rather than a Fusion model/tier selection. Verify whether `/ci` workers use another supported pathway; do not map generic Auto tiers, including `hydrafusion`, to Fusion Standard/High without explicit evidence.
- The Waza policy currently derives eval model names from shared aliases. Preserving its direct-model behavior may require a Waza-specific binding in the existing policy/generator; keep this local and temporary rather than adding a second settings system.
- The checkout and admitted publisher may be at different revisions. Reporting the checkout's desired value as the runtime's effective value would be misleading; unavailable admission evidence is reported as unknown.
- No paid model invocation is needed for deterministic mapping tests. If an end-to-end live call is necessary, require explicit operator approval and explain any validation time exceeding the agreed budget.

## Optional call stacks

The Mermaid flow is sufficient.
