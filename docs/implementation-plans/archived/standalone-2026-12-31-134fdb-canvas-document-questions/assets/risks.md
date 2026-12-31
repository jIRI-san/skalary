# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | The installed App drops or exposes model-only context in chat instead of showing the compact message, or a failure leaves delivery uncertain. | Medium | High | Exercise display and contextual delivery on synthetic documents for both native packages. Keep an unconfirmed draft, show failure/uncertainty, and do not automatically resend or use another conversation. Escalate unsupported display or delivery rather than dropping the context. | 1.1, 1.1a, 1.2, 2.1, 2.1a, 2.2 |
| RISK-2 | Refresh, navigation, or a source switch detaches the quote from its original document, or broadens the context passed to the session. | Medium | High | Capture the selection before focus moves, retain it across same-document refresh, and bind the excerpt, full reference and filename to the provider's source for dispatch. Reject stale or out-of-scope requests. Keep the exact quote and source in the preview; send no whole-file data or links resolved by the provider. | 1.1, 1.1a, 2.1, 2.1a |
