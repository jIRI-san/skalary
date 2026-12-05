---
description: Historical repo-local plugin manager and its retirement boundary.
globs: []
---

# Plugin manager (retired)

The old manager installed files into a consumer's `.github/` directory and tracked them with
receipts. It is no longer distributed. The Podman cutover did not migrate existing consumers,
remove their files, change personal Copilot settings or qualify automatic App kickoff.

For new installations use the [native marketplace instructions](../../../README.md#install-from-the-native-marketplace).
The [native distribution note](plugin-registry.design.md) covers publisher-side generation.
The former development mirror is also removed; native plugins are the only runtime payload.
