# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Prepared: verified local snapshot exists. Requested: VS Code CLI accepted the launch. Attached: the human observes the correct PR and verified head in the extension's review experience.

## Actors and boundaries

- `/review-pr` prepares, VS Code and its provider extension host the review UI, and the operator controls editor setup and review actions.

## Interfaces and ownership

- Caller requests an explicit PR URL; helper resolves and pins provider identity and exposes exact Git and provider-specific handoffs.

## Invariants

- Local comparison and in-editor attachment are independent. Shared Git refs/config can affect other worktrees; a separate window alone does not isolate those.
