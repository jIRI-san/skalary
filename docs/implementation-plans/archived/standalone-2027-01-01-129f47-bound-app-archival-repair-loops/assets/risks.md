# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Fresh coordinator mistakes a new run for a fresh budget or duplicates an active attempt. | High | High | Reconcile observed starts before dispatch; no new review on ambiguous active or consumed state. Preserve exact source proof and state what remains unknown. | 1.1 |
| RISK-2 | Fewer prompts silently broadens permission, or repeated prompts return under another name. | Medium | High | Scope the grant to existing purposes and warnings. Prompt at exhaustion only for a real choice or earlier for a material boundary, missing permission or unknown effect. | 1.1, 1.2 |
| RISK-3 | Vague failure reports drive more retries or turn historical advice into policy. | Medium | Medium | Attach the exact failure boundary, evidence and changed hypothesis. Use read-only planning comparison, mark unknown coverage, and require ordinary criteria reconfirmation for changes. | 1.2, 2.2 |
| RISK-4 | Implementor checks become a costly gate or miss adjacent readers and branches. | Medium | High | Select by changed guarantee, trace in-scope callers, exercise a focused counterexample, and reuse existing receipts. Explicitly surface an uncovered material path. | 2.1 |
