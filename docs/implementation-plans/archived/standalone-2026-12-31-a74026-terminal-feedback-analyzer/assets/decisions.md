# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 — Thin role, not a new runtime (REQ-1).** The operator selected live App proof for an installed native CI plugin profile. Use an explicitly selected existing receiver. Keep analyzer policy in one shared contract. Follow repository native-plugin distribution; no worktree-local `.github/agents` copy.
- **DEC-2 — Preserve authorization and transport (REQ-2).** The repository's direct-workflow contract owns opt-in, exact read scope, keyed dispatch and reconciliation. Keep existing bindings on resume, on-demand use in the current context, and the advice-only boundary. An unavailable profile or receiver does not authorize retargeting, extra dispatch, or a generic substitute.
