# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | UI or CLI availability is mistaken for support in a native task, agent, or worker API. | Medium | High | Verify each exact host contract; preserve the existing binding and stop that path when the setting cannot be expressed. Do not equate App Auto tiers with Fusion tiers. | 1.1, 1.2, 1.3, 2.1, 3.1, 3.2 |
| RISK-2 | Changing shared aliases also changes Waza models before its Vally migration. | High | High | Keep Waza's direct binding explicit in the existing model policy/generator and retain `test:ModelAllowlist.GeneratedConsumers` until epic child 5 owns the migration. | 2.1 |
| RISK-3 | Fusion High may increase latency or AI-credit use compared with direct model selection. | Medium | Medium | Do not claim cost neutrality. Keep paid live invocations out of deterministic validation and require explicit operator approval before a live test. | 2.2, 3.1, 3.2 |
| RISK-4 | Reasoning effort or context is replaced by the Fusion tier or a launch-mode override is lost. | Medium | High | Keep separate policy values and test applicable effort/context behavior for each supported role and execution mode, including the existing whole-container and App overrides. Preserve VS Code agent effort settings, including absent fields, without asserting an unsupported per-step effort. Stop if a host cannot meet its applicable behavior. | 1.1, 1.2, 2.1, 2.2, 3.1, 3.2 |
| RISK-5 | Account or administrator model availability changes after documentation or screenshots. | Medium | Medium | Record evidence provenance and date; show runtime selection failures explicitly and do not silently substitute another model. | 1.1, 1.2, 1.3, 4.1 |
| RISK-6 | The checkout policy differs from the admitted native revision or mode overrides. | Medium | High | Report desired and actual settings separately with source/revision; mark runtime values unknown when admission evidence is unavailable. Test mismatched revisions and missing evidence. | 1.1, 4.1 |
