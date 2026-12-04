# Decisions

- **Question owner:** Extend the existing rendered brief, picker and numbered fallback; the explanation is conversational, not a new approval state or new runtime tool. Preserve human-only gates even when their substantive options are a simple yes/no.
- **DEC-1 — Unattended agreement:** Routine reversible implementation choices within signed criteria are delegated. Include consequential assumptions/choices, rationale, consequence and remaining blockers in the existing handback so the operator can revise them. A material change of intent or a human-only decision blocks the affected action and its dependents, not unrelated work already admitted. `publication` reserves authorization to the operator: the `unmerged-pr` finish describes the endpoint, not permission to push or open it.

```unattended-agreement
{
  "Decision": "DEC-1",
  "Finish": "unmerged-pr",
  "Delegated": ["routine reversible implementation choices within confirmed criteria"],
  "HumanOnly": ["merge", "deploy", "issue-close", "human-steps", "publication", "material-intent-changes"]
}
```

- **Authority and order:** This is the first GitHub-first pilot, not QZ. The issue selects the work; neither the issue, this draft, asking for details, nor a review grants execution or publication. After the operator approves the protected criteria, use ordinary CIP confirmation and its Git commit. Once authorized to publish, make that exact revision reachable and put a full-commit permalink to its `plan.md` on issue 40 (assets are relative at that revision); do not attach a second plan. Verify the link against the remote revision. Require explicit admission against that confirmed revision before implementation.
- **Proposed delivery boundary:** On the admitted issue branch rooted at `9915b446fc6924a88b0536eadfe39d339794d1be`, perform the ordinary focused checks and current-source final review. The proposed authorized finish is **one reviewed, unmerged PR to `main`** referencing `Relates to #40` (not a closing keyword). Hand back its URL/base/head, focused evidence, consequential choices and blockers (or none). Check the PR is open and the issue remains open. Missing review/evidence or publication authority is a blocker, not success. No auto-merge, merge, issue closure, deployment or promotion.
- **PR prose:** Describe the intent of the change, the high-level technical approach and any known limitations concisely. Keep validation tables, commit references and incidental execution details out of the PR description; focused evidence belongs in the coordinator handback. This is a delivery instruction, not a change to product-wide PR templates.
- **What this proves:** An ordinary issue-linked PR from the clean product base. It makes no claim that a factory intake, GitHub adapter or automated issue-to-production path exists or has been verified.
