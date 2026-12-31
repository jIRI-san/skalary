# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | The installed App does not surface a queued canvas send in the owning conversation, or a failure leaves its delivery uncertain. | Medium | High | Exercise the live host on synthetic documents for both native packages. Keep an unconfirmed draft, show failure/uncertainty, and do not automatically resend or use another conversation. Escalate unsupported delivery. | 1.1, 1.2, 2.1, 2.2 |
| RISK-2 | Refresh, navigation, or a source switch detaches the quote from its original document, or broadens the context passed to the session. | Medium | High | Capture the selection before focus moves, retain it across same-document refresh, and bind it to the provider's source for dispatch. Reject stale or out-of-scope requests. Show exactly what will be sent; send no whole-file data or links resolved by the provider. | 1.1, 2.1 |
