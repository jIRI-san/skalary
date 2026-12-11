# Domain Model

## Terms and meanings

- **Skill:** a manifest-declared native SKILL.md entry; currently 16 in this checkout.
- **Useful tool:** a task-relevant capability with a concrete benefit, not a requirement to install it.
- **Declared:** requested/named in agent metadata, instructions or setup configuration.
- **Exposed:** the current host advertises the tool; this does not establish language/server readiness.
- **Permitted:** the operation falls within actual host access and operator authorization.
- **Demonstrated:** a specific observed call/task succeeded; scope is that source/host/task only.
- **Fallback:** an existing, permitted alternate approach with explicit limitations.

## Actors and boundaries

- Skills and thin agents recommend tools; App/CLI/VS Code own exposure and permissions.
- Skalary owns published instructions and its repository guidance/configuration.
- Klikety and QZ supply read-only task contexts, not implementation targets.
- Workers/containers have their own capabilities; parent access is not inherited evidence.

## Interfaces and ownership

- Task -> native skill instructions -> exposed/permitted tool or an existing fallback.
- Setup question -> existing host/plugin owner; no new configuration API or permission authority.

## Invariants

- Preserve required workflow helpers, read-only roles and human gates.
- Configuration and instructions do not grant access or prove execution.
- Keep secrets and personal host settings outside repository artifacts.
