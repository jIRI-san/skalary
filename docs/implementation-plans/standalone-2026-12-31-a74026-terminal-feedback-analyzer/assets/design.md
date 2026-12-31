# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- New opt-ins can nominate an existing Copilot App session already running the installed terminal-feedback analyzer profile. The profile binds the existing advisory contract; messages and artifacts do not grant authority.

## Components and boundaries

- The CI plugin ships one thin profile that references its installed analyzer contract. Avoid a second copy of the assessment rubric.
- The terminal owner still admits and dispatches exact committed refs to `Destination`; `Read-CiFeedbackArtifact` and `Assert-CiFeedbackAssessment` retain responsibility for evidence reads and assessment checks. The profile does not own delivery or follow-up.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- Operator to App: start/select a Skalary session with the installed profile, then authorize that existing session and its exact read scope through ordinary feedback admission (REQ-1, DEC-1). Existing destinations remain valid as originally admitted (REQ-2).
- Terminal owner to receiver: existing `Request` with `Key`, exact `Artifacts` and admitted mapping. Successful receipt is distinct from a matching validated `Assessment`. Missing access or uncertain delivery retains existing pending/reconciliation semantics (REQ-2, DEC-2). No request/result shape, API, or status change.

## Program flow

```mermaid
flowchart TD
    A[Terminal owner with existing opt-in] -->|Existing keyed request and exact refs| B[Authorized App session with analyzer profile]
    B -->|Matching advisory assessment| C[Existing validator and owner observation]
```

## Tradeoffs and open choices

- Selected: prove one real App handoff with disposable evidence. Offline-only packaging and fixtures are cheaper but cannot prove that the App loads the profile. A new delegated worker would add another model call and alter the approved route, so it is out of scope.
- **Estimated AI usage:** unknown. No reliable comparable token or credit data; implementation should use the existing configured model mix, with usage driven by App setup, focused regression checks, and any live troubleshooting. Excludes planning already spent.
- **Complexity:** 5/10. The profile is small; confirming the real App load and receiver observation is the integration risk.

## Optional call stacks

The flow above is sufficient; no new call stack.
