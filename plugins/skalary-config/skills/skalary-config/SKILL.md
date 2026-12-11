---
name: skalary-config
description: "Discover Skalary configuration surfaces, their authorities, and safe read-only state. Use to inspect effective settings, validation availability, current diffs, or a mutation preview."
argument-hint: "Optional: show|validate|diff|preview|bootstrap|edit|reset|apply|cancel plus a category"
user-invocable: true
context: fork
---

# Skalary configuration

Bind `<config-root>` to this loaded native skill's base and `<autopilot-root>` to the admitted
autopilot companion plugin at the same publisher revision. Pass `-AutopilotRoot` for autopilot
configuration/auth operations; absent native resources stop instead of reading consumer copies.

Read [the configuration catalog](./assets/catalog.md) to identify the accepted category. The catalog is
descriptive; it does not authorize paths or define executable behavior.

Run the installed read-only command directly, with one category:

```powershell
<config-root>/scripts/Read-SkalaryConfig.ps1 -Action show -Category autopilot -RepoRoot . -AutopilotRoot <autopilot-root>
```

Available read-only actions are `show`, `validate`, `diff`, and `preview`. For routine mutation, use
the closed command below with only `autopilot`, `local-review-standards`, or `models-reviews`. It accepts
no arbitrary path and writes only after an in-memory preview digest is supplied to `apply`.

For `show models-reviews` and `show autopilot`, `EffectiveValues` retains its existing shape but
`EffectiveValuesScope` labels it as checkout canonical configuration, not effective runtime routing.
`ModelSettings` separates desired checkout tasks/tiers/role effort and direct Waza bindings from
explicit caller-supplied `-AdmittedSource` request evidence. Without admission or mode evidence,
request values are unknown. Do not derive them from checkout policy or the native example.

`-AdmittedSource` is an in-memory hashtable, not a new settings source. Supply `Source`, full
`Revision`, and `Requests`; each request carries `Task`, `Runtime`, `Mode`, matching `SourceRevision`,
and already-overridden `Model`, `FusionTier` (`standard`/`high` for Fusion), `ReasoningEffort`,
`Context`, `FallbackModel` and `Qualification` (`request-evidenced`, `direct-retained`, `unqualified`
or `unsupported`). Missing individual settings stay unknown; mismatched request revisions or
missing modes make the request settings unknown. This reader neither authenticates admission nor
recomputes launcher overrides. Live effective model/tier, effort/context and provider fallback remain unknown.

The local App worker exception uses `Runtime = 'app-created-worker'`, `Mode = 'app-worker'`,
`Model = 'auto'`, `AutoTier = 'standard'` for implementors or `'hydrafusion'` for retained High requests,
`ReasoningEffort = 'high'` and `Context = 'default'`. Only matching supplied source/revision evidence
displays the requested tier. Standard is historically observed best effort; explicit selection versus
default fallback remains unverified. Missing fields or contradictory tiers/substitution fail visibly.
Old admitted direct and High App requests retain their settings. Known incompatibility, rejection or reported tier
fallback stops dispatch without changed fields, model or runtime. Unknown host handling stays unknown;
do not launch a probe or infer these fields from checkout policy.

VS Code recommendations are separate from unknown UI selection and effective tier. An optional
`UIObservation` in the same caller evidence can supply `Source`, `ObservedAt` and `Selection`
(`standard`/`high`); it changes only the displayed UI observation, never the effective tier.
Do not inspect installed caches, UI, credentials or runtime state to fill unknowns.

```powershell
<config-root>/scripts/Set-SkalaryConfig.ps1 -Action preview -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -RepoRoot . -AutopilotRoot <autopilot-root>
<config-root>/scripts/Set-SkalaryConfig.ps1 -Action apply -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -ExpectedDigest '<preview-digest>' -ProposedAction edit -RepoRoot . -AutopilotRoot <autopilot-root>
```

`bootstrap` previews only the selected missing file; apply it with `-Action apply -ProposedAction bootstrap`
and its preview digest. `reset -Key <known-key>` restores an autopilot or model value from its shipped
source, or removes a managed local-review-standards entry. `cancel` is byte-clean. Changes to build,
test, runtime, or container extensions require
`-AcknowledgeExecutableSettings`; `long_context` requires `-AcknowledgeLongContextCost`.

For autopilot secrets, print setup guidance based on the effective `copilotAuth`, `gitProvider`, and
`gitAuth`; acquire and store credentials in a separate shell only. GitHub PAT guidance:
https://github.com/settings/tokens?type=beta (Copilot Requests, Contents read/write, Pull Requests
read/write); OAuth: `copilot login`; ADO: `az login --use-device-code`. Use placeholder-only commands,
for example `New-StoredCredential -Target 'copilot-autopilot' -UserName 'autopilot' -Password '<token>'`.
After setup, validate availability without exposing the token:

```powershell
<config-root>/scripts/Test-AutopilotAuth.ps1 -RepoRoot . -AutopilotRoot <autopilot-root>
```

Accepted categories are `autopilot`, `models-reviews`, `local-review-standards`,
`terminal-approvals`, `evals`, `design-architecture`, `plugin-distribution`, and
`repository-toolchain`. Unsupported surfaces are not guessed.

The remaining categories are read-only routes to their existing owners. `show terminal-approvals`
lists only exact read-only approval entries; change workspace approvals in VS Code settings.
`show evals` lists credential target *names* and
per-plugin Waza model/judge bindings, never credential values; run
`scripts/skalary/Resolve-EvalToken.ps1 -RepoRoot .` or
`scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <plugin>` directly. `show design-architecture`
reports scaffold status and supplies its two owner scaffold commands. Plugin manifests, Waza
specs, eval pins, and repository/toolchain policy remain advanced, source-only owner controls.

Do not provide credential values, arbitrary paths, or generated paths. Credential state is
availability-only; the generated marketplace, native bundles, plans, and workflows
are not configuration write targets.
