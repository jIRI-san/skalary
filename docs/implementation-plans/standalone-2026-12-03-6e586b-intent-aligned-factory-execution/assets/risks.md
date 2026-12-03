# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | A reminder, late observation or fail-open hook is mistaken for enforcement. | High | High | Demonstrate that the actual runner withholds a specific next action; if it cannot, label that surface observation-only. Do not kill long commands or claim adversarial containment. | 1.1 |
| RISK-2 | Lost acceptance context causes false pauses; reviews consume the final review budget. | High | High | Re-read accepted source/decisions before asking anyone; preserve the protected terminal call. A full budget, unavailable assessor or inconclusive result cannot silently become approval or a fallback. | 1.2, 2.2 |
| RISK-3 | Incomplete, selectively sampled or instruction-like evidence produces bad advice. | Medium | High | Show coverage, de-duplicate resumes, separate fact from interpretation, reuse confined secret-screened reads. Return insufficient evidence when needed; no authority comes from journal prose. | 2.1 |
| RISK-4 | Two workers make conflicting changes, or extra contexts redo accepted work. | Medium | Medium | Reuse declared write scopes/dependencies, current-head acceptance and serial integration. Stop on unresolved shared interface or overlapping writes. | 2.2 |
| RISK-5 | A mutable ticket, explanation request or unrelated branch is mistaken for execution/publication authority. | Medium | High | Require verified Git baseline, explicit authorized finish and exact returned head. Preserve #40's separate ownership; never widen its pilot or repeat its PR. | 3.1, 3.2 |
| RISK-6 | A stack shows cumulative diffs, duplicates a PR or preserves stale approval/checks after restack. | High | High | Reconcile one owner and expected refs per layer. Stop on concurrent changes, unmanaged/closed layers or unsupported provider capability. Preserve human merge policy and single-PR defaults. | 4.1, 4.2, 5.1, 5.2 |
