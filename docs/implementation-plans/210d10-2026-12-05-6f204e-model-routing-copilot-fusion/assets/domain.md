# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Model alias:** one of Skalary's six stable `primary-model-*` or `secondary-model-*` names.
- **Fusion tier:** Copilot Fusion's Standard or High selection. Max is unavailable to the operator and out of scope.
- **Recommended tier:** the role-based Standard or High guidance for the operator; it is not evidence that a runtime used that tier.
- **Observed UI selection:** a tier visible in a sourced observation of the VS Code Copilot controls; it does not prove inheritance or effective routing.
- **Effective tier:** a runtime selection supported by runtime evidence. It is unknown when that evidence is absent.
- **Evidenced request shape:** exact local/public syntax plus deterministic handoff evidence. For Native/Autopilot this suffices to implement the request, not to claim live routing or qualify an unobserved executable.
- **Retained direct binding:** an existing host-specific direct request kept when its API cannot express the desired Fusion tier. It is disclosed compatibility behavior, not silent fallback or Fusion success.
- **Reasoning effort:** the separate Routine/Standard/Deep/Independent effort value already defined by the shared model policy.
- **Runtime:** the consumer that translates a task role into a host-specific model selection, including native skill delegation, VS Code agents, Copilot CLI, Autopilot execution modes, and App-created `/ci` workers.
- **Admitted runtime policy:** the policy in the explicitly admitted native publisher revision. It can differ from the desired policy in the consumer checkout.
- **Waza:** the current SDK-backed eval executor/judge path. It remains on direct model bindings until epic child 5 migrates the eval platform.

## Actors and boundaries

- The operator chooses a task role. VS Code-facing instructions specify the recommended Fusion tier and offer manual Copilot UI selection as a fallback. The effective route is inspectable only when evidence is available.
- `tools/model-allowlist.psd1` owns aliases, roles, host mappings, and fallback semantics.
- `Sync-ModelBindings.ps1` produces host-specific skill assets and Waza eval bindings.
- Ordinary Autopilot launches read `.autopilot.json` and resolve its alias from the admitted native publisher. Whole-container and retained App modes have separate model, effort, and context ownership.
- Native `/cip`, `/ci`, `/cr`, and `/dr` delegation uses exact host task shapes separately from CLI flags and agent frontmatter, retaining current direct bindings when no tier request exists. Missing live qualification alone does not block Native/Autopilot work.
- Local App `/ci` workers use an App-specific, fixed High request independent of the shared CLI alias; the explicit effort/context fields are best-effort under DEC-6. VS Code agent model, effort, and context fields remain unchanged unless exact support for a change is independently established and approved effort/context behavior is preserved; no automatic per-agent tier selection or inheritance is claimed.
- `Read-SkalaryConfig.ps1` is the existing read-only configuration surface for model/review policy and Autopilot settings.

## Interfaces and ownership

- Keep the model policy in `tools/model-allowlist.psd1`; do not add another settings file.
- Keep launcher-specific model alias, reasoning effort, and context in `.autopilot.json`.
- Use `Sync-ModelBindings.ps1` for generated consumers; do not edit generated model alias assets independently.
- Keep Waza's direct model mapping under the shared policy owner while it remains an active consumer. Epic child 5 owns its Vally/Fusion migration.
- A changed Native/Autopilot binding states the evidenced request and remaining unknowns; do not infer one API's syntax from another or claim unobserved executable support. Local App worker request evidence under DEC-6 does not establish effective tier, effort or context. VS Code's best-effort instructions are not a new programmatic binding.

## Invariants

- Fusion tier does not replace reasoning effort or context.
- Desired low maps to Fusion Standard and mid/high maps to Fusion High. Secondary aliases follow their matching primary tier. Native/Autopilot emits evidenced requests or retains disclosed direct bindings; local App `/ci` workers request High only. VS Code instructions specify the same tiers and offer manual selection as a fallback.
- Skalary does not select Fusion Max, and the VS Code guidance does not recommend it.
- Waza remains bound to its current direct model until the eval migration child changes it.
- Equal aliases are not availability fallbacks. Skalary does not silently substitute a direct model when Fusion fails; explicit retention of an unexpressible binding is separate. VS Code and Native/Autopilot provider behavior remains unknown without runtime evidence.
- Checkout policy is not proof of an admitted runtime's effective selection; unavailable runtime evidence remains unknown.
