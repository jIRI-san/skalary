# Approved Design

## Components and boundaries

Add a current-state map to the existing operator guide. Remove a distribution layer, not a workflow
layer: native skills already own most dispatch, and the ADR helper already exists. Move the
finalization/finalized-plan routing into the architecture-notes skill, then remove the wrappers.
See [requirements](requirements.md) and [decisions](decisions.md) for the confirmed criteria.

## Program flow

### Current workflow at `fbdca837`

Observed in the [operator guide](../../../operator-guide/README.md), native manifests and skills,
and [active contracts](references.md#contracts-and-observed-sources). This is the baseline, not a
promise about future host capabilities.

```mermaid
flowchart TD
    Publisher["Publisher: manifests, script bundles, catalog"] --> Host["Copilot host: native install and runtime"]
    Host --> Skills["Installed skills, agents and helpers"]
    Operator["Operator: goal and approvals"] --> Skills
    Skills --> WS["Optional /ws: compare prototypes"]
    Skills --> CEP["Optional /cep: epic and child cut"]
    Skills --> CIP["/cip: draft criteria and pre-confirmation review"]
    WS -->|"Explicit selection; draft only"| CIP
    CEP -->|"Confirmed epic cut; not child criteria"| CIP
    CIP -->|"Operator confirmation; exact Git baseline"| Plan["Plan files and protected criteria"]
    Plan --> CI["/ci: in context or container; executor owns work and current evidence"]
    CI -->|"Risk-selected non-terminal phase"| Reviews["/cr and /dr: read-only advisory review"]
    Skills -->|"Standalone review"| Reviews
    CI --> Finalize["Whole-plan finalization"]
    Finalize -->|"Implementation edited design notes"| Compact["Design-note compaction; cross-note merge/delete needs operator approval"]
    Finalize -->|"No design-note edits"| Terminal["One exact-source terminal CR"]
    Compact -->|"Resolved; otherwise stop"| Terminal
    Terminal -->|"Clean; existing qualified completion"| Handoff["Archive and separately authorized handoff"]
    Handoff -->|"Opt-in"| Advice["Read-only terminal feedback; no write authority"]
    Skills --> Architecture["Architecture contracts and ADRs"]
    Skills --> DesignNotes["Implementation design notes"]
    Architecture -.->|"Contracts"| CIP
    Architecture -.->|"Contracts"| CI
    DesignNotes -.->|"Guidance"| CIP
    DesignNotes -.->|"Guidance"| CI
    Handoff -.->|"Explicit ADR harvest; no CI hook"| Architecture
    Skills --> Config["/skalary-config: read-only inspection or bounded apply"]
    Config -->|"Matching preview digest and required acknowledgments"| Local["Local configuration writes"]
    Skills --> Adjacent["Adjacent: maintenance, issue/PR and factory operations"]
    Adjacent -->|"Separate owner and human gates"| Effects["Provider writes, merge and production promotion"]
```

Compaction runs before terminal review and archive when implementation changed `docs/design-notes/`;
headless execution stops with the visible proposal when cross-note merge/delete needs operator
approval. Architecture ADR harvest is separate: it stages proposals for human promotion.

`/skalary-config` inspection is read-only. Its bounded local apply accepts only `autopilot`,
`local-review-standards` or `models-reviews`, requires the matching preview digest, and refuses a
missing or stale digest. Executable settings and `long_context` require their existing explicit
acknowledgments. These are local changes, not provider actions.

`/rcs` surveys; `/work-hierarchy-sync` owns issue projection with an exact preview and explicit
apply; `process-pr-comments` owns scoped review-thread changes; `/factory-loop` owns its bounded
stages with human merge and production gates. These adjacent workflows are not implicit stages of
`/ci`. Autopilot is an execution role, not a public replacement command. The documented qualified
autonomous route is rootless Podman; automatic App worker startup is not qualified.

### Prompt inventory and proposed delta

These seven files were under `plugins/<package>/prompts/` at the observed revision. Package and
filename together identify each deleted path.

| Publishing package | Prompt file | Native route after removal |
|---|---|---|
| `architecture-notes` | `can.prompt.md` | `/architecture-notes create <name or boundary>`; draft by default |
| `architecture-notes` | `uan.prompt.md` | `/architecture-notes update <name or boundary>`; an identified finalized plan or explicit finalization harvest routes to `adr-harvest <plan-folder>` |
| `code-review` | `cr.prompt.md` | `/cr`; preserve implemented scope and defaults and the existing risk-selected phase/final review cadence, not configurable profiles advertised only by the wrapper |
| `design-review` | `dr.prompt.md` | `/dr`; keep explicit plan and session/chat defaults |
| `design-notes` | `design-notes.prompt.md` | `/design-notes`; keep empty/init/bootstrap, create and update; do not change the native skill's existing unrecognized-argument behavior |
| `design-notes` | `cdn.prompt.md` | `/design-notes create <name>`; init first if missing |
| `design-notes` | `udn.prompt.md` | `/design-notes update`; init first if missing |

## Caller-visible interface changes

| Caller → owner and rough shape | Success and failure | Acceptance |
|---|---|---|
| Operator → native `architecture-notes`: `create <boundary>`, `update <boundary>` or `adr-harvest <plan-folder>`. The skill routes an explicit finalization request with one identified finalized plan to bundled `Import-ArchAdr.ps1 -PlanDir <folder> -RepoRoot <root>`. | A normal create/update stays in its existing workflow. A harvest uses discrete `assets/decisions/*.md` records, or legacy `decisions/*.md` when the current directory is absent. With no records, including a flat `assets/decisions.md` only, the manifest reports zero ADRs; do not convert the summary. Otherwise ADRs are proposed, unreviewed and quarantined; the active index stays unchanged. A missing, ambiguous or nonfinalized plan is refused before harvest, as is a missing helper. No fallback, locked rewrite or promotion. | REQ-1, DEC-1, DEC-3 |
| Operator → native `cr`, `dr`, `design-notes`: slash name and original argument go to the installed skill. The skill owns default resolution, helpers and output. | CR/DR keep their read-only advisory workflows; design-notes keeps its init/create/update owner and no-overwrite behavior. A supported host resolving the wrong origin or dropping an argument is a failed migration, not a reason to revive shadows. | REQ-2, REQ-3, RISK-2 |
| Copilot host → manifest/catalog: catalog selects the package/version; the manifest's skills, agents and assets remain at native source paths. | Clean installation contains the retained resources and no prompt entries. An absent resource or stale catalog fails existing generator checks. Old user-managed installations are outside the write boundary. | REQ-2, RISK-3 |

The map itself adds no caller-visible interface. It explains existing owners and points back to their
guides rather than becoming another policy source.

### Direct touchpoints

- Remove prompt `files[]` rows from `plugins/{architecture-notes,code-review,design-notes,design-review}/plugin.json`.
  Update stale descriptions and bump each affected version once. Bundle and regenerate
  `.github/plugin/marketplace.json` with the existing publisher sequence.
- Update `architecture-notes/SKILL.md` and its tier operations/interview guides and index template;
  update `Import-ArchAdr.ps1` synopsis and the active architecture index. The helper implementation
  need not change. Correct the `adr-harvest` step-number mismatch in this same route.
- Keep design-notes dispatch and remove its shortcut references. Update
  `copilot-customizations.design.md`, `architecture-notes.design.md` and any remaining current route
  text found by a targeted sweep. Preserve clear historical plan/epic evidence and generic prompt
  support. Add the map to `docs/operator-guide/README.md`; sync root navigation only if needed.
- Replace prompt-existence assertions in `PromptShortcuts.Tests.ps1` with retirement/package proof;
  adapt `ReviewConsumerInstall.Tests.ps1` to check retained skills/agents rather than prompts; replace
  obsolete assertions in both note packages' structural evals with focused owning-workflow coverage.
  Keep unrelated tests, eval instructions and runtime helpers.

## Tradeoffs and open choices

One map and existing skills are enough. A compatibility wrapper would perpetuate the retired entry
point. A new ADR finalization hook would add an effect and change ownership. Neither is proposed.
Host parity is a verification question: if an existing supported host cannot exercise the retained
route from exact source, a fixture or cached installation does not prove otherwise. The confirmed
December 6 verification-only revision uses existing package/native-entrypoint checks and records
live App/VS Code parity as unverified instead of requiring more host exercises. Supported workflows
remain unchanged; a demonstrated regression still blocks acceptance. See REQ-1, REQ-3, RISK-2 and
DEC-4 for the affected confirmed promises.
