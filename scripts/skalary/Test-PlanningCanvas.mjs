import assert from "node:assert/strict";
import { test } from "node:test";
import { pathToFileURL } from "node:url";
import { join } from "node:path";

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
    throw new Error("Choose references or provider fixture mode.");
}
