# Domain Model

## Terms and meanings

- **PR identity:** provider, host, target repository and PR number (plus Azure organization/project), and canonical review URL. A number alone needs unambiguous target context.
- **PR comparison:** verified PR head against its unique merge base with the verified actual target tip. Comparing directly to a diverged target tip is a different diff.
- **Native specialist:** Copilot's `security-review` task where exposed. The user-facing `/security-review` slash command is not its callable contract.

## Actors and boundaries

- The human selects the PR and owns comments, approvals, change requests and votes. GitHub and Azure Repos own review state.
- `/review-pr` owns provider lookup and isolated local preparation. Git and VS Code own checkout and rendering.
- `/cr` owns scope, budget, evidence, findings and verdict. The host owns specialist availability and execution.

## Interfaces and ownership

- Provider lookup: selected PR identity -> verified source repository/ref/head and target repository/ref/tip, plus canonical review link; otherwise a blocker.
- Local checkout/launch: verified endpoints -> fresh worktree, exact comparison and editor handoff, or an actionable limited outcome.
- Proposed specialist demonstration: one separately admitted inert fixture and bounded read-only request -> observed invocation outcome and response, or refusal/failure/incomplete. Requested scope is not proven scope; no routing integration or new evidence store.

## Invariants

- Never fall back to the default branch, arbitrary fork or synthetic merge commit. Do not label an ambiguous or stale snapshot current.
- Preserve original checkout, user trust and remote review state. Local effects are limited to necessary Git fetching/preparation and opening VS Code.
- A report or handoff grants no approval. A selected non-complete task cannot yield `clean`; a persisted Markdown report is not current evidence.
