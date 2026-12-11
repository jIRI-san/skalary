# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | The GitHub extension does not attach in the isolated worktree or changes the head | Medium | High | Try documented Checkout in the qualified profile, check exact identity, and stop if there is no compatible isolated route. | 1.1, 1.2 |
| RISK-2 | Extension Checkout changes shared state or invokes hooks or filters outside helper protections | Medium | High | Establish effects before trying Checkout. If unknown or outside DEC-3, retain fallback and leave desktop qualification open. | 1.1, 1.2 |
| RISK-3 | Missing auth/extension or launch status is mistaken for measured Review Mode | Medium | High | Distinguish readiness from observation; retain fallback. Keep qualification open when identity or controls are not observable. No submission in the demo. | 1.2 |
