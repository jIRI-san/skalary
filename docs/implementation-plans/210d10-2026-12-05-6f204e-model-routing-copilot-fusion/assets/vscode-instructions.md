# VS Code instructions: step 1.2

## Delivered scope

REQ-1/2/4, DEC-1/2/4, and RISK-1/4 govern this best-effort instruction slice.
The existing CEP/CIP/CI/CR/DR/autopilot skills recommend Fusion Standard for
Routine/low and Fusion High for Standard/mid and Deep/Independent/high.
The operator guide offers manual Copilot UI selection as a fallback, not a
prerequisite. Existing direct Sol alias bindings can take precedence.

No programmatic binding changed. All three agent frontmatter blocks remain
identical to dispatch, with model, reasoning-effort, and context absent.
All six skill frontmatter blocks also remain identical, including the existing
`context: fork` declarations. Role effort remains medium for Routine and high
for Standard/Deep/Independent. CLI/App/Autopilot launch and Waza bindings,
admission, and other-step qualification stops remain unchanged.

Publisher tooling patch-bumped only the five modified payload owners:
autopilot 1.3.72, continue-implementation 1.0.205,
create-implementation-plan 1.0.130, code-review 1.0.96, design-review 1.0.98.
The marketplace was regenerated; bundled scripts and generated models did not change.

## Evidence provenance and accepted unknowns

Reused qualification commit `a5dbf8f3591c9889371abe5bf65ade476257d799`:
VS Code 1.149.0, commit `fd90a6deb021003d28f232fd2199a70348aa3d28`,
Copilot Chat 0.77.0. That prior qualification did not prove that bare
`model: auto` forces Standard. No new binding is inferred from its supported
field syntax or provider-qualified High catalogue entry.

Separately, the coordinator reported a screenshot showing the Copilot harness,
Standard selected, and High available. This is a reported UI observation,
not a newly inspected screenshot or proof of the effective tier.

Effective tier, delegated inheritance, provider fallback, and per-step effort
remain unknown without runtime evidence. Instructions, UI selection, and passing
text tests do not prove automatic routing or host fail-closed enforcement.
The confirmed VS Code exception accepts these risks and possible later fixes;
it does not qualify another host. No UI probe, model call, sign-in, credentials,
installation, settings edit, publication, push, or archival occurred.

## Admission

Clean distinct worker `jiri-san-super-goggles` started at
`093bfedfd5c97799874277f4deaf5641b58590d3`. The coordinator released it after
integration advanced to `e56fb1bc8e91ba0db2dee7e3bd1f7f2bdddbb8f1`;
the start is an ancestor and the intervening diff is one journal event only.
Installed criteria checks repeatedly returned `ready`, baseline
`dbd307bdae3569db844b62101fb187305b236a99`, marker
`sha256:9b699069ad12d350445bfa5aa386d9c6c2a9d0abbdf184f9133e571a26754478`.

Serving App 1.6.2 and installed runtime ancestry identified CLI 1.0.119-3,
composite CLI hash
`bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`,
empty DockerImageId. Native revision
`fbdca837f29d0807e2e7a06a5dd19f416ac50604`, ordered companions
autopilot, continue-implementation, create-implementation-plan, code-review,
design-review; payload SHA-256
`e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`.
All five enabled installed roots matched the complete read-only snapshot:
51/32/33/20/19 files, zero missing/different/extra files.
All 155 snapshot files matched publisher Git objects at the admitted revision.
Execution continued using installed helpers, not the modified publishing source.

## Focused deterministic checks

```powershell
.\scripts\skalary\Run-UnitTests.ps1 -TestPath @('tests\skalary\ModelAllowlist.Tests.ps1','tests\skalary\OperatorGuide.Tests.ps1') -TestName @('*test:ModelRouting.VSCodeInstructions *','*test:ModelAllowlist.RoleEffort *','*test:ModelAllowlist.GeneratedConsumers *','*test:ModelAllowlist.SameModelUnavailable *','*test:ModelRouting.VSCodeObservation *','SimpleWorkflow.OperatorGuide.keeps every local Markdown link resolvable')
```

Six selected tests passed, zero failed/skipped; elapsed 14.452 seconds.
Installed `Invoke-DirectEvidence` passed the four declared markers and
`test:ModelRouting.VSCodeObservation` from those current results.
The instruction check compares primary/replacement alias levels, role tiers,
manual fallback, direct-binding precedence, runtime unknowns, and absent agent
fields. The observation check keeps reported UI evidence separate from routing.
All agent and skill frontmatter was independently compared with dispatch.

`Sync-PluginScripts.ps1 -WhatIf`, `Build-Marketplace.ps1 -WhatIf`,
`Sync-ModelBindings.ps1 -Check`, `Test-ModelAllowlist.ps1 -RepoRoot .`,
and `git diff --check` passed. Every changed skill remained below 12,000 bytes.
Write paths were compared with the committed slice declaration.

The initial broader operator-guide selector exposed two unrelated pre-existing
failures: the guide inventory expects six files but dispatch already has seven;
the required-sections test expects `Mode and runtime selection`, absent at
dispatch. Their inputs were unchanged. They were not repaired or claimed green.
The new instruction assertion initially rejected skill `context: fork`;
it was corrected to preserve that existing field while checking absent agent
fields. The final focused selection above passes.
