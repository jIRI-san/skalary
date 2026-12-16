# Configuration

## Purpose

`/skalary-config` is a read-only facade over existing Skalary configuration owners. It reports
effective values, precedence, validation availability, and a bounded preview; it is not a central
configuration store and does not replace direct subsystem commands.

## Start with discovery

Run the installed command with one supported category:

Bind `<config-root>` to the loaded native skill base and `<autopilot-root>` to the explicitly
enabled companion at the approved publisher revision. These are resource paths, not consumer
configuration paths; missing companions stop instead of reading old consumer copies.

```powershell
<config-root>\scripts\Read-SkalaryConfig.ps1 -Action show -Category autopilot -RepoRoot . -AutopilotRoot <autopilot-root>
```

The supported categories are `autopilot`, `models-reviews`, `local-review-standards`,
`terminal-approvals`, `evals`, `design-architecture`, `plugin-distribution`, and
`repository-toolchain`. `show`, `validate`, `diff`, and `preview` do not write files. Missing
source-only categories report unavailable in an installed consumer rather than guessing.

### Source-qualified model settings

For `show models-reviews` and `show autopilot`, `EffectiveValues` still contains checkout canonical
configuration; `EffectiveValuesScope` makes clear that it is not effective runtime routing.
`ModelSettings.DesiredCheckout` shows the policy path, checkout HEAD and current policy byte digest,
task tier recommendations, separate role effort, direct bindings and Waza exception.
Its `AppKickoffs` rows show the alias, model, effort and context for each new coordinated App role.
They come from `AppKickoffRoles` and alias `AppKickoff` profiles in the same allowlist, not the
native task settings, and do not describe the current App session.

Supply admitted request evidence explicitly as an in-memory `-AdmittedSource` hashtable, not a saved
settings file. This example records an old admitted direct request alongside a newer Fusion checkout:

```powershell
$admitted = @{
    Source = 'explicit admitted publisher evidence'
    Revision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
    Requests = @(@{
        Task = 'Routine'; Runtime = 'host'; Mode = 'ordinary'
        SourceRevision = 'fbdca837f29d0807e2e7a06a5dd19f416ac50604'
        Model = 'gpt-6.1-sol'; FusionTier = 'none'
        ReasoningEffort = 'medium'; Context = 'default'
        FallbackModel = 'gpt-6.1-sol'; Qualification = 'direct-retained'
    })
}
<config-root>\scripts\Read-SkalaryConfig.ps1 -Action show -Category models-reviews -RepoRoot . -AdmittedSource $admitted
```

These are example evidence values, not a live invocation or new admission. The caller supplies actual
request settings **after mode overrides**: ordinary CLI launches use configured effort/context;
`ci-plan` and retained CLI App phase/finalization use high/default. For a Fusion request, supply
`Model = 'fusion'` and explicit `FusionTier = 'standard'` or `'high'`; do not copy the checkout
recommendation into runtime evidence. Native task and old admitted App-created-worker direct requests remain
separate from CLI selection. `Qualification` accepts `request-evidenced`, `direct-retained`,
`unqualified` or `unsupported`. Missing individual fields stay unknown.

For a local App implementor, supply matching source/revision evidence with
`Runtime = 'app-created-worker'; Mode = 'app-worker'; Model = 'auto'; AutoTier = 'standard';
ReasoningEffort = 'high'; Context = 'default'`. Omit `FusionTier` or supply `'standard'`.
Retained High requests use `AutoTier = 'hydrafusion'` and optional `FusionTier = 'high'`.
The literal selector is displayed separately from the requested tier. Standard is historically
observed best effort, not proof of explicit selection versus default fallback.
Incomplete/contradictory requests, another host/mode or a model substitution fail visibly.
`FallbackModel` may be `'none'` or absent (unknown), not a direct-model retry.

Missing admission, missing mode evidence or a request revision that differs from the admitted
revision makes request settings unknown. The reader does not authenticate admission, discover
installed sources or recompute launcher overrides. Live effective model/tier, effort/context, delegation and provider
fallback remain unknown even when requested values are known. Equal model bindings are no availability
fallback. Existing `preview`/`validate`/`diff` and mutation digests are unchanged; `validate` reports
validator availability, not a completed validation.

VS Code recommendations, UI selection and effective tier are separate. UI selection defaults to unknown.
An optional `$admitted.UIObservation = @{ Source = 'operator screenshot'; ObservedAt = '2026-12-05';
Selection = 'standard' }` records a sourced observation only; effective tier remains unknown.
No UI, settings, credentials or installed cache is inspected to fill these gaps.

## Routine changes

Only `autopilot`, `local-review-standards`, and `models-reviews` support facade mutations. Create a
preview first, then apply the exact preview digest:

```powershell
<config-root>\scripts\Set-SkalaryConfig.ps1 -Action preview -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -RepoRoot . -AutopilotRoot <autopilot-root>
<config-root>\scripts\Set-SkalaryConfig.ps1 -Action apply -Category autopilot -ChangesJson '{"model":"primary-model-low"}' -ExpectedDigest '<preview-digest>' -ProposedAction edit -RepoRoot . -AutopilotRoot <autopilot-root>
```

`cancel` makes no change. `bootstrap` previews only the selected missing file; apply it with
`-Action apply -ProposedAction bootstrap` and its preview digest. `reset -Key` restores a supported key
from its shipped default. The preview digest rejects stale inputs. Changes to executable settings require
`-AcknowledgeExecutableSettings`; `long_context` requires
`-AcknowledgeLongContextCost`.

Never give the skill credential values or arbitrary write paths. Autopilot setup guidance uses a separate shell;
after setup, run:

```powershell
<config-root>\scripts\Test-AutopilotAuth.ps1 -RepoRoot . -AutopilotRoot <autopilot-root>
```

## Direct owners remain available

`tools/model-allowlist.psd1` expresses `DesiredFusionTier`: `standard` for both low aliases,
`high` for all mid/high aliases. This is desired selection, not an effective host request.
Generated skill assets carry the same policy; no second settings owner is added.

All six model/review aliases retain direct GPT-6.1 Sol bindings: `gpt-6.1-sol` in the app/CLI and
`GPT-6.1 Sol (copilot)` in VS Code. Routine effort is medium; Standard/Deep/Independent are high.
Equal primary/secondary bindings provide no availability fallback or model diversity; separate review
contexts remain. Skalary stops visibly when a requested direct model is unavailable; this is not
proof that the VS Code provider fails closed.

### VS Code Fusion (best effort)

In VS Code only, recommend Routine/low: Fusion Standard; Standard/mid: Fusion High;
Deep/high: Fusion High; Independent/high: Fusion High.

| Role | Existing primary / replacement aliases | Recommended Fusion tier | Separate role effort policy |
|---|---|---|---|
| Routine | `primary-model-low` / `secondary-model-low` | Standard | medium |
| Standard | `primary-model-mid` / `secondary-model-mid` | High | high |
| Deep | `primary-model-high` / `primary-model-mid` | High | high |
| Independent | `secondary-model-high` / `secondary-model-mid` | High | high |

The native `/cep`, `/cip`, `/ci`, `/cr`, `/dr`, and autopilot skills carry these instructions.
Manual Copilot UI selection is a fallback when needed, not a prerequisite: select the recommended
Standard or High tier in VS Code's Copilot Fusion control if the instructions do not suffice.
Do not recommend Fusion Max or insert `model: auto`, `model: hydrafusion`, or a tier field to
force this recommendation.

Instructions and UI selection do not prove the effective tier, delegated inheritance, or provider
fallback; these remain unknown without runtime evidence. Existing direct Sol alias bindings can
take precedence. The operator accepts possible VS Code misbehavior and later fixes, not a guarantee
of automatic routing or host fail-closed enforcement. Preserve agent `model`, `reasoning-effort`,
and `context` fields, including absence; the role effort table does not infer per-step effort.
This guidance does not change CLI, App, Autopilot launcher, or Waza routing.

The coordinator-reported screenshot showed the Copilot harness with Standard
selected and High available. That is a sourced UI observation only; effective tier, delegated
inheritance, and provider fallback were not established. The earlier qualification in commit
`a5dbf8f3591c9889371abe5bf65ade476257d799` remains historical evidence, not a successful live route.

### Other runtimes and direct tools

Native task APIs without an exact Standard/High tier pair retain the alias's `.Cli` model binding,
`gpt-6.1-sol`, with existing role effort/context. Desired Fusion is not applied on that route;
CLI-only `fusion`/`--fusion-tier` must not leak into native tasks or App session creation.
Retention is a compatibility decision, not a failure-time substitution. Effective routing remains
unknown without runtime evidence. Waza executor/judge stay direct Sol.

Autopilot CLI launchers resolve the admitted policy's `DesiredFusionTier` to
`--model fusion --fusion-tier standard|high`, with separate `--effort` and `--context`.
Ordinary host/container/Sandbox launches retain the configured alias, effort and context, including
explicit `long_context`. Whole-container `ci-plan` and retained CLI App phase/finalization select High
with their existing high/default overrides. A legacy admitted policy without a tier retains its
direct binding with a warning; a rejected Fusion call stops without direct-model retry.
Local App implementors request `auto`/`standard`, separate high/default, plugin-qualified
`autopilot:autopilot` and interactive mode with unchanged worktree/source/admission controls.
Coordinators/planners keep existing settings; local CI owners and finalization retain `auto`/`hydrafusion` High.
These are best-effort request fields, not verified effective tier/effort/context. Known incompatibility,
rejection or reported tier fallback stops without changed fields/model/runtime; silent host behavior
stays unknown. The selector experiment omitted agent/effort/context and is not full-worker proof.
No live probe is required or authorized by these deterministic checks. Retained CLI transport is
not the App session API; old admitted direct requests are preserved.
Checkout requests do not update installed resources or qualify an exact image or Sandbox executable;
effective tier and live isolated behavior remain unknown.

Native kickoff and isolated in-memory overrides do not alter saved `.autopilot.json` or VS Code settings. VS Code retains
its existing execution/config behavior; app legacy `host` selection maps only to native app sessions.
Container and Windows Sandbox still use their existing launcher configuration, auth, toolchain,
offline feed and exact usage recording.

The facade does not own advanced maintainer policy or generated outputs. Use these existing commands
directly when they match the task:

| Surface | Direct owner |
|---|---|
| Terminal approvals | Manage the specific workspace rule in VS Code settings; native plugin installation grants no command approvals. |
| Eval credentials and Waza runs | `scripts/skalary/Resolve-EvalToken.ps1 -RepoRoot .` and `scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <plugin> [-Case <exact-task-id> -Quick]` |
| Design and architecture scaffolds | `Initialize-DesignNotes.ps1` from the enabled native design-notes skill's `scripts` and `Copy-ArchScaffold.ps1` from the enabled native architecture-notes plugin's `scripts` |
| Plugin distribution (publisher) | `scripts/skalary/Sync-PluginScripts.ps1` and `Build-Marketplace.ps1` |

Plugin manifests, eval specifications and pins, model allowlists, toolchain policy,
marketplace and native bundles remain source-owned or generator-owned. Removing
`skalary-config` removes only this facade; those direct configuration paths continue to work.

`-Case <exact-task-id> -Quick` validates one declared task before provisioning tools, resolving a
token, or creating output, then runs only that functional case for one trial. An invalid or ambiguous
case is refused; plugin-wide runs without `-Case` retain their functional and adversarial behavior.

## Tool adequacy

Assessment observed 2026-12-11 at Skalary source
`e9070408f981aff15934247da8725c38a5d44013`. Inventory comes from each
`plugins\<owner>\plugin.json` entry whose `files[].src` names a `SKILL.md`: 16 skills,
not the host's larger installed-skill catalog. The dispositions below describe guidance landed
in publisher source or why no change was needed. Tool recommendations and setup options are not
claims about installed versions or live access.

**Declared** means named in metadata/instructions; **exposed** means advertised by this host;
**permitted** means the specific operation has authorization and access; **demonstrated** means
that operation succeeded on the stated source. A requested capability is what the caller asks the
host to expose or invoke, not what the host reports or what ran. None implies the next. The
assessment App worker exposed
local read/search, PowerShell and C# LSP. Local reads/search/Git and the later `gh` read below
were demonstrated; the C# lookup returned no definition.
Other workers, containers, CLI and VS Code remain unqualified by these observations.

### Setup owners

| Host | Existing owner and what to inspect |
|---|---|
| Copilot App | The client owns native plugin enablement and tool exposure. Inspect user-installed MCPs in **Customize > Installed**; repository-defined MCPs are managed under **Settings > the project > Repository customizations > MCP servers**. The account, permission decision and actual session/worker exposure are separate from the server entry. |
| Copilot CLI | The CLI owns its native marketplace/plugins and MCP configuration (`/mcp` in an interactive CLI, not the App). `Install-SkalaryPlugins.ps1` delegates marketplace registration and missing plugin installs to the CLI; it does not provision MCPs, LSP or permissions. Current CLI tool exposure and approval are runtime facts, including for a CLI launched in isolation. |
| VS Code | The Copilot/VS Code tool picker shows current availability; installed language extensions and the active workspace own language support. VS Code owns user/workspace MCP setup (workspace `.vscode\mcp.json` when used) and server trust. Skalary's `.vscode\settings.json` declares `chat.tools.terminal.autoApprove` rules only; these are neither MCP/LSP setup nor a complete tool inventory. |

Repository setup can document owners and persist supported non-secret declarations, not credentials
or inferred permissions. CR/DR declare `read, search, execute, edit, agent, todo`; `edit` is limited
by their read-only role to the skill's allowed report path, not the code or plan. Autopilot has no
explicit tool list; that does not mean all tools are available. No demonstrated omission justified
changing those tool lists, adding MCP configuration, or assuming the same schema across hosts.
Language/workspace support, effective authorization and worker/container inheritance stay unknown
without evidence from that context. If lookup fails or is denied, keep the limitation visible; use
an already-permitted equivalent only if it meets acceptance without bypassing the denial.

### Shared capabilities and fallbacks

| Group | Useful capability and task benefit | Existing fallback and limit |
|---|---|---|
| Navigation | Language-supported definition/reference tools locate callers and interface implementations; scoped search and direct reads explain PowerShell/Markdown helpers. See S/K/Q below. | Use scoped filename/symbol search, then inspect definitions and callers. Text hits are candidates, not a complete semantic reference set; dynamic invocation, generated code and overloads need separate evidence. |
| Owners | Installed plan/configuration helpers, Git identity/diffs and existing focused checks preserve the workflow's source, criteria and ownership. | Direct reads explain state but cannot replace a mandatory helper, validator or live-result gate. Missing required resources stop the affected operation. |
| Provider | The skill's existing provider owner supplies exact issue/PR/thread identity and current remote state. An exposed, permitted read-only MCP is useful only where that owner allows it. | Existing authenticated `gh` reads can answer supported questions (P below); local Git only answers local-source questions. Never substitute another route for required adapters or bypass denied access. |
| Demo | Existing focused build/smoke commands and an appropriate preview make a prototype inspectable. A browser can help with an authorized web UI, not a native desktop overlay. | Source/tests describe behavior but do not prove a running preview, desktop interaction or deployment. Report missing demonstration instead of calling a stub or screenshot runnable. |

Optional tools are conditional, not new dependencies. Inspect returned source, keep errors and
coverage gaps visible, and stop the affected claim when no permitted fallback meets acceptance.
None of these groups changes read-only roles, human gates, required helpers, runtime/model routing
or installation/permission ownership.

### Per-skill disposition

Each skill links to its current source contract. Group names refer to the capabilities and
fallback limits above; S/K/Q are the bounded source observations below.

| Skill | Task benefit and useful capability | Existing fallback | Change / no-change rationale |
|---|---|---|---|
| [architecture-notes](../../plugins/architecture-notes/skills/architecture-notes/SKILL.md) | Navigation + Owners: check a proposed boundary against real callers (S), or K/Q interfaces, before documenting a contract. | Scoped source reads; keep installed scaffold/hash/harvest helpers mandatory. | Landed conditional navigation guidance: source tracing improves inferred boundaries, but neither search nor LSP approves a lock. |
| [autopilot](../../plugins/autopilot/skills/autopilot/SKILL.md) | Navigation + Owners: trace a confirmed implementation's helper and callers (S), or K/Q code, before a local change. | Scoped search/read plus the existing admitted evidence commands. | Landed in the executing agent: use worker-local capabilities, not native-resource, model or runtime substitution. No duplicate in the launcher skill. |
| [cep](../../plugins/create-implementation-plan/skills/cep/SKILL.md) | Navigation + Owners: separate child ownership using actual subsystem entrypoints such as Q's registrations. | Existing filtered plan index, bounded artifact reader and scoped source reads. | Landed a short navigation rule: code boundaries inform decomposition; tools do not select or approve the epic cut. |
| [ci](../../plugins/continue-implementation/skills/ci/SKILL.md) | Owners: bind source and criteria through the baseline helper and coordinator caller demonstrated in S. | Local reads explain failures; no replacement for native admission, session ownership or evidence helpers. | No additional tool list: execution is already delegated through explicit owners; worker navigation belongs in autopilot rather than a second coordinator mechanism. |
| [cip](../../plugins/create-implementation-plan/skills/cip/SKILL.md) | Navigation + Owners: ground caller success/failure promises in S/K/Q code rather than an overview. | Scoped reads plus existing plan-state/history helpers. | Landed in the existing planning protocol: find affected callers without changing confirmation or review ownership. |
| [cr](../../plugins/code-review/skills/cr/SKILL.md) | Navigation + Owners: follow changed callers and disconfirm a suspected defect, as S traces a real admission call. C# references would help K/Q review. | Scoped text hits followed by direct reads and permitted focused checks. | Landed semantic-search limits: insufficient fallback coverage yields an incomplete, read-only review. |
| [design-notes](../../plugins/design-notes/skills/design-notes/SKILL.md) | Navigation: keep implementation descriptions tied to the inspected helper/state machine/registrations (S/K/Q). | Source reads and Git diff, with the installed initializer when needed. | Landed conditional navigation guidance for code-backed notes; no new scaffold owner. |
| [dr](../../plugins/design-review/skills/dr/SKILL.md) | Navigation: compare design promises with real callers, interfaces and guards (S/K/Q). | Existing contracts, bounded plan reader and scoped source traces. | Landed conditional navigation guidance; a static trace supports feasibility analysis but cannot prove an unexecuted runtime or authorize plan edits. |
| [factory-loop](../../plugins/factory-loop/skills/factory-loop/SKILL.md) | Owners + Provider + Demo: inspect one chain's source/artifact identity and adapter result through its installed setup/tick/demo commands. | Existing finite tick/resume and local simulated demo; missing live adapter evidence stays missing. | No change: the skill already fixes these owners and pauses on malformed/unknown results. A generic MCP/browser route would not qualify delivery. |
| [process-pr-comments](../../plugins/process-pr-comments/skills/process-pr-comments/SKILL.md) | Navigation + Provider: inspect the code behind one thread (S/K/Q-style trace), retaining `GitHubPr.psm1` thread identity and auth ownership. | Scoped source search/read; existing module-owned provider calls. | Landed code-claim guidance, not replacement fetching/posting. Push, reply and deduplication gates stay with the owner. |
| [rcs](../../plugins/repository-maintenance/skills/rcs/SKILL.md) | Navigation + Owners: investigate a concrete drift/dead-code candidate using caller evidence like S/K/Q. | Repository-owned scan scope, scoped reads and current Git history; name unexamined/dynamic paths. | Landed semantic-reference limits: missing text hits are not proof of dead code. Installed-payload exclusions and the fixed record writer stay in place. |
| [review-pr](../../plugins/code-review/skills/review-pr/SKILL.md) | Provider + Owners: prepare an exact source/target comparison and human editor/provider handoff. | Its documented exact Git diff and selected provider web page when editor integration is unavailable. | Metadata only: declare `user-invocable: true` for the documented `/review-pr` command. The existing helper, explicit PR selection and human handoff stay unchanged; missing provider access still stops. |
| [skalary-config](../../plugins/skalary-config/skills/skalary-config/SKILL.md) | Owners: explain desired/requested settings separately from actual runtime access using the installed catalog/read command. | Existing direct subsystem owners above; unsupported surfaces remain unavailable. | No change: source-qualified values and validator-availability limits already prevent configured-equals-working claims. No generic capability writer is needed. |
| [unattended](../../plugins/unatended/skills/unattended/SKILL.md) | Owners: inspect real session identity, current owner evidence and pending gates before continuation. | Installed state readers explain local plan state; unavailable native session/observation support is a blocker, not a shell polling fallback. | No change: explicit ownership and unknown-state handling already cover the need; adding another scheduler or tool-discovery layer would weaken it. |
| [work-hierarchy-sync](../../plugins/work-hierarchy-sync/skills/work-hierarchy-sync/SKILL.md) | Owners + Provider: compare the local epic projection with managed issue state through the existing adapter and dry run. | Existing projection/mapping reads and rendered dry run; absent authenticated provider support stops apply. | No change: exact digest confirmation and provider ownership already bound the task. Generic MCP writes would bypass the required apply path. |
| [ws](../../plugins/workshop/skills/ws/SKILL.md) | Navigation + Demo: trace real insertion points (K/Q), then inspect the approved runnable variant with a suitable web/desktop surface. | Scoped reads and existing focused checks; disclose missing runtime/preview rather than claiming success. | Landed conditional navigation/preview guidance. A browser may suit Q's web surface, never replace K's native desktop verification or variant approval. |

### Bounded source observations

**S - demonstrated local definition/reference task.** In this Windows Copilot App worker,
at clean starting HEAD `e9070408f981aff15934247da8725c38a5d44013`, locate the definition of
`Test-PlanCriteriaBaseline` and inspect a real coordinator use. `functions.rg` searched only
`scripts\skalary` with glob `*.ps*1` for that exact identifier; `functions.view` then read
`scripts\skalary\DirectWorkflow.psm1:99-223` and `scripts\skalary\CiCoordination.psm1:1-124`.
The definition takes `RepoRoot`/`PlanReference`, finds the unique committed confirmation baseline,
compares protected criteria in index/worktree and returns `Status = 'ready'` only after those checks.
`New-CiRevisionSet` calls it at `CiCoordination.psm1:91` before resolving plan metadata and building
the slice set. This establishes that concrete definition-to-caller link, not an exhaustive call graph.

Separately, `functions.powershell` invoked the admitted installed
`autopilot\skills\autopilot\scripts\DirectWorkflow.psm1` helper for `b9df62`; it returned `ready`
with baseline `06f31fd314b9a079f7417c1d3e06d260830a3895`. Its native publisher revision was
`7b3fb7b830f8ec8fa8ab7e8470778490d945ad2b`, distinct from the inspected checkout revision.
No coordinator run was invoked for the example. C# LSP was exposed but is unsuitable for this
PowerShell trace; PowerShell semantic navigation was not demonstrated. Text search can miss dynamic
calls, so the result does not establish all usages or runtime branch coverage.

**K - read-only Klikety context, not a navigation/runtime qualification.** Clean observed HEAD
`1f56bc70885db29ff1c22525456b57f69e2804a4`; read its `.github\copilot-instructions.md` and design-note
index before inspecting `src\Klikety\Navigation\NavigatorStateMachine.cs:1-100` with `functions.view`.
The C# class exposes navigation state, input configuration and overlay/action events. This supports
the usefulness of definition/reference lookup for state-machine callers and note/review work.
C# LSP readiness and reference completeness were not exercised. No app, desktop automation or
browser was launched; browser exposure would not establish native overlay behavior.

**Q - read-only QZ context, not an integration qualification.** Clean observed HEAD
`7374986418a058cc87f9cfb7b510074ec4003ec6`; read its `.github\copilot-instructions.md`, then
`src\Qz\Program.cs:1-69` with `functions.view`. The source registers three job types, four
`ITaskHandler` implementations and feature initialization in an ASP.NET application.
Definitions/implementations are useful navigation targets for planning, review and prototype
insertion; registration text alone does not establish scheduler execution, feature availability
or working web UI. No settings values, credentials, services or consumer files were changed.

**Follow-up context, 2026-12-11.** The examples below ran in a distinct Windows Copilot App worker,
App `1.7.0` (`get_app_info`), runtime `1.0.124-3` (installed identity helper), at clean Skalary
starting HEAD `509e73a8622124b9b868f5ac56502bf5bd52c8c0`. S remains valid: Git diff found no changes
to its two inspected helper files since the recorded revision. K/Q still had the same clean HEADs;
their consumer instructions were reread, including Klikety's design-note index. No new Klikety
runtime claim is made.

**Q2 - C# lookup and bounded fallback.** Task: trace QZ's `ITaskHandler` registration to a concrete
handler and execution call at Q's revision above. `functions.lsp` `goToDefinition` on
`src\Qz\Program.cs:42:28` returned exactly "No definition found at line 42, character 28."
This is an observed unsuccessful lookup, not proof of missing definitions, permission denial or
unsupported C#; language-server/workspace readiness remains unknown. Existing `functions.rg`
searched `src\Qz`, glob `*.cs`, for `ITaskHandler`; subsequent `functions.view` reads inspected
`Program.cs:42-45`, `Scheduling\ITaskHandler.cs:49-71`,
`Scheduling\Jobs\SimulatedWorkTaskHandlers.cs:10-23` and
`Scheduling\MessageHandlers\ExecuteTaskHandler.cs:107-153`.
The source registers `FastWorkTaskHandler`, whose discriminator is `fast-work`; the executor
matches `TaskType` case-insensitively and calls `ExecuteAsync`. That answers this bounded trace,
not a complete semantic reference set, assembly discovery claim or scheduler execution test.

**P - demonstrated provider read, not worker qualification.** Task: verify Skalary's qualified
App worker agent selector against a real PR. Existing authenticated `gh pr view 43 --repo
jIRI-san/skalary --json number,title,url,state,headRefOid,mergeCommit,mergedAt,body,files`
returned [#43](https://github.com/jIRI-san/skalary/pull/43), "Fix App Autopilot worker agent selector",
`MERGED`, head `c456d29455a12a958cda98f241d8f94d3f548de9`, merge
`dc4564ede73bfa68c63ec71d6e6de93cad4431c2`. After lookup, scoped search and direct reads at the
Skalary starting HEAD inspected `plugins\continue-implementation\skills\ci\assets\app-coordinator.md:103-131`
and `tests\skalary\AppCi.Tests.ps1:189-200`: the guide requests `autopilot:autopilot` and the test
asserts that qualified name. The test was read, not run; neither the PR state nor source proves a
successful worker launch. The initial title search returned no matches; listing three recent merged
PRs found this relevant item. Provider calls took 1.73s (search), 1.65s (list), 1.54s (item).
No authentication setup or provider writes occurred. MCP reads/authentication remain untested;
local Git alone could not establish live PR state if the permitted provider read were unavailable.

**Static DEC-3 checks, not live failure tests.** Missing optional tool: retain scoped reads only
for claims they support. Unsupported operation/language: mark that capability unqualified, not
working because a tool is exposed. Denied access: report the denial and stop that read; do not retry
through another identity/route. Insufficient fallback (for example complete semantic references):
report missing proof instead of accepting text hits. No denial was provoked and none was observed.
Editor attachment, previews and other host/worker contexts remain untested; setup and permissions
remain with their existing owners, outside these examples.
