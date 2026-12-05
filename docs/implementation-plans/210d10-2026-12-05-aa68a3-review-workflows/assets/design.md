# Approved Design

## Outcome and proposed behavior

`/review-pr` opens one selected PR for human review. Local committed comparison works without a provider extension. `/cr` considers the built-in specialist only as bounded advice after direct evidence and only under `DEC-1`.

## Components and boundaries

- **Provider lookup:** GitHub can use `gh pr view` for target/head OIDs and fork identity. Azure DevOps Services exposes source/target refs and fork metadata; its `lastMerge*` fields describe merge evaluation, not guaranteed live Git tips. Verify Git endpoints against provider identity and the selected snapshot; surface drift. Do not assume a useful synthetic PR ref exists. Use a verified source ref or supported provider head ref, or stop.
- **Local comparison:** Prepare a fresh isolated Git worktree at the verified head. With a unique merge base, `git diff <merge-base> <head>` and `git diff <target-tip>...<head>` show the same committed PR delta. Leave the original files, branch and index untouched. No forced checkout, setup/tasks/hooks from reviewed code, or automatic trust. Fetch may update local Git objects or isolated refs; if safe materialization is unavailable, stop.
- **Editor:** Launch `code --new-window <worktree>`. Source Control Graph's **Compare with...** compares endpoints; use an existing ref at the expected merge base if available (the actual target ref works when its tip is that commit). **Compare with Merge Base** uses the base VS Code infers, not necessarily the PR target; use it only when endpoints match. If neither works, give the exact Git diff. Label a plain target-tip comparison as different. Do not create a ref or guess an undocumented CLI/command ID to force focus. No GitLens dependency.
- **Human review:** GitHub's official extension offers Review Mode, inline comments and submission from the PR description after sign-in. Attachment to this already-created worktree is not established: the human can try the documented path in the review worktree only for the same PR/head, or use GitHub web. Azure Repos uses local Git for diffs and its web UI for inline comments and votes. In-editor Azure review uses optional third-party extensions, not built-in Git support.
- **Host contract:** Installed standalone CLI `1.0.122-1` lists staged/unstaged or branch diff when clean; it doesn't establish arbitrary selectors, the intended base, untracked handling or proof of actual scope. GitHub documents App `/security-review` (public preview) and App/CLI `task` delegation. The local App exposes a read-only specialist role, not a proven exact-scope/result contract from installed `/cr`. VS Code's generic subagent support does not prove this native task is available. Do not extrapolate to cloud, remote, container or headless execution. Opt-in secret detection is distinct and remains out of scope.

## Caller-visible interface changes

- **Reviewer -> `/review-pr` -> provider reader** (`REQ-1`, `REQ-3`): `selected PR -> {provider URL, target repo/ref/tip, source repo/ref/head}` sketches the data, not a new schema. Success: a GitHub fork or Azure same-repo PR resolves its actual target. Failure: ambiguous selection, wrong repository, unreadable ref or stale metadata stops before setup. Check provider fixtures and admitted read-only evidence; the reader hides response mapping and auth.
- **Reviewer -> `/review-pr` -> Git/VS Code** (`REQ-1`, `REQ-2`, `DEC-2`): `verified endpoints -> {review folder, head, target, merge base, compare steps, window outcome}`. Success: separate folder at the selected head with matching comparison steps. Failure: ambiguous merge base or path collision stops setup; missing editor leaves a valid folder and exact Git instructions, not a claimed window. The skill hides verification/preparation, not the human Graph action or trust decision. Check a diverged two-file fixture and desktop UI.
- **`/cr` -> native specialist -> current `/cr` result** (`REQ-4`, `REQ-5`, `DEC-1`): `selected concern + verified source/scope -> scoped terminal result + advisory candidates` states required semantics, not host API fields. Success: one qualified call returns exact-scope evidence and candidates that `/cr` filters using input/attacker, reachable capability, affected asset and plausible impact. Failure: unknown capability before dispatch keeps the direct path; an unverifiable selected task yields `incomplete`, never clean or an automatic rerun. The host hides specialist internals; `/cr` owns evidence, budget and verdict. Check an inert scope fixture and deterministic routing and verdict cases.

## Program flow

```mermaid
flowchart TD
    A[Selected PR] --> B[Read metadata and verify exact refs]
    B -->|Verified| C[Prepare worktree and exact Git comparison]
    B -->|Unresolved| D[Stop with blocker]
    C --> E[Open VS Code window and provide Graph steps]
    E --> F[Human uses GitHub Review Mode or web, or Azure Repos web]
    G[Direct CR evidence] --> H{Qualified in-budget slot for named risk?}
    H -->|No| I[Existing direct path and honest coverage]
    H -->|Yes, separately authorized| J[One native specialist task]
    J --> K[Validate live scope, completion and findings]
    K -->|Unverifiable| L[Incomplete]
    K -->|Verified| M[Existing CR verdict rules]
```

## Tradeoffs and open choices

- `DEC-1` selected: admit the specialist only in a proven existing slot, after exact scope, completion and current role/budget compatibility are qualified; otherwise keep runtime unchanged. Standard review uses `primary-model-mid`/high; cross-subsystem escalation uses `primary-model-high`/high; the optional fresh-context `secondary-model-high`/high pass is reserved for a named risk. A specialist can fill only the matching slot if its actual role/model/effort and, where needed, independence are observable and compatible. A hidden runtime model is not proof of an alias binding. Every attempt counts toward three, not a free fourth call or a substitute for an unrelated concern. No SDK bridge, subprocess or matrix is implied.
- `DEC-2` selected: opening the worktree and handing off the exact comparison meets the focus goal. Manual Graph steps are acceptable when their endpoints match; otherwise supply the exact Git comparison. Installed VS Code `1.149.0` help lists `--new-window` and file-only `--diff`; automatic diff focus is not required.
- Elapsed budgets include setup, waits and cleanup. Five minutes is the target per focused check; none is planned over ten. If a check would exceed ten minutes, explain the specific live evidence a shorter fixture cannot provide and route approval before proceeding. Time alone neither ends a specialist invocation nor proves completion.

## Optional call stacks

The flow is sufficient; no new public API is proposed.
