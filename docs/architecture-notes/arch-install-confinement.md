---
description: Distribution ownership after retirement of the repo-local installer.
globs:
  - plugins/**
  - scripts/skalary/{Build-Marketplace,Sync-PluginScripts}.ps1
  - Install-SkalaryPlugins.ps1
---

# Native distribution boundary

| Contract Id | Maturity | Enforces |
|---|---|---|
| `ARCH-Install-Confinement` | provisional | Native plugins are distributed by the Copilot client. Publisher tooling generates native bundles and the catalog, never project-local skills, agents or prompts. |

- Retained packages resolve from the pinned native publisher, not a consumer `.github/` copy.
  A missing companion or changed revision stops admission.
- Skalary provides no bulk consumer migration, receipt reader or cleanup action. Existing copies
  are under each repository owner's control; retirement in the marketplace never deletes them.
- The optional root install script delegates marketplace registration and plugin installation to
  Copilot CLI; it does not migrate consumer files or create repository-local customizations.
- Skalary ships no developer mirror under `.github/{skills,agents,prompts}`. The operator may
  explicitly approve temporary, untracked worktree copies for plugin development; never commit them.
  The local App development route requires separate run admission and does not permit install-time
  hooks that write consumer docs/config. Keep repository instructions and the marketplace.
- Consumer-directed setup, for example an approved factory project adapter, remains a separate
  explicit operation. It is not a side effect of enabling a plugin.
- A benchmark-only preparation command may project the explicit CIP/CI/autopilot/CR/DR companion
  closure from one full local revision into a fresh dedicated synthetic no-remote fixture's
  `.github` layout. Preserve source-relative paths and bytes, reject unsafe/linked/colliding paths
  and drift, and never overwrite an existing destination. No publisher/production mirror,
  installation, global settings, instruction rewrite or installed-resource fallback is allowed.
  Portable projection verification is offline evidence only: it neither admits project dispatch
  nor qualifies App discovery/child inheritance, helper execution, permissions or containment.
- Only explicit benchmark project admission may resolve execution resources from that verified
  fixture. Bind its full source/fixture revisions, load mode and payload across requests/resume;
  prefer actual observable origins without installed fallback. Only the benchmark's separately
  authorized same-fresh-context instruction canary may cover unavailable origins; never relabel it
  as an origin or infer exclusive loading. Each operation-required helper still needs actual
  projected-path/hash execution evidence. Captured offline records validate checks, not host
  controls or live admission. Native distribution remains the ordinary authority.
