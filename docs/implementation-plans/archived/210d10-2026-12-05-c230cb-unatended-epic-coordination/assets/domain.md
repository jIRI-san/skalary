# Domain Model

## Terms and meanings

- **Run agreement:** Existing conversational authorization binding one plan/epic run scope;
  not a new machine schema or blanket grant.
- **Executable slot:** In epic mode, one eligible implementing child plan; blocked identities and
  its slice subsessions are not additional executable plans.
- **Observed state:** Host activity, exact source and owner reports. Idle is activity,
  not accepted completion.
- **Accepted result:** Existing CI-owner proof over exact current source and confirmed
  promises. Historical records alone do not recreate this proof.
- **Authority:** Explicit user delegation plus controlling child/factory gates,
  independent of passing checks.
- **Factory handoff:** Transfer to the existing single chain/project owner, not a
  chain for every session or a new provider adapter.
- **Plan mode:** Run one selected plan unattended with existing /ci/autopilot; no
  synthetic epic, sibling replacement or changed slice-worker quota.
- **Delegated routine decision:** An answer/action already bounded by the confirmed
  agreement; handled by the coordinator without a new operator roundtrip. Not a
  human-only checklist step, material criteria change or host permission exemption.

## Actors and boundaries

- Operator establishes run authority and answers human/material gates.
- The /unatended coordinator sets up/reuses sessions, assigns reporting, selects eligible
  plans, observes progress and coordinates serial authorized integration.
- Plan /ci coordinator owns slice sessions, plan evidence, journals and finalization.
- Existing host automation owns wakeups; the coordinator owns only its schedule.
- Factory owner retains checkpoint/operation identity and provider boundary.

## Interfaces and ownership

- Native app session/status/message/scheduling tools retain their schemas.
- Native CIP/CEP discovery and /ci admission retain plan/criteria authority.
- Existing CI acceptance/integration and factory interfaces retain their data shape.
- Owner decision records and conversation retain choices; no parallel store.

## Invariants

- One active owner per admitted child; one integration writer per branch.
- Epic: at most the admitted number of executing child plans, normally two.
- Plan: only the selected plan, with existing /ci-owned slice concurrency.
- Historical dispatch remains active until truthful supported disposition.
- Missing permission, evidence or source stays missing; no synthetic completion.
- Stronger human gates prevail over the outer run delegation.
