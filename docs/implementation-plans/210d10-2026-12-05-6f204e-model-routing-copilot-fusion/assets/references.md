# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- `docs/design-notes/.design-notes.md` — repository design-note governance and index.
- `docs/design-notes/project/simplicity-first.design.md` — prefer the smallest local policy change over new settings machinery.
- `tools/model-allowlist.psd1` — current aliases, role effort, host mappings, and fallback policy.
- `scripts/skalary/Sync-ModelBindings.ps1` and `scripts/skalary/Test-ModelAllowlist.ps1` — generated binding owner and validator.
- `plugins/autopilot/scripts/launch.ps1`, `launch-host.ps1`, `launch-container.ps1`, `launch-sandbox.ps1`, `container-entrypoint.sh`, `ci-container-entrypoint.sh`, and `prepare-env-file.ps1` — ordinary, whole-container, and retained App model, effort, and context routing.
- `plugins/create-implementation-plan/skills/cip/SKILL.md`, `plugins/continue-implementation/skills/ci/SKILL.md`, `plugins/code-review/skills/cr/SKILL.md`, and `plugins/design-review/skills/dr/SKILL.md` — current native alias dispatch guidance.
- `docs/architecture-notes/arch-direct-workflow.md` — admitted native revision, runtime isolation, and execution-mode boundaries.
- `plugins/continue-implementation/skills/ci/assets/app-coordinator.md` — current App `/ci` worker model pin.
- `plugins/skalary-config/skills/skalary-config/scripts/Read-SkalaryConfig.ps1` — existing read-only `models-reviews` and `autopilot` configuration categories.
- `tests/skalary/ModelAllowlist.Tests.ps1` and `tests/autopilot/ModelConfiguration.Tests.ps1` — focused coverage for generated models, role effort, aliases, and launcher arguments.
- [Choosing a model in GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/use-copilot-cli/choose-a-model) — Fusion CLI selection syntax and tiers.
- [About GitHub Copilot Fusion](https://docs.github.com/copilot/concepts/models/copilot-fusion) — tier semantics and Fusion's runtime-router behavior.
- Current Copilot App `create_session` contract — exposes concrete model IDs and Auto tiers, but no explicit Fusion tier selection; verify again at execution because the host contract can change.
- Existing VS Code qualification evidence at commit `a5dbf8f3591c9889371abe5bf65ade476257d799`, `assets/qualification-vscode.md` — unversioned IDs are expressible, but `model: auto` does not establish Fusion Standard; the stop and evidence remain unchanged.
- Preserved Native/Autopilot evidence at commit `f815b726d5260592a69dd2376c4d7212cf06abc2`, `assets/qualification-cli-native-autopilot.md` - observed CLI 1.0.122-1 parser shapes, App-native task API limitations, and mode source handoffs. Historical evidence-only result, not accepted implementation or live/container/Sandbox qualification. The December 6 coordinator-relayed operator decision removes missing qualification as an implementation blocker only through the scoped criteria confirmation; it does not rewrite this evidence.
- Coordinator-reported operator screenshot — Copilot harness selected; the Fusion UI shows Standard selected and High available. This establishes visible controls only, not effective routing or delegated inheritance.
- `docs/implementation-plans/epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md` — approved child scope and Waza-to-Vally ownership boundary.
