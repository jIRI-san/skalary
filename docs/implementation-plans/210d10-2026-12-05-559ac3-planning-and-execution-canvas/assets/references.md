# References

## Repository evidence

- [Epic `210d10`](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md), approved base
  `fbdca837f29d0807e2e7a06a5dd19f416ac50604`, Goal and Decomposition notes. The installed
  `/cip` bounded reader accepted this selected epic. The filtered index
  (`planning and execution canvas|Copilot App canvas|canvas renderer|plan canvas|workflow projection`)
  returned this epic only and reported no indexing errors; this is not proof that no other precedent exists.
- [Direct workflow](../../../architecture-notes/arch-direct-workflow.md),
  [native distribution](../../../architecture-notes/arch-install-confinement.md), and
  [plan workflow](../../../design-notes/architecture/plan-workflow.design.md): existing owners,
  criteria baseline, review/confirmation and lifecycle boundaries.
- [`PlanState.psm1`](../../../../scripts/skalary/PlanState.psm1) (`Get-PlanMetadata`,
  `Get-PlanExecutionWave`) and the [App coordinator guide](../../../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md#portable-coordination-journal)
  identify existing source mechanics: plan structure, dependency-ready work, and ordered coordinator
  journal events with assignment/reference and blocker context. The journal distinguishes recorded
  activity from live acceptance. Child 3's committed contract confirms the owner-facing source
  semantics, not an implemented canvas consumer path.
- [`launch-ci-container.ps1`](../../../../plugins/autopilot/scripts/launch-ci-container.ps1#L185)
  labels launched containers with a run ID on that route. Other labels include operational metadata
  that should not be exposed. The label is not proof the viewer can identify the correct run, engine
  or current container; retained/legacy routes are not assumed equivalent.

## Operator-confirmed child 3 source contract

Parent handoff, 2026-12-05: **Planning and execution workflow**
(`0ebae0 — planning-execution-workflow`),
`docs\implementation-plans\210d10-2026-12-05-0ebae0-planning-execution-workflow\plan.md`,
operator-confirmed against committed criteria baseline
`8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`. This confirms the child's source-interface prose, not
implemented behavior or this plan's acceptance criteria. The sibling plan is not in this worktree;
the content below is the parent's handoff of the confirmed contract.

| Area | Confirmed existing surface | Contract limit |
|---|---|---|
| Plan identity and criteria | Workspace/root plus canonical plan ID selects the plan. `Get-PlanState -Json` reports structural markers, admission and checklist; `Get-PlanMetadata` adds phase/step role and `After`. A current `Test-PlanCriteriaBaseline` result verifies the baseline commit and marker. | Displayed markers alone do not prove confirmation. Plan identity does not identify a live session or run. |
| Planning assets and return | Confined `assets/intent.md` separates wording/interpretation; `assets/decisions.md` records planning decisions; `assets/design.md` holds RFC/diagram references. Return through the original live owner picker when available; otherwise normal `/cip` with plan and decision/criterion reference. Changed confirmed promises require scoped reconfirmation. | No generic open-point IDs, timestamps or deep link. No answer/edit transport. A saved decision is not a live open question. |
| Run and execution decisions | A known owner's journal binds plan, criteria, run, writer, runtime and slices. Exact-source checked integrations establish accepted progress. Matched App observations report activity or pending input. Ordinary App decisions use `assets/unattended-decissions.md`; issue execution uses typed decisions and blocker history from `Get-CiIssueHandback`. | A plan alone maps to no run/session. Activity, pending input, or historical handback does not prove completion/live status. Missing, stale and terminal history remain distinct. |
| Container | `Identity.DockerImageId` identifies an image. Owner attempt/recovery observations may report exits and blockers. | Image ID and attempt exit establish no live container/status or accepted progress. Never infer acceptance from `Accepted=false`. |

Child 3's proposed changes clarify bounded notes, handbacks and progress wording on existing
surfaces. They do not add a schema, exporter, new authority or canvas mutation. Treat this owner
contract as a read-source boundary, not evidence that these paths are already implemented end to end.

## Host observations (2026-12-05)

| Verified in this session | Not established |
|---|---|
| Serving Copilot desktop App `1.6.2` (`get_app_info`). `extensions_manage list` reported the running plugin-owned `ai-credits-breakdown`; `list_canvas_capabilities` returned that provider's input and action schemas. The built-in Editor accepts a scoped existing Markdown path but advertises no canvas actions. | Native Skalary packaging/activation, proposed panel rendering, contextual return to `/cip`, remote/headless support and extension access to live scoped App session observations. No prototype or UI trial was run. |
| Installed SDK `docs/extensions.md`, `canvas.d.ts` and generated `rpc.d.ts` describe runtime-owned discovery/registration, open/close/action routing, host renderer capability, and provider URL/title/status. Canvas types are experimental. The installed canvas guide documents loopback iframe rendering, no privileged iframe bridge, and rehydration after provider reconnect. | Provider connection does not establish data access or freshness. The App agent's scoped `get_session` returned this session's activity; that does not imply extension access, worker assignment identity, or support on another host. |
| Local `podman info` received an engine reply (`crun`, exit 0, 1.05 s); no machine was started and no containers were listed. | No matching run's container, run-to-engine association, or extension permission to inspect one was verified. Do not infer that a container is running or stopped. |
