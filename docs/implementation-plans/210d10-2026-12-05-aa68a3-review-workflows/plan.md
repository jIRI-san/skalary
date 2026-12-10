# aa68a3: Review workflows
<!-- plan-id: aa68a3 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:e2a5e00716562aa014dbe8cdd31a61a6b266a1413c6d79f21d9475d6fb71f151 -->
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
- [x] 1.2 Add Azure Repos resolution and provider-specific human review handoffs (REQ-1, REQ-3, RISK-1, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Manual disposition:** Integrated fixture-backed provider support from retained commit
  `3b3fed677ee4f7c269435f19cb2d4f0bedb7c786` (cherry-picked as `95a7ae95`) with
  focused passing checks (`ReviewPrProvider`, `ReviewPr`, `ReviewPrNative`,
  `ReviewConsumerInstall`, `PluginScriptBundle`). One live read-only GitHub metadata
  cross-check succeeded on [#43](https://github.com/jIRI-san/skalary/pull/43). Azure
  live read-only cross-check remained unavailable because `az` is not installed in this
  environment, so support remains fixture-qualified only as required by the step.

  **Outcome:** An identified Azure DevOps Services PR uses the same local preparation with provider-specific source/target resolution, then hands the human to the Azure Repos page. GitHub points to official extension Review Mode and web fallback.

  **Likely touchpoints:** native skill and owning resolver, fixtures, `docs/design-notes/architecture/review-pr.design.md` and its index, and native catalog.

  **Constraints:** Treat PR text and provider responses as data; use existing authorized access. Don't use Azure's last merge commit as head or assume its last-merge input OIDs are live. No extension setup, review drafts/posts, votes, push, merge or lifecycle repair by the skill.

  **Verify:** `ReviewPr.ProviderHandoff`: GitHub and Azure DevOps Services metadata fixtures with non-default targets, stale/missing refs and unreadable or mismatched source repository. Assert distinct handoffs, exact refs, explicit refusal before launch and zero provider writes. Target 3-5 minutes including setup. At most one admitted read-only ref/metadata cross-check per provider to qualify automatic resolution; target 5 minutes each including auth and fetch. If unavailable, mark fixture-only coverage.

  **Stop/escalate when:** Provider identity or a fresh ref cannot be demonstrated (including unverifiable forks), auth is unavailable, or resolving the source would need provider writes. Do not claim support from fixtures alone.

  </details>
- [x] 1.3 Check the desktop handoff on a local fixture (REQ-2, REQ-3, RISK-2) @human [after: 1.2] `S`
  <details><summary>Details</summary>

  **Manual disposition:** Human retry confirmed a separate VS Code window opened on the prepared fixture review worktree; Graph comparison matched the exact endpoints and showed only `first PR file.txt` and `second.txt` (excluding `target-only.txt`). Workspace Trust banner was present and left untouched.

  **Steps:**
  1. Invoke the skill on the fixture with another desktop VS Code checkout open. Do not grant new Workspace Trust or install extensions for this check.
  2. Use the suggested Graph comparison only if the endpoints match; otherwise use the printed Git comparison. Inspect the provider-specific instructions without submitting anything.

  **Verify:** A separate window is rooted in the new worktree. The exact comparison includes both PR files and excludes target-only and dirty changes. Record whether the Graph opened the equivalent multi-file diff or required the Git fallback. Target 5 minutes including launch. This proves neither extension attachment to the worktree nor provider writes.

  **Rollback:** Close the new window. Preserve edits; remove only a known clean disposable fixture with operator permission.

  </details>

## Phase 2: Demonstrate one built-in security specialist invocation

- [x] 2.1 Observe one specialist invocation on an inert fixture (REQ-4, REQ-5, RISK-4) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** On one selected current host, observe that the existing native specialist is called with a bounded inert-fixture request and returns a response. Record the actual invocation, host, completion outcome and response; do not claim exact scope, security coverage or `/cr` integration.

  **Manual disposition:** On 2026-12-06, the coordinating parent relayed the operator's acceptance of the already-observed call. One native `security-review` task returned `INERT-INVOCATION-AA68A3` and reported reading the inert fixture, at source `8ab73c65e614cdb7c590976505d40a02cd1489bc` with criteria `9dc26b95c159672468752a41ccb0d149e2d74a68` on App 1.6.2 / CLI 1.0.119-3. This is operator-directed manual progress, not a CI slice acceptance, scope verification or security coverage. The prior journal remains unchanged.

  **Likely touchpoints:** one disposable inert fixture, the existing native task tool and the review-reporting design note.

  **Constraints:** Separate admission names the fixture, current host, read-only task and existing budget/role allowance before the call. Use inert text only, not this repository's code, secrets or exploit samples. Make one call, no automatic retry, host/scope matrix, slash chaining, secondary CLI, fallback or SDK dependency. Criteria confirmation alone does not authorize it or replace the pinned execution identity.

  **Verify:** `test:ReviewSecurity.InvocationResponse` observes actual tool dispatch and a completed live response, not a mock. Report the fixture and requested read-only boundary as requested, not proven scope. A returned response is an invocation demonstration, never a clean security review. Target 5 minutes including setup and observation; no extra call for error cases.

  **Stop/escalate when:** No admitted read-only invocation is available within existing role/budget policy, identity differs, or the task fails, is interrupted or remains incomplete. Record the actual outcome, leave the step unchecked and preserve `/cr` runtime. Elapsed time alone neither cancels a task nor proves completion.

  </details>
- [x] 2.2 Document the invocation result without changing `/cr` routing (REQ-4, REQ-5, RISK-4, RISK-5) [after: 2.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Document the actual 2.1 result and its narrow meaning. Preserve direct `/cr` review; a returned response does not enable a specialist route.

  **Likely touchpoints:** `docs/design-notes/architecture/review-reporting.design.md`. No runtime/helper or package changes are needed for this documentation outcome.

  **Constraints:** Preserve direct-first behavior, call ceiling, alias/effort and independence rules, four-link findings rubric and current evidence/report semantics. Failed, interrupted, malformed, wrong-scope or incomplete selected work cannot be clean. No automatic `/review-pr` handoff or additional invocation.

  **Verify:** `file:docs/design-notes/architecture/review-reporting.design.md#exists` locates the note; inspect its contents for an accurate distinction between observed dispatch/response and unproven scope/coverage. Compare the source diff: `/cr` dispatch/report logic and shared model policy remain unchanged. File existence alone is insufficient. Target 2 minutes; reuse the live result, not another call or an invented test matrix.

  **Stop/escalate when:** The claimed result lacks actual completion evidence or the proposed text implies coverage, scope qualification or routing approval. A routing change requires a separate future scope decision.

  </details>
