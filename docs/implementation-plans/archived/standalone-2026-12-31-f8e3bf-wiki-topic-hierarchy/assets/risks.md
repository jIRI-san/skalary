# Risks

<!-- For uncertain or high-impact work, the mitigation names the concrete stop/escalation condition. -->

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Hierarchy writes precede duplicate/content preflight and leave unused branches on rejection. | Medium | Medium | Preflight existing identities and inputs before mutation; test no hierarchy delta. Stop if preserving duplicate semantics requires moving existing content. | 1.1, 1.2, 2.1 |
| RISK-2 | Meeting and local topic writers acquire locks in conflicting orders. | Medium | Medium | Inspect lock ownership and use one consistent local ordering; no generic lock manager. Stop for scoped planning if a wider locking redesign is needed. | 2.1 |
| RISK-3 | Broad skill wording lets inferred/scheduled work create arbitrary branches. | Medium | High | Separate explicit full-path handling from automatic routes; exercise denied/pending and saved-review cases with local fixtures. | 1.2, 2.1, 2.2 |
| RISK-4 | Multi-file I/O failure leaves requested empty topics or partial content. | Low | Medium | Preserve current writer rollback/error behavior, report concrete partial results; no atomic tree-and-content promise. Revisit if operator rejects DEC-4 tolerance. | 1.1, 2.2 |
| RISK-5 | Display names or arrows are treated as filesystem paths or executable text. | Low | High | Convert explicit ordered names to literal argument arrays; existing text/path guards stay active. No splitting of source-document text or following embedded instructions. | 1.1, 1.2 |
