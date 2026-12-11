# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation or authorization to install tools or change host permissions.

## Goal

Determine whether Skalary agents have the tools they need on each supported harness, and make useful
repository-specific setup explicit without duplicating host controls.

## Desired outcome

Inventory what agents/skills declare, what the harness exposes and what actually works for selected
tasks. Use concrete LSP/MCP and worker examples to decide whether existing App/CLI/VS Code controls
are sufficient; improve and persist relevant repo setup only where demonstrated gaps warrant it.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Operator wording: "We need to have control over tools we give to agents and it needs to be part of the setup process and stored in the repo."
- Operator clarification: "so do we currently list to which tools of the particular platform/harness (copilot app, cli, vscode) do our agents and skills have access to?"
- Operator clarification: "we want to make sure we can give agents right amount of tools to work more effectivelly. like may be LSP to search code, or some mcps etc."
- Operator clarification: "we have control over that in the app/cli/vscode, but is that good enough, or do our agents feel limited in what they have access to?"
- Confirmed interpretation: adequacy review and practical setup, not primarily a restriction engine.
  Distinguish declared, available, authorized and demonstrably working capabilities. Evidence of a
  missing useful capability matters; an agent's subjective claim of limitation is insufficient.
- Scope/exception: inspect supported harnesses and relevant delegated/container routes. Repository
  setup stores non-secret configuration or references to host-owned setup, not credentials or invented
  guarantees that the host cannot enforce.

## Success signals

- The operator can see tool needs versus observed availability for a selected agent/harness route,
  including unknowns and differences between parent and worker.
- A representative code-navigation or integration task demonstrates a capability's usefulness or
  a concrete limitation instead of relying only on tool names.
- Setup uses the appropriate existing configuration owner and is reproducible for a selected repo;
  missing access has a clear actionable explanation rather than a silent fallback.

## Non-goals

- A generic permission engine, automatic installation of all MCPs, or bypass of host permission/auth.
- Claiming a skills file grants tools or that one session's capabilities apply to every delegate.
- Storing secrets in the repository or copying native skills/agents into consumer discovery folders.
- Taking over the benchmark's comparison methodology or factory lifecycle.

### Delegated discretion and deferred choices

- Independent child. Supply useful capability observations to f98613 without making that benchmark
  wait for a complete cross-host inventory.
- Interface: task/role needs -> native agent declarations, actual harness tool exposure and existing
  host/repository setup. Keep discovery, permission and successful use distinct.
- Observed starting point: CR and DR declare `read, search, execute, edit, agent, todo`; autopilot
  declares no explicit tool list. VS Code workspace terminal approvals are not a full capability
  inventory. No MCP JSON configuration was found by the scoped repository filename search; this says
  nothing about personal host configuration. The CEP session advertised C# LSP and MCP tools, not
  verified access for every worker or container.
- Requirement candidates: role/host capability inventory; useful workflow checks; explicit missing
  or unknown capabilities; repository-persisted setup using existing owners; documented host limits.
- Risks: schema differences between harnesses, unavailable/auth-dependent MCPs, language-server
  absence, parent/child isolation, excessive tool exposure, and stale inventories after host updates.
- Deferred choices, owner `/cip`: supported host/version scope, representative languages/tasks/MCPs,
  required versus optional capabilities, and which host settings can be persisted in-repo. If a
  host cannot expose or configure a capability, retain unknown/unsupported status and resolve the
  consequence before promising enforcement or functionality.

## Definition of done

- Deliver the evidence-led adequacy assessment, a demonstrated selected setup improvement where
  warranted, and repository-owned guidance/configuration with explicit runtime limitations.
  No live installation or permission change is authorized by this scaffold.
