---
description: Distribution ownership after retirement of the repo-local installer.
globs:
  - plugins/**
  - scripts/skalary/{Build-Marketplace,Sync-PluginScripts,Sync-Dogfood}.ps1
---

# Native distribution boundary

| Contract Id | Maturity | Enforces |
|---|---|---|
| `ARCH-Install-Confinement` | provisional | Native plugins are distributed by the Copilot client. Publisher tooling may generate Skalary's catalog and dogfood files; it is not a consumer installer. |

- Retained packages resolve from the pinned native publisher, not a consumer `.github/` copy.
  A missing companion or changed revision stops admission.
- Skalary provides no bulk consumer migration, receipt reader or cleanup action. Existing copies
  are under each repository owner's control; retirement in the marketplace never deletes them.
- The developer mirror writes only its declared, confined paths in the publisher. Do not relax
  traversal or link checks, or introduce install-time hooks that write consumer docs/config.
- Consumer-directed setup, for example an approved factory project adapter, remains a separate
  explicit operation. It is not a side effect of enabling a plugin.
