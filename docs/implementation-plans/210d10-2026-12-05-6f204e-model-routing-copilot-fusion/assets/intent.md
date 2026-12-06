# Intent

<!-- Captured during the /cip interview. -->

## Goal

Make Skalary's shared model policy select Copilot Fusion Standard for low-effort work and Fusion High for mid/high-effort work on qualified programmatic routes, while keeping Fusion tier, reasoning effort, context, and fallback behavior distinct and visible. For VS Code, provide best-effort tier instructions and a manual UI fallback without claiming an effective runtime tier.

## Desired outcome

- The six low/mid/high aliases map to the operator-confirmed Fusion tiers on qualified programmatic paths, including native skill dispatch, Copilot CLI, Autopilot, and Copilot App execution paths. VS Code-facing instructions specify Standard for low work and High for mid/high work, with manual Copilot UI selection as a fallback when needed.
- Model policy remains in `tools/model-allowlist.psd1`; launcher-specific settings remain in `.autopilot.json`.
- Existing reasoning-effort and context settings remain unchanged where their runtime supports them independently. Preserve VS Code agent model, reasoning-effort, and context fields, including absent fields, unless the exact relevant host support for a change is independently established and the change preserves the approved effort/context behavior; no such change is required to complete the VS Code instructions. Do not infer Fusion's per-step effort.
- The configuration view distinguishes desired checkout policy from the actual admitted runtime selection, including mode-specific overrides. It shows model, Fusion tier, reasoning effort, context, and actual fallback by task/runtime when supported by evidence; otherwise the effective value is unknown.
- Waza continues using its current direct-model bindings in this child. Epic child 5 owns migrating Waza to Vally and evaluating Fusion for those evals.

### Selected operator wording and confirmed interpretation

- Source/date: Operator notes “Skalary workflow follow-ups,” December 3–4, 2026; confirmations on December 5, 2026.
- Operator wording: “Desired default: Copilot Fusion. Map Skalary's low, mid, and high model tiers to Fusion Standard and High. Verify the tier names and support on each host and runtime, including Autopilot, before changing defaults. Keep this mapping separate from reasoning effort.”
- Additional operator wording: “we will use standard for low effort work, then high for mid and high level of work”
- Scoped operator wording, December 5, 2026: “i guess we will leave reasoning efforrt unset and will update the requirements for vscode”; “if it cannot be done, it cannot be done”.
- Later operator wording: “these are the names to be used in model, the effort is then automatic, so we can use these based on the model level we need. we will leave reasoning effrot untouched. this is for vscode.”; “i think we should leave out the @1.0 versions out of names”.
- Clarification, December 5, 2026: “setting in the .md file leaves the version out, the version is displayed also for othe models and we do not use that”.
- Earlier confirmed VS Code interpretation: Use the unversioned model IDs `auto` for low and `hydrafusion` for mid/high only after qualifying their exact host behavior. Leave existing reasoning-effort settings and context behavior untouched, including already-absent fields; do not infer effective per-step effort. If the mapping cannot be qualified, leave that binding unchanged rather than guessing.
- Earlier confirmed interpretation: Map every applicable low alias to Fusion Standard and every applicable mid/high alias to Fusion High. Do not use Fusion Max. Keep reasoning-effort values independent from the Fusion tier. Preserve direct Waza model bindings until epic child 5 migrates evals to Vally and confirms Fusion support there.
- Earlier scoped operator wording, relayed by the coordinator: “we do 1”, selecting **Use operator-managed Fusion in VS Code**.
- Later operator direction, relayed by the coordinator: Accept best-effort VS Code behavior and the risk of returning to fix misbehavior. Finish Fusion tier instructions and focused tests, with manual selection as a practical fallback, rather than prolonging VS Code qualification.
- Proposed scoped interpretation, pending confirmation at draft time: Provide VS Code-facing instructions for Standard on low work and High on mid/high work; manual Copilot UI selection is a fallback, not a prerequisite. Preserve existing agent model, reasoning-effort, and context fields, including absent fields, unless exact host support for a change is independently established and approved effort/context behavior is preserved. Do not add an unqualified machine binding. The operator accepts unknown effective tier, delegated inheritance, and provider fallback as VS Code risks, not completion blockers; a UI selection or `model: auto` alone is not runtime evidence. Skalary does not silently substitute models. This supersedes only the earlier VS Code programmatic-agent and manual-only proposals if reconfirmed; other runtimes and native task requests retain their existing requirements.
- Scope/exception: The operator reports Fusion Standard and High are visible in the Copilot App, VS Code, and CLI; Max is inactive. A coordinator-reported VS Code screenshot shows the Copilot harness and a separate Fusion control with Standard selected and High available. This is visible UI evidence, not proof of effective routing, inheritance, or a worker API. The prior VS Code qualification stop and evidence remain recorded; this draft does not clear them. If another target path cannot express the mapping with its applicable effort policy, stop that path and return the evidence for scoped `/cip` reconfirmation.

## Success signals

- Routine/low selects Fusion Standard; Standard/mid, Deep/high, and Independent/high select Fusion High on each qualified programmatic path. VS Code instructions specify those tiers on a best-effort basis and offer manual selection as a fallback.
- Reasoning-effort settings remain medium for Routine and high for Standard, Deep, and Independent where configured; VS Code agent model, effort, and context fields remain unchanged unless an independently supported change preserves the applicable effort/context behavior. Do not infer the effective per-step effort.
- The read-only configuration view labels checkout policy separately from admitted runtime values, reports missing runtime evidence as unknown, and distinguishes real fallback behavior from equal aliases.
- Waza's generated eval bindings remain on `gpt-6.1-sol` until epic child 5 changes the eval platform.
- Focused local checks prove qualified programmatic request shapes and VS Code instruction/config consistency and field preservation, or an independently supported change, without claiming an unobserved effective VS Code tier or running a paid model invocation.

## Non-goals

- Migrating Waza to Vally; that belongs to epic child 5.
- Selecting Fusion Max, changing role reasoning-effort settings, changing context defaults, or introducing model diversity.
- Changing an unqualified programmatic runtime or introducing a silent Skalary-controlled fallback from Fusion to a direct model. Provider fallback and per-agent inheritance for VS Code are accepted risks, not guarantees.
- Adding another model-settings file, changing historical plans, or claiming Fusion routing from screenshots alone.

### Delegated discretion and deferred choices

- Authorized choice and bounds: Reuse the existing model policy, generator, launcher, read-only configuration command, and VS Code guidance. Choose the smallest host-specific representation that preserves the confirmed programmatic tier mapping, applicable effort policy, and existing context controls. VS Code instructions and focused checks may proceed without proving automatic routing; preserve agent fields unless a supported change is independently established, and never invent a binding to satisfy the instructions. Preserve Waza's direct binding without adding a separate settings file.
- Deferred choice, owner, and resolve-or-stop condition: The implementation owner verifies the exact native task, CLI/Autopilot, App-worker, and Waza runtime contracts. If a confirmed programmatic target cannot select the mapping or preserve its applicable effort/context behavior, stop that path before changing its binding and return the evidence to the operator through scoped `/cip`. VS Code's prior qualification stop remains recorded; the accepted unknowns do not require another UI probe or live model call to complete its instructions and focused tests. Revisit VS Code behavior if it misbehaves. Waza is explicitly deferred to epic child 5.

## Definition of done

- The confirmed mapping is implemented only on qualified programmatic paths; unsupported paths remain unchanged and are surfaced without claiming success. VS Code instructions and focused checks are complete, offer a manual fallback, and do not claim unevidenced effective routing.
- Generated bindings agree with the shared policy. Config views distinguish the checkout policy from the admitted runtime; ordinary Autopilot launches preserve launcher-owned alias, effort, and context, while special modes retain their existing overrides.
- Waza remains on its current direct model, and its Vally/Fusion follow-up is recorded in epic child 5.
- Focused deterministic checks pass; any live or paid model invocation is separately approved and not inferred from static tests.
