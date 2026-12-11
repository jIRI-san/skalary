import assert from "node:assert/strict";
import { test } from "node:test";
import { pathToFileURL } from "node:url";
import { join } from "node:path";
import { readFile } from "node:fs/promises";

const [mode, packageRoot, consumerRoot, sdkRoot] = process.argv.slice(2);
const extensionRoot = join(packageRoot, "com.github.copilot", "extensions", "planning-execution-canvas");
const { renderPlan, planLabel } = await import(pathToFileURL(join(extensionRoot, "renderer.mjs")));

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
        assert.doesNotMatch(html, /<script\b|<a\b|<iframe\b|<svg\b|<img\b/i);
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
        assert.doesNotMatch(html, /<script\b|<a\b|<iframe\b|<svg\b|<img\b|<form\b/i);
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
        assert.doesNotMatch(html, /<script\b|<a\b|<form\b|<button\b|\son\w+=|requestId|questionId|token|timestamp/);
        const missing = renderPlan({ ...plan, ReturnReferences: [] });
        assert.doesNotMatch(missing, /Revisit:/);
        assert.match(missing, /No decision or criterion identifier is recorded/);
        const hostile = renderPlan({
            ...plan,
            Slug: '</textarea><script>alert(1)</script>',
            Planning: { Capture: { Error: "Capture withheld: sensitive content detected." } },
        });
        assert.doesNotMatch(hostile, /<script\b/);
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
        assert.doesNotMatch(html, /<script\b|<form\b|<button\b|<a\b|<iframe\b/i);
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
            assert.doesNotMatch(hostile, /<script\b|<a\b|<form\b/);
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
    const { createPlanCanvas, readPlan } = await import(pathToFileURL(join(extensionRoot, "provider.mjs")));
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
            assert.doesNotMatch(html, /<script\b|<form\b|<button\b|PRIVATE QUESTION ANSWER/);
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
        assert.deepEqual(canvas.declaration.inputSchema.required, ["root", "planId"]);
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
            assert.match(response.headers.get("content-security-policy"), /default-src 'none'/);
            const html = await response.text();
            assert.match(html, /abc123 \u2014 intent/);
            assert.match(html, /Show one authorized local result/);
            assert.match(html, /Verified criteria baseline/);
            assert.match(html, /\/cip abc123\nPlan: abc123 \u2014 intent\nRevisit: assets\/decisions.md DEC-1/);
            assert.match(html, /No capture record is present/);
            assert.equal((await fetch(new URL("/", opened.url))).status, 404);
            assert.equal((await fetch(opened.url, { method: "POST" })).status, 404);
            await assert.rejects(canvas.open({ ...ctx, input: { root: consumerRoot, planId: "ffffff" } }));
            await assert.rejects(fetch(opened.url));
            await assert.rejects(canvas.open({ ...ctx, input: { root: ".", planId: "abc123" } }),
                /authorized absolute repository root/);
        } finally {
            await canvas.onClose(ctx);
        }
    });
} else {
    throw new Error("Choose references, planning, return, execution or provider fixture mode.");
}
