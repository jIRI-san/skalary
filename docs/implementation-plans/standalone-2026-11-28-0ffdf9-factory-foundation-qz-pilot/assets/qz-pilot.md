# QZ pilot: authorization and evidence

## Approved scope (2026-11-30)

- Target: [jIRI-san/qz#3](https://github.com/jIRI-san/qz/issues/3). Original QZ base: `main@78d90995bcd5b600607c167889df07ca3226dbe0`. Recheck before dispatch; do not silently substitute another base.
- Skalary publisher: `jIRI-san/skalary@73e48087ea02ef54733684bd2d5c824bd8097fd4`. Native companions: `autopilot`, `continue-implementation`, `create-implementation-plan`, `design-review`, `code-review`, `factory-loop`. No personal plugin changes or vendoring into QZ.
- Initial approval: **Approve the bounded pilot**, **5,000 Copilot credits total**, not per host. The operator subsequently clarified that the spending guard for this test is preventing a runaway, not proving an enforceable real-time meter in the App. Retain the figure as a planning limit where usage is observable; no new allowance was requested. Do not infer usage from missing data or loosen credential boundaries.
- Runaway guard: one coordinator, one disposable App setup/probe and one fresh CLI container for the same confirmed plan; no duplicate implementation outside those runs. Use bounded checks and inspect progress/available usage at handoffs. Do not automatically retry an unchanged failure, replace idle sessions, or issue repeated paid calls while waiting. Stop on repeated/no-progress work, unexpected fan-out, or observed spend approaching the planning limit.
- Compare the native App and a fresh CLI container using the same confirmed QZ issue plan and starting revision in separate worktrees. Neither comparison run publishes. Human acceptance of both hosts remains a separate gate.
- Local reproduction: two authenticated QZ nodes, one disposable Docker-backed kind cluster, pilot-owned services and storage. A temporary checksum-verified kind binary is allowed. Check each node separately for distinct IDs, mutual visibility, and agreement on the leader. Clean up only pilot-owned resources.
- After successful qualification and human acceptance: one publisher, `feature/qz-3-local-kind` to `main`, one unmerged QZ PR; a separate reporter for `qz/local-k8s-smoke` on the exact tested head. Verify provider access, identity, trigger exclusions, and reconciliation before a live write. No publisher/reporter credentials in the implementation container, image, or pods.
- Feedback owner: factory pre-merge lifecycle. Read-only destination: this existing Skalary session (`f65ba40d-621c-40ea-8244-2ad269f8a03b`). Only the confirmed plan and its sanitized run journal at exact revisions; no product source, credentials, or transcripts. One advisory assessment, no automatic edits.
- Exclusions: no merge, issue closure, registry push, shared cluster, staging, AKS, or production.

## Evidence status

The issue was open and there were no open QZ PRs at admission. The issue-linked planning worktree started at the approved QZ base. A read-only native payload was materialized from the exact Skalary publisher. Materialization is not proof that the App or container loaded it.

**App admission stopped before implementation.** On desktop App 1.5.0, the QZ session produced a two-phase draft (SHA-256 `7fb598b8ec55ac9ec595f263421a507fb0d3e3c0ac428c1c0a41ecf991c25071`): image/lifecycle, then authenticated smoke/reporting. The coordinator verified the draft digest and clean QZ worktree at the approved base. The draft is not a confirmed shared QZ plan.

The exposed session metadata did not establish the six active plugin origins or an enforceable share of the aggregate credit ceiling. The [App customization guide](https://docs.github.com/en/copilot/how-tos/github-copilot-app/customize-github-copilot-app#adding-plugins) describes installation and enablement, not the revision this session loaded. The [SDK session limit](https://docs.github.com/en/copilot/how-tos/copilot-sdk/features/session-limits) is a per-session soft cap checked after calls. At this stop there had been no paid implementation dispatch, kind cluster, PR, status, or assessment.

**Approved validation retry:** remove only colliding Skalary skill/agent definitions on the disposable QZ qualification branch, never from the product PR. Enable the pinned native plugins without altering personal installs. In a fresh App session, compare the actually resolved component paths/bytes with the candidate and execute a real helper from that origin. Repeat independently in the fresh CLI container, not the kind cluster. A materialized plugin directory, a menu entry or a standalone CLI result is not App proof. The absent App credit meter is no longer an admission blocker by itself.

Pending: confirmed QZ plan ID and common starting revision; observed plugin origins and permissions; both host runs and human acceptance; real PR, head-bound status, keyed assessment, and replay evidence. This file records authorization, not a passed gate or successful pilot.
