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
  seven-child confirmation above; this addition began as a scaffold and did
  not itself grant implementation authority.
- Scope refinement in child planning, December 6, 2026: `/unatended` is intended
  to accept either an individual plan or an epic. The owning planning session
  reports revised criteria confirmed at
  `7552de742d879eb6df23f10f5c53b64c9ee40953`; the confirmed plan and accepted
  AI slices are integrated here. Confirmation grants no implementation or
  runtime authority.

## Child plans

<!-- child-plans:start -->
| Plan | Slug | Depends on |
|---|---|---|
| `0ebae0` | planning-execution-workflow _(archived)_ | — |
| `6f204e` | model-routing-copilot-fusion _(archived)_ | — |
| `7ec46a` | workflow-map-and-prompt-retirement _(archived)_ | — |
| `aa68a3` | review-workflows _(archived)_ | — |
| `c230cb` | unatended-epic-coordination _(archived)_ | — |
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
  8. **`c230cb — unatended-epic-coordination` (in progress)** — Plan a thin
     `/unatended` entry point that creates or reuses coordinator and plan sessions
     and coordinates either one plan or an epic. An epic run keeps two eligible
     plans in flight, replaces blocked work with ready independent work, and starts
     successors only when their dependencies are complete. Reuse existing `/ci`,
     autopilot, session, scheduling, integration, and factory-loop owners; do not
     create a second delivery engine. Report progress and delegated decisions,
     synchronize worktrees only when safe, and integrate verified work only within
     explicit permission and applicable human gates.
     The selected planning policy is to confirm delegation and whether merge is
     authorized once per run; it grants no permission to the current work. The
     owning child has confirmed its plan and gated factory handoff; steps 1.1
     and 1.2 are locally accepted. Step 2.1 was recovered with an operator-directed
     manual journal repair as recorded below; step 3.1 is locally accepted and
     separate human App qualification remains. No new
     dependency is declared. The skill does not rewrite child criteria, approve human-only
     steps, deploy, or close issues. The disclosed review limitation is that
     the earlier clean planning review covered the epic-only draft, not the
     later individual-plan addition.
- **Independence and sequencing:** The operator-preferred planning/execution sequence is 1 → 2 → 3 → 4 → 5 → 6 → 7. This is sequencing preference, not a dependency chain: children 1–5 and 7 are independently confirmable; child 6 depends on child 3 for the state it presents. No other child is a prerequisite for implementation work in another.
- **Validation proposal:** Each child should identify the smallest check that proves its acceptance criterion and report elapsed time including setup and waits. Target five minutes; go past ten only when the required evidence cannot be obtained with a shorter check, and state why.
- **Deferred decisions:** Define what qualifies as meaningful progress updates; assess which plan discussion records and effort/complexity estimates are missing; identify exact ADO capabilities and the repair policy; verify Copilot Evals/Vally migration compatibility; verify Fusion support per host/runtime; and scope canvas interactions. Resolve each in its owning child plan or record a stop condition if evidence is unavailable.
- **Non-goals:** Do not delete skill, agent, eval, or runtime instructions under the phrase “remove prompts.” Do not presume every current eval must migrate, that Fusion is supported on every runtime, or that ADO behavior matches GitHub. Do not add orchestration, schemas, adapters, or a new approval system merely to represent the plan.
- **History:** Archived plan `6e586b`, `assets/decisions.md`, was explicitly selected as historical context for provider work. Its DEC-7 closeout says future GitHub and ADO live trials are separate follow-ups with human write gates; local fixtures do not qualify either provider. This is provenance, not current criteria or authorization.

## Repair items

Before closing or archiving this epic, show the operator these items and their
current dispositions, including any still open or deferred. Record further
repairs here as they arise; this list does not itself authorize a repair.

- **Missing acceptance recovery (`0ebae0`) — open.** Step 2.1 was merged locally,
  but its automated journal acceptance was lost. The operator accepted the
  result; the decision is recorded at `5a056e19ad46b60a8b0e3bea79468c2b45eba646`.
  The existing resume guard still prevents continuation. Preserve the distinction
  between operator acceptance and the missing automated record.
- **Missing acceptance recovery (`c230cb`) — manually repaired.** Step 2.1 was
  merged locally, but the coordinator exited before journal acceptance. Under
  operator direction, commit `e342954779558edc23549012f470af489204fef2` appended
  a recovery record; `8a9f8516e50ee8cd42d05f4a216b5ba916b05c38` clarifies it
  was manually appended, not normal live acceptance. Resume now succeeds and
  seven focused step 2.1 cases passed again. The general recovery gap remains;
  do not infer that the failed original acceptance succeeded.
- **Missing acceptance recovery (`7ec46a`) — open.** The operator approved the
  local workflow-map merge at `83eb63ac18b197f6aaca31f2ae66dee90a198ed7`.
  The coordinator exited the live journal process before merging, so acceptance
  could not be recorded. The result remains merged but unaccepted; do not
  redispatch or re-merge it to conceal the missing record.
- **Reconciliation guard (`aa2edd`) — open.** The journal accepted a reconstructed
  result while reconciliation was incomplete. The operator accepted that result
  with its provenance recorded at `3fc0d460c200fb571a8b1d1390091d1c60c4ced1`;
  this does not retroactively validate the automated acceptance. Decide how to
  prevent the same guard bypass in future runs.
- **Live provider exercise (`aa2edd`) — unverified.** This checkout has no
  configured authenticated provider command; its existing fixture is simulated.
  A read-only check of `jIRI-san/qz#5` observed a real PR, but did not exercise
  Skalary's lifecycle. Do not describe that observation as live qualification.
- **Stale assignment closure (`7ec46a`) — local repair used.** The old assignment
  was truthfully closed at `a18bd74d5bc4d13a6fc18dae87ca816eb565ada8`. Its helper
  exists on the local repair branch at `cb384f6260f4ebc75e06a8197494ef1593819150`;
  decide whether to integrate or otherwise dispose of that repair before close.
- **Desktop launcher (`aa68a3`) — corrected locally.** Commit
  `8ab73c65e614cdb7c590976505d40a02cd1489bc` selects one discovered Application
  instead of invoking both `code.cmd` and `code` together. The focused regression
  reproduced the failure and passes with the fix. The operator reported a
  successful desktop rehearsal; provider step 1.2 and human step 1.3 remain
  pending. The selected review handoff includes the correction; it is not a
  new accepted plan slice.
