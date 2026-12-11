# Skalary configuration catalog

This is a human-readable index, not executable configuration policy. Existing subsystem files and
commands remain authoritative. `Source` means an authoring checkout with `plugins/` and
`scripts/skalary/`; `installed` means a consumer checkout using the enabled native plugin.

| Category | Canonical and default paths | Generated paths and precedence | Sensitivity and bootstrap | Owner and focused validator | Installed consumer |
|---|---|---|---|---|---|
| Autopilot | `.autopilot.json`; default in admitted native autopilot root | Root config overrides the native autopilot example | Executable settings; selected-only bootstrap from the native example | Autopilot launcher; `tests/autopilot/ModelConfiguration.Tests.ps1` | Yes, with explicit autopilot companion root |
| Models and reviews | `tools/model-allowlist.psd1`; defaults are its committed aliases and roles | Skill alias assets and host bindings are generated; allowlist is authority | Advanced maintainer policy; no bootstrap | `Sync-ModelBindings.ps1`; `Test-ModelAllowlist.ps1` | Show-only; source tools required |
| Local review standards | Optional `docs/review-standards.md`; no shipped default | No generated authority; local standards refine base rules | Non-secret; selected-only strict Markdown bootstrap in phase 2 | CR/DR standards resolver; review-focused tests | Yes |
| Terminal approvals | `.vscode/settings.json` approval entries; no Skalary default | No generated authority | Read-only script approvals only; never bootstrap mutating or secret-bearing approval | VS Code workspace settings; `Read-SkalaryConfig.ps1 -Action show -Category terminal-approvals` | Yes |
| Evals | Optional `.eval.config.json`; default `.eval.config.json.example` | Per-plugin `evals/waza/eval.yaml` and `tools/eval-tools.psd1` retain their own authority | Credential target names and Waza model/judge status only; never values or a generic spec editor | `Resolve-EvalToken.ps1`, `Invoke-WazaEvals.ps1 -Plugin <plugin>`; `tests/evals/*` | Credential availability only; advanced source paths unavailable |
| Design and architecture | `docs/design-notes/` and `docs/architecture-notes/` | No generated authority; scaffold output is source content | Non-secret status only; use owning scaffold flows, not a generic bootstrap or lock promotion | `Initialize-DesignNotes.ps1`, `Copy-ArchScaffold.ps1`, and freshness checks | Yes when the owning plugin is installed |
| Plugin distribution | `plugins/*/plugin.json` | Native bundles and marketplace are generated; no project-local skill copies | Advanced maintainer policy; no bootstrap | `Sync-PluginScripts.ps1`, `Build-Marketplace.ps1` | Unavailable without source |
| Repository and toolchain | `package.json`, `tools/eval-tools.psd1`, and repository instructions | Lockfiles and generated artifacts retain their owners | Advanced; show-only unless the owning subsystem provides a validator | Package/tool owners and existing focused checks | Explain only when source tools are absent |

Unsupported configuration surfaces are not inferred from filenames, local edits, or generated output.

`show models-reviews` and `show autopilot` retain `EffectiveValues` as checkout canonical values,
explicitly scoped by `EffectiveValuesScope`. `ModelSettings.DesiredCheckout` identifies the current
policy path, checkout HEAD and policy byte digest (HEAD alone does not identify uncommitted bytes).
It lists desired task tiers, role effort, native/VS Code direct bindings, fallback aliases and Waza's
direct exception. Role context is caller-owned, not an inferred per-step value.

`ModelSettings.AdmittedRequests` accepts only explicitly supplied in-memory `-AdmittedSource`
evidence, with source/revision and each request's matching revision and mode. Request settings must
already reflect ordinary configured effort/context or special `ci-plan`/retained CLI App high/default
overrides. Missing admission/mode or mismatched revisions produce unknown request settings, not
checkout-derived effective values. Qualification and direct retention are visible; equal bindings
provide no availability fallback. Old admitted App worker requests remain direct. For the fixed local
App route only, matching `app-created-worker`/`app-worker` evidence may supply `Model = 'auto'`,
`AutoTier = 'standard'` (implementor best effort) or `'hydrafusion'` (retained High) and separate
high/default fields. This displays requested tiers, not effective tier/effort/context. Historical
Standard observations did not distinguish explicit selection from default fallback.
Bare Auto, other tier mappings, incomplete fields or another
host/mode do not establish that request. Known incompatibility, rejection or reported fallback stops
the dispatch without changed fields/model/runtime; unknown host behavior stays unknown.

VS Code recommended tiers, a sourced UI observation (when explicitly supplied), and effective tier
are separate. UI selection and effective tier default to unknown; no UI/cache/runtime discovery is
performed. Requests and observations never establish live effective model/tier, effort/context or provider behavior.
The evidence does not participate in canonical mutation-preview digests or any configuration writer.
