# Intent

## Goal
Make Skalary the approval, coordination and verification layer around Copilot's native plugins and sessions. Prove it on one real QZ issue before extending delivery to deployment.

## Desired outcome

A clean consumer runs an approved plan in context or inside one container, including independent work across repositories. QZ gets exactly one reviewed, unmerged PR at its verified head. Skalary automatically receives enough evidence to propose a tooling improvement or explain why none is warranted.

### Selected operator wording and confirmed interpretation

- Source: operator roadmap discussion and delivery-boundary selection, 2026-11-28.
- "so we want to keep the copilot plugin model only"; "ok, waza stays then" — retire the bespoke installer, not the native marketplace, Pester or behavioral evals.
- REQ-1 clarification, 2026-11-28: "Pass the native plugin source explicitly (recommended)" — the launcher receives the approved publisher revision and declared companion set; the consumer checkout does not supply those resources.
- Sequencing, 2026-11-29: "we will defer the 1.2 to that phase, i do not want to reinstall the skills just yet" — reuse the late live app and Docker qualification on a substantial plan. Defer the proof, not the native-only requirement. Keep the manager until the proof exists.
- "cleanup of the exsiting plugin manager skills in consumer repos will be manual step user does on their own leisure" — no consumer migration or cleanup task. Existing installations may remain until their owner chooses to remove them.
- "we wnat the plans to be focused more ont he desired outcome rather than detailed instructions"; "i want to have tighter control over them and approve them" — approve caller-visible interfaces and outcomes, not private implementation recipes.
- "one sessio for corrdination of work and decision making when running autonomously, subsessions to work on parts of the plan in parallel where possible"; "we can have also cross-repo plans" — one authority per plan, isolated workers per independent slice, integrated evidence for the entire accepted revision set.
- "yes, fianl code review in container, i agree"; "we keep /cr for final review and /dr for design reviews." — one final review in the selected execution environment; the host does not repeat Podman's review.
- "i see this more like coordination journal"; "the /si and /pfb path is not working, we need this to have automatic"; "we can remove them althogther" — analyze opted-in terminal runs automatically, retire both commands and offer proposals rather than automatic edits.
- Selected delivery boundary: **Foundation + QZ PR pilot**. This implementation plan is in Skalary. The product change and real provider adapter belong to the separately authorized consumer, not Skalary's plugin payload.
- Pilot execution decision, 2026-12-02: **Make Podman the execution host.** The CLI parent and its native workers execute QZ; desktop cold-start qualification is deferred, not passed. The App may present human review and read-only analysis, but the pilot never depends on it creating a worker.
- Credential decision: **"Trust the QZ pilot container with the token"**. For this pilot, trust the parent, workers and tests with the existing all-owned-repositories token, including its code, pull-request and workflow write permissions. Only the host is authorized to publish; that is a rule for these processes, not a restriction imposed by GitHub. All other runs keep the Copilot-only default. This selection revises planning, not the live dispatch or publication gate.

## Success signals

- Operator, 2026-12-04: "5-10mins should be the target"; selected "Qualify from a pinned, prepared QZ snapshot". Time one named question from launcher invocation to recorded result. Do not rebuild QZ to retest its join or inspect its reviewer. This supersedes the earlier substantial-plan qualification as a per-attempt workload, not the product checks, live final review or human sign-off.
- No copied Skalary skills mask missing helpers on either host. Runtime choice is independent of the approved product outcome.
- Parallel siblings overlap safely; failure, denial, interruption, source drift and missing evidence never become completion.
- An operator can trace a QZ result to the issue, required check, exact PR head, child decisions and one Skalary assessment, without reading chat history.

## Non-goals

- No staging or production deployment, auto-merge, issue closure, repair rollout, permanent service, new package manager, Windows Sandbox qualification, VS Code migration, model re-pin or Copilot Evals migration. Retain the existing loopback demo and deployment guards without qualifying them for live use.

### Delegated discretion and deferred choices

- Implementation owns private types, layouts and transport mechanics within the approved contracts. Use native capabilities and existing helpers first. A material change to an approved interface returns to the operator.
- Operator supplies live fixture/host permissions, credit ceilings, and QZ target, issue, revisions and authoritative required check at the named gates. Missing access, budget, identity or decision blocks that run. Never infer these from this plan or a local login.

## Definition of done

- Operator selection, 2026-12-05: **"Retire the tools now for the validated Podman route."** The retirement prerequisite is the accepted native Podman delivery, not automatic desktop worker startup. Keep the App path visibly unqualified; do not use the manager, legacy commands or Podman success to imply App support. Existing consumer installs and the open QZ PR are untouched.
- All in-scope slices accepted from current evidence; clean native installation and Podman finalization work without the retired commands or learning commit; the already verified QZ PR and assessment stand. This does not qualify a fresh App worker.
