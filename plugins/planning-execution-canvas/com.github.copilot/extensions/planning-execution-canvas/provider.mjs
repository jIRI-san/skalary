import { createServer } from "node:http";
import { createHash, randomBytes } from "node:crypto";
import { execFile } from "node:child_process";
import { isAbsolute } from "node:path";
import { fileURLToPath } from "node:url";
import manifest from "./extension.json" with { type: "json" };
import { refreshScript, renderPlan, renderSnapshot, planLabel } from "./renderer.mjs";

const reader = fileURLToPath(new URL(
    "../../../skills/planning-execution-canvas/scripts/Read-PlanningCanvas.ps1", import.meta.url,
));
const scriptHash = createHash("sha256").update(refreshScript).digest("base64");

export async function readPlan(selection, workingDirectory, execution, reason = "supply") {
    const input = execution ? JSON.stringify({
        source: execution.source, observations: execution.observations ?? [],
        podmanObservation: execution.podmanObservation,
        transientCurrent: reason === "supply",
    }) : null;
    if (input && Buffer.byteLength(input) > 1024 * 1024) {
        throw new Error("Canvas execution input exceeds the bounded view size.");
    }
    const args = [
        "-NoLogo", "-NoProfile", "-NonInteractive", "-File", reader,
        "-RepoRoot", selection.root, "-PlanId", selection.planId,
        ...(input ? ["-ExecutionInput"] : []),
    ];
    const stdout = await new Promise((resolve, reject) => {
        const child = execFile("pwsh", args,
            { cwd: workingDirectory, env: { ...process.env, GIT_OPTIONAL_LOCKS: "0" },
                windowsHide: true, timeout: 30000, maxBuffer: 2 * 1024 * 1024 },
            (error, output) => error ? reject(error) : resolve(output));
        child.stdin.on("error", reject);
        child.stdin.end(input ?? "");
    });
    const snapshot = JSON.parse(stdout);
    if (snapshot.PlanId !== selection.planId || !snapshot.Slug) {
        throw new Error("The reader returned a different or unresolved plan identity.");
    }
    return snapshot;
}

// Derived from the native canvas scaffold: one loopback server per panel, closed on onClose.
export function createPlanCanvas(createCanvas, load = readPlan) {
    const servers = new Map();
    const [declaration] = manifest.canvases;

    async function close(instanceId) {
        const entry = servers.get(instanceId);
        if (!entry) return;
        servers.delete(instanceId);
        entry.read = null;
        await new Promise((resolve, reject) => {
            entry.server.close(error => error ? reject(error) : resolve());
            entry.server.closeAllConnections();
        });
    }

    async function refresh(entry) {
        if (entry.read) return 409;
        const read = entry.read = Symbol();
        try {
            const snapshot = await load(entry.selection, entry.workingDirectory, entry.execution, "refresh");
            if (entry.read !== read) return 409;
            entry.snapshot = snapshot;
            entry.freshness = "refreshed";
            return 200;
        } catch {
            if (entry.read !== read) return 409;
            entry.snapshot = {
                ...entry.snapshot,
                Execution: { Status: "unavailable", Detail: "The selected sources could not be revalidated." },
            };
            entry.freshness = "stale";
            return 503;
        } finally {
            if (entry.read === read) entry.read = null;
        }
    }

    return createCanvas({
        ...declaration,
        actions: declaration.actions.map(action => ({
            ...action,
            handler: async ctx => {
                const entry = servers.get(ctx.instanceId);
                if (!entry) throw new Error("Open a selected plan before supplying an owner result.");
                // A source switch supersedes any pending read and never restores the old transfer.
                const read = entry.read = Symbol();
                entry.execution = null;
                entry.snapshot = {
                    ...entry.snapshot, Execution: { Status: "unavailable", Detail: "Owner transfer is being re-read." },
                };
                try {
                    const snapshot = await load(entry.selection, entry.workingDirectory, ctx.input);
                    if (entry.read !== read) throw new Error("The selected source changed during the owner read.");
                    entry.execution = ctx.input;
                    entry.snapshot = snapshot;
                    entry.freshness = "initial";
                    return snapshot.Execution;
                } catch (error) {
                    if (entry.read === read) {
                        entry.snapshot.Execution = { Status: "unavailable", Detail: "Owner transfer failed; previous execution data was cleared." };
                        entry.freshness = "stale";
                    }
                    throw error;
                } finally {
                    if (entry.read === read) entry.read = null;
                }
            },
        })),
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
            const snapshot = await load(selection, ctx.workingDirectory);
            const route = `/${randomBytes(24).toString("hex")}/`;
            const server = createServer(async (request, response) => {
                response.setHeader("Cache-Control", "no-store");
                response.setHeader("X-Content-Type-Options", "nosniff");
                response.setHeader("Referrer-Policy", "no-referrer");
                response.setHeader("Content-Security-Policy",
                    `default-src 'none'; style-src 'unsafe-inline'; script-src 'sha256-${scriptHash}'; connect-src 'self'; base-uri 'none'; form-action 'none'`);
                const get = request.method === "GET" && request.url === route;
                const reread = request.method === "POST" && request.url === `${route}refresh` &&
                    request.headers["x-skalary-canvas-refresh"] === "1" &&
                    !request.headers["transfer-encoding"] &&
                    (request.headers["content-length"] ?? "0") === "0";
                if ((!get && !reread) || request.headers.host !== new URL(entry.url).host) {
                    response.writeHead(404);
                    response.end("Not found");
                    return;
                }
                const status = reread ? await refresh(entry) : 200;
                if (response.destroyed) return;
                response.setHeader("Content-Type", "text/html; charset=utf-8");
                response.writeHead(status);
                response.end(get ? renderPlan(entry.snapshot, entry.freshness) :
                    renderSnapshot(entry.snapshot, entry.freshness));
            });
            await new Promise((resolve, reject) => {
                server.once("error", reject);
                server.listen(0, "127.0.0.1", resolve);
            });
            const entry = {
                server,
                url: `http://127.0.0.1:${server.address().port}${route}`,
                selection: { root: snapshot.Root, planId: selection.planId },
                workingDirectory: ctx.workingDirectory,
                snapshot, freshness: "initial", execution: null, read: null,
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
