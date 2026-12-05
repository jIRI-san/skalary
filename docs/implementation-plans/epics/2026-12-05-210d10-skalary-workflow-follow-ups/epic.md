# 210d10: Skalary workflow follow-ups
<!-- epic-id: 210d10 -->
<!-- Folder naming: epics/<yyyy-mm-dd>-<6hex>-<slug> · epic-id is the canonical handle. New-Epic.ps1 fills these in. -->

## Goal

<!-- Capture selected operator wording separately from the confirmed interpretation. Record source/date when known. -->

- Source/date: Operator notes “Skalary workflow follow-ups,” December 3–4, 2026; follow-up request on December 5, 2026.
- Selected operator wording: “go through all the changes mentioned in the document and prepare a implemenatation plna for them”
- Confirmed interpretation: Create this epic as an index for seven focused child plans covering every follow-up in the notes, with only the declared planning/execution-to-canvas dependency. Each child `/cip` confirms its own criteria before implementation. Research proposals remain open until evidence supports a confirmed choice; this epic does not authorize implementation, publication, merge, or deployment.
- Prompt-removal decision: Retire all prompt-file entry points while preserving their workflows in skills. Retire `/can`, `/uan`, `/cdn`, and `/udn`; preserve `/uan`'s ADR-harvest behavior in the owning skill. Keep `/cr`, `/dr`, and `/design-notes` through their existing skills.
- Extension requested December 5, 2026: add `c230cb — unatended-epic-coordination`
  as an eighth planning child for the `/unatended` skill. Preserve the original
  seven-child confirmation above; this addition is a scaffold, not confirmed
  implementation criteria or new execution authority.

## Child plans

<!-- child-plans:start -->
| Plan | Slug | Depends on |
|---|---|---|
| `6f204e` | model-routing-copilot-fusion | — |
| `c230cb` | unatended-epic-coordination | — |
<!-- child-plans:end -->

Membership is the `<!-- epic: 210d10 -->` marker in each child `plan.md`; the table above is a generated
mirror that `New-Epic.ps1` rewrites. Run `Get-PlanState 210d10` for live rollup and the next unblocked
child plan.

The generated table reflects plans materialized in this worktree. Other existing
children remain in their coordinated planning worktrees until integrated; absence
from this local mirror does not remove them from the accepted epic cut.

## Decomposition notes

<!-- Record only epic-level boundaries, delegated discretion, deferred choices, and relevant history with provenance. -->

- **Child-plan cut**
  1. **Model routing and Fusion** — Trace shared model-policy consumers and explicit runtime pins; expose effective model, effort, context and fallback by task/runtime; verify Fusion tier names and support before changing defaults. Keep model tier separate from reasoning effort.
  2. **Workflow map and prompt retirement** — Draw the current workflow and ownership boundaries separately from proposed changes; remove prompt files and preserve supported workflows in skills. Confirm documentation, plugin manifests, generated catalog, and tests in the child plan. Current inventory found seven `*.prompt.md` files.
  3. **Planning and execution workflow** — Cover plan-only PRs, discussion/decision logging in `/cip` and `/ci`, effort/complexity coverage, orchestration progress reporting, focused validation budgets, and infeasible-approach handling. First inventory existing behavior; restore or add only demonstrable gaps. When an approach is infeasible, record the evidence, blocked steps, and work that remains usable. Continue an alternative only when it meets confirmed criteria within delegated discretion; otherwise pause affected work and dependents for scoped `/cip` reconfirmation while preserving independent authorized work.
  4. **Review workflows** — Qualify using Copilot's `/security-review` capability from `/cr` and add a `/review-pr` skill for local branch comparison and provider-specific human review. Keep host and provider boundaries explicit.
  5. **Eval-platform adoption** — Verify the Copilot App's Evals workflow and Vally relationship; compare it with Skalary's structural Pester and Waza tiers; plan migration from Waza to Vally and target Copilot Fusion for the migrated evals after verifying Vally support. Preserve Waza's current direct-model bindings until that child plan changes them.
  6. **Planning and execution canvas** — Show captured intent, decisions, open points, design, phases, steps, workers, containers and blockers using existing planning/execution state. The canvas is a view, not a second authority or approval path. Depends on the planning/execution workflow child establishing the state contract.
  7. **Provider-neutral PR lifecycle** — Qualify Azure DevOps end to end, portable layer resume, PR identity and uncertain-create reconciliation, same-target repair, and post-merge retargeting. Provider behavior and surviving review evidence must be verified before choosing a general repair policy.
  8. **`c230cb — unatended-epic-coordination` (scaffolded)** — Capture the requested
     `/unatended` skill: take over child reporting, make and log delegated decisions,
     monitor periodically, keep two eligible plans in flight, replace blocked work
     with ready independent work, and integrate verified finished work into `main`
     before safely synchronizing worktrees and starting successors. The proposed
     owner is a thin epic coordinator over existing sessions, scheduling, `/ci`,
     and integration tools. It does not replace those owners, rewrite child
     criteria, approve human-only steps, deploy, or close issues. No new dependency
     is declared: current tools already support the example; `/cip` must establish
     any actual prerequisite rather than assuming all sibling changes are needed.
     Per-run delegation versus separate merge approval remains open because the
     operator was unavailable to answer; no implementation admission is implied.
- **Independence and sequencing:** The operator-preferred planning/execution sequence is 1 → 2 → 3 → 4 → 5 → 6 → 7. This is sequencing preference, not a dependency chain: children 1–5 and 7 are independently confirmable; child 6 depends on child 3 for the state it presents. No other child is a prerequisite for implementation work in another.
- **Validation proposal:** Each child should identify the smallest check that proves its acceptance criterion and report elapsed time including setup and waits. Target five minutes; go past ten only when the required evidence cannot be obtained with a shorter check, and state why.
- **Deferred decisions:** Define what qualifies as meaningful progress updates; assess which plan discussion records and effort/complexity estimates are missing; identify exact ADO capabilities and the repair policy; verify Copilot Evals/Vally migration compatibility; verify Fusion support per host/runtime; and scope canvas interactions. Resolve each in its owning child plan or record a stop condition if evidence is unavailable.
- **Non-goals:** Do not delete skill, agent, eval, or runtime instructions under the phrase “remove prompts.” Do not presume every current eval must migrate, that Fusion is supported on every runtime, or that ADO behavior matches GitHub. Do not add orchestration, schemas, adapters, or a new approval system merely to represent the plan.
- **History:** Archived plan `6e586b`, `assets/decisions.md`, was explicitly selected as historical context for provider work. Its DEC-7 closeout says future GitHub and ADO live trials are separate follow-ups with human write gates; local fixtures do not qualify either provider. This is provenance, not current criteria or authorization.
