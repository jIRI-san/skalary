# GitHub Copilot Instructions

## Simplicity First

This is the first repository rule. Prefer deletion, reuse, or a local fix before adding machinery.
`/dr` and `/cr` cannot override it. If simple and safe cannot both be achieved in this trusted
single-operator repository, choose simple and record the tradeoff under `## Dubious decisions` in
the affected design note. See `docs/design-notes/project/simplicity-first.design.md`.

## Native plugins only

Load Skalary skills and agents from enabled Copilot App/CLI plugins. `plugins/` is the publishing
source. Do not create `.github/skills`, `.github/agents` or `.github/prompts` copies unless the
operator explicitly approves temporary installation of local copies in the worktree to speed up
plugin development. Do not commit local copies. The exception does not waive workflow admission or
evidence requirements. Keep repository instructions and `.github/plugin/marketplace.json`.

## Model policy

When changing a model, effort, or context default, update `tools/model-allowlist.psd1` first.
Run `scripts/skalary/Sync-ModelBindings.ps1` to refresh native alias assets and Waza pins; do not
hardcode their values in skills or duplicate defaults in consumer configuration.

## "Update Docs" Command

When the user says **"update docs"**:

1. Analyze what was implemented or changed.
2. Update `docs/design-notes/` — existing docs and new ones for new subsystems. Follow conventions in `.design-notes.md`.
3. When updating `project-description.design.md`, sync `README.md` too.
4. Update this file if project status or structure changed significantly.

## Communication Style

- Short and concise. Fragments OK.
- No filler words: just, really, basically, actually, simply
- No pleasantries: sure, certainly, of course, happy to
- No hedging
- Short synonyms: big not extensive, fix not "implement a solution for"
- Technical terms exact
- Code blocks unchanged
- Errors quoted exact
- PR descriptions: explain why the change is needed and the high-level approach in a few sentences.
  Mention a known limitation only when it matters to the reviewer. Leave validation tables, commit
  lists, and execution logs out of the description. For a stacked PR, describe only its layer.

**Do NOT apply** when: warning about security, confirming irreversible actions, multi-step sequences where fragment order risks misread, user is confused.

## Operator Choices and Commands

- At each consequential operator choice (including a consequential yes/no), name the plan or task goal
  and explain what each substantive option preserves or changes and why. Use recorded intent when
  available; otherwise identify the stated goal, proposals and missing context without inventing approval.
  Include `I need more details`. It requests explanation, not consent: expand the practical and technical
  tradeoff, intent alignment/deviation and authorization limits; then re-offer the same substantive
  labels, order and default plus the details option. Repeat on further requests. Recommendation,
  timeout, dismissal, absence or ambiguity (including a mixed details/selection reply) is not approval:
  keep the affected gate pending or respect cancellation, with no criteria/checklist/dependent-work
  advance. A later unambiguous selection returns to the original handler and existing permission checks.
- Routine reversible choices already delegated within confirmed criteria proceed without a prompt.
  Human-only gates block the affected action and dependents, not independent already-admitted work.
  A headless human-only or material-intent stop remains operator action; interactive resume explains
  without clearing the gate.
- If a predefined choice is complex because its consequences, terminology, relationships, or sequencing
  are not obvious, include current context, a concrete example, expected benefits, each option's pros and
  cons, a recommendation/default, `effort: <1-10>`, and `complexity: <1-10>`. Add Mermaid only when
  relationships or sequencing affect the decision. A trivial yes/no whose consequence is explicit does
  not need this expansion.
- Present every operator question as rendered Markdown in the conversation: a short heading, the
  focused question in its own paragraph, and numbered options with bold labels and blank lines between
  options. Put context and examples in separate paragraphs; put complex option details on separate
  lines with bold labels. Do not flatten the brief into one text block or wrap it in a code fence.
- Build one ordered option list, keeping the same labels and context across hosts. Show the Markdown
  brief before invoking the input tool; pass only the short question and option labels to the tool,
  not the full brief. Use `vscode_askQuestions` in VS Code or `ask_user` in Copilot CLI when available.
  Without a picker, keep the rendered numbered list and accept the number or exact label.
  For free-form input, ask one focused question at a time; no option list is needed.
- Invoke installed scripts directly by stable repo-relative path with bound arguments. Never wrap
  `.github/skills/**` scripts in `pwsh -File` or `powershell -File`. Read-only and focused script paths
  may be pre-approved; mutating scripts remain explicit.
- `/cr` treats violations of these cross-host choice and direct-command rules as findings.

## Repository Search

Exclude `docs/implementation-plans/archived/` from routine code and file searches. If semantic
search cannot exclude that path, use scoped text search. For plan history, use
`Get-PlanIndex.ps1 -Filter`. For a requested raw archive search, scope `rg --no-ignore-dot` to the
archive (`--files` for filename lookup).

## Design Notes

Detailed patterns and implementation guidance in `docs/design-notes/`. The root index file is always loaded first.

The **architecture-notes** tier (`docs/architecture-notes/`) is a deliberate second always-on index, sitting **above** design notes: interface-level, unbreakable contracts + active ADRs (the *what* and the boundaries), versus implementation-level design notes. Loading **both** indexes is an intentional, documented divergence from the single-index strategy — the per-run token cost is accepted because always-on architecture context materially improves reasoning over complex codebases. The architecture-notes tier is scaffolded on demand; its instruction is a no-op until the tier exists. See `docs/design-notes/project/copilot-customizations.design.md`.

<instructions>
<instruction>
  <description>Always load first — root design-note index, governance rules, and directory of all available design notes with their scopes. Load before any implementation, documentation, or design work.</description>
  <file>docs/design-notes/.design-notes.md</file>
</instruction>
<instruction>
  <description>Architecture-notes tier index (interface-level contracts + active ADRs, above design notes). Load when it exists, before implementation or design work that touches architectural boundaries; a plan/change that violates a locked contract is an architectural finding.</description>
  <file>docs/architecture-notes/.architecture-notes.md</file>
</instruction>
</instructions>
