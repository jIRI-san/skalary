# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | The original Klikety incident source is unavailable. | High | Medium | Keep duration/usage operator-reported and examples synthetic. Do not claim incident reconstruction or demonstrated prevention without the original trace. | 1.1 |
| RISK-2 | A worker fails to yield, or an opaque action runs between observable boundaries. | Medium | High | Describe the route as cooperative. No timed cancellation or universal enforcement claim; inability to demonstrate a required boundary stops that coverage claim rather than inventing it. | 1.1, 1.2 |
| RISK-3 | Technical activity is mistaken for value, or useful investigation is mistaken for churn. | Medium | High | Compare actual evidence with the agreed outcome and next direction (DEC-4); pair the status tangent with a verified blocker-narrowing counterexample before accepting changes. | 2.1 |
| RISK-4 | Lost messages, uncertain activity or moved source release duplicate or stale work. | Medium | High | Use the existing owner record for acknowledgement and continuation intent. Withhold another send when checkpoint/source state or previous delivery is uncertain. | 2.2 |
| RISK-5 | Checkpoint overhead becomes another source of wasted effort. | Medium | Medium | Use agreed proof/blocker boundaries, not per-tool review. Reuse the same session and existing coordinator; do not add a scheduler, classifier or separate state store by inference. | 1.2 |
| RISK-6 | The upstream planning baseline, generic POC, or self-reported local marker is treated as native CI authority. | Medium | High | Require the delivered `7f4904 - planning-agreement` interface on the execution baseline. Treat the approved local-dogfood trial as bounded evidence, not native-plugin loading or host attestation; retain workflow admission and final acceptance. | 1.2, 2.1 |
| RISK-7 | Checkpoint behavior is generalized from in-context App sessions to the distinct whole-container CLI owner. | Medium | High | Assess each selected App mode against its own coordinator, worker, journal and recovery path. Report Container's proven boundary and any weaker coverage explicitly; never claim parity, infer live qualification or use a host/per-phase fallback. | 1.1 |

Numeric usage limits are not selected; unavailable cost telemetry cannot be replaced by guessed
consumption or a progress score.
