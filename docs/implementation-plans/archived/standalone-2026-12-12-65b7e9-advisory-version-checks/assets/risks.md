# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Whole-header comparison still blocks drift, or header replacement breaks reads. | High | High | Separate advisory identity from structural authority; preserve header and append observations. Prove repeated open/read/resume. Stop if journal integrity must be weakened. | 1.1 |
| RISK-2 | Broad recovery hides actual missing tools or invalid resources. | Medium | High | Recover only observation failures, record reasons, retain actual resource/capability checks. Stop on an inseparable non-version boundary. | 1.1 |
| RISK-3 | Awareness repeats or is inferred from silence. | Medium | Medium | Reuse one explicit run acknowledgment; absent awareness leaves only admission pending. Unattended admission owns it, not workers. | 1.2 |
| RISK-4 | Updated plugins fail despite warning-only tracking. | Medium | Medium | Accepted trusted-operator tradeoff: actual dispatch and functional checks still fail explicitly. No predictive compatibility framework. | 1.1, 1.2 |
| RISK-5 | Packaged or less common consumers retain hard identity checks. | Medium | High | Trace current identity consumers, synchronize declared bundles and use focused native parity assertions. Keep package-build checks. | 2.1 |

RISK-5 tracing begins in 1.1, including container admission/recovery/acceptance; 2.1 synchronizes
those consumers. DEC-6 separates original binding from current observations without broad waiver.
