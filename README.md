# skalary

Plugin-based GitHub Copilot customizations for prompts, skills, and agents.

## Installation

Bootstrap scripts and registry into a target repository:

```powershell
irm https://raw.githubusercontent.com/jIRI-san/skalary/main/scripts/skalary/bootstrap.ps1 | iex
```

`bootstrap.ps1` downloads `scripts/skalary/*.ps1` and `registry.json` into `scripts/skalary/`, creates `.github/.skalary/`, and does not execute plugin payload.

### Review Guidance

Before running the one-liner:
1. Review `scripts/skalary/bootstrap.ps1` at the ref you intend to install.
2. Confirm the repo/ref pair is the source you trust.
3. Pin an immutable SHA instead of `main` if you need a reproducible install.

## Usage

For the human workflow from planning through implementation and review, start with the
[operator guide](docs/operator-guide/README.md).

In the Copilot app, `/ci` coordinates serial fresh GPT-6.1 Sol/high/default phase and finalization
sessions, verifies local fast-forward integration, and owns one final requested-run PR. Podman and
Windows Sandbox remain isolated CLI workers behind the app. VS Code retains its existing execution
route; new native coordination there is deferred. See [implementation](docs/operator-guide/implementation.md)
and the required [live acceptance gates](docs/operator-guide/app-ci-acceptance.md).

Discover configuration authorities, effective values, and bounded change previews:

```powershell
.github/skills/skalary-config/scripts/Read-SkalaryConfig.ps1 -Action show -Category autopilot -RepoRoot .
```

See the [configuration guide](docs/operator-guide/configuration.md) for supported categories and
direct subsystem commands.

Install a plugin (dependencies are resolved and installed automatically):

```powershell
pwsh -NoProfile -File scripts/skalary/Install-Plugin.ps1 -Name ci
```

Update an installed plugin to the registry version:

```powershell
pwsh -NoProfile -File scripts/skalary/Update-Plugin.ps1 -Name ci
```

Remove a plugin:

```powershell
pwsh -NoProfile -File scripts/skalary/Remove-Plugin.ps1 -Name ci
```

List registry plugins with install/modified/outdated state:

```powershell
pwsh -NoProfile -File scripts/skalary/Get-Plugin.ps1
pwsh -NoProfile -File scripts/skalary/Get-Plugin.ps1 -Installed
```

Search plugins by name/description/tags:

```powershell
pwsh -NoProfile -File scripts/skalary/Find-Plugin.ps1 -Query review
```

### Plugin-specific prerequisites

- Container autopilot uses Podman. Check `podman info` on the intended connection; on Windows or macOS, start the existing local machine with `podman machine start`. See the [build and smoke commands](docs/design-notes/architecture/autopilot-container-toolchain.design.md#container-rules).
- `code-review` and `design-review`: require PowerShell 7.6+ before reviewer dispatch.
- `process-pr-comments`: requires GitHub CLI (`gh`) installed and authenticated for the current user (`gh auth login`), because the plugin resolves auth exclusively via `gh auth token`.

## Security Note (`irm | iex`)

`irm ... | iex` executes downloaded content in-process. This repository mitigates risk by pinning to immutable refs and keeping bootstrap behavior minimal, but you should still inspect the script before execution and use only trusted refs.

## Plugin Catalog

Generated from `registry.json` by `scripts/skalary/Build-Registry.ps1`.

<!-- BEGIN SKALARY PLUGIN CATALOG -->
| Plugin | Version | Status | Dependencies | Files | Description |
|--------|---------|--------|--------------|-------|-------------|
| `architecture-notes` | 1.0.13 | partial | — | 13 | Architecture notes toolkit — skill-first authoring of interface-level architectural contracts and ADRs, with a parallel docs/architecture-notes tier. /can and /uan are thin prompt wrappers over the skill. |
| `autopilot` | 1.3.64 | partial | code-review, create-implementation-plan | 45 | Self-contained direct-workflow autonomous plan executor. |
| `code-review` | 1.0.93 | stable | — | 9 | Risk-selected code review with direct advisory Markdown. |
| `continue-implementation` | 1.0.195 | stable | autopilot, code-review, create-implementation-plan | 21 | Direct plan implementation workflow with Git criteria protection. |
| `create-implementation-plan` | 1.0.128 | stable | design-review | 28 | Direct implementation and epic plan creation. |
| `design-notes` | 1.1.6 | stable | — | 7 | Design notes toolkit — the design-notes skill bootstraps the docs/design-notes scaffold from bundled templates and creates/updates notes; /design-notes, /cdn, and /udn are thin prompt shortcuts over it. |
| `design-review` | 1.0.96 | stable | — | 8 | Risk-selected design review with direct advisory Markdown. |
| `factory-loop` | 0.1.46 | partial | autopilot | 23 | Run a restartable, issue-driven delivery loop with local demo adapters and explicit human gates. |
| `plugin-manager` | 1.0.31 | stable | — | 15 | Install, uninstall, list, and update skalary plugins through user-invocable skills that wrap the skalary PowerShell scripts. |
| `process-pr-comments` | 1.0.4 | stable | — | 2 | Process PR comments skill for classifying, fixing, and replying to review feedback. |
| `repository-maintenance` | 1.0.12 | stable | — | 13 | Operator-controlled repository survey, drift, dead-code, and improvement proposals. |
| `self-improvement` | 1.0.91 | stable | create-implementation-plan | 12 | Read-only recent consumer run advice, stateless post-plan feedback and bounded local self-improvement. |
| `skalary-config` | 1.0.7 | stable | autopilot | 5 | Discover Skalary configuration surfaces and safely preview category-scoped changes. |
| `work-hierarchy-sync` | 1.0.32 | stable | — | 4 | Synchronize local implementation epics and plans to a deterministic GitHub issue hierarchy with dry-run review, explicit apply confirmation, stable mappings, and conflict refusal. |
| `workshop` | 1.0.3 | stable | — | 2 | Explore up to three approved, runnable prototypes in isolated worktrees, compare their integration, and hand the selected draft to /cip. |
<!-- END SKALARY PLUGIN CATALOG -->
