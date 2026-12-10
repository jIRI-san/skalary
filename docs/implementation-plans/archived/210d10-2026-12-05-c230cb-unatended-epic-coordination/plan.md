# c230cb: Unatended plan and epic coordination skill
<!-- plan-id: c230cb -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:32f09430590dd95e305ad32c6a6c2a77d1826868715c7898c4f2fc2d98c6c2ed -->
<!-- epic: 210d10 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

`plan.md` holds markers and steps; assets load on demand.

- Intent - [assets/intent.md](assets/intent.md)
- Domain model - [assets/domain.md](assets/domain.md)
- Confirmed design - [assets/design.md](assets/design.md)
- Requirements - [assets/requirements.md](assets/requirements.md)
- Risks - [assets/risks.md](assets/risks.md)
- Decisions - [assets/decisions.md](assets/decisions.md)
- References - [assets/references.md](assets/references.md)
- App observation handback - [assets/unattended-decissions.md](assets/unattended-decissions.md)
- Runtime reviews - advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger - `assets/ai-credits.json` (created by execution)

## Phase 1: Admit and start a plan or epic through existing owners
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 1.1 Add /unatended target routing and the smallest unattended plan flow (REQ-1, REQ-2, REQ-3, REQ-10, REQ-12, RISK-1, RISK-9) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Given one confirmed plan and a once-per-run agreement, reuse its current suitable coordinator or create the required session, drive ordinary /ci/autopilot unattended, and report actual identities. Answer routine delegated questions and carry out admitted follow-through without returning them to the user. This is the first usable vertical behavior; target discovery also distinguishes epic from plan without creating a synthetic epic.

  **Likely touchpoints:** New `plugins/unatended/plugin.json`, `skills/unatended/SKILL.md` and small on-demand guide assets; existing package/catalog generators; `tests/skalary/Unatended.Tests.ps1`; native consumer fixtures.

  **Constraints:** Preserve the command spelling. Use existing host tools and native planning/CI helpers, not a new launcher, session database or copied scripts. Apply DEC-1 through DEC-3.

  **Verify:** `test:Unatended.Admission`, `test:Unatended.SessionOwnership`, `test:Unatended.Delegation`, `test:Unatended.NativePackage`; cover plan/epic routing, delegated versus human-only questions, refusals and native loading in local fixtures. The separately admitted App demonstration in 4.1 proves real session behavior; fixtures do not qualify it.

  **Stop/escalate when:** Required create/inspect/message/schedule capability is absent, an owner is ambiguous, or selected criteria/source cannot be admitted. Do not substitute a subagent or change runtime/model settings.

  </details>
- [x] 1.2 Coordinate two eligible plans and bounded observation visits (REQ-3, REQ-4, REQ-5, REQ-8, REQ-12, RISK-2, RISK-3, RISK-9) [after: 1.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** For an epic, up to two independently admitted plans progress; blocked plans yield executable slots without losing their owners. For a single plan, continue only that plan with /ci-owned slice concurrency, not a two-plan quota or unrelated replacement plan. Both routes take over reporting, log consequential choices and resume on native notifications/scheduled visits.

  **Likely touchpoints:** Coordination guide, focused scenario fixtures, existing CI app-coordinator cross-reference explaining the new outer owner versus the retained serial epic route.

  **Constraints:** One coordinator per child; /ci owns slice subsessions and journals. One writer per integration branch. No second scheduler, journal schema, review or worker engine. Distinguish all-operator-blocked from unknown-active.

  **Verify:** `test:Unatended.Capacity`, `test:Unatended.Monitoring`, `test:Unatended.Decisions`; cover epic blocked A/running B/independent C/unconfirmed D/dependent E, and a single plan that advances independent admitted slices but never starts an unrelated plan to fill a slot.

  **Stop/escalate when:** Ownership/dispatch cannot be reconciled or a question exceeds delegated choices. Preserve affected work; continue only independently admitted work.

  </details>

## Phase 2: Accept results and synchronize without inventing authority
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 2.1 Bind completion, integration, refresh and successor admission to current evidence (REQ-6, REQ-7, REQ-8, RISK-3, RISK-4, RISK-5) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** Idle or partial completion cannot release a dependent. Verified finished work integrates only under applicable permission; busy/dirty worktrees remain untouched and eligible idle worktrees refresh safely.

  **Likely touchpoints:** Coordination guide, existing CI acceptance/journal references, local real-Git scenario fixtures in `tests/skalary/Unatended.Tests.ps1`.

  **Constraints:** Reuse supported acceptance/integration owners. Separate facts, accepted evidence and user authority. No fabricated refused/integrated event, marker rewrite, forced reset or new recovery subsystem. Do not duplicate the separate journal-lifecycle fix.

  **Verify:** `test:Unatended.Completion`, `test:Unatended.Integration`, `test:Unatended.Reconciliation`; cover moved heads, missing acceptance, changed criteria, busy/dirty refresh refusal, withheld merge permission and stronger human boundaries.

  **Stop/escalate when:** An owner cannot truthfully reconcile history, source/review is stale, criteria identity changes or integration conflicts. Preserve original records and exact work; do not launch the same work again.

  </details>

## Phase 3: Fit the existing factory and package the skill
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 3.1 Add bounded factory handoff, documentation and generated package assets (REQ-9, REQ-10, REQ-11, RISK-6, RISK-7, RISK-8) [after: 1.2, 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Observe or hand back a selected factory chain to its native owner. Missing setup routes to explicit preview/apply, not a session side effect. The package/docs describe actual host support and limits.

  **Likely touchpoints:** Skill guide, factory guide cross-reference if useful, operator guide, short unatended design note/index, relevant direct-workflow contract, manifest/generated marketplace, focused tests.

  **Constraints:** Preserve one active factory chain/project, deterministic finite factory ticks, project-owned providers and human merge/production gates. No provider adapter, live deployment, repair engine or per-plan factory chains.

  **Verify:** `test:Unatended.FactoryBoundary`, `test:Unatended.NativePackage`, focused existing factory/native-package regressions, `review:cr`. Generate locally, not install or publish; record actual elapsed focused checks and remaining qualification gaps.

  **Stop/escalate when:** Handoff needs unsupported provider capability, conflicting chain/ownership or stronger-boundary exception. Report the specific missing support rather than building another delivery path.

  </details>

## Phase 4: Qualify the local App behavior
<!-- worktree: (recorded by /ci when worktree is created) -->

- [x] 4.1 Admit and observe a disposable local App demonstration (REQ-11, REQ-12, RISK-1, RISK-7, RISK-9) [after: 3.1] @human `M`
  <details><summary>Details</summary>

  **Steps:**
  1. Select a disposable local repository and separately admit two bounded demonstrations: one confirmed plan, then an epic with two independent tiny plans, a blocked child and a dependent. Bind each run's local-work finish, runtime, cadence/end condition and local integration permission. Withhold push/provider merge/publication/deploy/issue-close permission.
  2. Load the native package through the supported client mechanism only with separate operator authorization. Invoke /unatended with each target; inspect coordinator reuse, required plan sessions and CI-owned slice subsessions. The plan route creates no synthetic epic or unrelated second plan.
  3. Observe a routine delegated question handled without a user roundtrip and a genuine human gate left pending. Observe scheduled revisit and pause/resume, no false idle completion/duplicate dispatch, epic blocked-slot replacement, actual dependency integration, safe idle refresh and busy-worktree refusal.
  4. Inspect consequential decisions and terminal blocker/finish report. Stop the owned schedule and sessions; retain exact local evidence.

  **Verify:** `review:cr` over exact demonstration observations (session IDs, sources, current evidence and allowed effects) linked from the implementation handback. If native behavior cannot be observed, leave this step open and label the package unqualified; structural tests or simulated factory behavior cannot satisfy it.

  **Rollback:** Disable only the demonstration-owned automation and stop known demonstration sessions; preserve unfinished work/evidence. Remove temporary registration/package only with operator approval. No provider writes are part of this demonstration.

  </details>
