# VS Code reconciliation: step 3.1

## Outcome

Existing six skill instructions, configuration guidance, and affected design notes
already agree with the shared policy: low aliases recommend Fusion Standard;
mid/high aliases recommend Fusion High. No source, test, packaging, or agent edit
was needed. Only this evidence and the 3.1 checkbox change.

Manual Copilot UI selection remains a fallback, not a prerequisite. Existing
direct Sol bindings can take precedence. Recommended tiers, CLI launcher requests,
native task/App-created-session direct bindings, and effective routing remain
distinct. Effective tier, delegated inheritance, provider fallback, and effective
per-step effort remain unknown without runtime evidence. No new UI observation
or live routing claim is made.

## Admission and preservation

Worker start: `b08c11290ee61d6fdccc8d6eda256f77d9f5145a`, in the distinct
`jiri-san-animated-adventure` worktree, branch `jiri-san-vscode-policy-reconciliation`.
The renewed `coordination-app-6f204e-20261206-vscode-reconcile.jsonl` admission
owns the allowance and required markers; no journal was edited.

Installed `DirectWorkflow.psm1` returned `ready`, baseline
`fcf5df98a5a4e9473a89c07916101ed60ec19bdb`, marker
`sha256:bd66e61a4a823000e26635a26262e296c6a3cd6d5dc16bc12716b3c2ea5e2dc8`.
Installed `Get-CiRuntimeIdentity` matched the admitted App 1.6.2, CLI 1.0.119-3,
CLI/payload hashes, empty image identity, publisher, native revision
`fbdca837f29d0807e2e7a06a5dd19f416ac50604`, and ordered five companions.
All 155 installed companion files matched the declared read-only snapshot.
This older admitted runtime was not rebound to the checkout's Fusion policy.

Immutable Git objects at original VS Code dispatch
`093bfedfd5c97799874277f4deaf5641b58590d3` and this worker's start contain the
same three agents and identical complete agent frontmatter. Model, effort, and
context fields remain absent. All six skills retain this dispatch's exact
content/frontmatter, including five `context: fork` declarations and autopilot's
absent context. The inherited CI description change from main's deliberate
guidance compaction is preserved, not reverted. All six skills remain below
12,000 bytes. Accepted 1.1/1.2/2.1/2.2 and App-worker gates remain unchanged.

## Current focused evidence

```powershell
.\scripts\skalary\Run-UnitTests.ps1 -TestPath @('tests\skalary\ModelAllowlist.Tests.ps1','tests\skalary\OperatorGuide.Tests.ps1') -TestName @('*test:ModelRouting.VSCodeInstructions *','*test:ModelRouting.FusionTierBindings *','*test:ModelAllowlist.RoleEffort *','*test:ModelAllowlist.GeneratedConsumers *','*test:ModelAllowlist.SameModelUnavailable *','*test:ModelRouting.NativeDispatch *','*host-aware model validation.*','*hidden legacy copies.*','*test:ModelRouting.VSCodeObservation *')
.\scripts\skalary\Sync-ModelBindings.ps1 -Check
.\scripts\skalary\Test-ModelAllowlist.ps1 -RepoRoot .
```

Pester: 14 passed, zero failed/skipped/inconclusive, 24 not selected; reported
duration 11.96 seconds. This includes unknown-model, wrong-host qualified-name,
unmapped-agent, and hidden-copy rejection, plus mapped/absent-model acceptance
and native direct-binding retention. Generated bindings had zero drift; the
direct validator passed for three agents and two Autopilot configurations.
Waza remains direct `gpt-6.1-sol`.

Installed `Invoke-DirectEvidence` accepted all five admission markers from
the current successful supervised test results, supplied in memory without
evidence receipts. Immutable comparisons, baseline, and direct evidence took
4.929 seconds. No aggregate wall duration is inferred from those separate timings.
`git diff --check` passed.

Two over-strict scratch assertions were corrected without rerunning Pester:
an incorrect expected unselected-test count, and comparing all skill descriptions
to the older dispatch instead of preserving this dispatch's admitted compaction.
The native-identity guard passed; its subsequent baseline call needed an explicit
DirectWorkflow import, after which the baseline passed. These were command/check
errors, not source or test failures.

No delegates, broad suite, install, model/paid probe, settings/profile/credential
change, launcher execution, push, publication, integration, or finalization.
