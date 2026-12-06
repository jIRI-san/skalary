---
description: Native review-pr local GitHub preparation, exact committed comparison and honest desktop handoff.
globs:
  - plugins/code-review/skills/review-pr/**
  - scripts/skalary/{Prepare-ReviewPr.ps1,ReviewPr.psm1}
  - tests/skalary/ReviewPr*.Tests.ps1
---

# Local PR review

## Architecture

`/review-pr` is a human handoff, separate from `/cr` and provider lifecycle operations.
Canonical helpers live in `scripts/skalary`; publisher tooling bundles them under the native
skill's source layout. No consumer copy, shared-profile modification or publisher fallback.

| Boundary | Success | Refusal / limited outcome |
|---|---|---|
| Explicit GitHub URL -> `gh pr view` | Selected PR, target repository/ref/tip and source repository/ref/head | Ambiguous selection, missing source or inconsistent identity |
| Metadata -> local Git | Matching caller origin, exact remote tips before/after object fetch, complete ancestry, unique merge base, fresh detached worktree | Drift, missing refs, collision or linked parent stops before launch |
| Prepared worktree -> `code --new-window` | CLI request accepted with one folder argument | Missing editor, explicit headless mode or nonzero launch retains folder and exact instructions |

## Design decisions

- Compare head to its unique merge base with the verified actual target tip, not `main`, an inferred
  base, target-tip two-dot, or caller dirt. Diverged target-only changes must not enter the PR delta.
- Fetch only objects: no tags, destination refs or `FETCH_HEAD` writes. Keep caller HEAD, branch,
  index and files untouched. Disable hooks, filesystem monitor, recursive submodules and configured
  smudge/process filters per command rather than run checkout code. Filtered files, including LFS
  pointers, stay their committed bytes instead of hydrated content; caller config is unchanged.
- `DEC-2` permits manual focus: Graph **Compare with...** needs a ref at the exact printed merge
  base; **Compare with Merge Base** needs matching inferred endpoints. Otherwise use the printed
  PowerShell-safe Git commands with external diff/textconv disabled. Create no comparison ref.
- `WindowStatus = requested` proves CLI acceptance only. Never claim observed desktop behavior
  from a successful process exit. Failures are visible and preserve the prepared folder; no forced
  cleanup, trust change, extension installation or provider writes.
- Resolve one application in command-discovery order before launch. Windows can expose both
  `code.cmd` and `code`; passing both paths as one executable fails.

## Constraints

Synthetic GitHub metadata, local remotes and mocked editor tests prove local mechanics and native
consumer discovery only. Live provider access, desktop/Graph behavior, extension attachment and
human review submission remain unqualified. Azure Repos/provider-specific review-state handoffs
and security specialist routing are separate plan steps; `/cr` runtime is unchanged.
