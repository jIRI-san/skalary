# Requirements

<!-- Every discovered edge case belongs in this table, assets/risks.md, or an explicit non-goal in assets/intent.md. -->

Operator selected Must for REQ-1 through REQ-4 on 2026-12-11. Final confirmation remains pending. Named new tests below are planned
selectors, not existing or passing evidence.

| ID | Requirement | Acceptance criteria | Planned step | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Establish what current safeguards actually cover before changing them. | A route-by-route account names owners, entrypoints, observed boundaries and gaps; distinguishes source/fixture evidence, the synthetic App POC and the unavailable Klikety trace. Container retains its actual boundary if intermediate yields are not demonstrated; no fallback or live qualification. Verify source and claims with `review:dr`; use `test:CiContainer.SingleRunReview` only for local result handling. | 1.1 | Must |
| REQ-2 | Yield at an agreed proof or relevant blocker before another batch. | The existing In-context owner names a small proof, verifies idle and exact-source evidence before authorizing a next action in the same worker session, and never treats the handback as final acceptance. Verify absent/stale evidence with `test:AppCi.ProofCheckpoint`; verify the positive handoff using the bounded local-dogfood App trial in DEC-8. | 1.2 | Must |
| REQ-3 | Judge value against agreed outcomes and bound correction. | Demonstrated outcome improvement or a verified narrowing of a relevant blocker counts; work on an invented stricter outcome does not. After one unsuccessful correction, preserve the affected work and pause that slice without blocking independent admitted work. Consume the existing agreement/disposition: authorized omissions are neither failed progress nor delivered proof; missing proof is not an omission. Verify `test:AppCi.CheckpointIntervention` with those cases and a legacy plan without inferred priority. | 2.1 | Must |
| REQ-4 | Resume only from reconciled checkpoint state. | Compare owner/worker, assignment, criteria, source, acknowledged evidence and correction state before continuation. Missing or changed bindings preserve work and pause without replay or resetting a used correction. Verify `test:AppCi.CheckpointRecovery` with a reconciled case and mismatched/uncertain cases. | 2.2 | Must |

Use focused selectors in existing App CI and Container test files, with the existing validation
budget. Record DEC-8 observations separately from local checks; keep proof open if the approved
dogfood trial or required observation cannot be established. No broad replay, live Container, new package or monitoring service.

- REQ-2: Bind the DEC-8 dogfood trial to the candidate protocol revision and matching temporary
  local copies. Neither the generic POC nor the earlier manually directed handoff substitutes for it.
- REQ-3: The local comparison records immutable baseline/candidate protocol revisions with identical
  assigned source, route, scenario and outcome/tolerance, covering both the tangent and useful
  blocker narrowing. No extra live baseline run.
- REQ-4: Reconstruct actual owner records in the focused check. Distinguish an acknowledged
  checkpoint awaiting its first continuation from an attempted continuation with unknown effect.
  Record intent before sending; uncertainty never authorizes another send.
