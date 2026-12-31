# f8e3bf: Explicit wiki topic hierarchies across commands
<!-- plan-id: f8e3bf -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:5b3317ce4c34ae9e695ff342667c0af6d0e96eeaa3422c7706d659523350d4ce -->
<!-- Folder naming: <epic-id|standalone>-<yyyy-mm-dd>-<6hex>-<slug> · plan-id is the canonical handle (date/slug/hash all resolve via Resolve-Plan). New-Plan.ps1 fills these in. -->

<!-- Optional runtime default for /ci: exactly two public choices; phases remain checkpoints. -->
<!-- execution-mode: in-context | container -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- Offline package bundling (autonomous container/sandbox plans): list expected new third-party packages so they can be batched and the offline rebundle round-trip fires at most once. Use `none` when the plan adds no packages. -->
<!-- expected-packages: none -->

## Assets

`plan.md` holds only the markers above, this index, and the phases/steps below. Everything else lives under `assets/` and is loaded on demand — never wholesale.

- Intent — [assets/intent.md](assets/intent.md)
  Summarize the operator's request; do not copy chat or retain sensitive details.
  Preserve the original meaning and intent, including scope, constraints and decisions.
  Capture needed outcomes and acceptable simpler alternatives before stricter design; distinguish
  optional quality improvements and planner-added precision from operator intent.
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
  Begin as an evolving RFC: present feasible approaches and relevant sketches in the conversation
  before detailed criteria/steps; retain tradeoffs, operator feedback and the selected direction here.
  Selection guides drafting; the normal final confirmation remains required.
  Caller scenarios and rough sketches link to binding requirements/decisions for changed boundaries;
  internal-only work states "No caller-visible boundary change". The normal final confirmation approves them.
  Inventory existing plan-level estimates in this RFC. Use estimated AI usage instead of human
  implementation hours/days: a rounded low-high AI-credit range, confidence, assumed model mix,
  pricing source/date, token-scenario or comparable-run basis, scope/exclusions and main range drivers.
  Include remaining implementation, orchestration, verification, reviews and likely fix/retry passes;
  exclude planning already spent. Follow CIP's calculation/calibration guidance; missing usage or an
  unsupported estimate is unknown, not zero. Preserve historical estimates as history without silently
  rewriting confirmed assets. Keep separate complexity (1-10 with integration/uncertainty rationale).
  These are advisory planning prose, not measured spend, spending caps, model settings, runtime budgets
  or admission gates; existing step sizes and decision-option `effort: <1-10>` retain their meanings.
- Requirements — [assets/requirements.md](assets/requirements.md)
  Final review presents every REQ ID, outcome, acceptable alternatives, validation and explicit
  operator-assigned Must/Should/Could priority. Missing/ambiguous priority or details-only answers
  leave confirmation pending; revisions return to the same final confirmation.
  Keep the first four columns and append `Operator priority`. Explicit acceptance branches use
  `Delivered: ...`, `Alternative: ...`, `Omitted: ...`, separated by `<br>`; every functional branch
  needs typed evidence. A priority alone grants no omission branch; unlabelled legacy criteria stay strict.
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md) (extended rationale in `assets/decisions/<topic>.md`)
  Record relevant change impacts, applicable limits with source/owner and selected plan-local bounds.
  Examples are not blanket bans; a plan cannot silently override a separately owned project limit.
- References — [assets/references.md](assets/references.md)
- Saved reviews, when needed — advisory `assets/reviews/phase-<N>.md` and `assets/reviews/final.md`
- AI-credit ledger — `assets/ai-credits.json` (created by autonomous execution)

A subfolder is created only when a concern needs more than one file (`assets/decisions/`, `assets/logs/`); single-file concerns stay flat under `assets/`.

## Phase 1: Explicit local destinations
<!-- worktree: (recorded by /ci when worktree is created) -->
<!-- First slice: its default acceptance boundary is one runnable, usable end-to-end behavior in a
     permitted environment and its observable result. Include only work necessary for that behavior;
     do not put separate speculative prerequisites before it. If no runnable behavior is feasible,
     name the concrete blocker and make the first step the smallest action that removes it. Use a
     distinct requirement and narrow proof where needed so later scope does not gate this slice. -->
<!-- Steps with no [after:] annotation can start immediately, including later phases.
     The coordinator declares disjoint write paths before parallel dispatch; shared/unknown writers wait.
     A human gate blocks its explicit dependents, not unrelated later work. -->
<!-- Roles: @ai-agent (default, not annotated) or @human (explicit). Put any required human action
     in the slice it gates; Test-Plan.ps1 requires Steps, Verify, and Rollback in its details.
     Nontrivial AI steps carry a compact details block with Outcome, Likely touchpoints, Constraints,
     Verify, and—when uncertain or high risk—Stop/escalate when. Omit it for self-explanatory S work. -->
<!-- Sizes: S (< 30 min) · M (30 min – 2 h) · L (2 h+) -->
<!-- Point legend: S=1, M=2, L=3 (phase-budget cap comes from the phase-budget-points marker; default 6) -->

- [ ] 1.1 Save a selected file to a created hierarchy through the shared resolver (REQ-1, REQ-4, REQ-5, RISK-1, RISK-4) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** SaveDocument creates/reuses topicA -> section B -> subsection X and saves
  the selected original and attachment at X, with a working guide link and unchanged bytes.
  An explanation uses the same route. This is the first usable end-to-end slice.

  **Likely touchpoints:** plugins/personal-wiki/scripts/Invoke-PersonalWiki.ps1,
  DocumentCapture.ps1, skills/pw-save/SKILL.md, tests/skalary/PersonalWiki.Tests.ps1,
  docs/design-notes/architecture/personal-wiki.design.md.

  **Constraints:** extend existing topic matching/creation; four logical levels, flat IDs
  and Parent metadata. Explicit path wins over repository routing. Preflight inputs and
  duplicates before creating topics. Preserve original bytes, attachment links, bound vault,
  existing TopicId/Inbox behavior, incomplete errors and duplicate identity. No transaction framework.

  **Verify:** Add native-fixture test:PersonalWiki.ExplicitHierarchySave and save-focused
  cases under test:PersonalWiki.ExplicitHierarchyGuards. Run scripts/skalary/Run-UnitTests.ps1
  -TestPath 'tests\skalary\PersonalWiki.Tests.ps1' -TestName '*test:PersonalWiki.ExplicitHierarchySave *',
  '*test:PersonalWiki.ExplicitHierarchyGuards *'. Planned evidence, not current proof.

  **Stop/escalate when:** storage migration, moving existing bundles, depth expansion or
  a different failure tolerance appears necessary; return to scoped planning.

  </details>
- [ ] 1.2 Reuse explicit hierarchy resolution for capture, Inbox filing and topic creation (REQ-2, REQ-4, REQ-5, RISK-1, RISK-3, RISK-5) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** all three commands create/reuse the requested path and operate at its leaf.

  **Likely touchpoints:** Invoke-PersonalWiki.ps1, pw-capture/pw-file/pw-topic SKILL.md,
  existing native fixture and personal-wiki.design.md.

  **Constraints:** retain Capture ProjectId plus child-name arguments and inferred evidence
  routing; no implicit creation during browsing or repository binding. Validate Inbox identity
  before topic creation and retain move rollback and unchanged note bytes/ID. Use one resolver.

  **Verify:** test:PersonalWiki.ExplicitHierarchyCommands plus relevant guards using
  -TestPath 'tests\skalary\PersonalWiki.Tests.ps1' -TestName
  '*test:PersonalWiki.ExplicitHierarchyCommands *','*test:PersonalWiki.ExplicitHierarchyGuards *'.

  **Stop/escalate when:** compatibility would require reinterpreting a previously valid
  routing selector or weakening Inbox identity checks.

  </details>

## Phase 2: Manual meeting destination and shipped consistency
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 2.1 Apply explicit hierarchy resolution to eligible manual meeting filing (REQ-3, REQ-4, REQ-5, RISK-1, RISK-2, RISK-3) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a synthetic admitted meeting request files its linked notes/tasks/ideas with
  the meeting note in the requested leaf; automatic/scheduled behavior is unchanged.

  **Likely touchpoints:** Invoke-PersonalWiki.ps1, MeetingRecords.ps1, pw-meetings and
  pw-topic instructions, PersonalWiki.Tests.ps1 and personal-wiki.design.md.

  **Constraints:** preserve provider/window approval, eligibility, source/draft checks,
  saved SelectedTopicId and repeat protection before hierarchy effects. Reuse shared topic
  creation with consistent existing lock order; do not change provider integrations.

  **Verify:** test:PersonalWiki.ExplicitHierarchyMeetings and meeting guards using
  -TestPath 'tests\skalary\PersonalWiki.Tests.ps1' -TestName
  '*test:PersonalWiki.ExplicitHierarchyMeetings *','*test:PersonalWiki.ExplicitHierarchyGuards *'.
  All evidence is local/synthetic; no Microsoft account or live meeting reads required.

  **Stop/escalate when:** shared resolution requires a broader meeting locking redesign,
  a changed review-selection promise or relaxed provider admission.

  </details>
- [ ] 2.2 Prove preserved behavior and publish the consistent native payload locally (REQ-4, REQ-5, RISK-4) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** focused native-package regressions prove hierarchy reuse/rejections,
  unchanged content identity and caller behavior; shipped skills, design note, plugin
  version and marketplace agree. This is local publisher generation, not remote publication.

  **Likely touchpoints:** PersonalWiki.Tests.ps1, five writing skill files,
  personal-wiki.design.md, plugins/personal-wiki/plugin.json and .github/plugin/marketplace.json.

  **Constraints:** no plugin installation, UI redesign, new dependencies or broad test
  suite. Failure injection covers an actual I/O interruption with explicit error/partial
  outcome rather than promising atomic rollback of the topic chain.

  **Verify:** add test:PersonalWiki.ExplicitHierarchyContracts in the existing native test
  file. Run one combined focused selection with scripts/skalary/Run-UnitTests.ps1
  -TestPath 'tests\skalary\PersonalWiki.Tests.ps1' -TestName
  '*test:PersonalWiki.ExplicitHierarchy*','*test:PersonalWiki.DocumentCapture *',
  '*test:PersonalWiki.ProjectRouting *','*test:PersonalWiki.InboxMove *',
  '*test:PersonalWiki.MeetingRecords *'. Reuse compatible proof from earlier steps.
  Invoke scripts/skalary/Sync-PluginScripts.ps1 -ChangedPath with the changed skill paths
  once per release edit, then scripts/skalary/Build-Marketplace.ps1; inspect only this
  owner's payload/version/catalog delta. Retain results as current typed test/file evidence.
  Target five minutes total selected verification including setup/waits; report elapsed
  and limits. Before ten minutes, justify a narrower alternative or leave evidence incomplete.

  **Stop/escalate when:** generation changes unrelated owners or validation needs a broader
  execution route; inspect the cause rather than approving unrelated changes.

  </details>
