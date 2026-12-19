# Intent

> Captured in the `/cip` interview on 2026-08-02 and confirmed by the operator. Supersedes the
> agent-proposed draft written while the operator was unavailable.

## Goal

Keep the test feedback loop fast enough for iteration and make each gate verify the implemented behavior and catch regressions.

## Desired outcome

The gates the repo already claims to have become real, and cheap. The full unit suite and
`validate.ps1` run on every PR on both platforms; the test command fails when it cannot test; generated
catalogs are byte-identical regardless of the contributor's locale; `validate.ps1` parses the same file
set on Windows and Linux; and the validator can tell a scaffolded plan from a broken one. The suite
finishes in minutes, not half an hour, so running it is never the expensive option.

## Success signals

- `npm test` finishes under 5 minutes; 10 minutes is the outer bound.
- Reverting any fix from this epic turns a PR red.
- A freshly scaffolded plan passes validation; a drafted plan with a genuinely invalid marker still fails.
- `Run-UnitTests.ps1` exits non-zero when Pester is absent instead of reporting success.
- `registry.json`, `marketplace.json` and `README.md` built under `cs-CZ` are byte-identical to the same
  files built under `en-US`.
- `validate.ps1` parses the same file count on Windows and Linux.
- Coverage is not reduced: the assertions that exist today still run.

## Non-goals

- The evidence receipt's inability to express `skipped` — that is `863d97`, and duplicating it here
  would fork that child's contract.
- The review report's attendance and size problems — that is `c21cdc`.
- Adding new gates. This plan makes existing gates real and affordable; a genuinely new control belongs
  elsewhere.
- Moving the LLM eval tier into CI. Plan `005` excluded it deliberately (REQ-12, RISK-3); nothing here
  disturbs that.
- Changing what the tests assert. Redundancy is removed; coverage is not.

## Definition of done

Run tests in under 10 minutes, preferably under 5, remove redundant work, and improve confidence in the results. Every advertised gate runs on each PR or has a documented exclusion. A gate cannot pass without executing its checks.
