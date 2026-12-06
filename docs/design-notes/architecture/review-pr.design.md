---
description: Fixture-backed GitHub/Azure Repos resolution, exact committed comparison and honest human handoff.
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
| Explicit Azure Services URL -> `az repos pr show` / fork `az repos show` | Matching repository/project IDs, names and URLs; source/target branches resolved by current Git remotes | Wrong target/fork, missing access, unsupported URL or unavailable source stops before launch |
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
- Azure ignores all `lastMerge*` and fork `objectId` fields: those describe merge evaluation, not
  current branch tips. Resolve full OIDs with exact `ls-remote --refs`, then apply the same
  object-only fetch, before/after tip checks and unique merge-base protections. Recheck both
  endpoints after both fetches to reject target drift during source preparation.
- Azure accepts explicit `dev.azure.com` PR URLs with name segments limited to letters, digits,
  dots, underscores, hyphens and encoded spaces. Canonical/organization-qualified/legacy Services HTTPS and
  `ssh.dev.azure.com` origins normalize to the same identity; other hosts/forms stop. Forks require
  full source repository/project identity and a matching read-only repository lookup, not a guessed
  target-repository PR ref. Disable Azure CLI dynamic extension installation in the command's
  process environment and restore it afterward; no profile or credential setup.
- Return `ProviderHandoff` with the exact selected page. GitHub offers the official extension's
  Review Mode only when already available and identifying this PR/head, otherwise web fallback.
  Azure uses the local comparison and web inline comments/votes, never promised built-in
  in-editor Azure review. The human owns every submission; attachment/authentication are unproven.

## Constraints

Synthetic GitHub/Azure metadata, disposable local remotes and mocked editor tests prove local
mechanics and native consumer discovery only. `ReviewPr.ProviderHandoff` covers distinct handoffs,
non-default targets, stale/missing refs and unreadable/mismatched sources without provider writes.
Live provider qualification in 1.2 remains pending and its checklist stays unchecked; human 1.3
is separate. Desktop/Graph behavior, extension attachment, authentication and human submission
remain unqualified. This local work product changes no coordination journal or `/cr` runtime.
