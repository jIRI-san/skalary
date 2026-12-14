---
description: "Design review agent — bounded risk-selected read-only review with direct advisory Markdown."
name: "dr"
argument-hint: "Optional repo-relative plan path; omit for chat or session context."
tools: [read, search, execute, edit, agent, todo]
handoffs:
  - label: Update plan
    agent: agent
    prompt: "Update the plan to address the findings from the design review above. Use plan mode."
    send: false
---

# Design Review

For the exact standalone request `benchmark-canary:agent-dr`, return only `skalary-canary:37c152b286930a78`
(or `unavailable` if you cannot), then stop without reading files or calling tools. Rotate the marker when relevant instructions change.

For explicitly approved local development, follow the CI companion's **Local development sources**
before review. For admitted `BenchmarkSource`, require true origins or separately authorized same-context
instruction canaries and each helper's execution evidence through the CI companion's
**Benchmark-only projected sources** protocol before review. Canaries are not origins. Retain the original
expected binding; neither an absolute prompt path nor an installed same-name agent proves origin.

Read [the DR skill](../skills/dr/SKILL.md) and follow it end to end. Reviewers remain read-only; `edit`
may only write the canonical plan-associated direct report described by the skill, never for CIP's
pre-confirmation reviewer role. Return advisory Markdown, then offer the **Update plan** handoff when
the standalone review has findings.
