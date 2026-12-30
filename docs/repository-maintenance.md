# Repository maintenance

This is an advisory record. Current source and current gates remain authoritative.

## Source and scope

<!-- rcs:source:start -->
Source commit: 1baaaca0b844887dd9c384e228e135b29fd3d100
Dirty worktree paths: none
<!-- rcs:source:end -->

## Survey

<!-- rcs:survey:start -->
### 2026-12-18: Copilot harness compatibility

Compared repository-wide instructions, VS Code workspace approvals, 16 skill declarations, three agent declarations, 15 publisher packages, one canvas registration, and selected interaction/PR ownership routes with native App, CLI, and VS Code behavior. The catalog has no declared hooks, MCP, LSP, rules, or commands competing with the host. No tracked project skill/agent/prompt mirror was found. Ordinary App CI already lets the host own the mode and the coordinator own one implementor; do not replace this with a second scheduler, generic orchestration layer, or copied plugins.

Plan inventory: 64 archived plans, zero active plans, no index errors; five epics, four archived. Relevant unarchived epic `244119` is complete (five archived children, 39/39 steps), so it provides prior scope but not an active corrective plan. No plans or epics were changed.

### 2026-12-16: Publisher instruction optimization

Inspected all 15 publisher manifests, all 16 skill entry points, the three packaged agents and the canvas-only plugin handoff. Traced the relevant routes into existing guides and helper contracts. The index has 64 plan directories, five active. The existing local PR-comment reader and approval-flow work was preserved and is excluded from before/after measurements.

`/ci` fell from 22,012 to 11,610 bytes and `/cip` from 13,383 to 11,392. The existing cap remains 12,000 bytes. Across 15 comparable skill files, entry text fell from 128,374 to 112,389 bytes (12.5%). These are instruction bytes, not measured token use, latency, or live adherence. Coordinated and opt-in instructions remain available to their owners.

### Earlier journal and plugin survey (2026-12-15)
Outcome-first review of Skalary's publisher checkout, clean at the audited revision. Surveyed all 15 plugin manifests and 16 skill entry points, tracing `/cip`, `/ci`, autopilot, CR/DR, and their observer and delivery handoffs. The index found 63 plan directories, including an active/archive duplicate for `b9df62`; all 61 on-disk coordination journals across 13 plans were parsed (425 events). The two immediate source corrections are direct Sol for new ordinary local App CI kickoffs and result-only review for ordinary exact-source App archives. Broader simplification below is proposed, not implemented.
<!-- rcs:survey:end -->

## Coverage

<!-- rcs:coverage:start -->
### 2026-12-18: Harness compatibility evidence

- Source survey: `.github/copilot-instructions.md`, `.vscode/settings.json`, marketplace and publisher manifests, all skill/agent headers, relevant design and operator notes. Traces: command dispatch, context/approval handling, index loading, and PR write ownership. Only canonical publisher content was surveyed; installed payloads, cache, and retired consumer copies were excluded. Native registry metadata was read for registration and version provenance only.
- Local CLI `1.0.126-4`: `copilot help commands`, `copilot skill list --json`, `copilot instruction list`, and `copilot plugin list --json`. Exact CLI name overlap: only `autopilot`, which is hidden from the skill picker by its declaration. The instructions list reports the root instructions; it does not prove reference expansion. Six enabled installations had a lower version than this publisher snapshot. No installations or settings were changed.
- Copilot App `1.8.0`: app identity observed; App picker dispatch, forked skill identity, interactive approvals, Agent Merge races and canvas UI were not exercised. Current VS Code behavior is documentation-backed; no VS Code session ran. GitHub-hosted code review, other installed plugins, enterprise policy, consumer overrides and broad workflow/runtime qualification are unverified. No premium eval, tests, PR writes, or App automation runs were started.
- Public references: [App slash commands](https://docs.github.com/en/copilot/reference/github-copilot-app-reference/slash-commands), [App built-in skills](https://docs.github.com/en/copilot/reference/github-copilot-app-reference/built-in-skills), [Agent Merge](https://docs.github.com/en/copilot/how-tos/github-copilot-app/managing-issues-and-pull-requests#merging-a-pull-request), [CLI custom instructions](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-custom-instructions), [CLI plugin format](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-plugin-reference), [VS Code skill reference](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference), and [VS Code approvals](https://code.visualstudio.com/docs/agents/run/approvals).

Each new item is pending. Scoped dispositions: correct through the owning skill/docs and existing `/cip` handoff if selected; accept intentional behavior or decline with explicit rationale; or defer for the named host evidence. No decisions were inferred or recorded.

### 2026-12-16: Plugin-by-plugin disposition

| Plugin | Result |
|---|---|
| `continue-implementation` | Move coordinated awareness, branched evidence, retained launches and archival to one on-demand, declared asset. Ordinary local work remains direct. |
| `autopilot` | Correct the ordinary App route to the current session; read the CIP choice protocol only at an actual gate. Keep exit 42 and worker ownership. |
| `create-implementation-plan` | Defer opt-in unattended/issue detail and scope protocol reads. Document separate epic scaffold and attach calls. |
| `code-review` | Remove duplicate model advice from CR. The separate review-pr handoff retains exact endpoints and provider/desktop access limits. |
| `design-review` | Read shared VS Code model guidance only during model selection. Keep the read-only, scope and verdict guards. |
| `architecture-notes` | Review reports a missing index without scaffolding; only requested harvest requires a finalized plan. Keep human lock promotion. |
| `design-notes` | Unknown command asks for intent instead of bootstrapping files. Explicit init and create/update bootstrap behavior stay intact. |
| `factory-loop` | Only read the selected route's guide. Loopback demos do not load live provider contracts; merge and production gates stay intact. |
| `planning-execution-canvas` | No skill entry to trim. Plan-first read-only presentation already separates live observations from history. |
| `process-pr-comments` | Separate preexisting local reader and two-approval workflow fix preserved. No installation or posting during this pass. |
| `repository-maintenance` | Remove wording that makes independent review sound obligatory for CIP handoffs; explicit archive and disposition gates stay intact. |
| `skalary-config` | Move optional admitted-request schema into its existing catalog. Routine reads do not ask for effective settings. |
| `unatended` | Load the visit guide when scheduling, observing or accepting a result, not for simple plan admission. Retain owner and finite-visit boundaries. |
| `work-hierarchy-sync` | Reuse supplied scope and ask only for missing values using the active host. Keep exact-digest approval for remote writes. |
| `workshop` | Prototype handoff does not invent an independent review gate. Preserve isolated worktrees and operator selection. |

Scope was entry instructions, selected guides and affected contracts, not all implementation internals. Installed consumer payloads, premium evaluations, live App behavior and provider effects were not audited or exercised. Existing epic rollup cases call `New-Epic.ps1` with scaffold and attachment arguments together and fail parameter binding. The script was untouched; the targeted retained-route instruction test passes. Coordinated environment acknowledgment remains a separate policy choice. The `9d02b9` recovery defects and confirmed review are separate from this pass.

### Earlier plan-journal coverage
| Journaled plan | What the record supports | What to keep or change |
|---|---|---|
| `f98613` (13) | Two missing publisher write closures caused redispatch; strict host proof blocked offline progress; later review caught actual candidate-helper/guide mismatch. | Keep benchmark qualification opt-in and separate from delivery; put generated outputs in the initial slice scope. |
| `6f204e` (11) | Worker allocation did not establish exact kickoff or effective settings; retries and VS Code requalification followed, including one stale journal Verify list. | Use the direct model request for new ordinary App work; record opaque settings as unknown, not as action items. |
| `04acc4` (8) | The first public lifecycle proof exhausted a 60-second run; a subsequent route did deliver a Podman demo. At 6/6, clean CR and archive collided over `final.md`. | Bound the first proof to the caller-visible result; reuse compatible evidence; use report-free archive, not another run. |
| `bda2c6` (5) | Three route-inventory review failures preceded acceptance. Session history then shows native source preparation, settings rechecks, a tracked-report conflict and a Windows test that invoked Bash. | Review the smallest working route; don't test unrelated hosts or treat missing attestation as missing outcome. |
| `c230cb` (5) | Two final CRs caught real relay/deadline effects; separate acceptance failed on result shape and later an incomplete test runner. | Keep effect-boundary checks, prove them in the slice that adds the effect, avoid extra terminal redispatch for tooling errors. |
| `0ebae0` (4) | Bare agent selector failed and one required diagnostic was outside the worker scope. | Preflight the actual selector and declared closure once, not every host. |
| `b9df62` (4) | Admissions omitted plan/distribution files and encountered installed payload mismatch; all four steps later archived. Current duplicate IDs block lookup. | Reconcile the duplicate with the owner and enumerate generated writes before dispatch. |
| `559ac3` (3) | Owner review found omitted decision projection; human App qualification was explicit. Later session history shows 8/8 complete but finalizer could not bind installed resources using the snapshot helper. | Preserve planned human walkthrough; don't rerun it or treat unavailable provenance as an outcome failure. |
| `7ec46a` (2) | Unsupported-host parity and rendered-map proof were named criteria; rendering was later verified, while human merge remained withheld. | Confirm which environment and rendered result matter before implementation; retain merge permission. |
| `7f4904` (2) | Planning agreement reached successful exact-source archive after a separate finalizer; no repeat review or external effect is recorded. | Counterexample to universal failure; keep scoped reconfirmation, not another assignment by default. |
| `aa68a3` (2) | Both narrowly scoped local/security-doc slices integrated without a recorded refusal. | Keep risk-selected review for actual changes; don't generalize a universal gate from it. |
| `6e586b` (1) | Real defects included counting bookkeeping as proof, losing a prior effect, and including unrelated edits in a review layer. Several later pilots had explicit human gates. | Keep progress tied to a runnable result, reconcile real effects, and preserve explicit publication/human boundaries. |
| `e1dc74` (1) | Asset links were mistaken for open steps at 2/2; the corrected checker accepted the existing archive without rerunning the review. | Use the plan owner's checklist parser; distinguish mechanical recovery from invalidated evidence. |

Journal summaries are not live evidence or exhaustive timing. Relevant local and cloud session history supplied missing context for `bda2c6`, `04acc4` and `559ac3`; it is not a causal comparison of models. Installed payloads, untracked historical branches, premium evals, live App/container behavior and unrelated plugin internals were not audited. Read-only canvas/review tooling and explicit merge, push, deploy, lock and issue-sync permissions do not own ordinary `/ci` completion.
<!-- rcs:coverage:end -->

## Findings

<!-- Findings are append/preserve only; unseen entries are never resolved or removed. -->

<!-- rcs-finding: RCS-Epic-Archive-Link-Guard -->
### RCS-Epic-Archive-Link-Guard - Epic archival can rewrite a linked epic.md target
**Category:** drift
**Subject:** Epic archival can rewrite a linked epic.md target
**Scope:** scripts/skalary/Archive-Epic.ps1 and scripts/skalary/New-Epic.ps1
**Citations:** docs/design-notes/architecture/plan-workflow.design.md:37-39; scripts/skalary/Archive-Epic.ps1:66-71; scripts/skalary/Archive-Epic.ps1:107-119; scripts/skalary/PlanState.psm1:1627-1628; scripts/skalary/New-Epic.ps1:400-404; scripts/skalary/New-Epic.ps1:330-332; scripts/skalary/New-Epic.ps1:73
**Expectation or rationale:** Plan-workflow guidance says Archive-Epic refuses linked sources; the archive flow should not follow a link outside its confined repository while refreshing or moving an epic.
**Current behavior / reachability:** Archive-Epic validates that the epic directory itself resolves physically and that epic.md exists, but it does not validate the physical target or reparse status of epic.md. Inventory reads epic.md through the path. After operator confirmation, Archive-Epic invokes New-Epic to refresh the generated child table; New-Epic rewrites the supplied epic.md path with Set-Content. If epic.md is a file symlink to a writable external file, this refresh follows the link and overwrites its target before the epic directory is moved.
**Impact:** An explicit archive action can overwrite a file outside the repository, violating the documented linked-source guard and physical confinement expectation.
**Exceptions / counter-evidence:** The epic directory itself is checked for physical-path equality, archive destination and child completion gates are enforced, and ShouldProcess requires operator confirmation. Those checks do not validate epic.md or nested entries.
**Uncertainty and coverage limits:** Static source trace; no linked-file fixture was executed. The path flow follows Test-Path/Get-Content/Set-Content at the cited locations; creating a Windows file symlink may require privileges. ArchiveEpic.Tests.ps1 covers completion, active children, destination collisions, and WhatIf but has no linked epic.md case.
**Recommended action:** Route a corrective change through /cip: reject reparse/link targets for epic.md and moved epic entries before New-Epic refresh, and add a temporary-repository regression test proving a linked epic.md is refused without changing its target. Preserve the existing operator confirmation gate.
**Benefits:** Prevents an archive-triggered write through a linked epic file and aligns the implementation with the documented archive guard.
**Tradeoffs:** Adds focused path validation and a link-capable test fixture; behavior stays unchanged for ordinary epic folders.
**Effort:** 3/10
**Complexity:** 3/10

<!-- rcs-finding: RCS-Epic-33b1f9-Archive -->
### RCS-Epic-33b1f9-Archive - Completed epic 33b1f9 remains in the active epic inventory
**Category:** unfinished-work
**Subject:** Completed epic 33b1f9 remains in the active epic inventory
**Scope:** docs/implementation-plans/epics/2026-08-02-33b1f9-workflow-machinery-hardening
**Citations:** docs/design-notes/architecture/plan-workflow.design.md:37-39; docs/implementation-plans/epics/2026-08-02-33b1f9-workflow-machinery-hardening/epic.md:32-42; scripts/skalary/Archive-Epic.ps1:85-106; scripts/skalary/PlanState.psm1:2444-2576
**Expectation or rationale:** Completed epic indexes move under docs/implementation-plans/archived/epics after their child table is refreshed; Archive-Epic is the existing operator-controlled route.
**Current behavior / reachability:** The epic remains under the active epics directory. Its live rollup is complete (9/9 children complete), all nine child plans are archived, the archive destination is absent, and the epic directory is not a reparse point. The checked-in child table also marks all nine children archived. Archive-Epic has not been run because archival requires a separate operator choice.
**Impact:** The active plan inventory continues to include a completed epic, adding stale work to current navigation and epic selection.
**Exceptions / counter-evidence:** Archived child ca8ba8 has an unchecked finalization step and 5/6 checklist progress; current rollup counts archived children as complete. No conclusion is drawn that the historical step was executed. The epic archive script still needs to refresh its generated child table and recheck live gates.
**Uncertainty and coverage limits:** No Archive-Epic WhatIf or mutation was run before operator selection. The source tree was checked for an existing destination and a linked epic directory; final gates must be rerun if archival is selected.
**Recommended action:** Offer a separate archive decision. If selected, rerun the current gates, invoke Archive-Epic.ps1 for 33b1f9, verify the resulting archived epic path, and only then record the successful handoff. Do not archive during this survey.
**Benefits:** Keeps the active epic inventory aligned with completed work while preserving the full epic record in the canonical archive.
**Tradeoffs:** Moves the epic index out of the active directory; references remain resolvable but operators should use its canonical ID or archived path.
**Effort:** 1/10
**Complexity:** 1/10

<!-- rcs-finding: RCS-Workflow-ArchiveReport -->
### RCS-Workflow-ArchiveReport - Ordinary App review was required to write a file that archive refused
**Category:** drift
**Subject:** Ordinary App review was required to write a file that archive refused
**Scope:** Native App terminal CR/DR and reviewed-source archive
**Citations:** plugins/code-review/skills/cr/SKILL.md:148; plugins/continue-implementation/skills/ci/assets/app-coordinator.md:1002; scripts/skalary/CiContainer.psm1:528; docs/implementation-plans/archived/244119-2026-12-10-04acc4-repository-factory-integrations/assets/coordination-04acc4-20261211-recovery-001.jsonl:7
**Expectation or rationale:** Advisory presentation must not change the tree that exact-source archive accepts.
**Current behavior / reachability:** At the audited revision ordinary terminal CR required final.md, while the archive accepted only the reviewed plan bytes and permitted lifecycle metadata. 04acc4 needed a run-specific exception after successful implementation.
**Impact:** Review and archive could not both follow instructions; users had to authorize recovery for an already clean result.
**Exceptions / counter-evidence:** Explicit finalization-only and isolated routes already used ResultOnly. 04acc4 reused its original live review and then archived successfully.
**Uncertainty and coverage limits:** Ordinary App behavior is traced from source, journals and session history, not a new live App run.
**Recommended action:** Use the existing result-only helper for App exact-source archive, including ordinary finalization; source correction in this worktree. Keep any explicitly required live evidence with its owner.
**Benefits:** No report mutation or separate report exception between a valid review and archive.
**Tradeoffs:** No new tracked terminal report in this lifecycle; standalone advisory reports remain available.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Workflow-DefaultCloseout -->
### RCS-Workflow-DefaultCloseout - Ordinary delivery and archival share an oversized completion gate
**Category:** design-architecture
**Subject:** Ordinary delivery and archival share an oversized completion gate
**Scope:** CIP plan defaults, CI owner, autopilot worker, terminal compaction
**Citations:** plugins/continue-implementation/skills/ci/SKILL.md:247; plugins/continue-implementation/skills/ci/assets/app-coordinator.md:930; plugins/autopilot/agents/autopilot.agent.md:219; plugins/create-implementation-plan/skills/cip/assets/plan-template.md:100
**Expectation or rationale:** Deliver the confirmed behavior with relevant proof before optional repository housekeeping.
**Current behavior / reachability:** Closing ordinary work can require an extra worker, fresh evidence, live CR, conditional design-note compaction, archive, journal reopening and owner acceptance. A finalization-only run forbids source edits while compaction may require them.
**Impact:** Administrative stops obscure completed behavior; restarting the workflow adds work without changing the product.
**Exceptions / counter-evidence:** Effect-boundary CR in c230cb caught real deadline bugs. Existing confirmed review obligations cannot be silently waived.
**Uncertainty and coverage limits:** The journal corpus supports recurring friction but not a single elapsed-time decomposition for all plans.
**Recommended action:** Make the owner deliver exact source plus one relevant acceptance result; archive and compaction become explicit follow-ups for ordinary local work. Review for named unresolved risk, operator request, or an existing confirmed requirement. Reuse exact compatible evidence and report actual blockers once.
**Benefits:** Less rework on unchanged source; clearer distinction between usable output and optional housekeeping.
**Tradeoffs:** Requires coordinated changes to default contracts, templates and callers, preserving opt-in release and confirmed plan gates.
**Effort:** 5/10
**Complexity:** 6/10

<!-- rcs-finding: RCS-Workflow-OptInContext -->
### RCS-Workflow-OptInContext - Ordinary prompts carry unrelated qualification routes and their wording tests
**Category:** design-architecture
**Subject:** Ordinary prompts carry unrelated qualification routes and their wording tests
**Scope:** CIP, CI, autopilot, review skills and shared coordinator guide
**Citations:** plugins/create-implementation-plan/skills/cip/SKILL.md:25; plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md:84; plugins/continue-implementation/skills/ci/SKILL.md:36; plugins/continue-implementation/skills/ci/assets/app-coordinator.md:223; tests/skalary/ModelAllowlist.Tests.ps1:201; docs/implementation-plans/244119-2026-12-10-f98613-model-harness-benchmark/assets/coordination-f98613-app-step51-20261212T231704.jsonl:5
**Expectation or rationale:** Load only rules for the user-selected route; tests should protect observable behavior rather than duplicate prose.
**Current behavior / reachability:** The audited App guide was 1112 lines; CIP decision protocol was 417 lines. VS Code Fusion, measured candidate and strict source qualification, and recovery procedures appear in several ordinary entry points. A journal records a compatibility test rejecting compacted guidance.
**Impact:** Agents infer prerequisite ceremonies from routes that were not requested; duplicated wording makes deletion harder.
**Exceptions / counter-evidence:** Strict source and live host observations matter to an explicitly selected benchmark. Human effect gates are useful for factory or publication routes.
**Uncertainty and coverage limits:** This is an entry-point and selected-path audit, not a full reference sweep or an LLM context ablation.
**Recommended action:** Keep terse ordinary outcome, scope, verification and stop rules in SKILL.md. Load benchmark, delivery, cross-repository and recovery guidance only after explicit selection. Keep one owner per rule and replace duplicate prose matches with focused contract coverage.
**Benefits:** Smaller default context and fewer false prerequisites.
**Tradeoffs:** Opt-in sections must still be discoverable by the owning route; keep existing admitted behavior.
**Effort:** 5/10
**Complexity:** 5/10

<!-- rcs-finding: RCS-Workflow-Awareness -->
### RCS-Workflow-Awareness - Advisory runtime observations still require repeat admission decisions
**Category:** alignment-question
**Subject:** Advisory runtime observations still require repeat admission decisions
**Scope:** CI awareness, unattended handoff and recovery
**Citations:** plugins/continue-implementation/skills/ci/SKILL.md:53; plugins/unatended/skills/unattended/SKILL.md:57; docs/implementation-plans/archived/210d10-2026-12-05-6f204e-model-routing-copilot-fusion/assets/coordination-app-6f204e-20261205.jsonl:6
**Expectation or rationale:** Missing host information is a warning unless it affects the promised outcome, safe execution, or an external effect.
**Current behavior / reachability:** Current rules label version/routing observations advisory but require explicit acknowledgment per run, including fresh closeout admission. Historical sessions also tried to obtain effective settings the host could not attest.
**Impact:** Recovery repeats an operator decision even when criteria, effects and work have not changed.
**Exceptions / counter-evidence:** The same-run record is already reusable; known incompatible models, wrong source and permission failures genuinely block.
**Uncertainty and coverage limits:** Not every runtime stop is redundant, and unknown effective Fusion settings do not prove low model quality.
**Recommended action:** Make informational environment facts status-only for ordinary work. Ask only for a changed material assumption or effect; keep real capability and identity checks. Leave retained admissions unchanged.
**Benefits:** A read-only observation stops generating approval work.
**Tradeoffs:** One less acknowledgment in the ordinary history; consequential decisions remain recorded.
**Effort:** 3/10
**Complexity:** 4/10

<!-- rcs-finding: RCS-Workflow-DuplicatePlan -->
### RCS-Workflow-DuplicatePlan - Active and archived b9df62 both resolve to the same canonical ID
**Category:** drift
**Subject:** Active and archived b9df62 both resolve to the same canonical ID
**Scope:** b9df62 active and archived plan folders
**Citations:** docs/implementation-plans/244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md:1; docs/implementation-plans/archived/244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md:1; docs/implementation-plans/archived/244119-2026-12-10-b9df62-agent-tool-adequacy/assets/coordination-b9df62-ci-distribution-04.jsonl:14
**Expectation or rationale:** Canonical ID resolves one current plan without redispatching accepted work.
**Current behavior / reachability:** Both plan.md files are tracked. Get-PlanState reports an ambiguous reference even though the archive journal has a terminal success event.
**Impact:** Cannot resume or view this ID reliably; one stale active copy can look like unfinished work.
**Exceptions / counter-evidence:** Ambiguity refusal is appropriate; the reader must not guess authority or overwrite history.
**Uncertainty and coverage limits:** This review did not infer which active files can be removed or synchronize them.
**Recommended action:** Compare the two records and reconcile the stale active copy with the owner; retain archive and journal history.
**Benefits:** Restores one resolvable canonical plan without running implementation or review again.
**Tradeoffs:** Record reconciliation requires owner confirmation when files differ.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Skill-EntryCap -->
### RCS-Skill-EntryCap - Common entry points exceeded the existing skill cap
**Category:** drift
**Subject:** Common entry points exceeded the existing skill cap
**Scope:** CI and CIP entry instructions and their packaged reference owners
**Citations:** scripts/skalary/Test-SkillSize.ps1:36; plugins/continue-implementation/skills/ci/SKILL.md:71; plugins/create-implementation-plan/skills/cip/SKILL.md:78
**Expectation or rationale:** Load only rules for the selected route and keep entry points within 12000 bytes.
**Current behavior / reachability:** At the audited revision CI loaded 22012 bytes and CIP 13383 bytes before selecting opt-in handling.
**Impact:** Routine visits carried retained-run and issue permissions unrelated to the requested work and failed the size gate.
**Exceptions / counter-evidence:** The constraints still apply to the separately coordinated or retained routes.
**Uncertainty and coverage limits:** Byte counts do not measure live tokens, cost or adherence.
**Recommended action:** Keep ordinary paths at the top and load route-specific procedures only on demand; reduced in this worktree without changing the cap.
**Benefits:** Less default context and fewer irrelevant gates.
**Tradeoffs:** Selected non-default runs still need the corresponding packaged reference.
**Effort:** 4/10
**Complexity:** 4/10

<!-- rcs-finding: RCS-Skill-DirectOwnerCollision -->
### RCS-Skill-DirectOwnerCollision - Autopilot instructions contradicted the ordinary local CI owner
**Category:** drift
**Subject:** Autopilot instructions contradicted the ordinary local CI owner
**Scope:** App In-context Autopilot and retained coordinator kickoff
**Citations:** plugins/continue-implementation/skills/ci/SKILL.md:13; plugins/autopilot/skills/autopilot/SKILL.md:40
**Expectation or rationale:** Ordinary In-context Autopilot keeps the current App worktree and session.
**Current behavior / reachability:** CI used the existing session as writer, but the Autopilot companion said in-context execution delegates ownership to an App coordinator.
**Impact:** An ordinary task could start an avoidable new owner or enter unrelated launch requirements.
**Exceptions / counter-evidence:** Explicitly coordinated runs retain their own ownership and worker rules.
**Uncertainty and coverage limits:** Source text establishes the contradiction, not observed live host behavior.
**Recommended action:** Point ordinary Autopilot back to direct CI and scope launch requirements to retained or coordinated routes; corrected in this worktree.
**Benefits:** Keeps ordinary delivery with the existing owner.
**Tradeoffs:** No change to the path when an operator explicitly selects coordination.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Skill-ScaffoldCollision -->
### RCS-Skill-ScaffoldCollision - Read-only or unrecognized commands could scaffold files
**Category:** drift
**Subject:** Read-only or unrecognized commands could scaffold files
**Scope:** Architecture review, ADR harvest and design-notes argument dispatch
**Citations:** plugins/architecture-notes/skills/architecture-notes/SKILL.md:52; plugins/architecture-notes/skills/architecture-notes/SKILL.md:99; plugins/design-notes/skills/design-notes/SKILL.md:21
**Expectation or rationale:** Read-only review reports missing inputs; unfamiliar commands do not mutate a worktree.
**Current behavior / reachability:** Review inherited missing-index scaffolding despite its report-only contract, and design-notes sent unrecognized arguments to bootstrap. The harvest prerequisite was not clearly scoped.
**Impact:** Read-only or mistyped requests could mutate files, while unrelated architecture operations could be made to prove plan finalization.
**Exceptions / counter-evidence:** Create and explicit bootstrap may still scaffold. ADR harvest still checks the exact finalized plan, and locks remain human-only.
**Uncertainty and coverage limits:** This checks instructions and helper contracts, not live model compliance.
**Recommended action:** Scope scaffolding, harvest preflight and unknown argument handling to their intended operations; corrected in this worktree.
**Benefits:** No surprise scaffolds or irrelevant finalization blockers.
**Tradeoffs:** An unknown design-note command needs clarification rather than silently creating files.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Skill-EpicParameterContract -->
### RCS-Skill-EpicParameterContract - Epic rollup fixtures use incompatible scaffold and attachment arguments
**Category:** drift
**Subject:** Epic rollup fixtures use incompatible scaffold and attachment arguments
**Scope:** Retained epic selection fixtures and CEP command authoring guidance
**Citations:** scripts/skalary/New-Epic.ps1:20; tests/skalary/Epic.Tests.ps1:589; plugins/create-implementation-plan/skills/cep/SKILL.md:49
**Expectation or rationale:** Use the documented Scaffold and Attach parameter sets in separate invocations.
**Current behavior / reachability:** The existing rollup fixture passes scaffold arguments and ChildPlan together, failing parameter binding before rollup.
**Impact:** Eight selected fixture cases stop before asserting actual dependency behavior.
**Exceptions / counter-evidence:** CEP now states the two calls explicitly; the affected instruction check passes. The production scripts were not changed.
**Uncertainty and coverage limits:** Fixture failures do not establish a production rollup defect.
**Recommended action:** Update the stale fixtures separately to scaffold first, then attach children; keep the two parameter sets.
**Benefits:** Restores signal from existing dependency cases without weakening script admission.
**Tradeoffs:** Fixture work is deferred to keep this pass focused on shipped instructions.
**Effort:** 2/10
**Complexity:** 1/10

<!-- rcs-finding: RCS-Harness-ApprovalScope -->
### RCS-Harness-ApprovalScope - VS Code workspace rules do not control Copilot shell approvals
**Category:** drift
**Subject:** VS Code workspace rules do not control Copilot shell approvals
**Scope:** Tracked VS Code workspace terminal rules and documented native approval ownership
**Citations:** .vscode/settings.json:2-17; docs/design-notes/project/dev-rules.design.md:16-19; docs/operator-guide/configuration.md:184-188; plugins/continue-implementation/skills/ci/SKILL.md:40-45
**Expectation or rationale:** Use actual host permissions, and keep developer workflow intent separate from command permission.
**Current behavior / reachability:** The only tracked editor settings configure workspace chat.tools.terminal.autoApprove. VS Code reads Copilot terminal rules from User settings, not Workspace; the deprecated Local harness still reads workspace rules. The allowlist includes git push, New-Epic.ps1, and a publisher checkout launch path rather than the installed launcher.
**Impact:** Native Copilot runs can prompt despite tracked rules. Local sessions pick up broad write command approvals although project guidance says mutations remain explicit.
**Exceptions / counter-evidence:** Local compatibility can be intentional. Shell eligibility is not permission to skip a Skalary workflow decision; runtime policy or a saved approval may independently affect prompts.
**Uncertainty and coverage limits:** No VS Code permission prompt or user settings observed.
**Recommended action:** Remove the stale workspace rules or label any temporary Local-only exception, and document narrowly scoped, user-owned approvals for routine checks. Do not migrate blanket write approvals.
**Benefits:** Predictable host prompts and no false promise that repository policy grants terminal permission.
**Tradeoffs:** Local users may lose saved convenience; the operator can retain a scoped exception with a clear removal date.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Harness-ChoicePicker -->
### RCS-Harness-ChoicePicker - Two skills bypass the native App/CLI question flow
**Category:** drift
**Subject:** Two skills bypass the native App/CLI question flow
**Scope:** PR-comment and hierarchy-sync consequential choices, plus repository developer guidance
**Citations:** .github/copilot-instructions.md:68-77; docs/design-notes/project/dev-rules.design.md:10-15; plugins/process-pr-comments/skills/process-pr-comments/SKILL.md:10-16; plugins/work-hierarchy-sync/skills/work-hierarchy-sync/SKILL.md:11-17; plugins/work-hierarchy-sync/skills/work-hierarchy-sync/SKILL.md:51-62; plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md:349-355
**Expectation or rationale:** Render the full decision brief, then use the host picker when available; plain chat is the fallback. Keep the human approval bound to what was shown.
**Current behavior / reachability:** Both skill headers and Dev Rules explicitly send CLI choices to chat even where ask_user exists. Hierarchy sync also asks for the host question tool when collecting missing inputs, giving it two conflicting rules.
**Impact:** Operators get inconsistent approval UX; typed chat can replace a host-owned, structured choice, particularly visible on PR publication and hierarchy apply.
**Exceptions / counter-evidence:** Plain chat remains necessary on clients without a picker. PR publication rechecks the preview and hierarchy apply rechecks the exact digest.
**Uncertainty and coverage limits:** Source contradiction confirmed; no publication, live picker or approval path exercised.
**Recommended action:** Match the existing CIP protocol in the two skill headers and dev rules: render then use the available native picker, fall back only when absent. Preserve the staged preview and exact digest gates.
**Benefits:** Consistent prompts without another shared runtime, and no change to what approval permits.
**Tradeoffs:** Keep a short repeated host contract in independently installed packages; do not add a cross-plugin dependency for this.
**Effort:** 2/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Harness-ForkContext -->
### RCS-Harness-ForkContext - Session-dependent skills declare an experimental fork
**Category:** alignment-question
**Subject:** Session-dependent skills declare an experimental fork
**Scope:** Design Notes update and other decision- or coordinator-owning skill entry points
**Citations:** plugins/design-notes/skills/design-notes/SKILL.md:2-6; plugins/design-notes/skills/design-notes/SKILL.md:86-97; plugins/continue-implementation/skills/ci/SKILL.md:2-16; plugins/create-implementation-plan/skills/cip/SKILL.md:2-9
**Expectation or rationale:** A skill syncing the current conversation needs that conversation; the App CI coordinator needs to remain the owning session.
**Current behavior / reachability:** Design Notes requests context: fork and then instructs itself to analyze the current chat. VS Code documents fork as an experimental dedicated subagent with only its final result returned, when enabled. CI and CIP also declare fork despite parent coordination or decision ownership.
**Impact:** When the host honors fork, a session-sensitive skill can lack the original discussion or hand ownership to the wrong context. When it ignores fork, isolation cannot be assumed.
**Exceptions / counter-evidence:** The default can be inline, and independent reviews can benefit from real isolation. No evidence says the App or CLI honors this flag.
**Uncertainty and coverage limits:** Documented conditional behavior, not an observed loss. Live dispatch, history and question-tool inheritance need a short host-specific smoke.
**Recommended action:** Keep session-dependent entry points inline unless a focused smoke establishes a safe reason to fork. Start with Design Notes update. Retain existing explicit review delegation; do not remove fork indiscriminately.
**Benefits:** Preserves session history and native request ownership without wrapper agents.
**Tradeoffs:** Inline tasks may leave more intermediate context in the parent; preserve bounded reading and fork only work that does not need parent state.
**Effort:** 3/10
**Complexity:** 4/10

<!-- rcs-finding: RCS-Harness-SkillDispatch -->
### RCS-Harness-SkillDispatch - Bare command examples do not describe VS Code plugin dispatch
**Category:** drift
**Subject:** Bare command examples do not describe VS Code plugin dispatch
**Scope:** Cross-host user-facing invocation and native Autopilot name
**Citations:** docs/operator-guide/configuration.md:231; docs/operator-guide/implementation.md:60-63; plugins/autopilot/skills/autopilot/SKILL.md:2-10; docs/design-notes/project/copilot-customizations.design.md:80-87
**Expectation or rationale:** Document the command users can select from the host that installed the native plugin.
**Current behavior / reachability:** VS Code automatically prefixes installed skills with the plugin name (e.g. /continue-implementation:ci or /code-review:review-pr); generic examples use /ci and /review-pr. App and CLI have a native /autopilot mode command; the Skalary skill of the same name is deliberately hidden, and the App guide already routes users to /ci in native mode.
**Impact:** A VS Code operator can type a bare command and miss the built-in picker entry. Treating /autopilot as a work request rather than a native mode switch remains ambiguous if documented without qualification.
**Exceptions / counter-evidence:** Existing App guide is correct, and no other exact CLI name overlap was found in the 16 skill names. The hidden skill need not be renamed.
**Uncertainty and coverage limits:** VS Code names are documented, not confirmed in a live picker; do not assume App and CLI use VS Code syntax.
**Recommended action:** Add one per-host syntax note near the operator command map; qualify VS Code examples, and keep /autopilot reserved for the host mode. Use the existing App CI entry for plans.
**Benefits:** Right route on first use without changing package or agent identities.
**Tradeoffs:** A few examples differ by host; no aliases or compatibility layer.
**Effort:** 1/10
**Complexity:** 2/10

<!-- rcs-finding: RCS-Harness-IndexDiscovery -->
### RCS-Harness-IndexDiscovery - Always-loaded index claims exceed verified host inclusion
**Category:** coverage-gap
**Subject:** Always-loaded index claims exceed verified host inclusion
**Scope:** Repository instruction references to both design and architecture index files
**Citations:** .github/copilot-instructions.md:90-105; docs/design-notes/.design-notes.md:5-10; docs/design-notes/project/copilot-customizations.design.md:11-14; docs/architecture-notes/.architecture-notes.md:5-15
**Expectation or rationale:** Keep the deliberate two-index repository policy while being precise about what the host loads.
**Current behavior / reachability:** The root uses XML-like instruction entries, while CLI docs specify at-sign relative includes. CLI discovery showed the root file, not proof of expanded indexes; the root prose itself can still prompt an agent to read them.
**Impact:** Clients can see a request to load indexes without actually receiving their contents automatically. Calling this guaranteed obscures where agents need an explicit read.
**Exceptions / counter-evidence:** Relevant workflows already have their own read steps, and a root discovery listing does not show inline expansion one way or the other.
**Uncertainty and coverage limits:** No first-turn inclusion canary ran on App, CLI or VS Code; this is not a claim that the indexes are ignored.
**Recommended action:** Use a short explicit linked read rule at the applicable entry; use the documented CLI include only if deterministic eager inclusion is intended and tested. Correct the automatic-loading claim, keep both indexes, and avoid duplicating their contents.
**Benefits:** Portable guidance and a small check for real inclusion without increasing every turn by default.
**Tradeoffs:** An explicit read costs a tool turn where necessary; eager includes load more context even on unrelated tasks.
**Effort:** 2/10
**Complexity:** 3/10

<!-- rcs-finding: RCS-Harness-PrWriter -->
### RCS-Harness-PrWriter - Native PR repair and Skalary can act on the same PR
**Category:** design-architecture
**Subject:** Native PR repair and Skalary can act on the same PR
**Scope:** Agent Merge or native resolve-comments overlapping a Skalary PR-comment preview/publication
**Citations:** plugins/process-pr-comments/skills/process-pr-comments/SKILL.md:27-43; plugins/process-pr-comments/skills/process-pr-comments/SKILL.md:66-89; plugins/process-pr-comments/skills/process-pr-comments/scripts/PullRequests.psm1:946-972; plugins/process-pr-comments/skills/process-pr-comments/scripts/PullRequests.psm1:1061-1083
**Expectation or rationale:** One writer owns a PR branch and approved replies for an operation.
**Current behavior / reachability:** PPRC snapshots threads before approval, later pushes that head and posts replies, and deduplicates its own authenticated marker. Native Agent Merge can update the same head and address feedback in the background; native resolve-comments is another manually started route.
**Impact:** If native repair runs between review and release, the local push can be rejected or a thread can receive a stale or second reply outside the marker convention.
**Exceptions / counter-evidence:** No force push, refusal after uncertain push and PPRC dedup reduce damage; Agent Merge is opt-in and concurrent use is avoidable.
**Uncertainty and coverage limits:** Reachable only when both routes are active for one PR; no duplicate reply, live race, or Agent Merge setting change observed.
**Recommended action:** Document a one-writer handoff: let native Agent Merge shepherd routine fixes or use PPRC for previewed fixes and replies, not both at once. If the head/thread changes, refresh the preview before publication. Do not toggle or replace native Agent Merge automatically.
**Benefits:** Avoids branch churn and duplicated work while preserving the useful approval workflow.
**Tradeoffs:** Manual coordination on the affected PR; a provider-wide lock would add machinery without a demonstrated requirement.
**Effort:** 2/10
**Complexity:** 3/10
## Operator decisions

No operator decisions recorded.

<!-- rcs-decision: RCS-D-0001 -->
### RCS-Epic-Archive-Link-Guard - 2026-10-04 - corrective-plan
**Finding:** RCS-Epic-Archive-Link-Guard
**Disposition:** corrective-plan
**Date:** 2026-10-04
**Rationale:** Operator selected the corrective-plan route; plan 10920d was created, reviewed, and confirmed as a drafted active plan. This records a planning handoff, not a code fix.
**Affected scope:** Prevent linked or reparse epic sources from being refreshed or moved by Archive-Epic.ps1.
**Assumptions:** The confirmed plan criteria and existing archive gates remain authoritative; implementation and regression verification are still pending.
**Revisit when:** After implementation and focused linked-source/archive regression tests; retain the finding as unresolved until behavior is verified.
**Evidence:** docs/repository-maintenance.md#RCS-Epic-Archive-Link-Guard; docs/implementation-plans/standalone-2026-10-04-10920d-epic-archive-link-guard/plan.md:60; docs/implementation-plans/standalone-2026-10-04-10920d-epic-archive-link-guard/assets/requirements.md:7
**Successful handoff:** created: docs/implementation-plans/standalone-2026-10-04-10920d-epic-archive-link-guard/plan.md

<!-- rcs-decision: RCS-D-0002 -->
### RCS-Epic-33b1f9-Archive - 2026-10-04 - archived
**Finding:** RCS-Epic-33b1f9-Archive
**Disposition:** archived
**Date:** 2026-10-04
**Rationale:** Operator selected archival after current completion and archive gates were rechecked; Archive-Epic.ps1 archived the epic and Get-PlanState verified its canonical archived location.
**Affected scope:** Move epic 33b1f9 from the active epic inventory to the canonical archived epic directory.
**Assumptions:** The archive script gate treats archived child plans as complete; child ca8ba8 still shows 5/6 steps and its historical unchecked step is not claimed complete.
**Revisit when:** If new evidence changes the archived state or the unresolved historical checklist item needs separate follow-up.
**Evidence:** docs/repository-maintenance.md#RCS-Epic-33b1f9-Archive; docs/implementation-plans/archived/epics/2026-08-02-33b1f9-workflow-machinery-hardening/epic.md:1; docs/implementation-plans/archived/2026-08-08-ca8ba8-review-corroboration-truth/plan.md:1
**Successful handoff:** archived: docs/implementation-plans/archived/epics/2026-08-02-33b1f9-workflow-machinery-hardening/epic.md

<!-- rcs-decision: RCS-D-0003 -->
### RCS-Epic-Archive-Link-Guard - 2026-10-04 - verified epic.md correction
**Finding:** RCS-Epic-Archive-Link-Guard
**Disposition:** verified scoped correction
**Date:** 2026-10-04
**Rationale:** After operator-reconfirmed scope reduction in plan 10920d, the local epic.md reparse-attribute guard refuses the archive before confirmation and refresh. The earlier corrective-plan entry remains a planning handoff, not retrospective fix evidence.
**Affected scope:** Archive-Epic.ps1 epic.md write path and canonical bundled/installed copies.
**Assumptions:** Existing inventory reads, directory guards, completion/collision precedence, and New-Epic.ps1 child-table ownership remain unchanged. Nested links and concurrent replacement are explicit non-goals.
**Revisit when:** A broader link boundary or concurrent local replacement requires separate operator-selected work.
**Evidence:** scripts/skalary/Archive-Epic.ps1; tests/skalary/ArchiveEpic.Tests.ps1 (`test:ArchiveEpic.LinkedEpicFile`, `test:ArchiveEpic`). Non-root Linux PowerShell 7.6.5/Pester 5.6.1 focused run passed all five cases, with zero skipped; the real file symlink was created and target bytes, active source, and absent destination were verified. Before the guard, the same fixture failed because no refusal occurred.
**Successful handoff:** verified scoped implementation of plan 10920d; finalization/archive tracked by the plan workflow.
