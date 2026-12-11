# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation. `/cip` owns acceptance, current risk assessment and any control changes.

## Goal

Explain how well current execution controls prevent another long, expensive failed attempt, and
tighten demonstrated gaps without replacing the existing control loop.

## Desired outcome

Review the Klikety taskbar incident against current code and actual harness coverage. Distinguish
enforced controls, instruction-only guidance and unobservable execution. Demonstrate where relevant
failure patterns stop or remain uncontrolled; make targeted changes only where evidence warrants them.
Consume the confirmed priority and structural-constraint agreement from 7f4904.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Operator wording: "agent spending 19hours and 1/3 of my token budget on failed attempt to add task bar control in klikety repo (archived session)."
- Operator wording: "i think we added some prevenance against that, but i would like to review it and understand how well we are now guarded against such behavior, and if needed, tighten the control loop."
- Confirmed interpretation: incident-led review first; no assumption that another limiter is needed
  or that existing tests prove universal coverage. The desired result is an understandable assessment
  plus demonstrated fixes for actual gaps. Must prioritizes solution-seeking, not indefinite churn.
- Scope/exception: the incident duration and usage are operator-reported, not independently measured.
  No transcript was located in the last 30 days of indexed cloud/local session history during CEP.
  Obtain a selected archived session reference or label reconstruction evidence unavailable.

## Success signals

- A coverage assessment names the control, owning runtime, trigger, actual stop/recovery behavior and
  limits; it does not substitute configured policy for live enforcement.
- A reproducible stalled-work case shows the intervention boundary and retained work. A progressing
  case demonstrates that healthy long work is not mistaken for churn.
- Selected fixes are compared with the pre-change behavior on the same scenario and source scope;
  runtime claims are qualified only for the route actually observed.

## Non-goals

- Claiming all App/CLI/VS Code work is guarded because a local runner test passes.
- Arbitrary time/token caps, elapsed-time cancellation, a watchdog service, generic semantic
  classifier, new scheduler, or unlimited Must retries.
- Weakening acceptance to claim progress, discarding recoverable work, or bypassing human gates.
- Editing Klikety or replaying a costly live incident without separately selected scope/authority.

### Delegated discretion and deferred choices

- Dependency: 7f4904 - planning-agreement supplies the agreed priority/constraint interface before
  this child's implementation. Preliminary read-only evidence gathering can inform `/cip` without
  satisfying that dependency or marking implementation complete.
- Interface: existing CI/autopilot owner, `Invoke-CiIntentRunner.ps1`, `CiCoordination.psm1`, current
  evidence and existing recovery records. Assess actual App and container exposure, not only scripts.
- Observed starting point: the opt-in runner checks at start, after an observed commit or ten
  scheduled command completions, and before declared direction changes. Stable unresolved obligations,
  not source churn, measure progress. Two non-progress observations redirect; an unsuccessful bounded
  correction pauses the gate. Ordinary App calls and opaque command internals are observation-only.
  These are source/documentation findings, not new live-host qualification.
- Requirement candidates: coverage report; bounded incident evidence; replay/counterexample;
  demonstrated correction for a selected gap; alignment with priority and change constraints.
- Risks: missing incident source; bypassed opt-in route; opaque synchronous work; unavailable or delayed
  usage data; apparent progress that does not advance the outcome; false stops on healthy work;
  restart/compaction losing intervention state. `/cip` disposes each into acceptance, mitigation or
  an explicit non-goal rather than inventing retrospective evidence.
- Deferred choices, owner `/cip`: selected incident and runtime, recovery/stop thresholds, whether any
  resource ceiling is wanted and observable, and notification/resume behavior when the operator is
  absent. If the desired host cannot enforce a control, state the limitation and confirm the response;
  do not silently substitute advisory prose for enforcement.

## Definition of done

- Deliver the evidence-led coverage explanation, resolve selected gaps with repeatable before/after
  proof, retain uncertainty and recoverable work explicitly, and update the owning runtime notes.
  No numeric limit or control change is approved by this scaffold.
