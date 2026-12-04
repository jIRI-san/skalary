---
description: Local autopilot container toolchain manifest, build, and direct smoke diagnostics.
globs:
  - plugins/autopilot/devcontainer/**
  - .github/skills/autopilot/devcontainer/**
  - tests/skalary/AutopilotContainer.Tests.ps1
---

# Autopilot container toolchain

Skalary has no hosted container gate. The image is built when container autopilot needs it, and an
operator may run the smoke command directly. Do not add comparison runners, receipts, CI adapters,
baseline images, or image-size policy.

Public whole-container CI (`ci-plan`) instead requires an already qualified exact image ID from
the admitted native revision. It never queries latest CLI or rebuilds on resume. Qualification
includes the credential-free image/home, native task delegation and denied-action behavior;
the retained phase/legacy launcher still owns its existing build path.

The retained launcher resolves npm's current `@github/copilot` release at build time. Direct
builds default to 1.0.119 unless `COPILOT_CLI_VERSION` is supplied. For a pilot upgrade, use
the exact release as a build argument, keep the old image, and check `copilot --version` and
the native agent smoke on the **new image ID** before using it for a fresh run.

The Linux/amd64 image uses Node 26 LTS, npm 12, GitHub CLI 2.106 and the Podman 6.2 remote
client from checksum-pinned upstream releases. Pester 6.2 is installed at an exact Gallery
version. The image build checks which versions the non-root user actually runs. PowerShell and
the .NET 10 SDK follow Microsoft's Debian 13 packages; the manifest tools follow Debian 13,
including its backported fixes, rather than mixing Debian suites to chase upstream versions.

## Source of truth

`plugins/autopilot/devcontainer/toolchain.tsv` is the only additional-tool inventory. Each
non-comment line has exactly three tab-separated fields: stable case ID, Debian package, and command.
The Dockerfile installs that package column and the smoke script contains one `CASE:<id>` block for
each row. `tests/skalary/AutopilotContainer.Tests.ps1` checks these three views and the installed
plugin copy for exact agreement.

| Case ID | Capability | Debian package | Conventional command |
|---|---|---|---|
| `rg-search` | Text search | `ripgrep` | `rg` |
| `fd-find` | File discovery | `fd-find` | `fd` |
| `bat-render` | File rendering | `bat` | `bat` |
| `tree-list` | Tree navigation | `tree` | `tree` |
| `less-version` | Paging | `less` | `less` |
| `file-type` | File typing | `file` | `file` |
| `zip-create` | Zip creation | `zip` | `zip` |
| `unzip-extract` | Zip extraction | `unzip` | `unzip` |
| `rsync-copy` | File synchronization | `rsync` | `rsync` |
| `native-build` | Native build | `build-essential` | `cc` |
| `python-run` | Python helpers | `python3` | `python3` |
| `python-venv` | Python virtual environments | `python3-venv` | `python3` |
| `python-pip` | Python package client | `python3-pip` | `python3` |
| `shellcheck-valid` | Shell linting | `shellcheck` | `shellcheck` |
| `process-self` | Process inspection | `procps` | `ps` |
| `lsof-open` | Open-file inspection | `lsof` | `lsof` |
| `ip-loopback` | Network inspection | `iproute2` | `ip` |
| `dig-version` | DNS diagnostics | `bind9-dnsutils` | `dig` |
| `nc-help` | TCP diagnostics | `netcat-openbsd` | `nc` |
| `ssh-version` | SSH client | `openssh-client` | `ssh` |
| `sqlite-query` | Local structured query | `sqlite3` | `sqlite3` |

## Container rules

- Build from the launcher's exact native source archive with `plugins/autopilot/devcontainer/Dockerfile`.
  Every `COPY` is archive-relative; workflow helpers are under `skills/autopilot/scripts`.
  The declared companion entries travel into `/opt/skalary/plugins` from the same revision and are
  loaded with native `--plugin-dir`, never from consumer `.github` or a host cache mount.
- Keep root-owned setup above the literal `# Non-root user` extension anchor.
- Run the smoke script as the non-root `autopilot` user.
- Keep `fd` and `bat` aliases root-owned and `/usr/local/bin` non-writable.
- Keep package-source and downloaded-artifact checks in the Dockerfile. They protect the image build;
  they do not justify a second host-side gate.
- The smoke output remains bounded and machine-readable because the launcher may display it, but it is
  diagnostic output rather than signed or durable evidence.

Direct check:

```powershell
Import-Module <native-autopilot-root>\scripts\NativePluginSource.psm1
$native = New-NativePluginSource -Publisher <approved-publisher-git-root> -Revision <full-sha> -Companions <declared-set>
podman build --format=docker --http-proxy=false --layers -t skalary-autopilot -f "$($native.Root)\plugins\autopilot\devcontainer\Dockerfile" $native.Root
podman run --rm --network none --entrypoint container-toolchain-smoke skalary-autopilot
$probe = (Resolve-Path 'tests/autopilot/podman-agent-smoke.sh').Path
podman run --rm --pull=never --network none --http-proxy=false --cap-drop=ALL --security-opt=no-new-privileges --mount "type=bind,src=$probe,dst=/tmp/agent-smoke.sh,readonly" --entrypoint bash skalary-autopilot /tmp/agent-smoke.sh
```

The archive is disposable; remove its exact returned root after the dependent build/run finishes.
Layout fixtures validate its transport; they are not image-build or live native-host qualification.

On Windows or macOS, start the intended Podman machine and check `podman info` before launching.
Use the same Podman connection and image store for build, run and recovery. No Docker Desktop,
`docker` alias or daemon socket is needed. The `Dockerfile` name, `dockerfileExtensions` setting
and Docker build format are compatible with Podman; that format preserves the Bash `SHELL`
instruction. The in-image Podman CLI has no local engine. The devcontainer
does not grant access to the host engine by default. Run engine-dependent product tests on
a separately authorized host with the Podman API endpoint required by its Testcontainers client;
never mount an engine socket into an autonomous run.

The agent smoke runs the real `copilot --agent autopilot:autopilot` against a deterministic
loopback model fixture. It checks that the request contains the plugin's agent instructions,
not merely that a skill named `autopilot` is installed. No GitHub token is passed. It is not
proof of hosted inference or of an operator-qualified whole-plan run.
