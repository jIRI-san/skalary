import { createServer } from "node:http";
import { randomBytes } from "node:crypto";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { isAbsolute } from "node:path";
import { fileURLToPath } from "node:url";
import manifest from "./extension.json" with { type: "json" };
import { renderPlan, planLabel } from "./renderer.mjs";

const execute = promisify(execFile);
const reader = fileURLToPath(new URL(
    "../../../skills/planning-execution-canvas/scripts/Read-PlanningCanvas.ps1", import.meta.url,
));

async function readPlan(selection, workingDirectory) {
    const { stdout } = await execute("pwsh", [
        "-NoLogo", "-NoProfile", "-NonInteractive", "-File", reader,
        "-RepoRoot", selection.root, "-PlanId", selection.planId,
    ], { cwd: workingDirectory, windowsHide: true, timeout: 30000, maxBuffer: 2 * 1024 * 1024 });
    const snapshot = JSON.parse(stdout);
    if (snapshot.PlanId !== selection.planId || !snapshot.Slug) {
        throw new Error("The reader returned a different or unresolved plan identity.");
    }
    return snapshot;
}

// Derived from the native canvas scaffold: one loopback server per panel, closed on onClose.
export function createPlanCanvas(createCanvas) {
    const servers = new Map();
    const [declaration] = manifest.canvases;

    async function close(instanceId) {
        const entry = servers.get(instanceId);
        if (!entry) return;
        servers.delete(instanceId);
        await new Promise((resolve, reject) => {
            entry.server.close(error => error ? reject(error) : resolve());
            entry.server.closeIdleConnections();
        });
    }

    return createCanvas({
        ...declaration,
        open: async ctx => {
            if (!ctx.session?.sessionId || !ctx.workingDirectory) {
                throw new Error("The canvas needs the current session and its working directory.");
            }
            // Rehydrate from the supplied source, never from a previous panel's snapshot.
            await close(ctx.instanceId);
            const selection = ctx.input;
            if (!selection || !isAbsolute(selection.root ?? "") ||
                !/^[0-9a-f]{6}$/.test(selection.planId ?? "")) {
                throw new Error("Select an authorized absolute repository root and canonical six-character plan ID.");
            }
            const snapshot = await readPlan(selection, ctx.workingDirectory);
            const route = `/${randomBytes(24).toString("hex")}/`;
            const html = renderPlan(snapshot);
            const server = createServer((request, response) => {
                response.setHeader("Cache-Control", "no-store");
                response.setHeader("X-Content-Type-Options", "nosniff");
                response.setHeader("Referrer-Policy", "no-referrer");
                response.setHeader("Content-Security-Policy",
                    "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'");
                if (request.method !== "GET" || request.url !== route ||
                    request.headers.host !== new URL(entry.url).host) {
                    response.writeHead(404);
                    response.end("Not found");
                    return;
                }
                response.setHeader("Content-Type", "text/html; charset=utf-8");
                response.end(html);
            });
            await new Promise((resolve, reject) => {
                server.once("error", reject);
                server.listen(0, "127.0.0.1", resolve);
            });
            const entry = {
                server,
                url: `http://127.0.0.1:${server.address().port}${route}`,
            };
            servers.set(ctx.instanceId, entry);
            return {
                title: planLabel(snapshot),
                url: entry.url,
                status: snapshot.Baseline?.Status === "ready"
                    ? "Verified baseline snapshot; freshness unverified" : "Draft / unverified snapshot",
            };
        },
        onClose: async ctx => close(ctx.instanceId),
    });
}
