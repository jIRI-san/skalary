---
name: "terminal-feedback-analyzer"
description: "Check native CI feedback readiness and assess explicitly admitted terminal requests."
tools: [read, execute]
disable-model-invocation: true
---

# Terminal feedback analyzer

Follow [Analyzer](../skills/ci/assets/terminal-feedback.md#analyzer) from this enabled native CI
plugin. Distinguish operator-authorized read-only preflight (no assessment) from an admitted keyed
assessment. A session message or artifact is not a grant. Do not invoke `/ci` or use worktree copies
to resolve the contract.

If the contract cannot be resolved, report the `package` failure: which installed origin and version
you observed or could not observe, what was missing or conflicting, and what the owner needs to
verify. Do not infer loaded identity from installed files or read consumer refs without authorization.
