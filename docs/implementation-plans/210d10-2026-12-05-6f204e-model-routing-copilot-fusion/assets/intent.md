# Intent

<!-- Captured during the /cip interview. -->

## Goal

Make Skalary's shared model policy select Copilot Fusion Standard for low-effort work and Fusion High for mid/high-effort work on qualified runtimes, while keeping Fusion tier, reasoning effort, context, and fallback behavior distinct and visible.

## Desired outcome

- The six low/mid/high aliases map to the operator-confirmed Fusion tiers on supported VS Code, Copilot CLI, Autopilot, and Copilot App execution paths.
- Model policy remains in `tools/model-allowlist.psd1`; launcher-specific settings remain in `.autopilot.json`.
- Existing reasoning-effort and context settings remain unchanged where their runtime supports them independently.
- The configuration view distinguishes desired checkout policy from the actual admitted runtime selection, including mode-specific overrides. It shows model, Fusion tier, reasoning effort, context, and actual fallback by task/runtime when supported by evidence; otherwise the effective value is unknown.
- Waza continues using its current direct-model bindings in this child. Epic child 5 owns migrating Waza to Vally and evaluating Fusion for those evals.

### Selected operator wording and confirmed interpretation

- Source/date: Operator notes “Skalary workflow follow-ups,” December 3–4, 2026; confirmations on December 5, 2026.
- Operator wording: “Desired default: Copilot Fusion. Map Skalary's low, mid, and high model tiers to Fusion Standard and High. Verify the tier names and support on each host and runtime, including Autopilot, before changing defaults. Keep this mapping separate from reasoning effort.”
- Additional operator wording: “we will use standard for low effort work, then high for mid and high level of work”
- Confirmed interpretation: Map every applicable low alias to Fusion Standard and every applicable mid/high alias to Fusion High. Do not use Fusion Max. Keep reasoning-effort values independent from the Fusion tier. Preserve direct Waza model bindings until epic child 5 migrates evals to Vally and confirms Fusion support there.
- Scope/exception: User confirms Fusion Standard and High are available in the Copilot App, VS Code, and CLI; Max is inactive. The App and CLI screenshots and user's VS Code confirmation are recorded in references. This confirms visible selection, not every programmatic worker API. Do not change an App worker or VS Code agent binding until its exact host configuration is qualified. If a target path cannot express the mapping independently from reasoning effort, stop that path and return the evidence for scoped `/cip` reconfirmation.

## Success signals

- Routine/low selects Fusion Standard; Standard/mid, Deep/high, and Independent/high select Fusion High on each qualified target path.
- Reasoning effort remains medium for Routine and high for Standard, Deep, and Independent; context remains at its currently confirmed value.
- The read-only configuration view labels checkout policy separately from admitted runtime values, reports missing runtime evidence as unknown, and distinguishes real fallback behavior from equal aliases.
- Waza's generated eval bindings remain on `gpt-6.1-sol` until epic child 5 changes the eval platform.
- A focused local check proves the routing without running a paid model invocation.

## Non-goals

- Migrating Waza to Vally; that belongs to epic child 5.
- Selecting Fusion Max, changing role reasoning effort, changing context defaults, or introducing model diversity.
- Changing an unqualified runtime or silently falling back from Fusion to a direct model.
- Adding another model-settings file, changing historical plans, or claiming Fusion routing from screenshots alone.

### Delegated discretion and deferred choices

- Authorized choice and bounds: Reuse the existing model policy, generator, launcher, and read-only configuration command. Choose the smallest host-specific representation that preserves the confirmed tier mapping and existing effort/context controls. Preserve Waza's direct binding without adding a separate settings file.
- Deferred choice, owner, and resolve-or-stop condition: The implementation owner verifies the exact VS Code, CLI/Autopilot, App-worker, and Waza runtime contracts. If a confirmed target path cannot select the mapping or keep effort/context separate, stop that path before changing its binding and return the evidence to the operator through scoped `/cip`. Waza is explicitly deferred to epic child 5.

## Definition of done

- The confirmed mapping is implemented only on qualified paths; unsupported paths remain unchanged and are surfaced without claiming success.
- Generated bindings agree with the shared policy. Config views distinguish the checkout policy from the admitted runtime; ordinary Autopilot launches preserve launcher-owned alias, effort, and context, while special modes retain their existing overrides.
- Waza remains on its current direct model, and its Vally/Fusion follow-up is recorded in epic child 5.
- Focused deterministic checks pass; any live or paid model invocation is separately approved and not inferred from static tests.
