# Intent

<!-- Captured during the /cip interview. Placeholder — replace before drafting. -->

## Goal

Stop version tracking from preventing otherwise valid Skalary execution.

## Desired outcome

Keep plugin/skill and executing-platform observations visible, but make version
collection failures and identity differences advisory rather than enforced compatibility.

### Selected operator wording and confirmed interpretation

- Source/date: operator, 2026-12-12, this CIP conversation.
- Operator wording: "i want that to be only a warning user confirms that they are aware of, it should not block" and "so ok, track it, but do not enforce it."
- Selected clarification: "Acknowledge once per run (Recommended)".
- Confirmed interpretation: show differences or unavailable version information, record awareness once for the run, then proceed without requiring a version match. Resume does not repeat acknowledgment; unattended runs use awareness recorded at admission.
- Scope/exception: plugin/skill revisions, runtime/CLI/App versions and associated identity fingerprints. Preserve actual required-tool/resource failures, criteria authority, source acceptance, journal integrity and execution-mode boundaries.

## Success signals

- An acknowledged run resumes after a platform or plugin update.
- Unreadable version output produces an explicit unavailable observation, not a compatibility refusal.
- Actual missing tools, changed criteria and failed functional checks remain failures.

## Non-goals

- No product implementation during planning.
- No automatic installation, upgrade, downgrade, retry, compatibility matrix or parallel ledger.
- No weakening plan/product revision acceptance, journal writer ownership, permission gates,
  actual capability checks, or publisher build/package validation.
- No claim that the operator's recollection of three fixes has been independently established.

### Delegated discretion and deferred choices

- Authorized choice and bounds: reuse existing journal events and owner records; choose local
  implementation details without adding machinery or changing these promises.
- Deferred choice: none. Stop implementation for scoped CIP reconfirmation if a proposed fix
  must weaken a non-version boundary or cannot retain explicit unavailable observations.

## Definition of done

- Focused regressions prove advisory collection and resume, once-per-run awareness,
  and preserved non-version refusals; native payloads and directly related docs agree.
