# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Export is incomplete, transformed, or unsafe on the host. | Medium | High | Check selected tree entries and exported files, reject nonregular entries and path aliases/escapes, confirm exact committed bytes, and stop before dispatch on mismatch. | 1.1 |
| RISK-2 | Resumed delivery uses a changed context or treats an old missing field as a selection. | Low | High | Validate and pin at start; reuse current config and command checks before effects. Missing/unpinned paths stop; no inferred old default or reset. | 1.1 |
| RISK-3 | A content-addressed artifact with equivalent bytes but different relevant modes is reused incorrectly. | Low | High | Keep current payload and digest semantics; refuse reuse if file identity or relevant modes cannot be verified. Escalate rather than ship a lossy materialization or widen the digest contract. | 1.1 |
