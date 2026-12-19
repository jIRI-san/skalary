# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [ARCH-Factory-Loop](../../../architecture-notes/arch-factory-loop.md): owner, human merge,
  verified snapshot and local test-delivery boundary.
- [Factory-loop design](../../../design-notes/architecture/factory-loop.design.md) and
  [repository integrations](../../../factory-loop/repository-integrations.md): configuration and
  command binding, starter guidance and qualification limits.
- [Simplicity First](../../../design-notes/project/simplicity-first.design.md): one owner and
  local change rather than a compatibility layer.
- Publisher `FactoryLoop.Runtime.psm1` at `3aa8ecac842d94ad9c09422bf37591cbecb43e56`
  matches the installed runtime byte-for-byte. `New-FactoryLoopMergedArtifactSnapshot` selects
  `application` from a detached worktree; `FactoryLoop.TestDelivery.ps1` already checks request
  configuration and command digests before build.
- The filtered native plan index identified archived `04acc4`, `0ffdf9`, and `961e7d`; their
  bodies were not selected for loading. Current source and the active contract bound the proposal.
