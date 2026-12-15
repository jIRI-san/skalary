# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | A history closeout is mistaken for accepted execution or fresh proof. | Medium | High | Return only history-only status; fix the terminal outcome to refused; expose no resumed writer/revision-set handle. Prove ordinary resume, dependencies and barriers remain blocked. Stop if delivery needs a new accepted-owner pathway or saved review authority. | 1.1, 1.2 |
| RISK-2 | The repair changes original records, wrong-owner history, or source outside the admitted scope. | Low | High | Reuse confined append/identity/criteria checks, preserve exact prior bytes, validate actual commit refs, reject conflicting replay and archived mutation. Original owner alone applies REQ-4 after 1.1; failed checks preserve the usable helper and block 1.2. | 1.1, 1.2 |
| RISK-3 | Text changes or synchronized source are overstated as live worker compliance or installed qualification. | Medium | Medium | Test packaged behavior and kickoff guidance, retain explicit proof limits, and stop incompatible handoffs before dispatch. No automatic plugin refresh or live probe; separately admit future trials. | 1.2 |
