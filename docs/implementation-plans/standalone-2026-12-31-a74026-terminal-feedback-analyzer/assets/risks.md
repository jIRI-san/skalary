# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Static packaging passes but App cannot load or identify the native profile. | Medium | High | Require observed App profile binding on a disposable receiver; stop with live proof incomplete if unavailable. Never substitute self-report or fixture callbacks. | 1.1 |
| RISK-2 | Role extraction widens access, retargets admitted runs, or duplicates delivery. | Low | High | Preserve the admission/read checks, pinned addresses and existing keyed reconciliation. Exclude edit, agent dispatch, and provider write tools where the host supports filtering; retain an existing read helper route if it needs shell. Shell access is not read-only enforcement. | 1.1, 1.2 |
