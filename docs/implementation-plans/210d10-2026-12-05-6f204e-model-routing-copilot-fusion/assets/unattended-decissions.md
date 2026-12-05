# Scoped execution decisions

## 1.3 / 3.2 — App worker routing (DEC-4, REQ-2, REQ-4)

The App 1.6.2 `create_session` kickoff contract exposes concrete `model` IDs and
`auto_tier` for `model: "auto"`. Its Local picker tier `hydrafusion` (High) does
not document an exact Fusion Standard and High mapping. `reasoning_effort` and
`context_tier` are separate fields, but do not supply the missing tier mapping.
`AppCi.Tests.ps1` checks the current explicit worker pin, not live Fusion support.

Leave the worker binding on `gpt-6.1-sol`, high effort, default context. Do not
substitute Auto. Keep 1.3 and 3.2 unchecked for scoped `/cip` reconfirmation;
4.2 remains gated by its declared prerequisites. This does not block independent
qualification or authorize a different model.
