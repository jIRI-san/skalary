# Approved Design

## Outcome and proposed behavior

Replace enforced environment identity with advisory observations and one run-level awareness
acknowledgment (REQ-1 to REQ-3, DEC-1/DEC-2). Local helper/guidance changes, not a compatibility system.

## Components and boundaries

- CoordinationJournal.psm1 owns observations, journal comparison and persistence.
- NativePluginSource.psm1 owns valid source/resource selection; launcher byte differences warn.
- CI admission owns awareness; autopilot/unattended workers inherit its recorded choice.
- Canonical shared scripts are synchronized into declared native bundles.

## Caller-visible interface changes

**Caller:** CI coordinator or retained launcher. **Owner:** existing identity/journal helper.
**Shape:** current runtime/plugin metadata plus bounded unavailable reasons through existing records.
Current identity is advisory; original header remains journal read authority.

**Container binding (REQ-2/REQ-4, DEC-6):** retain the original journal/container declaration,
run/session, source/criteria, scope and credential/capability authority through admission, recovery
and acceptance. Current host/CLI/plugin/image observations are separate advisory metadata; they do
not replace that declaration or invalidate it by equality comparison alone. Real capability failures
still fail. A changed available/selected image warns while resume restarts the original retained
container/session. This plan does not replace a lost container or execute a new image during resume;
that needs separate existing admission, not version enforcement or automatic recovery.

**Success:** acknowledge at admission, dispatch a usable slice, resume after CLI/plugin update.
Open/read/resume preserves original header, reports differences and returns usable state without
another acknowledgment (REQ-2/REQ-3).

**Observation failure:** CLI output has no unique version. Owner records unavailable plus reason;
after awareness, functional checks determine actual success (REQ-1).

**Actual failure:** executable/companion is missing, criteria changed or journal writer/declaration
changed. Owner fails explicitly as before; awareness cannot override it (REQ-4).
Owner hides parsing/comparison/persistence details, not permission decisions.

Rough call sketch: coordinator -> observe -> report warning/record awareness -> open journal
comparing non-advisory declaration -> append observations -> dispatch -> functional evidence.
Resume reads awareness and repeats observations, not the question.

## Program flow

Observe known/unavailable metadata; reuse or obtain awareness; validate non-version authority;
open original journal; append current observation; dispatch and check actual behavior.

```mermaid
flowchart TD
    A[Observe current environment] --> B[Known values or explicit unavailable reason]
    B --> C[Report advisory and reuse or obtain run awareness]
    C --> D[Validate criteria and original non-version binding]
    D --> E[Open original journal and append observations]
    E --> F[Resume retained session and check actual behavior]
```

## Tradeoffs and open choices

- Newer plugins may fail at execution rather than preemptive rejection: operator-selected
  trusted-local tradeoff. Keep actual capability and functional checks.
- Same-engine image-selection drift is advisory while retaining the original container/session;
  switching engine/mode or replacing the container is not silently admitted.
- New runs obtain their own awareness. Legacy runs obtain missing awareness once at resumed
  admission; never invent previous acknowledgment or rewrite original header.
- All requirements confirmed Must on 2026-12-12. No unresolved choice; escalate if a local fix
  needs a non-version boundary change.

## Current evidence and history

Get-CiRuntimeIdentity throws on unidentifiable version output and checks native identity.
Open-CiCoordinationJournal compares the entire serialized header and refuses environment drift.
Native launcher byte mismatch throws. These are distinct checks, not proof of three historical fixes.

Native filtered index reported no indexing errors. Broad version/compatibility matches span 51
plans; no historical artifact was selected/loaded as authority. Current intent supersedes
environmental enforcement only, not criteria/product-source acceptance.

## Planning estimates

**Rough implementation effort:** 4-8 hours. Assumes existing journal/admission records, focused
fixtures and native synchronization can be reused. Planning estimate, not measured duration.

**Complexity:** 6/10. Local code, but immutable header readers, admission routes and packaged
closures must retain non-version guarantees.
