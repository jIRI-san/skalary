# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): clarified adequacy/setup intent and boundaries.
- [Configuration](../../../design-notes/architecture/skalary-config.design.md): existing configuration ownership and limits.
- [Native distribution contract](../../../architecture-notes/arch-install-confinement.md): native packages and explicit consumer setup.
- [Direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): worker/container capabilities are route-specific.
- Read during CEP: `plugins/code-review/agents/cr.agent.md`,
  `plugins/design-review/agents/dr.agent.md`, `plugins/autopilot/agents/autopilot.agent.md`,
  `.vscode/settings.json`; installed `skalary-config` catalog and read-only terminal-approvals output.
- Optional consumer of findings: [f98613 - model-harness-benchmark](../../244119-2026-12-10-f98613-model-harness-benchmark/plan.md).

## Child planning evidence - 2026-12-11

- Initial clean worktree HEAD equals the supplied scaffold base
  `8df098a7fe96fd035bfb7f100fb6f5e9199db612`. Existing b9df62 resolved through the installed
  CIP reader; Intent, Decisions and epic 244119 were accepted with no diagnostics.
- Operator choices are retained in `intent.md`: keep the assessment simple, use Skalary/Klikety/QZ
  as contexts, and "Keep changes in Skalary".
- [Configuration guide](../../../operator-guide/configuration.md): reuse its existing owner guidance;
  no new configuration facade category or writer.
- [Copilot customizations](../../../design-notes/project/copilot-customizations.design.md) and
  [Simplicity First](../../../design-notes/project/simplicity-first.design.md): thin agents,
  small skill entries, native/plugin-local ownership and no new framework.
- Current `plugins/**/SKILL.md` discovery found 16 entries. CR/DR agents declare
  `read, search, execute, edit, agent, todo`; autopilot has no explicit tools frontmatter.
  These are source observations, not proof of effective host access.
- `.vscode/settings.json` contains terminal auto-approval rules, not a complete tool inventory.
  No new approval rules are proposed.
- Configured repositories identify `jIRI-san/klikety` and `jIRI-san/qz`. Bounded read-only planning
  inspection used their `.github/copilot-instructions.md` and READMEs, plus Klikety's design-note
  index. Klikety describes Windows desktop navigation; QZ describes .NET job execution and explicitly
  labels parts of its overview aspirational. No runtime or capability demonstration occurred.
- `tests/skalary/SkillContracts.Tests.ps1` provides native metadata and
  `test:review-direct-contract` checks. `PluginScriptBundle.Tests.ps1` provides conditional
  registration/reference checks. `Run-UnitTests.ps1` accepts explicit `TestPath`/`TestName` selectors.
- Installed CIP assets own decision protocol, mandatory pre-confirmation review, model aliases and
  stage/validation helpers. Do not substitute publishing-checkout scripts for that planning owner.
