# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Keep the prepared worktree and exact comparison. Make documented GitHub Review Mode the primary handoff for a compatible desktop profile. Preserve Azure's local/web route.

## Components and boundaries

- The installed native helper owns URL and endpoint validation, Git isolation, comparison and VS Code launch. The extension owns provider review UI and its checkout behavior; the operator owns judgment and submission.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Human or skill -> preparation helper (REQ-1..3, DEC-1..3):** existing `Prepare-ReviewPr -PullRequest <URL> -RepoRoot <caller> -WorktreePath <fresh>` returns pinned identity, exact comparison, window status, and a provider handoff. Success: an open GitHub PR produces actionable UI steps and the pinned identity. Failure: unverifiable endpoint stops before launch; editor failures retain comparison; Azure remains local/web. Fixture tests cover shaping and isolation without making extension internals part of the caller contract.
- **Human -> official GitHub extension (REQ-1, REQ-2, DEC-2, DEC-3):** establish the version and worktree's expected checkout effects before selecting Checkout, since the extension does not inherit helper protections. If those effects are unknown or exceed DEC-3, keep the fallback without trying Checkout against caller-shared state. Otherwise select the returned repository and PR number in Pull Requests, then Checkout; compare head before using Changed Files and review controls. Success: correct attachment with inline editor and controls visible. Failure: unavailable extension/auth, unrecognized repo, mismatched head or missing controls leaves attachment unqualified and switches the human to the exact fallback. The extension owns how it attaches; no undocumented command bridge or remote status probe is introduced.

## Program flow

```mermaid
flowchart TD
    A[Verify PR and prepare isolated folder] --> B[Request VS Code window]
    B --> C[Human checks Checkout effects, then selects exact GitHub PR and checks head]
    C -->|Exact attachment| D[Review in editor]
    C -->|Unverified or unavailable| E[Exact Git diff and provider web link]
    B -->|Azure or unavailable editor| E
```

## Tradeoffs and open choices

- Retain manual Checkout rather than guess extension internals. The helper cannot infer desktop attachment from launcher exit status.
- Deferred Azure work should compare supported extensions and actual profile/worktree behavior. A Marketplace claim is not a live qualification or permission to install one.

## Planning estimates

**Rough implementation effort:** 3-6 hours, assuming the documented GitHub flow works from a prepared worktree and existing fixtures can be reused. Includes handoff, docs and focused checks; excludes waiting for the human qualification and separate Azure work.

**Complexity:** 6/10. The handoff changes are local; extension behavior across Git worktrees and VS Code profiles is the integration risk.

## Optional call stacks

The flow above is sufficient.
