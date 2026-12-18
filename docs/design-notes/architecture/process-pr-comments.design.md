---
description: PR-review comment processing plugin (`pprc`) — workflow contract, auth model, API split, safety gates, and reply/idempotency rules
globs:
  - plugins/process-pr-comments/**
  - tests/pprc/**
---

# Process PR Comments (`pprc`)

The `pprc` plugin ships a single interactive skill (`process-pr-comments`) and a PowerShell module (`GitHubPr.psm1`) that handles PR detection, review-thread fetch, safe push, and deduplicated reply posting.

## Architecture

| Component | Path | Responsibility |
|---|---|---|
| Plugin manifest | `plugins/process-pr-comments/plugin.json` | Registry metadata and payload file mapping. |
| Skill workflow | `plugins/process-pr-comments/skills/process-pr-comments/SKILL.md` | Review proposal, local preparation, and approved publication. |
| API + git module | `plugins/process-pr-comments/skills/process-pr-comments/scripts/GitHubPr.psm1` | GitHub REST/GraphQL wrappers, branch safety, thread fetch/join, push, reply post/dedup. |

The skill imports `GitHubPr.psm1` from the loaded native skill's `scripts/`; it never falls
back to project-local copies or the authoring-only `plugins/` tree in a consumer repository.

## Key Patterns

| Pattern | Contract |
|---|---|
| Auth | GitHub auth comes only from `gh auth token` (`Get-GitHubToken`). No PAT config in plugin files, no token persistence. |
| API split | REST handles list/post endpoints and inline comment operations, encoding query keys and values separately from the base URI. GraphQL handles unresolved review-thread state and pagination (`reviewThreads` + nested `comments`). |
| Thread unit | Work is keyed by unresolved thread root (absent or null `in_reply_to_id`) plus summary keys (`summary-<reviewId>`). Comment IDs stay 64-bit through fetch and reply. |
| Proposal and release | Fetch proceeds directly to classification and a fix proposal. Approve fixes before editing; approve the staged diff, commit groups and exact reply drafts together before any commit, push or post. Only approved commit placeholders change after approval. `Fixed` replies are posted only after their commits are pushed. |
| Publication freshness | Preview the remote head SHA and retain the original review map. After approval, `Assert-PrPublicationSnapshot` re-reads the PR and checks the union of approved fix and reply keys before the first write, including reply-only runs. Resolved, removed or changed approved items, target or head drift, and failed reads stop publication. |
| Idempotency | Replies include hidden marker `<!-- pprc:thread:<id> -->`; dedup scans only authenticated user comments before posting. |

## Design Decisions

| Decision | Why |
|---|---|
| Interactive-only fix and release gates | The operator can narrow the fixes, revise or omit replies, or keep the prepared changes local. No per-reply approval loop is needed when the operator approves the displayed batch. |
| Host-native equivalent choices | Show the same rendered brief, then use `vscode_askQuestions` in VS Code or `ask_user` in the Copilot App or CLI when available. Use chat responses only when no picker exists; dismissal is not approval. |
| One PR writer | Don't run alongside Agent Merge or native resolve-comments on the same PR. The freshness check is not a lock; it cannot rule out races after it returns. Inline revisions track comment IDs and content without putting reply bodies in the preview map. |
| Strict push target (`HEAD:refs/heads/{headRefName}`) + remote match by normalized repo slug | Avoids accidental pushes to wrong remotes/branches and blocks fork/cross-repo writes. |
| Reviewer text treated as untrusted data at classify/fix/compose | Prevents instruction/prompt injection from review comments. |
| Marker sanitization in quoted reviewer text | Prevents forged-marker suppression of real work items (confused-deputy dedup bypass). |
| REST-only posting + no thread auto-resolve | Keeps behavior explicit and reversible; avoids hidden state transitions on reviewer threads. |

## Constraints

| Constraint | Effect |
|---|---|
| Prerequisite: `gh` CLI installed and authenticated (`gh auth login`) | Skill cannot run without local GitHub CLI auth context. |
| No force push | Non-fast-forward aborts. Refresh the preview and obtain a new approval before retrying. |
| No broad staging | Commits must stage explicit edited paths only; never `git add -A`. |
| Token-safe output | Run summaries/logging must never include auth tokens. |
| Thread state | Plugin posts replies but does not call thread-resolution APIs. |
