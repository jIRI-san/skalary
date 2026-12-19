# Intent

## Goal
Make Skalary the approval, coordination and verification layer around Copilot's native plugins and sessions. Prove it on one real QZ issue before extending delivery to deployment.

## Desired outcome

A clean consumer runs an approved plan in context or inside one container, including independent work across repositories. QZ gets exactly one reviewed, unmerged PR at its verified head. Skalary automatically receives enough evidence to propose a tooling improvement or explain why none is warranted.

### Operator request summary and confirmed interpretation

- Source: operator roadmap discussion and delivery-boundary selection, 2026-11-28.
- Retire the bespoke installer and keep the native marketplace, Pester and Waza behavioral evals.
- November 28 REQ-1 clarification: pass the approved publisher revision and companion set to the launcher explicitly rather than resolving them from the consumer checkout.
- November 29 sequencing: defer step 1.2 to late live App and Docker qualification on a substantial plan. Keep the manager until that proof exists; the native-only requirement remains.
- Leave existing consumer installs alone. Their owner may remove them manually later.
- Confirm outcomes and caller-visible interfaces, not private implementation recipes.
- Use one autonomous coordinator per plan, isolated workers for independent slices, and integrated evidence for the accepted revision set. Cross-repository plans are allowed.
- Run one final `/cr` in the selected execution environment and use `/dr` for design review. The host does not repeat the Podman review.
- Treat the journal as a coordination record. Retire `/si` and `/pfb` in favor of automatic analysis for opted-in terminal runs and proposals rather than automatic edits.
- Selected delivery boundary: **Foundation + QZ PR pilot**. This implementation plan is in Skalary. The product change and real provider adapter belong to the separately authorized consumer, not Skalary's plugin payload.
- Pilot execution decision, 2026-12-02: **Make Podman the execution host.** The CLI parent and its native workers execute QZ; desktop cold-start qualification is deferred, not passed. The App may present human review and read-only analysis, but the pilot never depends on it creating a worker.
- Credential boundary: the operator approved the configured repository credential inside the QZ pilot container, including access by its parent, workers and tests. Its scope includes code, PR and workflow writes; publication remains host-only by policy, not by provider enforcement. Other runs use the Copilot-only default. This planning selection does not authorize live dispatch or publication.

## Success signals

- December 4 selection: target a 5-10 minute run from a pinned, prepared QZ snapshot. Measure one named question from launcher invocation to the recorded result. Do not rebuild QZ to retest its join or inspect its reviewer. This changes the per-attempt workload, not the product checks, live final review or human sign-off.
- No copied Skalary skills mask missing helpers on either host. Runtime choice is independent of the approved product outcome.
- Parallel siblings overlap safely; failure, denial, interruption, source drift and missing evidence never become completion.
- An operator can trace a QZ result to the issue, required check, exact PR head, child decisions and one Skalary assessment, without reading chat history.

## Non-goals

- No staging or production deployment, auto-merge, issue closure, repair rollout, permanent service, new package manager, Windows Sandbox qualification, VS Code migration, model re-pin or Copilot Evals migration. Retain the existing loopback demo and deployment guards without qualifying them for live use.

### Delegated discretion and deferred choices

- Implementation owns private types, layouts and transport mechanics within the approved contracts. Use native capabilities and existing helpers first. A material change to an approved interface returns to the operator.
- Operator supplies live fixture/host permissions, credit ceilings, and QZ target, issue, revisions and authoritative required check at the named gates. Missing access, budget, identity or decision blocks that run. Never infer these from this plan or a local login.

## Definition of done

- December 5 selection: retire the tools once native Podman delivery is accepted; automatic App worker startup is not a prerequisite. Keep the App path visibly unqualified. Do not infer App support from the manager, legacy commands or Podman success. Leave existing consumer installs and the open QZ PR unchanged.
- All in-scope slices accepted from current evidence; clean native installation and Podman finalization work without the retired commands or learning commit; the already verified QZ PR and assessment stand. This does not qualify a fresh App worker.
