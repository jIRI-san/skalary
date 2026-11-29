@{
    # Single source of truth for every tool the Tier-2 (waza) LLM-eval harness
    # provisions. Read by scripts/skalary/Ensure-EvalTools.ps1 (the ONLY provisioner)
    # via Import-PowerShellDataFile. Plan 0f666f REQ-1 / REQ-19 / REQ-21.
    #
    # InstallDir tokens resolved by Ensure-EvalTools at runtime (cross-platform):
    #   %LOCALAPPDATA% -> $env:LOCALAPPDATA (Windows)
    #   %HOME%         -> $HOME / $env:USERPROFILE
    # No other tokens are supported; the manifest holds no runtime-expanded paths.

    ManifestVersion = 1

    # waza eval-spec schemaVersion the shipped specs target. Ensure-EvalTools asserts
    # the pinned binary supports this and fails fast on mismatch (REQ-21 schema-compat).
    # The adversarial: block (REQ-23) requires >= 1.2; the PoC eval.yaml used 1.0.
    SpecSchemaVersion = '1.2'

    # Every entry is provisioned ONLY through Ensure-EvalTools. Present==pin -> OK;
    # present<pin -> run as-is (never auto-change); missing -> explicit-approval install
    # of the pinned version; newer-than-pin surfaced only via opt-in --check-updates.
    Tools = @(
        @{
            Name = 'waza'
            Version = '0.42.0'
            # 'exact': the pinned version is installed and byte-verified against the
            # committed Sha256 below (reproducible). Contrast gh's 'floor' policy.
            VersionPolicy = 'exact'
            Source = 'github-release'
            Repo = 'microsoft/waza'
            Tag = 'v0.42.0'

            # copilot-sdk (the headless Copilot executor) is embedded in the waza
            # binary — no separate pin or install.
            Embeds = @('copilot-sdk')

            # The stock install.ps1 / install.sh pull *latest* and are NOT used.
            # Assets are resolved from the pinned release by <os>-<arch> key below.
            InstallMethod = 'download-binary'

            # Committed SHA256 constants (DR-20 / REQ-21) applied to BOTH online
            # downloads and OfflinePath vendored binaries. Provenance: the release's
            # published checksums.txt (a pin bump re-derives these from that file).
            ChecksumProvenance = 'https://github.com/microsoft/waza/releases/download/v0.42.0/checksums.txt'

            Assets = @{
                'windows-amd64' = @{
                    File = 'waza-windows-amd64.exe'
                    Sha256 = '33bba90738e82fd7bfdc707ee8cfbf1f078b861c4d9488f8e972a6f4de4d9844'
                    BinaryName = 'waza.exe'
                    InstallDir = '%LOCALAPPDATA%/Microsoft/Waza'
                }
                'windows-arm64' = @{
                    File = 'waza-windows-arm64.exe'
                    Sha256 = 'aa0ee85296cdd864a57b271dd3f82933bd1238a012f2c64bd6cf18f547dc53d9'
                    BinaryName = 'waza.exe'
                    InstallDir = '%LOCALAPPDATA%/Microsoft/Waza'
                }
                'linux-amd64' = @{
                    File = 'waza-linux-amd64'
                    Sha256 = '9865ce51080d005e34db343bda2d63280de864a30f9a95d6c986bf026935b40f'
                    BinaryName = 'waza'
                    InstallDir = '%HOME%/.local/share/waza/bin'
                }
                'linux-arm64' = @{
                    File = 'waza-linux-arm64'
                    Sha256 = 'c799144b16d1dbebb3cd065501a320517a229bf90f23a92cde19633448666647'
                    BinaryName = 'waza'
                    InstallDir = '%HOME%/.local/share/waza/bin'
                }
                'darwin-amd64' = @{
                    File = 'waza-darwin-amd64'
                    Sha256 = '716d6653b4d62c69cc7f5a4b272a381cd6ec7476a56fafde8dfad6d74592e66a'
                    BinaryName = 'waza'
                    InstallDir = '%HOME%/.local/share/waza/bin'
                }
                'darwin-arm64' = @{
                    File = 'waza-darwin-arm64'
                    Sha256 = '4bf97aff186753b945ac16f7101ae22be791e5b4cd040dad69a3b88211c1cfe9'
                    BinaryName = 'waza'
                    InstallDir = '%HOME%/.local/share/waza/bin'
                }
            }

            # Vendored/internal-feed binary for air-gapped ADO agents (RISK-2). Same
            # committed-checksum verification as online. $null = online-only for now.
            OfflinePath = $null
        }

        @{
            Name = 'gh'
            # 'floor': gh is provisioned through the OS package manager, which supplies
            # its own package signing and resolves to the feed's current build — a
            # committed Sha256 is neither available nor applicable here. MinVersion is
            # the enforced floor; Version records the latest known-good at pin time.
            # Downstream (Ensure-EvalTools) branches on VersionPolicy: 'floor' means
            # present>=MinVersion runs as-is, missing installs the manager default,
            # and no checksum step runs. This is the documented divergence from waza's
            # 'exact' + committed-checksum path.
            VersionPolicy = 'floor'
            MinVersion = '2.60.0'
            Version = '2.96.0'
            Source = 'package-manager'

            # gh is the PRIMARY seamless token source (`gh auth token`, OAuth
            # auto-refresh) consumed by Resolve-EvalToken.ps1 (REQ-2). Provisioned
            # per-OS via the native package manager, not a raw binary download.
            Install = @{
                'windows' = @{ Manager = 'winget'; Id = 'GitHub.cli' }
                'linux' = @{ Manager = 'apt'; Id = 'gh' }
                'darwin' = @{ Manager = 'brew'; Id = 'gh' }
            }

            OfflinePath = $null
        }
    )

    # Present-only baseline: these MUST already exist (autopilot/dev images ship them);
    # this manifest never installs them, it only version-checks.
    VerifyOnly = @(
        @{ Name = 'pwsh'; MinVersion = '7.0' }
        @{ Name = 'Pester'; MinVersion = '5.0' }
    )
}
