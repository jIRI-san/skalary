# Design

## Outcome and proposed behavior

- Extend the existing local factory owner with a bounded policy seam. The first offline consumer can admit an owner issue, then the complete fixture walks one PR to human-merge readiness and a separate test verdict. No provider client or live mutation is introduced.

## Components and boundaries

- Reuse the plugin's consumer root, immutable request/criteria binding, lock, checkpoint and operation reconciliation. The personal route is explicit and leaves default live pre-merge, existing test delivery, review layers and loopback unchanged.
- Qz owns the provider reads/writes, trusted candidate runner and test deploy/observation worker. Preserve the verified Git merge/snapshot anchor: test delivery is driven by the exact merge, not a branch checkout, tag or current `main`.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Caller -> Skalary policy (REQ-1/2/4; DEC-1/2/4).** Supply trusted `{providerId, repositoryId, objectType, objectId, revision, actorId, relationship, publisherProvenance}` with any body separate. Relationships identify the containing issue, PR or thread and exact acknowledged input; provenance comes from provider observations plus Qz's trusted publisher records. Policy reports `allow` (e.g., `admit` or one later eligible operation), `wait` or `block`, a reason and an operation ID when applicable. Unresolved publication or edited/stale relationships cannot become eligible. Persist the intent before an effect; the caller returns matching provider IDs and revisions for read-only reconciliation. Internal matching and state progression are hidden from callers.
- **Qz validation -> Skalary readiness (REQ-3/4; DEC-3/4).** Supply PR identity, `{headSha, baseSha, testedTree}` and trusted check identity/result for the exact selected validation inputs. An exact passing result can report `ready-for-human-merge`; stale, conflicting or unknown data cannot. Re-read evidence/target before any authorized effect. Recheck actual merged refs/tree after the owner's click; external provider status is advisory.
- **Skalary -> separate test worker -> Skalary (REQ-5; DEC-5).** Hand off `{providerId, repositoryId, pullRequestId, mergeCommit, mergeTree, headSha, baseSha, operationId}` only for the verified owner merge. Qz binds the immutable build context/snapshot to the worker's deployed artifact digest, target, observed workload/runtime identity and bounded window. Return `accepted`, `blocked`, or `regression` with matched source/operation, reason/evidence references and, for a confirmed regression, a stable regression ID. Missing coverage or unverifiable identity is `blocked`, never an incident; accepted and regression claims both require actual identity. No assumption of any particular transport or cluster-specific schema.

## Program flow

```mermaid
flowchart TD
    A[Trusted facts and untrusted text] --> B[Skalary policy and existing checkpoint]
    B -->|Operation-bound decision| C[Authorized Qz effect owner]
    C -->|Observed IDs and candidate proof| B
    B --> D[Readiness for owner merge]
    D -->|Verified actual merge only| E[Separate finite test worker]
    E -->|Bound verdict| B
    B -->|Confirmed regression only| F[Deduped issue awaiting owner approval]
```

## Tradeoffs and open choices

- A Qz-only implementation is the smallest single-repo change but repeats the admission/restart rules for every consumer and has no generic proof. A bundled Skalary GitHub adapter would put transport and effect scope in the shared plugin and is outside the selected split. Use a narrow provider-neutral seam with Qz as the first adapter, not a plugin framework.
- Retain one current validation plus one latest requested tuple, not an every-base queue. Avoid reusing proof across different validation inputs. Qz proposes `Resolve and resume <alert-id>` on the same PR when a verified reply relationship is unavailable: normalize the command using the trusted publisher's current alert and head/base record, never a Markdown quote. Skalary receives the normalized alert and authorization bindings, not GitHub command grammar. If the caller cannot establish the binding, leave the manual branch-edit path available.
- This route's owner-origin rule is bounded to configured provider facts and the trusted publisher's durable provenance. It cannot prove the source device or distinguish undisclosed clients reusing the same account credential. Keep the actor/provenance trust limit explicit; do not claim live qualification.

## Planning estimates

**Rough implementation effort:** 3-5 working days, assuming reuse of the factory state and native fixture runner; includes policy, disposable Git proof, and the documented handoff, not Qz integration.

**Complexity:** 7/10. Payloads are small, but stale-read ordering, same-account provenance after a lost response, and exact Git/artifact binding need separate negative fixtures.

## Optional call stacks

The flow above is sufficient; private helper calls are delegated.
