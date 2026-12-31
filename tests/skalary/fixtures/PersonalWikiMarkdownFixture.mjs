import assert from "node:assert/strict";
import { join } from "node:path";
import { test } from "node:test";
import { pathToFileURL } from "node:url";

const extension = join(process.argv[2], "com.github.copilot", "extensions", "wiki-overview");
const { renderWikiMarkdown } = await import(pathToFileURL(join(extension, "markdown.mjs")));
const { createWikiCanvas } = await import(pathToFileURL(join(extension, "provider.mjs")));

test("Markdown structure is rendered without activating captured HTML, links or images", () => {
    const html = renderWikiMarkdown(`# Sample note

## Details

**Bold**, *emphasis* and \`code\`.

- [x] Read
- [ ] Edit

> A quotation.

| Name | State |
| --- | --- |
| Note | Ready |

\`\`\`js
const text = "<img onerror=alert(1)>";
\`\`\`

<!-- hidden metadata -->

<script>alert(1)</script>

<img src="https://example.org/tracker" onerror="alert(1)">

<details><summary>More &amp; detail</summary>

Safe **content**.

</details>

[ordinary](https://example.org/not-active)

![external](https://example.org/tracker.png)

[Source](<https://example.org/note?view=full&amp;sort=recent>)
`);
    for (const tag of ["h3", "h4", "strong", "em", "code", "ul", "blockquote", "table", "details"]) {
        assert.match(html, new RegExp(`<${tag}(?:>| )`));
    }
    assert.match(html, /<input checked="" disabled="" type="checkbox">/);
    assert.match(html, /<input disabled="" type="checkbox">/);
    assert.match(html, /&lt;script&gt;/);
    assert.match(html, /&lt;img src=/);
    assert.doesNotMatch(html, /hidden metadata|<script\b|<img\b|<iframe\b|<[^>]+\son\w+=/i);
    assert.doesNotMatch(html, /href="https:\/\/example.org\/not-active"/);
    assert.equal([...html.matchAll(/<a\b/g)].length, 1);
    assert.match(html, /href="https:\/\/example.org\/note\?view=full&amp;sort=recent" target="_blank" rel="noopener noreferrer"/);
    for (const href of ["javascript:alert(1)", "file:///local.md", "https://user:pass@example.org", "../note.md"]) {
        assert.doesNotMatch(renderWikiMarkdown(`[Source](<${href}>)`), /<a\b/);
    }
    assert.doesNotMatch(renderWikiMarkdown('<details open ontoggle="alert(1)"><summary>Unsafe</summary>'), /<details\b/);
    assert.doesNotMatch(renderWikiMarkdown("[Source](https://example.org/guide)", { sourceLink: false }), /<a\b/);
});

test("Mermaid uses inert theme-specific SVG images, with visible source on invalid or oversized input", () => {
    const html = renderWikiMarkdown("```mermaid\nflowchart LR\nRead --> Zoom --> Reset\n```");
    const images = [...html.matchAll(/<img src="data:image\/svg\+xml;base64,([^"]+)"[^>]+class="mermaid-(light|dark)">/g)];
    assert.equal(images.length, 2);
    assert.notEqual(images[0][1], images[1][1]);
    for (const [, data] of images) assert.match(Buffer.from(data, "base64").toString("utf8"), /<svg\b/);
    assert.doesNotMatch(html, /<svg\b|<a\b|<script\b/);
    assert.match(html, /<details><summary>Mermaid source<\/summary>/);
    assert.match(renderWikiMarkdown("```mermaid\nflowchart LR\nA[Unclosed\n```"), /Could not render this diagram\. Showing Mermaid source/);
    assert.match(renderWikiMarkdown("```mermaid\n" + "x".repeat(12001) + "\n```"), /Diagram too large to preview\. Showing Mermaid source/);
});

test("Only selected browse documents receive provider-generated HTML; source text stays unchanged", async () => {
    const text = "# Source\n\n**Rendered note**\n\n```mermaid\nflowchart LR\nRead --> Reset\n```\n\n[Source](https://example.org/note)";
    const reads = [];
    const canvas = createWikiCanvas(definition => definition, async input => {
        reads.push(input);
        return { VaultKey: "fixture", Data: input.noteId ? { Document: {
            Text: text, Html: "<script>not trusted</script>",
            ...(input.noteId === "guide" ? { Locations: { Document: "inert original path", Attachments: [] } } : {}),
        } } : { Topics: [] } };
    });
    const context = { instanceId: "markdown-fixture", input: {} };
    const { url } = await canvas.open(context);
    try {
        const page = await fetch(url);
        const csp = page.headers.get("content-security-policy");
        assert.match(csp, /default-src 'none'/);
        assert.match(csp, /img-src data:/);
        async function browse(input) {
            const response = await fetch(new URL("request", url), {
                method: "POST", headers: { "content-type": "application/json", "x-skalary-wiki": "1" },
                body: JSON.stringify({ view: "browse", ...input }),
            });
            assert.equal(response.status, 200);
            return response.json();
        }
        assert.equal((await browse({})).Data.Document, undefined);
        const result = await browse({ topicId: "topic", noteId: "note" });
        assert.equal(result.Data.Document.Text, text);
        assert.match(result.Data.Document.Html, /<strong>Rendered note<\/strong>/);
        assert.match(result.Data.Document.Html, /class="mermaid-light"/);
        assert.doesNotMatch(result.Data.Document.Html, /<script\b/);
        assert.match(result.Data.Document.Html, /<a href="https:\/\/example.org\/note"/);
        const guide = await browse({ topicId: "topic", noteId: "guide" });
        assert.equal(guide.Data.Document.Text, text);
        assert.doesNotMatch(guide.Data.Document.Html, /<a\b/);
        assert.deepEqual(reads.map(input => input.view), ["browse", "browse", "browse"]);
        assert.equal((await fetch(new URL("local-file.md", url))).status, 404);
    } finally {
        await canvas.onClose(context);
    }
});
