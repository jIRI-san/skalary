# QZ pilot: authorization and evidence

## Approved scope (2026-11-30)

- Target: [jIRI-san/qz#3](https://github.com/jIRI-san/qz/issues/3). Original QZ base: `main@78d90995bcd5b600607c167889df07ca3226dbe0`. Recheck before dispatch; do not silently substitute another base.
- Skalary publisher: `jIRI-san/skalary@73e48087ea02ef54733684bd2d5c824bd8097fd4`. Native companions: `autopilot`, `continue-implementation`, `create-implementation-plan`, `design-review`, `code-review`, `factory-loop`. No personal plugin changes or vendoring into QZ.
- Approving decision: **Approve the bounded pilot**, **5,000 Copilot credits total** across pilot sessions, qualification, and assessment. Not a per-host allowance. Stop before additional dispatch if expenditure or permissions cannot be bounded. No prior throwaway-run allowance is additive.
- Compare the native App and a fresh CLI container using the same confirmed QZ issue plan and starting revision in separate worktrees. Neither comparison run publishes. Human acceptance of both hosts remains a separate gate.
- Local reproduction: two authenticated QZ nodes, one disposable Docker-backed kind cluster, pilot-owned services and storage. A temporary checksum-verified kind binary is allowed. Check each node separately for distinct IDs, mutual visibility, and agreement on the leader. Clean up only pilot-owned resources.
- After successful qualification and human acceptance: one publisher, `feature/qz-3-local-kind` to `main`, one unmerged QZ PR; a separate reporter for `qz/local-k8s-smoke` on the exact tested head. Verify provider access, identity, trigger exclusions, and reconciliation before a live write. No publisher/reporter credentials in the implementation container, image, or pods.
- Feedback owner: factory pre-merge lifecycle. Read-only destination: this existing Skalary session (`f65ba40d-621c-40ea-8244-2ad269f8a03b`). Only the confirmed plan and its sanitized run journal at exact revisions; no product source, credentials, or transcripts. One advisory assessment, no automatic edits.
- Exclusions: no merge, issue closure, registry push, shared cluster, staging, AKS, or production.

## Evidence status

The issue was open and there were no open QZ PRs at admission. The issue-linked planning worktree started at the approved QZ base. A read-only native payload was materialized from the exact Skalary publisher. Materialization is not proof that the App or container loaded it.

Pending: confirmed QZ plan ID and starting revision; observed host, plugin origin, credit and permission boundaries; both host runs and human acceptance; real PR, head-bound status, keyed assessment, and replay evidence. This file records authorization, not a passed gate or successful pilot.
