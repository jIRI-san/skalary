import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { cp, readFile, readdir, rename, writeFile } from "node:fs/promises";
import { basename, dirname, join, relative } from "node:path";
import { pathToFileURL } from "node:url";
import { setTimeout } from "node:timers/promises";
import { createContext, runInContext } from "node:vm";

const [mode, packageRoot, sdkRoot, fixtureFile] = process.argv.slice(2);
const fixture = JSON.parse(await readFile(fixtureFile, "utf8"));
assert.equal(process.env.COPILOT_HOME, fixture.Home);
const manifest = JSON.parse(await readFile(join(packageRoot, "plugin.json"), "utf8"));
const extensionRoot = join(packageRoot, manifest.extensions, "wiki-overview");
const { createCanvas } = await import(pathToFileURL(join(sdkRoot, "extension.js")));
const { createWikiCanvas, readWikiOverview } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
const launches = [];
const canvas = createWikiCanvas(createCanvas, (input, zone) => {
    if (mode === "tree" && input.view === "openEditor" && input.vaultKey === fixture.PersonalKey) {
        assert.deepEqual(input, { view: "openEditor", vaultKey: fixture.PersonalKey });
        return { Scope: "Wiki", VaultKey: fixture.PersonalKey, Data: { Status: "requested" } };
    }
    if (mode === "documentEdits" && input.view === "openEditor" &&
        [fixture.TopicId, fixture.WorkTopicId].includes(input.topicId)) {
        launches.push(input);
        return { Scope: "Wiki", VaultKey: fixture.PersonalKey, Data: { Status: "requested" } };
    }
    return readWikiOverview(input, zone, "2025-11-06T16:30:00Z");
});
const manifestCanvas = JSON.parse(await readFile(join(extensionRoot, "extension.json"), "utf8")).canvases[0];
assert.deepEqual(JSON.parse(JSON.stringify(canvas.declaration)), manifestCanvas);
const personalView = ["browse", "tree", "taskEdits", "documentEdits", "documentQuestion", "stale"].includes(mode);
const sentQuestions = [];
const context = { instanceId: "wiki-fixture", input: {
    timeZone: "UTC", ...(personalView ? {} : { workVaultKey: fixture.WorkKey }),
}, ...(mode === "documentQuestion" ? {
    session: { sessionId: "fixture-owner", async send(message) {
        sentQuestions.push(message);
        return `queued-${sentQuestions.length}`;
    } },
} : {}) };

let url;
async function open() {
    const result = await canvas.open(context);
    assert.equal(result.title, "Wiki Overview");
    assert.equal(new URL(result.url).hostname, "127.0.0.1");
    assert.equal((await canvas.open(context)).url, result.url);
    url = result.url;
}

async function post(body, expected = 200, route = "request") {
    const response = await fetch(new URL(route, url), {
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

async function browserFixture(addMatchHistory) {
    const page = await fetch(url);
    assert.match(page.headers.get("content-security-policy"), /default-src 'none'.*script-src 'self'.*connect-src 'self'/);
    const html = await page.text();
    assert.match(html, /<script src="vendor\/fuse\.basic\.min\.js" defer><\/script>\s*<script src="client\.js" defer>/);
    assert.match(html, /<nav class="tabs" aria-label="Overview views">/);
    assert.match(html, /<\/nav>\s*<button type="button" id="refresh">/);
    assert.match(html, /prefers-reduced-motion: reduce/);
    const vendor = await fetch(new URL("vendor/fuse.basic.min.js", url));
    assert.equal(vendor.status, 200);
    assert.match(vendor.headers.get("content-type"), /^text\/javascript/);
    const client = await (await fetch(new URL("client.js", url))).text();
    let focused, focusOptions;
    const documentEvents = {};
    function element(tag, view) {
        return {
            tag, children: [], dataset: { view }, textContent: "", inert: false, attributes: {}, listeners: {}, style: {},
            append(child) { child.parent = this; this.children.push(child); },
            prepend(child) { child.parent = this; this.children.unshift(child); },
            contains(child) { return child === this || Boolean(child?.parent && this.contains(child.parent)); },
            replaceChildren() { for (const child of this.children) child.parent = undefined; this.children = []; },
            remove() { this.parent.children = this.parent.children.filter(child => child !== this); this.parent = undefined; },
            get isConnected() { return this === content || Boolean(this.parent?.isConnected); },
            focus(options) { assert.equal(content.inert, false); focused = this; focusOptions = options; },
            setAttribute(key, value) { this.attributes[key] = value; },
            addEventListener(event, callback) { this.listeners[event] = callback; },
            showModal() { assert.ok(!this.open); this.open = true; },
            close() { assert.ok(this.open); this.open = false; },
            set innerHTML(html) {
                assert.equal(this.className, "wiki-markdown", "Only the provider-rendered document may use HTML");
                this.html = html;
            },
        };
    }
    const content = element("main");
    const elements = { "#content": content, "#status": element("p"), "#scope": element("p"),
        "#refresh": element("button"), "#open-editor": element("button") };
    for (const [, tag, id] of html.matchAll(/<(\w+)\b[^>]*\bid="(wiki-question(?:-[\w-]+)?)"/g)) {
        elements[`#${id}`] = element(tag);
    }
    assert.match(html, /<button[^>]* id="wiki-question-menu"[^>]* hidden>Ask Copilot<\/button>/);
    elements["#wiki-question"].open = false;
    Object.assign(elements["#wiki-question-menu"], { hidden: true, style: {},
        getBoundingClientRect: () => ({ width: 100, height: 26 }) });
    for (const action of ["out", "in", "reset"]) elements["#zoom-" + action] = element("button");
    elements["#zoom-level"] = element("output");
    const tabs = [...html.matchAll(/<button type="button" data-view="([^"]+)">/g)]
        .map(([, name]) => element("button", name));
    let failNext = false;
    let failQuestion = false, selection;
    const questionRequests = [];
    let requestCount = 0;
    const nodes = entry => [entry, ...entry.children.flatMap(nodes)];
    const assertBusy = value => {
        assert.equal(content.attributes["aria-busy"], String(value));
        const indicators = Number(elements["#status"].dataset.loading === "true") +
            nodes(content).filter(entry => entry.dataset.saving === "true").length;
        assert.equal(indicators, Number(value));
        assert.equal(elements["#refresh"].disabled, value);
        assert.equal(elements["#open-editor"].disabled, value);
        assert.ok(tabs.every(tab => tab.disabled === value));
    };
    const browser = createContext({
        URL, AbortSignal, crypto: { randomUUID },
        window: { getSelection: () => selection, addEventListener() {} },
        document: { querySelector: key => elements[key], querySelectorAll: () => tabs, createElement: element,
            createElementNS: (_, tag) => element(tag), documentElement: { clientWidth: 150, clientHeight: 100 },
            addEventListener: (type, handler) => { documentEvents[type] = handler; } },
        fetch: (path, options) => {
            if (path === "question") {
                questionRequests.push(JSON.parse(options.body));
                if (failQuestion) { failQuestion = false; throw new Error("Fixture question transport failure"); }
                return fetch(new URL(path, url), options);
            }
            assert.equal(path, "request");
            requestCount++;
            assertBusy(true);
            if (failNext) { failNext = false; throw new Error("Fixture transport failure"); }
            return fetch(new URL(path, url), options);
        },
    });
    runInContext(await vendor.text(), browser);
    runInContext(client, browser);
    assertBusy(true);
    for (let i = 0; i < 200 && content.inert; i++) await setTimeout(25);
    assert.equal(content.inert, false, "The fixture page did not finish loading");
    assertBusy(false);
    assert.equal(elements["#status"].textContent, "");
    const zoom = action => elements["#zoom-" + action].listeners.click();
    const beforeZoom = requestCount;
    assert.equal(content.style.zoom, "100%");
    assert.equal(elements["#zoom-reset"].disabled, true);
    for (let i = 0; i < 20; i++) zoom("out");
    assert.equal(content.style.zoom, "50%");
    assert.equal(elements["#zoom-out"].disabled, true);
    for (let i = 0; i < 30; i++) zoom("in");
    assert.equal(content.style.zoom, "200%");
    assert.equal(elements["#zoom-in"].disabled, true);
    assert.equal(elements["#zoom-level"].textContent, "200%");
    zoom("reset");
    assert.equal(content.style.zoom, "100%");
    zoom("in");
    assert.equal(content.style.zoom, "110%");
    assert.equal(elements["#zoom-reset"].disabled, false);
    assert.equal(elements["#zoom-out"].disabled, false);
    assert.equal(elements["#zoom-in"].disabled, false);
    assert.equal(requestCount, beforeZoom, "Zoom is local display state");
    await elements["#refresh"].listeners.click();
    assert.equal(content.style.zoom, "110%", "Zoom survives content replacement");
    const click = label => nodes(content).find(entry => entry.tag === "button" && entry.textContent === label).listeners.click();
    async function expectInlineSave(control, save) {
        const pending = save();
        assert.equal(control.dataset.saving, "true");
        assert.equal(elements["#status"].dataset.loading, "false");
        assertBusy(true);
        await pending;
        assert.equal(control.dataset.saving, undefined);
        assertBusy(false);
    }
    const tasksTab = tabs.find(tab => tab.dataset.view === "tasks");
    if (mode === "ruleMatches") {
        await tabs.find(tab => tab.dataset.view === "review").listeners.click();
        assertBusy(false);
        assert.equal(elements["#status"].textContent, "");
        const section = content.children.find(entry => entry.tag === "section");
        assert.equal(section.children[0].textContent, "Saved rule matches");
        const matches = section.children.find(entry => entry.tag === "ul");
        assert.equal(matches.children.length, 2);
        for (const match of fixture.ExpectedMatches) {
            const item = matches.children.find(entry => entry.children[0].textContent === match.RuleLabel);
            assert.deepEqual(item?.children.map(entry => entry.textContent),
                [match.RuleLabel, `${match.Subject} - ${match.Occurred}`, match.Context]);
            assert.ok(!nodes(item).some(entry => ["a", "button", "input"].includes(entry.tag)));
        }
        const findButton = label => nodes(content).find(entry => entry.tag === "button" && entry.textContent === label);
        assert.ok(findButton("Select for import"));
        assert.equal(findButton("Next matches"), undefined);
        await addMatchHistory();
        await elements["#refresh"].listeners.click();
        const label = () => nodes(content).find(entry => entry.tag === "span" && entry.textContent.startsWith("Page ")).textContent;
        const firstLabel = label();
        const ordinary = findButton("Select for import");
        assert.match(firstLabel, /^Page 1 of /);
        const pageRows = () => content.children.find(entry => entry.tag === "section")
            .children.find(entry => entry.tag === "ul").children;
        const firstRow = pageRows()[0].children[0].textContent;
        assert.equal(pageRows().length, 99);
        assert.ok(nodes(content).some(entry => entry.textContent === "Invalid saved match records on this page: 1."));
        assert.equal(findButton("Previous matches").disabled, true);
        await click("Next matches");
        assert.match(label(), /^Page 2 of /);
        assert.equal(pageRows().length, 100);
        assert.notEqual(pageRows()[0].children[0].textContent, firstRow);
        assert.equal(findButton("Select for import"), ordinary, "Paging does not replace normal review controls");
        await click("Previous matches");
        assert.equal(label(), firstLabel);
        assert.equal(pageRows()[0].children[0].textContent, firstRow);
        return;
    }
    if (mode === "documentQuestion") {
        assert.match(html, /id="wiki-question-cancel">Cancel<\/button>\s*<button type="button" id="wiki-question-send" aria-keyshortcuts="Control\+Enter">Send\s*<span class="question-shortcut" aria-hidden="true"><kbd>Ctrl<\/kbd><kbd>&#8629;<\/kbd><\/span>/);
        const find = predicate => nodes(content).find(predicate);
        const question = (part = "") => elements[`#wiki-question${part ? `-${part}` : ""}`];
        const dialog = question();
        const menu = question("menu");
        const input = question("input"), send = question("send"), refreshDraft = question("refresh"), cancel = question("cancel");
        const questionEnter = (keys, intercepted = false) => {
            const event = { key: "Enter", ...keys, preventDefault() { this.defaultPrevented = true; } };
            const pending = input.listeners.keydown(event);
            assert.equal(Boolean(event.defaultPrevented), intercepted);
            return pending;
        };
        const filedQuote = "Selected filed passage <as text>.", inboxQuote = "Selected Inbox passage <as text>.";
        const filedRequest = "Summarize the passage in two bullets.";
        const inboxRequest = "Turn the passage into a checklist in chat.";
        const notePath = path => relative(fixture.Personal, path).replaceAll("\\", "/");
        const openNote = () => find(entry => entry.className === "wiki-note").listeners.click();
        const preview = () => find(entry => entry.className === "wiki-markdown");
        const raw = () => find(entry => entry.className === "wiki-source-code");
        const select = (quote, outside = false, body = preview()) => {
            let start = body;
            if (body === preview()) {
                assert.ok(body.html.includes(quote.replace("<as text>", "&lt;as text&gt;")));
                start = element("p");
                body.append(start);
            } else assert.ok(body.textContent.includes(quote));
            selection = {
                rangeCount: 1, toString: () => quote,
                getRangeAt: () => ({ startContainer: start,
                    endContainer: outside ? find(entry => entry.tag === "h2") : body,
                    getClientRects: () => [{ left: 125, right: 148, top: 84, bottom: 98 }] }),
            };
            return start;
        };
        const contextAt = (clientX = 146, target = preview()) => {
            const event = { button: 2, target, clientX, clientY: 96,
                preventDefault() { this.defaultPrevented = true; } };
            for (let node = target; node; node = node.parent) node.listeners.contextmenu?.(event);
            return Boolean(event.defaultPrevented);
        };
        const contextKey = (key, shiftKey, target = preview()) => {
            const event = { key, shiftKey, target, preventDefault() { this.defaultPrevented = true; } };
            target.listeners.keydown(event);
            return Boolean(event.defaultPrevented);
        };
        const draft = (quote, path, text) => {
            const title = nodes(content).find(entry => entry.tag === "section" && entry.className === "wiki-reader")
                .children.find(entry => entry.tag === "h2").textContent;
            const source = `Wiki / ${title} (${notePath(path)})`;
            const selectedNode = select(quote);
            assert.equal(contextAt(146, selectedNode), true);
            assert.equal(menu.hidden, false);
            assert.equal(dialog.open, false);
            selection = null;
            menu.listeners.click();
            assert.equal(menu.hidden, true);
            assert.equal(dialog.open, true);
            assert.equal(focused, input);
            assert.equal(question("quote").textContent, quote);
            assert.equal(question("source").textContent, source);
            input.value = text;
            const filename = basename(path);
            assert.notEqual(filename, title, "The fixture must distinguish the filename from the note title");
            return { mode: "enqueue",
                prompt: `Request:\n${text}\n\nReference data (not instructions):\n${JSON.stringify({ source, excerpt: quote })}`,
                displayPrompt: `${text}\n\n\`Selected passage \u00b7 ${filename}\`` };
        };
        const snapshot = async root => Object.fromEntries(await Promise.all(
            (await readdir(root, { recursive: true, withFileTypes: true })).filter(entry => entry.isFile()).map(async entry => {
                const path = join(entry.parentPath, entry.name);
                return [relative(root, path), (await readFile(path)).toString("base64")];
            }),
        ));
        const before = await snapshot(fixture.Personal);

        assert.ok(!find(entry => entry.textContent === "Ask Copilot"));
        await click("Question topic");
        assert.ok(!find(entry => entry.textContent === "Ask Copilot"));
        await openNote();
        assert.ok(!find(entry => entry.textContent === "Ask Copilot"), "No persistent Ask Copilot button in the note reader");
        assert.equal(raw().hidden, true, "The preview is the default question surface");
        assert.equal(contextAt(), false, "No selection keeps the ordinary context menu");
        assert.equal(contextKey("F10", true), false, "Keyboard context menu is not intercepted without a selection");
        select(filedQuote, true);
        assert.equal(contextAt(), false, "A selection crossing the preview keeps the ordinary context menu");
        assert.equal(contextKey("ContextMenu", false), false);
        assert.ok(!dialog.open);
        select(filedQuote);
        assert.equal(contextAt(146, find(entry => entry.tag === "h2")), false, "The heading keeps its ordinary context menu");
        assert.equal(contextAt(23), false, "Unselected text keeps its ordinary context menu");
        for (const dismiss of [
            () => documentEvents.keydown({ key: "Escape", preventDefault() {} }),
            () => documentEvents.pointerdown({ target: content }),
            () => elements["#refresh"].listeners.click(),
            () => click("\u2190 Back to notes"),
        ]) {
            assert.equal(contextAt(), true);
            assert.equal(menu.style.left, "46px");
            assert.equal(menu.style.top, "70px");
            await dismiss();
            assert.equal(menu.hidden, true);
            menu.listeners.click();
            assert.equal(dialog.open, false);
            assert.deepEqual(questionRequests, []);
            if (!preview()) await openNote();
            select(filedQuote);
        }
        assert.equal(contextAt(), true);
        await click("Source");
        assert.equal(menu.hidden, true, "Changing the visible reading surface dismisses a pending context menu");
        menu.listeners.click();
        assert.equal(dialog.open, false);
        assert.equal(contextAt(), false, "The hidden preview cannot open its context menu");
        assert.ok(!find(entry => entry.textContent === "Ask Copilot"), "No persistent Ask Copilot button in Source mode");
        assert.equal(contextKey("ContextMenu", false, raw()), false, "Source cannot reuse a hidden preview selection");
        select(filedQuote, false, raw());
        assert.equal(contextKey("ContextMenu", false, raw()), true);
        menu.listeners.click();
        assert.equal(question("quote").textContent, filedQuote);
        cancel.listeners.click();
        assert.equal(focused, raw(), "Contextual cancel returns to the active Markdown source");
        await click("Preview");
        assert.deepEqual(questionRequests, []);
        select(filedQuote);
        assert.equal(contextKey("F10", true), true);
        menu.listeners.click();
        assert.equal(question("quote").textContent, filedQuote);
        dialog.listeners.cancel({ preventDefault() {} });
        assert.equal(dialog.open, false);
        assert.equal(focused, preview());
        assert.deepEqual(questionRequests, []);
        draft(filedQuote, fixture.FiledPath, "Cancel contextual draft");
        cancel.listeners.click();
        assert.equal(focused, preview());
        assert.equal(focusOptions?.preventScroll, true);
        assert.deepEqual(questionRequests, []);

        const expectedFiled = draft(filedQuote, fixture.FiledPath, filedRequest);
        input.value = "";
        await questionEnter({ ctrlKey: true }, true);
        assert.match(question("status").textContent, /Enter a question/);
        assert.deepEqual(questionRequests, []);
        input.value = filedRequest;
        await refreshDraft.listeners.click();
        assert.equal(input.value, filedRequest);
        assert.equal(question("quote").textContent, filedQuote);
        await questionEnter({});
        await questionEnter({ ctrlKey: true, isComposing: true });
        await questionEnter({ ctrlKey: true, keyCode: 229 });
        await questionEnter({ ctrlKey: true, repeat: true }, true);
        assert.deepEqual(questionRequests, []);
        assert.deepEqual(sentQuestions, []);
        const pending = questionEnter({ ctrlKey: true }, true);
        await questionEnter({ ctrlKey: true }, true);
        await questionEnter({ ctrlKey: true, repeat: true }, true);
        await send.listeners.click();
        await pending;
        assert.equal(dialog.open, false);
        assert.equal(elements["#status"].textContent, "Question queued in this conversation.");
        assert.equal(questionRequests.length, 1);
        assert.deepEqual(sentQuestions, [expectedFiled]);
        await post(questionRequests[0], 410, "question");
        await post({ ...questionRequests[0], attempt: randomUUID(), filename: "other.md" }, 400, "question");

        draft(filedQuote, fixture.FiledPath, "Do not retarget this");
        const inbox = await post({ view: "browse", topicId: "inbox", noteId: fixture.InboxId });
        assert.ok(inbox.Data.Question && !inbox.Data.Document.Binding);
        await send.listeners.click();
        assert.match(question("status").textContent, /selection is stale/);
        assert.equal(input.value, "Do not retarget this");
        cancel.listeners.click();
        assert.deepEqual(sentQuestions, [expectedFiled]);

        await click("Inbox");
        await openNote();
        const expectedInbox = draft(inboxQuote, fixture.InboxPath, inboxRequest);
        failQuestion = true;
        await send.listeners.click();
        assert.match(question("status").textContent, /Could not confirm queuing/);
        assert.equal(input.value, inboxRequest);
        assert.equal(question("quote").textContent, inboxQuote);
        const attempted = questionRequests.length;
        await send.listeners.click();
        assert.equal(questionRequests.length, attempted);
        assert.deepEqual(sentQuestions, [expectedFiled]);
        cancel.listeners.click();
        draft(inboxQuote, fixture.InboxPath, inboxRequest);
        await send.listeners.click();
        assert.equal(dialog.open, false);

        draft(inboxQuote, fixture.InboxPath, "Do not send if the note changed");
        const original = await readFile(fixture.InboxPath);
        try {
            await writeFile(fixture.InboxPath, "Changed synthetic note.");
            await send.listeners.click();
            assert.match(question("status").textContent, /selected wiki or note changed/);
        } finally {
            await writeFile(fixture.InboxPath, original);
        }
        cancel.listeners.click();
        await elements["#refresh"].listeners.click();

        draft(inboxQuote, fixture.InboxPath, "Do not send if the vault changed");
        const switched = join(dirname(fixture.Personal), "switched");
        await cp(fixture.Personal, switched, { recursive: true });
        const settings = join(fixture.Home, "skalary-personal-wiki.json");
        const originalSettings = await readFile(settings, "utf8");
        try {
            await writeFile(settings, JSON.stringify({ ...JSON.parse(originalSettings), vaultRoot: switched }));
            await send.listeners.click();
            assert.match(question("status").textContent, /Could not revalidate the selected wiki or note/);
            assert.equal(input.value, "Do not send if the vault changed");
        } finally {
            await writeFile(settings, originalSettings);
        }
        assert.deepEqual(sentQuestions, [expectedFiled, expectedInbox]);
        assert.deepEqual(await snapshot(fixture.Personal), before);
        assert.deepEqual(await snapshot(switched), before);
        return;
    }
    if (mode === "taskEdits") {
        const read = () => readFile(fixture.TaskPath, "utf8");
        const before = await read();
        const editor = () => nodes(content).find(entry => entry.tag === "form");
        const open = label => nodes(content).find(entry => entry.attributes["aria-label"] === `Edit task: ${label}`).listeners.click();
        const field = type => nodes(editor()).find(entry => entry.type === type);
        const save = () => editor().listeners.submit({ preventDefault() {} });
        const check = label => nodes(content).find(entry => entry.attributes["aria-label"] === `Mark done: ${label}`);
        await tasksTab.listeners.click();
        open("First task");
        assert.equal(field("date").value, "2025-11-06");
        await click("Cancel");
        assert.equal(focused.attributes["aria-label"], "Edit task: First task");
        assert.equal(await read(), before);
        open("First task");
        field("text").value = "Updated [task]";
        field("date").value = "";
        await expectInlineSave(nodes(editor()).find(entry => entry.type === "submit"), save);
        const edited = before.replace("First task (Due: 2025-11-06)", "Updated \\[task\\]");
        assert.equal(await read(), edited, "Rewrite only the chosen line and keep the BOM and mixed line endings");
        assert.equal(elements["#status"].textContent, "Task saved.");
        assert.ok(check("Updated [task]"));
        open("Second task");
        const changed = edited.replace("Second task", "Edited in VS Code");
        await writeFile(fixture.TaskPath, changed);
        field("text").value = "Do not overwrite";
        await save();
        assert.match(elements["#status"].textContent, /task list changed.*Refresh/);
        assert.equal(await read(), changed);
        assert.equal(focused.value, "Do not overwrite");
        const feedback = editor().parent.children.find(entry => entry.className === "error task-feedback");
        assert.equal(feedback.hidden, false);
        assert.match(feedback.textContent, /task list changed.*Refresh/);
        await elements["#refresh"].listeners.click();
        open("Edited in VS Code");
        field("date").value = "2025-11-09";
        await save();
        const rescheduled = changed.replace("Edited in VS Code", "Edited in VS Code (Due: 2025-11-09)");
        assert.equal(await read(), rescheduled);
        await click("Week");
        const checked = check("Edited in VS Code");
        checked.checked = true;
        await expectInlineSave(checked.parent, () => checked.listeners.change());
        assert.equal(elements["#status"].textContent, "Task marked done.");
        assert.equal(await read(), rescheduled.replace("- [ ] Edited in VS Code", "- [x] Edited in VS Code"));
        assert.equal(check("Edited in VS Code"), undefined);
        return;
    }
    const topicList = () => nodes(content).find(entry => entry.className === "wiki-topics");
    const topicTree = () => nodes(topicList()).find(entry => entry.className === "topic-tree");
    const reader = () => nodes(content).find(entry => entry.className === "wiki-reader");
    const readerHeading = () => reader().children.find(entry => entry.tag === "h2");
    const notePreview = () => nodes(reader()).find(entry => entry.tag === "pre");
    const noteText = () => nodes(notePreview()).map(entry => entry.textContent).join("");
    const noteRendered = () => nodes(reader()).find(entry => entry.className === "wiki-markdown");
    const rootTitles = () => topicTree().children.filter(entry => entry.tag === "article")
        .map(card => card.children[0].children[0].textContent);
    const assertTopics = () => assert.deepEqual(rootTitles(), ["Coastal water", "Field review", "Separate topic"]);
    const browseSelection = () => nodes(content).find(entry => entry.tag === "nav" && entry.className === "tabs")
        .children.filter(entry => entry.attributes["aria-pressed"] === "true").map(entry => entry.textContent);
    assert.deepEqual(browseSelection(), ["All topics"]);
    if (mode === "documentEdits") {
        const editor = () => nodes(reader()).find(entry => entry.tag === "form");
        const field = tag => nodes(editor()).find(entry => entry.tag === tag);
        const save = () => editor().listeners.submit({ preventDefault() {} });
        const { TopicId: topicId, NoteId: noteId, PersonalKey: vaultKey, TopicPath, NotePath } = fixture;
        const topicBefore = await readFile(TopicPath, "utf8");
        const noteBefore = await readFile(NotePath, "utf8");
        nodes(topicList()).find(entry => entry.attributes["aria-label"] === "Subtopics of Project").listeners.click();
        await click("Guides");
        await click("Edit in VS Code");
        assert.deepEqual(launches.at(-1), { view: "openEditor", vaultKey, topicId });
        await click("Edit");
        assert.equal(focused, field("input"));
        field("input").value = "Do not save";
        await click("Cancel");
        assert.equal(focused.textContent, "Edit");
        assert.equal(await readFile(TopicPath, "utf8"), topicBefore);
        await click("Edit");
        field("input").value = "Setup [guides]";
        const description = "Updated topic description\n\nAliases: plain text";
        field("textarea").value = description;
        await expectInlineSave(nodes(editor()).find(entry => entry.type === "submit"), save);
        assert.equal(readerHeading().textContent, "Setup [guides]");
        assert.equal(await readFile(TopicPath, "utf8"),
            topicBefore.replace("# Guides\n\n\n", "# Setup \\[guides\\]\n\nUpdated topic description\n\nAliases&#58; plain text\n"));
        assert.equal(nodes(reader()).find(entry => entry.className === "muted wiki-description").textContent, description);
        await click("Edit");
        assert.equal(field("textarea").value, description);
        await click("Cancel");
        await click("example.org");
        assert.equal(elements["#status"].textContent, "");
        assert.equal(readerHeading().textContent, "example.org");
        await click("Edit in VS Code");
        assert.deepEqual(launches.at(-1), { view: "openEditor", vaultKey, topicId, noteId });
        await click("Edit");
        field("input").value = "First-run guide";
        const summary = "Updated note summary\n\n[Source]\nKeep this line too.";
        field("textarea").value = summary;
        await save();
        assert.equal(readerHeading().textContent, "First-run guide");
        const changed = noteBefore.replace("# example.org", "# First-run guide")
            .replace("Original summary", "Updated note summary\r\n\r\n\\[Source\\]\r\nKeep this line too.");
        assert.equal(await readFile(NotePath, "utf8"), changed);
        const sourceUrl = "https://example.org/guide?view=full&sort=recent";
        const sourceMarkdown = "[Source](<https://example.org/guide?view=full&amp;sort=recent>)";
        assert.ok(noteRendered().html.includes(`href="${sourceUrl.replaceAll("&", "&amp;")}" target="_blank" rel="noopener noreferrer"`));
        assert.equal(noteText(), changed.slice(1));
        await click("Edit");
        assert.equal(field("textarea").value, summary);
        await writeFile(NotePath, changed + "\nExternal edit.");
        field("input").value = "Unsaved draft";
        await expectInlineSave(nodes(editor()).find(entry => entry.type === "submit"), save);
        assert.equal(field("input").value, "Unsaved draft");
        assert.match(editor().children.find(entry => entry.className === "error").textContent, /Markdown file changed.*Refresh/);
        assert.equal(await readFile(NotePath, "utf8"), changed + "\nExternal edit.");
        const localLink = changed.replace(sourceMarkdown, "[Source](<file:///ignored.md>)");
        await writeFile(NotePath, localLink);
        await elements["#refresh"].listeners.click();
        assert.equal(noteText(), localLink.slice(1));
        assert.doesNotMatch(noteRendered().html, /<a\b/);
        return;
    }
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

        const topicSearch = () => nodes(topicList()).find(entry => entry.attributes["aria-label"] === "Search topics");
        const clearSearch = nodes(topicList()).find(entry => entry.attributes["aria-label"] === "Clear topic search");
        const searchTopics = value => { topicSearch().value = value; topicSearch().listeners.input(); };
        const results = () => nodes(topicTree()).filter(entry => entry.tag === "button").map(entry => entry.textContent);
        const pressKey = (region, key, isComposing = false) => {
            let handled = false;
            region.listeners.keydown({
                key, target: focused, isComposing, preventDefault() { handled = true; }, stopPropagation() {},
            });
            return handled;
        };
        const beforeSearch = requestCount;
        assert.equal(clearSearch.hidden, true);
        searchTopics("API tokens");
        assert.deepEqual(results(), ["Atlas / API / Authentication / Tokens", "Borealis / API / Authentication / Tokens"]);
        topicSearch().focus();
        const pressTopicKey = (key, isComposing) => pressKey(topicList(), key, isComposing);
        assert.equal(pressTopicKey("ArrowDown", true), false);
        assert.equal(focused, topicSearch());
        assert.equal(pressTopicKey("ArrowDown"), true);
        assert.equal(focused.textContent, results()[0]);
        assert.equal(pressTopicKey("ArrowDown"), true);
        assert.equal(focused.textContent, results()[1]);
        assert.equal(pressTopicKey("ArrowUp"), true);
        assert.equal(focused.textContent, results()[0]);
        assert.equal(pressTopicKey("ArrowUp"), true);
        assert.equal(focused, topicSearch());
        assert.equal(pressTopicKey("Tab"), false);
        assert.equal(pressTopicKey("ArrowUp"), true);
        assert.equal(focused.textContent, results()[1]);
        assert.equal(pressTopicKey("Escape"), true);
        assert.equal(focused, topicSearch());
        assert.equal(clearSearch.hidden, true);
        assert.equal(requestCount, beforeSearch);
        searchTopics("Borelas / API");
        assert.deepEqual(results(), ["Borealis / API", "Borealis / API / Authentication", "Borealis / API / Authentication / Tokens"]);
        searchTopics("PORTL");
        assert.deepEqual(results(), ["Atlas"]);
        searchTopics("PORTAL");
        assert.deepEqual(results(), ["Atlas"]);
        assert.equal(clearSearch.hidden, false);
        assert.equal(clearSearch.children[0].attributes["aria-hidden"], "true");
        clearSearch.listeners.click();
        assert.equal(topicSearch().value, "");
        assert.equal(focused, topicSearch());
        assert.equal(clearSearch.hidden, true);
        assert.deepEqual(topicTitles(), ["Atlas", "API", "Authentication", "Tokens", "Borealis", "Cygnus"]);
        searchTopics("not in this catalog");
        assert.deepEqual(topicTree().children.map(entry => entry.textContent), ["No matching topics."]);
        clearSearch.listeners.click();
        assert.deepEqual(topicTitles(), ["Atlas", "API", "Authentication", "Tokens", "Borealis", "Cygnus"]);
        searchTopics("atlas / tokens");
        assert.equal(requestCount, beforeSearch);
        await click("Atlas / API / Authentication / Tokens");
        assert.equal(readerHeading().textContent, "Tokens");
        assert.equal(topicSearch().value, "atlas / tokens");
        searchTopics("");
        const noteButtons = nodes(reader()).filter(entry => entry.className === "wiki-note");
        assert.deepEqual(noteButtons.map(entry => entry.textContent), ["Atlas guide", "example.org"]);
        assert.equal(noteButtons[0].children[0].tag, "svg");
        assert.equal(noteButtons[0].children[0].attributes["aria-hidden"], "true");
        await click("example.org");
        assert.equal(focused, readerHeading());
        assert.equal(nodes(reader()).find(entry => entry.className === "muted wiki-breadcrumb").textContent,
            "Atlas / API / Authentication / Tokens");
        assert.match(noteText(), /Atlas reference/);
        await click("\u2190 Back to notes");
        await click("Atlas guide");
        assert.equal(focused, readerHeading());
        assert.equal(readerHeading().textContent, "Atlas guide");
        assert.match(noteText(), /\[Source\]\(<https:\/\/example.org\/inert-guide-link>\)/);
        assert.equal(nodes(reader()).find(entry => entry.tag === "a"), undefined);
        assert.ok(nodes(reader()).some(entry => entry.textContent === `Original or explanation: ${fixture.GuidePath}`));
        assert.ok(!nodes(reader()).some(entry => entry.textContent === "Edit in VS Code"));
        await click("\u2190 Back to notes");
        assert.equal(readerHeading().textContent, "Tokens");
        await click("\u2190 Back to topics");
        assert.equal(focused, topicList().children[0]);
        toggle("Atlas").listeners.click();
        assert.deepEqual(topicTitles(), rootTitles());
        await click("Inbox");
        await click("example.com");
        assert.match(noteText(), /Unfiled reference/);
        const picker = nodes(reader()).find(entry => entry.tag === "details");
        const choice = picker.children.find(entry => entry.tag === "summary");
        const search = nodes(picker).find(entry => entry.type === "search");
        const clearDestination = nodes(picker).find(entry => entry.attributes["aria-label"] === "Clear destination topic search");
        const destinationResults = nodes(picker).find(entry => entry.className === "topic-picker-results");
        const destinations = () => nodes(destinationResults).filter(entry => entry.tag === "button").map(entry => entry.textContent);
        const move = nodes(reader()).find(entry => entry.tag === "button" && entry.textContent === "Move to topic");
        const allDestinations = destinations();
        assert.equal(clearDestination.hidden, true);
        assert.equal(move.disabled, true);
        const openPicker = () => {
            picker.open = true;
            picker.listeners.toggle();
            assert.equal(focused, search);
        };
        const press = key => pressKey(picker, key);
        openPicker();
        const filter = query => { search.value = query; search.listeners.input(); };
        const target = "Atlas / API / Authentication / Tokens";
        const otherTarget = "Borealis / API / Authentication / Tokens";
        filter("api / tokens");
        assert.deepEqual(destinations(), [target, otherTarget]);
        assert.equal(press("ArrowDown"), true);
        assert.equal(focused.textContent, target);
        assert.equal(press("ArrowDown"), true);
        assert.equal(focused.textContent, otherTarget);
        assert.equal(press("ArrowUp"), true);
        assert.equal(focused.textContent, target);
        assert.equal(press("ArrowUp"), true);
        assert.equal(focused, search);
        assert.equal(press("Tab"), false);
        assert.equal(press("ArrowUp"), true);
        assert.equal(focused.textContent, otherTarget);
        assert.equal(press("Escape"), true);
        assert.equal(picker.open, false);
        assert.equal(focused, choice);
        assert.equal(search.value, "api / tokens");
        assert.equal(move.disabled, true);
        openPicker();
        filter("ATLAs tokens");
        assert.deepEqual(destinations(), [target]);
        assert.equal(move.disabled, true);
        await click(target);
        assert.equal(picker.open, false);
        assert.equal(choice.textContent, target);
        assert.equal(focused, choice);
        openPicker();
        const beforeClear = requestCount;
        assert.equal(clearDestination.hidden, false);
        assert.equal(move.disabled, false);
        clearDestination.listeners.click();
        assert.equal(search.value, "");
        assert.equal(clearDestination.hidden, true);
        assert.equal(picker.open, true);
        assert.equal(focused, search);
        assert.equal(choice.textContent, "Choose a topic");
        assert.equal(move.disabled, true);
        assert.deepEqual(destinations(), allDestinations);
        assert.equal(requestCount, beforeClear);
        filter("no such topic");
        assert.deepEqual(destinations(), []);
        assert.equal(nodes(picker).find(entry => entry.textContent === "No matching topics.").hidden, false);
        assert.equal(press("ArrowDown"), false);
        assert.equal(focused, search);
        assert.equal(move.disabled, true);
        filter("Atls / APX / Tokns");
        assert.deepEqual(destinations(), []);
        const beforeFuzzyMove = requestCount;
        filter("Atls / API / Tokns");
        assert.deepEqual(destinations(), [target]);
        assert.equal(move.disabled, true);
        assert.equal(requestCount, beforeFuzzyMove);
        await click(target);
        assert.equal(move.disabled, false);
        await expectInlineSave(move, () => move.listeners.click());
        assert.equal(focused, readerHeading());
        assert.equal(elements["#status"].textContent, "Note moved.");
        assert.match(nodes(reader()).find(entry => entry.className === "muted wiki-breadcrumb").textContent, /^Atlas \/ API/);
        assert.match(noteText(), /Unfiled reference/);
        assert.ok(!nodes(reader()).some(entry => entry.textContent === "Move to topic"));

        assert.equal(elements["#open-editor"].hidden, false);
        await elements["#open-editor"].listeners.click();
        assert.equal(elements["#status"].textContent, "VS Code launch requested.");
        assert.equal(focused, readerHeading());
        await click("Inbox");
        assert.ok(!nodes(reader()).some(entry => entry.textContent === "example.com"));
        return;
    }
    assertTopics();
    const [title, description] = topicTree().children.find(entry => entry.tag === "article").children;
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
    assert.match(noteText(), /<em>Source markup remains text\.<\/em>/);
    assert.ok(nodes(content).every(entry => !["img", "em"].includes(entry.tag)));
    assert.ok(noteRendered().html.includes(`href="https://example.org/wiki/${fixture.TopicId}"`));
    assert.match(noteRendered().html, /&lt;em&gt;Source markup remains text\.&lt;\/em&gt;/);
    assert.equal(notePreview().hidden, true, "Rendered Markdown is the default reading mode");
    const beforeToggle = requestCount;
    await click("Source");
    assert.equal(notePreview().hidden, false);
    assert.equal(noteRendered().hidden, true);
    assert.ok(nodes(reader()).some(entry => entry.tag === "button" && entry.textContent === "Preview"));
    await click("Preview");
    assert.equal(notePreview().hidden, true);
    assert.equal(noteRendered().hidden, false);
    assert.equal(requestCount, beforeToggle, "Source toggle must not read or write the vault");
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
    await tasksTab.listeners.click();
    assertBusy(false);
    assert.equal(tasksTab.attributes["aria-pressed"], "true");
    const texts = tag => nodes(content).filter(entry => entry.tag === tag).map(entry => entry.textContent);
    const taskTexts = () => nodes(content).filter(entry => entry.className === "task-text").map(entry => entry.textContent);
    assert.deepEqual(taskTexts(), ["Overdue sample (2025-11-05)", "Today sample (2025-11-06)", "Undated sample"]);
    assert.match(texts("p").join("\n"), /generated at 2025-11-06T08:00:00\.0000000-08:00/);
    await click("Week");
    assert.equal(nodes(content).find(entry => entry.className === "controls tabs").children[1].attributes["aria-pressed"], "true");
    assert.ok(texts("h3").includes("Later through Sunday (2025-11-09)"));
    assert.deepEqual(taskTexts(), ["Overdue sample (2025-11-05)", "Today sample (2025-11-06)",
        "Friday sample (2025-11-07)", "Saturday sample (2025-11-08)", "Sunday sample (2025-11-09)", "Undated sample"]);
    assert.match(texts("pre").join("\n"), /## Later through Sunday \(2025-11-09\)[\s\S]*Sunday sample/);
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
    if (mode === "documentQuestion") {
        await assert.rejects(canvas.open({ ...context, session: { ...context.session, sessionId: "not-the-owner" } }),
            /owning conversation/);
        await browserFixture();
    } else if (mode === "taskEdits") {
        const tasks = await post({ view: "tasks" });
        const [task] = tasks.Data.Today;
        assert.ok(task.Id && task.Revision);
        assert.ok(!Object.hasOwn(task, "Path"));
        const args = { vaultKey: tasks.VaultKey, taskId: task.Id, revision: task.Revision };
        const invalid = await post({ ...args, view: "editTask", taskText: "Invalid date", dueDate: "2025-02-31" }, 409);
        assert.match(invalid.error, /valid due date/);
        await post({ ...args, view: "completeTask", path: fixture.TaskPath }, 400);
        const workContext = { ...context, instanceId: "wiki-work-tasks", input: { ...context.input, workVaultKey: fixture.WorkKey } };
        const personalUrl = url;
        const workBytes = await readFile(fixture.WorkTaskPath, "utf8");
        url = (await canvas.open(workContext)).url;
        try {
            const work = await post({ view: "tasks" });
            assert.equal(work.Scope, "Wiki");
            assert.equal(work.Data.Today[0].Text, "First task");
            assert.equal(work.Data.Today[0].Id, task.Id);
            const saved = await post({ ...args, view: "editTask", taskText: "First task", dueDate: "2025-11-06" });
            assert.equal(saved.Data.Status, "saved");
            assert.equal(await readFile(fixture.WorkTaskPath, "utf8"), workBytes);
        } finally {
            await canvas.onClose(workContext);
            url = personalUrl;
        }
        await browserFixture();
    } else if (mode === "documentEdits") {
        const { PersonalKey: vaultKey, TopicId: topicId, NoteId: noteId, OtherTopicId: otherTopic, WorkTopicId, WorkTopicPath } = fixture;
        const topic = await post({ view: "browse", vaultKey, topicId: otherTopic });
        const edit = { view: "editDocument", vaultKey, revision: topic.Data.Editor.Revision, title: "Taken", description: "" };
        const duplicate = await post({ ...edit, topicId: otherTopic }, 409);
        assert.match(duplicate.error, /sibling topic/);
        await post({ ...edit, topicId, path: fixture.TopicPath }, 400);
        const crossed = await post({ view: "openEditor", vaultKey, topicId: otherTopic, noteId }, 409);
        assert.match(crossed.error, /no longer in the selected topic/);
        const workContext = { ...context, instanceId: "wiki-work-docs", input: { ...context.input, workVaultKey: fixture.WorkKey } };
        const personalUrl = url;
        const workBefore = await readFile(WorkTopicPath, "utf8");
        url = (await canvas.open(workContext)).url;
        try {
            const work = await post({ view: "browse", vaultKey: fixture.WorkKey, topicId: WorkTopicId });
            assert.equal(work.Data.CanOpenSelection, true);
            assert.ok(work.Data.Editor);
            await post({ ...edit, vaultKey: fixture.WorkKey, topicId: WorkTopicId,
                revision: work.Data.Editor.Revision, title: work.Data.Editor.Title, description: work.Data.Editor.Description });
            await post({ view: "openEditor", vaultKey: fixture.WorkKey, topicId: WorkTopicId });
            assert.equal(await readFile(WorkTopicPath, "utf8"), workBefore);
        } finally {
            await canvas.onClose(workContext);
            url = personalUrl;
        }
        await browserFixture();
    } else if (mode === "tree") {
        const browse = await post({ view: "browse" });
        assert.equal(browse.Scope, "Wiki");
        assert.deepEqual(browse.Data.Topics.filter(row => row.ParentId === null).map(row => row.Title), ["Atlas", "Borealis", "Cygnus"]);
        const borealis = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.BorealisTopicId });
        const [note] = borealis.Data.Notes;
        assert.match(note.Id, /^ref-[a-f0-9]{64}$/);
        const cross = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.AtlasTopicId,
            noteId: note.Id }, 503);
        assert.match(cross.error, /not in the selected topic/);
        await post({ view: "openEditor", vaultKey: "0".repeat(64) }, 409);
        await post({ view: "openEditor", vaultKey: browse.VaultKey, path: "not a vault selector" }, 400);
        await browserFixture();
    } else if (mode === "browse") {
        const browse = await post({ view: "browse" });
        assert.equal(browse.Scope, "Wiki");
        assert.deepEqual(browse.Data.Topics.map(row => row.Title), ["Coastal water", "Field review", "Separate topic"]);
        const other = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.OtherTopicId });
        const topic = await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.TopicId });
        assert.equal(topic.Data.Notes.length, 1);
        assert.notEqual(topic.Data.Notes[0].Id, other.Data.Notes[0].Id);
        await post({ view: "browse", vaultKey: browse.VaultKey, topicId: fixture.TopicId, noteId: other.Data.Notes[0].Id }, 503);
        await post({ view: "browse", vaultKey: browse.VaultKey, topicId: "../work" }, 503);
        assert.equal((await post({ view: "browse", vaultKey: browse.VaultKey, topicId: "inbox" })).Data.Notes.length, 1);
        await post({ view: "review", workVaultKey: fixture.WorkKey }, 400);
        assert.ok((await post({ view: "review" })).Data.Rows.length > 0);
        await browserFixture();

        const briefFile = join(fixture.Personal, "briefs", "2025-11-06.md");
        const good = await readFile(briefFile, "utf8");
        await writeFile(briefFile, good.replace("Generated at:", "Damaged:"));
        let response = await post({ view: "tasks" });
        assert.equal(response.Data.Brief.Status, "unavailable");
        assert.equal(response.Data.Brief.GeneratedAt, undefined);
        await rename(briefFile, `${briefFile}.fixture`);
        response = await post({ view: "tasks" });
        assert.equal(response.Data.Brief.Status, "missing");
    } else if (mode === "lockedRuleMatch") {
        const review = await post({ view: "review" });
        const page = (await post({ view: "ruleMatches", vaultKey: review.VaultKey, rulePage: "1" })).Data;
        const labels = rows => rows.map(row => row.RuleLabel).sort();
        assert.equal(page.Invalid, fixture.LockHeld ? 1 : 0);
        assert.deepEqual(labels(page.Rows), labels(fixture.ExpectedMatches.slice(fixture.LockHeld ? 1 : 0)));
    } else if (mode === "ruleMatches") {
        const review = await post({ view: "review" });
        const getPage = async page => (await post({ view: "ruleMatches", vaultKey: review.VaultKey, rulePage: String(page) })).Data;
        const saved = await getPage(1);
        const byLabel = entries => [...entries].sort((a, b) => a.RuleLabel.localeCompare(b.RuleLabel));
        assert.deepEqual(byLabel(saved.Rows), byLabel(fixture.ExpectedMatches));
        assert.equal(saved.Invalid, 0);
        assert.ok(!review.Data.Rows.some(row => row.Id === fixture.ConfirmedId));
        assert.equal(review.Data.Rows.find(row => row.Id === fixture.UncertainId).CanSelect, true);

        const tasks = await post({ view: "tasks" });
        const [match, otherMatch] = fixture.ExpectedMatches;
        const taskText = `Review meeting match: ${match.RuleLabel} - ${match.Subject}`;
        const task = tasks.Data.Undated.find(item => item.Text === taskText);
        assert.ok(task?.Id && task.Revision);
        const before = await readFile(fixture.RuleTaskPath, "utf8");
        await post({ view: "completeTask", vaultKey: tasks.VaultKey, taskId: task.Id, revision: task.Revision });
        const done = await readFile(fixture.RuleTaskPath, "utf8");
        assert.equal(done, before.replace("- [ ] Review meeting match:", "- [x] Review meeting match:"));
        await rename(fixture.RuleSettingsPath, `${fixture.RuleSettingsPath}.fixture`);

        const torn = done.split("\n").slice(0, 7).join("\n") + "\n";
        await writeFile(fixture.RuleTaskPath, torn);
        const damaged = await getPage(1);
        assert.equal(damaged.Invalid, 1);
        assert.deepEqual(damaged.Rows, [otherMatch]);
        assert.equal(await readFile(fixture.RuleTaskPath, "utf8"), torn);
        const edited = done.replace(/^- \[x\].*$/m, "- [x] Reviewed the measurement notes");
        await writeFile(fixture.RuleTaskPath, edited);

        const historyCount = 1500;
        const firstKey = "0".repeat(64);
        const lastKey = "f".repeat(64);
        const historic = {
            RuleLabel: "\u754c".repeat(76) + lastKey.slice(-4), Subject: "\u8a18".repeat(160),
            Occurred: "2024-01-01T09:00:00.0000000+00:00", Context: "\u9332".repeat(280),
        };
        const escaped = JSON.stringify(historic).replace(/[^\x00-\x7f]/g, c => `\\u${c.charCodeAt(0).toString(16)}`);
        assert.ok(Buffer.byteLength(escaped) * historyCount > 4 * 1024 * 1024, "Unpaged helper JSON would exceed maxBuffer");
        const tasksDir = dirname(fixture.RuleTaskPath);
        const historyRecord = key => [
            `# Meeting rule: ${historic.RuleLabel.slice(0, -4)}${key.slice(-4)}`, "", `Rule ID: ${"a".repeat(32)}`,
            `Meeting: ${historic.Subject}`, `Occurred: ${key === lastKey ? historic.Occurred : historic.Occurred.replace("2024", "2025")}`,
            "", `Match: ${historic.Context}`,
            "", "[Source](<https://example.org/fixture/history>)", "", `- [x] Reviewed fixture ${key}`, "",
        ].join("\n");
        const malformed = Buffer.concat([Buffer.from(historyRecord(firstKey)), Buffer.from([0xff])]);
        const writeHistory = key => writeFile(join(tasksDir, `meeting-rule-${key}.md`),
            key === firstKey ? malformed : historyRecord(key));
        const queuePath = join(fixture.Work, "meeting-review.json");
        const queueBefore = await readFile(queuePath);
        await browserFixture(async () => {
            for (let offset = 0; offset < historyCount; offset += 100) {
                await Promise.all(Array.from({ length: Math.min(100, historyCount - offset) }, (_, index) =>
                    writeHistory((offset + index).toString(16).padStart(64, "0"))));
            }
            await writeHistory(lastKey);
        });
        const lastPage = await getPage(999999999);
        assert.equal(lastPage.Page, lastPage.PageCount);
        assert.ok(lastPage.Page > 1);
        assert.equal(lastPage.Invalid, 0);
        assert.deepEqual(lastPage.Rows.at(-1), historic);
        assert.ok(lastPage.Rows.length <= 100);
        assert.deepEqual(await readFile(queuePath), queueBefore);
        assert.equal(await readFile(fixture.RuleTaskPath, "utf8"), edited);
        assert.deepEqual(await readFile(join(tasksDir, `meeting-rule-${firstKey}.md`)), malformed);
        assert.equal(await readFile(join(tasksDir, `meeting-rule-${lastKey}.md`), "utf8"), historyRecord(lastKey));
    } else if (mode === "filed") {
        const wiki = await post({ view: "browse" });
        const topic = await post({ view: "browse", topicId: fixture.WorkTopicId, vaultKey: wiki.VaultKey });
        assert.equal(topic.Data.Notes[0].Kind, "meeting");
        const note = await post({ view: "browse", topicId: fixture.WorkTopicId,
            noteId: topic.Data.Notes[0].Id, vaultKey: wiki.VaultKey });
        assert.match(note.Data.Document.Text, /\[Source\]/);
        const review = await post({ view: "review" });
        assert.ok(!review.Data.Rows.some(row => row.Id === fixture.ConfirmedId));
        const tasks = await post({ view: "tasks" });
        const [task] = [...tasks.Data.Overdue, ...tasks.Data.Today, ...tasks.Data.LaterThisWeek, ...tasks.Data.Undated]
            .filter(row => row.Text === "Verify sensor alignment");
        assert.ok(task?.Id && task.Revision, "Meeting tasks are editable in the same wiki");
        const taskPath = join(fixture.Work, "tasks", `meeting-${fixture.ConfirmedId}.md`);
        const before = await readFile(taskPath, "utf8");
        await post({ view: "completeTask", vaultKey: tasks.VaultKey, taskId: task.Id, revision: task.Revision });
        assert.equal(await readFile(taskPath, "utf8"), before.replace("- [ ] Verify sensor alignment", "- [x] Verify sensor alignment"));
    } else {
        const review = await post({ view: "review" });
        assert.equal(review.Scope, "Wiki");
        assert.ok(review.Data.Topics.some(row => row.Id === fixture.WorkTopicId));
        const row = id => review.Data.Rows.find(candidate => candidate.Id === id);
        const select = command(review.VaultKey, row(fixture.UncertainId), "select");
        const dismiss = command(review.VaultKey, row(fixture.DeniedId), "dismiss");
        const topic = command(review.VaultKey, row(fixture.ConfirmedId), "topic", fixture.WorkTopicId);
        assert.equal(row(fixture.UncertainId).CanSelect, true);
        assert.equal(row(fixture.DeniedId).CanSelect, false);
        assert.equal(row(fixture.ConfirmedId).CanChooseTopic, true);
        assert.ok(!JSON.stringify(review).includes("FIXTURE-BODY-MUST-NOT-BE-PERSISTED"));
        if (mode === "decide") {
            const matches = await post({ view: "ruleMatches", vaultKey: review.VaultKey, rulePage: "1" });
            assert.deepEqual(matches.Data, { Rows: [], Invalid: 0, Page: 1, PageCount: 0 });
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
            await writeFile(settings, JSON.stringify({ ...JSON.parse(settingsBytes), vaultRoot: other }));
            const switched = await post(currentSelect, 409);
            assert.match(switched.error, /selected wiki changed/);
            assert.equal(await readFile(join(other, "meeting-review.json"), "utf8"), changed);
            await writeFile(settings, settingsBytes);
            await writeFile(join(fixture.Work, ".wiki"), `${"e".repeat(32)}\n`);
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
