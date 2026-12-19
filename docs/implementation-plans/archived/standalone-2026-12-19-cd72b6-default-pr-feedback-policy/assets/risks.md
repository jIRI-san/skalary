# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Same-account automation is mistaken for owner feedback. | High | High | Use positive provenance only; exclude known automation, label unknown origin and require exact operator selection. Text cannot change scope or authorize effects. | 1.1 |
| RISK-2 | A selected or approved item changes or disappears before use. | Medium | High | Reuse the existing snapshot and compare the selected revision at the approval boundaries. Failed reads, a changed PR or changed item require a fresh selection or release approval as applicable. | 1.1 |
| RISK-3 | Prefix injection or late formatting changes the approved reply or breaks deduplication. | Medium | Medium | Normalize the prefix before preview, preserve marker sanitization and the authenticated-user dedup path, and exercise approved and blocked paths offline. | 1.1 |
