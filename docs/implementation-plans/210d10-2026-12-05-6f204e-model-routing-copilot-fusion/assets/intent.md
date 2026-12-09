# Intent

<!-- Captured during the /cip interview. -->

## Goal

Make Skalary's shared model policy request Copilot Fusion Standard for low-effort work and Fusion High for mid/high-effort work where a programmatic request can express it, while keeping Fusion tier, reasoning effort, context, and fallback behavior distinct and visible. Native/Autopilot work may proceed from deterministic request-shape evidence without live qualification; an unexpressible request retains its existing direct binding with an explicit limitation. For local App-created `/ci` workers, request Fusion High using the observed selector and keep explicit high effort/default context as best-effort request fields. For VS Code, provide best-effort tier instructions and a manual UI fallback without claiming an effective runtime tier.

## Desired outcome

- The six low/mid/high aliases express the operator-confirmed desired Fusion tiers. CLI/Autopilot and native dispatch use them where the exact request shape is evidenced; otherwise the existing host-specific direct binding is retained and disclosed, not counted as Fusion. The local App-created `/ci` worker has a fixed High target, not a new low-tier mode. VS Code-facing instructions specify Standard for low work and High for mid/high work, with manual Copilot UI selection as a fallback when needed.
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

### Native/Autopilot scoped revision, December 6, 2026

- Source: the epic coordinator relayed the user's decision to stop blocking Native/Autopilot work on missing qualification, record the risk, and continue. This is a relayed decision, not a verbatim operator quote or proof of host support.
- Proposed interpretation for final confirmation: use exact local/public contract evidence and deterministic invocation tests to implement expressible Fusion requests. Missing live model, container/Sandbox executable, effective-tier, delegation, or provider-behavior qualification alone no longer blocks Native/Autopilot implementation. No additional UI/model/paid probe is required solely to remove those unknowns.
- Retention rule: if the exact native task or launcher request cannot express the tier while preserving its effort/context ownership, retain the existing direct binding and report the limitation. Do not invent `fusion_tier`, reinterpret `hydrafusion`, or turn bare Auto into proof of Standard. This is a declared per-host compatibility exception, not a silent failure-time fallback.
- Scope: native skill task dispatch and CLI-based Autopilot modes, including host/container/Sandbox, whole-container `ci-plan`, and retained `app-phase`/`app-finalization` launchers. It does not relax App-created session-worker promises in steps 1.3/3.2. CLI-based retained App launchers and App session creation are distinct routes.
- Supersession: after confirmation, this replaces only the Native/Autopilot qualification-as-prerequisite portions of the earlier interpretations, stop conditions, and non-goals. Step 1.2's accepted VS Code work, its exact evidence and journal, all other step states/IDs/dependencies, and the App-created-worker gate remain unchanged. Historical stops remain historical records, not claims of current qualification.
- Limits: no source admission, runtime/image grant, credential/profile change, live invocation, publication, merge, or human-step approval follows from this revision. Existing execution guards still apply; actual unsupported-call failures stay visible and are not retried using a silent model substitution.

### Local App worker scoped revision, December 9, 2026

- Direct operator wording: “Allow best-effort App Fusion — recommended”.
- Interpretation for final reconfirmation: use the observed local `create_session` selector `model: "auto"`, `auto_tier: "hydrafusion"` for the existing High worker route. Keep sending `reasoning_effort: "high"` and `context_tier: "default"` separately with the existing `autopilot:autopilot` agent. The App may ignore or reject the effort/context fields with Auto/Fusion; do not claim they are honored. Report observed rejection or tier fallback as a stop, without retrying with omitted fields, another model, or another runtime.
- Supersession: replace only the earlier requirement to establish independent host handling of effort/context before changing the local App-created worker pin. The exact High request still needs App-specific evidence and focused deterministic checks. No explicit Standard selector is required for this fixed-High route. Preserve existing worker identity, source/runtime admission, worktree, and coordination boundaries; do not change native task, CLI launcher, Waza, or VS Code routing. No paid/live test or publication is authorized.

## Success signals

- Routine/low requests Fusion Standard; Standard/mid, Deep/high, and Independent/high request Fusion High on expressible Native/Autopilot paths. A deterministic check distinguishes those requests from explicitly retained direct bindings and unknown runtime outcomes. Local App-created `/ci` workers request High with the existing separate effort/context fields and disclose unknown host handling. VS Code instructions specify those tiers on a best-effort basis and offer manual selection as a fallback.
- Reasoning-effort settings remain medium for Routine and high for Standard, Deep, and Independent where configured; VS Code agent model, effort, and context fields remain unchanged unless an independently supported change preserves the applicable effort/context behavior. Do not infer the effective per-step effort.
- The read-only configuration view labels checkout policy separately from admitted runtime values, reports missing runtime evidence as unknown, and distinguishes real fallback behavior from equal aliases.
- Waza's generated eval bindings remain on `gpt-6.1-sol` until epic child 5 changes the eval platform.
- Focused local checks prove evidenced programmatic request shapes, direct-binding retention on unexpressible paths, and VS Code instruction/config consistency and field preservation, or an independently supported change. They do not prove live effective routing on any host or run a paid model invocation.

## Non-goals

- Migrating Waza to Vally; that belongs to epic child 5.
- Selecting Fusion Max, changing role reasoning-effort settings, changing context defaults, or introducing model diversity.
- Inventing an unsupported request or introducing a silent Skalary-controlled fallback from Fusion to a direct model. Native/Autopilot live qualification is not a prerequisite to implementing evidenced request shapes; unexpressible paths retain disclosed direct bindings. Provider fallback and per-agent inheritance for VS Code and Native/Autopilot are accepted unknowns, not guarantees. The App worker exception does not qualify the host's internal effort/context, a Standard selector, or any other App route.
- Adding another model-settings file, changing historical plans, or claiming Fusion routing from screenshots alone.

### Delegated discretion and deferred choices

- Authorized choice and bounds: Reuse the existing model policy, generator, launcher, read-only configuration command, and VS Code guidance. Implement evidenced Native/Autopilot request shapes with separate effort/context; retain and disclose current direct bindings where no exact shape is available. Missing live qualification alone does not block that work. VS Code instructions and focused checks may proceed without proving automatic routing; preserve agent fields unless a supported change is independently established, and never invent a binding to satisfy the instructions. Preserve Waza's direct binding without adding a separate settings file.
- Deferred choice, owner, and resolve-or-stop condition: The implementation owner records exact request evidence and unresolved runtime behavior. A necessary change beyond the declared exceptions, existing admission, or a human-only boundary stops affected work for the operator; independent admitted work continues. For the local App worker, observed rejection or tier fallback stops the affected dispatch; dropping explicit fields or substituting a model needs a separate decision. VS Code's prior qualification stop remains recorded; its accepted unknowns do not require another UI probe or live model call. Waza is explicitly deferred to epic child 5.

## Definition of done

- Native/Autopilot request shapes and local handoffs are implemented and deterministically checked where expressible; unexpressible paths remain on their existing direct bindings and are surfaced without claiming Fusion success. Missing live qualification does not prevent completion of this bounded work. The App worker kickoff is checked against the evidenced High selector with separate high/default request fields, its known limits disclosed, and observed dispatch failures handled without substitution. VS Code instructions and focused checks are complete, offer a manual fallback, and do not claim unevidenced effective routing.
- Generated bindings agree with the shared policy. Config views distinguish the checkout policy from the admitted runtime; ordinary Autopilot launches preserve launcher-owned alias, effort, and context, while special modes retain their existing overrides.
- Waza remains on its current direct model, and its Vally/Fusion follow-up is recorded in epic child 5.
- Focused deterministic checks pass; any live or paid model invocation is separately approved and not inferred from static tests.
