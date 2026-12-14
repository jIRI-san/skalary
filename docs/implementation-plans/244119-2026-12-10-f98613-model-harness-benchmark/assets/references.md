# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- Host-App follow-up, 2026-12-12: current operator wording and confirmed DEC-11 disposition are in
  `assets/intent.md` and `assets/logs/capture.md`. Step 4.3 must replace stale containment wording
  in the report notice, guide, fixture README, offline admission example and provisional direct
  workflow contract; no underlying permission or source-check bypass is proposed.
- Corrected helper evidence: child `3d45f4ad-d26a-41c5-8a27-42f44cdaaf1e` reports one successful
  `Get-CiBenchmarkSource` call from the project module at source
  `c0da514a122867880708613c05f997ee2d676aab`, fixture
  `dfc51d76619e886ae13c9e1e1113745889ed838d`, with unchanged HEAD/status/hash. Owner journal
  commit `bfd9687d704877c1695d34a24428f577cb7ab952` records it; not proof of loaded agent origins,
  model routing, enforced containment or authorization for another probe.

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): operator-selected manual comparison loop and child boundaries.
- [Plugin evals](../../../design-notes/architecture/plugin-evals.design.md): structural/Waza owners, isolation and existing qualification limits.
- [Eval separation contract](../../../architecture-notes/arch-eval-gate-separation.md): explicit premium evaluation and non-green missing evidence.
- [CI gates](../../../design-notes/project/ci-gates.design.md): focused deterministic versus explicit broad/premium routes.
- Scoped touchpoints: `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`, native CIP/CI/autopilot/
  CR/DR dispatch guidance and existing run-context helpers, focused `tests/evals/` and ordinary
  model-routing tests. Shared `Invoke-WazaEvals.ps1`, Vally migration and eval pins stay out of scope.
- Optional sibling input: [b9df62 - agent-tool-adequacy](../../244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md); not a prerequisite.
- [Model policy](../../../../tools/model-allowlist.psd1) and
  [App coordinator](../../../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md):
  desired Fusion tiers, retained direct bindings and the fixed local App High request that the
  proposed opt-in benchmark exception must preserve for ordinary runs. Installed
  `Read-SkalaryConfig.ps1 -Action show -Category models-reviews` was read on 2026-12-11;
  it supplies checkout policy, not effective runtime evidence. No configuration was changed.
- [Current CIP example](../../../../plugins/create-implementation-plan/evals/waza/tasks/phased-plan-with-req-risk.yaml):
  response-only planning rubric, not the requested App end-to-end loop.
- [Current CI example](../../../../plugins/continue-implementation/evals/waza/tasks/execute-step-atomically.yaml):
  real fixture step with prescribed sequence, not plan generation plus outcome-quality comparison.
- [Simplicity First](../../../design-notes/project/simplicity-first.design.md) and
  [direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): existing owners,
  actual human authority, bounded review and Git-backed final confirmation.
- Bounded history read on 2026-12-11: installed confined reader accepted f98613 Intent/Decisions and
  244119 EpicIntent, three artifacts total, with no diagnostics. Filtered index for benchmark/eval
  migration reported no errors; bounded coverage does not prove absence of other history.
- Coordination, 2026-12-11: Eval migration plan session reports 5bcf79 ownership of migration/shared
  runner/accounting and 0e0f61 ownership of incomplete-review recovery. Neither plan was treated as
  delivered capability or imported approval. Shared changes require explicit coordination.
- Bounded sibling-state review, 2026-12-12: the 5bcf79 migration plan is archived as abandoned at
  `1ea8194678916bee2b56c3841a72abfa9bc20941`; its archival commit is not an ancestor of this plan's
  source revision and establishes neither delivered capability nor a current shared-runner owner.
  Keep shared runner/accounting work out unless a current owner explicitly agrees.
- Native AI Credits Breakdown capability schema, inspected read-only 2026-12-11: day-range aggregate
  usage only, with session IDs excluded and no cap action. No usage values, private runtime state,
  credentials or paid execution were requested. Per-trial App accounting remains unqualified.
- Scoped correction: exact model/harness/retention selections in `assets/intent.md` and bounded
  follow-up provenance in `assets/logs/capture.md`; no paid or publication authority.
- Targeted epic-coherency context: b9df62 owns general tool adequacy/setup; bda2c6 owns incident-led
  execution control changes and depends on 7f4904. This child adds model selection only, not a
  capability inventory, permission engine, watchdog or priority framework. Both local siblings
  remain preliminary, not delivered interfaces.
- Current private report requires all records to share one root/campaign and count as starts;
  retained-baseline support must explicitly change that boundary without reparenting old records.
  Existing `modelPolicy`/`harness` comparisons support axes, but free-form delegation text does not
  validate whole-workflow role settings. These are current implementation facts, not live proof.
- Current projected-source code: `plugins/continue-implementation/skills/ci/scripts/CiCoordination.psm1`
  validates the pinned projection and exact helper path, while `Test-CiBenchmarkSource` and
  `Get-CiModelRequest` require separate `ObservedOrigin` records for active skill/agent selectors.
  `scripts/skalary/CoordinationJournal.psm1` threads those records through runtime identity,
  journal-open and resume calls; resume reconstructs revision sets and nested journal openings.
  Existing source checks require evidence for each operation-selected resource. The projected
  checker's own path does not prove execution of every other required helper. The proposed canary
  path must remain a distinct call-scoped input; it cannot stand in for host-origin or helper
  execution evidence. These checks are local source evidence, not proof of App-loaded origins or
  effective model handling.
- Current comparison-report inspection, 2026-12-12: `Compare-ModelHarnessBenchmark.ps1` validates
  structured role, grader, load-mode and projection fields, while `setupEvidence` is a citation and
  paired-result classification does not inspect canary coverage. The proposed local fix is a small
  retained coverage summary with confined citations; no shared report/accounting owner or general
  schema is introduced.
- Current local App worker identity implementation: `scripts/skalary/CoordinationJournal.psm1`
  `Get-CiRuntimeIdentity -AppPluginRoot` fingerprints the ordered installed companions and permits
  an empty `NativeRevision` only for in-context App runs. `tests/skalary/CiCoordination.Tests.ps1`
  covers opening/resuming with installed identity and refusal after byte drift. The installed CI
  package inspected on this host predates that App-install parameter set; this mismatch is admitted
  only as local worker runtime identity, not as measured benchmark source evidence.
- Current skill-size check, 2026-12-12: `Test-SkillSize.ps1` enforces a 12,000-byte limit; the
  installed CIP and CI instruction files have only 29 and 10 bytes of headroom respectively.
  Canary wording must reuse/compact existing prose rather than raise the limit or rely on file reads
  during a canary-only turn.
- [Native distribution contract](../../../architecture-notes/arch-install-confinement.md) and
  [publisher packaging](../../../design-notes/architecture/plugin-registry.design.md): no normal
  consumer mirror; use explicit source revision and companion payload identity. The retired
  manager and publisher-mirror removals (`5c2dc07b`, `1a3982aa`) are history, not runtime owners.
- [App skill discovery documentation](https://docs.github.com/en/copilot/how-tos/github-copilot-app/customize-github-copilot-app#adding-agent-skills)
  documents project skill availability, not override precedence. App 1.7.0 disposable fixture
  `c3743c3ab9344b5ed4e690555deecff44cdaa29b` demonstrated one same-name project skill and asset
  selecting locally. Its approvals did not permit helper execution or child creation; no
  assertion about the actual Skalary workflow closure follows.
- Prior routing candidate `3d4312c20c92f0eff9109c217d08effda3295571` is available for source reuse
  only. Historical CI did not accept it. No proof, journal or completed checkbox is carried into a
  new execution admission without current evidence.
