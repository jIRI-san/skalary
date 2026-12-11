# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation or permission to run paid evaluations.

## Goal

Make model-family and harness changes measurable so Skalary skills can adapt based on observed
improvements and regressions rather than model reputation or accumulated instructions.

## Desired outcome

Provide a manually triggered comparison loop: establish a baseline, run the same benchmark with the
operator-selected candidate model/harness, identify what improves or regresses, adapt selected skills,
and rerun to observe the effect. Account for capabilities now provided by the harness that may make
skill instructions redundant or counterproductive.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Operator wording: "manual trigger from operator when new family of models is introduced."
- Operator wording: "we should have baseline and then for new model run benchmark, which will tell us what works better, what works worse and help us adapt the skills to the new model (and new harness, honestly, because that is eating a lot of things our skills are supposed to do)."
- Operator wording: "we would then adjust the skills and observe if they have better performance."
- Confirmed interpretation: an operator-triggered baseline/candidate/adapt/retest workflow. Compare
  the whole selected model-and-harness setup while distinguishing what changed; retain useful
  instructions and consider removing work the harness already performs. This is not an automatic
  model rollout or unrestricted self-modification loop.
- Scope/exception: run when the operator selects a new family/harness to evaluate, not every provider
  release. Existing deterministic versus premium eval separation remains intact.

## Success signals

- A baseline and candidate report identify exact skill revisions, selected model/harness and observed
  capabilities, cases, outcomes and unavailable evidence.
- The same cases expose both improvement and regression; a failed/empty/unavailable run is not
  presented as a successful comparison.
- A selected skill adaptation is measured again against the retained baseline and unadapted candidate,
  with confounding model/harness/tool differences made visible.

## Non-goals

- Automatic release monitoring, automatic model promotion or unapproved skill edits.
- Paid LLM runs in ordinary deterministic validation.
- A new evaluation platform where the existing Waza/structural owners suffice.
- Universal rankings from one opaque run, invented token/cost data, or cross-host equivalence claims.

### Delegated discretion and deferred choices

- Independent child. Pin compared revisions so other epic work need not wait for the benchmark.
  b9df62's capability findings can improve case design and interpretation but are not a prerequisite
  for capturing a baseline with explicitly observed/unknown capabilities.
- Interface: existing plugin eval cases, `Invoke-WazaEvals.ps1`, deterministic validation and result
  consumers. A host-specific experiment is evidence for that host, not implicit Waza parity.
- Requirement candidates: retained baseline; explicit candidate selection; comparable before/after
  cases; regression/improvement report; targeted adaptation/retest; model/harness/capability identity.
- Risks: stochastic variance; unavailable old model/harness; changed fixtures/tools/skills between
  runs; judge bias; describe-only evals not exercising actual tool behavior; absent usage telemetry;
  harness updates absorbing skill responsibilities; unsafe write-enabled fixtures.
- Deferred choices, owner `/cip`: representative cases and real-work versus describe-only coverage,
  task-success/instruction-following/cost measures, repetitions, comparison thresholds, supported
  harnesses, artifact location and approved paid-run budget. Confirm observable measures before
  treating "better performance" as a binding acceptance criterion.
- Preserve disposable write-enabled testing boundaries and explicit run authority. Missing model or
  telemetry is reported as unavailable; it does not justify a substitute model or estimated usage.

## Definition of done

- Demonstrate a reproducible operator-triggered comparison and selected adaptation/retest using
  confirmed cases/measures, report regressions and limitations, and document the repeat procedure.
  Baseline execution and concrete model selection remain unapproved at this scaffold stage.
