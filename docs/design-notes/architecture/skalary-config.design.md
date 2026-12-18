---
description: Skalary configuration discovery, bounded previews, and opt-in setup.
globs:
  - plugins/skalary-config/**
  - tests/skalary/SkalaryConfig.Tests.ps1
---

# Skalary configuration

## Architecture

`skalary-config` is a façade, not a configuration authority. Its Markdown catalog describes the closed
accepted categories and points to their existing canonical sources, defaults, generated outputs,
precedence, sensitivity, bootstrap owner, synchronizer, validator, and installed-consumer availability.

The read-only script owns a fixed PowerShell category map; it never executes or derives policy from the
catalog. It detects source versus installed-consumer layout, permits no arbitrary paths, rejects linked
canonical files, reports only fixed metadata, and computes a transient digest from canonical non-secret
file bytes. Credential values are never read.

`Set-SkalaryConfig.ps1` is the separate closed mutation adapter. It previews and applies only
`autopilot`, `local-review-standards`, and `models-reviews`; Apply needs the preview digest, writes one
canonical path, and preserves unrecognized JSON keys and unmanaged Markdown. Model edits change only
`tools/model-allowlist.psd1`, then run `Sync-ModelBindings.ps1` and `Test-ModelAllowlist.ps1`. CLI and
VS Code Copilot model bindings both accept runtime IDs, not legacy Local display names. Autopilot
build/test/runtime/container settings need an explicit warning acknowledgement, and `long_context` needs
an explicit cost acknowledgement. `Test-AutopilotAuth.ps1` retrieves a credential internally through the
installed autopilot reader, composes its validator, and returns only target availability and capabilities.

Autopilot is an explicitly enabled native companion. Autopilot discovery, mutation and authentication
receive `-AutopilotRoot` from the admitted source set; defaults/schema/auth helpers never come from the
consumer checkout. Missing roots/resources stop visibly. Only writable `.autopilot.json` remains
consumer-owned; previews bind both current config and native example bytes.

The `planning-canvas` category previews and applies one personal Boolean, `autoOpen`. Its sole
owner file is `skalary-canvas.json` in the user's Copilot configuration directory outside Git.
Missing file defaults on; invalid data does not turn auto-open on. The canvas reads it only for
workflow-triggered opens. An approved edit does not touch the plan-to-session binding or plan files.

`setup archive-search` offers a guided, opt-in edit to the current repository's `.ignore` and Copilot
instructions. The installed catalog carries the copyable recipe. The skill previews and merges the
two fixed edits only on approval; no script category, installer hook, or additional config state is
needed. Search exclusions do not change the plan index or the remote semantic index.

The remaining category routes are read-only owner handoffs. Terminal approval discovery parses JSONC
and lists only exact approved `Get`/`Find`/`Test`/`Validate` skill scripts before naming
the VS Code workspace settings owner. Eval discovery reports credential target names and Waza model/judge bindings
without reading credential values. Design and architecture discovery reports tier scaffold status and
the owner scaffold commands. Plugin distribution and repository/toolchain policy remain advanced,
source-only status routes; manifests, eval specs/pins, and tool pins have no generic façade writer.

### Source-qualified model reporting

`show models-reviews` and `show autopilot` retain the legacy `EffectiveValues` shape and canonical
digest. `EffectiveValuesScope` labels those values as checkout configuration, never live effective
routing. `ModelSettings.DesiredCheckout` identifies the policy path, checkout HEAD and current policy
byte digest; the latter distinguishes edited checkout bytes from the committed revision. Four task
rows separate CLI tier configuration, role effort, caller-owned context, direct native/VS Code bindings
and fallback aliases. Waza executor/judge remain explicitly direct.

The installed catalog documents the `-AdmittedSource` schema for the uncommon evidence path.
Routine inspection need not read it. `-AdmittedSource` is optional caller-supplied in-memory evidence, not another authority or saved
configuration. Its `Source`/full `Revision` accompany `Requests` with task, runtime, mode and matching
`SourceRevision`. The caller supplies model/tier, effort/context and fallback model **after** launcher
overrides; the reader does not duplicate launcher resolution or validate admission. Known settings
are labeled as requests, with supplied qualification status, never as live routed-model observations.
Missing admission or mode evidence, or mismatched source revisions, makes request values unknown.
Absent individual fields remain unknown; invalid tiers and contradictory request fields
throw. `DesiredCheckout.AppKickoffs` shows the canonical role-to-alias map and resolved App
kickoff settings, including the coordinator-only context override, separately from native task/VS
Code/Waza bindings. It stays unknown when the source policy lacks App routing and does not infer
a live App setting.
Historical App request tuples stay readable and are not rewritten. Unsupported selector and fallback
combinations remain invalid.
Equal bindings have no availability alternative. Effective model/tier, reasoning effort, context and
provider fallback remain explicitly unknown.

An optional caller `UIObservation` records a sourced UI selection; it establishes no runtime tier or
per-step effort. No installed-cache, UI or runtime discovery fills gaps. CLI request support, native
task direct retention, old admitted direct App requests and special high/default mode ownership are
disclosed, not rewritten from checkout policy. Known App incompatibility, rejection or reported
fallback stops dispatch without changed fields/model/runtime; silent host behavior stays unknown.
Installed consumers can display supplied request evidence without maintainer files;
checkout desired values remain unknown when that source is absent.

Evidence is show-only and excluded from the mutation-preview digest, preserving the existing writer
and its category-bounded stale-input guard. Tests use separately supplied admitted settings and
captured request fixtures, never paid/live model invocation.

Apply is category-bounded: it rechecks the preview digest before writing, then runs the model binding
synchronizer followed by its allowlist validator. A write, synchronization, or validation failure
throws a non-success error that explicitly states no rollback was attempted, retains the Git diff, and
provides the category's direct recovery command.

## Distribution

The plugin ships its skill, catalog, and local scripts through the ordinary manifest. Its
`stable` manifest state and Copilot CLI marketplace entry converge in this order:
`Sync-PluginScripts.ps1`, then `Build-Marketplace.ps1`. There is no project-local mirror.
The human-facing configuration guide links to the installed facade and direct subsystem owners; it
does not duplicate their configuration semantics. Native uninstall removes the plugin, not the
consumer's project files; each underlying canonical configuration owner remains usable.

## Constraints

- Generated marketplace, native bundles, plan/runtime state, workflows, and
  architecture lock promotion are never configuration targets.
- An installed consumer reports unavailable advanced maintainer categories instead of guessing source
  tools.
- `preview` is read-only and has no durable proposal state. Its digest lets a later mutation flow refuse
  changed canonical inputs.
