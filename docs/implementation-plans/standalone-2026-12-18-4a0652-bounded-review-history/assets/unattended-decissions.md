# Archive admission

- Run ID: `archive-4a0652-20261218`
- Owner: `b18bc1b0-1038-4598-a852-d711948d266d`
- Plan: `4a0652`
- Operator response: **Acknowledge and proceed (Recommended)**
- Observed environment: Copilot App `1.8.0`, App runtime `1.0.126-4`;
  installed native Skalary resources present and fingerprinted; publisher commit unavailable.
- Meaning: warning-only environment tracking, not compatibility, passing evidence,
  publication or additional effect permission. Current resource, capability, criteria,
  source and evidence checks still apply.
- Source: explicit operator response to the per-plan archive acknowledgment on 2026-12-18.

## Boundary corrections and replacement admission

- Run ID: `archive-4a0652-20261218-v2`
- Owner: `b18bc1b0-1038-4598-a852-d711948d266d`
- Blocked source: `dab2377d51a07c485ea76b1a1836237352e19328`.
  Six focused checks passed, but terminal CR history `46312f688f214181b10ff1fdde195359`
  found CR-4A0652-01 (a fitting empty record hidden at exactly 8 MiB) and CR-4A0652-02
  (an omitted directory counted as a record). No archive or final completion was accepted.
- Operator response: **Acknowledge and proceed (Recommended)**, explicitly authorizing
  the two bounded corrections, regression cases and replacement archive admission.
- Correction: apply the existing fit check at zero remaining bytes and count only file candidates.
  Retain the 8 MiB limit, all stored data, selected unsafe-path errors and unexamined omitted contents.
  Check fit before the per-record size limit so the zero-byte correction does not start refusing
  oversized older files that do not fit and were previously omitted without validation.
- Observed environment: Copilot App `1.8.0`, App runtime `1.0.126-4`;
  installed native Skalary resources present and fingerprinted; publisher commit unavailable.
- Meaning: warning-only environment tracking, not compatibility, passing evidence,
  publication or additional effect permission. Current resource, capability, criteria,
  source and evidence checks still apply.
- Source: explicit operator response to the combined boundary-correction and replacement-environment
  question on 2026-12-18.
- Consequence: preserve prior journal/review history; admit a new clean finalization-only source
  after the corrections, generated consumers and this record are committed.
  REQ-1 remains Must, Delivered only, without an omission or alternative branch.
