# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Existing presence-only assertions miss nested duplicates or filter coupling. | Medium | Medium | Assert exactly one independent group for zero/one/multiple runs and error-only input; exercise the existing filters. Stop if preserving the fix requires a new storage or authority boundary. | 1.1 |
