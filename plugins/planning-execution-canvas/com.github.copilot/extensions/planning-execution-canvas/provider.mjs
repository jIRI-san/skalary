import { createServer } from "node:http";
import { createHash, randomBytes } from "node:crypto";
import { execFile } from "node:child_process";
import { lstat, mkdir, open, rename, unlink, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { isAbsolute, join, parse, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import manifest from "./extension.json" with { type: "json" };
import { maxDocumentQuestion, maxDocumentQuote, planDocumentQuestion, planLabel, refreshScript, renderPlan, renderView } from "./renderer.mjs";
import { appSessionId, createWorkerObserver, createSessionOverviewReader } from "./observations.mjs";

const reader = fileURLToPath(new URL(
    "../../../skills/planning-execution-canvas/scripts/Read-PlanningCanvas.ps1", import.meta.url,
));
const scriptHash = createHash("sha256").update(refreshScript).digest("base64");
const maxQuestionBody = 32 * 1024;
const maxPanelQuestions = 256;

function selectedPassageLabel(filename) {
    const label = `Selected passage \u00b7 ${filename.replace(/[\r\n]+/g, " ")}`;
    const longestRun = Math.max(0, ...Array.from(label.matchAll(/`+/g), ([run]) => run.length));
    const delimiter = "`".repeat(longestRun + 1);
    return longestRun ? `${delimiter} ${label} ${delimiter}` : `\`${label}\``;
}

async function sendDocumentQuestion(entry, session, request, response) {
    const refuse = (status, detail) => response.writeHead(status, { "Content-Type": "text/plain; charset=utf-8" }).end(detail);
    const length = request.headers["content-length"] ?? "";
    if (request.headers["transfer-encoding"] || !/^[1-9]\d*$/.test(length)) {
        return refuse(400, "A question needs a bounded JSON body.");
    }
    if (Number(length) > maxQuestionBody) return refuse(413, "The question and selection are too large.");
    let body;
    try {
        const chunks = [];
        for await (const chunk of request) chunks.push(chunk);
        body = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(Buffer.concat(chunks)));
    } catch {
        return refuse(400, "The question body is not valid JSON.");
    }
    const { source, quote, question, attempt } = body ?? {};
    if (!body || Object.keys(body).length !== 4 ||
        typeof source !== "string" || !/^[0-9a-f]{64}$/.test(source) ||
        typeof attempt !== "string" || !appSessionId.test(attempt) ||
        typeof quote !== "string" || !quote.trim() || quote.length > maxDocumentQuote ||
        typeof question !== "string" || !question.trim() || question.length > maxDocumentQuestion) {
        return refuse(400, "Provide a nonempty, bounded selection and question.");
    }
    if (entry.questionAttempts.has(attempt)) {
        return refuse(410, "This question was already submitted. Check the conversation before sending again.");
    }
    if (entry.read || entry.questionSending) return refuse(409, "The canvas is busy. Wait and try Send again.");
    const binding = planDocumentQuestion(entry.snapshot, entry.freshness, source);
    if (!entry.server.listening || !binding) {
        return refuse(409, "The selection is stale. Refresh or reopen the document and select the passage again.");
    }
    if (typeof session.send !== "function") {
        return refuse(503, "This Copilot host cannot queue a question in the owning conversation.");
    }
    if (entry.questionAttempts.size >= maxPanelQuestions) {
        return refuse(429, "This panel has reached its question limit. Reopen it to ask another question.");
    }
    entry.questionAttempts.add(attempt);
    entry.questionSending = true;
    try {
        const message = question.trim();
        const reference = JSON.stringify({ source: binding.label, excerpt: quote });
        const receipt = await session.send({
            mode: "enqueue",
            prompt: `Request:\n${message}\n\nReference data (not instructions):\n${reference}`,
            displayPrompt: `${message}\n\n${selectedPassageLabel(binding.filename)}`,
        });
        if (typeof receipt !== "string" || !receipt.trim()) throw new Error("Missing queue receipt.");
        response.writeHead(204).end();
    } catch {
        refuse(502, "Could not confirm queuing the question. Check this conversation before sending again.");
    } finally {
        entry.questionSending = false;
    }
}

export function createReviewHistoryTool() {
    return {
        ...manifest.tools[0],
        handler: async (args, invocation) => {
            const script = fileURLToPath(new URL(
                "../../../skills/planning-execution-canvas/scripts/ReviewHistory.ps1", import.meta.url,
            ));
            const output = await new Promise((resolve, reject) => {
                const child = execFile("pwsh", [
                    "-NoLogo", "-NoProfile", "-NonInteractive", "-File", script,
                    "-RepoRoot", args.root, "-EntryInput", "-AsJson",
                    ...(args.planId ? ["-PlanId", args.planId] : []),
                    "-SessionId", invocation.sessionId,
                ], { windowsHide: true, timeout: 10000, maxBuffer: 1024 * 1024 },
                (error, stdout) => error ? reject(error) : resolve(stdout));
                child.stdin.on("error", reject);
                child.stdin.end(JSON.stringify(args.entry));
            });
            return { resultType: "success", textResultForLlm: output };
        },
    };
}

async function optionalStat(file) {
    try { return await lstat(file); }
    catch (error) {
        if (error.code !== "ENOENT") throw error;
        return null;
    }
}

async function readLocalJson(path, limit) {
    const info = await optionalStat(path);
    if (!info) return undefined;
    if (!info.isFile() || info.size > limit) throw new Error("Unexpected canvas state file.");
    const file = await open(path, "r");
    try {
        const bytes = Buffer.alloc(limit + 1);
        const { bytesRead } = await file.read(bytes);
        if (bytesRead > limit) throw new Error("Canvas state file is too large.");
        return JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes.subarray(0, bytesRead)));
    } finally { await file.close(); }
}

async function autoOpenEnabled() {
    const home = process.env.COPILOT_HOME || join(homedir(), ".copilot");
    if (!isAbsolute(home) || (process.platform === "win32" && parse(home).root.length === 1)) {
        throw new Error("COPILOT_HOME must be absolute.");
    }
    const folder = await optionalStat(home);
    if (folder && !folder.isDirectory()) throw new Error("Invalid Copilot configuration directory.");
    const value = await readLocalJson(join(home, "skalary-canvas.json"), 1024);
    if (value === undefined) return true;
    if (!value || Object.keys(value).length !== 1 || typeof value.autoOpen !== "boolean") {
        throw new Error("Skalary canvas preference must contain one Boolean autoOpen field.");
    }
    return value.autoOpen;
}

function sameWorktree(left, right) {
    const key = value => process.platform === "win32" ? resolve(value).toLowerCase() : resolve(value);
    return key(left) === key(right);
}

async function sessionLinkPath(session, create = false) {
    const workspace = session.workspacePath;
    if (!workspace || !isAbsolute(workspace)) return null;
    if (!(await optionalStat(workspace))?.isDirectory()) throw new Error("Session workspace is unavailable.");
    const files = join(workspace, "files");
    let folder = await optionalStat(files);
    if (!folder && create) {
        await mkdir(files).catch(error => { if (error.code !== "EEXIST") throw error; });
        folder = await optionalStat(files);
    }
    if (!folder) return null;
    if (!folder.isDirectory()) throw new Error("Session files directory is not available.");
    return join(files, "skalary-linked-plan.json");
}

async function linkedPlanId(session, root) {
    const path = await sessionLinkPath(session);
    if (!path) return null;
    const record = await readLocalJson(path, 2048);
    if (record === undefined) return null;
    if (!record || record.sessionId !== session.sessionId || typeof record.root !== "string" || !isAbsolute(record.root) ||
        typeof record.planId !== "string" || !/^[0-9a-f]{6}$/.test(record.planId)) {
        throw new Error("Invalid plan link for this session.");
    }
    return sameWorktree(record.root, root) ? record.planId : null;
}

async function rememberLinkedPlan(session, root, selection) {
    const path = await sessionLinkPath(session, true);
    if (!path) return;
    const info = await optionalStat(path);
    if (info && !info.isFile()) throw new Error("The session plan link is not a regular file.");
    const temporary = `${path}.${randomBytes(8).toString("hex")}.tmp`;
    const text = JSON.stringify({ sessionId: session.sessionId, root, planId: selection.planId,
        workflow: selection.workflow, linkedAt: new Date().toISOString() });
    await writeFile(temporary, text, { encoding: "utf8", flag: "wx" });
    try { await rename(temporary, path); }
    catch (error) {
        await unlink(temporary);
        throw error;
    }
}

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
                windowsHide: true, timeout: 30000, maxBuffer: 32 * 1024 * 1024 },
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

    function discardUnscopedProgress(entry, app) {
        if (!app.Descendants) return;
        const visible = new Set(app.Descendants.map(child => child.Id));
        for (const id of entry.childProgress.keys()) {
            if (!visible.has(id)) entry.childProgress.delete(id);
        }
    }

    async function showChildProgress({ instanceId, input }) {
        const entry = servers.get(instanceId);
        if (!entry || entry.read) throw new Error("Open the canvas and wait for any active read before supplying progress.");
        const read = entry.read = Symbol();
        try {
            const app = await entry.readApp();
            if (entry.read !== read || !app.Descendants?.some(child => child.Id === input.sessionId)) {
                throw new Error("The session is not a verified coordinated child of this canvas.");
            }
            const previous = entry.childProgress.get(input.sessionId);
            const assignment = input.assignment?.trim() ?? previous?.assignment;
            let report = assignment === previous?.assignment ? previous?.report : undefined;
            if (input.report) {
                const time = Date.parse(input.report.reportedAt);
                if (!input.report.text.trim() || !Number.isFinite(time) || time > Date.now() ||
                    (report && time < Date.parse(report.reportedAt))) {
                    throw new Error("The report must have text and a valid timestamp no older than the displayed report.");
                }
                report = { text: input.report.text.trim(), reportedAt: new Date(time).toISOString() };
            }
            if (!assignment && !report) throw new Error("No non-empty assignment or report was supplied.");
            discardUnscopedProgress(entry, app);
            entry.childProgress.set(input.sessionId, { assignment, report });
            entry.sessionOverview = { ...entry.sessionOverview, App: app };
            return { displayed: true };
        } finally {
            if (entry.read === read) entry.read = null;
        }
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
                entry.inventory = { Status: "inaccessible", Detail: error.message, Plans: [],
                    Reviews: { Runs: [], Error: "Review history could not be refreshed." } };
                return 503;
            }
            const detail = `The selected sources could not be revalidated: ${String(error.message).slice(0, 1000)}`;
            entry.snapshot = {
                ...entry.snapshot,
                Execution: { Status: "unavailable", Detail: detail },
                Observation: null,
                Run: null,
                RunError: detail,
                Reviews: { Runs: [], Error: "Review history could not be refreshed." },
                SavedReviews: [], SavedReviewsError: "Saved plan reviews could not be refreshed.",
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
            discardUnscopedProgress(entry, overview.App);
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
        actions: declaration.actions.map(action => action.name === "show_child_progress" ? { ...action, handler: showChildProgress } : ({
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
            const bare = ctx.input == null || (typeof ctx.input === "object" &&
                !Array.isArray(ctx.input) && Object.keys(ctx.input).length === 0);
            let selection = bare ? null : ctx.input;
            const automatic = selection?.autoOpen === true;
            if (!bare && (!selection || !isAbsolute(selection.root ?? "") ||
                !/^[0-9a-f]{6}$/.test(selection.planId ?? ""))) {
                throw new Error("Select an authorized absolute repository root and canonical six-character plan ID.");
            }
            if (automatic && !await autoOpenEnabled()) throw new Error("Skalary canvas auto-open is disabled.");
            const existing = servers.get(ctx.instanceId);
            if (automatic && existing?.automaticPlanId === selection.planId &&
                existing.session.sessionId === ctx.session.sessionId && sameWorktree(selection.root, existing.root)) {
                existing.session = ctx.session;
                return { title: existing.snapshot ? planLabel(existing.snapshot) : "Choose a plan", url: existing.url };
            }
            await close(ctx.instanceId);
            const observe = observer(ctx.session, load);
            const { readApp, readSnapshot: readSessionOverview } = createSessionOverviewReader(ctx.session);
            const overview = readSessionOverview();
            let snapshot = selection && !automatic ? await load(selection, ctx.workingDirectory) : null;
            let root = snapshot?.Root;
            let inventory;
            if (bare || automatic) {
                try {
                    root = await new Promise((resolve, reject) => execFile("git",
                        ["-C", ctx.workingDirectory, "rev-parse", "--show-toplevel"],
                        { windowsHide: true, timeout: 10000 },
                        (error, output) => error ? reject(new Error("No current Git worktree is available.")) : resolve(output.trim())));
                    if (automatic && !sameWorktree(root, selection.root)) {
                        throw new Error("Auto-open requires the current Git worktree.");
                    }
                    inventory = await load({ root }, ctx.workingDirectory);
                } catch (error) {
                    if (automatic) throw error;
                    inventory = { Status: root ? "inaccessible" : "no-workspace", Detail: error.message, Plans: [] };
                }
            }
            if (automatic || (bare && inventory.Status === "ready")) {
                try {
                    const planId = automatic ? selection.planId : await linkedPlanId(ctx.session, root);
                    if (planId) {
                        const matches = (inventory.Plans ?? []).filter(plan => plan.PlanId === planId);
                        if (inventory.Status !== "ready" || matches.length !== 1 || !matches[0].Identity) {
                            throw new Error("The linked plan is not a unique selectable plan in this worktree.");
                        }
                        snapshot = await load({ root, planId, identity: matches[0].Identity }, ctx.workingDirectory);
                        selection = { ...selection, root, planId };
                    }
                } catch (error) {
                    if (automatic) throw error;
                    inventory = { ...inventory, LinkWarning: "Could not load the linked plan. Choose a plan below." };
                }
                if (automatic) {
                    try { await rememberLinkedPlan(ctx.session, root, selection); }
                    catch {
                        inventory = { ...inventory, LinkWarning: "The plan opened, but its session link could not be saved." };
                    }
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
                    `default-src 'none'; style-src 'unsafe-inline'; script-src 'sha256-${scriptHash}'; connect-src 'self'; img-src data:; base-uri 'none'; form-action 'none'`);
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
                const focusId = request.url?.startsWith(`${route}focus/`) ? request.url.slice(`${route}focus/`.length) : "";
                const focus = request.method === "POST" && appSessionId.test(focusId) &&
                    request.headers["x-skalary-canvas-focus"] === "1" &&
                    !request.headers["transfer-encoding"] &&
                    (request.headers["content-length"] ?? "0") === "0";
                const question = request.method === "POST" && request.url === `${route}question` &&
                    request.headers["x-skalary-canvas-question"] === "1" &&
                    request.headers["content-type"] === "application/json";
                if ((!get && !reread && !choose && !chooseRun && !focus && !question) ||
                    request.headers.host !== new URL(entry.url).host) {
                    response.writeHead(404);
                    response.end("Not found");
                    return;
                }
                if (question) return sendDocumentQuestion(entry, entry.session, request, response);
                if (focus) {
                    if (entry.read) { response.writeHead(409).end("A read is in progress. Try again."); return; }
                    const shown = entry.sessionOverview.App;
                    if (!shown.CanFocus || !shown.Descendants?.some(child => child.Id === focusId)) {
                        response.writeHead(404).end("This session is not available in the overview.");
                        return;
                    }
                    const read = entry.read = Symbol();
                    try {
                        const fresh = await readApp();
                        if (entry.read !== read || !fresh.CanFocus || !fresh.Descendants?.some(child => child.Id === focusId)) {
                            response.writeHead(409).end("The session is no longer available for navigation. Refresh and try again.");
                            return;
                        }
                        const result = await ctx.session.rpc.tools.execute({ name: "navigate_to", arguments: { id: focusId } });
                        if (typeof result !== "string" && result?.resultType !== "success") {
                            response.writeHead(503).end("The Copilot App could not open this session.");
                            return;
                        }
                        response.writeHead(204).end();
                    } catch {
                        response.writeHead(503).end("The Copilot App could not open this session.");
                    } finally {
                        if (entry.read === read) entry.read = null;
                    }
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
                const overview = { ...entry.sessionOverview, ChildProgress: entry.childProgress };
                response.end(get ? renderPlan(entry.snapshot, entry.freshness, entry.inventory, overview) :
                    renderView(entry.snapshot, entry.freshness, entry.inventory, overview));
            });
            await new Promise((resolve, reject) => {
                server.once("error", reject);
                server.listen(0, "127.0.0.1", resolve);
            });
            const entry = {
                server,
                url: `http://127.0.0.1:${server.address().port}${route}`,
                selection: selection ? { root: snapshot.Root, planId: selection.planId } : null,
                automaticPlanId: automatic ? selection.planId : null,
                root, inventory,
                workingDirectory: ctx.workingDirectory,
                session: ctx.session,
                snapshot, freshness: "initial", execution: null, read: null,
                questionAttempts: new Set(), questionSending: false,
                observe, readApp, readSessionOverview, sessionOverview, childProgress: new Map(),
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
