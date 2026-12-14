# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | The SDK is experimental; an installed marketplace example does not qualify Skalary's package or dependencies. | Medium | High | Test native resource closure without the authoring tree; human step 3.2 qualifies installation, activation, reconnect and absent provider. If unsupported, keep `/cip` and `/ci` unchanged and return to scoped `/cip` here, not the archived parent. | 1.1, 3.1, 3.2 |
| RISK-2 | A mixed revision, stale panel, or unverified source presents the wrong decision or accepted progress. | High | High | Bind to owner identity and source semantics. Label snapshots unverified until refreshed; scheduled and manual reads use the same bounded revalidation and show failures as stale with source errors. Stop mapping if the view cannot identify its source/context. Never claim freshness the owner does not provide. | 1.1, 1.2, 2.1, 3.1 |
| RISK-3 | App status scope, worker-to-step identity or per-session billing is absent; Podman engine availability is mistaken for run activity. | High | High | Require explicit run/session bindings and distinct live/durable semantics. Report unknown or unavailable when status, active time or credits are not directly attributable. Separate worker from parent checklist marks; do not infer completion from phase order, idle status, a task result or elapsed time. | 2.1, 2.2, 3.1 |
| RISK-4 | A stale handoff or renderer action bypasses planning confirmation. | Medium | High | Return to the owner flow without answering or editing; verify stale target handling. Stop if no existing qualified interaction provides correct context and the alternative needs operator consent. | 1.2, 3.1 |
| RISK-5 | A probe or renderer exposes unrelated state, raw Podman metadata or executable content. | Medium | High | Limit reads to the authorized run/engine and selected fields; render artifacts inertly. Stop if observing status requires raw arguments, unrelated inventory, new credentials or wider scope. | 2.2, 3.1 |
| RISK-6 | Recovered journals, archived plans or a successful criteria check are mistaken for live authority or approval of mutable RFC prose. | Medium | High | Separate protected criteria, context, historical acceptance and current observations; reuse existing readers without opening a writer. Preserve archived epic provenance and no-run/no-observation states. | 1.2, 2.1, 3.1 |
| RISK-7 | Fixture setup exceeds the existing focused deadline and leaves required evidence incomplete. | Medium | Medium | The December 10 prerequisite attempt hit 60 seconds. Keep canvas fixtures small; select one behavior per expensive fixture, retain the timeout and stop affected acceptance when required proof is missing. Do not fix unrelated test infrastructure as part of this plan. | 1.1, 2.1, 3.1 |
| RISK-8 | An ordinary App decision-log entry is mistaken for a decision bound to the selected run or for current status. | Medium | High | Read the existing confined log as a distinct historical source. Require an exact identity binding before any run attribution; surface missing/read/parse errors explicitly and never turn them into an empty success or acceptance. | 2.3, 3.2 |
## Confirmed App Open follow-up

- Extend RISK-1: Provider fixture acceptance does not prove that the real App omits input or
  supplies its working directory. Exercise the real Open button in step 3.2.
- Extend RISK-2: Check corpus and candidate confinement before reading metadata; revalidate
  inventory membership and confinement at selection time. Distinguish inaccessible from empty.
  On stale or unsafe selection, show the error and do not render previous execution data.
- Proposed extension to RISK-2/RISK-3, awaiting DEC-10 confirmation: default-on refresh can produce
  repeated source reads and stale child observations. Bound its interval to the explicit 1/2/5/10
  minute choices; pause in hidden pages and while a read is active. Preserve `aiCreditsStatus` and
  render unsupported child/task credit totals as unavailable rather than deriving them.
