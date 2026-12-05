# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- **DEC-1 — Fusion tier mapping (operator-confirmed):** Map low aliases to Fusion Standard and mid/high aliases to Fusion High. Do not use Fusion Max. Selected wording and confirmation are recorded in `intent.md`.
- **DEC-2 — Keep effort and context independent:** Preserve Routine medium effort, Standard/Deep/Independent high effort, and current context settings wherever the host exposes them independently from Fusion tier. Ordinary launcher settings remain in `.autopilot.json`; whole-container and retained App modes retain their existing high-effort/default-context overrides.
- **DEC-3 — Preserve Waza direct models in this child:** Keep Waza executor/judge bindings on their current direct `gpt-6.1-sol` model. Epic child 5 owns Waza-to-Vally migration and Fusion qualification.
- **DEC-4 — Qualify each host before changing its binding:** Change only paths whose exact runtime contract, including native task dispatch and each Autopilot mode, supports the selected Fusion tier and independent effort/context. Leave an unsupported or unverified path unchanged, report the evidence, and return it for scoped `/cip` reconfirmation. Never substitute a direct model or another tier silently.
- **DEC-5 — Retain existing policy owners:** Extend `tools/model-allowlist.psd1`, its generator, `.autopilot.json` launcher configuration, and the existing read-only config surface. Distinguish checkout policy from admitted runtime settings; report unknown when runtime evidence is missing. Do not add a second settings system.
