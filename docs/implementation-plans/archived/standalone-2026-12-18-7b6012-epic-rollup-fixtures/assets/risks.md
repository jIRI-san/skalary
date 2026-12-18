# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Corrected setup reveals a separate production failure previously masked by parameter binding. | Medium | Medium | Preserve the original assertions; stop and report the new failure rather than broaden production scope or weaken proof. | 1.1 |
