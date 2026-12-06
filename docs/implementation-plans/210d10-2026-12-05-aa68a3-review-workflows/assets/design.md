# Approved Design

## Outcome and proposed behavior

`/review-pr` opens one selected PR for human review. Local committed comparison works without a provider extension. Revised `DEC-1` specifies one separately admitted inert-fixture invocation of the existing specialist; `/cr` routing is unchanged.

## Components and boundaries

- **Provider lookup:** GitHub can use `gh pr view` for target/head OIDs and fork identity. Azure DevOps Services exposes source/target refs and fork metadata; its `lastMerge*` fields describe merge evaluation, not guaranteed live Git tips. Verify Git endpoints against provider identity and the selected snapshot; surface drift. Do not assume a useful synthetic PR ref exists. Use a verified source ref or supported provider head ref, or stop.
- **Local comparison:** Prepare a fresh isolated Git worktree at the verified head. With a unique merge base, `git diff <merge-base> <head>` and `git diff <target-tip>...<head>` show the same committed PR delta. Leave the original files, branch and index untouched. No forced checkout, setup/tasks/hooks from reviewed code, or automatic trust. Fetch may update local Git objects or isolated refs; if safe materialization is unavailable, stop.
- **Editor:** Launch `code --new-window <worktree>`. Source Control Graph's **Compare with...** compares endpoints; use an existing ref at the expected merge base if available (the actual target ref works when its tip is that commit). **Compare with Merge Base** uses the base VS Code infers, not necessarily the PR target; use it only when endpoints match. If neither works, give the exact Git diff. Label a plain target-tip comparison as different. Do not create a ref or guess an undocumented CLI/command ID to force focus. No GitLens dependency.
- **Human review:** GitHub's official extension offers Review Mode, inline comments and submission from the PR description after sign-in. Attachment to this already-created worktree is not established: the human can try the documented path in the review worktree only for the same PR/head, or use GitHub web. Azure Repos uses local Git for diffs and its web UI for inline comments and votes. In-editor Azure review uses optional third-party extensions, not built-in Git support.
- **Host context, not qualification:** Earlier inspection found standalone CLI `1.0.122-1` and a local App read-only specialist role; neither establishes exact-scope integration from `/cr`. The proposed single call uses only the separately admitted current host and records the actual tool outcome. No other host, arbitrary selector, security coverage or model compatibility is inferred. Opt-in secret detection remains out of scope.

## Caller-visible interface changes

- **Reviewer -> `/review-pr` -> provider reader** (`REQ-1`, `REQ-3`): `selected PR -> {provider URL, target repo/ref/tip, source repo/ref/head}` sketches the data, not a new schema. Success: a GitHub fork or Azure same-repo PR resolves its actual target. Failure: ambiguous selection, wrong repository, unreadable ref or stale metadata stops before setup. Check provider fixtures and admitted read-only evidence; the reader hides response mapping and auth.
- **Reviewer -> `/review-pr` -> Git/VS Code** (`REQ-1`, `REQ-2`, `DEC-2`): `verified endpoints -> {review folder, head, target, merge base, compare steps, window outcome}`. Success: separate folder at the selected head with matching comparison steps. Failure: ambiguous merge base or path collision stops setup; missing editor leaves a valid folder and exact Git instructions, not a claimed window. The skill hides verification/preparation, not the human Graph action or trust decision. Check a diverged two-file fixture and desktop UI.
- **Fixture operator -> native specialist -> observed invocation result** (`REQ-4`, `REQ-5`, `DEC-1`): `one inert fixture + bounded read-only request -> live tool outcome + response` is a call sketch, not a new API/schema. Success: observe an actual dispatch and completed response on the selected host. Failure: unavailable/refused invocation, failed, interrupted or incomplete task is recorded as such, leaves 2.1 unchecked and triggers no retry. The host owns specialist internals; the caller records requested scope as requested, not proven coverage. Existing budget/role limits apply. No caller-visible `/cr` runtime boundary change: no specialist route is added.

## Program flow

```mermaid
flowchart TD
    A[Selected PR] --> B[Read metadata and verify exact refs]
    B -->|Verified| C[Prepare worktree and exact Git comparison]
    B -->|Unresolved| D[Stop with blocker]
    C --> E[Open VS Code window and provide Graph steps]
    E --> F[Human uses GitHub Review Mode or web, or Azure Repos web]
    G[Separately admitted inert fixture and current host] --> H[One bounded read-only native task]
    H --> I{Observed completion and response?}
    I -->|Yes| J[Record invocation only, not coverage or exact scope]
    I -->|No| K[Record actual non-success; no retry or completion credit]
    J --> L[Document limits; CR runtime unchanged]
```

## Tradeoffs and open choices

- `DEC-1` reconfirmed: reduce the goal from exact-scope integration qualification to one observable invocation. This is less assurance by design, not a shortcut for enabling routing. Existing role/budget policy still applies; a hidden model is not proof of an alias binding. Missing permission or a usable read-only task is a stop, not a reason to build a bridge or run a matrix. Every attempt counts toward the existing three-call ceiling. Final criteria confirmation does not grant the still-pending live-call admission.
- `DEC-2` selected: opening the worktree and handing off the exact comparison meets the focus goal. Manual Graph steps are acceptable when their endpoints match; otherwise supply the exact Git comparison. Installed VS Code `1.149.0` help lists `--new-window` and file-only `--diff`; automatic diff focus is not required.
- Elapsed budgets include setup, waits and cleanup. Five minutes is the target per focused check; none is planned over ten. If a check would exceed ten minutes, explain the specific live evidence a shorter fixture cannot provide and route approval before proceeding. Time alone neither ends a specialist invocation nor proves completion.

## Optional call stacks

The flow is sufficient; no new public API is proposed.
