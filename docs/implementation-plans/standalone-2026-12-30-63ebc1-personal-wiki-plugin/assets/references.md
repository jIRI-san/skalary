# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- `docs/design-notes/project/simplicity-first.design.md`: prefer explicit local operations and readable Markdown over a new service or general framework.
- `docs/design-notes/architecture/plugin-registry.design.md` and `docs/architecture-notes/arch-install-confinement.md`: native bundle/catalog ownership, source-relative payloads, and no automatic consumer scaffolding.
- [Stable Work IQ plugin 3.7.3](https://github.com/microsoft/work-iq/tree/main/plugins/workiq): hosted MCP availability depends on tenant configuration and permissions. [Calendar windows](https://github.com/microsoft/work-iq/blob/main/plugins/workiq/skills/workiq/references/calendar-read-work-iq.md) and [Teams meetings](https://github.com/microsoft/work-iq/blob/main/plugins/workiq/skills/workiq/references/teams-meetings-work-iq.md) describe candidate and artifact reads; documented attendance reporting is organizer-only.
- [Obsidian data storage](https://obsidian.md/help/data-storage) supports portable local Markdown vaults. [PARA](https://www.buildingasecondbrain.com/para) informs active versus archived topics without adopting a folder taxonomy.
- [QMD](https://github.com/tobi/qmd) illustrates local keyword/vector retrieval without paid search calls, but adds a runtime and local model setup; not selected.
- Installed App automation guidance and local workflow schema: local time and machine/App availability; fresh sessions for app-wide jobs; native cron for the cadence; configuration/activation separate from planning.
- Installed Copilot SDK extension guide and canvas type definitions, plus `docs/design-notes/architecture/planning-execution-canvas.design.md`: native packaged, request-activated SDK canvas with bounded loopback views. Use the installed API and current publisher pattern at implementation time; personal wiki review writes need their own scoped authorization.
- `docs/operator-guide/README.md` commands by host and the [Agent Skills specification](https://agentskills.io/specification): package ID and skill name are distinct; lowercase hyphenated skill names fit native discovery without alias infrastructure.
- `docs/design-notes/architecture/skalary-config.design.md`: the planning canvas's existing per-user setting lives in the Copilot configuration directory, outside Git, with an explicit edit and no unrelated writes.
