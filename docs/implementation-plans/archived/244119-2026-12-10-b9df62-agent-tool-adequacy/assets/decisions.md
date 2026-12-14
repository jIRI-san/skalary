# Decisions

Child agreement confirmed by the operator on 2026-12-11; no implementation has started.

- **DEC-1 - Scope and ownership.** The operator selected Skalary, Klikety and QZ as reference
  repositories, then selected "Keep changes in Skalary" on 2026-12-11. Assess every published
  Skalary skill, not every host/worker combination. Only Skalary product files may change.
  Consumer source/configuration reads are bounded and non-secret; consumer setup is guidance only.
- **DEC-2 - Simple delivery.** Use a compact assessment in the existing operator configuration
  guide and concise conditional instructions in the affected native skills/agents. Group common
  needs, but keep one disposition per skill. Prefer existing assets over a new shared package;
  no capability schema, scanner, registry, permission engine, setup service or generic facade writer.
  A "no change" disposition is valid when existing guidance/tools suffice.
- **DEC-3 - Conditional tool use.** For a task-relevant optional capability that the current host
  exposes and permits, prefer the useful specialized tool. If unavailable, unsupported or unusable,
  use an already-permitted equivalent approach, explain material limitations and inspect its result.
  A fallback cannot bypass denied access or pretend text search is a complete semantic reference
  search. If no fallback can meet the task's acceptance, report the gap rather than claim success.
  Existing mandatory native helpers, runtime/model routing, human gates and read-only roles take
  precedence; this rule adds no alternative execution transport or permission.
- **DEC-4 - Evidence proportional to the change.** Inspect App/CLI/VS Code declarations and setup
  owners, recording unknowns. Run bounded read-only navigation and integration examples with
  already-exposed tools where possible; ordinary local fallback checks can demonstrate usefulness.
  No new worker/container launch, broad host campaign, paid model benchmark, tool installation,
  authentication, permission change or external write is needed for this assessment. Unavailable
  optional tools remain explicit limitations and do not block documentation completion.
- **DEC-5 - Existing epic boundaries.** Preserve epic 244119's independent child cut. Findings may
  inform f98613's benchmark, but neither child waits for the other. Do not change planning priorities,
  execution controls, model policy or factory integration owners. No PR/publication, merge, deployment
  or `/ci` execution is authorized by this planning conversation.
