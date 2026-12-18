---
name: skalary-config
description: "Inspect Skalary configuration, preview category-scoped changes, or set up archive search exclusions for a repository."
argument-hint: "show|validate|diff|preview|bootstrap|edit|reset|apply|cancel plus a category, or setup archive-search"
user-invocable: true
context: fork
---

# Skalary configuration

## Archive search setup

For `/skalary-config setup archive-search` or a request to exclude the Skalary plan archive from
routine searches, use the [archive search recipe](./assets/catalog.md#archive-search-setup).
Mention this opt-in route when explaining search configuration; never apply it on plugin install,
ordinary inspection, or plan archival. This is a guided repository edit, not a script category.

Inspect only the current repository's root `.ignore` and `.github/copilot-instructions.md`.
Preserve existing content, skip equivalent rules, and report a no-op if both are already covered.
Do not follow linked targets or parents. If existing rules conflict, surface the conflict rather
than silently replacing them. Show the exact proposed edits (including any new file) and ask for
explicit approval before writing. If either file changes after the preview, show a fresh preview.
On approval, make only the reviewed edits and verify them. If edits are unavailable, show the
manual recipe instead. Never stage or commit as part of setup.

## Configuration commands

Bind `<config-root>` to this loaded native skill's base and `<autopilot-root>` to the admitted
autopilot companion plugin at the same publisher revision. Pass `-AutopilotRoot` for autopilot
configuration/auth operations; absent native resources stop instead of reading consumer copies.

Use the requested category. Consult [the configuration catalog](./assets/catalog.md) if the category
or owner is unclear; the catalog does not authorize writes.

Run the installed read-only command directly, with one category:

```powershell
<config-root>/scripts/Read-SkalaryConfig.ps1 -Action show -Category autopilot -RepoRoot . -AutopilotRoot <autopilot-root>
```

Available read-only actions are `show`, `validate`, `diff`, and `preview`. For routine mutation, use
the closed command below with only `autopilot`, `local-review-standards`, `models-reviews`, or `planning-canvas`. It accepts
no arbitrary path and writes only after an in-memory preview digest is supplied to `apply`.

`show models-reviews` and `show autopilot` report checkout policy, including configured
`ModelSettings.DesiredCheckout.AppKickoffs`, separately from actual request evidence. Read the
[request evidence format](./assets/catalog.md#model-request-evidence) only for supplied `-AdmittedSource`
data. Without matching evidence, leave request settings unknown. Do not infer live routing or
fill gaps from installed caches, UI, credentials, or runtime probes.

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
`planning-canvas`, `terminal-approvals`, `evals`, `design-architecture`, `plugin-distribution`, and
`repository-toolchain`. Unsupported surfaces are not guessed.

For **enable/disable planning canvas auto-open**, use `planning-canvas` with `-ChangesJson
'{"autoOpen":true}'` or `'{"autoOpen":false}'`. Show the preview before applying with its digest.
No bootstrap or autopilot companion is required for this category. This is a personal preference
across repositories, defaulting on. It affects workflow-triggered openings, not manual opens.

The remaining categories are read-only routes to their existing owners. `show terminal-approvals`
lists exact read-only legacy workspace entries, not active approvals. The Copilot harness uses
VS Code User settings; the reader does not inspect them.
`show evals` lists credential target *names* and
per-plugin Waza model/judge bindings, never credential values; run
`scripts/skalary/Resolve-EvalToken.ps1 -RepoRoot .` or
`scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <plugin>` directly. `show design-architecture`
reports scaffold status and supplies its two owner scaffold commands. Plugin manifests, Waza
specs, eval pins, and repository/toolchain policy remain advanced, source-only owner controls.

Do not provide credential values, arbitrary paths, or generated paths. Credential state is
availability-only; the generated marketplace, native bundles, plans, and workflows
are not configuration write targets.
