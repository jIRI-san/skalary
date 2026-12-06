# Step 4.1: Source-qualified model settings

## Scope and source

App CI slice 4.1 only, implemented directly with zero delegates. Exact clean start:
`1a9de9981657bb21ad09b4c58d2fee5dd89b10f7`. Work branch:
`jiri-san-source-qualified-model-settings`; the distinct worktree remains for coordinator acceptance.

Installed `Test-PlanCriteriaBaseline` returned `ready`, baseline
`fcf5df98a5a4e9473a89c07916101ed60ec19bdb`, marker
`sha256:bd66e61a4a823000e26635a26262e296c6a3cd6d5dc16bc12716b3c2ea5e2dc8`.
The original native execution revision remains
`fbdca837f29d0807e2e7a06a5dd19f416ac50604`, with ordered companions
autopilot, continue-implementation, create-implementation-plan, code-review, design-review.
All 155 installed companion resources matched the explicitly named sibling snapshot.
`Get-CiRuntimeIdentity` matched App 1.6.2 / CLI 1.0.119-3, CLI hash
`bbcc2330b6c75a6b1289ba1ae865ed83b1815b47744da9427e5cf8e15a5159c5`, native payload
`e2129e6b3001ee263336db77aa60423688b58d07ba9dab8bf1a99cd25dc6194f`, and empty image identity.
No native resource was installed or rebound.

## Delivered behavior

The existing reader's `show models-reviews` / `show autopilot` views retain `EffectiveValues`
and canonical mutation digests; `EffectiveValuesScope` labels them as checkout configuration.
`ModelSettings` separates desired checkout policy (path, HEAD, current policy byte digest, task
tiers, role effort, direct bindings and Waza) from caller-supplied admitted request evidence.

`-AdmittedSource` is a transient hashtable with source/revision and request rows containing task,
runtime, mode, matching source revision and already-overridden request settings. Missing admission
or mode/revision evidence makes request values unknown; different checkout and admitted revisions
are displayed independently. The reader does not authenticate admission or reimplement launcher
overrides. Qualification is reported separately from live effective routing, which stays unknown.
Contradictory direct/Fusion settings, invalid tiers and undocumented Auto reinterpretation throw.

VS Code recommendations, sourced UI observations and unknown effective tier are distinct.
No per-step effort is inferred. Native task and App-created-worker direct retention, direct Waza,
equal aliases without an availability alternative, and unknown provider behavior remain explicit.
Fusion fallback selectors without concrete routed-model evidence do not establish availability.

The skill/catalog, configuration guide and config design note describe the shape and limitations.
Config plugin 1.0.10 and its generated marketplace entry agree. The writer, saved settings,
protected criteria and all journals are unchanged. Only checkbox 4.1 is completed.

## Focused current evidence

Final selection: 21 passed, zero failed/skipped; 31 unrelated tests not run.
Pester elapsed: **16.235 seconds**. Pester plus generated parity, diff check and in-memory
direct evidence: **17.785 seconds**.

```powershell
Import-Module Pester -MinimumVersion 5.0
$config = New-PesterConfiguration
$config.Run.Path = @('tests\skalary\SkalaryConfig.Tests.ps1', 'tests\skalary\ModelAllowlist.Tests.ps1')
$config.Run.PassThru = $true
$config.Filter.FullName = @(
    '*test:ModelRouting.EffectiveSettings *',
    '*test:SkalaryConfig.ReadOnly *',
    '*test:SkalaryConfig.Preview *',
    '*test:SkalaryConfig.ConsumerInstall *',
    '*test:SkalaryConfig.Mutation *',
    '*test:SkalaryConfig.Models *',
    '*test:SkalaryConfig.Catalog *',
    '*test:SkalaryConfig.Categories *',
    '*test:SkalaryConfig.Distribution *',
    '*test:SkalaryConfig.Final *',
    '*shows all six model aliases*',
    '*test:ModelAllowlist.GeneratedConsumers *'
)
$config.Output.Verbosity = 'Detailed'
$run = Invoke-Pester -Configuration $config
.\scripts\skalary\Sync-ModelBindings.ps1 -RepoRoot . -Check
.\scripts\skalary\Build-Marketplace.ps1 -RepoRoot . -WhatIf
git --no-pager diff --check
```

The installed `Invoke-DirectEvidence` consumed results from that same in-memory Pester run:

| Marker | Observed result |
|---|---|
| `test:ModelRouting.EffectiveSettings` | passed |
| `test:SkalaryConfig.ReadOnly` | passed |
| `test:SkalaryConfig.Preview` | passed |
| `test:SkalaryConfig.ConsumerInstall` | passed |
| `test:ModelAllowlist.GeneratedConsumers` | passed |

This Markdown records observed facts; it is not an evidence receipt or live qualification.
Cases cover all task tiers/role efforts, separately configured ordinary effort/context,
high/default special modes, old admitted Sol versus newer checkout Fusion, missing admission/mode,
revision mismatch, native/App/Waza retention, unknown absent fields, unsupported requests,
VS Code UI/effective separation, installed consumers and unchanged preview/digest behavior.
Generated bindings had zero drift; marketplace parity and diff checks passed.

## Remaining limitations

No live/paid model, UI, container/Sandbox, credentials/profile/settings, installation, publication,
push, integration, App 1.3/3.2 work, step 4.2 or finalization occurred. A supplied request proves
only its reported settings, not admission, host support, routed model/tier, inheritance or provider
fallback. Missing runtime evidence is intentionally unknown. The coordinator owns acceptance and
integration; the App-created-worker qualification gate remains unchanged.

## Pre-acceptance correction

From result `33485da5c331e23a47ae38e9f7b7f4204010cecf`, reject the opaque native selector
`hydrafusion-max` in both `Model` and `FallbackModel`, alongside the existing `auto`/`hydrafusion`
rejections. It is not a concrete direct model and no Standard/High mapping is evidenced.
The existing malformed-evidence test now exercises all three selectors in both fields with
matching source/revision, native-task/task mode and unqualified requests. The error and all other
output remain unchanged. No criteria, checklist, saved configuration or native resource changed.

Re-ran the same focused groups and generated/diff checks above: **21 passed**, zero failed/skipped,
31 unrelated tests not run. Pester elapsed: **13.025 seconds**; total focused checks and current
in-memory `Invoke-DirectEvidence`: **14.232 seconds**. All five assigned evidence markers passed
again; model binding and marketplace checks reported no drift. Correction stays on the existing
result ancestry for coordinator acceptance, without merge, integration or publication.

### Generic Auto tier follow-up

From correction `02861b0adafa3ba0dfbd9b238ead8538b2b068a5`, also reject `efficiency`, `balance`
and `intelligence` in both fields. These App `auto_tier` choices are not concrete direct model IDs;
no Fusion mapping is inferred. The same focused selector regression now covers all six opaque
selectors in both model and fallback model. Other output, plan state and admission remain unchanged.

The same assigned focused groups passed again: **21 passed**, zero failed/skipped, 31 not run.
Pester elapsed: **14.576 seconds**; complete focused checks and current in-memory direct evidence:
**15.828 seconds**. All five markers and generated/diff checks passed. The original native
CLI/payload identity and criteria baseline were rechecked without drift. No merge or publication.
