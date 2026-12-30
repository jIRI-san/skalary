# Skalary

Skalary packages planning, implementation, review and factory workflows as native GitHub Copilot plugins. The [operator guide](docs/operator-guide/README.md) describes the workflow from agreed criteria to a reviewed, unmerged change.

## Install from the native marketplace

```sh
copilot plugin marketplace add jIRI-san/skalary
copilot plugin marketplace browse skalary
copilot plugin install code-review@skalary
copilot plugin list
```

Use `copilot plugin update code-review@skalary` or `copilot plugin uninstall code-review@skalary` to manage that installation. The [native catalog](.github/plugin/marketplace.json) lists all packages; each [plugin manifest](plugins) names its companions. Install and enable the companions your workflow requires explicitly. For the qualified factory route these are `autopilot`, `continue-implementation`, `create-implementation-plan`, `design-review`, `code-review`, and `factory-loop`.

With Git and Copilot CLI available, run these commands in PowerShell 7 to clone Skalary and install
every plugin in the Copilot CLI profile:

```powershell
git clone https://github.com/jIRI-san/skalary.git
Set-Location skalary
.\Install-SkalaryPlugins.ps1
copilot plugin list
```

Skip the `git clone` and `Set-Location` commands when already in the checkout. The installer registers
the Skalary marketplace if needed, refreshes its catalog, and installs plugins that are not already
installed. It leaves existing installations, versions and enabled states unchanged. Use Copilot's
native update or enable commands for those. This targets the CLI profile; check the App's
**Customize → Installed** view separately because its plugin state may differ.

Skalary no longer bootstraps a registry or installs copies into a consumer's `.github/` tree. This repository also has no local skill, agent or prompt mirror: use the App/CLI's enabled native plugins. The `plugins/` tree is their publishing source, not a local installation. Repository instructions and the native marketplace remain under `.github/`.

Existing files in other consumer repositories and personal installations are not migrated or removed. In a repository with old same-name project skills, verify the loaded native origin before execution; a name match is not proof of origin.

## Run a workflow

- Plan with `/cip`, implement with `/ci`, and review with `/cr` or `/dr`. For VS Code prefixes, see the [command map](docs/operator-guide/README.md#commands-by-host). The qualified autonomous route is **Container** on rootless Podman. Bind the native publisher revision, companion set and image before starting. [Implementation and handoff](docs/operator-guide/implementation.md) · [Container toolchain](docs/design-notes/architecture/autopilot-container-toolchain.design.md).
- The optional [planning and execution canvas](docs/planning-execution-canvas.md) shows read-only snapshots and supports manual refresh. The exact native package still needs local App qualification; `/cip` and `/ci` do not require it.
- Automatic plugin-worker startup in the desktop App is **not qualified**. If the host cannot start the requested worker, stop; do not silently substitute a project skill or switch runtimes.
- Factory feedback is opt-in, read-only and bound to the finished source. In an authorized Skalary session, ask **“check recent runs in _project_”** for a sample or **“check all runs in _project_”** to page through committed journals at local tips. Neither action edits a consumer or grants publication rights.
- See [configuration](docs/operator-guide/configuration.md) for subsystem-specific commands. Review helpers require PowerShell 7.6+. PR feedback, work hierarchy sync and factory issue publishing use authenticated `gh` for GitHub or Azure CLI Entra sign-in for Azure DevOps Services. CI accepts selected GitHub issues and Azure Boards work items with immutable plan links. Confirm Podman is using the intended connection before running a container.
