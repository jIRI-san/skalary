import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { test } from "node:test";
import { pathToFileURL } from "node:url";
import { join } from "node:path";
import { readFile, rename, writeFile } from "node:fs/promises";
import { runInNewContext } from "node:vm";

const [mode, packageRoot, consumerRoot, sdkRoot, canvasSdkRoot] = process.argv.slice(2);
const manifest = JSON.parse(await readFile(join(packageRoot, "plugin.json"), "utf8"));
assert.equal(typeof manifest.extensions, "string", "The installed manifest must declare its extension directory");
const extensionRoot = join(packageRoot, manifest.extensions, manifest.name);
const { refreshScript, renderPlan, planLabel } = await import(pathToFileURL(join(extensionRoot, "renderer.mjs")));

function assertReadOnlyHtml(html) {
    assert.deepEqual([...html.matchAll(/<script\b[^>]*>[\s\S]*?<\/script>/gi)].map(match => match[0]),
        [`<script>${refreshScript}</script>`]);
    for (const [button] of html.matchAll(/<button\b[^>]*>/gi)) {
        assert.match(button, /^<button (?:id="canvas-refresh" type="button"|type="button" data-plan-id="[0-9a-f]{6}")>$/);
    }
    assert.doesNotMatch(html, /<a\b|<form\b|<iframe\b|<svg\b|<img\b|\son\w+=/i);
}

function mountRefresh(html, url) {
    assertReadOnlyHtml(html);
    let onClick;
    let onSelect;
    const button = {
        addEventListener(type, handler) {
            assert.equal(type, "click");
            onClick = handler;
        },
    };
    const snapshot = {
        innerHTML: html.match(/<div id="canvas-snapshot">([\s\S]+)<\/div>\n<\/main>/)[1],
        addEventListener(type, handler) {
            assert.equal(type, "click");
            onSelect = handler;
        },
    };
    const status = {};
    const execution = {};
    const requests = [];
    const elements = {
        "canvas-refresh": button, "canvas-refresh-status": status,
        "canvas-snapshot": snapshot, "canvas-execution": execution,
    };
    runInNewContext(html.match(/<script>([\s\S]+)<\/script>/)[1], {
        document: { getElementById: id => elements[id] },
        fetch: (path, options) => {
            assert.match(path, /^\.\/(?:refresh|select\/[0-9a-f]{6})$/);
            assert.equal(options.method, "POST");
            assert.equal(options.body, undefined);
            assert.equal(options.credentials, "omit");
            requests.push(path);
            return fetch(new URL(path, url), options);
        },
    });
    return { snapshot, status, execution, requests, click: () => onClick({ currentTarget: button }),
        choose: id => onSelect({ target: { closest: () => ({ dataset: { planId: id } }) } }) };
}

if (mode === "references") {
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
        assert.match(html, /<h1>abc123 \u2014 intent<\/h1>/);
        assert.match(html, /Draft \/ unverified criteria/);
        assert.match(html, /&lt;script&gt;/);
        assertReadOnlyHtml(html);
        assert.match(html, /Freshness is unverified/);
        assert.match(html, /not accepted work/);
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
} else if (mode === "provider") {
    const { createCanvas } = await import(pathToFileURL(join(sdkRoot, "extension.js")));
    const { createPlanCanvas } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
    test("packaged provider opens the selected fixture through the real SDK canvas callback", async () => {
        const canvas = createPlanCanvas(createCanvas);
        assert.equal(canvas.declaration.id, "planning-execution-canvas");
        assert.deepEqual(canvas.declaration.inputSchema.dependencies, { root: ["planId"], planId: ["root"] });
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
            assert.ok(response.headers.get("content-security-policy").includes(`script-src 'sha256-${hash}'; connect-src 'self'`));
            assert.match(response.headers.get("content-security-policy"), /default-src 'none';.*form-action 'none'/);
            assertReadOnlyHtml(html);
            assert.match(html, /abc123 \u2014 intent/);
            assert.match(html, /Show one authorized local result/);
            assert.match(html, /Recorded wording: \u201ccaf\u00e9\u201d/);
            assert.match(html, /Verified criteria baseline/);
            assert.match(html, /\/cip abc123\nPlan: abc123 \u2014 intent\nRevisit: assets\/decisions.md DEC-1/);
            assert.match(html, /No capture record is present/);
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
                assert.match(initial, /data-plan-id="abc123">abc123 \u2014 intent/);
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
    test("selection transport sends only identity and clears transferred execution, including failed switches", async () => {
        const plans = ["abc123", "def456"].map(PlanId => ({ PlanId, Slug: "intent", Identity: PlanId }));
        const canvas = createPlanCanvas(options => options, async (selection, dir, execution) => {
            if (!selection.planId) return { Root: consumerRoot, Status: "ready", Plans: plans };
            return { Root: consumerRoot, PlanId: selection.planId, Slug: "intent", Progress: { Completed: 0, Total: 3 },
                Execution: execution ? { RunId: "previous-owner-run", Status: "snapshot" } : null };
        });
        const ctx = { instanceId: "switch", session: { sessionId: "fixture" }, workingDirectory: consumerRoot };
        try {
            const opened = await canvas.open(ctx);
            await assert.rejects(canvas.actions[0].handler({ ...ctx, input: {} }), /selected plan/);
            const choose = id => fetch(new URL(`select/${id}`, opened.url), {
                method: "POST", headers: { "X-Skalary-Canvas-Select": "1" },
            });
            const page = mountRefresh(await (await fetch(opened.url)).text(), opened.url);
            await page.choose("abc123");
            assert.deepEqual(page.requests, ["./select/abc123"]);
            assert.match(page.status.textContent, /Plan selected. No run inferred/);
            await canvas.actions[0].handler({ ...ctx, input: { source: {} } });
            assert.match(await (await fetch(opened.url)).text(), /previous-owner-run/);
            assert.equal((await choose("def456")).status, 200);
            assert.doesNotMatch(await (await fetch(opened.url)).text(), /previous-owner-run/);
            await canvas.actions[0].handler({ ...ctx, input: { source: {} } });
            assert.equal((await choose("ffffff")).status, 503);
            assert.doesNotMatch(await (await fetch(opened.url)).text(), /previous-owner-run|Execution snapshot/);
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
