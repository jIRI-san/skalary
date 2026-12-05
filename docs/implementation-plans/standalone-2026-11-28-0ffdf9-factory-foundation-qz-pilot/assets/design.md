# Approved Design

## Outcome and proposed behavior
Copilot supplies the plugin and worker runtime. Skalary keeps criteria, acceptance and recovery independent of where the work ran. Stop the first live slice at a green, unmerged QZ PR and one advisory assessment. [Binding decisions](decisions.md) are the approval surface; names below illustrate it rather than prescribing classes.

## Components and boundaries

At retirement, the native marketplace resolves retained packages from `plugins/`; a clean
consumer need not run a bootstrap, copy a registry or install the old manager. Missing native
resources stop admission. The Podman terminal owner archives the reviewed source and emits its
existing opted-in journal feedback; no manual offer or learning file is created. A request to
check recent runs still uses the CI companion's read-only helper. REQ-1/2/10 govern these
boundaries; desktop automatic startup is an unqualified follow-up, not a fallback.

| Caller → owner | Rough interface | What complexity the owner hides |
|---|---|---|
| Coordinator → native launcher | `Launch(consumerRoot, ..., pluginSource: {publisher, revision, companions})` | Carry binding to the required native plugin roots across the Podman boundary, independently of target checkout and mount paths. On missing companion or mismatched source, stop rather than discovering a consumer or cached substitute. `companions` means the declared native set, not a dependency resolver. |
| Operator → planner | `Confirm(outcome, boundaries, nonGoals, checks, discretion)` | Show producers, consumers, data, failure and ownership. If nothing observable changes, say so. `"May change internal helper names"` is discretion; changing the head a review covers is not. |
| Parent → execution owner | `Run(planRef, mode, startRevisions, allowedScope) → Complete / NeedsDecision / Failed` | Same contract for current app session and in-container CLI parent. A pause carries accepted progress and the precise missing decision. No phase/whole-plan mode menu. |
| Host operator → Podman launcher (REQ-13) | `Admit(declaration, credential, observedCapabilities, optionalPilotGrant) → start / verified resume / refuse (42)` | Match the host's pilot grant to QZ issue 3, the confirmed short plan, snapshot S, run ID, runtime and credential. The cleanup-only Q1 is the product-diff reference, not a substitute for S. A mismatch refuses before start. No consumer file can opt itself in. |
| Coordinator → worker | `Assign(slice, repo, base, dependencies, checks) → resultCommit + evidence / blocker` | Native app worktrees, or isolated workers inside the same container. Workers never integrate a sibling or publish a PR. The coordinator serializes writes to a given integration ref. |
| Execution owner → host | `Accept(run, reviewedRevisions, requestedScope, checks, finalVerdict)` | In Podman the sole `/cr` runs inside the active container. Bind acceptance to the current run and live verdict before teardown; the host matches the returned exact commits, scope and outcome. Missing or lost live authority is incomplete, not reconstructible from journal text. Host need not execute untrusted payloads. |
| Coordinator → consumer adapter | `EnsureOpen(item, branch, expectedHead, operationId) → samePR / conflict / unknown`; `ReadChecks(pr, head) → pending / passed / failed / unknown` | Persist operation identity before a write; reconcile against remote state. Same-key start must match the original repo/provider, branch, original head and criteria baseline/marker, not a later progress head. Adopt matching PR or stop; changed head invalidates checks. |
| Coordinator → journal → analyzer | `Record(event, run, slice?, repo?, references)`; `Analyze(run, terminalRevisionSet, journalRef, planRef) → proposals / noChange / unavailable` | Metadata and references, never authority or a copy of the plan. One terminal owner per run: ordinary plan coordinator, or the pre-merge lifecycle for QZ (including terminal failure). No earlier duplicate from implementation. Retry reconciles the same analysis. |

## Program flow

```mermaid
flowchart TD
    P[Human-approved plan and interfaces] --> C[One coordinator: app or in-container CLI]
    C --> A[Independent slice A]
    C --> B[Independent slice B]
    A --> I[Check combined revisions and acceptance]
    B --> I
    I --> R[One final CR in the execution environment]
    R -->|accepted| H[Host checks result identity]
    H --> Q[Consumer ensures one PR and checks its head]
    Q --> M[Stop before human merge]
    C --> J[Coordination journal]
    Q --> J
    M --> T[QZ terminal handoff to analyzer]
    Q -->|terminal failure| T
    J -. evidence references .-> T
    T --> F[Evidence-backed proposal or no change]
```

## Tradeoffs and open choices

- First demonstration: launch at the pinned prepared QZ source and drive actual producer JSON through the reporter with stubbed transports. Require one exact-head stub status for valid evidence and zero for invalid evidence. For an access defect, exercise the native reviewer on a small known diff; its result is not the final product review. No fresh contracts/lifecycle/parallel implementation for either diagnostic.
- The final hosted parent runs affected checks on clean I, dispatches one native reviewer on **Q1..I, not S..I**, and returns the source-bound result and archive through the existing launcher. Supply the actual full Q1 hash in the ordered review scope and to the reviewer; verify the reviewed path set includes inherited product changes. Preserve one-container ownership, refusal and recovery. No new scheduler or host review. App kickoff and cross-provider qualification remain separate.
- Use new plan behavior on this plan only after its bootstrap route is safe. Run each transition from a known-good executor external to the checkout being changed; verify the new native payload in a clean consumer before cutting the previous path. Do not depend on engine capabilities that a later phase will build.
- Prefer project-owned provider commands and an existing authorized session handoff. No new daemon or central data store. Keep integration ref updates, remote publication and optional analysis as separate effects. See [risks](risks.md) for refusal and recovery cases.
- In the new coordinator only declared dependencies, human gates, conflicts and current evidence block readiness. During bootstrap, the old executor still follows phase order; the earlier independent Waza change is complete. Coordinator development can use the completed native payload work while the old manager remains. Final retirement, not implementation, needs the live native proof.
- Trust the siblings, not the checkout as a security boundary. Record capability evidence without secrets. For QZ only, workers/tests have the token's actual write reach while the host remains the only authorized publisher/reporter. A local refusal demonstrates the launcher or human gate, not a GitHub access denial. All other runs keep Copilot-only admission. Document the exception in the runtime contract and operator guidance when implementing 7.2.
