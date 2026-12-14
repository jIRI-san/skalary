# Decisions

Interview selections below retain their provenance. The operator confirmed the complete criteria
and decisions on 2026-12-11, requiring all eight requirements, then reconfirmed the Podman replacement
described in DEC-3/DEC-4. Earlier Docker choices remain provenance, not current runtime authority.
No selection grants provider effects during planning or bypasses the execution demonstration gate.

- **DEC-1 - Ownership and cut.** Epic 244119's five-child cut was confirmed on 2026-12-10.
  This independent child makes repository-owned deployment, telemetry and acceptance practical
  behind the existing factory command boundary. No plugin per query, new orchestrator, scheduler,
  registry or dependency on a sibling's proposed implementation.
- **DEC-2 - First consumer.** On 2026-12-11 the operator selected QZ as the later pilot:
  "we will start with qz, as i would like to use it for pilot once we are done with changes here".
  Read-only inspection is recorded in references; QZ files and services remain untouched.
- **DEC-3 - Initial runtime adapters.** The original 2026-12-11 selection was
  "Docker and Kubernetes adapters (Recommended)". Later the same day the operator requested
  "so we want to use podman rather than docker. we need to update the plan if we mentinon docker there"
  and selected "Confirm Podman replacement (Recommended)" in scoped reconfirmation.
  Podman replaces Docker, rather than adding a third adapter. Implement Podman and Kubernetes
  mappings as consumer-owned commands selected through explicit setup, not separate native plugins.
  Use actual Podman commands; no Docker fallback. Initial Kubernetes proof remains offline contract
  testing, not live qualification. Confirmed first workload scope: ordinary Podman application
  containers and Kubernetes Deployments in an existing namespace; infrastructure provisioning,
  StatefulSets, operators, Helm and database upgrades remain outside this first set.
- **DEC-4 - Required demonstration.** The original 2026-12-11 selection was
  "Disposable Docker demo; QZ pilot later (Recommended)". The later scoped Podman confirmation
  in DEC-3 supersedes only the runtime choice. Require actual Podman deployment,
  functional acceptance, bounded observation and a failure result in an isolated disposable
  environment. Git/PR fixture events remain labeled simulated; real container execution does not
  qualify a remote PR provider, QZ, Kubernetes or production. Select the actual Podman host/connection
  or local runtime, machine when applicable, image source,
  temporary root and resource limits at the existing human demonstration step before any effects.
  No implicit machine creation/start, runtime installation or alternate-runtime fallback.
- **DEC-5 - Test-only release scope.** On 2026-12-11 the operator selected
  "Test environments first (Recommended)". The new explicitly opted-in path ends at test-accepted
  or a visible failed/blocked result. It cannot dispatch production, automatic merge, repairs,
  evidence publication or issue closure. Default live pre-merge still ends ready for human merge;
  default loopback remains simulated. Human merge precedes any admitted test deployment, and
  production remains outside this path even if a production approval exists.
- **DEC-6 - Identity and recovery promise.** Reuse the factory checkpoint/lock, durable
  operation IDs and original-request comparisons. Bind the Podman connection/local runtime,
  machine when applicable and rootless/rootful execution identity, or Kubernetes context/namespace,
  plus workload, configuration/command identity, accepted source/merge, immutable application artifact
  and actual container image.
  Image tags and copied labels alone are insufficient identity. An uncertain mutation is reconciled
  by its existing operation identity, not repeated; conflict or uncertain coverage blocks.
- **DEC-7 - Observation and acceptance split.** Repository acceptance checks observable
  behavior against the deployed artifact. Runtime observations provide bounded, instance-correlated
  logs and lifecycle failures; the consumer maps its own application signals to existing event
  status/severity fields. Missing classification, access, retention or instance coverage is
  inconclusive, not success. Preserve current failed/error/critical failure semantics. Raw log
  contents stay local and ephemeral, never in the plan, checkpoint, Git evidence or feedback.
- **DEC-8 - Setup and delivery limits.** Extend the existing digest-bound setup preview/
  apply, creating missing selected files and preserving consumer edits. Unsupported/incomplete
  configuration blocks use rather than silently filling operational defaults. No install hooks,
  credentials, external service installation or auto-start. Ordinary local implementation is the
  finish; no plan PR, implementation PR, unattended agreement or publication is requested.

The scoped reconfirmation preserves all eight requirements, risk mitigations, test-only termination
and human gates. Runtime-specific evidence IDs are now `FactoryIntegration.PodmanContract` and
`FactoryIntegration.RealPodmanDemo`. Historical Docker quotations, QZ file paths and execution
journals are unchanged. The earlier uncommitted Docker work remains preserved but unaccepted;
this amendment authorizes plan changes only, not implementation resume or runtime effects.

## Scoped timing amendment - confirmed 2026-12-11

- **DEC-9 - Explicit live-demo timeout allowance.** On 2026-12-11, after a real demo reached
  functional acceptance before the 60-second supervisor terminated it, the operator accepted the
  proposal for 120 seconds per live Podman scenario, then selected
  "Confirm 120 seconds and one attempt (Recommended)" in scoped final reconfirmation.
  Supersede only the focused-validation rule
  prohibiting any supervisor extension: retain the existing supervisor, 60-second ordinary
  default/ceiling, explicit selected demo scope, process-tree termination and failure evidence.
  The exception applies only to `tests/factory-loop/RealPodmanDemo.Tests.ps1`, not general factory
  tests or arbitrary integrations. Keep all three required scenarios, assertions, source/image/
  window identity and external cleanup. Target five minutes setup-through-cleanup; stop/report
  before ten. The host may need more than 60 seconds for the complete lifecycle; do not claim
  that hypothesis is established or that more time guarantees success.
- **Scope and authorization:** add the smallest explicit exception to the existing test-runner
  interface and directly related contract tests/docs. No global limit increase, separate runner,
  broad-route bypass, ambient override, reduced coverage or repeated live retries. After scoped
  final reconfirmation and a committed baseline, admit one new three-scenario attempt against
  the previously selected target/resources. Preserve both failed worker drafts and historical
  journals. Another failure leaves 1.3/REQ-7 and dependent 2.3 incomplete and returns to the operator.
  This reconfirmation authorizes the scoped runner change and one newly admitted attempt, not
  checklist completion, publication, production or any wider runtime effects.
