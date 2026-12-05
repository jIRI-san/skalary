# Scoped execution decisions

## 1.3 / 3.2 — App worker routing (DEC-4, REQ-2, REQ-4)

The App 1.6.2 `create_session` kickoff contract exposes concrete `model` IDs and
`auto_tier` for `model: "auto"`. Its Local picker tier `hydrafusion` (High) does
not document an exact Fusion Standard and High mapping. `reasoning_effort` and
`context_tier` are separate fields, but do not supply the missing tier mapping.
`AppCi.Tests.ps1` checks the current explicit worker pin, not live Fusion support.

Leave the worker binding on `gpt-6.1-sol`, high effort, default context. Do not
substitute Auto. Keep 1.3 and 3.2 unchecked for scoped `/cip` reconfirmation;
4.2 remains gated by its declared prerequisites. This does not block independent
qualification or authorize a different model.

## 1.1 / 2.1 / 2.2 - Native dispatch and isolated runtimes (DEC-4, REQ-2, REQ-4)

The qualification worker returned operator action 42. Standalone CLI 1.0.122-1
parses explicit Fusion Standard/High requests with separate effort/context.
That does not qualify the App-hosted native task API: it has no explicit
Standard/High pair or tier argument. The actual container and Sandbox
executables were not observed; host parser support does not qualify them.

Preserve every binding and keep 1.1 unchecked. Its dependent steps cannot
start under the current criteria. Evidence is retained at worker commit
`f815b726d5260592a69dd2376c4d7212cf06abc2`, in
`assets/qualification-cli-native-autopilot.md`, on
`jiri-san-cli-routing-qualification`. The coordinator inspected its exact
dispatch parent and evidence-only diff; this is not accepted implementation.

## 1.2 / 3.1 - VS Code agent routing (DEC-4, REQ-2, REQ-4)

The qualification worker returned operator action 42. VS Code 1.149.0 agent
schemas expose model and reasoning effort separately, but no Fusion-tier or
agent context-size field. An exact tier-specific model identifier and its
effort/context semantics were not established. Session-level Fusion settings
do not establish an agent-frontmatter mapping.

Preserve existing agent bindings; keep 1.2 and 3.1 unchecked. Evidence is
retained at worker commit `8487f57ea1c3c51f6cb0ef889af8d67eb0d8510f`, in
`assets/qualification-vscode.md`, on `jiri-san-vscode-routing-qualification`.
The coordinator inspected its exact dispatch parent and evidence-only diff;
this is not accepted implementation.

All three qualification routes now have scoped stops. No implementation
slice is admitted by the current dependency graph. Return only the affected
promises for scoped `/cip` reconfirmation, or obtain new exact host evidence.
Neither these records nor standalone CLI parser support authorizes a partial
rollout, criteria changes, native-source replacement, or publication.
