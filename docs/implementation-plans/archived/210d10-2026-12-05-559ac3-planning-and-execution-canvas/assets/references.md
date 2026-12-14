# References

## Repository evidence

- [Epic `210d10`](../../archived/epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md), approved base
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
- [`launch-ci-container.ps1`](../../../../plugins/autopilot/scripts/launch-ci-container.ps1)
  labels launched containers with a run ID on that route. Other labels include operational metadata
  that should not be exposed. The label is not proof the viewer can identify the correct run, engine
  or current container; retained/legacy routes are not assumed equivalent.

## Operator-confirmed child 3 source contract

Parent handoff, 2026-12-05: **Planning and execution workflow**
(`0ebae0 — planning-execution-workflow`),
`docs\implementation-plans\210d10-2026-12-05-0ebae0-planning-execution-workflow\plan.md`,
operator-confirmed against committed criteria baseline
`8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`. This confirms the child's source-interface prose, not
implemented behavior or this plan's acceptance criteria at that date. This is the original handoff;
the prerequisite is now present under the archive, as reconciled below.

| Area | Confirmed existing surface | Contract limit |
|---|---|---|
| Plan identity and criteria | Workspace/root plus canonical plan ID selects the plan. `Get-PlanState -Json` reports structural markers, admission and checklist; `Get-PlanMetadata` adds phase/step role and `After`. A current `Test-PlanCriteriaBaseline` result verifies the baseline commit and marker. | Displayed markers alone do not prove confirmation. Plan identity does not identify a live session or run. |
| Planning assets and return | Confined `assets/intent.md` separates wording/interpretation; `assets/decisions.md` records planning decisions; `assets/design.md` holds RFC/diagram references. Return through the original live owner picker when available; otherwise normal `/cip` with plan and decision/criterion reference. Changed confirmed promises require scoped reconfirmation. | No generic open-point IDs, timestamps or deep link. No answer/edit transport. A saved decision is not a live open question. |
| Run and execution decisions | A known owner's journal binds plan, criteria, run, writer, runtime and slices. Exact-source checked integrations establish accepted progress. Matched App observations report activity or pending input. Ordinary App decisions use `assets/unattended-decissions.md`; issue execution uses typed decisions and blocker history from `Get-CiIssueHandback`. | A plan alone maps to no run/session. Activity, pending input, or historical handback does not prove completion/live status. Missing, stale and terminal history remain distinct. |
| Container | `Identity.DockerImageId` identifies an image. Owner attempt/recovery observations may report exits and blockers. | Image ID and attempt exit establish no live container/status or accepted progress. Never infer acceptance from `Accepted=false`. |

Child 3's changes clarify bounded notes, handbacks and progress wording on existing surfaces.
They do not add a schema, exporter, new authority or canvas mutation. The current inspection below
establishes delivered reader behavior, not an end-to-end canvas implementation.

## Historical host observations (2026-12-05; not current qualification)

| Verified in this session | Not established |
|---|---|
| Serving Copilot desktop App `1.6.2` (`get_app_info`). `extensions_manage list` reported the running plugin-owned `ai-credits-breakdown`; `list_canvas_capabilities` returned that provider's input and action schemas. The built-in Editor accepts a scoped existing Markdown path but advertises no canvas actions. | Native Skalary packaging/activation, proposed panel rendering, contextual return to `/cip`, remote/headless support and extension access to live scoped App session observations. No prototype or UI trial was run. |
| Installed SDK `docs/extensions.md`, `canvas.d.ts` and generated `rpc.d.ts` describe runtime-owned discovery/registration, open/close/action routing, host renderer capability, and provider URL/title/status. Canvas types are experimental. The installed canvas guide documents loopback iframe rendering, no privileged iframe bridge, and rehydration after provider reconnect. | Provider connection does not establish data access or freshness. The App agent's scoped `get_session` returned this session's activity; that does not imply extension access, worker assignment identity, or support on another host. |
| Local `podman info` received an engine reply (`crun`, exit 0, 1.05 s); no machine was started and no containers were listed. | No matching run's container, run-to-engine association, or extension permission to inspect one was verified. Do not infer that a container is running or stopped. |

## Current source comparison (2026-12-10)

Source checkout before recovery: `a2499ea9679c6a2dfe46fbf16d13412fd5de64bf`.
Restored original plan: `e40c365f451cda71a81b41d05c1954815ac74834`.
The installed `Test-PlanCriteriaBaseline` returned `ready` at that restored commit before edits.
`Get-PlanState -Reference 559ac3 -Json` reported no unmet dependencies, five pending original
steps, no selected execution mode and a confirmed context. This is structural/baseline readiness,
not implementation authorization or proof of a canvas.

| Change/evidence | Consequence for this plan |
|---|---|
| Current [plan workflow read sources](../../../design-notes/architecture/plan-workflow.design.md#read-only-ownership-and-plan-references) and [PlanWorkflow.Tests.ps1](../../../../tests/skalary/PlanWorkflow.Tests.ps1), `test:PlanWorkflow.ReadOnlySources` / `test:PlanWorkflow.HumanPlanReferences` | The prerequisite now has implemented reader examples for draft baseline failure, confined assets, owner journal, issue handback and exact accepted refs. Retain the source boundary and ID+slug display, not old proposed-only wording. |
| [CoordinationJournal.psm1](../../../../scripts/skalary/CoordinationJournal.psm1), `Read-CiCoordinationJournal -ReadOnly` | Requires an existing owner's handle and checks header identity; opening a writer is not a read adapter. Ordinary run views accept existing owner results, not a journal-directory scan or reconstructed acceptance. |
| [CiIssue.psm1](../../../../scripts/skalary/CiIssue.psm1), `Get-CiIssueHandback` | Recorded read requires explicit owner/plan/run and exact repository roots; it restores historical acceptance read-only and returns `RequiresCurrentEvidenceAndScopeReview = true`. Do not show it as fresh proof. |
| [Archived prerequisite](../../archived/210d10-2026-12-05-0ebae0-planning-execution-workflow/plan.md) and archived epic | Preserve dependency and provenance. Local archived epic table never included every original child; its archive does not complete this missing canvas child or justify editing sibling history. |
| Current [direct workflow contract](../../../architecture-notes/arch-direct-workflow.md), `/unatended`, review-layer and finalization distinctions | Show existing scoped owner records without adding epic scheduling, factory controls or assumptions that a recovered/terminal run is resumable. No new dependency on those siblings. |
| `extensions_manage guide` and installed SDK `docs/extensions.md`, `canvas.d.ts` | Current docs expose plugin source selection, request-driven activation (`schemaVersion: 1`, `initialization: module`) and live callback `ctx.session`/`ctx.workingDirectory`. Experimental types remain a risk. No SDK package version was established; a package manifest was absent at the documented SDK root. |
| `extensions_manage list`: dormant `plugin:ai-credits-breakdown:ai-credits-breakdown` under installed marketplace `awesome-copilot` | Current evidence is not limited to an App-bundled example. Its `com.github.copilot/extensions/ai-credits-breakdown/{extension.mjs,extension.json}` layout and native manifest/activation sidecar were read. No code copied, provider opened, Skalary installed or global state changed. |
| [Native distribution note](../../../design-notes/architecture/plugin-registry.design.md), [manifest schema](../../../../schemas/plugin/plugin.schema.json), publisher scripts | Native inventory already supports declared resource files; do not assume the unrelated example's manifest fields pass Skalary's closed schema. Qualify normal package discovery and reader closure; change shared schema only if a concrete required field is demonstrated and scoped approval permits it. |

### Investigation limits

- The selected prerequisite test invocation used `Run-UnitTests.ps1`, one test file and the two
  exact names above. It discovered the tests but hit the unchanged 60-second focused timeout:
  `FocusedTimeout: selected unit tests exceeded 60 seconds; its process tree was terminated.`
  No fresh pass is claimed. Source inspection and existing test definitions establish the contract;
  execution must obtain its own bounded current proof. Do not broaden to full suites or extend limits.
- No live worker, run, container, native Skalary install or rendered panel was inspected. The
  positive live path remains unqualified; the requested unavailable path remains required.
- No new pending capture exists in this restored plan. The selected three historical artifacts
  were this plan's intent, the prerequisite's intent and the archived epic intent, read through
  the installed confined reader. The filtered index reported no errors but could not find this
  plan until its explicit original commit was restored. History is context, not renewed permission.

## Human App qualification (2026-12-12)

The operator explicitly confirmed **"Confirm qualification and record 3.2"** for
`559ac3 — planning-and-execution-canvas`. Earlier questions about credits were clarification only;
the human gate remained open until that confirmation.

**Exact target:** native `planning-execution-canvas` **1.0.7**, publisher commit
`0391e001783ee90a6d905479664c12c69ba43e8c`, on local Windows Copilot desktop App **1.7.0**
(`get_app_info`). All 19 installed manifest/resource files matched that Git revision before and
after the checks. Step 3.2's old 1.0.6 label is updated to the tested 1.0.7 payload, which includes
the approved step 2.3 change; protected criteria are unchanged.

**Consumer scope:** input-free App Open used the current App worktree. Separate explicit-root
panels read a disposable standalone Git consumer under the session artifact
`canvas-qualification-1.0.7\owner`, with no authoring `scripts` or `plugins` directories.
Its `abc123 — intent` confirmed fixture and `def456 — qualification-draft` draft fixture use
synthetic, clearly labeled journal/decision data, not a live implementation session.

| Check | Observed evidence |
|---|---|
| Native Open and navigation | Operator confirmed Active filtering, no automatic plan/run selection, searchable ID-and-slug selection that stays open, 7/8 real-plan checklist progress, document tiles, rendered Markdown and contents navigation. |
| Draft, confirmed and history sources | Operator confirmed draft/unverified versus verified criteria, a source-specific missing-history error without lost documents, 1/4 fixture checklist progress, explicit recorded-run selection, and ordinary-only decision history separate from the selected journal. Diagram and raw script content stayed inert. |
| Scheduled and manual refresh | Operator kept the confirmed fixture visible and observed `BASELINE` change to `AUTO-REFRESH-2` without clicking Refresh or reopening. After confirming auto-refresh was off, the operator observed `MANUAL-REFRESH-3` only after manual Refresh; the reader stayed open and auto-refresh stayed off. The 1/2/5/10-minute choices were visible; longer delays remain fixture-tested, not human wall-clock observations. |
| Owner result and reconnect | The native action projected an existing checked fixture integration for step 1.3; the operator confirmed its owner-checked display. Provider reconnect reset off/5-minute controls to on/1 minute, did not select a recorded run, and did not restore transient owner acceptance as current. |
| Workflow independence and re-enable | With the canvas disabled, its native provider disappeared while installed CIP resolution and CI admission still worked without starting implementation. Re-enabling left the provider dormant and the retained page correctly warned that it was stale/unverified. Opening the same panel activated the provider and restored the page. The operator then confirmed qualification. |
| Return references and usage | Final human confirmation covered the copyable ordinary `/cip` return, conversation-wide viewing-session usage, already-included configured-agent subtotals and unavailable child/task costs. No cost estimate, zero-for-unknown or plan-wide total was claimed. |
| Read-only owner boundary | After restoring only the deliberately changed fixture marker, all 16 fixture and 11 real-plan file hashes matched their pre-check values. Both Git worktrees were clean before recording this approval. |

**Limits:** no live App child or owner-matched Podman observation was available in this fixture.
Their unavailable presentation was checked; real live matching, per-child credits and lifetime
active time are not qualified by this record. The provider was restored to enabled. This human
confirmation completes step 3.2, not the separate whole-plan final review or archive lifecycle.
