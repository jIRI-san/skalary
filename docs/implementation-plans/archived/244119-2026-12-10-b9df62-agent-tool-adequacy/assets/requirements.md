# Requirements

Confirmed by the operator with the complete planning agreement on 2026-12-11.

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | Assess each published Skalary skill against useful work in Skalary, Klikety and QZ. | `file:docs/operator-guide/configuration.md#contains:Tool adequacy` plus `review:cr`: compare assessment skill names with current manifest-declared SKILL.md entries (16 at planning base). Each has task benefit, useful capability, existing fallback and change/no-change rationale. Shared groups are allowed, missing skills are not. Recommendations cite task/source examples rather than tool names alone. | 1.1, 2.1 |
| REQ-2 | Add useful conditional guidance without changing task authority or acceptance. | `review:cr`: inspect changed skill/agent instructions against DEC-3. Cover optional-tool usable, absent/unsupported, failed/denied and insufficient-fallback cases. Preserve read-only roles, required helpers and current routing; acknowledge semantic-search limitations. Run the existing narrow skill-contract selector below for edited native entry points. | 1.2, 2.1 |
| REQ-3 | Explain setup through existing owners and make only warranted Skalary-owned declaration changes. | `file:docs/operator-guide/configuration.md#contains:Tool adequacy` plus `review:cr`: document known App/CLI/VS Code setup owners, distinguish declared/exposed/permitted/demonstrated access and label unsupported or unknown facts. Any changed declaration uses the evidenced host schema and a concrete task benefit; configuration is not claimed as runtime proof. Guidance-only delivery is valid. No personal settings, permission changes, installs, credentials or Klikety/QZ writes. | 1.2, 2.1 |
| REQ-4 | Ground guidance in small read-only task examples rather than a cross-host matrix. | `review:cr`: examine navigation and integration examples in the Tool adequacy section. Each names repository/task, exact source revision or observed dirty state, tool/host when observed, result and fallback limitation. Include a local definition/reference task using existing search/read tools; try LSP or an already-exposed MCP only where suitable and permitted, otherwise mark it untested/unavailable. Integration example may use existing authenticated read-only gh or MCP; if neither is usable, record the missing evidence and owner action, not fabricated success. No benchmark or new worker run. | 1.1, 1.3, 2.1 |
| REQ-5 | Keep changes small, installable and confined to Skalary. | `review:cr`: inspect the complete diff for DEC-1/DEC-2/DEC-5 scope and updated directly affected design notes. New referenced assets, if unavoidable, are declared in the owning existing plugin; no sibling-cache or consumer-checkout dependency. Run focused metadata and any affected manifest/bundle checks, using existing publisher generators only when payload changes require them. | 1.2, 2.1 |

## Validation selectors

- For changed native entry points:
  `scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\SkillContracts.Tests.ps1 -TestName '*allows model invocation for every native skill*','*test:review-direct-contract*'`.
  The typed existing guard is `test:review-direct-contract`; the metadata selector checks all
  published skills without making a runtime availability claim.
- If adding/changing declared payloads or generated script bundles:
  `scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\PluginScriptBundle.Tests.ps1 -TestName '*test:bundle-registered*','*test:bundle-references*'`.
  Evidence: `test:bundle-registered`, `test:bundle-references`. Reuse existing plugin-specific
  validation for a changed host declaration; do not invent schema fields or add a new validator.
- `review:cr` is the current implementation review of the exact final diff and recorded task results,
  not this planning review or a persisted historical report. File markers prove presence only.
- Target five minutes for focused deterministic validation including setup; before ten minutes,
  explain why narrower checks cannot prove the affected criterion or report incomplete evidence.
  This does not relax command deadlines or require a cross-host demonstration.
