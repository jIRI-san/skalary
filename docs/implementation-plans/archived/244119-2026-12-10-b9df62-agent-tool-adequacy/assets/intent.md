# Intent

Inherited context from confirmed epic 244119 - skill-evolution, refined by this child's interview.
The current child agreement was confirmed on 2026-12-11 as recorded below; it does not authorize
installing tools or changing host permissions.

## Goal

Assess which tools each Skalary skill benefits from in Skalary, Klikety and QZ, then make small
Skalary-owned guidance or declaration changes that help skills use those tools when available and
use a suitable existing fallback otherwise.

## Desired outcome

Produce a compact per-skill assessment, grouping shared needs. Distinguish declared, exposed,
permitted and demonstrated access without a host-by-worker certification matrix. Use the existing
configuration owners and conditional instructions rather than adding a new setup framework.
Implementation changes stay in Skalary; Klikety and QZ are read-only reference contexts.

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

- Every published Skalary skill has a short useful-tool/fallback disposition, including "no change"
  where current tools suffice.
- Navigation and integration examples connect recommendations to real work in the three repositories;
  small read-only checks record actual results or explicit unavailable/untested limitations.
- Skills prefer relevant available tools without claiming configuration proves access, weakening an
  existing workflow requirement, or hiding fallback limitations.
- Existing setup guidance explains owner-managed App/CLI/VS Code differences without installing,
  authenticating, granting permissions, or changing Klikety/QZ.

## Non-goals

- A generic permission engine, automatic installation of all MCPs, or bypass of host permission/auth.
- Claiming a skills file grants tools or that one session's capabilities apply to every delegate.
- Storing secrets in the repository or copying native skills/agents into consumer discovery folders.
- Taking over the benchmark's comparison methodology or factory lifecycle.
- A complete live App/CLI/VS Code/worker/container qualification campaign.
- Changes to Klikety/QZ, personal host settings, credential stores or permission/approval settings.
- Replacing existing model, runtime, native-resource or execution fallbacks with a generic tool rule.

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

- Deliver the per-skill assessment and warranted Skalary-owned instruction/declaration improvements,
  with concise setup guidance and bounded examples. No forced configuration change when guidance
  already suffices. Read-only evidence limitations are acceptable when explicitly reported.
- The operator confirmed child requirements, risks and decisions through the normal final `/cip`
  gate on 2026-12-11; implementation has not started.

## Child planning clarification - 2026-12-11

- Source: operator in this child's planning conversation, answering the host/worker coverage question.
- Selected operator wording: "i do not want this to be too complicated, we should do more of an assesment what each skill in skalary can benefit fromusing and than making sure things are configured in a way, where the tools are available to the skills in configuration and/or mentined in a way \"if this tool is availablw, use it, otherwise use fallback approach\""
- Interpretation for the draft: assess each published Skalary skill's useful tools, reuse existing
  configuration owners where applicable, and add concise conditional tool/fallback guidance where
  availability depends on the host. Group shared needs instead of building a host-by-worker matrix
  or a new capability/permission framework.
- Disposition: the proposed exhaustive live-host demonstration approach is not selected. Detailed
  requirements, fallback conditions, and final child confirmation remain pending. Configuration
  intent is not permission to install tools, authenticate, or change permissions during planning.
- Open scope question, owned by this child's `/cip` interview: should useful-tool recommendations
  target maintenance of Skalary itself or skills operating in consuming repositories? This determines
  representative languages/tasks and prevents assuming C# LSP is relevant to every skill.
- Operator answer, 2026-12-11: "skalary, klikety and qz".
- Disposition: use Skalary, Klikety and QZ as the assessment's concrete repository contexts.
  This resolves the target-project question, not the scope of future cross-repository writes.
  Read-only discovery identifies configured repositories `jIRI-san/skalary`, `jIRI-san/klikety`
  and `jIRI-san/qz`; no consumer files have been changed.
- Pending question, owned by this child's `/cip` scope gate: deliver Skalary skill/configuration
  guidance with repository-specific setup instructions, or also include applying non-secret
  configuration changes to Klikety and QZ during later implementation?
- Operator answer, 2026-12-11: "Keep changes in Skalary".
- Disposition: resolved as DEC-1 in the proposed draft. Read-only reference use of all three
  repositories remains in scope; changes to Klikety/QZ are excluded. This supersedes the earlier
  scaffold's possible cross-repository setup improvement and exhaustive demonstration interpretation.
  Final planning confirmation is still pending.

## Final planning confirmation - 2026-12-11

- Source: operator in this child's planning conversation.
- Selected wording: "Confirm plan".
- Confirmed interpretation: approve the presented REQ-1 through REQ-5, DEC-1 through DEC-5,
  risks and design together, including the 4-8 hour implementation estimate and complexity 3/10.
  All published skills are assessed against Skalary/Klikety/QZ contexts; changes remain in Skalary.
  Useful optional tools have explicit fallback/limitation guidance without changing authority.
- Disposition: resolves the earlier pending child confirmation and scope questions. Preserve the
  interview records above as historical wording, not outstanding gates. Save and commit this plan;
  do not start implementation, install/authenticate tools, change permissions or publish.
