# Archive admission

- Run ID: `archive-3c134f-20261218-v2`
- Owner: `b18bc1b0-1038-4598-a852-d711948d266d`
- Plan: `3c134f`
- Operator response: **Acknowledge and proceed (Recommended)**
- Observed environment: Copilot App `1.8.0`, App runtime `1.0.126-4`;
  installed native Skalary resources present and fingerprinted; publisher commit unavailable.
- Meaning: warning-only environment tracking, not compatibility, passing evidence,
  publication or additional effect permission. Current resource, capability, criteria,
  source and evidence checks still apply.
- Source: explicit operator response to the per-plan archive acknowledgment on 2026-12-18.
- Re-admission: the first run paused before focused execution or CR because this acknowledgment
  was missing. Preserve its journal unchanged; admit this clean run after committing this record.

## Focused-timeout repair and replacement admission

- Run ID: `archive-3c134f-20261218-v3`
- Owner: `b18bc1b0-1038-4598-a852-d711948d266d`
- Blocked source: `dca6e035de91290e52623b82d7a925736f428062`; the retention
  case exceeded the unchanged focused 60-second ceiling (exit 13, no XML verdict).
  Saved-report evidence passed, but no terminal CR or archive was attempted.
- Operator choice: **Fix the slow fixture (Recommended)**, explicitly authorizing
  the test-only repair and fresh archive admission without changing assertions or timeout.
- Repair: `c29b0e1f8d63163ab931bccb447eca8869b776f8` separates the independent
  native writer check from the reader/renderer check. Both focused selections passed.
- Operator environment response: **Acknowledge and proceed (Recommended)**.
- Observed environment: Copilot App `1.8.0`, App runtime `1.0.126-4`;
  installed native Skalary resources present and fingerprinted; publisher commit unavailable.
- Meaning: warning-only environment tracking, not compatibility, passing evidence,
  publication or additional effect permission. Current resource, capability, criteria,
  source and evidence checks still apply.
- Source: explicit operator responses to the repair and replacement-run questions on 2026-12-18.
- Consequence: preserve both prior journals and timeout evidence unchanged. Start a clean
  finalization-only run after this record is committed; all Must outcomes remain required.
