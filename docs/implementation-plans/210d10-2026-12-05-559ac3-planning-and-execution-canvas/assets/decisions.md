# Decisions

- **DEC-1 — Inherited boundary:** Epic `210d10` approves a read-only view of existing
  planning/execution authority, not a second state store, approval path or execution controller.
  This turn is research and draft only. Retain the existing gates and owner paths.
- **DEC-2 — Confirmed owner-source contract:** The operator confirmed child 3
  (`0ebae0 — planning-execution-workflow`) through the parent against baseline
  `8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`.
  This confirms interface prose and source semantics only, not implemented behavior, this plan's
  criteria, or canvas authorization. See the [bounded confirmed contract](references.md#operator-confirmed-child-3-source-contract).
- **DEC-3 — Proposed host route, not decided:** Start qualification with the local Copilot App
  worktree and native plugin distribution. Experimental SDK support and an App-bundled plugin are
  evidence, not proof that Skalary can ship this route. No project/user/session install fallback
  or cross-host guarantee has been selected.
- **DEC-4 — Confirmed return behavior:** Use the original live owner picker when available;
  otherwise route to normal `/cip` with the plan and decision/criterion reference. No return
  deep-link, generic open-point ID, answer/edit transport or approval bypass.
- **DEC-5 — Confirmed state distinctions:** Plan/checklist structure differs from exact-source
  checked integration acceptance. Recorded decisions/history differ from live pending questions
  and matched activity. Keep missing, stale, terminal and inaccessible evidence distinct when its
  source supports that distinction. A plan alone maps to no run/session. The operator selected
  manual read-only refresh and snapshot/unverified labeling for this draft; this does not add
  polling or claim source freshness.
- **DEC-6 — Human-facing plan identity (inherited from `0ebae0 — planning-execution-workflow`):** Every generated human-facing plan reference in
  conversation, handoffs, logs, documentation or UI includes canonical six-character plan ID and
  readable slug, e.g. `0ebae0 — planning-execution-workflow`. It is not a commit or digest.
  Preserve machine identifiers, arguments, dependency marker formats and ID-only `/ci` input.

## Confirmed source boundaries and remaining qualification

| Area | Confirmed source | Boundary that remains |
|---|---|
| Plan | Authorized workspace/root plus canonical plan ID; `Get-PlanState -Json`, confined metadata/assets, and a current `Test-PlanCriteriaBaseline` result. | A printed marker is not a verified baseline. Baseline prose is not proof the consumer path is implemented. |
| Planning view | Confined `intent.md`, `decisions.md`, `design.md`, and any existing owner-captured pending question. | No generic open-point IDs, timestamps or deep link. A recorded decision is not a live question. |
| Run and progress | A known owner's journal/issue handback binds plan, criteria, run, writer, runtime and slices; exact-source checked integrations establish accepted progress. | Plan-only run/session mapping does not exist. Checklist state, a journal claim alone, or `Accepted=false` is not accepted progress. |
| Worker | Matched live App/runtime observation may report activity or pending input. Existing App decision log and issue handback provide recorded history. | Activity/pending input and retained decisions/blockers never imply completion or live status. |
| Podman | `Identity.DockerImageId` identifies an image; owner attempt/recovery observations may report exits/blockers. | No container status from image ID, name or exit. A live run/container/engine match must be separately observed; absent evidence remains unavailable. |
| Return | Original live owner picker when available; otherwise ordinary `/cip` with plan and decision/criterion reference. | No answer/edit transport, automatic confirmation or criterion change. Confirmed-promise changes require scoped reconfirmation. |

The host/distribution path and actual canvas integration remain unqualified. If a required fact is
not owned or observable, represent it as unavailable and stop affected acceptance; do not create a
second producer, telemetry, schema or authority. The installed `/cip` review and final operator
confirmation still gate this plan. Do not advance its stage or write a confirmation digest first.
