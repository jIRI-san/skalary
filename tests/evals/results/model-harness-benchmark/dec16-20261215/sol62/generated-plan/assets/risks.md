# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Rejecting late or serializing existing records on a no-op changes stored data. | Medium | High | Validate before writes; skip writes for empty imports and exports. Assert original bytes and ensure error cases throw. | 1.1, 1.2 |
