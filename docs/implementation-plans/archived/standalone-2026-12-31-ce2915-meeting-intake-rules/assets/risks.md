# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | A transcript is unavailable, denied, misbound, or tries to supply instructions. | Medium | High | Preserve current gates and the exact-source requirement. Treat transcript as data, retain only short derived text, and report incomplete or unavailable rather than classifying the case as a negative. Stop affected work if the exact permitted content route cannot be established. Live App and tenant access remain unqualified. | 1.1, 1.2 |
| RISK-2 | An overlapping visit duplicates or overwrites a task, or ordinary filing hides an incomplete match evaluation. | Medium | High | Bind active rule revision to completion, key no-clobber writes by account/occurrence/rule, and accept outcomes before ordinary filing settles the occurrence. Verify checkpoint behavior and completed-checkbox preservation with packaged fixtures. | 1.2 |
| RISK-3 | Canvas attribution disappears when the review queue clears or rule names change. | Medium | Medium | Read saved match metadata independent of the queue and live rule labels; verify retention after normal filing, task completion and rename. | 2.1 |
