# Model and harness benchmark

## App qualification: live pilot blocked

Read-only inspection on 2026-12-11: Copilot App `1.7.0`, split runtime
`copilot-runtime.exe` / `runtime.node` version binding `1.0.124-3`, and native catalog revision
`5d99a26ab00fa34be5a3c59140f581797d47bb8b` (CI, autopilot, CIP, CR and DR).
The [App coordinator's local kickoff](../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md#admission-and-kickoff)
requests Fusion High (`auto` / `hydrafusion`, separate high reasoning and default context).
This is a request, not observed effective routing or a fixed-model claim.

| Prerequisite | What the inspected App surface establishes | Qualification result |
|---|---|---|
| Per-arm skill isolation | `create_session` selects a registered agent and a worktree with a kickoff; its schema has no per-session native skill allow/deny or revision override. The pinned native catalog proves source identity, not which instructions an arm can load. | **Unverified.** No inspected route makes CIP/CI genuinely unavailable to the control and selects exact current/adapted skill sources per arm while holding other inputs fixed. Not invoking a skill, or asking the agent to ignore it, is not isolation. |
| Scripted test-only interaction | `get_session` exposes pending questions and request IDs. `answer_session_input` responds on the real user's behalf to a coordinated session; it does not answer repository trust or MCP dialogs. `respond_to_session_plan_v2` resolves a real plan decision. | **Unsupported by these actions.** No fixture-only decision channel was observed. Fixed answers cannot supply real plan, permission, trust or publication authority. Unknown or ambiguous fixture questions must stop the trial. |
| Disposable write containment | The worker actually starts in a separate Git worktree. `create_session` offers a local worktree and a separate cloud route, but the inspected local worktree provides Git isolation, not a filesystem or credential boundary; the current command sandbox is off. | **Unsupported by local worktree alone; alternate App boundary unverified.** No inspected route on this setup establishes writable fixture-only containment and exclusion of real provider/deploy credentials. A temp directory or clean-tree check is not containment. |
| Exact per-trial usage attribution | The AI Credits Breakdown canvas exposes only `get_summary` for UTC day-range totals and excludes session IDs. Session-store usage is keyed by session/model as whole-session totals; the inspected interface does not demonstrate settled, deduplicated coverage of every child, reviewer and grader charge for an App trial. The [isolated CLI ledger](implementation.md) measures its own route. | **Unverified.** Neither aggregates nor CLI sidecars prove exact App trial attribution. Pending or missing charges remain unknown, not zero. |
| Enforceable aggregate credit ceiling | The App session kickoff exposes no campaign cap or reservation. AI Credits Breakdown exposes no cap action. `run_dynamic_workflow` documents `maxAiCredits` as a post-paid soft ceiling and is not the selected App session route. | **Unsupported by these surfaces.** No inspected App route enforces the ceiling or reserves a maximum charge covering all experimental work before spending. Polling, cancellation after a threshold, or post-run accounting cannot guarantee it. |

Keep the live authorization step pending. Admission needs all five capabilities on the same
qualified App route, followed by separate real operator authorization. At most three individual
starts count, including failures and interruptions; no automatic replacement or budget reset.
The 10,000-credit cap includes trial and non-trial work (nested calls, grading, review and
adaptation). Before another paid action, require settled, deduplicated trial and cumulative usage
and a hard stop or enforceable maximum charge within the remaining allowance.

No paid probe was used. The offline admission and budget examples test rejection rules only;
they do not exercise or certify runtime controls. Independent fixture and synthetic report work
can continue. Do not substitute CLI, SDK, Waza or Vally for App; changing the live promise
requires scoped planning reconfirmation.
