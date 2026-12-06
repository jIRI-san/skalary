# References

## Contracts and observed sources

- [Epic 210d10](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md), Goal and Decomposition notes; checked out at `fbdca837f29d0807e2e7a06a5dd19f416ac50604`. The installed CIP reader resolved it as the selected, unarchived epic.
- [Native distribution](../../../architecture-notes/arch-install-confinement.md), [direct workflow](../../../architecture-notes/arch-direct-workflow.md), [Simplicity First](../../../design-notes/project/simplicity-first.design.md), [plugin registry](../../../design-notes/architecture/plugin-registry.design.md), and [operator guide](../../../operator-guide/README.md).
- `git ls-files -- '*.prompt.md'` and tracked reference sweep: seven files across the four packages, matching the epic baseline. No separate active alias definitions found. `plugins/architecture-notes/prompts/uan.prompt.md:12-21` has finalization routing that the native operation list does not express. `plugins/architecture-notes/scripts/Import-ArchAdr.ps1:30-41` already requires both plan and repo root.
- `plugins/design-notes/skills/design-notes/SKILL.md:15-26` dispatches all three workflows. `plugins/{code-review,design-review}/skills/{cr,dr}/SKILL.md` are user-invocable; their same-name agents are separate resources. `tests/skalary/ReviewConsumerInstall.Tests.ps1` materializes a manifest-based fixture, not a running host.
- `Import-ArchAdr.ps1:192-205,255-269` selects discrete records and generates the manifest even with zero ADRs. `plugins/continue-implementation/skills/ci/SKILL.md:129-143` and the direct-workflow contract distinguish conditional compaction from terminal review and archive. `plugins/skalary-config/skills/skalary-config/SKILL.md:25-39` and its `scripts/Set-SkalaryConfig.ps1:262-285` define bounded apply and stale-digest refusal. The CR prompt advertises profiles, but native CR and `plugins/code-review/agents/scripts/Get-ReviewScope.ps1:29-35` own the implemented scope path.
- `scripts/skalary/Build-Marketplace.ps1` regenerates descriptions and versions from manifests. `Sync-PluginScripts.ps1 -ChangedPath` rejects removed/undeclared payload paths. Use surviving changed payloads for the existing bump path; bump removal-only manifests once without inventing a payload edit. Check drift with `-WhatIf` without `-ChangedPath` afterward.
- Filtered planning index: epic 210d10 matched Goal and Decomposition notes. Archived `cda9da`, `docs/implementation-plans/archived/2026-08-14-cda9da-architecture-test-retirement/assets/intent.md`, matched Success signals: “Architecture notes, digest-pinned human-owned maturity, human-doc freshness, and ADR harvesting remain functional and documented.” This bounded snippet aligns; the archived artifact was not selected or loaded. Child `6f204e` owns model/Fusion policy; this map does not set its values.

## Focused verification

| Check | Scope and evidence | Expected elapsed |
|---|---|---:|
| Targeted Pester | One Pester 5 invocation over `tests/skalary/{PromptShortcuts,ReviewConsumerInstall}.Tests.ps1` and `plugins/{architecture-notes,design-notes}/evals/*Tests.ps1`, selecting named REQ cases and directly retained contract/scaffold/dispatch cases. Baseline selection took 28 seconds with setup: eight passed and three obsolete design-notes prompt cases failed resolving the retired `.github/skills` mirror. Replace those cases rather than restoring the mirror. | ~1 min |
| Publisher and docs | Run `.\scripts\skalary\Sync-PluginScripts.ps1 -WhatIf` and `.\scripts\skalary\Build-Marketplace.ps1 -WhatIf` (48 seconds combined at baseline). Check tracked paths, active references, manifest/catalog versions and the rendered map. | ~1 min |
| Native entrypoint coverage | Included in the focused Pester selection: materialize candidate packages without `.github` mirrors; check source-identical retained CR/DR/design-notes skills, agents, defaults and dispatch instructions, plus architecture-note routing and packaged helper behavior. No live App/VS Code smoke or model invocation. Report routing parity as unverified, not passed. | Included above |

Confirmed December 6 verification revision: target ~2 minutes for package
and publisher checks, plus the existing map inspection. Record actual elapsed per check. Reuse
the retained rendered-map evidence when its source/hash binding is unchanged. Fixture tests do not
prove slash dispatch on live hosts. No broad suite, premium eval, new host setup, helper-permission
retry or published package is needed to obtain proof.
