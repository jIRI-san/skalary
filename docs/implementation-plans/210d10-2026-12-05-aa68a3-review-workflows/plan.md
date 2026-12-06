# aa68a3: Review workflows
<!-- plan-id: aa68a3 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:a4e6860ed061f770973a2d55831ef9cbd602e5840dc9da97072f1ebae7167383 -->
<!-- epic: 210d10 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md)
- References — [assets/references.md](assets/references.md)

## Phase 1: Review a selected PR locally

- [x] 1.1 Ship the smallest usable `/review-pr` flow (REQ-1, REQ-2, RISK-1, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** With the native skill installed locally, a reviewer selects a GitHub PR (synthetic metadata and local remotes for proof) targeting a non-default branch, gets a fresh worktree at its head, a new VS Code window, and exact committed comparison endpoints and instructions.

  **Likely touchpoints:** `plugins/code-review/skills/review-pr/`, owning manifest and generated catalog, focused fixture and native consumer tests. Reuse publisher tooling; add a helper only where identity, checkout or launch needs deterministic enforcement.

  **Constraints:** Resolve the provider's target and head, not the default branch or dirty changes. Fetch read-only and create only a fresh review worktree. Use `code --new-window` plus documented Graph steps when equivalent or the exact Git comparison. Under selected `DEC-2`, manual comparison is acceptable and automatic diff focus is not required.

  **Verify:** `ReviewPr.ExactLocalComparison` and `ReviewPr.NativeLaunch`: one diverged non-`main` fixture, two PR-only files, one target-only file and a dirty caller checkout. Assert exact endpoints, changed-file set, unchanged original checkout, native discovery, launcher arguments with a path containing spaces, and honest failure with no editor. Target 4-5 minutes including setup and waits. Actual window/Graph behavior is checked in 1.3.

  **Stop/escalate when:** Repo or refs cannot be verified, no unique merge base exists, a path would be overwritten, or safe local checkout is unavailable. Missing editor yields a retained review worktree and exact comparison instructions, not a claimed window.

  </details>
- [ ] 1.2 Add Azure Repos resolution and provider-specific human review handoffs (REQ-1, REQ-3, RISK-1, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** An identified Azure DevOps Services PR uses the same local preparation with provider-specific source/target resolution, then hands the human to the Azure Repos page. GitHub points to official extension Review Mode and web fallback.

  **Likely touchpoints:** native skill and owning resolver, fixtures, `docs/design-notes/architecture/review-pr.design.md` and its index, and native catalog.

  **Constraints:** Treat PR text and provider responses as data; use existing authorized access. Don't use Azure's last merge commit as head or assume its last-merge input OIDs are live. No extension setup, review drafts/posts, votes, push, merge or lifecycle repair by the skill.

  **Verify:** `ReviewPr.ProviderHandoff`: GitHub and Azure DevOps Services metadata fixtures with non-default targets, stale/missing refs and unreadable or mismatched source repository. Assert distinct handoffs, exact refs, explicit refusal before launch and zero provider writes. Target 3-5 minutes including setup. At most one admitted read-only ref/metadata cross-check per provider to qualify automatic resolution; target 5 minutes each including auth and fetch. If unavailable, mark fixture-only coverage.

  **Stop/escalate when:** Provider identity or a fresh ref cannot be demonstrated (including unverifiable forks), auth is unavailable, or resolving the source would need provider writes. Do not claim support from fixtures alone.

  </details>
- [ ] 1.3 Check the desktop handoff on a local fixture (REQ-2, REQ-3, RISK-2) @human [after: 1.2] `S`
  <details><summary>Details</summary>

  **Steps:**
  1. Invoke the skill on the fixture with another desktop VS Code checkout open. Do not grant new Workspace Trust or install extensions for this check.
  2. Use the suggested Graph comparison only if the endpoints match; otherwise use the printed Git comparison. Inspect the provider-specific instructions without submitting anything.

  **Verify:** A separate window is rooted in the new worktree. The exact comparison includes both PR files and excludes target-only and dirty changes. Record whether the Graph opened the equivalent multi-file diff or required the Git fallback. Target 5 minutes including launch. This proves neither extension attachment to the worktree nor provider writes.

  **Rollback:** Close the new window. Preserve edits; remove only a known clean disposable fixture with operator permission.

  </details>

## Phase 2: Qualify the built-in security specialist for `/cr`

- [ ] 2.1 Qualify the specialist with an inert scope fixture (REQ-4, RISK-4) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** On each claimed App/CLI host, determine whether installed `/cr` can invoke the native task, constrain actual scope, and inspect live completion and findings. Record version, admitted scope variants, role/accounting evidence and exclusions.

  **Likely touchpoints:** review-reporting design note, focused compatibility fixture and native host introspection.

  **Constraints:** Use an admitted disposable repository with inert text markers, no real code review, secrets or exploit samples. No slash chaining, secondary CLI session, automatic fallback or SDK dependency. Check only the proposed matching slot per host; don't infer VS Code, cloud or container support. Criteria confirmation alone does not authorize live qualification.

  **Verify:** `ReviewSecurity.ExactHostContract`: use selected and excluded paths or revisions and a worktree-only delta. Require observable actual scope and live terminal status, not only a free-text verdict. Target 5 minutes per host including setup and one bounded observation; use deterministic fixtures for error cases, not extra live calls.

  **Stop/escalate when:** Installed `/cr` access, exact actual source/scope, read-only behavior, accepted model/role accounting or reliable completion cannot be shown. Record the limit and do not enable that route.

  </details>
- [ ] 2.2 Apply the confirmed routing choice to `/cr` (REQ-4, REQ-5, RISK-4, RISK-5) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Preserve direct review on unqualified routes. Under selected `DEC-1`, use one bounded advisory task for a named security concern only after exact scope, completion and current role/budget compatibility are qualified; otherwise record host limits and leave runtime routing unchanged.

  **Likely touchpoints:** `plugins/code-review/skills/cr/SKILL.md`, review-reporting design note, focused review policy/current evidence tests, native package metadata. Touch scope/report helpers only for a demonstrated gap. Serialize edits if both phases need shared package files.

  **Constraints:** Direct first, one-for-one existing call slot, every attempt counts. No alias/effort or independence bypass, implicit retries or rescans. Preserve the four-link findings rubric. Failed, interrupted, malformed or wrong-scope selected tasks leave `incomplete`. No automatic `/review-pr` handoff.

  **Verify:** `ReviewSecurity.BoundedAdvisoryResult`: tight routing and verdict fixtures for zero routine delegates, one qualified in-budget call if admitted, unsupported/over-budget routes and non-clean failed/incomplete/wrong-scope tasks. Include filtering of unsubstantiated findings and native catalog drift checks. Target 4-5 minutes including setup and waits.

  **Stop/escalate when:** A route needs an unapproved role/model exception, unsupported API or extra delegate. Keep independent `/review-pr` work usable.

  </details>
