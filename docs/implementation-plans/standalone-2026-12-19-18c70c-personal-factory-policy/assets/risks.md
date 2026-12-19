# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Same-account automation can look like owner activity. | Medium | High | Require stable IDs and trusted publisher provenance in addition to same-account identity. Prefix is display only. Stop affected intake during ambiguous publication; never treat an unclassified matching object as human origin. | 1.1, 1.2, 3.1 |
| RISK-2 | Text crosses the authorization boundary or escapes into a privileged worker. | Medium | High | Parse only dedicated inputs as typed commands; keep body as data and enforce effect/branch/scope checks outside models. No publisher credentials in candidates. Stop unbound or material-scope cases. | 1.2, 2.2 |
| RISK-3 | Stale passing status or an intervening base change is mistaken for current readiness. | High | High | Pin actual head/base/tree and check inputs, prefer latest observed base and verify actual merge before handoff. Never claim the advisory status enforces a provider-side gate. | 2.1 |
| RISK-4 | Lost responses, changed revisions, or copied alerts duplicate a resolution. | Medium | High | Record operation and authorization before dispatch; reconcile exact original identity read-only. Missing, disagreeing or uncertain observations stop the chain. | 2.2 |
| RISK-5 | Missing telemetry or digest drift produces a false pass or duplicate incident. | Medium | High | Require actual matching identity and bounded coverage before accepting either verdict. Incident dedup is keyed to the verified deployment and stable regression identity, not the poll or message text. | 3.1 |
| RISK-6 | First-pilot policy changes the deployed runtime or waiting chain. | Low | High | Keep explicit route selection and existing defaults; no runtime migration, Qz code or live transition. Retain focused legacy pre-merge/merge checks. | 2.1, 3.1 |
