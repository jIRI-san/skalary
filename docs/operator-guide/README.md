# Operator guide

## Purpose and audience

This guide explains the active Skalary plan workflow to its single human operator. It is a tutorial
and operating reference, not agent policy. Executable skills, scripts, schemas, and Git remain the
sources of truth; links below point to them.

## Start here

| Goal | Route | Guide |
|---|---|---|
| Compare implementation concepts in runnable, isolated prototypes | `/ws` | [Workshop](workshop.md) |
| Split a large goal into independently executable plans | `/cep` | [Planning](planning.md) |
| Create or repair one confirmed plan | `/cip` | [Planning](planning.md) |
| Continue a plan interactively or choose autonomous execution | `/ci` | [Implementation](implementation.md) |
| Run one plan unattended or coordinate two eligible epic plans | `/unattended` | [Unattended coordination](implementation.md#unattended-plan-or-epic) |
| Verify app workers and retained client/runtime behavior before rollout | `/ci` disposable fixtures | [Live acceptance](app-ci-acceptance.md) |
| Run a model and harness benchmark | Benchmark plan | [Model and harness benchmark](model-harness-benchmark.md) |
| Review code or a design | `/cr` or `/dr` | [Reviews](reviews.md) |
| Survey repository quality and preserve scoped maintenance decisions | `/rcs` | [Reviews](reviews.md#repository-maintenance) |
| Discover configuration sources and safe change previews | `/skalary-config` | [Configuration](configuration.md) |

### Commands by host

| Host | How to invoke an installed skill |
|---|---|
| Copilot App | Select the skill in the `/` picker, for example `/cip`, `/ci`, or `/review-pr`. To continue a plan in Autopilot, select the native mode first, then invoke `/ci`. |
| Copilot CLI | Name the skill in the prompt, for example `Use the /review-pr skill for this PR`. `/autopilot` controls the native mode; it does not invoke Skalary's hidden execution skill. |
| VS Code | The picker prefixes plugin skills as `/plugin:skill`, for example `/create-implementation-plan:cip`, `/continue-implementation:ci`, and `/code-review:review-pr`. Use the host's mode and permission controls separately. |

## Workflow map

This is the current ownership map, not another policy source. Solid arrows show handoffs; dotted
arrows show context or a separate, explicitly requested operation. Reviews advise; the operator owns
approval. Native installation does not grant execution, command, Git or provider permissions.

```mermaid
flowchart TD
    Publisher["Publisher: manifests, bundles, catalog"] --> Host["Copilot host: native install and runtime"]
    Host --> Native["Installed skills, agents and helpers"]
    Operator["Operator: goal and approvals"] --> Native
    Native --> WS["Optional /ws: runnable prototypes"]
    Native --> CEP["Optional /cep: epic and child cut"]
    Native --> CIP["/cip: inputs, draft and advisory planning review"]
    WS -->|"Explicit selection; draft only"| CIP
    CEP -->|"Confirmed cut; child criteria still needed"| CIP
    CIP -->|"Operator confirmation; Git baseline"| Plan["Plan: protected criteria and mutable progress"]
    Plan --> CI["/ci: in context or container"]
    CI --> Work["Executor: scoped work and current evidence"]
    Native --> Review["/cr and /dr: read-only advice, not approval"]
    Work -->|"Concrete non-terminal risk"| Review
    Work --> Final["Whole-plan finalization"]
    Final -->|"Design notes changed"| Compact["Conditional compaction: human merge/delete gate"]
    Final -->|"No design-note changes"| Terminal["One exact-source terminal CR"]
    Compact -->|"Resolved; otherwise stop"| Terminal
    Terminal -->|"Clean; qualified completion"| Archive["Archive; separately authorized handoff"]
    Archive -->|"Opt-in; no write authority"| Advice["Read-only terminal advice"]
    Native --> Notes["Architecture contracts and implementation design notes"]
    Notes -.->|"Contracts and guidance"| CIP
    Notes -.->|"Contracts and guidance"| Work
    Operator -.->|"Explicit finalized-plan ADR harvest; no CI hook"| Harvest["Architecture owner: discrete decision records"]
    Harvest --> Stage["Proposed, unreviewed ADRs in quarantine"]
    Stage -->|"Separate human review and promotion"| Notes
    Native --> Config["/skalary-config: read-only inspection"]
    Config -->|"Explicit preview and matching digest"| Apply["Three-category local apply; acknowledgments"]
    Native --> Adjacent["Adjacent owners: /rcs, hierarchy sync, PR feedback, factory"]
    Adjacent -->|"Separate authorization and human gates"| Provider["Provider effects; human merge and production approval"]
```

### Follow the owners

| Handoff or effect | Owner and next reference |
|---|---|
| Publish and load native resources | Publisher tooling owns manifests, script bundles and catalog; the Copilot client owns installation/runtime. [Native distribution boundary](../architecture-notes/arch-install-confinement.md) |
| Compare concepts or cut an epic | [`/ws`](workshop.md) produces inspectable drafts, not a winner or merge. [`/cep`](planning.md) confirms the epic cut; each child still needs `/cip` criteria confirmation. |
| Turn a goal into executable criteria | [`/cip`](planning.md#confirmation-stages) plans a runnable first slice and selects review only when needed; the operator confirms intent, requirements, risks and decisions. The [Git baseline](../architecture-notes/arch-direct-workflow.md) protects those four assets; execution may update progress, not reinterpret criteria. |
| Execute, check and finalize | [`/ci`](implementation.md#copilot-app-execution) owns admission and current evidence. The app coordinator owns serial integration; workers own only assigned slices. The qualified container parent owns the whole run and final review. Autopilot is an execution role, not another public command. |
| Review versus approve | [`/cr` and `/dr`](reviews.md#entry-points-and-cadence) return read-only advisory findings. A clean review is required where the workflow says so, but is not planning confirmation, publication permission or human merge approval. |
| Maintain notes, compact or harvest ADRs | [`/design-notes`](../../plugins/design-notes/skills/design-notes/SKILL.md) owns implementation notes. [CI compaction](../../plugins/autopilot/skills/autopilot/assets/design-note-compaction.md) and [architecture ADR harvest](../../plugins/architecture-notes/skills/architecture-notes/assets/tier-operations-guide.md) are separate operations; see below. |
| Inspect or change local configuration | [`/skalary-config`](configuration.md#routine-changes) is a facade over existing owners. Inspection is read-only; local apply is category- and digest-bound, not permission for provider writes. |
| Survey or affect providers | [`/rcs`](reviews.md#repository-maintenance) records advice, not fixes. [`/work-hierarchy-sync`](../../plugins/work-hierarchy-sync/skills/work-hierarchy-sync/SKILL.md) owns exact-preview issue projection; [`process-pr-comments`](../../plugins/process-pr-comments/skills/process-pr-comments/SKILL.md) owns scoped fixes, separately approved push and replies. [`/factory-loop`](../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md) owns bounded provider stages, with human merge and fresh production approval. None is an implicit `/ci` stage. |

**PR feedback:** Use one writer per PR: native Agent Merge or `process-pr-comments`.
Let a native resolve-comments run finish before starting a Skalary preview. If the PR head or an
approved review item changes, prepare a fresh preview and obtain approval again before publishing.

**Notes and ADRs:** Whole-plan finalization compacts only when implementation changed
`docs/design-notes/**`, before final focused validation, terminal CR and archive. Cross-note merge or
delete needs explicit operator approval; headless execution leaves the proposal visible and stops
with `42`. Guide-only edits do not trigger compaction. Explicit
`/architecture-notes adr-harvest <plan-folder>` instead requires one caller-identified finalized plan
and the bundled helper with both `-PlanDir` and `-RepoRoot`. It harvests discrete
`assets/decisions/*.md` records (legacy `decisions/*.md` only when the current directory is absent).
A flat summary alone yields a zero-ADR manifest. Output stays proposed and unreviewed in
`docs/architecture-notes/.staging/adr/`, with `.staging/ADR-HARVEST.md`; existing ADRs and the active
index stay unchanged.
Missing, ambiguous or nonfinalized input, or a missing helper, stops before invocation. Harvest is
not a CI hook; human promotion and locked-contract changes remain separate.

**Configuration versus provider effects:** `show`, `validate`, `diff` and `preview` write nothing.
Local apply supports only `autopilot`, `local-review-standards` and `models-reviews`; missing or stale
preview digests refuse the write. Executable settings require `-AcknowledgeExecutableSettings`;
`long_context` requires `-AcknowledgeLongContextCost`. `cancel` writes nothing. Other categories
remain with their read-only or direct owners. A local preview, acknowledgment or applied setting
does not authorize issue/PR writes, push, merge or deployment.

**Host limits:** The documented qualified autonomous route is rootless Podman with its exact native
image and admitted grant. Automatic desktop App worker kickoff remains unqualified; manual selection,
fixture success or installed resources do not establish support. VS Code keeps its retained route;
native phase-session replacement is deferred. Missing qualification or changed accepted source,
execution mode or engine stops without a host or per-phase fallback. Version and fingerprint
observations warn after once-per-run awareness. See [implementation and live acceptance](implementation.md)
and [rollout gates](app-ci-acceptance.md); this map adds no host qualification or future sibling behavior.

## Artifact catalog

“Owner” means the workflow allowed to create or replace the artifact. “Source of truth” identifies
what wins when prose and executable state disagree.

| Artifact | Owner | Location | Lifecycle and mutability | Source of truth | Consumer |
|---|---|---|---|---|---|
| Epic index | `/cep`, then epic `/ci` | [`docs/implementation-plans/epics/`](../implementation-plans/epics/) | Created after epic-cut confirmation; its table is a generated mirror; successful terminal completion moves it to `archived/epics/` | Child plan `epic:`/`depends-on:` markers for membership/order; committed `epic.md` for epic identity and archive path for terminal state | Operator, later `/cip` |
| Plan index and progress | `/cip`, then `/ci`/autopilot | [`docs/implementation-plans/<plan>/plan.md`](../implementation-plans/) | Identity and confirmation marker are planning-owned; checklist, stage, and worktree markers stay mutable during execution | Current Git tree plus plan parser | `/ci`, autopilot, validators |
| Workshop variants and handoff | `/ws`, then operator | Host conversation/session artifacts and retained Git branches/worktrees | Approved concepts become inspectable drafts; only explicit selection/handoff enters CIP | Recorded base and prototype commits plus operator selection | `/cip` (draft input only) |
| Intent | `/cip` | `assets/intent.md` in the plan | Confirmed before drafting; immutable during execution unless planning is reopened | Confirmation-baseline Git tree | Admission and implementation |
| Domain model | `/cip` | `assets/domain.md` | Planning context; revise through `/cip` | Current committed file | Designer, implementer, DR |
| Approved design | `/cip` | `assets/design.md` | Confirmed design context; revise through `/cip` | Current committed file | Implementer and DR |
| Requirements | `/cip` | `assets/requirements.md` | Confirmed criteria; byte-protected during execution | Confirmation-baseline Git tree | `/ci`, evidence |
| Risks | `/cip` | `assets/risks.md` | Confirmed criteria; byte-protected during execution | Confirmation-baseline Git tree | Review selection |
| Decisions | `/cip` | `assets/decisions.md` and optional `assets/decisions/*.md` | Confirmed criteria; byte-protected during execution | Confirmation-baseline Git tree | All later stages |
| Unattended execution decisions | App `/ci` coordinator/worker | `assets/unattended-decissions.md`, only when needed | Mutable bounded choices and blockers, not criteria | Current scoped commits and operator decisions | Final handoff and resume |
| References | `/cep` or `/cip` | `assets/references.md` | Accepted provenance; may be refreshed through planning | Current committed file | Planning and review |
| Architecture contracts | Human-owned architecture flow | [`docs/architecture-notes/`](../architecture-notes/) | Active contracts; changed with their boundary | [Architecture index](../architecture-notes/.architecture-notes.md) | Planning, implementation, review |
| AI design notes | Implementer/design-note flow | [`docs/design-notes/`](../design-notes/) | Updated with implementation; conditionally compacted at whole-plan finalization | [Design-note index](../design-notes/.design-notes.md) | Agents working in matching scope |
| Local review standards | Repository operator | `docs/review-standards.md`, when present | Optional bounded Markdown; editable local policy | Base review guards plus [`Resolve-DirectReviewStandards`](../../scripts/skalary/DirectWorkflow.psm1) | CR and DR |
| Phase/final review report | CR or DR orchestrator | `assets/reviews/phase-<N>.md` or `assets/reviews/final.md` | Replaced only after changed-scope correction; advisory history | Active in-memory review result for evidence; report for history | Operator and historical-context adapter |
| Repository maintenance record | `/rcs` | [`docs/repository-maintenance.md`](../repository-maintenance.md) | Fixed advisory record; preserves cited findings and explicit scoped decisions | Current source, confirmed criteria, architecture contracts, and existing completion gates | Operator and later `/rcs` |
| Current evidence | `/ci` or autopilot | Current command result, current file, active in-memory review | Exists only for the active crosscheck | [`Invoke-DirectEvidence`](../../scripts/skalary/DirectWorkflow.psm1) inputs | Phase/plan close |
| Terminal advice | Admitted terminal owner | Exact plan/journal Git blobs, read-only | Once per admitted key; replay reconciles the same assessment | [Native feedback contract](../../plugins/continue-implementation/skills/ci/assets/terminal-feedback.md) | Authorized Skalary session |
| Autonomous configuration | Operator and `/ci` | `.autopilot.json`; optional `.autopilot.host.json` | Host-local, validated before launch; not plan criteria | [Autopilot schemas](../../plugins/autopilot/schemas/) and launcher | Autopilot launcher |
| Baseline and progress history | Git plus executor | Git commits | Confirmation commit is immutable history; completed work is committed step-by-step | Git object database | Criteria baseline, resume, rollback |

The plan layout and marker grammar are defined by
[`plan-workflow.design.md`](../design-notes/architecture/plan-workflow.design.md) and
[`PlanState.psm1`](../../scripts/skalary/PlanState.psm1).

## Gates and stops

| Point | Pass condition | Stop/outcome | Resume |
|---|---|---|---|
| Workshop set approval | Operator approves/revises the whole concept set before isolated prototype work | No worktree or implementer launch | Revise the set; new directions count toward the three-concept lifetime cap |
| Workshop selection and handoff | Operator inspects comparable runnable slices and selects a retained branch/worktree | No implicit winner, merge, cleanup, or CIP invocation | Correct/reapprove, select, or reject; request CIP with an explicit handoff |
| Intent and epic cut | Operator confirms the current goal/cut | Planning remains open | Answer the focused question |
| Language gate | Absolutes are confirmed invariants or conditional rules; fuzzy terms are observable | No draft | Clarify through `/cep` or `/cip` |
| Optional pre-confirmation review | Named unresolved risk or operator request; report actual scope and limitations | No full-plan coverage or clean-review gate; unresolved material choices still need the operator | [Focused review guidance](planning.md#dr-selection-git-baseline-and-handoff) |
| Final planning confirmation | Intent, requirements, risks, and decisions confirmed together after selected review edits | No `planning-confirmed` marker | Revise and reconfirm in `/cip` |
| Plan validation/admission | Plan structure, dependency, and stage are valid | `refused` or `blocked` | Fix planning/dependency state |
| Git criteria baseline | Unique marker-introducing commit; four criteria files match through Git clean filters and are committed | `refused`, operator action (`42` in autonomous mode) | Return to `/cip`; commit a new confirmation |
| Runtime preflight | Config, auth, branch, host/container/sandbox requirements pass | Nonzero failure | Correct the named prerequisite |
| Focused validation | Selected command completes successfully | `blocked`/failure; timeout is command evidence | Fix and rerun the same focused scope |
| Direct evidence | Every `test:`, `file:`, and `review:` marker passes current evidence | Phase cannot close | Produce current evidence |
| Non-terminal review | Concrete risk selects review and result is resolved | `findings` or `incomplete` | Correct source, then replace the report |
| Design-note compaction | Triggered only by changed `docs/design-notes/**`; semantic checks pass | Cross-note merge/delete needs operator action (`42` headlessly) | Apply/cancel the visible proposal |
| Terminal review | One whole-plan event is complete and clean | `findings` or `incomplete`; no completion | Correct changed scope, validate, replace final report |
| Optional terminal advice | An admitted terminal owner has readable evidence for the exact source | Analysis stays pending if evidence or receiver access is missing | Reconcile the same key; never block or repeat delivery |
| Completion/archive | All steps checked, evidence and exact-source review clean | `completed` (`0`) | Archive the completed plan when the active flow directs it |

## Global limits and budgets

| Limit | Active value | Authority |
|---|---:|---|
| Monthly AI credits | 180,000 operating; 20,000 reserve; 200,000 ceiling | Operator-set budget; verify current model pricing below |
| Delegated calls | 0 for direct work; 1 for a concrete unresolved concern; 3 maximum, including retries and replacements | [Direct workflow architecture](../architecture-notes/arch-direct-workflow.md) |
| Supporting historical artifacts | At most 3 | [Direct workflow architecture](../architecture-notes/arch-direct-workflow.md) |
| Workshop concepts | At most 3 distinct concepts over one workshop, including rejected/replacement directions | [`/ws` skill](../../plugins/workshop/skills/ws/SKILL.md) |
| Delegated prompt | 400-word target; 800-word hard cap | [CI](../../plugins/continue-implementation/skills/ci/SKILL.md) and [CIP](../../plugins/create-implementation-plan/skills/cip/SKILL.md) |
| Model ladder | `primary-model-low` routine; `primary-model-mid` standard; `primary-model-high` deep; `secondary-model-high` independent; committed context is `default` | [CI](../../plugins/continue-implementation/skills/ci/SKILL.md) and [CIP](../../plugins/create-implementation-plan/skills/cip/SKILL.md) |
| Local App worker request | One persistent implementor uses its configured kickoff alias; the current coordinator keeps its settings | [One implementor per run](../../plugins/continue-implementation/skills/ci/assets/local-implementor.md) |
| Observable stuck recovery | 2 no-progress checks, 1 redirect, at most 1 replacement | [`/ci` skill](../../plugins/continue-implementation/skills/ci/SKILL.md) |
| Non-terminal review | Only on concrete risk; 1 event plus at most 1 changed-scope replacement | [Review design](../design-notes/architecture/review-reporting.design.md) |
| Terminal review | Exactly 1 whole-plan review event | [Direct workflow contract](../architecture-notes/arch-direct-workflow.md) |
| Design-note comparison | At most 5 full notes per sequential batch | [Compaction protocol](../../plugins/autopilot/skills/autopilot/assets/design-note-compaction.md) |
| Terminal assessment | Read-only; bounded to the admitted source and artifacts | [Terminal and on-demand advice](../design-notes/architecture/self-improvement.design.md) |
| Focused commands | 30-second target; 60-second default deadline | [CI gates](../design-notes/project/ci-gates.design.md) |

The pricing snapshot is dated **2026-09-05**. Check the
[official model pricing](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing)
and [AI-usage guidance](https://docs.github.com/en/copilot/tutorials/optimize-ai-usage) weekly against
actual model-level usage. The
[workflow recommendations](https://movarnell.github.io/Copilot-Links/models.html#workflow-flows) are
non-authoritative. Static instructions guide spend; they do not enforce the monthly ceiling.

## Documentation boundary

`docs/operator-guide/**` is human-facing, is not auto-loaded through either design-note index, and
**design-note compaction does not apply here**. Guide-only changes neither trigger nor participate in
compaction. Keep this guide linked to active sources rather than copying large implementation details.

Retired workflow contracts remain only as non-indexed history under
[`docs/architecture-notes/archives/`](../architecture-notes/archives/). Archived plans and evidence
remain historical records and never become active authority.
