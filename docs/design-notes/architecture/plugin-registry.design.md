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

The sole benchmark exception is `Prepare-ModelHarnessBenchmarkFixture.ps1`: an explicitly selected
five-companion Git closure projected into a **fresh synthetic no-remote fixture**, never a publisher
or production consumer. It preserves `src` under `.github`, including autopilot root resources and
CIP/CEP shared paths; duplicate logical labels do not create aliases. It rejects linked/unsafe paths,
collisions and archive-byte drift before publishing, with no overwrite or installed fallback.
The [benchmark boundary](plugin-evals.design.md#modelharness-benchmark-boundary) owns portable
verification and the remaining App qualification limits. This is not a distribution/manager route.
The existing CI owner accepts that projection only through explicit `BenchmarkSource` admission
and an independently retained expected binding. Its project checker must itself execute from the
verified fixture CI helper; supplied loaded skill/agent/helper origins must belong to that payload
and cover the caller's independently selected active-role/helper requirements, with matching
skill/agent selectors. Only the benchmark's separately authorized same-context instruction canary
path can replace unavailable true origins, never known mismatches. Every helper needs independent
actual projected-path/hash execution evidence. The checker or an unrelated skill cannot substitute.
Project selectors never fall back to installed plugin-qualified names. Offline origin captures
are not App discovery evidence; actual parent/child loading stays a separate human gate.

New local in-context App CI runs pin the ordered enabled companions and installed payload digest.
Snapshot-based runs pin an exact Git publisher revision and ordered companion set. Native materialization
checks manifests, the catalog, dependencies, declared files and the loaded launcher before execution.
Missing resources, shadowed origins or a changed identity stop the run; the consumer checkout and
global cache are not fallback sources. Helpers, templates and scripts resolve from the loaded plugin
or an explicitly admitted companion. Consumer-owned scaffolding happens only through its documented,
separately invoked owner. Never scan or clean up historical consumer installations.

**Maintainer sequence:** after editing canonical payloads run `Sync-PluginScripts.ps1`, then
`Build-Marketplace.ps1`. Use their detect-only modes where supported.
Validate in a clean consumer without a `.github/` mirror, and exercise the native helper there;
matching names or generated files alone do not establish operability.
`Test-SkillSize.ps1` enforces `-MaxBytes 12000` for each source `SKILL.md`;
keep details in bundled assets loaded on demand.
