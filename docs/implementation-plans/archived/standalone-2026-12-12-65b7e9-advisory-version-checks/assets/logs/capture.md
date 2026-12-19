# Planning follow-ups

## Installed companion drift refusal - 2026-12-12

**Source:** operator supplied an example from another session in this plan's owning CIP
conversation. The reported comparison and refusal have not been independently reproduced.

**Request summary:** remove this companion-version mismatch as a reason to block a run; retain it as an advisory warning.

**Reported example:** confirmed branch CI 1.0.222, Autopilot 1.3.80, CIP 1.0.138,
CR/DR 1.0.103 versus installed CI 1.0.213, Autopilot 1.3.77, CIP 1.0.135,
CR/DR 1.0.101. The other session reported different skill/agent instruction bytes and
an unknown exact installed source commit, then refused worker launch because it required
a verifiable matching native revision. No canary had run; the reported plan barred live probes.

**Interpretation:** the requested warning-only behavior includes installed companion
instruction/agent byte differences and unavailable installed source provenance, not only
manifest version strings. After explicit once-per-run awareness, neither observation alone
may refuse worker launch or require updating plugins/proving installed-source equality first.
An actual missing required resource or failed launch remains separate and explicit.

**Disposition:** concrete regression target for existing REQ-1, REQ-2, REQ-3, REQ-4 and DEC-1,
DEC-2, DEC-5; no changed protected promise or new approval is recorded here. Git criteria
baseline verified at fa8292beca33c79124bb91d657ed5fb25bfee07a before capture.
This advisory record does not replace protected criteria, prove a live failure or authorize
implementation/publication.

**Implementation relevance:** step 1.1 must include the instruction-level coordinator refusal
as well as helper enforcement. Step 1.2 retains run awareness rather than a version-equality
gate. Step 2.1 updates affected native guidance so it cannot recreate the refusal.
Use focused existing native/CI fixtures for older installed manifests, different skill/agent
bytes and unknown installed commit. Do not run prohibited live probes or infer a functional
test failure from environment metadata.

**Pending question:** none; unchanged warning-only promise. A proposal that cannot retain
actual resource/source/criteria boundaries returns to the owning CIP gate under the existing
stop conditions, rather than treating this capture as a waiver.
