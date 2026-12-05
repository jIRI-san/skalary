---
description: Native plugin packaging, publisher-side generators, and pinned consumer resource resolution.
globs:
  - plugins/**
  - scripts/skalary/{Build-Marketplace,Sync-PluginScripts,Sync-Dogfood}.ps1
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
| `scripts/skalary/` | Canonical PowerShell sources. `Sync-PluginScripts.ps1` bundles declared scripts and their required closures. Pass changed non-script payloads with `-ChangedPath` to patch-bump their owners. |
| `.github/plugin/marketplace.json` | Generated **after** payload and version changes. Entries point at `plugins/<name>`; a fresh install of the current catalog must not expose a retired package. |
| `.github/{agents,prompts,skills}/` | Publisher-only dogfood mirror for development. `Sync-Dogfood.ps1` synchronizes manifest-declared paths; it is not a consumer installation procedure. |

An admitted run pins an exact Git publisher revision and ordered companion set. Native materialization
checks manifests, the catalog, dependencies, declared files and the loaded launcher before execution.
Missing resources, shadowed origins or a changed identity stop the run; the consumer checkout and
global cache are not fallback sources. Helpers, templates and scripts resolve from the loaded plugin
or an explicitly admitted companion. Consumer-owned scaffolding happens only through its documented,
separately invoked owner. Never scan or clean up historical consumer installations.

**Maintainer sequence:** after editing canonical payloads run `Sync-PluginScripts.ps1`, then
`Build-Marketplace.ps1` and `Sync-Dogfood.ps1`. Use their detect-only modes where supported.
Validate in a clean consumer without a `.github/` mirror, and exercise the native helper there;
matching names or generated files alone do not establish operability.
`Test-SkillSize.ps1` enforces `-MaxBytes 12000` for each source and mirrored `SKILL.md`;
keep details in bundled assets loaded on demand.
