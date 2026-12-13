---
description: Native plugin packaging, publisher-side generators, and pinned consumer resource resolution.
globs:
  - plugins/**
  - scripts/skalary/{Build-Marketplace,Sync-PluginScripts}.ps1
  - Install-SkalaryPlugins.ps1
  - .github/plugin/marketplace.json
---

# Native plugin distribution

`plugins/<name>/plugin.json` is the package authority. `Build-Marketplace.ps1` reads the active
manifests directly and emits the deterministic `.github/plugin/marketplace.json` catalog.
`copilot plugin marketplace browse skalary` lists available packages; the Copilot client owns
installation, updates and removal. No consumer registry, receipt or bootstrap is required.

| Surface | Owner and invariant |
|---|---|
| `plugins/<name>/` | Keep each entry point and its runtime resources together. Native loading preserves the source layout, not `files[].dest` remaps. |
| `scripts/skalary/` | Canonical PowerShell sources. `Sync-PluginScripts.ps1` bundles declared scripts and their required closures. Pass changed non-script payloads with `-ChangedPath` once per release edit to patch-bump each selected owner once. Without `-ChangedPath`, unchanged bundles are a no-op. |
| `Install-SkalaryPlugins.ps1` | Optional native CLI wrapper: register/refresh the Skalary marketplace and install its missing plugins. Existing plugins and their enabled states are unchanged; no consumer files or receipts are created. |
| `.github/plugin/marketplace.json` | Generated **after** payload and version changes. Entries point at `plugins/<name>`; a fresh install of the current catalog must not expose a retired package. |
| `.github/{agents,prompts,skills}/` | Absent. No publisher mirror or generator recreates project-local customizations that can shadow native plugins. |

Manifest `files[].dest` remains a logical resource label for bundle inventory, not a write
destination. Native consumers load `files[].src`; do not recreate a `.github/` installation.

The [planning and execution canvas](planning-execution-canvas.design.md) declares the extension
directory as `"extensions": "./com.github.copilot/extensions"` in its legacy native manifest.
Bundling the directory in `files[]` alone does not register it. The same package owns the activation
sidecar and confined PowerShell reader closure; no consumer extension mirror or SDK install is needed.
Package and SDK callback fixtures do not qualify discovery, rendering or reconnect in the App.

An admitted run selects an exact Git publisher revision and ordered companion set for materialization.
Publisher manifest/catalog consistency, valid roots, declared files/dependencies and launcher
availability remain enforced. Older installed manifests, changed skill/agent/launcher bytes and
unavailable installed provenance are observations, not reasons to update or prove equality before
launch. After the owner's once-per-run awareness, actual resource and capability checks still decide
whether the payload is usable. Helpers, templates and scripts resolve from the loaded plugin or an
explicitly admitted companion, not a consumer or global-cache fallback. Consumer-owned scaffolding
happens only through its separately invoked owner.

**Maintainer sequence:** after editing canonical payloads run `Sync-PluginScripts.ps1`, then
`Build-Marketplace.ps1`. Use their detect-only modes where supported.
Validate in a clean consumer without a `.github/` mirror, and exercise the native helper there;
matching names or generated files alone do not establish operability.
Planning consumer tests invoke the packaged `cep/scripts/New-Plan.ps1` and CI reader closure with
the packaged CIP template/protocol. Canonical-script substitution would mask stale native payloads.
New bundles remain test subjects; synchronizing a publisher does not rebind an admitted execution snapshot.
Register new transitive scripts in the owning manifest as well as generating them. Autopilot's
branch-aware archive helper now requires the CI coordination/container closure; focused parity and
closure checks cover that package, factory's CI bundle and repository maintenance as shared consumers.
`Test-SkillSize.ps1` enforces `-MaxBytes 12000` for each source `SKILL.md`;
keep details in bundled assets loaded on demand.
