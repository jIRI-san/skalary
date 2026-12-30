import assert from "node:assert/strict";
import { cp, readFile, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { pathToFileURL } from "node:url";
import { setTimeout } from "node:timers/promises";
import { runInNewContext } from "node:vm";

const [mode, packageRoot, sdkRoot, fixtureFile] = process.argv.slice(2);
const fixture = JSON.parse(await readFile(fixtureFile, "utf8"));
assert.equal(process.env.COPILOT_HOME, fixture.Home);
const manifest = JSON.parse(await readFile(join(packageRoot, "plugin.json"), "utf8"));
const extensionRoot = join(packageRoot, manifest.extensions, "wiki-overview");
const { createCanvas } = await import(pathToFileURL(join(sdkRoot, "extension.js")));
const { createWikiCanvas, readWikiOverview } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
const canvas = createWikiCanvas(createCanvas, (input, zone) =>
    readWikiOverview(input, zone, "2025-11-06T16:30:00Z"));
const manifestCanvas = JSON.parse(await readFile(join(extensionRoot, "extension.json"), "utf8")).canvases[0];
assert.deepEqual(JSON.parse(JSON.stringify(canvas.declaration)), manifestCanvas);
const personalView = mode === "browse" || mode === "tree";
const context = { instanceId: "wiki-fixture", input: {
    timeZone: "UTC", ...(personalView ? {} : { workVaultKey: fixture.WorkKey }),
} };

let url;
async function open() {
    const result = await canvas.open(context);
    assert.equal(result.title, "Wiki Overview");
    assert.equal(new URL(result.url).hostname, "127.0.0.1");
    assert.equal((await canvas.open(context)).url, result.url);
    url = result.url;
}

async function post(body, expected = 200) {
    const response = await fetch(new URL("request", url), {
        method: "POST", headers: { "content-type": "application/json", "x-skalary-wiki": "1" },
        body: JSON.stringify(body),
    });
    const result = await response.json();
    assert.equal(response.status, expected, JSON.stringify(result));
    return result;
}

function command(vaultKey, row, decision, topicId) {
    return { view: "decide", vaultKey, recordId: row.Id, revision: row.Revision, decision, ...(topicId ? { topicId } : {}) };
}

async function browserFixture() {
    const page = await fetch(url);
    assert.match(page.headers.get("content-security-policy"), /default-src 'none'.*script-src 'self'.*connect-src 'self'/);
    const html = await page.text();
    assert.match(html, /<script src="client.js" defer>/);
    assert.match(html, /<nav class="tabs" aria-label="Overview views">/);
    assert.match(html, /<\/nav>\s*<button type="button" id="refresh">/);
    assert.match(html, /prefers-reduced-motion: reduce/);
    const client = await (await fetch(new URL("client.js", url))).text();
    let focused;
    function element(tag, view) {
        return {
            tag, children: [], dataset: { view }, textContent: "", inert: false, attributes: {}, listeners: {},
            append(child) { this.children.push(child); },
            replaceChildren() { this.children = []; },
            focus() { assert.equal(content.inert, false); focused = this; },
            setAttribute(key, value) { this.attributes[key] = value; },
            addEventListener(event, callback) { this.listeners[event] = callback; },
            set innerHTML(_) { throw new Error("Source content was sent to an HTML sink"); },
        };
    }
    const content = element("main");
    const elements = { "#content": content, "#status": element("p"), "#scope": element("p"), "#refresh": element("button") };
    const tabs = [...html.matchAll(/<button type="button" data-view="([^"]+)">/g)]
        .map(([, name]) => element("button", name));
    let failNext = false;
    const assertBusy = value => {
        assert.equal(content.attributes["aria-busy"], String(value));
        assert.equal(elements["#status"].dataset.loading, String(value));
        assert.equal(elements["#refresh"].disabled, value);
        assert.ok(tabs.every(tab => tab.disabled === value));
    };
    runInNewContext(client, {
        document: { querySelector: key => elements[key], querySelectorAll: () => tabs, createElement: element },
        fetch: (path, options) => {
            assert.equal(path, "request");
            assertBusy(true);
            if (failNext) { failNext = false; throw new Error("Fixture transport failure"); }
            return fetch(new URL(path, url), options);
        },
    });
    assertBusy(true);
    for (let i = 0; i < 200 && content.inert; i++) await setTimeout(25);
    assert.equal(content.inert, false, "The fixture page did not finish loading");
    assertBusy(false);
    assert.equal(elements["#status"].textContent, "");
    const nodes = entry => [entry, ...entry.children.flatMap(nodes)];
    const click = label => nodes(content).find(entry => entry.tag === "button" && entry.textContent === label).listeners.click();
    const topicList = () => nodes(content).find(entry => entry.className === "wiki-topics");
    const reader = () => nodes(content).find(entry => entry.className === "wiki-reader");
    const readerHeading = () => reader().children.find(entry => entry.tag === "h2");
    const rootTitles = () => topicList().children.filter(entry => entry.tag === "article")
        .map(card => card.children[0].children[0].textContent);
    const assertTopics = () => assert.deepEqual(rootTitles(), ["Coastal water", "Separate topic"]);
    const browseSelection = () => nodes(content).find(entry => entry.tag === "nav" && entry.className === "tabs")
        .children.filter(entry => entry.attributes["aria-pressed"] === "true").map(entry => entry.textContent);
    assert.deepEqual(browseSelection(), ["All topics"]);
    if (mode === "tree") {
        const toggle = label => nodes(topicList()).find(entry => entry.attributes["aria-label"] === `Subtopics of ${label}`);
        const topicTitles = () => nodes(topicList()).filter(entry => entry.className === "topic-open").map(entry => entry.textContent);
        assert.deepEqual(rootTitles(), ["Atlas", "Borealis", "Cygnus"]);
        assert.deepEqual(topicTitles(), rootTitles());
        assert.equal(toggle("Atlas").attributes["aria-expanded"], "false");
        toggle("Atlas").listeners.click();
        assert.equal(toggle("Atlas").attributes["aria-expanded"], "true");
        assert.equal(toggle("Borealis").attributes["aria-expanded"], "false");
        toggle("API").listeners.click();
        toggle("Authentication").listeners.click();
        assert.deepEqual(topicTitles(), ["Atlas", "API", "Authentication", "Tokens", "Borealis", "Cygnus"]);

        await click("Tokens");
        assert.equal(readerHeading().textContent, "Tokens");
        assert.deepEqual(nodes(reader()).filter(entry => entry.className === "wiki-notes")[0].children
            .map(row => row.children[0].textContent), ["example.org"]);
        await click("example.org");
        assert.equal(focused, readerHeading());
        assert.equal(nodes(reader()).find(entry => entry.className === "muted wiki-breadcrumb").textContent,
            "Atlas / API / Authentication / Tokens");
        assert.match(nodes(reader()).find(entry => entry.tag === "pre").textContent, /Atlas reference/);
        await click("\u2190 Back to notes");
        assert.equal(readerHeading().textContent, "Tokens");
        await click("\u2190 Back to topics");
        assert.equal(focused, topicList().children[0]);
        toggle("Atlas").listeners.click();
        assert.deepEqual(topicTitles(), rootTitles());
        await click("Inbox");
        await click("example.com");
        assert.match(nodes(reader()).find(entry => entry.tag === "pre").textContent, /Unfiled reference/);
        return;
    }
    assertTopics();
    const [title, description] = topicList().children.find(entry => entry.tag === "article").children;
    assert.equal(title.tag, "h3");
    assert.equal(description.tag, "p");
    assert.equal(description.textContent, "<em>personal-only</em>");
    await click("Coastal water");
    assertTopics();
    assert.equal(nodes(topicList()).find(entry => entry.textContent === "Coastal water" && entry.tag === "button")
        .attributes["aria-current"], "true");
    assert.equal(readerHeading().textContent, "Coastal water");
    assert.equal(focused, readerHeading());
    await click("example.org");
    assert.equal(focused, readerHeading());
    assert.match(nodes(reader()).find(entry => entry.tag === "pre").textContent, /<em>Source markup remains text\.<\/em>/);
    assert.ok(nodes(content).every(entry => !["a", "img", "em"].includes(entry.tag)));
    assert.deepEqual(browseSelection(), ["All topics"], "Topic details remain under All topics");
    await click("\u2190 Back to notes");
    assert.equal(readerHeading().textContent, "Coastal water");
    assert.ok(nodes(reader()).some(entry => entry.tag === "button" && entry.textContent === "example.org"));
    assert.ok(!nodes(reader()).some(entry => entry.tag === "pre"));
    await click("\u2190 Back to topics");
    assertTopics();
    assert.equal(focused, topicList().children[0]);
    await click("Inbox");
    assert.deepEqual(browseSelection(), ["Inbox"]);
    await click("example.org");
    await click("\u2190 Back to notes");
    assert.equal(readerHeading().textContent, "Inbox");
    assert.deepEqual(browseSelection(), ["Inbox"]);
    await click("All topics");
    assert.deepEqual(browseSelection(), ["All topics"]);
    assert.ok(nodes(content).some(entry => entry.tag === "button" && entry.textContent === "Coastal water"));
    const tasksTab = tabs.find(tab => tab.dataset.view === "tasks");
    await tasksTab.listeners.click();
    assertBusy(false);
    assert.equal(tasksTab.attributes["aria-pressed"], "true");
    const texts = tag => nodes(content).filter(entry => entry.tag === tag).map(entry => entry.textContent);
    assert.deepEqual(texts("li"), ["Overdue sample (2025-11-05)", "Today sample (2025-11-06)", "Undated sample"]);
    assert.match(texts("p").join("\n"), /generated at 2025-11-06T08:00:00\.0000000-08:00/);
    await click("Week");
    assert.equal(nodes(content).find(entry => entry.className === "controls tabs").children[1].attributes["aria-pressed"], "true");
    assert.deepEqual(texts("li"), ["Overdue sample (2025-11-05)", "Today sample (2025-11-06)",
        "Friday sample (2025-11-07)", "Undated sample"]);
    failNext = true;
    await elements["#refresh"].listeners.click();
    assertBusy(false);
    assert.match(elements["#status"].textContent, /Fixture transport failure/);
    await elements["#refresh"].listeners.click();
    assertBusy(false);
    assert.equal(elements["#status"].textContent, "");
}

await open();
try {
    if (mode === "tree") {
        const browse = await post({ view: "browse" });
        assert.equal(browse.Scope, "Personal");
        assert.deepEqual(browse.Data.Topics.filter(row => row.ParentId === null).map(row => row.Title), ["Atlas", "Borealis", "Cygnus"]);
        const cross = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.AtlasTopicId,
            noteId: fixture.BorealisNoteId }, 503);
        assert.match(cross.error, /not in the selected topic/);
        await browserFixture();
    } else if (mode === "browse") {
        const browse = await post({ view: "browse" });
        assert.equal(browse.Scope, "Personal");
        assert.deepEqual(browse.Data.Topics.map(row => row.Title), ["Coastal water", "Separate topic"]);
        const other = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.OtherTopicId });
        const topic = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.TopicId });
        assert.equal(topic.Data.Notes.length, 1);
        assert.notEqual(topic.Data.Notes[0].Id, other.Data.Notes[0].Id);
        await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.TopicId, noteId: other.Data.Notes[0].Id }, 503);
        await post({ view: "browse", vaultKey: browse.VaultKey, topicId: "../work" }, 503);
        assert.equal((await post({ view: "browse", vaultKey: browse.VaultKey, topicId: "inbox" })).Data.Notes.length, 1);
        await post({ view: "review", workVaultKey: fixture.WorkKey }, 400);
        await post({ view: "review" }, 503);
        await browserFixture();

        const briefFile = join(fixture.Personal, "briefs", "2025-11-06.md");
        const good = await readFile(briefFile, "utf8");
        await writeFile(briefFile, good.replace("Generated at:", "Damaged:"));
        let response = await post({ view: "tasks" });
        assert.equal(response.Data.Brief.Status, "unavailable");
        assert.equal(response.Data.Brief.GeneratedAt, undefined);
        const { rename } = await import("node:fs/promises");
        await rename(briefFile, `${briefFile}.fixture`);
        response = await post({ view: "tasks" });
        assert.equal(response.Data.Brief.Status, "missing");
    } else if (mode === "filed") {
        const wiki = await post({ view: "browse" });
        const topic = await post({ view: "browse", topicId: fixture.WorkTopicId, vaultKey: wiki.VaultKey });
        assert.equal(topic.Data.Notes[0].Kind, "meeting");
        const note = await post({ view: "browse", topicId: fixture.WorkTopicId,
            noteId: topic.Data.Notes[0].Id, vaultKey: wiki.VaultKey });
        assert.match(note.Data.Document.Text, /\[Source\]/);
        const review = await post({ view: "review" });
        assert.ok(!review.Data.Rows.some(row => row.Id === fixture.ConfirmedId));
    } else {
        const review = await post({ view: "review" });
        assert.equal(review.Scope, "Work");
        assert.deepEqual(review.Data.Topics.map(row => row.Id), [fixture.WorkTopicId]);
        const row = id => review.Data.Rows.find(candidate => candidate.Id === id);
        const select = command(review.VaultKey, row(fixture.UncertainId), "select");
        const dismiss = command(review.VaultKey, row(fixture.DeniedId), "dismiss");
        const topic = command(review.VaultKey, row(fixture.ConfirmedId), "topic", fixture.WorkTopicId);
        assert.equal(row(fixture.UncertainId).CanSelect, true);
        assert.equal(row(fixture.DeniedId).CanSelect, false);
        assert.equal(row(fixture.ConfirmedId).CanChooseTopic, true);
        assert.ok(!JSON.stringify(review).includes("FIXTURE-BODY-MUST-NOT-BE-PERSISTED"));
        if (mode === "decide") {
            const denied = await post(command(review.VaultKey, row(fixture.DeniedId), "select"), 409);
            assert.match(denied.error, /available artifact/);
            const cross = await post({ ...select, vaultKey: "0".repeat(64) }, 409);
            assert.match(cross.error, /selected wiki changed/);
            for (const body of [select, dismiss, topic]) assert.equal((await post(body)).Data.Status, "saved");
            const previousUrl = url;
            await canvas.onClose(context);
            await assert.rejects(fetch(previousUrl));
            const rehydrated = await canvas.open({ ...context, reason: "rehydrate" });
            url = rehydrated.url;
            const rows = (await post({ view: "review" })).Data.Rows;
            assert.equal(rows.find(candidate => candidate.Id === fixture.UncertainId).Disposition, "selected");
            assert.equal(rows.find(candidate => candidate.Id === fixture.DeniedId).Disposition, "dismissed");
            assert.equal(rows.find(candidate => candidate.Id === fixture.ConfirmedId).TopicId, fixture.WorkTopicId);
        } else {
            const reviewPath = join(fixture.Work, "meeting-review.json");
            const original = JSON.parse(await readFile(reviewPath, "utf8"));
            original[fixture.UncertainId].evidenceRevision = "f".repeat(64);
            const changed = JSON.stringify(original);
            await writeFile(reviewPath, changed);
            const stale = await post(select, 409);
            assert.match(stale.error, /meeting review changed/);
            assert.equal(await readFile(reviewPath, "utf8"), changed);
            const latest = (await post({ view: "review" })).Data.Rows.find(candidate => candidate.Id === fixture.UncertainId);
            const currentSelect = command(review.VaultKey, latest, "select");
            const other = join(dirname(fixture.Work), "switched");
            await cp(fixture.Work, other, { recursive: true });
            const settings = join(fixture.Home, "skalary-personal-wiki.json");
            const settingsBytes = await readFile(settings, "utf8");
            await writeFile(settings, JSON.stringify({ ...JSON.parse(settingsBytes), workRoot: other }));
            const switched = await post(currentSelect, 409);
            assert.match(switched.error, /approved work vault changed/);
            assert.equal(await readFile(join(other, "meeting-review.json"), "utf8"), changed);
            await writeFile(settings, settingsBytes);
            await writeFile(join(fixture.Work, ".work-wiki"), `${"e".repeat(32)}\n`);
            const replaced = await post(currentSelect, 409);
            assert.match(replaced.error, /identity changed/);
            assert.equal(await readFile(reviewPath, "utf8"), changed);
            const offRoute = await fetch(new URL("/request", url), {
                method: "POST", headers: { "content-type": "application/json", "x-skalary-wiki": "1" },
                body: JSON.stringify(currentSelect),
            });
            assert.equal(offRoute.status, 404);
        }
    }
} finally {
    await canvas.onClose(context);
}
