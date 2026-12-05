# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Confirmed with the child plan. Binding behavior is in Requirements and Decisions.
-->

## Outcome and proposed behavior

- Keep `tools/model-allowlist.psd1` as the single policy authority. Extend its existing host-aware bindings to express the confirmed Fusion tier separately from reasoning effort. Low aliases select Fusion Standard; mid/high aliases select Fusion High.
- Preserve the existing Routine medium and Standard/Deep/Independent high reasoning-effort assignments and current context settings. Leave VS Code agent effort settings untouched, including fields already absent; do not infer Fusion's effective per-step effort. Do not equate Fusion tier with model reasoning effort.
- Keep `.autopilot.json` as the ordinary Autopilot launcher configuration. Its stable role alias resolves through the admitted native policy to the CLI selection and Fusion tier; the launcher retains its configured reasoning effort and context. Qualify whole-container and retained App modes separately, preserving their existing high-effort/default-context overrides.
- Qualify the exact host task requests used by native `/cip`, `/ci`, `/cr`, and `/dr` before changing the aliases they consume. Update their dispatch guidance only for qualified paths.
- Update VS Code and App worker settings only where the exact host configuration supports the confirmed Fusion tier. The user's screenshots confirm visible UI availability, but do not by themselves prove an agent-frontmatter or session-creation API contract.
- Keep Waza on its current direct `gpt-6.1-sol` binding. The shared policy/generator must preserve that exception until epic child 5 migrates Waza to Vally and confirms Fusion there.
- Extend the existing read-only configuration view to distinguish desired checkout policy from the actual admitted runtime selection after mode overrides. Show model, Fusion tier (or direct model), reasoning effort, context, fallback, and source/revision when supported by evidence; report effective values as unknown otherwise.

## Components and boundaries

- **Policy owner:** `tools/model-allowlist.psd1` retains the six public aliases, task roles, host mapping, and fallback relationship. Exact field names remain implementation detail, but a mapping must represent a Fusion selection plus tier without overloading the existing reasoning-effort field.
- **Generated consumers:** `scripts/skalary/Sync-ModelBindings.ps1` updates only declared generated assets and eval bindings. Waza's direct model remains an explicit policy-owned value rather than inheriting the interactive Fusion tier.
- **Autopilot:** ordinary configured launches use `.autopilot.json` and the admitted native alias policy. Whole-container `ci-plan` and retained App phase/finalization modes have separate entrypoints and high-effort/default-context overrides; qualify and update each without applying ordinary launcher values to those modes or changing their admission rules. A documented CLI invocation uses `--model fusion --fusion-tier standard|high`; verify the installed CLI's exact flags before changing a launcher.
- **Native task dispatch:** `/cip`, `/ci`, `/cr`, and `/dr` resolve stable aliases before delegating. Qualify each host's actual task request shape and independently preserved effort/context; do not assume generated policy parity proves that a host can receive a Fusion tier.
- **VS Code and App `/ci`:** preserve their own host contracts. Verify the supported model and tier representation for committed agent files and App-created worker sessions before replacing explicit model pins. The proposed unversioned VS Code IDs are `auto` for low and `hydrafusion` for mid/high; agent effort settings and context behavior remain untouched.
- **Configuration view:** reuse `Read-SkalaryConfig.ps1` and its existing `models-reviews`/`autopilot` categories. Use explicitly supplied admitted-source evidence where available, including mode overrides; otherwise label runtime values unknown. Do not discover or cache a second authority.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Caller:** an operator inspecting Skalary configuration or launching a task role.
- **Owner and shape:** the existing model policy maps each alias to a host selection and optional Fusion tier; role reasoning effort remains separate. A native task caller supplies its role and host to the existing dispatch path, which selects the qualified model/tier and preserves effort/context. A VS Code Fusion custom agent keeps its existing effort settings, including an absent field. The config view labels desired checkout and admitted runtime values separately by task/runtime.
- **Success:** a Routine CLI task resolves to Fusion Standard while retaining medium reasoning effort; a Standard or Deep task resolves to Fusion High while retaining its current effort. The configuration view exposes the effective selection and Waza's direct-model exception.
- **Failure:** a runtime cannot represent the confirmed Fusion tier or its applicable effort/context behavior. The owner stops before changing that binding, reports the unsupported contract, and does not fall back silently to a direct model. If the admitted runtime cannot be established, the view reports its effective settings as unknown rather than presenting checkout settings as effective.
- **VS Code behavior:** when a VS Code agent can select its confirmed Fusion tier, its agent definition retains existing reasoning-effort settings and context behavior. If the tier cannot be selected, leave the binding unchanged; a model name or effort setting alone does not qualify the tier.
- **Divergent revisions:** if checkout policy selects Fusion but the admitted publisher still selects Sol, the view shows each with its source/revision and the runtime's mode overrides; it does not call the checkout value effective.
- **Acceptance:** `REQ-1` binds the alias/tier mapping, `REQ-2` binds native dispatch and mode-specific compatibility, `REQ-3` binds source-qualified configuration visibility, and `REQ-4` binds unsupported-route stops.
- **Complexity hidden by owner:** host-specific selection syntax, generated alias assets, CLI argument translation, and Waza's temporary direct-model exception. The caller sees the effective selection, not the translation machinery.

## Program flow

```mermaid
flowchart TD
    A[Task role and runtime] --> B[Canonical model policy]
    B --> C{Consumer}
    C -->|CLI / Autopilot mode| D[Qualified model and tier with mode settings]
    C -->|Native task / VS Code / App| E[Qualified host-specific request]
    C -->|Waza eval| F[Direct model binding retained]
    B --> G[Read-only effective settings]
```

## Tradeoffs and open choices

- A shared policy avoids duplicated defaults, but each host still requires explicit syntax and support qualification.
- The CLI exposes Fusion through `--model fusion --fusion-tier ...`; do not assume the same field names work in VS Code agent frontmatter or App worker creation.
- A host's native task API can have a different model/tier contract from its CLI or App session API. Qualify each dispatch path before changing its consumed binding.
- Fusion availability can vary with account/organization policy. The operator confirms Standard and High are available and Max is inactive; per-runtime API support still requires proof.
- The Copilot App UI exposes Fusion, but the current `create_session` contract lists concrete model IDs and Auto tiers rather than a Fusion model/tier selection. Verify whether `/ci` workers use another supported pathway; do not map generic Auto tiers, including `hydrafusion`, to Fusion Standard/High without explicit evidence.
- The Waza policy currently derives eval model names from shared aliases. Preserving its direct-model behavior may require a Waza-specific binding in the existing policy/generator; keep this local and temporary rather than adding a second settings system.
- The checkout and admitted publisher may be at different revisions. Reporting the checkout's desired value as the runtime's effective value would be misleading; unavailable admission evidence is reported as unknown.
- No paid model invocation is needed for deterministic mapping tests. If an end-to-end live call is necessary, require explicit operator approval and explain any validation time exceeding the agreed budget.

## Optional call stacks

The Mermaid flow is sufficient.
