import { execFile } from "node:child_process";
import { randomBytes } from "node:crypto";
import { readFile } from "node:fs/promises";
import { createServer } from "node:http";
import { fileURLToPath } from "node:url";
import manifest from "./extension.json" with { type: "json" };
import { renderWikiMarkdown } from "./markdown.mjs";

const script = fileURLToPath(new URL("../../../scripts/Invoke-PersonalWiki.ps1", import.meta.url));
const limit = 4096;
const allowedFields = new Set(["view", "vaultKey", "topicId", "noteId", "recordId", "revision", "decision",
    "taskId", "taskText", "dueDate", "title", "description"]);
const actions = ["decide", "moveInbox", "openEditor", "editDocument", "editTask", "completeTask"];

export async function readWikiOverview(input, timeZone, asOf) {
    const args = ["-NoLogo", "-NoProfile", "-NonInteractive", "-File", script, "-Action", "WikiOverview",
        ...(timeZone ? ["-TimeZone", timeZone] : []), ...(asOf ? ["-AsOf", asOf] : [])];
    const result = await new Promise((resolve, reject) => {
        const child = execFile("pwsh", args, {
            windowsHide: true, timeout: 30000, maxBuffer: 4 * 1024 * 1024,
            env: { ...process.env, NO_COLOR: "1" },
        }, (error, stdout, stderr) => {
            if (!error) { resolve(stdout); return; }
            const detail = stderr.trim().slice(0, 1000);
            reject(new Error(error.killed ? "The wiki operation exceeded 30 seconds; refresh to check current state."
                : detail || "The local wiki helper did not complete. Check that PowerShell 7 and vault access are available."));
        });
        child.stdin.on("error", error => { if (error.code !== "EPIPE") reject(error); });
        child.stdin.end(JSON.stringify(input));
    });
    return JSON.parse(result);
}

// Native canvas scaffold: one private loopback route per open instance.
export function createWikiCanvas(createCanvas, load = readWikiOverview) {
    const [declaration] = manifest.canvases;
    const servers = new Map();

    async function start(input) {
        let vaultKey = input.vaultKey ?? input.workVaultKey;
        const [page, client, fuse] = await Promise.all(["index.html", "client.js", "vendor/fuse.basic.min.js"].map(file =>
            readFile(new URL(`./${file}`, import.meta.url))));
        const route = `/${randomBytes(24).toString("hex")}/`;
        const scripts = new Map([[`${route}client.js`, client], [`${route}vendor/fuse.basic.min.js`, fuse]]);
        let origin;
        const server = createServer({ requestTimeout: 10000 }, async (request, response) => {
            response.setHeader("Cache-Control", "no-store");
            response.setHeader("X-Content-Type-Options", "nosniff");
            response.setHeader("Referrer-Policy", "no-referrer");
            response.setHeader("Content-Security-Policy",
                "default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; connect-src 'self'; img-src data:; base-uri 'none'; form-action 'none'");
            if (request.headers.host !== new URL(origin).host ||
                (request.headers.origin && request.headers.origin !== origin)) {
                response.writeHead(404).end("Not found");
                return;
            }
            if (request.method === "GET" && request.url === route) {
                response.writeHead(200, { "Content-Type": "text/html; charset=utf-8" }).end(page);
                return;
            }
            if (request.method === "GET" && scripts.has(request.url)) {
                response.writeHead(200, { "Content-Type": "text/javascript; charset=utf-8" }).end(scripts.get(request.url));
                return;
            }
            if (request.method !== "POST" || request.url !== `${route}request` ||
                request.headers["x-skalary-wiki"] !== "1" || request.headers["content-type"] !== "application/json") {
                response.writeHead(404).end("Not found");
                return;
            }
            const size = Number(request.headers["content-length"]);
            if (request.headers["transfer-encoding"] || !Number.isInteger(size) || size < 2 || size > limit) {
                response.writeHead(400).end("Invalid request size");
                return;
            }
            response.setHeader("Content-Type", "application/json; charset=utf-8");
            let body;
            try {
                const chunks = [];
                for await (const chunk of request) chunks.push(chunk);
                body = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(Buffer.concat(chunks)));
                if (!body || typeof body !== "object" || Array.isArray(body) ||
                    !["browse", "tasks", "review", ...actions].includes(body.view) ||
                    Object.entries(body).some(([key, value]) => !allowedFields.has(key) || typeof value !== "string")) {
                    throw new Error("Invalid Wiki Overview request fields.");
                }
            } catch {
                response.writeHead(400).end(JSON.stringify({ error: "Use only Wiki Overview request fields." }));
                return;
            }
            try {
                if (vaultKey && body.vaultKey && body.vaultKey !== vaultKey) {
                    throw new Error("The selected wiki changed. Reopen Wiki Overview for the selected vault.");
                }
                const result = await load({
                    ...body, ...(vaultKey ? { vaultKey } : {}),
                }, input.timeZone);
                if (body.view === "browse" && result.Data.Document) {
                    result.Data.Document.Html = renderWikiMarkdown(result.Data.Document.Text, {
                        sourceLink: !result.Data.Document.Locations,
                    });
                }
                vaultKey ??= result.VaultKey;
                response.end(JSON.stringify(result));
            } catch (error) {
                response.writeHead(actions.includes(body.view) ? 409 : 503)
                    .end(JSON.stringify({ error: error.message }));
            }
        });
        await new Promise((resolve, reject) => {
            server.once("error", reject);
            server.listen(0, "127.0.0.1", resolve);
        });
        origin = `http://127.0.0.1:${server.address().port}`;
        return { server, url: origin + route };
    }

    return createCanvas({
        ...declaration,
        open: async ({ instanceId, input }) => {
            if (!servers.has(instanceId)) {
                const started = start(input ?? {});
                servers.set(instanceId, started);
                started.catch(() => { if (servers.get(instanceId) === started) servers.delete(instanceId); });
            }
            const entry = await servers.get(instanceId);
            return { url: entry.url, title: declaration.displayName };
        },
        onClose: async ({ instanceId }) => {
            const started = servers.get(instanceId);
            if (!started) return;
            servers.delete(instanceId);
            const { server } = await started;
            await new Promise((resolve, reject) => {
                server.close(error => error ? reject(error) : resolve());
                server.closeAllConnections();
            });
        },
    });
}
