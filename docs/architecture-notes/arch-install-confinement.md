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
  This does not change native resource admission or permit install-time hooks that write consumer
  docs/config. Keep repository instructions and the marketplace.
- Consumer-directed setup, for example an approved factory project adapter, remains a separate
  explicit operation. It is not a side effect of enabling a plugin.
