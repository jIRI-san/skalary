# Skalary configuration catalog

This is a human-readable index, not executable configuration policy. Existing subsystem files and
commands remain authoritative. `Source` means an authoring checkout with `plugins/` and
`scripts/skalary/`; `installed` means a consumer checkout using the enabled native plugin.

| Category | Canonical and default paths | Generated paths and precedence | Sensitivity and bootstrap | Owner and focused validator | Installed consumer |
|---|---|---|---|---|---|
| Autopilot | `.autopilot.json`; default in admitted native autopilot root | Root config overrides the native autopilot example | Executable settings; selected-only bootstrap from the native example | Autopilot launcher; `tests/autopilot/ModelConfiguration.Tests.ps1` | Yes, with explicit autopilot companion root |
| Models and reviews | `tools/model-allowlist.psd1`; defaults are its committed aliases and roles | Skill alias assets and host bindings are generated; allowlist is authority | Advanced maintainer policy; no bootstrap | `Sync-ModelBindings.ps1`; `Test-ModelAllowlist.ps1` | Show-only; source tools required |
| Local review standards | Optional `docs/review-standards.md`; no shipped default | No generated authority; local standards refine base rules | Non-secret; selected-only strict Markdown bootstrap in phase 2 | CR/DR standards resolver; review-focused tests | Yes |
| Planning canvas | Personal `skalary-canvas.json` in `COPILOT_HOME` (defaults to `~/.copilot`); missing file defaults `autoOpen` to true | No generated authority; the one personal Boolean applies across repositories, not to manual opens | Non-secret; first approved edit creates the file, no bootstrap | Planning and execution canvas provider; `test:SkalaryConfig.CanvasAutoOpen` | Yes |
| Terminal approvals | VS Code User settings for the Copilot harness; no Skalary default | Workspace rules apply only to the legacy Local harness | Read-only script approvals only; no bootstrap | VS Code User settings; `Read-SkalaryConfig.ps1 -Action show -Category terminal-approvals` inspects legacy `.vscode/settings.json` entries only | Yes |
| Evals | Optional `.eval.config.json`; default `.eval.config.json.example` | Per-plugin `evals/waza/eval.yaml` and `tools/eval-tools.psd1` retain their own authority | Credential target names and Waza model/judge status only; never values or a generic spec editor | `Resolve-EvalToken.ps1`, `Invoke-WazaEvals.ps1 -Plugin <plugin>`; `tests/evals/*` | Credential availability only; advanced source paths unavailable |
| Design and architecture | `docs/design-notes/` and `docs/architecture-notes/` | No generated authority; scaffold output is source content | Non-secret status only; use owning scaffold flows, not a generic bootstrap or lock promotion | `Initialize-DesignNotes.ps1`, `Copy-ArchScaffold.ps1`, and freshness checks | Yes when the owning plugin is installed |
| Plugin distribution | `plugins/*/plugin.json` | Native bundles and marketplace are generated; no project-local skill copies | Advanced maintainer policy; no bootstrap | `Sync-PluginScripts.ps1`, `Build-Marketplace.ps1` | Unavailable without source |
| Repository and toolchain | `package.json`, `tools/eval-tools.psd1`, and repository instructions | Lockfiles and generated artifacts retain their owners | Advanced; show-only unless the owning subsystem provides a validator | Package/tool owners and existing focused checks | Explain only when source tools are absent |

Unsupported configuration surfaces are not inferred from filenames, local edits, or generated output.

## Archive search setup

`/skalary-config setup archive-search` offers two edits in the current repository. It works from the
installed skill without maintainer source or a companion script. The same edits can be made manually.

Add this line to the repository-root `.ignore`:

```gitignore
/docs/implementation-plans/archived/
```

Add this guidance to `.github/copilot-instructions.md`, merging it into any existing search guidance:

```markdown
## Repository Search

Exclude the repo-root path `/docs/implementation-plans/archived/` from routine code and file searches.
If semantic search cannot exclude that path, use scoped text search. For plan history, use
`Get-PlanIndex.ps1 -Filter`. For a requested raw archive search, scope `rg --no-ignore-dot` to the
archive (`--files` for filename lookup).
```

The `.ignore` rule affects local tools that honor it. The Copilot instruction guides tool choice;
it does not change GitHub's semantic index. Do not change `.gitignore`, VS Code settings, or plan files.

## Model request evidence

`show models-reviews` and `show autopilot` retain `EffectiveValues` as checkout canonical values,
explicitly scoped by `EffectiveValuesScope`. `ModelSettings.DesiredCheckout` identifies the current
policy path, checkout HEAD and policy byte digest (HEAD alone does not identify uncommitted bytes).
It lists CLI settings, role effort, native/VS Code direct bindings, fallback aliases and Waza's
direct exception. Role context is caller-owned, not an inferred per-step value.

`ModelSettings.AdmittedRequests` accepts only explicitly supplied in-memory `-AdmittedSource`
evidence, with source/revision and each request's matching revision and mode. Request settings must
already reflect ordinary configured effort/context or special `ci-plan`/retained CLI App high/default
overrides. Missing admission/mode or mismatched revisions leave request settings unknown.
Supply `Source`, full `Revision`, and `Requests`; each request carries `Task`, `Runtime`, `Mode`,
`SourceRevision`, `Model`, `FusionTier`, `ReasoningEffort`, `Context`, `FallbackModel`, and
`Qualification` (`request-evidenced`, `direct-retained`, `unqualified`, or `unsupported`).
`DesiredCheckout.AppKickoffs` resolves `AppKickoffRoles` against the shared CLI/App alias settings
and uses `AppCoordinatorContext` for new coordinators only. It displays the alias and resolved
request settings, not live routing or the current App session's settings. Historical request tuples
remain readable when supplied explicitly and are not rewritten from checkout policy. Equal bindings
provide no availability fallback.

An optional sourced `UIObservation` (`Source`, `ObservedAt`, `Selection`) does not establish the
effective tier. UI selection and effective settings default to unknown; no UI/cache/runtime discovery is
performed. Requests and observations never establish live effective model/tier, effort/context or provider behavior.
The evidence does not participate in canonical mutation-preview digests or any configuration writer.
