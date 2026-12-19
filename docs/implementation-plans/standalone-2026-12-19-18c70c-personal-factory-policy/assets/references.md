# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [ARCH-Factory-Loop](../../../architecture-notes/arch-factory-loop.md), [Factory Loop design](../../../design-notes/architecture/factory-loop.design.md), [PR Comments design](../../../design-notes/architecture/process-pr-comments.design.md), and [Simplicity First](../../../design-notes/project/simplicity-first.design.md).
- Current source: `FactoryLoop.Runtime.psm1` pre-merge checks and recorded mutation; `FactoryLoop.TestDelivery.ps1` human-merge reader and immutable snapshot binding; ordinary `process-pr-comments` skill and `GitHubPr.psm1` review normalization, publication freshness and reply deduplication.
- `04acc4` DEC-6: retain verified consumer/artifact identities, durable operation reconciliation and uncertain-effect stop; do not copy its runtime implementation.
- `0ffdf9` Decisions: preserve existing live pre-merge handoff and waiting pilot. Its historical one-run credential grant does not apply to this new policy route.
- `6ec4ef` Desired outcome: preserve the explicitly pinned Git-relative build context and exact verified merge snapshot; no fallback or migration.
- Qz companion plan `4ebe71`: the first consumer mapping and any separately authorized effects; this plan needs no Qz runtime to prove its generic behavior.
