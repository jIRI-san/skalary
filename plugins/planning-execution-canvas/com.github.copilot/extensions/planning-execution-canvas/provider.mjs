import { createServer } from "node:http";
import { createHash, randomBytes } from "node:crypto";
import { execFile } from "node:child_process";
import { isAbsolute } from "node:path";
import { fileURLToPath } from "node:url";
import manifest from "./extension.json" with { type: "json" };
import { refreshScript, renderPlan, renderView, planLabel } from "./renderer.mjs";
import { createWorkerObserver, createSessionOverviewReader } from "./observations.mjs";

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
        "-RepoRoot", selection.root,
        ...(selection.planId ? ["-PlanId", selection.planId] : ["-ListPlans"]),
        ...(selection.identity ? ["-ExpectedIdentity", selection.identity] : []),
        ...(selection.runId ? ["-RunId", selection.runId] : []),
        ...(selection.workerOwnerRoot ? ["-WorkerOwnerRoot", selection.workerOwnerRoot] : []),
        ...(input ? ["-ExecutionInput"] : []),
    ];
    const stdout = await new Promise((resolve, reject) => {
        const child = execFile("pwsh", args,
            { cwd: workingDirectory, env: { ...process.env, GIT_OPTIONAL_LOCKS: "0" },
                windowsHide: true, timeout: 30000, maxBuffer: 2 * 1024 * 1024 },
            (error, output) => error ? reject(error.killed
                ? new Error("Plan reader exceeded the 30-second limit.", { cause: error })
                : error) : resolve(output));
        child.stdin.on("error", reject);
        child.stdin.end(input ?? "");
    });
    const snapshot = JSON.parse(stdout);
    if (selection.planId && (snapshot.PlanId !== selection.planId || !snapshot.Slug)) {
        throw new Error("The reader returned a different or unresolved plan identity.");
    }
    return snapshot;
}

// Derived from the native canvas scaffold: one loopback server per panel, closed on onClose.
export function createPlanCanvas(createCanvas, load = readPlan, observer = createWorkerObserver) {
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

    async function refreshPlan(entry, read, overview) {
        try {
            if (!entry.selection) {
                if (!entry.root) return 503;
                const inventory = await load({ root: entry.root }, entry.workingDirectory);
                if (entry.read !== read) return 409;
                entry.inventory = inventory;
                return entry.inventory.Status === "ready" || entry.inventory.Status === "empty" ? 200 : 503;
            }
            const snapshot = await load(entry.selection, entry.workingDirectory, entry.execution, "refresh");
            // Keep the existing two-detail-read limit across runtime agents and run workers.
            await overview;
            if (entry.read !== read) return 409;
            snapshot.Observation = await entry.observe(snapshot);
            if (entry.read !== read) return 409;
            entry.snapshot = snapshot;
            entry.freshness = "refreshed";
            return 200;
        } catch (error) {
            if (entry.read !== read) return 409;
            if (!entry.selection) {
                entry.inventory = { Status: "inaccessible", Detail: error.message, Plans: [] };
                return 503;
            }
            const detail = `The selected sources could not be revalidated: ${String(error.message).slice(0, 1000)}`;
            entry.snapshot = {
                ...entry.snapshot,
                Execution: { Status: "unavailable", Detail: detail },
                Observation: null,
                Run: null,
                RunError: detail,
            };
            entry.freshness = "stale";
            return 503;
        }
    }

    async function refresh(entry) {
        if (entry.read) return 409;
        const read = entry.read = Symbol();
        try {
            const observation = entry.readSessionOverview();
            const [status, overview] = await Promise.all([refreshPlan(entry, read, observation), observation]);
            if (entry.read !== read) return 409;
            entry.sessionOverview = overview;
            return status;
        } finally {
            if (entry.read === read) entry.read = null;
        }
    }

    async function select(entry, id) {
        const candidate = entry.inventory?.Plans?.find(plan => plan.PlanId === id);
        const read = entry.read = Symbol();
        entry.selection = null;
        entry.snapshot = null;
        entry.execution = null;
        try {
            if (!candidate) throw new Error("Stale selection: refresh the plan list and choose again.");
            const inventory = await load({ root: entry.root }, entry.workingDirectory);
            if (entry.read !== read) return 409;
            entry.inventory = inventory;
            if (!["ready", "empty"].includes(inventory.Status)) return 503;
            const matches = inventory.Plans.filter(plan => plan.PlanId === id);
            if (matches.length !== 1 || matches[0].Identity !== candidate.Identity) {
                throw new Error("Stale selection: the plan changed or moved. Refresh the plan list and choose again.");
            }
            const snapshot = await load({ root: entry.root, planId: id, identity: candidate.Identity }, entry.workingDirectory);
            if (entry.read !== read) return 409;
            snapshot.Observation = await entry.observe(snapshot);
            if (entry.read !== read) return 409;
            entry.selection = { root: entry.root, planId: id };
            entry.snapshot = snapshot;
            entry.freshness = "initial";
            return 200;
        } catch (error) {
            if (entry.read !== read) return 409;
            entry.inventory = { ...entry.inventory, Status: "selection-error", Detail: error.message };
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
                if (!entry?.selection) throw new Error("Open a selected plan before supplying an owner result.");
                // A source switch supersedes any pending read and never restores the old transfer.
                const read = entry.read = Symbol();
                entry.execution = null;
                entry.selection = { root: entry.selection.root, planId: entry.selection.planId };
                entry.snapshot = {
                    ...entry.snapshot, Run: null, RunError: null, Observation: null,
                    Execution: { Status: "unavailable", Detail: "Owner transfer is being re-read." },
                };
                try {
                    const snapshot = await load(entry.selection, entry.workingDirectory, ctx.input);
                    if (entry.read !== read) throw new Error("The selected source changed during the owner read.");
                    snapshot.Observation = await entry.observe(snapshot);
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
            const bare = ctx.input == null || (typeof ctx.input === "object" &&
                !Array.isArray(ctx.input) && Object.keys(ctx.input).length === 0);
            const selection = bare ? null : ctx.input;
            if (!bare && (!selection || !isAbsolute(selection.root ?? "") ||
                !/^[0-9a-f]{6}$/.test(selection.planId ?? ""))) {
                throw new Error("Select an authorized absolute repository root and canonical six-character plan ID.");
            }
            const observe = observer(ctx.session, load);
            const readSessionOverview = createSessionOverviewReader(ctx.session);
            const overview = readSessionOverview();
            const snapshot = selection ? await load(selection, ctx.workingDirectory) : null;
            let root = snapshot?.Root;
            let inventory;
            if (bare) {
                try {
                    root = await new Promise((resolve, reject) => execFile("git",
                        ["-C", ctx.workingDirectory, "rev-parse", "--show-toplevel"],
                        { windowsHide: true, timeout: 10000 },
                        (error, output) => error ? reject(new Error("No current Git worktree is available.")) : resolve(output.trim())));
                    inventory = await load({ root }, ctx.workingDirectory);
                } catch (error) {
                    inventory = { Status: root ? "inaccessible" : "no-workspace", Detail: error.message, Plans: [] };
                }
            }
            const sessionOverview = await overview;
            if (snapshot) snapshot.Observation = await observe(snapshot);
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
                const choose = entry.inventory && request.method === "POST" &&
                    new RegExp(`^${route}select/[0-9a-f]{6}$`).test(request.url) &&
                    request.headers["x-skalary-canvas-select"] === "1" &&
                    !request.headers["transfer-encoding"] &&
                    (request.headers["content-length"] ?? "0") === "0";
                const chooseRun = entry.selection && request.method === "POST" &&
                    new RegExp(`^${route}run/(?:[A-Za-z0-9][A-Za-z0-9._-]{0,95})?$`).test(request.url) &&
                    request.headers["x-skalary-canvas-run"] === "1" &&
                    !request.headers["transfer-encoding"] &&
                    (request.headers["content-length"] ?? "0") === "0";
                if ((!get && !reread && !choose && !chooseRun) || request.headers.host !== new URL(entry.url).host) {
                    response.writeHead(404);
                    response.end("Not found");
                    return;
                }
                if (chooseRun) {
                    if (entry.read) { response.writeHead(409); response.end("Another read is pending."); return; }
                    const runId = request.url.slice(`${route}run/`.length);
                    if (runId && !entry.snapshot?.Runs?.some(run => run.RunId === runId)) {
                        response.writeHead(404); response.end("Unknown recorded run."); return;
                    }
                    entry.selection = { ...entry.selection, runId: runId || undefined };
                    entry.execution = null;
                    entry.snapshot.Execution = null;
                    entry.snapshot.Run = null;
                    entry.snapshot.Observation = null;
                }
                const status = choose ? await select(entry, request.url.slice(-6)) :
                    chooseRun ? await refresh(entry) :
                    reread ? await refresh(entry) : 200;
                if (response.destroyed) return;
                response.setHeader("Content-Type", "text/html; charset=utf-8");
                response.writeHead(status);
                response.end(get ? renderPlan(entry.snapshot, entry.freshness, entry.inventory, entry.sessionOverview) :
                    renderView(entry.snapshot, entry.freshness, entry.inventory, entry.sessionOverview));
            });
            await new Promise((resolve, reject) => {
                server.once("error", reject);
                server.listen(0, "127.0.0.1", resolve);
            });
            const entry = {
                server,
                url: `http://127.0.0.1:${server.address().port}${route}`,
                selection: selection ? { root: snapshot.Root, planId: selection.planId } : null,
                root, inventory,
                workingDirectory: ctx.workingDirectory,
                snapshot, freshness: "initial", execution: null, read: null,
                observe, readSessionOverview, sessionOverview,
            };
            servers.set(ctx.instanceId, entry);
            return {
                title: snapshot ? planLabel(snapshot) : "Choose a plan",
                url: entry.url,
                status: !snapshot ? "Choose a plan; no run selected" : snapshot.Baseline?.Status === "ready"
                    ? "Verified baseline snapshot; freshness unverified" : "Draft / unverified snapshot",
            };
        },
        onClose: async ctx => close(ctx.instanceId),
    });
}
