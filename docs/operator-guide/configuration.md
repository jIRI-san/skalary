# Configuration

## Purpose

`/skalary-config` is a read-only facade over existing Skalary configuration owners. It reports
effective values, precedence, validation availability, and a bounded preview; it is not a central
configuration store and does not replace direct subsystem commands.

## Start with discovery

Run the installed command with one supported category:

Bind `<config-root>` to the loaded native skill base and `<autopilot-root>` to the explicitly
enabled companion at the approved publisher revision. These are resource paths, not consumer
configuration paths; missing companions stop instead of reading old consumer copies.

```powershell
<config-root>\scripts\Read-SkalaryConfig.ps1 -Action show -Category autopilot -RepoRoot . -AutopilotRoot <autopilot-root>
```

The supported categories are `autopilot`, `models-reviews`, `local-review-standards`,
`terminal-approvals`, `evals`, `design-architecture`, `plugin-distribution`, and
`repository-toolchain`. `show`, `validate`, `diff`, and `preview` do not write files. Missing
source-only categories report unavailable in an installed consumer rather than guessing.

### Source-qualified model settings

For `show models-reviews` and `show autopilot`, `EffectiveValues` still contains checkout canonical
configuration; `EffectiveValuesScope` makes clear that it is not effective runtime routing.
`ModelSettings.DesiredCheckout` shows the policy path, checkout HEAD and current policy byte digest,
task tier recommendations, separate role effort, direct bindings and Waza exception.

Supply admitted request evidence explicitly as an in-memory `-AdmittedSource` hashtable, not a saved
settings file. This example records an old admitted direct request alongside a newer Fusion checkout:

```powershell
$admitted = @{
    Source = 'explicit admitted publisher evidence'
    Revision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
    Requests = @(@{
        Task = 'Routine'; Runtime = 'host'; Mode = 'ordinary'
        SourceRevision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
        Model = 'gpt-6.1-sol'; FusionTier = 'none'
        ReasoningEffort = 'medium'; Context = 'default'
        FallbackModel = 'gpt-6.1-sol'; Qualification = 'direct-retained'
    })
}
<config-root>\scripts\Read-SkalaryConfig.ps1 -Action show -Category models-reviews -RepoRoot . -AdmittedSource $admitted
```

These are example evidence values, not a live invocation or new admission. The caller supplies actual
request settings **after mode overrides**: ordinary CLI launches use configured effort/context;
`ci-plan` and retained CLI App phase/finalization use high/default. For a Fusion request, supply
`Model = 'fusion'` and explicit `FusionTier = 'standard'` or `'high'`; do not copy the checkout
recommendation into runtime evidence. Native task and old admitted App-created-worker direct requests remain
separate from CLI selection. `Qualification` accepts `request-evidenced`, `direct-retained`,
`unqualified` or `unsupported`. Missing individual fields stay unknown.

For the fixed local App worker, supply matching source/revision evidence with
`Runtime = 'app-created-worker'; Mode = 'app-worker'; Model = 'auto'; AutoTier = 'hydrafusion';
ReasoningEffort = 'high'; Context = 'default'`. Omit `FusionTier` or supply `'high'`; the literal
App selector is displayed separately from the requested High tier. Incomplete/contradictory High
requests, another host/mode or a model substitution fail visibly; no generic Auto/Standard mapping
is inferred. `FallbackModel` may be `'none'` or absent (unknown), not a direct-model retry.

Missing admission, missing mode evidence or a request revision that differs from the admitted
revision makes request settings unknown. The reader does not authenticate admission, discover
installed sources or recompute launcher overrides. Live effective model/tier, effort/context, delegation and provider
fallback remain unknown even when requested values are known. Equal model bindings are no availability
fallback. Existing `preview`/`validate`/`diff` and mutation digests are unchanged; `validate` reports
validator availability, not a completed validation.

VS Code recommendations, UI selection and effective tier are separate. UI selection defaults to unknown.
An optional `$admitted.UIObservation = @{ Source = 'operator screenshot'; ObservedAt = '2026-12-05';
Selection = 'standard' }` records a sourced observation only; effective tier remains unknown.
No UI, settings, credentials or installed cache is inspected to fill these gaps.

## Routine changes

Only `autopilot`, `local-review-standards`, and `models-reviews` support facade mutations. Create a
preview first, then apply the exact preview digest:

```powershell
<config-root>\scripts\Set-SkalaryConfig.ps1 -Action preview -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -RepoRoot . -AutopilotRoot <autopilot-root>
<config-root>\scripts\Set-SkalaryConfig.ps1 -Action apply -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -ExpectedDigest '<preview-digest>' -ProposedAction edit -RepoRoot . -AutopilotRoot <autopilot-root>
```

`cancel` makes no change. `bootstrap` previews only the selected missing file; apply it with
`-Action apply -ProposedAction bootstrap` and its preview digest. `reset -Key` restores a supported key
from its shipped default. The preview digest rejects stale inputs. Changes to executable settings require
`-AcknowledgeExecutableSettings`; `long_context` requires
`-AcknowledgeLongContextCost`.

Never give the skill credential values or arbitrary write paths. Autopilot setup guidance uses a separate shell;
after setup, run:

```powershell
<config-root>\scripts\Test-AutopilotAuth.ps1 -RepoRoot . -AutopilotRoot <autopilot-root>
```

## Direct owners remain available

`tools/model-allowlist.psd1` expresses `DesiredFusionTier`: `standard` for both low aliases,
`high` for all mid/high aliases. This is desired selection, not an effective host request.
Generated skill assets carry the same policy; no second settings owner is added.

All six model/review aliases retain direct GPT-6.1 Sol bindings: `gpt-6.1-sol` in the app/CLI and
`GPT-6.1 Sol (copilot)` in VS Code. Routine effort is medium; Standard/Deep/Independent are high.
Equal primary/secondary bindings provide no availability fallback or model diversity; separate review
contexts remain. Skalary stops visibly when a requested direct model is unavailable; this is not
proof that the VS Code provider fails closed.

### VS Code Fusion (best effort)

In VS Code only, recommend Routine/low: Fusion Standard; Standard/mid: Fusion High;
Deep/high: Fusion High; Independent/high: Fusion High.

| Role | Existing primary / replacement aliases | Recommended Fusion tier | Separate role effort policy |
|---|---|---|---|
| Routine | `primary-model-low` / `secondary-model-low` | Standard | medium |
| Standard | `primary-model-mid` / `secondary-model-mid` | High | high |
| Deep | `primary-model-high` / `primary-model-mid` | High | high |
| Independent | `secondary-model-high` / `secondary-model-mid` | High | high |

The native `/cep`, `/cip`, `/ci`, `/cr`, `/dr`, and autopilot skills carry these instructions.
Manual Copilot UI selection is a fallback when needed, not a prerequisite: select the recommended
Standard or High tier in VS Code's Copilot Fusion control if the instructions do not suffice.
Do not recommend Fusion Max or insert `model: auto`, `model: hydrafusion`, or a tier field to
force this recommendation.

Instructions and UI selection do not prove the effective tier, delegated inheritance, or provider
fallback; these remain unknown without runtime evidence. Existing direct Sol alias bindings can
take precedence. The operator accepts possible VS Code misbehavior and later fixes, not a guarantee
of automatic routing or host fail-closed enforcement. Preserve agent `model`, `reasoning-effort`,
and `context` fields, including absence; the role effort table does not infer per-step effort.
This guidance does not change CLI, App, Autopilot launcher, or Waza routing.

The coordinator-reported screenshot showed the Copilot harness with Standard
selected and High available. That is a sourced UI observation only; effective tier, delegated
inheritance, and provider fallback were not established. The earlier qualification in commit
`a5dbf8f3591c9889371abe5bf65ade476257d799` remains historical evidence, not a successful live route.

### Other runtimes and direct tools

Native task APIs without an exact Standard/High tier pair retain the alias's `.Cli` model binding,
`gpt-6.1-sol`, with existing role effort/context. Desired Fusion is not applied on that route;
CLI-only `fusion`/`--fusion-tier` must not leak into native tasks or App session creation.
Retention is a compatibility decision, not a failure-time substitution. Effective routing remains
unknown without runtime evidence. Waza executor/judge stay direct Sol.

Autopilot CLI launchers resolve the admitted policy's `DesiredFusionTier` to
`--model fusion --fusion-tier standard|high`, with separate `--effort` and `--context`.
Ordinary host/container/Sandbox launches retain the configured alias, effort and context, including
explicit `long_context`. Whole-container `ci-plan` and retained CLI App phase/finalization select High
with their existing high/default overrides. A legacy admitted policy without a tier retains its
direct binding with a warning; a rejected Fusion call stops without direct-model retry.
Local App-created workers request `auto`/`hydrafusion`, separate high/default, plugin-qualified
`autopilot:autopilot` and interactive mode with unchanged worktree/source/admission controls.
These are best-effort request fields, not verified effective tier/effort/context. Known incompatibility,
rejection or reported tier fallback stops without changed fields/model/runtime; silent host behavior
stays unknown. The selector experiment omitted agent/effort/context and is not full-worker proof.
No live probe is required or authorized by these deterministic checks. Retained CLI transport is
not the App session API; old admitted direct requests are preserved.
Checkout requests do not update installed resources or qualify an exact image or Sandbox executable;
effective tier and live isolated behavior remain unknown.

Native kickoff and isolated in-memory overrides do not alter saved `.autopilot.json` or VS Code settings. VS Code retains
its existing execution/config behavior; app legacy `host` selection maps only to native app sessions.
Container and Windows Sandbox still use their existing launcher configuration, auth, toolchain,
offline feed and exact usage recording.

The facade does not own advanced maintainer policy or generated outputs. Use these existing commands
directly when they match the task:

| Surface | Direct owner |
|---|---|
| Terminal approvals | Manage the specific workspace rule in VS Code settings; native plugin installation grants no command approvals. |
| Eval credentials and Waza runs | `scripts/skalary/Resolve-EvalToken.ps1 -RepoRoot .` and `scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <plugin> [-Case <exact-task-id> -Quick]` |
| Design and architecture scaffolds | `Initialize-DesignNotes.ps1` from the enabled native design-notes skill's `scripts` and `Copy-ArchScaffold.ps1` from the enabled native architecture-notes plugin's `scripts` |
| Plugin distribution (publisher) | `scripts/skalary/Sync-PluginScripts.ps1` and `Build-Marketplace.ps1` |

Plugin manifests, eval specifications and pins, model allowlists, toolchain policy,
marketplace and native bundles remain source-owned or generator-owned. Removing
`skalary-config` removes only this facade; those direct configuration paths continue to work.

`-Case <exact-task-id> -Quick` validates one declared task before provisioning tools, resolving a
token, or creating output, then runs only that functional case for one trial. An invalid or ambiguous
case is refused; plugin-wide runs without `-Case` retain their functional and adversarial behavior.
