# Design - confirmed 2026-12-11

## Outcome and proposed behavior

Assess each Skalary skill, then change only guidance or existing declarations that have a concrete
benefit. Add a compact `Tool adequacy` section to `docs/operator-guide/configuration.md`: per-skill
disposition, grouped useful capabilities/fallbacks, known setup owners and bounded task observations.
This is readable documentation, not a machine-readable capability database.

The current 16 entries are architecture-notes, autopilot, cep, ci, cip, cr, design-notes, dr,
factory-loop, process-pr-comments, rcs, review-pr, skalary-config, unatended, work-hierarchy-sync and ws.
Resolve the current manifest inventory during implementation rather than hard-coding this count.

Use Skalary for PowerShell/Markdown/native-plugin work, Klikety for Windows/.NET navigation and QZ
for .NET/backend/web task context. Read exact local source before recommending a tool; the consumer
READMEs are context, not proof of implemented behavior. A browser tool is not a replacement for
Klikety's native desktop verification. No source changes, application launch or service startup in
either consumer is part of this plan.

## Components and boundaries

- **Assessment:** existing configuration guide owns the human-readable map (REQ-1, REQ-3, REQ-4).
  Every skill gets a disposition; groups avoid repeating the same search/read/Git advice.
- **Instructions:** affected `plugins\<owner>\skills\<skill>\SKILL.md` or existing local assets
  carry a short rule when it improves actual task selection. Keep plugin-local ownership; no new
  shared dependency or blanket MCP recommendation (REQ-2, REQ-5).
- **Declarations/setup:** inspect CR/DR tool metadata, autopilot's absent explicit tool list and
  relevant existing repo setup. Preserve host-specific semantics. Change a declaration only when a
  demonstrated omission and supported schema warrant it; otherwise document the owner and limit.
  No new settings authority or permission/approval changes (REQ-3).
- **Documentation:** update `copilot-customizations.design.md` and any other directly affected
  design note. Keep unrelated model-routing content and sibling plans untouched (REQ-5).

## Caller-visible interface changes

No new programmatic API, configuration schema or runtime boundary. The caller-visible change is
tool-selection guidance within existing skills, bound by REQ-2/REQ-3 and DEC-3.

**Caller/owner/shape:** operator requests a source explanation or review -> existing skill receives
task and current host tools -> it chooses an appropriate read-only tool -> reports the source-backed
answer and any coverage limitation. The skill hides tool choice, not access control.

**Success:** a C# definition/reference question in a reference checkout can use exposed, permitted
LSP when that language/workspace is supported, then inspect returned source. Without usable LSP,
scoped file/symbol search plus direct reads may answer the bounded question.

**Failure:** if only text search is available and the task needs complete semantic references,
report that missing proof. A denied operation is not retried through another route to evade access.
Required native helpers and model/runtime routes retain their existing stop behavior; optional-tool
fallback guidance does not replace them.

**Integration example:** an issue/PR read needed by an existing skill can use its existing `gh`
owner or an exposed, permitted MCP where the skill/host supports it. Keep precedence and account
selection with the existing owner. Missing authentication is a limitation, not permission to log in
or request broader access. No provider writes are part of these examples.

## Program flow

Read manifest skill list and relevant task sources -> write compact assessment -> improve only
affected guidance/declarations -> exercise bounded read-only examples -> focused checks and final
current-source review. No host scheduler, scanner, registry or extra approval gate.

```mermaid
flowchart LR
    A[Read skills and task sources] --> B[Write compact assessment]
    B --> C[Improve affected guidance]
    C --> D[Check bounded read-only examples]
    D --> E[Focused checks and final review]
```

The first usable slice is a reader finding a skill's useful tools and fallback in the configuration
guide, backed by a concrete Skalary source-navigation example. This works locally without an MCP,
new installation or consumer mutation. Later examples refine the same guidance, not a new platform.

## Tradeoffs and open choices

- Per-skill coverage is complete; host/worker qualification deliberately is not. Known declarations,
  exposed tools, permissions and observed success remain separate; absent evidence is unknown.
- Recommendations can be useful without live LSP/MCP proof. Such tools stay explicitly untested;
  only actual local example results are called demonstrated. This is not a benchmark.
- Existing non-secret configuration may need no edits. Clear instructions and owner-specific setup
  guidance satisfy the requested outcome without forcing extra settings.
- Implementation chooses exact source symbols/examples and concise wording within these limits.
  New dependencies, consumer writes, installation, permission changes or an unsupported host schema
  stop the affected change for the operator; no speculative setup or broad retry campaign.
- No unresolved scope choice remains after the operator's "Keep changes in Skalary" selection.
  The operator confirmed requirements, risks, decisions and this design together on 2026-12-11.

## Planning estimates

**Rough implementation effort:** 4-8 hours. Assumes the 16 skills can share a few tool-need groups,
existing local read/search/Git tools suffice for bounded examples, and no new packages or runtimes
are needed. This is a planning estimate, not measured duration.

**Complexity:** 3/10. Mostly instruction/documentation work. Host-specific declarations and preserving
mandatory workflow semantics require care; unavailable runtime evidence stays a documented limit
rather than expanding the implementation.
