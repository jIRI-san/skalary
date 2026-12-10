# Decisions

Confirmed together with the revised complete plan on December 6, 2026 by the operator's
"Confirm plan only (Recommended)" selection. These are design decisions, not permission
to execute this plan. DEC-1 retains the previously selected run policy.

- **DEC-1 - Confirm once per run.** Preserve `/unatended`. Establish target kind/ID,
  repository/base, finish, epic concurrency, runtime, cadence/end condition, delegated decisions and explicit
  whether/when integration, merge and publication apply. Reuse prior explicit authority
  only where it covers this run/effect. Runs can proceed without merge permission.
  Separate per-merge prompts are not the default; withheld permission or a child/factory
  human-only boundary still requires its gate. This choice grants no present/global/
  current-child merge permission.
- **DEC-2 - Thin App-first plan/epic coordinator.** Resolve either a canonical plan or
  epic. For a plan, reuse the suitable current plan coordinator and drive ordinary
  /ci/autopilot; do not add a synthetic epic or unnecessary wrapper session. For an epic,
  reuse/create its coordinator and isolated eligible child plan sessions.
  Ordinary /ci owns slice subsessions, tests, review, finalization and journals. Reporting
  and parent/child IDs are explicit. No worker swarm, nested slice coordinator or competing
  epic wrapper. Unsupported hosts stop; no fallback engine.
- **DEC-3 - Two plans for an epic; one selected plan otherwise.** Two is the default
  epic implementation concurrency; /ci owns slice fan-out in either route. A single-plan
  invocation does not start other plans or impose a new slice-worker quota. Known blocked epic plans yield
  slots while retaining ownership and unfinished work; uncertain activity does not.
  Eligibility requires confirmed criteria, actual completed prerequisites, available
  required source, non-conflicting writers and authority. Integrate serially per target.
  Unconfirmed plans may be prepared through /cip but are not implementation-ready.
- **DEC-4 - Native scheduled visits and existing records.** Bind cadence/stop condition
  in the run agreement; schedule the same coordinator through existing host facilities.
  Each visit is finite: no busy/sleep loop or polling service. Reconcile existing schedules/
  sessions before creating any. Stop the owned schedule at admitted end, verified finish,
  or all-operator-blocked with no child running. Preserve work and report the reason.
  Use child decision/journal records through their owner and the coordinator's existing
  conversation for cross-child decisions. No new epic journal/schema or concurrent log writer.
- **DEC-5 - Evidence is not authority.** Completion, acceptance and permission are
  separate. Existing CI owns truthful historical-dispatch disposition/recovery. Idle,
  messages or archive paths cannot replace supported acceptance. Missing/disputed evidence,
  changed criteria/run identity and uncertain effects stop affected work/dependents.
  No synthetic refusal, fresh run to evade history, journal truncation or replayed review.
  The separate journal-lifecycle fix is not assumed delivered or duplicated. Integrate
  through a supported owner with exact heads, current proof and explicit permission.
  Refresh only a clean idle owned worktree at its child's owner-approved safe checkpoint.
- **DEC-6 - Factory compatibility, not reimplementation.** Session setup does not scaffold
  a factory. Explicitly selected factory delivery hands the consumer, confirmed criteria,
  accepted source and chain/operation refs to the existing native owner. Missing setup
  requires its preview and separately approved apply. Observe/resume the same chain through
  supported APIs. One active chain/project means two implementing plans do not imply two
  delivery chains. Live pre-merge stops at ready-for-human-merge; run-level authority cannot
  waive that or artifact-specific production approval. Loopback stays simulated; provider-
  lifecycle work and new live capability remain separate.
- **DEC-7 - Bounded delivery and qualification.** Implement this child to local-work.
  Delegate reversible implementation/layout/test choices within these criteria.
  Human-only: planning confirmation, 4.1 demonstration admission/observation, installation,
  publication, push/provider writes, merge, deploy, issue closure and material criteria
  changes. Fixtures/local generation grant none of these. The operator may separately
  authorize the disposable local integration exercise in 4.1, not real epic/provider merge.
  No selected issue admission is requested; no issue-specific unattended-agreement block.
- **DEC-8 - No speculative sibling prerequisite.** Reuse existing session/scheduling,
  native planning/CI acceptance and factory interfaces. Do not wait for model, canvas,
  review, eval or provider changes merely because they share epic 210d10. An actual
  missing owner capability stops the affected promise for scoped decision, not a silent
  dependency or sibling rewrite. Sibling source/checklist state is not delivered authority.
- **DEC-9 - Delegate routine approvals, preserve real gates.** The run agreement supplies
  bounded decisions so the coordinator can answer routine child questions and drive
  in-scope continuation through existing tools rather than forwarding every approval/
  manual coordination action to the operator. Reuse selected runtime/finish/permissions.
  Existing /ci/autopilot still performs implementation, evidence and finalization.
  A host-required permission cannot be suppressed by skill text; installation/settings
  changes are not a workaround. Explicit human steps and material intent remain human.
  Preserve a genuine pending gate and surface it once with new actionable facts; do not
  mark human work complete or reinterpret unattended as unlimited authority.
