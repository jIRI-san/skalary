# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | A partial view looks exhaustive or silently hides a selected invalid record. | Medium | High | Display accurate omissions and local access, state that omitted contents are unexamined, and retain explicit selected-record errors. Stop if the budget or a read guard must change. | 1.1 |
| RISK-2 | Shared renderer/tests or generated native copies drift across the two canvas corrections. | Medium | Medium | Coordinate shared writers with plan 3c134f; edit canonical shared scripts and use the existing generator/registry ownership. Stop on conflicting confirmed behavior rather than overwrite it. | 1.1 |
