# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Generic area names cause cross-project placement or unnecessary branches. | Medium | High | Resolve a project first, check aliases within the parent, reuse existing matches, and require two distinct captures for inferred branch creation. Route unresolved project identity to Inbox. | 2.1 |
| RISK-2 | Invalid selectors or concurrent state changes permit writes into the wrong project or produce an inconsistent tree. | Low | High | Resolve parent lineage and recheck bound vault identity, capture identity and depth before writes. Reuse existing write confinement and report partial write failures explicitly; do not add a general transaction system. Stop if a write could proceed with stale vault or out-of-project evidence. | 1.1, 2.1 |
| RISK-3 | The fixture proves admitted effects but not reliable classification of arbitrary prose. | Medium | Medium | Exercise positive and ambiguous examples with controlled inputs, inspect prescribed skill routing, and keep Inbox legible. Do not claim a model accuracy threshold. | 2.1 |
