# Decisions

- **DEC-1 — Inherited boundary:** Epic `210d10` approves a read-only view of existing
  planning/execution authority, not a second state store, approval path or execution controller.
  This visit is scoped planning refresh only. Retain the existing gates and owner paths.
- **DEC-2 — Confirmed owner-source contract:** The operator confirmed child 3
  (`0ebae0 — planning-execution-workflow`) through the parent against baseline
  `8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`.
  That original confirmation covered source semantics. By December 10 the prerequisite is
  integrated and archived, and the same boundary is implemented/documented in current sources.
  Keep `depends-on: 0ebae0`; archive does not erase the dependency or prove live observations.
  See the [source comparison](references.md#current-source-comparison-2026-12-10).
- **DEC-3 — Local native route selected for the refresh:** Target the local Windows Copilot App
  worktree through one native `planning-execution-canvas` plugin. Use the discovered plugin
  extension layout and existing publisher bundle/catalog machinery. Current SDK declarations and
  an installed marketplace plugin establish a viable packaging direction, not Skalary qualification.
  Prove the installed artifact in the human App step. No project/user/session install fallback,
  consumer mirror, cross-host guarantee or automatic opening is selected.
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
- **DEC-7 — Owner observations remain optional, scoped presentation input:** Ordinary journal
  reads use an existing owner-supplied read-only result/handle; the viewer does not open or resume a
  writer to obtain one. Explicit issue runs may use `Get-CiIssueHandback` with owner root, plan/run
  identity and the exact declared repository roots. A recovered result is historical acceptance,
  never fresh validation or live authority. Native tool results available to an agent are not
  automatically extension APIs. Accept existing owner observations through a narrow read-only
  canvas input/action; retain them only in memory and label their provenance/limits. Manual refresh
  re-reads supported disk sources; observations it cannot re-observe become unverified/stale.
  No `session.send`, question answering, new telemetry producer or broad discovery.
- **DEC-8 — Archived parent and human qualification:** Retain `epic: 210d10` as the original cut
  and resolve the archived epic by ID. Execute this plan individually, not by resuming the archived
  epic. Do not refresh its historical table or infer that unmaterialized siblings completed.
  Human step 3.2 qualifies native installation, App rendering, manual refresh and reconnect.
  Automated fixtures cannot check that step. Missing live Podman/worker sources are an accepted
  unavailable presentation case, not a claim that the positive live path was qualified.

## Confirmed source boundaries and remaining qualification

| Area | Confirmed source | Boundary that remains |
|---|---|
| Plan | Authorized workspace/root plus canonical plan ID; `Get-PlanState -Json`, confined metadata/assets, and a current `Test-PlanCriteriaBaseline` result. | A printed marker is not a verified baseline. Baseline prose is not proof the consumer path is implemented. |
| Planning view | Confined `intent.md`, `decisions.md`, `design.md`, and any existing owner-captured pending question. | No generic open-point IDs, timestamps or deep link. A recorded decision is not a live question. |
| Run and progress | A known owner's journal/issue handback binds plan, criteria, run, writer, runtime and slices; exact-source checked integrations establish accepted progress. | Plan-only run/session mapping does not exist. Checklist state, a journal claim alone, or `Accepted=false` is not accepted progress. Historical acceptance is labeled historical and does not satisfy current proof. |
| Worker | Matched live App/runtime observation may report activity or pending input. Existing App decision log and issue handback provide recorded history. | Activity/pending input and retained decisions/blockers never imply completion or live status. |
| Podman | `Identity.DockerImageId` identifies an image; owner attempt/recovery observations may report exits/blockers. | No container status from image ID, name or exit. A live run/container/engine match must be separately observed; absent evidence remains unavailable. |
| Return | Original live owner picker when available; otherwise ordinary `/cip` with plan and decision/criterion reference. | No answer/edit transport, automatic confirmation or criterion change. Confirmed-promise changes require scoped reconfirmation. |

The host route is selected; its implementation and qualification remain future work. If a required
fact is not owned or observable, represent it as unavailable; if a required behavior cannot be
implemented within these boundaries, stop affected acceptance for scoped reconfirmation.
The operator confirmed the December 10 revisions to DEC-2/3/7/8 and affected criteria through the
normal final planning gate; the script-owned marker and new committed baseline record that confirmation.
No implementation, publication, merge, deployment, installation or human-step authority is granted here.
## Confirmed App Open follow-up

- **DEC-9:** Scope plan discovery to the current App worktree's normal implementation-plan
  inventory. No native file picker, alternate-folder discovery, inferred plan or run, workflow
  writes, or persistence of the in-panel choice across provider reconnect. Keep explicit
  root-and-ID callers and existing owner bindings.
