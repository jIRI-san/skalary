# 0ebae0 — planning-execution-workflow
<!-- plan-id: 0ebae0 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:cb5e5a466062e0f7248244946780ef901150284bc11b96bdae445caa629709ef -->
<!-- epic: 210d10 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- Intent - [assets/intent.md](assets/intent.md)
- Domain model - [assets/domain.md](assets/domain.md)
- Draft design and canvas read contract - [assets/design.md](assets/design.md)
- Requirements - [assets/requirements.md](assets/requirements.md)
- Risks - [assets/risks.md](assets/risks.md)
- Decisions and pending choices - [assets/decisions.md](assets/decisions.md)
- References - [assets/references.md](assets/references.md)

## Phase 1: Reviewable planning handoff

- [x] 1.1 Separate the plan publication diff from the implementation diff (REQ-1, RISK-1) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** An operator can inspect two distinct local review patches for the same confirmed plan:
  the planning patch contains only that plan and its planning assets; the later implementation patch
  builds from established plan history and does not reintroduce it.

  **Likely touchpoints:** `/cip` handoff, planning and implementation guides, focused plan handoff tests.

  **Constraints:** Offer the separate route only when plan publication is explicitly requested.
  No provider changes, publication grant, remote-review prerequisite, or new implementation
  review layer. An unrequested or declined plan PR does not block local work.

  **Verify:** In a disposable offline Git repository, inspect both proposed base/head diffs, then
  show the mixed-diff refusal and no unsolicited offer at handoff or when only implementation
  publication was requested. Target 60 seconds, including setup.

  **Stop/escalate when:** The actual base cannot isolate the requested plan or the next implementation
  diff; report the mismatch instead of retargeting, moving commits, or publishing a mixed result.

  </details>
- [x] 1.2 Make material planning follow-ups resumable without rewriting confirmed criteria (REQ-2, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** A fresh `/cip` visit can distinguish the source wording, a pending question and the
  later answer, and find the affected requirement or decision without rereading a transcript.

  **Likely touchpoints:** CIP decision protocol and existing plan assets and capture path.

  **Constraints:** Keep the operator answer and effective protected decision distinct. A request for
  details changes no checklist or criteria.

  **Verify:** Replay an open question, a details-only response and an explicit resolution on a
  disposable plan, then read it in a fresh context. Target 30 seconds.

  **Stop/escalate when:** A material follow-up would rewrite a confirmed promise without scoped
  operator reconfirmation.

  </details>
- [x] 1.3 Add a plan effort and complexity estimate where no plan-level estimate exists (REQ-3) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** An operator sees a rough implementation effort and separate complexity rationale in
  the draft RFC; existing step sizes and decision-option estimates retain their meanings.

  **Likely touchpoints:** CIP design scaffold or instructions, planning guide.

  **Constraints:** Keep estimates as planning prose, not model settings, a runtime budget, or a gate.

  **Verify:** Inspect a representative draft where implementation effort and integration uncertainty
  differ; both estimates have a rationale and are not presented as observed duration. Target 20 seconds.

  </details>

## Phase 2: Observable, scoped execution

- [x] 2.1 Record consequential execution follow-ups and handle infeasible approaches (REQ-4, REQ-5, RISK-2, RISK-3) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** A `/ci` handback shows the failed approach, concrete evidence, affected steps,
  recoverable work, and why an in-bounds alternative proceeds or a material choice waits.

  **Likely touchpoints:** `/ci` skill, App/container/retained owner guidance, existing execution
  decision/log/journal surfaces and their focused fixtures.

  **Constraints:** Keep canonical readiness and exact-source acceptance. Record once in the
  route's existing owner surface; no journal/schema expansion, new exit code, or new resume path.

  **Verify:** On a disposable Git plan, exercise an in-bounds substitute and a changed-promise stop:
  dependent steps stay open, recoverable work stays unaccepted, and an independent step can pass
  current evidence. Target 60 seconds total using separate focused selections if needed.

  **Stop/escalate when:** An alternative changes confirmed outcome, acceptance, interface or
  authorized scope, or alignment cannot be shown. Retain work and return the affected choice to
  `/cip`; resume only on the existing verified Git baseline.

  </details>
- [x] 2.2 Make progress updates reflect observed coordination changes (REQ-6, RISK-4) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The operator can tell what started, what changed and what needs attention without
  mistaking activity for accepted work or reading repeated status messages.

  **Likely touchpoints:** `/cip` and `/ci` observation guidance, native coordinator guides and
  focused skill contract cases.

  **Constraints:** Use existing observations, role/assignment scope, and natural response points.
  No timer, new polling, duplicates, or claim about an opaque call's internals.

  **Verify:** Replay dispatch, unchanged observations, a proof or blocker, and accepted result;
  include an opaque synchronous interval. Compare the handback with actual observable events.
  Target 30 seconds. This is not live native kickoff qualification.

  </details>
- [x] 2.3 Budget focused acceptance proof and report actual elapsed time (REQ-7, RISK-5) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Each criterion has the narrowest available proof selector and the handback reports
  elapsed time including setup and waits; a necessary long proof has a visible rationale.

  **Likely touchpoints:** CIP plan checks, CI evidence instructions and operator validation guide.

  **Constraints:** Preserve command supervision, current typed evidence and required review. Budget is
  authoring/reporting guidance, not an extension of deterministic timeouts or an agent cancel signal.

  **Verify:** Use a short real focused check and a scripted long-proof decision example, without
  making the test wait ten minutes. Target 25 seconds.

  </details>

## Phase 3: State ownership handoff

- [ ] 3.1 Document existing read-only plan/execution sources, limitations, and human-facing plan references (REQ-8, REQ-9, RISK-6, DEC-6) [after: 1.2, 2.1, 2.2] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** A consumer can identify draft intent, accepted progress and an unavailable live
  assignment without creating its own workflow or approval state. Every generated human-facing
  plan reference includes its canonical six-character plan ID and readable slug.

  **Likely touchpoints:** Plan-workflow design note and operator guide; update the architecture
  note only if a confirmed interface boundary changes.

  **Constraints:** Specify existing owners, read paths and failure labels; implement no canvas,
  exporter, persistent projection, broad inventory or approval path in this child. Preserve machine
  IDs, command arguments, dependency markers, and ID-only `/ci` input.

  **Verify:** Read a draft and a fixture with an accepted step and scoped blocker using the
  existing readers; include a missing or mismatched run observation. Check representative generated
  plan refs in conversation/handoff, logs, documentation and UI text; reject ID-only/slug-only
  display and confirm ID-only `/ci` remains valid. Target 30 seconds.

  **Stop/escalate when:** A view cannot be populated or routed with owner-provided state. Document
  what is unavailable; do not invent an identifier or approval source.

  </details>
