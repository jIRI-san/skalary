import assert from "node:assert/strict";
import { createHash, randomUUID } from "node:crypto";
import { test } from "node:test";
import { pathToFileURL } from "node:url";
import { join } from "node:path";
import { mkdir, readFile, rename, writeFile } from "node:fs/promises";
import { runInNewContext } from "node:vm";

const [mode, packageRoot, consumerRoot, sdkRoot, canvasSdkRoot] = process.argv.slice(2);
const manifest = JSON.parse(await readFile(join(packageRoot, "plugin.json"), "utf8"));
assert.equal(typeof manifest.extensions, "string", "The installed manifest must declare its extension directory");
const extensionRoot = join(packageRoot, manifest.extensions, manifest.name);
const { refreshScript, renderPlan, planLabel, renderMarkdown, renderActivity } = await import(pathToFileURL(join(extensionRoot, "renderer.mjs")));

function assertReadOnlyHtml(html) {
    assert.deepEqual([...html.matchAll(/<script\b[^>]*>[\s\S]*?<\/script>/gi)].map(match => match[0]),
        [`<script>${refreshScript}</script>`]);
    for (const [button] of html.matchAll(/<button\b[^>]*>/gi)) {
        assert.ok([
            /^<button id="canvas-(?:refresh|reader-close|history-close)" type="button">$/,
            /^<button id="canvas-(?:ask-copilot|question-menu)" type="button" aria-haspopup="dialog" hidden>$/,
            /^<button id="canvas-question-cancel" type="button">$/,
            /^<button id="canvas-question-send" type="button" aria-keyshortcuts="Control\+Enter">$/,
            /^<button id="canvas-zoom-(out|in)" type="button" aria-label="Zoom (?:out|in)" title="Zoom (?:out|in)">$/,
            /^<button id="canvas-zoom-reset" type="button">$/,
            /^<button id="canvas-plan-clear" type="button" aria-label="Clear plan search" hidden>$/,
            /^<button id="canvas-plan-choice-([0-9a-f]{6})" type="button" data-plan-id="\1" data-plan-name="[^"<>]*">$/,
            /^<button id="(?:artifact-[a-z]+|canvas-execution|canvas-review-history)-trigger" type="button" data-artifact-id="(artifact-[a-z]+|canvas-execution|canvas-review-history)" aria-controls="\1" aria-pressed="false" class="artifact-tile">$/,
            /^<button (?:id="canvas-journal-timeline" )?type="button" class="history-link" data-artifact-id="(canvas-plan-decisions|canvas-run-journal)" aria-controls="\1" aria-pressed="false">$/,
            /^<button id="canvas-view-human-step" type="button" data-artifact-id="artifact-plan" aria-controls="artifact-plan" aria-pressed="false">$/,
            /^<button type="button" role="tab" data-canvas-tab id="canvas-tab-(checklist|sessions|documents|history)" aria-controls="canvas-panel-\1" aria-selected="(?:true|false)" tabindex="(?:0|-1)">$/,
            /^<button type="button"(?: class="session-focus")? data-session-focus="[a-f\d-]{36}"\s+aria-label="Open session: [^"<>]+">$/,
        ].some(pattern => pattern.test(button)), button);
    }
    for (const [anchor] of html.matchAll(/<a\b[^>]*>/gi)) {
        assert.match(anchor, /^<a href="#artifact-(?:plan|intent|domain|decisions|requirements|risks|design|references|capture)-heading-\d+"(?: class="nested-heading")?>$/);
    }
    const withoutGeneratedImages = html
        .replace('<svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M13.5 2.5v4h-4M13.3 6.5a5.5 5.5 0 1 0-.4 4.5"/></svg>', "")
        .replace(/<svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="[MmHhVvLlZzAa0-9 .-]+"\/><\/svg>/g, "")
        .replace(/<img src="data:image\/svg\+xml;base64,[A-Za-z0-9+/]+={0,2}" alt="Mermaid diagram" width="[1-9]\d*" height="[1-9]\d*" loading="lazy" class="mermaid-(?:light|dark)">/g, "");
    assert.doesNotMatch(withoutGeneratedImages, /<form\b|<iframe\b|<svg\b|<img\b|<[^>]+\son\w+=/i);
}

function mountRefresh(html, url) {
    assertReadOnlyHtml(html);
    let onClick;
    let onSelect;
    let onKey;
    let onFilter;
    let onSearch;
    let rows = [];
    let title;
    let filter;
    let search;
    let clear;
    let planOptions;
    let planClick;
    let empty;
    let focused = false;
    let scrolled = false;
    let panels = [];
    let tiles = [];
    let reader;
    let drawer;
    let summary;
    let observed;
    let sessionData;
    let sessionStale;
    let documentFocus;
    let tileFocus;
    let onAuto;
    let onInterval;
    let interval;
    let details = [];
    let reviewRows = [];
    let reviewKind;
    let reviewFocus;
    let reviewEmpty;
    let tabs = [];
    let tabPanels = new Map();
    let tabFocus;
    let runSelect;
    let selection = null;
    let askButton;
    let passageFocus;
    const documentEvents = {};
    const planPicker = () => details.find(node => node.className === "plan-picker");
    const planControl = (id, fields = {}) => ({
        id, ...fields,
        closest(selector) {
            if (selector === "#" + id || this.matches(selector)) return this;
            if (selector === ".plan-picker" || (selector === ".plan-picker[open]" && planPicker()?.open)) return planPicker();
        },
        matches: selector => selector === "button[data-plan-id]" && Boolean(fields.dataset?.planId),
        focus() { document.activeElement = this; },
        click() { planClick = onSelect({ target: this, preventDefault() {} }); },
    });
    const heading = { focus: () => { focused = true; }, scrollIntoView: () => { scrolled = true; } };
    const button = {
        addEventListener(type, handler) {
            assert.equal(type, "click");
            onClick = handler;
        },
    };
    const snapshot = {
        attributes: {},
        style: {},
        setAttribute(name, value) { this.attributes[name] = value; },
        get innerHTML() { return this.html; },
        set innerHTML(value) {
            this.html = value;
            rows = [...value.matchAll(/<li data-plan-state="(active|archived)"( hidden)?><button id="([^"]*)" type="button" data-plan-id="([^"]*)" data-plan-name="([^"]*)">/g)]
                .map(([, planState, hidden, id, planId, planName]) => ({
                    dataset: { planState }, hidden: Boolean(hidden),
                    firstElementChild: planControl(id, { dataset: { planId, planName } }),
                }));
            filter = value.includes('id="canvas-plan-filter"') ? { value: "active" } : null;
            search = filter ? planControl("canvas-plan-search", { value: "" }) : null;
            clear = filter ? planControl("canvas-plan-clear", { hidden: true }) : null;
            planOptions = filter ? { append(...matches) { rows = rows.filter(row => !matches.includes(row)).concat(matches); } } : null;
            empty = filter ? { hidden: false } : null;
            const label = value.match(/<h2 id="canvas-plan-title" data-title="([^"]*)" tabindex="-1">([^<]+)<\/h2>/);
            title = label ? { textContent: label[2], dataset: { title: label[1] }, focus: () => { focused = true; },
                scrollIntoView: () => { scrolled = true; } } : null;
            summary = value.match(/<span id="canvas-plan-summary-data" hidden>([^<]*)<\/span>/)?.[1];
            observed = value.match(/<time id="canvas-app-observed" datetime="([^"]+)"/)?.[1];
            panels = [...value.matchAll(/<section id="([^"]+)" class="artifact" data-artifact-panel hidden>/g)]
                .map(match => {
                    const [, id] = match;
                    const content = value.slice(match.index, value.indexOf("</section>", match.index));
                    const source = content.match(/data-question-source="([^"]+)" data-question-label="([^"]+)"/);
                    const selectionNode = {};
                    const body = source && {
                        dataset: { questionSource: source[1], questionLabel: source[2] },
                        contains: node => node === selectionNode,
                        focus: options => { passageFocus = options; },
                    };
                    return { id, hidden: true, selectionNode, querySelector: selector =>
                        selector === "[data-question-source]" ? body : { focus: () => { documentFocus = id; } } };
                });
            askButton = value.includes('id="canvas-ask-copilot"') ? { id: "canvas-ask-copilot", hidden: true, focus() {} } : null;
            tiles = panels.map(panel => ({ dataset: { artifactId: panel.id },
                setAttribute(name, value) { this[name] = value; },
                focus: () => { tileFocus = panel.id; } }));
            reader = panels.length ? { hidden: true, scrollIntoView() {} } : null;
            drawer = panels.length ? {
                open: false, contains: panel => ["canvas-run-journal", "canvas-plan-decisions", "canvas-review-history"].includes(panel.id),
                showModal() { this.open = true; }, close() { this.open = false; },
            } : null;
            sessionData = value.includes('id="canvas-session-status-data"') ? { hidden: false } : null;
            sessionStale = value.includes('id="canvas-session-status-stale"') ? { hidden: true } : null;
            details = [...value.matchAll(/<details\b([^>]*)>\s*<summary\b[^>]*>([\s\S]*?)<\/summary>/g)].map(match => ({
                id: match[1].match(/\bid="([^"]+)"/)?.[1],
                className: match[1].match(/\bclass="([^"]+)"/)?.[1],
                open: /(?:^|\s)open(?:\s|$)/.test(match[1]),
                querySelector: () => ({ textContent: match[2].replace(/<[^>]*>/g, ""), focus() {} }),
            }));
            const picker = planPicker();
            if (picker) {
                const summary = planControl("canvas-plan-picker-summary", {
                    textContent: picker.querySelector().textContent, parentElement: picker,
                });
                picker.querySelector = () => summary;
                picker.querySelectorAll = () => rows;
            }
            reviewKind = value.includes('id="canvas-review-kind"') ? { value: "all" } : null;
            reviewFocus = reviewKind ? { value: "all" } : null;
            reviewEmpty = reviewKind ? { hidden: false } : null;
            reviewRows = [...value.matchAll(/id="review-([^"]+)" class="review-run" data-review-kind="(dr|cr)" data-review-attention="(true|false)"/g)]
                .map(match => ({ id: match[1], dataset: { reviewKind: match[2], reviewAttention: match[3] }, hidden: false }));
            tabs = [...value.matchAll(/data-canvas-tab id="(canvas-tab-[a-z]+)" aria-controls="([^"]+)" aria-selected="(true|false)" tabindex="(0|-1)"/g)]
                .map(([, id, panel, selected, tabIndex]) => ({
                    id, selected, tabIndex: Number(tabIndex),
                    getAttribute: name => name === "aria-controls" ? panel : undefined,
                    setAttribute(name, state) { assert.equal(name, "aria-selected"); this.selected = state; },
                    focus: () => { tabFocus = id; },
                }));
            tabPanels = new Map([...value.matchAll(/role="tabpanel" id="(canvas-panel-[a-z]+)" aria-labelledby="[^"]+" tabindex="0"( hidden)?>/g)]
                .map(([, id, hidden]) => [id, { hidden: Boolean(hidden) }]));
            const runOptions = value.match(/<select id="canvas-run">([\s\S]*?)<\/select>/)?.[1];
            runSelect = runOptions ? { id: "canvas-run", value: runOptions.match(/value="([^"]*)" selected/)?.[1] ?? "" } : null;
        },
        addEventListener(type, handler) {
            if (type === "change") { onFilter = handler; return; }
            if (type === "input") { onSearch = handler; return; }
            assert.equal(type, "click");
            onSelect = handler;
        },
    };
    snapshot.innerHTML = html.match(/<div id="canvas-snapshot">([\s\S]+)<\/div>\n(?:<footer|<\/main>)/)[1];
    const status = { dataset: {} };
    const requests = [];
    const questionRequests = [];
    const composer = {};
    for (const key of ["dialog", "input", "source", "quote", "send", "cancel", "status", "feedback", "menu"]) {
        assert.ok(html.includes(`id="canvas-question-${key}"`));
        composer[key] = {
            addEventListener(type, handler) { this.listeners[type] = handler; },
            listeners: {},
            showModal() { this.open = true; },
            close() { this.open = false; },
            focus() {},
        };
    }
    assert.match(html, /<button id="canvas-question-menu"[^>]* hidden>Ask Copilot<\/button>/);
    composer.dialog.open = false;
    Object.assign(composer.menu, { hidden: true, style: {},
        contains: node => node === composer.menu, getBoundingClientRect: () => ({ width: 100, height: 26 }) });
    const elements = {
        "canvas-refresh": button, "canvas-refresh-status": status,
        "canvas-main": snapshot, "canvas-snapshot": snapshot,
        "canvas-plan-control": { replaceChildren() {} }, "canvas-plan-summary": {}, "canvas-last-checked": {},
        "canvas-auto-refresh": { checked: /id="canvas-auto-refresh"[^>]* checked/.test(html),
            addEventListener: (_type, handler) => { onAuto = handler; } },
        "canvas-refresh-interval": { value: html.match(/id="canvas-refresh-interval"[^>]*><option value="(\d+)" selected/)?.[1],
            addEventListener: (_type, handler) => { onInterval = handler; } },
        ...Object.fromEntries(Object.entries(composer).map(([key, element]) => [`canvas-question-${key}`, element])),
    };
    for (const action of ["out", "in", "reset"]) {
        elements["canvas-zoom-" + action] = {
            addEventListener(type, handler) { assert.equal(type, "click"); this.click = handler; },
        };
    }
    elements["canvas-zoom-level"] = {};
    const document = {
            hidden: false,
            documentElement: { clientWidth: 150, clientHeight: 100 },
            addEventListener(type, handler) {
                documentEvents[type] = handler;
                if (type === "keydown") onKey = handler;
            },
            getElementById: id => tabPanels.get(id) ??
                (id === "canvas-run" ? runSelect : id === "canvas-plan-filter" ? filter :
                id === "canvas-review-kind" ? reviewKind : id === "canvas-review-focus" ? reviewFocus :
                id === "canvas-review-empty" ? reviewEmpty :
                id === "canvas-plan-search" ? search : id === "canvas-plan-clear" ? clear :
                id === "canvas-plan-options" ? planOptions : id === "canvas-plan-picker-summary" ? planPicker()?.querySelector() :
                id === "canvas-filter-empty" ? empty : id === "canvas-plan-title" ? title :
                id === "canvas-reader" ? reader : id === "canvas-session-status-data" ? sessionData :
                id === "canvas-history-drawer" ? drawer : id === "canvas-plan-summary-data" ? { textContent: summary } :
                id === "canvas-app-observed" && observed ? { dateTime: observed } :
                id === "canvas-session-status-stale" ? sessionStale : id === "canvas-ask-copilot" ? askButton :
                id.startsWith("canvas-plan-choice-") ? rows.find(row => row.firstElementChild.id === id)?.firstElementChild :
                elements[id] ?? panels.find(panel => panel.id === id)),
            querySelector: selector => selector === "h1" ? heading :
                selector === "#canvas-snapshot > .plan-picker" ? planPicker() :
                tiles.find(tile => selector === `button[data-artifact-id="${tile.dataset.artifactId}"]`),
            querySelectorAll: selector => selector === "[data-canvas-tab]" ? tabs :
                selector === "#canvas-plan-options li:not([hidden]) > button" ? rows.filter(row => !row.hidden).map(row => row.firstElementChild) :
                selector === "[data-review-kind]" ? reviewRows :
                selector === "[data-artifact-panel]" ? panels : selector === "details" ? details : tiles,
    };
    runInNewContext(html.match(/<script>([\s\S]+)<\/script>/)[1], {
        document,
        window: { getSelection: () => selection, addEventListener() {} },
        crypto: { randomUUID },
        AbortSignal,
        setInterval: (handler, delay) => { interval = { handler, delay }; return 1; },
        clearInterval: () => { interval = null; },
        fetch: (path, options) => {
            if (path === "./question") {
                questionRequests.push(options);
                return fetch(new URL(path, url), options);
            }
            assert.equal(status.dataset.loading, "true", "Loading feedback must appear before the request");
            assert.equal(snapshot.attributes["aria-busy"], "true");
            assert.match(path, /^\.\/(?:refresh|select\/[0-9a-f]{6}|run\/[A-Za-z0-9._-]*)$/);
            assert.equal(options.method, "POST");
            assert.equal(options.body, undefined);
            assert.equal(options.credentials, "omit");
            requests.push(path);
            return fetch(new URL(path, url), options);
        },
    });
    async function settled(action) {
        await action();
        assert.equal(status.dataset.loading, "false", "Loading feedback must clear after success or failure");
        assert.equal(snapshot.attributes["aria-busy"], "false");
    }
    const tabTarget = name => ({ closest: selector => selector === "[data-canvas-tab]" ?
        tabs.find(tab => tab.id === `canvas-tab-${name}`) : null });
    return { snapshot, status, requests, click: () => settled(() => onClick({ currentTarget: button })),
        get execution() { return document.getElementById("canvas-execution"); },
        composer, questionRequests, canAsk: () => askButton?.hidden === false,
        selectText: (quote, endInDocument = true) => {
            const node = panels.find(panel => !panel.hidden)?.selectionNode;
            selection = quote == null ? null : {
                rangeCount: 1, toString: () => quote,
                getRangeAt: () => ({ startContainer: node, endContainer: endInDocument ? node : {},
                    getClientRects: () => [{ left: 125, right: 148, top: 84, bottom: 98 }] }),
            };
        },
        contextAt: (clientX = 146, insideReader = true) => {
            const node = panels.find(panel => !panel.hidden)?.selectionNode;
            const event = { button: 2, target: insideReader ? node : {}, clientX, clientY: 96,
                preventDefault() { this.defaultPrevented = true; } };
            documentEvents.contextmenu(event);
            return Boolean(event.defaultPrevented);
        },
        dismissContext: key => key === "Escape"
            ? onKey({ key, target: composer.menu, preventDefault() {} })
            : documentEvents.pointerdown({ target: {} }),
        chooseContext: () => composer.menu.listeners.click(),
        passageFocus: () => passageFocus,
        ask: () => onSelect({ target: { ...askButton, closest: () => null } }),
        send: () => composer.send.listeners.click(), cancel: () => composer.cancel.listeners.click(),
        questionEnter: (keys, intercepted = false) => {
            const event = { key: "Enter", ...keys, preventDefault() { this.defaultPrevented = true; } };
            const pending = composer.input.listeners.keydown(event);
            assert.equal(Boolean(event.defaultPrevented), intercepted);
            return pending;
        },
        zoom: action => elements["canvas-zoom-" + action].click(),
        zoomControl: action => elements["canvas-zoom-" + action],
        tab: name => onSelect({ target: tabTarget(name) }),
        tabKey: (name, key) => onKey({ target: tabTarget(name), key, preventDefault() {} }),
        tabFocus: () => tabFocus,
        activePanels: () => [...tabPanels].filter(([, panel]) => !panel.hidden).map(([id]) => id),
        selectedTabs: () => tabs.filter(tab => tab.selected === "true" && tab.tabIndex === 0).map(tab => tab.id),
        choose: id => {
            const picker = planPicker();
            picker.open = true;
            const choice = { dataset: { planId: id }, closest: selector => selector === ".plan-picker" ? picker : null };
            return settled(() => onSelect({ target: { closest: selector => selector === "button[data-plan-id]" ? choice : null } }));
        },
        planPickerOpen: () => planPicker()?.open,
        openPlanPicker: () => planPicker().querySelector().click(),
        planKey: (key, fields = {}) => {
            planClick = undefined;
            let prevented = false;
            onKey({ key, target: document.activeElement, preventDefault() { prevented = true; }, ...fields });
            return { prevented, selection: planClick };
        },
        planFocus: () => document.activeElement?.id,
        clearPlanSearch: () => clear.click(),
        clearHidden: () => clear.hidden,
        openDocument: id => onSelect({ target: { closest: selector => selector === "button[data-artifact-id]" ? { dataset: { artifactId: id } } : null } }),
        closeDocument: () => onSelect({ target: { closest: selector => selector.includes("#canvas-reader-close") ? {} : null } }),
        document: () => ({ selected: panels.filter(panel => !panel.hidden).map(panel => panel.id),
            hidden: reader?.hidden, documentFocus, tileFocus }),
        filter: value => onFilter({ target: { id: "canvas-plan-filter", value } }),
        reviewFilter: (id, value) => onFilter({ target: { id: "canvas-review-" + id, value } }),
        visibleReviews: () => reviewRows.filter(row => !row.hidden).map(row => row.id),
        run: value => settled(() => {
            runSelect.value = value;
            return onFilter({ target: runSelect });
        }),
        auto: checked => { elements["canvas-auto-refresh"].checked = checked; return onAuto(); },
        interval: minutes => { elements["canvas-refresh-interval"].value = String(minutes); return onInterval(); },
        tick: () => interval?.handler(), cadence: () => interval?.delay,
        hidden: value => { document.hidden = value; },
        reading: () => ({ reader, details }),
        sessionStatus: () => ({ dataHidden: sessionData?.hidden, staleHidden: sessionStale?.hidden }),
        busy: value => { button.disabled = value; },
        lastChecked: () => elements["canvas-last-checked"].textContent,
        search: value => { search.value = value; onSearch({ target: search }); },
        visible: () => rows.filter(row => !row.hidden).map(row => row.dataset.planState),
        visiblePlanIds: () => rows.filter(row => !row.hidden).map(row => row.firstElementChild.dataset.planId),
        empty: () => empty.hidden === false,
        focused: () => focused && scrolled,
        heading };
}

function appStatusRpc(calls, getStatus) {
    return {
        usage: { getMetrics: async () => ({}) },
        metadata: { activity: async () => ({ hasActiveWork: false }) },
        tasks: { list: async () => ({ tasks: [] }) },
        tools: {
            getCurrentMetadata: async () => ({ tools: [{ name: "get_sessions_status" }] }),
            execute: async args => {
                calls.push(args);
                return getStatus();
            },
        },
    };
}

const appStatusResult = sessions => ({ resultType: "success", textResultForLlm: JSON.stringify({ sessions }) });

function overviewCard(html, heading) {
    return [...html.matchAll(/<article class="overview-card[^"]*"[^>]*>([\s\S]*?)<\/article>/g)]
        .map(match => match[1]).find(card => card.includes(heading));
}

if (mode === "activity") {
    const { createWorkerObserver, reportedCredits } = await import(pathToFileURL(join(extensionRoot, "observations.mjs")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    const step = { Id: "1.1", Body: "Build it", Phase: "Phase 1", Status: " " };
    const plan = { PlanId: "abc123", Slug: "activity", Root: consumerRoot, Steps: [step],
        Phases: [{ Title: step.Phase, Completed: 0, Total: 1 }],
        Progress: { Completed: 0, Total: 1 }, Runs: [{ RunId: "run-1" }],
        Planning: { Plan: { Text: "# Plan\n\n## Phase one" } },
        Run: { RunId: "run-1", WriterId: "owner", Runtime: "app", CriteriaMatches: true,
            EventCount: 1, Events: [{ Kind: "dispatch", Outcome: "started", Reason: "Assigned", TimeUtc: "2026-12-12T00:00:00Z" }],
            Assignments: [{ StepId: "1.1", SliceId: "first", SessionId: "worker" }] } };
    test("credit completeness is retained; unavailable is not zero or a premium multiplier", () => {
        assert.deepEqual(reportedCredits({ totalNanoAiu: 0 }), { Status: "unavailable" });
        assert.deepEqual(reportedCredits({ totalPremiumRequestCost: 80 }), { Status: "unavailable" });
        assert.deepEqual(reportedCredits({ totalNanoAiu: 0, aiCreditsStatus: "complete" }), { Status: "complete", Value: 0 });
        assert.deepEqual(reportedCredits({ totalNanoAiu: 12e9, aiCreditsStatus: "partial" }), { Status: "partial", Value: 12 });
        assert.deepEqual(reportedCredits({ totalNanoAiu: -1, aiCreditsStatus: "complete" }), { Status: "unavailable" });
    });
    test("read-only App inspection separates worker marks and parent marks", async () => {
        const calls = [];
        const rpc = {
            tools: { getCurrentMetadata: async () => ({ tools: [{ name: "get_session" }] }),
                execute: async args => { calls.push(args); return JSON.stringify({ id: "worker",
                    name: "Child", session_type: "worktree", path: consumerRoot,
                    awaiting_user_input: true, activity: { status: "idle" } }); } },
        };
        const observe = createWorkerObserver({ sessionId: "viewer", rpc }, async selection => {
            assert.equal(selection.workerOwnerRoot, consumerRoot);
            return { PlanId: "abc123", Steps: [{ ...step, Status: "x" }] };
        });
        const observation = await observe(plan);
        assert.deepEqual(calls, [{ name: "get_session", arguments: { project_session_id: "worker" } }]);
        assert.equal(observation.Workers[0].Steps[0].Status, "x");
        assert.equal(observation.Workers[0].Credits.Status, "unavailable");
        assert.equal(plan.Steps[0].Status, " ");
        const html = renderActivity({ ...plan, Observation: observation });
        assert.match(html, /Done - not reflected in parent/);
        assert.match(html, /Parent checklist<\/dt><dd>Pending/);
        assert.match(html, /Needs input/);
        assert.match(html, /Session AI credits<\/dt><dd>Unavailable/);
        rpc.tools.execute = async () => JSON.stringify({ id: "different", path: consumerRoot });
        assert.match((await observe(plan)).Workers[0].Error, /different identity/);
        rpc.tools.getCurrentMetadata = async () => ({ tools: [{ name: "host_get_session" }] });
        assert.match((await observe(plan)).Workers[0].Error, /not offered/);
        const unavailable = await createWorkerObserver({ sessionId: "offline" }, async () => assert.fail())(plan);
        assert.ok(unavailable.Workers[0].Error);
    });
    test("default-on configurable refresh preserves run and reader state without overlap or hidden reads", async () => {
        const reads = [];
        let readError;
        const context = { instanceId: "activity", workingDirectory: consumerRoot,
            session: { sessionId: "viewer" }, input: { root: consumerRoot, planId: "abc123" } };
        const canvas = createPlanCanvas(o => o, async selection => {
            reads.push(selection.runId);
            if (readError) throw new Error(readError);
            return { ...plan, Run: selection.runId ? plan.Run : null };
        }, () => async () => ({ Workers: [] }));
        const opened = await canvas.open(context);
        try {
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            assert.deepEqual(reads, [undefined]);
            assert.equal(page.snapshot.style.zoom, "100%");
            assert.equal(page.zoomControl("reset").disabled, true);
            for (let i = 0; i < 20; i++) page.zoom("out");
            assert.equal(page.snapshot.style.zoom, "50%");
            assert.equal(page.zoomControl("out").disabled, true);
            for (let i = 0; i < 30; i++) page.zoom("in");
            assert.equal(page.snapshot.style.zoom, "200%");
            assert.equal(page.zoomControl("in").disabled, true);
            assert.equal(page.zoomControl("level").textContent, "200%");
            page.zoom("reset");
            page.zoom("in");
            assert.equal(page.snapshot.style.zoom, "110%");
            assert.equal(page.zoomControl("reset").disabled, false);
            assert.equal(page.zoomControl("out").disabled, false);
            assert.equal(page.zoomControl("in").disabled, false);
            assert.deepEqual(page.requests, [], "Zoom must not call the provider");
            assert.deepEqual(page.activePanels(), ["canvas-panel-checklist"]);
            const phase = () => page.reading().details.find(detail => detail.className === "phase");
            assert.equal(phase().open, true, "Checklist steps are visible by default");
            assert.match(page.snapshot.innerHTML, /<details class="phase" open>[\s\S]*?<strong>1\.1<\/strong> Build it/);
            phase().open = false;
            page.tabKey("checklist", "ArrowRight");
            assert.deepEqual(page.selectedTabs(), ["canvas-tab-sessions"]);
            assert.deepEqual(page.activePanels(), ["canvas-panel-sessions"]);
            assert.equal(page.tabFocus(), "canvas-tab-sessions");
            await page.tab("history");
            assert.deepEqual(page.activePanels(), ["canvas-panel-history"]);
            assert.deepEqual(reads, [undefined], "Tab changes are local");
            assert.equal(page.cadence(), 60000);
            for (const minutes of [2, 5, 10, 1]) {
                page.interval(minutes);
                assert.equal(page.cadence(), minutes * 60000);
            }
            await page.openDocument("artifact-plan");
            assert.deepEqual(page.activePanels(), ["canvas-panel-documents"]);
            page.reading().reader.scrollTop = 123;
            const sources = () => page.reading().details.find(detail => detail.querySelector().textContent === "Source and checklist details");
            sources().open = true;
            page.auto(true);
            assert.equal(page.cadence(), 60000);
            page.hidden(true);
            await page.tick();
            page.hidden(false);
            page.busy(true);
            await page.tick();
            assert.equal(reads.length, 1);
            page.busy(false);
            await page.tick();
            assert.equal(page.reading().reader.scrollTop, 123);
            assert.equal(page.snapshot.style.zoom, "110%", "Zoom survives navigation and snapshot replacement");
            assert.equal(sources().open, true);
            assert.equal(phase().open, false, "Refresh keeps a manually collapsed phase closed");
            assert.deepEqual(page.document().selected, ["artifact-plan"]);
            assert.deepEqual(page.activePanels(), ["canvas-panel-documents"], "Auto-refresh keeps the active tab");
            await page.tab("history");
            await page.run("run-1");
            assert.equal(reads.at(-1), "run-1");
            assert.match(page.snapshot.innerHTML, /Recorded assignments/);
            assert.deepEqual(page.document().selected, ["canvas-run-journal"]);
            assert.deepEqual(page.activePanels(), ["canvas-panel-history"]);
            await page.tick();
            assert.equal(reads.at(-1), "run-1");
            assert.match(page.snapshot.innerHTML, /value="run-1" selected/);
            assert.equal((await fetch(new URL("run/unknown", opened.url), {
                method: "POST", headers: { "X-Skalary-Canvas-Run": "1" },
            })).status, 404);
            await page.run("");
            assert.equal(reads.at(-1), undefined);
            page.auto(false);
            assert.equal(page.cadence(), undefined);
            page.interval(5);
            assert.equal(page.cadence(), undefined);
            page.auto(true);
            assert.equal(page.cadence(), 300000);
            await page.click();
            assert.equal(page.cadence(), 300000);
            page.auto(false);
            assert.equal(page.status.textContent, "");
            readError = "Plan reader exceeded the 30-second limit.";
            await page.click();
            assert.match(page.snapshot.innerHTML, /Plan reader exceeded the 30-second limit/);
            assert.doesNotMatch(page.snapshot.innerHTML, /Recorded assignments/);
        } finally { await canvas.onClose(context); }
    });
} else if (mode === "auto-open") {
    const { createCanvas } = await import(pathToFileURL(join(canvasSdkRoot, "extension.js")));
    const { createPlanCanvas, readPlan } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("workflow auto-open honors the preference, keeps Change plan and never selects a run", async () => {
        const home = join(consumerRoot, "fixture-copilot-home");
        await mkdir(home);
        const config = join(home, "skalary-canvas.json");
        const previousHome = process.env.COPILOT_HOME;
        process.env.COPILOT_HOME = home;
        const id = "10000000-0000-4000-8000-000000000001";
        const rpc = appStatusRpc([], () => appStatusResult([{ id, name: "Current session" }]));
        const ctx = { instanceId: "auto-open", session: { sessionId: id, rpc, workspacePath: home },
            workingDirectory: consumerRoot, input: { root: consumerRoot, planId: "abc123", autoOpen: true, workflow: "ci" } };
        const [inventory, plan] = await Promise.all([
            readPlan({ root: consumerRoot }, consumerRoot),
            readPlan({ root: consumerRoot, planId: "abc123" }, consumerRoot),
        ]);
        const canvas = createPlanCanvas(createCanvas, async selection => ({
            ...(selection.planId ? plan : inventory),
        }));
        try {
            const opened = await canvas.open(ctx);
            const html = await (await fetch(opened.url)).text();
            assert.match(html, /id="canvas-plan-title"[^>]*>abc123/);
            assert.match(html, /<summary id="canvas-plan-picker-summary">Change plan<\/summary>/);
            assert.match(html, /No runs recorded for this plan/);
            assert.match(html, /<footer[\s\S]*\/skalary-config disable planning canvas auto-open[\s\S]*\/skalary-config enable planning canvas auto-open/);
            assert.equal((await canvas.open(ctx)).url, opened.url);
            const link = JSON.parse(await readFile(join(home, "files", "skalary-linked-plan.json"), "utf8"));
            assert.equal(link.planId, "abc123");
            assert.equal(link.workflow, "ci");
            const linked = { ...ctx, instanceId: "linked", input: {} };
            const reopened = await canvas.open(linked);
            try {
                assert.match(await (await fetch(reopened.url)).text(), /<summary id="canvas-plan-picker-summary">Change plan<\/summary>/);
            } finally { await canvas.onClose(linked); }
            await writeFile(config, '{"autoOpen":false}');
            await assert.rejects(canvas.open(ctx), /auto-open is disabled/);
            assert.equal((await fetch(opened.url)).status, 200);
            await writeFile(config, '{"autoOpen":"false"}');
            await assert.rejects(canvas.open(ctx), /Boolean autoOpen field/);
            const manual = await canvas.open({ ...ctx, input: { root: consumerRoot, planId: "abc123" } });
            assert.match(await (await fetch(manual.url)).text(), /id="canvas-plan-title"[^>]*>abc123/);
            await writeFile(config, '{"autoOpen":true}');
            await assert.rejects(canvas.open({ ...ctx, input: { ...ctx.input, root: home } }), /current Git worktree/);
            const reenabled = await canvas.open(ctx);
            assert.match(await (await fetch(reenabled.url)).text(), /<summary id="canvas-plan-picker-summary">Change plan<\/summary>/);
        } finally {
            if (previousHome === undefined) delete process.env.COPILOT_HOME;
            else process.env.COPILOT_HOME = previousHome;
            await canvas.onClose(ctx);
        }
    });
} else if (mode === "session-overview-open") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("bare and selected-plan refresh observe only the current App session and direct children", async () => {
        const viewer = "10000000-0000-4000-8000-000000000001";
        const rows = [
            { id: viewer, name: "Fixture parent", activity: { status: "idle" } },
            { id: "10000000-0000-4000-8000-000000000002", name: "Build <child>",
                coordinating_creator_session_id: viewer, activity: { status: "busy", busy_for_seconds: 12 },
                branch: "fixture/<build>", mode: "autopilot" },
            { id: "10000000-0000-4000-8000-000000000003", name: "Input child",
                coordinating_creator_session_id: viewer, activity: { status: "idle" }, awaiting_user_input: true,
                awaiting_input: { questions: [{ question: "Private fixture prompt" }] }, mode: "Unsupported mode" },
            { id: "10000000-0000-4000-8000-000000000004", name: "Unrelated session",
                creator_session_id: viewer, activity: { status: "busy" } },
            { name: "Unidentified session", coordinating_creator_session_id: viewer },
        ];
        let sessions = rows;
        const calls = [];
        const rpc = appStatusRpc(calls, () => appStatusResult(sessions));
        const ctx = { instanceId: "session-overview", session: { sessionId: viewer, rpc }, workingDirectory: consumerRoot };
        const canvas = createPlanCanvas(o => o);
        const excludesUnscopedData = html => assert.doesNotMatch(html,
            /Unrelated session|Unidentified session|Private fixture prompt|New private fixture prompt/);
        try {
            const opened = await canvas.open(ctx);
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            const html = () => page.snapshot.innerHTML;
            const build = () => overviewCard(html(), "<h4>Build &lt;child&gt;</h4>");
            const input = () => overviewCard(html(), "<h4>Input child</h4>");
            assert.match(html(), /id="canvas-session-overview-heading">Sessions/);
            assert.match(overviewCard(html(), ">Current session</h3>"), /Fixture parent<\/h4>\s*<span[^>]*>Idle/);
            assert.match(build(), /Working[\s\S]*Branch: <code>fixture\/&lt;build&gt;<\/code>[\s\S]*Mode: Autopilot[\s\S]*Current busy period: 0m 12s/);
            assert.match(input(), /Idle[\s\S]*Needs input/);
            assert.doesNotMatch(input(), /Branch:|Unsupported mode|Current busy period/);
            assert.match(overviewCard(html(), ">Current session</h3>"), /Runtime subagents[\s\S]*None reported/);
            assert.doesNotMatch(html(), /id="canvas-plan-title"|id="canvas-run"/);
            excludesUnscopedData(html());
            assert.deepEqual(calls, [{ name: "get_sessions_status", arguments: {} }]);

            rows[1].activity.busy_for_seconds = 37;
            rows[1].awaiting_input = { questions: [{ question: "New private fixture prompt" }] };
            await page.click();
            assert.match(page.lastChecked(), /Sessions checked/);
            assert.match(build(), /Working[\s\S]*Needs input[\s\S]*Current busy period: 0m 37s/);
            excludesUnscopedData(page.snapshot.innerHTML);

            await page.choose("abc123");
            assert.match(page.snapshot.innerHTML, /id="canvas-plan-title"[^>]*>abc123/);
            assert.match(page.snapshot.innerHTML, /No runs recorded for this plan/);
            assert.match(page.snapshot.innerHTML, /Fixture parent/);
            rows[1].activity = { status: "idle" };
            delete rows[1].awaiting_input;
            await page.click();
            assert.match(build(), />Idle</);
            assert.doesNotMatch(build(), /Needs input|Current busy period/);
            assert.match(input(), /Idle[\s\S]*Needs input/);
            assert.match(page.snapshot.innerHTML, /No runs recorded for this plan/);
            excludesUnscopedData(page.snapshot.innerHTML);
            assert.deepEqual(calls, Array.from({ length: 3 }, () => ({ name: "get_sessions_status", arguments: {} })));

            sessions = rows.slice(1);
            await page.click();
            assert.match(page.snapshot.innerHTML, /The current session could not be verified in App status/);
            assert.doesNotMatch(page.snapshot.innerHTML, /Fixture parent|Build &lt;child&gt;|Input child/);
            assert.match(page.snapshot.innerHTML, /id="canvas-plan-title"[^>]*>abc123/);
        } finally { await canvas.onClose(ctx); }
    });
    test("only freshly scoped children can be focused and retain explicit reports", async () => {
        const current = "10000000-0000-4000-8000-000000000001";
        const childId = "10000000-0000-4000-8000-000000000002";
        const unrelated = "10000000-0000-4000-8000-000000000003";
        const rows = [{ id: current, name: "Parent" },
            { id: childId, name: "Child", coordinating_creator_session_id: current },
            { id: unrelated, name: "Unrelated" }];
        let sessions = rows;
        const rpc = appStatusRpc([], () => appStatusResult(sessions));
        const statusRead = rpc.tools.execute;
        const focused = [];
        rpc.tools.getCurrentMetadata = async () => ({ tools: [{ name: "get_sessions_status" }, { name: "navigate_to" }] });
        rpc.tools.execute = async args => {
            if (args.name !== "navigate_to") return statusRead(args);
            focused.push(args.arguments.id);
            return { resultType: "success" };
        };
        const ctx = { instanceId: "child-focus", session: { sessionId: current, rpc }, workingDirectory: consumerRoot };
        const canvas = createPlanCanvas(o => o, async () => ({ Status: "ready", Plans: [] }));
        const opened = await canvas.open(ctx);
        try {
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            const focusChild = id => fetch(new URL(`focus/${id}`, opened.url), {
                method: "POST", headers: { "X-Skalary-Canvas-Focus": "1" },
            });
            const action = canvas.actions.find(item => item.name === "show_child_progress");
            const progress = input => action.handler({ ...ctx, input });
            await assert.rejects(progress({ sessionId: unrelated, assignment: "Not coordinated" }), /not a verified/);
            await progress({ sessionId: childId, assignment: "Step 1.1", report: {
                text: "Checked <fixture>", reportedAt: "2026-01-03T02:05:00Z",
            } });
            const annotated = overviewCard(await (await fetch(opened.url)).text(), "<h4>Child</h4>");
            assert.match(annotated, /Assigned:[\s\S]*Step 1.1[\s\S]*Checked &lt;fixture&gt;[\s\S]*2026-01-03 02:05:00 UTC/);
            assert.equal((await focusChild(unrelated)).status, 404);
            assert.equal((await focusChild(childId)).status, 204);
            sessions = rows.filter(row => row.id !== childId);
            assert.equal((await focusChild(childId)).status, 409);
            assert.deepEqual(focused, [childId]);
            await page.click();
            sessions = rows;
            await page.click();
            assert.doesNotMatch(overviewCard(page.snapshot.innerHTML, "<h4>Child</h4>"), /Checked &lt;fixture&gt;/);
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "session-overview-scope") {
    const { createCanvas } = await import(pathToFileURL(join(canvasSdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("verified descendants are nested with attention first and plan and session failures stay separate", async () => {
        const id = n => `10000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
        const row = (n, name, parent, fields) => ({
            id: id(n), name, activity: { status: "idle" },
            ...(parent ? { coordinating_creator_session_id: id(parent) } : {}), ...fields,
        });
        const current = row(1, "Fixture parent");
        const rows = [
            row(3, "Quiet child", 1),
            row(5, "Quiet grandchild", 2),
            row(2, "Approval child", 1, { awaiting_plan_approval: true,
                pending_plan: { summary: "PRIVATE STATUS plan summary" } }),
            row(4, "Attention grandchild", 2, { awaiting_user_input: true,
                awaiting_input: { questions: [{ question: "PRIVATE STATUS question" }] },
                repository_trust: { reason: "PRIVATE STATUS trust reason" }, was_interrupted: true,
                last_error: { message: "PRIVATE STATUS runtime error" } }),
            current,
            row(6, "Excluded detached", null, { creator_session_id: id(1) }),
            row(7, "Excluded unrelated peer"),
            row(8, "Excluded orphan", 99),
            row(9, "Excluded cycle one", 10),
            row(10, "Excluded cycle two", 9),
            row(11, "Excluded ambiguous parent", 1),
            row(11, "Excluded other parent", 7),
            row(12, "Excluded descendant of duplicate", 11),
            { name: "Excluded invalid identity", id: 13, coordinating_creator_session_id: id(1) },
        ];
        let result = appStatusResult(rows);
        const calls = [];
        const rpc = appStatusRpc(calls, () => result);
        const ctx = { instanceId: "session-overview-scope", session: { sessionId: current.id, rpc },
            workingDirectory: consumerRoot, input: { root: consumerRoot, planId: "abc123" } };
        const canvas = createPlanCanvas(createCanvas);
        const planPath = join(sdkRoot, "plan.md");
        const designPath = join(sdkRoot, "assets", "design.md");
        try {
            const opened = await canvas.open(ctx);
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            const html = () => page.snapshot.innerHTML;
            const coordinated = () => page.reading().details.find(detail => detail.id === "canvas-coordinated-sessions");
            await page.tab("sessions");
            assert.deepEqual(page.activePanels(), ["canvas-panel-sessions"]);
            assert.equal(coordinated().open, true);
            assert.match(html(), /<h4>Approval child<\/h4>[\s\S]*?<\/article><ul[^>]*><li><article[^>]*>\s*<header[^>]*><h4>Attention grandchild/);
            assert.match(html(), /<h4>Quiet grandchild<\/h4>[\s\S]*?<\/article><\/li><\/ul><\/li><li><article[^>]*>\s*<header[^>]*><h4>Quiet child/);
            assert.match(overviewCard(html(), "<h4>Approval child</h4>"), /Plan approval pending/);
            assert.match(overviewCard(html(), "<h4>Attention grandchild</h4>"), /Idle[\s\S]*Needs input[\s\S]*Repository trust decision[\s\S]*Interrupted[\s\S]*Session error/);
            assert.match(html(), /id="canvas-app-observed" datetime="\d{4}-\d\d-\d\dT/);
            assert.match(html(), /Idle does not mean work is done/);
            assert.doesNotMatch(html(), /Excluded |PRIVATE STATUS/);

            coordinated().open = false;
            result = appStatusResult([current]);
            await page.click();
            assert.equal(coordinated().open, false, "refresh keeps coordinated sessions collapsed");
            assert.deepEqual(page.activePanels(), ["canvas-panel-sessions"]);
            assert.match(overviewCard(html(), ">Current session</h3>"), /Fixture parent/);
            assert.match(html(), /class="overview-card tile-source">No visible coordinated sessions\.<\/p>/);
            assert.doesNotMatch(html(), /Approval child|Attention grandchild|App session status could not be read/);

            result = { resultType: "failure", error: "PRIVATE STATUS refusal detail" };
            await writeFile(designPath, "# Independent plan update\n", { encoding: "utf8", flag: "wx" });
            await page.click();
            assert.match(html(), /App session status could not be read/);
            assert.doesNotMatch(html(), /No visible coordinated sessions|Fixture parent|PRIVATE STATUS/);
            assert.match(html(), /Independent plan update/);
            assert.match(html(), /Verified criteria baseline/);

            result = appStatusResult([current, row(14, "Fresh child during plan failure", 1, {
                activity: { status: "busy", busy_for_seconds: 24 },
            })]);
            const moved = `${planPath}.hidden`;
            await rename(planPath, moved);
            try {
                await page.click();
                assert.match(overviewCard(html(), "<h4>Fresh child during plan failure</h4>"),
                    /Working[\s\S]*Current busy period: 0m 24s/);
                assert.match(html(), /Stale \/ unverified snapshot/);
                assert.match(html(), /Independent plan update/);
                assert.doesNotMatch(html(), /App session status could not be read/);
            } finally { await rename(moved, planPath); }
            assert.deepEqual(calls, Array.from({ length: 4 }, () => ({ name: "get_sessions_status", arguments: {} })));
            assert.deepEqual(page.sessionStatus(), { dataHidden: false, staleHidden: true });

            await canvas.onClose(ctx);
            await page.click();
            assert.match(page.status.textContent, /provider unavailable/i);
            assert.deepEqual(page.sessionStatus(), { dataHidden: true, staleHidden: false });
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "session-overview-agent-cards") {
    const { createCanvas } = await import(pathToFileURL(join(canvasSdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("session and runtime cards surface summaries before plan selection and keep reported details on demand", async () => {
        const current = { id: "10000000-0000-4000-8000-000000000001", name: "Fixture parent", activity: { status: "busy" } };
        const child = { id: "10000000-0000-4000-8000-000000000002", name: "App child", activity: { status: "idle" },
            coordinating_creator_session_id: current.id };
        const longActivity = `Inspect <script> markup ${"while checking evidence ".repeat(10)}last activity detail`;
        const calls = [];
        let usageReads = 0;
        let taskReads = 0;
        let metrics = { aiCreditsStatus: "complete", totalNanoAiu: 2e9,
            agentMetrics: { reviewer: { totalNanoAiu: 1e9, invocationCount: 2,
                modelMetrics: { first: { aiCreditsStatus: "complete" }, second: { aiCreditsStatus: "unavailable" } } } } };
        const tasks = [
            { id: "review", type: "agent", displayName: "Runtime reviewer", status: "completed", resolvedModel: "fixture-model",
                activeTimeMs: 64000, result: `<img src=x> Latest fixture result ${"x".repeat(530)}not retained`,
                error: "Fixture agent error <b>" },
            { id: "pending", type: "agent", description: "Pending agent", status: "idle" },
            { id: "shell", type: "shell", description: "Unrelated runtime task" },
        ];
        const rpc = appStatusRpc(calls, () => appStatusResult([current, child]));
        rpc.usage.getMetrics = async () => { usageReads++; return metrics; };
        rpc.tasks.list = async () => { taskReads++; return { tasks }; };
        rpc.tasks.getProgress = async ({ id }) => id === "review" ? { progress: { latestIntent: longActivity } } : {};
        const ctx = { instanceId: "agent-cards", session: { sessionId: current.id, rpc }, workingDirectory: consumerRoot };
        const canvas = createPlanCanvas(createCanvas);
        const cards = html => [...html.matchAll(/<li class="runtime-agent">([\s\S]*?)<\/li>/g)].map(match => match[1]);
        try {
            const opened = await canvas.open(ctx);
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            assert.deepEqual(page.activePanels(), ["canvas-panel-sessions"]);
            const html = () => page.snapshot.innerHTML;
            assert.match(overviewCard(html(), ">Current session</h3>"), /Fixture parent<\/h4>[\s\S]*>Working</);
            assert.match(html(), /Viewing-session credits: <strong>2 AI credits<\/strong>/);
            assert.match(html(), /Credits by configured agent[\s\S]+reviewer<\/dt><dd>1 AI credits \(reported subtotal\) across 2 invocations/);
            assert.match(overviewCard(html(), "<h4>App child</h4>"), />Idle</);
            assert.doesNotMatch(html(), /id="canvas-plan-title"|id="canvas-run"|Unrelated runtime task|<script>|<img|not retained/);
            const [review, pending] = cards(html());
            assert.equal(cards(html()).length, 2);
            const [visibleReview, details] = review.split("<details");
            assert.match(visibleReview, /Runtime reviewer<\/h5><span class="overview-badge">completed/);
            assert.match(visibleReview, /Latest activity: Inspect &lt;script&gt; markup .+\.\.\.<\/p>/);
            assert.doesNotMatch(visibleReview, /last activity detail|fixture-model|fixture result|Fixture agent error|Active time/);
            assert.match(details, /^ id="canvas-agent-details-[\w-]+"><summary>Agent details<\/summary>/);
            assert.match(details, /Active time<\/dt><dd>1m 4s/);
            assert.match(details, /Model<\/dt><dd>fixture-model/);
            assert.match(details, /Invocation AI credits<\/dt><dd>Unavailable/);
            assert.match(details, /last activity detail/);
            assert.match(details, /&lt;img src=x&gt; Latest fixture result/);
            assert.match(details, /Fixture agent error &lt;b&gt;/);
            assert.match(pending, /Pending agent<\/h5><span class="overview-badge">idle/);
            assert.match(pending, /Latest activity: Unavailable/);
            assert.match(pending, /Active time<\/dt><dd>Unavailable[\s\S]+Model<\/dt><dd>Unavailable/);
            assert.doesNotMatch(review + pending, /[12] AI credits/);

            await page.choose("abc123");
            assert.match(html(), /No runs recorded for this plan/);
            assert.match(overviewCard(html(), ">Current session</h3>"), /Runtime subagents/);
            await page.openDocument("artifact-plan");
            const agentDetails = () => page.reading().details.filter(detail => detail.id?.startsWith("canvas-agent-details-"));
            const [first, second] = agentDetails();
            first.open = true;
            assert.deepEqual([usageReads, taskReads, calls.length], [1, 1, 1]);
            assert.equal(second.open, false);

            metrics = { totalNanoAiu: 9e9, totalPremiumRequestCost: 17 };
            await page.click();
            assert.match(html(), /Viewing-session credits: <strong>Unavailable<\/strong>/);
            assert.match(html(), /No configured-agent usage reported/);
            assert.doesNotMatch(html(), /9 AI credits|17 AI credits/);
            assert.deepEqual([usageReads, taskReads, calls.length], [2, 2, 2]);
            assert.deepEqual(agentDetails().map(detail => detail.open), [true, false]);
            assert.deepEqual(page.document().selected, ["artifact-plan"]);
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "references") {
    test("Markdown renders structure without active content; every contents link resolves", () => {
        const text = `# Overview

**Strong** and *emphasis* with \`inline <code>\`.

1. First
2. Second

- [x] Complete
- [ ] Pending

> Quoted context

| Criterion | Result |
| --- | --- |
| REQ-1 | Ready |

\`\`\`js
const value = "<script>";
\`\`\`

[run](javascript:alert(1)) [remote](https://example.invalid)
![remote image](https://example.invalid/image.png)

<img src=x onerror=alert(1)>
<iframe src="https://example.invalid"></iframe>
<script>alert(1)</script>`;
        const rendered = renderMarkdown(text);
        for (const element of ["h3", "strong", "em", "code", "ol", "ul", "blockquote", "table", "th", "td", "pre"]) {
            assert.match(rendered, new RegExp(`<${element}(?:>| )`));
        }
        assert.match(rendered, /<input checked="" disabled="" type="checkbox">/);
        assert.match(rendered, /<input disabled="" type="checkbox">/);
        assert.match(rendered, /&lt;script&gt;/);
        assert.doesNotMatch(rendered, /<a\b|<img\b|<iframe\b|<script\b|<[^>]+\son\w+=/i);
        const contract = renderMarkdown('<!-- metadata -->\n\n<details><summary>Contract & intent</summary>\n\n**Read me**\n\n</details>');
        assert.match(contract, /<details class="markdown-details"><summary>Contract &amp; intent<\/summary>/);
        assert.match(contract, /<strong>Read me<\/strong>/);
        assert.doesNotMatch(contract, /metadata/);
        assert.doesNotMatch(renderMarkdown('<details open ontoggle="alert(1)">'), /<details/);
        const html = renderPlan({ PlanId: "abc123", Slug: "readable", Progress: { Completed: 0, Total: 1 }, Intent: text });
        assertReadOnlyHtml(html);
        const targets = [...html.matchAll(/<a href="#([^"]+)"/g)].map(match => match[1]);
        assert.equal(targets.length, 1);
        for (const id of targets) {
            assert.equal([...html.matchAll(new RegExp(`id="${id}"`, "g"))].length, 1);
        }
    });
    test("canonical identity is paired with the readable slug, and plan content remains inert", () => {
        const plan = {
            PlanId: "abc123", Slug: "intent", Root: consumerRoot,
            FolderName: "standalone-2026-12-03-abc123-intent",
            Baseline: null, BaselineError: "Uncommitted criteria",
            Progress: { Completed: 0, Total: 3 },
            Intent: '<script>globalThis.compromised=true</script>\n[run](javascript:alert(1))\n```mermaid\nclick X "https://example.invalid"\n```',
        };
        assert.equal(planLabel(plan), "abc123 \u2014 intent");
        const html = renderPlan(plan);
        assert.match(html, /<title>abc123 \u2014 intent<\/title>/);
        assert.match(html, /<h1 tabindex="-1">abc123 \u2014 intent<\/h1>/);
        assert.match(html, /Draft \/ unverified criteria/);
        assert.match(html, /&lt;script&gt;/);
        assertReadOnlyHtml(html);
        assert.match(html, /Freshness is unverified/);
        assert.match(html, /not accepted work/);
    });
    test("Mermaid previews have distinct light and dark palettes without active content, and invalid fences show source", () => {
        const flow = 'flowchart TD\nA["Windows & workspace"] --> B["Cluster"]\nclick A "https://example.invalid/never-load"';
        const sequence = "sequenceDiagram\nOperator->>Canvas: Open plan";
        const broken = "flowchart TD\nA[Unclosed";
        const text = [
            `\`\`\`mermaid\n${flow}\n\`\`\``,
            `\`\`\`Mermaid\n${sequence}\n\`\`\``,
            `\`\`\`mermaid\n${broken}\n\`\`\``,
            `\`\`\`text\n${flow}\n\`\`\``,
            `\`\`\`mermaid\n${"x".repeat(12001)}\n\`\`\``,
        ].join("\n\n");
        const html = renderPlan({
            PlanId: "abc123", Slug: "readable", Progress: { Completed: 0, Total: 0 },
            Planning: { Design: { Source: "assets/design.md", Text: text } },
        });
        const images = [...html.matchAll(/<img src="data:image\/svg\+xml;base64,([^"]+)" [^>]*class="mermaid-(light|dark)">/g)]
            .map(([, data, tone]) => ({ svg: Buffer.from(data, "base64").toString("utf8"), tone }));
        assert.deepEqual(images.map(image => image.tone), ["light", "dark", "light", "dark"]);
        for (const { svg, tone } of images) {
            assert.ok(svg.includes(tone === "light" ? "#f0f1fe" : "#23254a"), `expected ${tone} Mermaid palette`);
            assert.doesNotMatch(svg, /example\.invalid|<a\b/);
        }
        for (const { svg } of images.slice(0, 2)) {
            assert.match(svg, /<svg\b[^>]*class="mermaid mermaid-flowchart"/);
            assert.match(svg, /Windows &amp;/);
            assert.match(svg, /workspace/);
            assert.match(svg, /Cluster/);
        }
        for (const { svg } of images.slice(2)) {
            assert.match(svg, /<svg\b[^>]*class="mermaid mermaid-sequence"/);
            assert.match(svg, /Open plan/);
        }
        assert.match(html, /<details id="artifact-design-mermaid-1"><summary>Mermaid source<\/summary><pre><code class="language-mermaid">flowchart TD/);
        assert.match(html, /<details id="artifact-design-mermaid-2"><summary>Mermaid source/);
        assert.match(html, /Could not render this diagram\. Showing Mermaid source\.<\/p><pre><code class="language-mermaid">flowchart TD\nA\[Unclosed/);
        assert.match(html, /Diagram too large to preview\. Showing Mermaid source\./);
        assert.match(html, /<pre><code class="language-text">flowchart TD/);
        assertReadOnlyHtml(html);
    });
} else if (mode === "saved-reviews") {
    const runs = [
        { Id: "design-clean", Kind: "dr", Status: "complete", Title: "Completed design" },
        { Id: "code-running", Kind: "cr", Status: "running", Title: "Pending code review" },
    ];
    const report = { Source: "assets/reviews/phase-1.md", Text: "# SAVED REVIEW FIXTURE" };
    const error = "Saved plan reviews unavailable: fixture error";
    for (const [label, savedReports, savedError] of [
        ["saved report", [report], null],
        ["read error only", [], error],
        ["no saved content", [], null],
    ]) {
        test(`${label} is independent of zero, one or several structured runs`, async () => {
            for (const count of [0, 1, runs.length]) {
                const html = renderPlan({
                    PlanId: "abc123", Slug: "saved-reviews", Progress: { Completed: 0, Total: 1 },
                    Reviews: { Runs: runs.slice(0, count) }, SavedReviews: savedReports, SavedReviewsError: savedError,
                });
                const groups = [...html.matchAll(/<summary>Saved plan reports \((\d+)\)<\/summary>/g)];
                assert.equal(groups.length, savedReports.length || savedError ? 1 : 0, `${count} structured runs`);
                assert.equal(html.split("SAVED REVIEW FIXTURE").length - 1, savedReports.length);
                assert.equal(html.split(error).length - 1, Number(Boolean(savedError)));
                if (!groups.length) continue;

                assert.equal(Number(groups[0][1]), savedReports.length);
                const drawerStart = html.indexOf('<dialog id="canvas-history-drawer"');
                const sectionStart = html.indexOf('<section id="canvas-review-history"');
                assert.ok(drawerStart >= 0 && sectionStart > drawerStart);
                assert.ok(groups[0].index < html.indexOf("</section>", sectionStart));
                const beforeGroup = html.slice(sectionStart, groups[0].index);
                assert.equal([...beforeGroup.matchAll(/<details\b/g)].length,
                    [...beforeGroup.matchAll(/<\/details>/g)].length + 1,
                    "The saved group must not be nested in a structured run");

                const page = mountRefresh(html, "http://127.0.0.1:1/");
                await page.openDocument("canvas-review-history");
                assert.deepEqual(page.document().selected, ["canvas-review-history"]);
                await page.reviewFilter("kind", "dr");
                assert.deepEqual(page.visibleReviews(), count ? ["design-clean"] : []);
                await page.reviewFilter("focus", "attention");
                assert.deepEqual(page.visibleReviews(), []);
            }
        });
    }
} else if (mode === "bounded-review-history") {
    test("the drawer reports omissions without losing local access, saved reports or independent sources", async () => {
        const { Untruncated, Over, Failed } = JSON.parse(await readFile(consumerRoot, "utf8"));
        for (const Reviews of Untruncated) {
            const html = renderPlan(null, "initial", { Status: "ready", Plans: [], Reviews });
            assert.doesNotMatch(html, /older records omitted/);
            assert.match(html, /Saved locally:/);
        }
        const notice = "Showing 8 of 10 review records by latest file update. 2 older records omitted; their contents were not checked.";
        const html = renderPlan(Over);
        const drawer = html.slice(html.indexOf('<dialog id="canvas-history-drawer"'));
        assert.ok(drawer.includes(notice));
        assert.ok(drawer.includes(`Saved locally: <code>${Over.Reviews.Directory}</code>`));
        assert.match(drawer, /BOUNDED SAVED REPORT/);
        const page = mountRefresh(html, "http://127.0.0.1:1/");
        await page.openDocument("canvas-review-history");
        assert.deepEqual(page.document().selected, ["canvas-review-history"]);
        await page.reviewFilter("kind", "dr");
        assert.deepEqual(page.visibleReviews(), ["tie-a"]);

        const overview = {
            App: { Unavailable: "Independent session fixture" },
            Runtime: { AgentUsage: [], Tasks: [] },
        };
        for (const failed of Failed) {
            const errorView = renderPlan(failed, "initial", null, overview);
            assert.match(errorView, /Review history unavailable:/);
            assert.match(errorView, /One running implementation/);
            assert.match(errorView, /BOUNDED SAVED REPORT/);
            assert.match(errorView, /Independent session fixture/);
            assert.doesNotMatch(errorView, /older records omitted|Saved locally:/);
        }
    });
} else if (mode === "review-history") {
    test("one review entry point opens complete reports and all disposition trails with scoped filters", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const html = renderPlan(plan);
        assertReadOnlyHtml(html);
        assert.equal([...html.matchAll(/id="canvas-review-history-trigger"/g)].length, 1);
        const outsideDrawer = html.slice(0, html.indexOf('<dialog id="canvas-history-drawer"'));
        assert.doesNotMatch(outsideDrawer, /DR: Design boundaries|Earlier agent reason|FULL DR RESULT/);
        assert.match(html, /DR: Design boundaries/);
        assert.match(html, /FULL DR RESULT/);
        assert.match(html, /Rejected finding retained/);
        assert.match(html, /Earlier agent reason/);
        assert.match(html, /Later explicit operator choice/);
        assert.match(html, /Decision trail \(2\)/);
        assert.match(html, /needs-operator/);
        assert.match(html, /No decision recorded/);
        assert.match(html, /Saved plan reports \(1\)/);
        assert.match(html, /LEGACY SAVED REPORT/);
        assert.match(html, /&lt;script&gt;/);
        assert.doesNotMatch(html, /href="(?:https:|command:|javascript:)/);
        const page = mountRefresh(html, "http://127.0.0.1:1/");
        await page.openDocument("canvas-review-history");
        assert.deepEqual(page.document().selected, ["canvas-review-history"]);
        await page.reviewFilter("kind", "dr");
        assert.deepEqual(page.visibleReviews(), ["design-one"]);
        await page.reviewFilter("kind", "cr");
        assert.deepEqual(page.visibleReviews().sort(), ["code-clean", "code-unfinished"]);
        await page.reviewFilter("focus", "attention");
        assert.deepEqual(page.visibleReviews(), ["code-unfinished"]);
        const bare = renderPlan(null, "initial", { Status: "ready", Plans: [], Reviews: plan.Reviews });
        const noPlan = mountRefresh(bare, "http://127.0.0.1:1/");
        await noPlan.openDocument("canvas-review-history");
        assert.deepEqual(noPlan.document().selected, ["canvas-review-history"]);
        assert.match(bare, /FULL DR RESULT/);
        const failed = renderPlan(null, "initial", { Status: "empty", Plans: [], Reviews: { Runs: [], Error: "Unreadable history" } });
        assert.match(failed, /History unavailable/);
        assert.match(failed, /Unreadable history/);
        assert.doesNotMatch(failed, /FULL DR RESULT/);
    });
} else if (mode === "review-history-tool") {
    test("native review tool retains large reports and refuses replacement", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const { createReviewHistoryTool } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
        const tool = createReviewHistoryTool();
        const record = async entry => {
            const result = await tool.handler({ root: plan.Root, planId: plan.PlanId, entry },
                { sessionId: "00000000-0000-0000-0000-000000000001" });
            assert.equal(result.resultType, "success");
            return JSON.parse(result.textResultForLlm);
        };
        const started = await record({ Action: "start", Kind: "cr", Title: "Native tool fixture", Scope: "Selected source", Source: plan.Baseline.BaselineCommit });
        const report = "Large report \u2014 Unicode remains intact.\n".repeat(2000);
        await record({ Action: "result", Id: started.Id, Verdict: "findings", Report: report,
            Findings: [{ Id: "F1", Text: "Native input is bounded and not a command argument." }] });
        await record({ Action: "decision", Id: started.Id, FindingId: "F1", Actor: "agent", Outcome: "fixed", Reason: "The tool uses stdin." });
        const persisted = JSON.parse(await readFile(started.Path, "utf8"));
        assert.equal(persisted.Report, report);
        assert.equal(persisted.PlanId, plan.PlanId);
        assert.equal(persisted.Decisions[0].Reason, "The tool uses stdin.");
        await assert.rejects(record({ Action: "result", Id: started.Id, Verdict: "clean", Report: "Overwrite", Findings: [] }),
            /cannot be replaced/);
    });
} else if (mode === "planning") {
    test("owner records preserve pending and disposed wording, with contextual inert RFC/capture", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const html = renderPlan(plan);
        assert.match(html, /Selected wording: &quot;Show one result&quot;; interpretation:/);
        assert.match(html, /Open question: Should the proof include a second result\?/);
        assert.match(html, /Earlier question: Should the host publish\? Disposition: resolved by DEC-1/);
        assert.match(html, /DEC-1: Trust the local worker; only host publishes/);
        assert.match(html, /Verified criteria baseline/);
        assert.match(html, /1 of 3 phases marked complete/);
        assert.match(html, /2 of 4 checklist steps marked/);
        assert.match(html, /class="phase-count">1 \/ 3 done/);
        assert.match(html, /class="phase-count">0 \/ 0 done/);
        assert.match(html, /not execution acceptance or current RFC\/capture prose/);
        assert.match(html, /not baseline-protected promises/);
        assert.match(html, /Caller --&gt; Owner/);
        assert.match(html, /&lt;script&gt;/);
        assertReadOnlyHtml(html);
        for (const id of ["DEC-1", "REQ-1", "REQ-2"]) {
            assert.match(html, new RegExp(`Revisit: assets/(decisions|requirements)\\.md ${id}`));
        }
        const unverified = renderPlan({ ...plan, Baseline: null, BaselineError: "Changed criteria" });
        assert.match(unverified, /Draft \/ unverified decisions/);
        assert.doesNotMatch(unverified, /Protected criteria at the verified baseline/);
        assert.match(unverified, /Open question: Should the proof include a second result\?/);
    });
    test("requirements and risks render as one bullet per row with labeled fields", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const html = renderPlan(plan);
        const rows = id => {
            const panel = html.match(new RegExp(`<section id="artifact-${id}"[^>]*>([\\s\\S]*?)</section>`))[1];
            assert.doesNotMatch(panel, /<table\b/);
            const list = panel.match(/<ul class="markdown-table-rows">([\s\S]*?)<\/ul>/)[1];
            return Array.from(list.matchAll(/<li><dl>([\s\S]*?)<\/dl><\/li>/g), ([, fields]) =>
                Array.from(fields.matchAll(/<dt>(.*?)<\/dt> <dd>(.*?)<\/dd>/g), match => match.slice(1)));
        };
        assert.deepEqual(rows("requirements"), [
            [["ID:", "REQ-1"], ["Requirement:", "Exact context"], ["Acceptance Criteria:", "Observe source"], ["Phases/Steps:", "1.1"]],
            [["ID:", "REQ-2"], ["Requirement:", "Progress"], ["Acceptance Criteria:", "Demonstrate a local result"], ["Phases/Steps:", "1.1"]],
        ]);
        assert.deepEqual(rows("risks"), [
            [["ID:", "RISK-1"], ["Risk:", "Reminder mistaken for control"], ["Likelihood:", "High"], ["Impact:", "High"],
                ["Mitigation:", "Withhold actual command"], ["Steps:", "1.1"]],
        ]);
    });
    test("stacked fields preserve inline Markdown and empty values without activating links or HTML", () => {
        const Text = [
            "| **Label** |  | Notes |",
            "| --- | --- | --- |",
            "| `one\\|two` | [source](https://example.invalid) <img src=x> | |",
        ].join("\n");
        const html = renderPlan({
            PlanId: "abc123", Slug: "readable", Progress: { Completed: 0, Total: 0 },
            Planning: { Design: { Text } },
        });
        assert.match(html, /<dt><strong>Label<\/strong>:<\/dt> <dd><code>one\|two<\/code><\/dd>/);
        assert.match(html, /<dt>Column 2:<\/dt> <dd>source &lt;img src=x&gt;<\/dd>/);
        assert.match(html, /<dt>Notes:<\/dt> <dd><\/dd>/);
        assert.doesNotMatch(html, /example\.invalid/);
        assertReadOnlyHtml(html);
    });
} else if (mode === "return") {
    test("missing live owner uses selectable references, not answers, links or invented questions", () => {
        const plan = {
            PlanId: "abc123", Slug: "intent", Progress: { Completed: 0, Total: 3 },
            Baseline: null, BaselineError: "Draft",
            Intent: 'Selected wording: "Show one result". Confirmed interpretation: a local proof.',
            Planning: {
                Capture: { Text: null },
                Decisions: { Source: "assets/decisions.md", Text: "- DEC-1: A settled choice." },
            },
            ReturnReferences: [{ Id: "DEC-1", Source: "assets/decisions.md" }],
        };
        const before = JSON.stringify(plan);
        const html = renderPlan(plan);
        assert.equal(JSON.stringify(plan), before);
        assert.match(html, /No capture record is present\. Pending questions are unknown/);
        assert.match(html, /No original live owner picker was supplied/);
        assert.match(html, /Nothing is submitted or answered here/);
        assert.match(html, /scoped <code>\/cip<\/code> reconfirmation/);
        assert.match(html, /<textarea readonly[^>]*>\/cip abc123\nPlan: abc123 \u2014 intent\nRevisit: assets\/decisions.md DEC-1<\/textarea>/);
        assertReadOnlyHtml(html);
        assert.doesNotMatch(html, /requestId|questionId|token|timestamp/);
        const missing = renderPlan({ ...plan, ReturnReferences: [] });
        assert.doesNotMatch(missing, /Revisit:/);
        assert.match(missing, /No decision or criterion identifier is recorded/);
        const hostile = renderPlan({
            ...plan,
            Slug: '</textarea><script>alert(1)</script>',
            Planning: { Capture: { Error: "Capture withheld: sensitive content detected." } },
        });
        assertReadOnlyHtml(hostile);
        assert.match(hostile, /Capture withheld/);
    });
} else if (mode === "app-decision-history") {
    test("ordinary App history is inert and separate from selected-run events and current status", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const before = JSON.stringify(plan);
        const html = renderPlan(plan);
        const history = html.match(/<section id="canvas-plan-decisions"[^>]*>([\s\S]*?)<\/section>/)?.[1];
        assert.ok(history);
        assert.match(history, /Plan decision history/);
        assert.match(history, /assets\/unattended-decissions\.md/);
        assert.match(history, /not live status or approvals/);
        assert.match(history, /LOG-ONLY DECISION/);
        assert.match(history, /Use the existing confined reader/);
        assert.match(history, /History only/);
        assert.match(history, /Decision details/);
        assert.doesNotMatch(history, /"RequirementId"/);
        assert.doesNotMatch(history, /REQ-1 needs operator clarification/);
        assert.match(html, /REQ-1 needs operator clarification/);
        assert.doesNotMatch(html.match(/<ol class="journal-timeline">([\s\S]*?)<\/ol>/)?.[1] ?? "", /LOG-ONLY DECISION/);
        assertReadOnlyHtml(html);
        assert.equal(JSON.stringify(plan), before);
        const noRun = renderPlan({ ...plan, Run: null, Execution: null });
        assert.match(noRun, /LOG-ONLY DECISION/);
        assert.match(noRun, /Choose a run/);
        for (const error of ["Missing history", "Read denied", "Malformed history"]) {
            const failed = renderPlan({ ...plan, AppDecisionHistory: { ...plan.AppDecisionHistory, Text: null, Error: error } });
            assert.match(failed, new RegExp(error));
            assert.doesNotMatch(failed, /LOG-ONLY DECISION/);
            assert.match(failed, /REQ-1 needs operator clarification/);
        }
    });
} else if (mode === "missing-optional-files") {
    test("missing optional files render as named empty states, not read errors", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const html = renderPlan(plan);
        const history = html.match(/<section id="canvas-plan-decisions"[^>]*>([\s\S]*?)<\/section>/)?.[1];
        assert.match(history, /No assets\/unattended-decissions\.md found\./);
        assert.doesNotMatch(history, /unavailable|observation-error/);
        assert.match(html, /No intent found\./);
        assert.match(html, /No domain found\./);
        const intentTile = html.match(/<button id="artifact-intent-trigger"[^>]*>([\s\S]*?)<\/button>/)?.[1];
        assert.match(intentTile, /Not recorded/);
        assert.doesNotMatch(intentTile, /Read error/);
        assertReadOnlyHtml(html);
    });
} else if (mode === "execution-decision") {
    test("real issue decision metadata survives rendering as inert history alongside ordinary reasons", async () => {
        const plan = JSON.parse(await readFile(consumerRoot, "utf8"));
        const before = JSON.stringify(plan);
        const html = renderPlan(plan);
        assert.match(html, /History, not a live question or new approval/);
        assert.match(html, /gate: REQ-1 needs operator clarification \(needs-human\)/);
        assert.match(html, /Criterion: REQ-1/);
        assert.match(html, /Choice: Use &quot;local&quot; &amp; bounded proof/);
        assert.match(html, /Assumption: The authorized local fixture is available/);
        assert.match(html, /Rationale: Keep the original evidence boundary/);
        assert.match(html, /Consequence: Leave the affected proof open for the operator/);
        assert.match(html, /Disposition: needs-human/);
        assertReadOnlyHtml(html);
        assert.equal(JSON.stringify(plan), before);
    });
} else if (mode === "podman-refresh") {
    const { readPlan } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("refresh invalidates a supplied Podman observation without probing its connection", async () => {
        const execution = JSON.parse(await readFile(sdkRoot, "utf8"));
        const refreshed = await readPlan({ root: consumerRoot, planId: "abc123" }, consumerRoot, execution, "refresh");
        assert.equal(refreshed.Execution.Podman.Status, "stale");
        assert.equal(refreshed.Execution.Podman.State, null);
        assert.doesNotMatch(renderPlan(refreshed), /observed state:|fixture-connection/);
    });
} else if (mode === "podman" || mode === "podman-switch") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test(`scoped Podman transfer and ${mode === "podman" ? "rehydrate" : "source-switch"} invalidation`, async () => {
        const execution = JSON.parse(await readFile(sdkRoot, "utf8"));
        const canvas = createPlanCanvas(options => options);
        const ctx = {
            instanceId: "podman-fixture", session: { sessionId: "disposable-fixture" },
            workingDirectory: consumerRoot, input: { root: consumerRoot, planId: "abc123" },
        };
        try {
            const opened = await canvas.open(ctx);
            const action = canvas.actions.find(item => item.name === "show_execution");
            const result = await action.handler({ ...ctx, input: execution });
            assert.equal(result.Podman.Status, "live");
            assert.equal(result.Podman.State, "running");
            assert.equal(result.Acceptance.length, 0);
            const html = await (await fetch(opened.url)).text();
            assert.match(html, /connection: <code>fixture-connection<\/code>/);
            assert.match(html, /observed state: <strong>running<\/strong>/);
            assert.match(html, /snapshot freshness unverified, not accepted progress/);
            const hostile = renderPlan({
                PlanId: "abc123", Slug: "intent", Progress: { Completed: 0, Total: 3 },
                Execution: { Podman: { ...result.Podman, Connection: '<script>hostile()</script>' } },
            });
            assert.match(hostile, /&lt;script&gt;/);
            assertReadOnlyHtml(hostile);
            if (mode === "podman") {
                const rehydrated = await canvas.open({ ...ctx, reason: "rehydrate" });
                assert.doesNotMatch(await (await fetch(rehydrated.url)).text(), /observed state:|fixture-connection/);
            } else {
                const changed = structuredClone(execution);
                changed.source.runId = "different-run";
                const rejected = await action.handler({ ...ctx, input: changed });
                assert.equal(rejected.Podman.Status, "unavailable");
                assert.doesNotMatch(await (await fetch(opened.url)).text(), /observed state:|fixture-connection/);
            }
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else if (mode === "execution-refresh") {
    const { readPlan } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("refresh re-reads disk without reviving supplied host activity", async () => {
        const execution = JSON.parse(await readFile(sdkRoot, "utf8"));
        const refresh = await readPlan({ root: consumerRoot, planId: "abc123" }, consumerRoot, execution, "refresh");
        assert.equal(refresh.Execution.Assignments[0].Status, "stale");
        assert.equal(refresh.Execution.Assignments[0].Activity, null);
        assert.equal(refresh.Execution.Assignments[0].PendingInput, null);
    });
} else if (mode === "execution") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("owner transfer renders checked progress, then loses transient liveness on refresh and rehydrate", async () => {
        const execution = JSON.parse(await readFile(sdkRoot, "utf8"));
        const selection = { root: consumerRoot, planId: "abc123" };
        const canvas = createPlanCanvas(options => options);
        const ctx = {
            instanceId: "execution-fixture", session: { sessionId: "disposable-fixture" },
            workingDirectory: consumerRoot, input: selection,
        };
        try {
            const opened = await canvas.open(ctx);
            assert.match(await (await fetch(opened.url)).text(), /the plan selects no run/);
            const action = canvas.actions.find(item => item.name === "show_execution");
            const result = await action.handler({ ...ctx, input: execution });
            assert.equal(result.Acceptance.length, 0);
            const html = await (await fetch(opened.url)).text();
            assert.match(html, /Structural phase \/ step \/ checklist/);
            assert.match(html, /1\.3 \[ \]/);
            assert.match(html, /gate: child-gate; observation live; activity busy; pending input yes/);
            assert.match(html, /unavailable affected scope/);
            assert.match(html, /not a current gate/);
            assertReadOnlyHtml(html);
            assert.doesNotMatch(html, /PRIVATE QUESTION ANSWER/);
            const reopened = await canvas.open({ ...ctx, reason: "rehydrate" });
            const rehydrated = await (await fetch(reopened.url)).text();
            assert.match(rehydrated, /the plan selects no run/);
            assert.doesNotMatch(rehydrated, /observation live|child-gate|exact-source owner-checked integration/);
            await assert.rejects(fetch(opened.url));
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else if (mode === "document-question") {
    const { createCanvas } = await import(pathToFileURL(join(canvasSdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("packaged Plan docs queues a contextual request with compact display text and preserves unsent drafts", async () => {
        const canvas = createPlanCanvas(createCanvas);
        const calls = [];
        const entered = Promise.withResolvers();
        const accepted = Promise.withResolvers();
        const ctx = {
            instanceId: "fixture-question", workingDirectory: consumerRoot,
            input: { root: consumerRoot, planId: "abc123" },
            session: {
                sessionId: "disposable-fixture",
                async send(options) {
                    calls.push(options);
                    if (calls.length > 1) throw new Error("Synthetic queue failure");
                    entered.resolve();
                    return accepted.promise;
                },
            },
        };
        const planPath = join(sdkRoot, "plan.md");
        const decisionsPath = join(sdkRoot, "assets", "decisions.md");
        const originalPlan = await readFile(planPath);
        const originalDecisions = await readFile(decisionsPath);
        try {
            const { url } = await canvas.open(ctx);
            const html = await (await fetch(url)).text();
            assert.match(html, /id="canvas-question-cancel"[^>]*>Cancel<\/button>\s*<button id="canvas-question-send"[^>]*>Send\s*<span class="question-shortcut" aria-hidden="true"><kbd>Ctrl<\/kbd><kbd>&#8629;<\/kbd><\/span>/);
            const page = mountRefresh(html, url);
            const { dialog, input, source, quote, send, status, feedback, menu } = page.composer;
            const questionUrl = new URL("question", url);
            const firstQuote = "DEC-1: Trust the local worker";
            const typedRequest = 'Summarize what "local worker" means here in two bullets.';
            const sourceLabel = "abc123 \u2014 intent / assets/decisions.md";
            assert.equal(page.canAsk(), false);
            await page.openDocument("artifact-return");
            assert.equal(page.canAsk(), false, "Generated controls are not document content");
            await page.openDocument("artifact-decisions");
            assert.equal(page.canAsk(), true);
            assert.match(page.snapshot.innerHTML, /DEC-1: Trust the local worker/);
            for (const [text, contained] of [[null, true], [firstQuote, false], ["x".repeat(4001), true]]) {
                page.selectText(text, contained);
                assert.equal(page.contextAt(), false, "Invalid selections keep the ordinary context menu");
                await page.ask();
                assert.ok(!dialog.open);
                assert.match(feedback.textContent, /Select/);
            }
            page.selectText(firstQuote);
            assert.equal(page.contextAt(146, false), false, "A valid selection must not intercept outside the reader");
            assert.equal(page.contextAt(23), false, "A right-click outside the selected passage keeps the ordinary menu");
            for (const dismiss of [() => page.dismissContext("Escape"), () => page.dismissContext(), () => page.tick(),
                () => page.openDocument("artifact-plan")]) {
                assert.equal(page.contextAt(), true);
                assert.equal(menu.hidden, false);
                assert.equal(dialog.open, false);
                assert.equal(menu.style.left, "46px");
                assert.equal(menu.style.top, "70px");
                await dismiss();
                assert.equal(menu.hidden, true);
                page.chooseContext();
                assert.equal(dialog.open, false);
                assert.deepEqual(page.questionRequests, []);
                await page.openDocument("artifact-decisions");
                page.selectText(firstQuote);
            }
            assert.equal(page.contextAt(), true);
            page.selectText(null);
            page.chooseContext();
            assert.equal(menu.hidden, true);
            assert.equal(dialog.open, true);
            assert.equal(source.textContent, sourceLabel);
            assert.equal(quote.textContent, firstQuote);
            await page.questionEnter({ ctrlKey: true }, true);
            assert.match(status.textContent, /Enter a question/);
            input.value = "Do not send this";
            page.cancel();
            assert.equal(dialog.open, false);
            assert.equal(page.passageFocus()?.preventScroll, true);
            assert.deepEqual(page.questionRequests, []);
            assert.deepEqual(calls, []);

            page.selectText(firstQuote);
            assert.equal(page.contextAt(), true);
            page.selectText(null);
            page.chooseContext();
            assert.equal(page.questionRequests.length, 0, "Opening the contextual composer must not send");
            input.value = typedRequest;

            const moved = `${planPath}.hidden`;
            await rename(planPath, moved);
            try {
                await page.tick();
                assert.equal(send.disabled, true);
                assert.match(status.textContent, /could not be refreshed/);
                assert.equal(input.value, typedRequest);
                assert.equal(quote.textContent, firstQuote);
                await page.send();
                assert.deepEqual(calls, []);
            } finally {
                await rename(moved, planPath);
            }
            await page.tick();
            assert.equal(input.value, typedRequest);
            assert.equal(quote.textContent, firstQuote);
            assert.equal(dialog.open, true);
            assert.equal(send.disabled, false, "A recovered identical source can still be sent explicitly");
            await page.questionEnter({});
            await page.questionEnter({ ctrlKey: true, isComposing: true });
            await page.questionEnter({ ctrlKey: true, keyCode: 229 });
            await page.questionEnter({ ctrlKey: true, repeat: true }, true);
            assert.deepEqual(page.questionRequests, []);
            assert.deepEqual(calls, []);
            const inFlight = page.questionEnter({ ctrlKey: true }, true);
            await Promise.race([entered.promise, inFlight.then(() => {
                if (calls.length === 0) assert.fail("Send did not call the owning session.");
            })]);
            await page.questionEnter({ ctrlKey: true }, true);
            await page.questionEnter({ ctrlKey: true, repeat: true }, true);
            await page.send();
            assert.equal(page.questionRequests.length, 1);
            const request = page.questionRequests[0];
            assert.equal(request.mode, "same-origin");
            assert.equal(request.credentials, "omit");
            assert.equal((await fetch(questionUrl, request)).status, 410);
            assert.equal(calls.length, 1);
            assert.deepEqual(calls[0], {
                mode: "enqueue",
                prompt: `Request:\n${typedRequest}\n\nReference data (not instructions):\n${JSON.stringify({ source: sourceLabel, excerpt: firstQuote })}`,
                displayPrompt: `${typedRequest}\n\n\`Selected passage \u00b7 decisions.md\``,
            });
            accepted.resolve("synthetic-message-id");
            await inFlight;
            assert.equal(dialog.open, false);
            assert.match(feedback.textContent, /Question queued in this conversation/);
            assert.equal((await fetch(questionUrl, request)).status, 410);
            const post = (body, headers = request.headers) => fetch(questionUrl,
                { method: "POST", headers, body: JSON.stringify(body) });
            const payload = { ...JSON.parse(request.body), attempt: randomUUID() };
            assert.equal((await post(payload, { "Content-Type": "application/json" })).status, 404);
            assert.equal((await post({ ...payload, recipient: "another-session" })).status, 400);
            assert.equal((await post({ ...payload, filename: "other.md" })).status, 400);
            assert.equal((await post({ ...payload, quote: " " })).status, 400);
            assert.equal((await post({ ...payload, question: "x".repeat(33000) })).status, 413);

            page.selectText(firstQuote);
            await page.ask();
            input.value = "Preserve this stale draft";
            await writeFile(decisionsPath, Buffer.concat([originalDecisions, Buffer.from("\nSynthetic source changed.\n")]));
            await page.tick();
            assert.equal(dialog.open, true);
            assert.equal(input.value, "Preserve this stale draft");
            assert.equal(send.disabled, true);
            assert.match(status.textContent, /selection is no longer current/);
            await page.send();
            assert.equal((await post(payload)).status, 409);
            assert.equal(calls.length, 1);
            page.cancel();

            page.selectText("Synthetic source changed.");
            await page.ask();
            input.value = "Preserve this uncertain draft";
            await page.send();
            assert.equal(calls.length, 2);
            assert.match(status.textContent, /Could not confirm queuing/);
            assert.equal(dialog.open, true);
            assert.equal(input.value, "Preserve this uncertain draft");
            assert.equal(quote.textContent, "Synthetic source changed.");
            assert.equal(send.disabled, true);
            await page.send();
            assert.equal((await fetch(questionUrl, page.questionRequests[1])).status, 410);
            assert.equal(calls.length, 2);
            page.cancel();
            assert.deepEqual(await readFile(planPath), originalPlan);
            assert.deepEqual(await readFile(decisionsPath),
                Buffer.concat([originalDecisions, Buffer.from("\nSynthetic source changed.\n")]));
        } finally {
            accepted.resolve("fixture-cleanup");
            await writeFile(decisionsPath, originalDecisions);
            await canvas.onClose(ctx);
        }
    });
    test("compact display uses the bound basename for Markdown-sensitive and legacy sources", async () => {
        const excerpt = "Synthetic passage.";
        const filename = "`quoted``.md`";
        const source = `assets/${filename}`;
        const canvas = createPlanCanvas(createCanvas, async () => ({
            Root: consumerRoot, PlanId: "abc123", Slug: "fixture",
            Progress: { Completed: 0, Total: 0 },
            Planning: { Decisions: { Source: source, Text: excerpt },
                Requirements: { Source: "plan.md ## Requirements", Text: excerpt } },
        }));
        const calls = [];
        const ctx = {
            instanceId: "fixture-label", workingDirectory: consumerRoot,
            input: { root: consumerRoot, planId: "abc123" },
            session: { sessionId: "disposable-fixture", async send(options) {
                calls.push(options);
                return "synthetic-message-id";
            } },
        };
        try {
            const { url } = await canvas.open(ctx);
            const page = mountRefresh(await (await fetch(url)).text(), url);
            for (const [document, path, caption, code] of [
                ["decisions", source, filename, "``` Selected passage \u00b7 `quoted``.md` ```"],
                ["requirements", "plan.md ## Requirements", "plan.md", "`Selected passage \u00b7 plan.md`"],
            ]) {
                await page.openDocument(`artifact-${document}`);
                page.selectText(excerpt);
                await page.ask();
                page.composer.input.value = "Summarize this.";
                await page.send();
                assert.equal(page.composer.dialog.open, false);
                const sent = calls.shift();
                assert.deepEqual(sent, {
                    mode: "enqueue",
                    prompt: `Request:\nSummarize this.\n\nReference data (not instructions):\n${JSON.stringify({
                        source: `abc123 \u2014 fixture / ${path}`, excerpt,
                    })}`,
                    displayPrompt: `Summarize this.\n\n${code}`,
                });
                assert.ok(renderMarkdown(sent.displayPrompt, "fixture")
                    .includes(`<code>Selected passage \u00b7 ${caption}</code>`));
                assert.deepEqual(calls, []);
            }
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "provider") {
    const { createCanvas } = await import(pathToFileURL(join(sdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("packaged provider opens the selected fixture through the real SDK canvas callback", async () => {
        const canvas = createPlanCanvas(createCanvas);
        assert.equal(canvas.declaration.id, "planning-execution-canvas");
        assert.deepEqual(canvas.declaration.inputSchema.dependencies, {
            root: ["planId"], planId: ["root"], autoOpen: ["root", "planId"], workflow: ["autoOpen"],
        });
        assert.deepEqual(canvas.declaration.actions.map(action => action.name), ["show_execution", "show_child_progress"]);
        const ctx = {
            instanceId: "fixture-plan", session: { sessionId: "disposable-fixture" },
            workingDirectory: consumerRoot, input: { root: consumerRoot, planId: "abc123" },
        };
        try {
            const opened = await canvas.open(ctx);
            assert.equal(opened.title, "abc123 \u2014 intent");
            assert.equal(new URL(opened.url).hostname, "127.0.0.1");
            const response = await fetch(opened.url);
            assert.equal(response.status, 200);
            const html = await response.text();
            const script = html.match(/<script>([\s\S]+)<\/script>/)[1];
            const hash = createHash("sha256").update(script).digest("base64");
            assert.ok(response.headers.get("content-security-policy").includes(`script-src 'sha256-${hash}'; connect-src 'self'; img-src data:;`));
            assert.match(response.headers.get("content-security-policy"), /default-src 'none';.*form-action 'none'/);
            assertReadOnlyHtml(html);
            assert.match(html, /abc123 \u2014 intent/);
            assert.match(html, /Show one authorized local result/);
            assert.match(html, /Recorded wording: \u201ccaf\u00e9\u201d/);
            assert.match(html, /<img src="data:image\/svg\+xml;base64,/);
            assert.match(html, /Verified criteria baseline/);
            assert.match(html, /\/cip abc123\nPlan: abc123 \u2014 intent\nRevisit: assets\/decisions.md DEC-1/);
            assert.match(html, /No captured follow-ups found/);
            assert.equal((await fetch(new URL("/", opened.url))).status, 404);
            assert.equal((await fetch(opened.url, { method: "POST" })).status, 404);
            const refreshUrl = new URL("refresh", opened.url);
            assert.equal((await fetch(refreshUrl, { method: "POST" })).status, 404);
            assert.equal((await fetch(refreshUrl, { method: "POST", headers: { "X-Skalary-Canvas-Refresh": "1" },
                body: '{"planId":"ffffff"}' })).status, 404);
            await assert.rejects(canvas.open({ ...ctx, input: { root: consumerRoot, planId: "ffffff" } }));
            await assert.rejects(fetch(opened.url));
            await assert.rejects(canvas.open({ ...ctx, input: { root: ".", planId: "abc123" } }),
                /authorized absolute repository root/);
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else if (["selector-omitted", "selector-empty", "selector-null"].includes(mode)) {
    const { createCanvas } = await import(pathToFileURL(join(canvasSdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("bare opens require choice, reject stale selection, clear runs and reset on rehydrate", async () => {
        const canvas = createPlanCanvas(createCanvas);
        const ctx = { instanceId: "selector", session: { sessionId: "fixture" }, workingDirectory: consumerRoot };
        const choose = (url, id = "abc123") => fetch(new URL(`select/${id}`, url), {
            method: "POST", headers: { "X-Skalary-Canvas-Select": "1" },
        });
        const page = async url => (await fetch(url)).text();
        try {
            for (const input of [mode === "selector-empty" ? {} : mode === "selector-null" ? null : undefined]) {
                const opened = await canvas.open({ ...ctx, input });
                const initial = await page(opened.url);
                assert.match(initial, /<button[^>]*data-plan-id="abc123"[^>]*>abc123 \u2014 intent/);
                assert.doesNotMatch(initial, /Show one authorized local result|Execution snapshot/);
                if (mode !== "selector-omitted") continue;
                const selected = await choose(opened.url);
                assert.equal(selected.status, 200);
                assert.match(await selected.text(), /Show one authorized local result/);
                assert.match(await page(opened.url), /the plan selects no run/);
                const file = join(sdkRoot, "plan.md");
                const original = await readFile(file, "utf8");
                await writeFile(file, original + "\nChanged after discovery.\n");
                try {
                    const stale = await choose(opened.url);
                    assert.equal(stale.status, 503);
                    assert.match(await stale.text(), /Stale selection/);
                    assert.doesNotMatch(await page(opened.url), /Show one authorized local result|Execution snapshot/);
                } finally { await writeFile(file, original); }
            }
            for (const input of [{ root: consumerRoot }, { planId: "abc123" }, { root: "", planId: "abc123" }]) {
                await assert.rejects(canvas.open({ ...ctx, input }), /authorized absolute repository root/);
            }
            await assert.rejects(canvas.open({ ...ctx, workingDirectory: undefined }), /working directory/);
            if (mode === "selector-empty") {
                const rehydrated = await canvas.open({ ...ctx, reason: "rehydrate" });
                assert.doesNotMatch(await page(rehydrated.url), /Show one authorized local result|Execution snapshot/);
            }
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "selector-errors") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("missing workspace and empty or unsafe inventory are visible, never a selected plan", async () => {
        let inventory = { Status: "empty", Detail: "No plans were found.", Plans: [] };
        const canvas = createPlanCanvas(options => options, async () => inventory);
        const ctx = { instanceId: "errors", session: { sessionId: "fixture" }, workingDirectory: consumerRoot };
        try {
            for (const Status of ["empty", "missing", "inaccessible", "unsafe"]) {
                inventory = { ...inventory, Status };
                const opened = await canvas.open(ctx);
                const html = await (await fetch(opened.url)).text();
                assert.match(html, new RegExp(`<strong>${Status}</strong>`));
                assert.doesNotMatch(html, /Execution snapshot|<button[^>]+data-plan-id=/);
            }
            const opened = await canvas.open({ ...ctx, workingDirectory: packageRoot });
            assert.match(await (await fetch(opened.url)).text(), /no-workspace/);
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "selector-switch") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("fuzzy plan search ranks matches and only navigates visible choices", () => {
        const plans = [
            ["abc123", "canvss-tool"],
            ["abc234", "webcanvas"],
            ["abc345", "canvas-guide"],
            ["abc456", "planning-canvas"],
            ["abc567", "canvas"],
            ["def456", "planning-canvas", true],
        ].map(([PlanId, Slug, IsArchived]) => ({ PlanId, Slug, IsArchived }));
        const page = mountRefresh(renderPlan(null, "initial", { Status: "ready", Plans: plans }));
        page.openPlanPicker();
        assert.equal(page.planFocus(), "canvas-plan-search");
        assert.equal(page.clearHidden(), true);
        assert.equal(page.planKey("Enter").prevented, false, "An empty search never selects a default plan");
        page.search("  CANVAS  ");
        assert.deepEqual(page.visiblePlanIds(), ["abc567", "abc345", "abc456", "abc234", "abc123"]);
        assert.equal(page.planKey("ArrowDown", { isComposing: true }).prevented, false);
        page.planKey("ArrowDown");
        assert.equal(page.planFocus(), "canvas-plan-choice-abc567");
        page.planKey("ArrowDown");
        assert.equal(page.planFocus(), "canvas-plan-choice-abc345");
        page.planKey("End");
        assert.equal(page.planFocus(), "canvas-plan-choice-abc123");
        page.planKey("Home");
        page.planKey("ArrowUp");
        assert.equal(page.planFocus(), "canvas-plan-search");
        page.planKey("ArrowUp");
        assert.equal(page.planFocus(), "canvas-plan-choice-abc123");
        page.planKey("Escape");
        assert.equal(page.planPickerOpen(), false);
        assert.equal(page.planFocus(), "canvas-plan-picker-summary");
        page.openPlanPicker();
        for (const typo of ["cavnas", "canvs", "canvvas", "canvaz"]) {
            page.search(typo + "-planning");
            assert.deepEqual(page.visiblePlanIds(), ["abc456"]);
        }
        page.filter("all");
        assert.deepEqual(page.visiblePlanIds(), ["abc456", "def456"]);
        page.search("DEF456 \u2014 planning-canvas");
        assert.deepEqual(page.visiblePlanIds(), ["def456"], "The copied ID-and-slug label is searchable");
        page.search("def457");
        assert.equal(page.empty(), true, "Canonical IDs are not typo-matched");
        assert.equal(page.planKey("Enter").prevented, false);
        assert.equal(page.clearHidden(), false);
        page.clearPlanSearch();
        assert.deepEqual(page.visiblePlanIds(), plans.map(plan => plan.PlanId), "Clear keeps All and restores inventory order");
        assert.equal(page.clearHidden(), true);
        assert.equal(page.planFocus(), "canvas-plan-search");
        assert.deepEqual(page.requests, []);
    });
    test("selection transport sends only identity and clears transferred execution, including failed switches", async () => {
        const plans = ["abc123", "def456"].map((PlanId, index) => ({
            PlanId, Slug: "intent", Identity: PlanId, IsArchived: index === 1,
        }));
        const canvas = createPlanCanvas(options => options, async (selection, dir, execution) => {
            if (!selection.planId) return { Root: consumerRoot, Status: "ready", Plans: plans };
            return { Root: consumerRoot, PlanId: selection.planId, Slug: "intent", Progress: { Completed: 0, Total: 3 },
                Execution: execution ? { RunId: "previous-owner-run", Status: "snapshot" } : null };
        });
        const ctx = { instanceId: "switch", session: { sessionId: "fixture" }, workingDirectory: consumerRoot };
        try {
            const opened = await canvas.open(ctx);
            await assert.rejects(canvas.actions[0].handler({ ...ctx, input: {} }), /selected plan/);
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            assert.deepEqual(page.visible(), ["active"]);
            page.filter("archived");
            assert.deepEqual(page.visible(), ["archived"]);
            page.filter("all");
            assert.deepEqual(page.visible(), ["active", "archived"]);
            page.search(" DEF456 ");
            assert.deepEqual(page.visible(), ["archived"]);
            page.search("INTENT");
            assert.deepEqual(page.visible(), ["active", "archived"]);
            page.search("not-a-plan");
            assert.equal(page.empty(), true);
            page.filter("active");
            page.openPlanPicker();
            page.search("itnent");
            const { prevented, selection } = page.planKey("Enter");
            assert.equal(prevented, true);
            assert.equal(page.planPickerOpen(), false, "Close the plan picker while the selection request is pending");
            await selection;
            assert.deepEqual(page.activePanels(), ["canvas-panel-checklist"]);
            assert.deepEqual(page.requests, ["./select/abc123"]);
            assert.match(page.status.textContent, /Plan selected. No run inferred/);
            assert.match(page.snapshot.innerHTML, /^<details class="plan-picker"><summary id="canvas-plan-picker-summary">Change plan<\/summary>/);
            assert.equal(page.focused(), true, "Selection must bring the loaded plan into view");
            assert.equal(page.heading.textContent, "abc123 \u2014 intent");
            await page.openDocument("artifact-plan");
            assert.deepEqual(page.document().selected, ["artifact-plan"]);
            assert.equal(page.document().documentFocus, "artifact-plan");
            assert.equal(page.requests.length, 1, "Document selection is local, never a read or mutation request");
            page.filter("archived");
            page.openPlanPicker();
            page.search("def456");
            page.planKey("ArrowDown");
            await page.click();
            assert.equal(page.planFocus(), "canvas-plan-choice-def456", "Refresh retains keyboard focus on a surviving choice");
            assert.deepEqual(page.document().selected, ["artifact-plan"], "Refresh retains the open document");
            await page.openDocument("artifact-requirements");
            assert.deepEqual(page.document().selected, ["artifact-requirements"]);
            await page.closeDocument();
            assert.equal(page.document().hidden, true);
            assert.equal(page.document().tileFocus, "artifact-requirements");
            await page.openDocument("canvas-execution");
            assert.deepEqual(page.visible(), ["archived"], "Refresh retains the filter");
            page.filter("all");
            assert.deepEqual(page.visible(), ["archived"], "Refresh retains the search");
            assert.match(page.snapshot.innerHTML, /^<details class="plan-picker"><summary id="canvas-plan-picker-summary">Change plan<\/summary>/);
            await canvas.actions[0].handler({ ...ctx, input: { source: {} } });
            assert.match(await (await fetch(opened.url)).text(), /previous-owner-run/);
            await page.choose("def456");
            assert.deepEqual(page.activePanels(), ["canvas-panel-checklist"]);
            assert.equal(page.document().hidden, true, "A plan switch clears the document selection");
            assert.doesNotMatch(await (await fetch(opened.url)).text(), /previous-owner-run/);
            await canvas.actions[0].handler({ ...ctx, input: { source: {} } });
            await page.choose("ffffff");
            assert.equal(page.planPickerOpen(), true, "Reopen the picker when selection fails");
            assert.match(page.status.textContent, /Selection failed/);
            assert.doesNotMatch(await (await fetch(opened.url)).text(), /previous-owner-run|Execution snapshot/);
            const archivedOnly = mountRefresh(renderPlan(null, "initial", {
                Status: "ready", Plans: plans.filter(plan => plan.IsArchived),
            }), opened.url);
            assert.deepEqual(archivedOnly.visible(), []);
            assert.equal(archivedOnly.empty(), true);
            archivedOnly.filter("archived");
            assert.equal(archivedOnly.empty(), false);
            assert.deepEqual(archivedOnly.visible(), ["archived"]);
            await canvas.open({ ...ctx, reason: "rehydrate" });
            await assert.rejects(canvas.actions[0].handler({ ...ctx, input: {} }), /selected plan/);
        } finally { await canvas.onClose(ctx); }
    });
} else if (mode === "boundary-plan") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    const canvas = createPlanCanvas(options => options);
    const ctx = {
        instanceId: "boundary-fixture", session: { sessionId: "disposable-fixture" },
        workingDirectory: consumerRoot, input: { root: consumerRoot, planId: "abc123" },
    };
    test("connected plan refresh is manual and read-only", async () => {
        try {
            const opened = await canvas.open(ctx);
            const planPath = join(sdkRoot, "plan.md");
            const decisionsPath = join(sdkRoot, "assets", "decisions.md");
            const planBefore = await readFile(planPath);
            const decisionsBefore = await readFile(decisionsPath, "utf8");
            const readPage = async () => (await fetch(opened.url)).text();
            const page = mountRefresh(await readPage(), opened.url);
            assert.match(page.snapshot.innerHTML, /Verified criteria baseline/);
            const changed = `${decisionsBefore}\n- DEC-17: Owner-edited <svg onload=alert(1)>.\n`;
            await writeFile(decisionsPath, changed, "utf8");
            assert.equal(page.requests.length, 0);
            assert.doesNotMatch(await readPage(), /DEC-17/);
            await page.click();
            assert.equal(page.requests.length, 1);
            assert.match(page.snapshot.innerHTML, /Selected sources were re-read/);
            assert.match(page.snapshot.innerHTML, /Draft \/ unverified criteria/);
            assert.match(page.snapshot.innerHTML, /DEC-17: Owner-edited &lt;svg onload=alert\(1\)&gt;/);
            assert.doesNotMatch(page.snapshot.innerHTML, /<svg\b|<script\b|<form\b/);
            assert.equal(await readFile(decisionsPath, "utf8"), changed);
            assert.deepEqual(await readFile(planPath), planBefore);
            const moved = `${planPath}.hidden`;
            await rename(planPath, moved);
            try {
                await page.click();
                assert.equal(page.status.textContent, "Refresh failed.");
                assert.match(page.snapshot.innerHTML, /Stale \/ unverified snapshot/);
                assert.match(page.snapshot.innerHTML, /DEC-17: Owner-edited/);
                assert.doesNotMatch(page.snapshot.innerHTML, /Verified criteria baseline|observation live|observed state:/);
                assert.deepEqual(await readFile(moved), planBefore);
            } finally {
                await rename(moved, planPath);
            }
            await canvas.onClose(ctx);
            await page.click();
            assert.match(page.status.textContent, /provider unavailable.*stale \/ unverified/i);
            assert.equal(page.execution.hidden, true);
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else if (mode === "boundary-lifecycle") {
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("refresh keeps only the selected run and reconnect drops transfers", async () => {
        const calls = [];
        const selection = { root: consumerRoot, planId: "abc123" };
        const ctx = { instanceId: "run-fixture", session: { sessionId: "disposable-fixture" },
            workingDirectory: consumerRoot, input: selection };
        const input = { source: { kind: "issue", runId: "owner-run" } };
        const other = { source: { kind: "ordinary", runId: "other-run" } };
        // The real plan transport and owner readers are covered separately.
        const canvas = createPlanCanvas(options => options, async (plan, dir, transfer, reason = "supply") => {
            calls.push([plan, dir, transfer, reason]);
            const Execution = transfer ? { Status: "snapshot", RunId: transfer.source.runId, Assignments: [{
                SessionId: "owner-child", Status: reason === "refresh" ? "stale" : "live",
            }] } : null;
            return { PlanId: "abc123", Slug: "intent", Root: consumerRoot, Progress: { Completed: 0, Total: 3 }, Execution };
        });
        try {
            const opened = await canvas.open(ctx);
            const action = canvas.actions.find(item => item.name === "show_execution");
            await action.handler({ ...ctx, input });
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            assert.match(page.snapshot.innerHTML, /owner-child; observation live/);
            await page.click();
            assert.deepEqual(calls.at(-1), [selection, consumerRoot, input, "refresh"]);
            assert.match(page.snapshot.innerHTML, /owner-child; observation stale/);
            await action.handler({ ...ctx, input: other });
            await page.click();
            assert.deepEqual(calls.at(-1), [selection, consumerRoot, other, "refresh"]);
            assert.match(page.snapshot.innerHTML, /other-run/);
            assert.doesNotMatch(page.snapshot.innerHTML, /owner-run/);
            const rehydrated = await canvas.open({ ...ctx, reason: "rehydrate" });
            assert.equal(calls.at(-1)[2], undefined);
            assert.doesNotMatch(await (await fetch(rehydrated.url)).text(), /owner-child|other-run/);
            await assert.rejects(fetch(opened.url));
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else {
    throw new Error(`Unknown canvas fixture mode: ${mode}`);
}
