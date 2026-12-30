# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [Personal Wiki design](../../../design-notes/architecture/personal-wiki.design.md): selected vault, allowed source read, deduplication, overview projection, and separate work-intake limits.
- [Simplicity First](../../../design-notes/project/simplicity-first.design.md): extend the existing local capture and reader instead of adding a service or general policy engine.
- [Capture skill](../../../../plugins/personal-wiki/skills/pw-capture/SKILL.md) and [topic skill](../../../../plugins/personal-wiki/skills/pw-topic/SKILL.md): current filing, fallback, and explicit root creation behavior.
- [Native capture fixtures](../../../../tests/skalary/PersonalWiki.Tests.ps1) and [native overview fixtures](../../../../tests/skalary/PersonalWikiCanvas.Tests.ps1): reusable proof routes for the plan's new focused selectors.
