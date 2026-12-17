const text = value => typeof value === "string" ? value.slice(0, 500) : "";
const nonnegative = value => typeof value === "number" && Number.isFinite(value) && value >= 0;
const statusFlag = value => value === true || (value !== null && typeof value === "object" && !Array.isArray(value));
export const appSessionId = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i;

export function reportedCredits(metrics) {
    const status = metrics?.aiCreditsStatus;
    return ["complete", "partial"].includes(status) && nonnegative(metrics.totalNanoAiu)
        ? { Status: status, Value: metrics.totalNanoAiu / 1e9 }
        : { Status: "unavailable" };
}

function toolData(result) {
    if (typeof result !== "string" && result?.resultType !== "success") {
        throw new Error(result?.error || "Session inspection was not successful.");
    }
    const json = typeof result === "string" ? result : result.textResultForLlm;
    if (typeof json !== "string" || json.length > 256 * 1024) throw new Error("Session response is missing or too large.");
    return JSON.parse(json);
}

async function mapLimited(items, action) {
    const results = new Array(items.length);
    let next = 0;
    await Promise.all([0, 1].map(async () => {
        while (next < items.length) {
            const index = next++;
            results[index] = await action(items[index]);
        }
    }));
    return results;
}

// Timed-out RPCs remain in flight; refresh never duplicates them.
function createBoundedReader() {
    const pending = new Map();
    return async (key, action, timeout = 10000) => {
        if (pending.has(key)) return { Error: "Previous observation is still pending." };
        const operation = Promise.resolve().then(action).then(value => {
            if (!value || typeof value !== "object") throw new Error("Runtime observation returned no object.");
            return value;
        }).catch(error => ({ Error: text(error?.message || String(error)) }));
        pending.set(key, operation);
        operation.finally(() => pending.delete(key));
        let timer;
        try {
            return await Promise.race([operation, new Promise(resolve => {
                timer = setTimeout(() => resolve({ Error: "Observation timed out; status is unknown." }), timeout);
            })]);
        } finally { clearTimeout(timer); }
    };
}

export function createSessionOverviewReader(session) {
    const read = createBoundedReader();
    const readRuntime = createRuntimeObserver(session);
    async function readApp() {
        const overview = await read("session-overview", async () => {
            const rpc = session.rpc;
            const offered = await rpc.tools.getCurrentMetadata();
            if (!offered?.tools?.some(tool => tool.name === "get_sessions_status")) {
                return { Unavailable: "App session status is not offered by this host." };
            }
            const result = await rpc.tools.execute({ name: "get_sessions_status", arguments: {} });
            const sessions = toolData(result)?.sessions;
            if (!Array.isArray(sessions)) {
                return { Unavailable: "App session status returned an invalid snapshot." };
            }
            const byId = new Map();
            for (const row of sessions) {
                const id = row?.id;
                if (typeof id === "string" && id && id === id.trim()) {
                    byId.set(id, byId.has(id) ? null : row);
                }
            }
            const sessionId = session.sessionId;
            const current = byId.get(sessionId);
            if (!current) {
                return { Unavailable: "The current session could not be verified in App status." };
            }
            const childrenByParent = new Map();
            for (const row of byId.values()) {
                if (!row) continue;
                const parentId = row.coordinating_creator_session_id;
                if (!byId.get(parentId)) continue;
                if (!childrenByParent.has(parentId)) childrenByParent.set(parentId, []);
                childrenByParent.get(parentId).push(row);
            }
            const projectRow = row => ({
                Name: text(row.name),
                Branch: text(row.branch),
                Mode: ["interactive", "plan", "autopilot"].includes(row.mode) ? row.mode : null,
                Status: ["busy", "idle", "offline", "reconnecting"].includes(row.activity?.status)
                    ? row.activity.status : "unknown",
                Attention: [
                    row.awaiting_user_input === true || statusFlag(row.awaiting_input) ? "Needs input" : "",
                    row.awaiting_plan_approval === true || statusFlag(row.pending_plan) ? "Plan approval pending" : "",
                    statusFlag(row.repository_trust) ? "Repository trust decision" : "",
                    row.was_interrupted === true ? "Interrupted" : "",
                    statusFlag(row.last_error) ? "Session error" : "",
                ].filter(Boolean),
                BusySeconds: row.activity?.status === "busy" && nonnegative(row.activity.busy_for_seconds)
                    ? row.activity.busy_for_seconds : null,
            });
            const descendants = [];
            const pending = [];
            const enqueue = (parentId, depth) => {
                const siblings = (childrenByParent.get(parentId) ?? []).map(row =>
                    ({ Id: row.id, Depth: depth, ...projectRow(row) }));
                siblings.sort((a, b) => Number(b.Attention.length > 0) - Number(a.Attention.length > 0));
                for (let i = siblings.length - 1; i >= 0; i--) pending.push(siblings[i]);
            };
            enqueue(sessionId, 1);
            while (pending.length) {
                const descendant = pending.pop();
                // With a unique ID and one parent per row, a reachable cycle must return to the root.
                if (descendant.Id === sessionId) return { Unavailable: "The current session has cyclic coordination ancestry." };
                descendants.push(descendant);
                enqueue(descendant.Id, descendant.Depth + 1);
            }
            const CanFocus = offered.tools.some(tool => tool.name === "navigate_to");
            return { Current: projectRow(current), Descendants: descendants, CanFocus, ObservedAt: new Date().toISOString() };
        });
        return overview.Error ? { Unavailable: "App session status could not be read." } : overview;
    }
    async function readSnapshot() {
        const [App, Runtime] = await Promise.all([readApp(), readRuntime()]);
        return { App, Runtime };
    }
    return { readApp, readSnapshot };
}

function createRuntimeObserver(session) {
    const read = createBoundedReader();
    return async () => {
        const rpc = session?.rpc;
        const [usage, activity, taskList] = await Promise.all([
            read("usage", () => rpc.usage.getMetrics()),
            read("activity", () => rpc.metadata.activity()),
            read("tasks", () => rpc.tasks.list()),
        ]);
        const allTasks = Array.isArray(taskList.tasks)
            ? taskList.tasks.filter(t => t?.type === "agent" && typeof t.id === "string" && t.id) : [];
        const tasks = await mapLimited(allTasks.slice(-20), async task => {
            const progress = await read(`task:${task.id}`, () => rpc.tasks.getProgress({ id: task.id }));
            const recent = progress.progress?.recentActivity?.at(-1);
            let activeMs = nonnegative(task.activeTimeMs) ? task.activeTimeMs : null;
            const started = typeof task.activeStartedAt === "string" ? Date.parse(task.activeStartedAt) : NaN;
            if (activeMs !== null && task.status === "running" && Number.isFinite(started)) {
                activeMs += Math.max(0, Date.now() - started);
            }
            return { Id: task.id, Name: text(task.displayName || task.description), Status: text(task.status),
                Activity: text(progress.progress?.latestIntent || recent?.message),
                ActivityAt: recent?.timestamp, ActiveMs: activeMs,
                Result: text(task.result || task.latestResponse), Error: text(task.error || progress.Error),
                Model: text(task.resolvedModel) };
        });
        const agentUsage = Object.entries(usage.agentMetrics ?? {}).filter(([, metric]) => metric).map(([name, metric]) => {
            const statuses = Object.values(metric.modelMetrics ?? {}).map(model => model?.aiCreditsStatus);
            const status = statuses.length && statuses.every(s => s === "complete") ? "complete" :
                statuses.some(s => s === "complete" || s === "partial") ? "partial" : "unavailable";
            return { Name: text(name), Invocations: metric.invocationCount,
                Credits: reportedCredits({ aiCreditsStatus: status, totalNanoAiu: metric.totalNanoAiu }) };
        });
        return {
            ObservedAt: new Date().toISOString(), SessionId: session?.sessionId,
            Status: activity.Error || typeof activity.hasActiveWork !== "boolean" ? "unknown" : activity.hasActiveWork ? "busy" : "idle",
            Credits: reportedCredits(usage), CreditError: usage.Error, ActivityError: activity.Error,
            Tasks: tasks, TaskError: taskList.Error, TaskCount: allTasks.length, AgentUsage: agentUsage,
        };
    };
}

export function createWorkerObserver(session, load) {
    const read = createBoundedReader();
    return async plan => {
        const rpc = session?.rpc;
        const ids = [...new Set((plan.Run?.Assignments ?? []).map(a => a.SessionId).filter(Boolean))];
        const offered = ids.length ? await read("tools", () => rpc.tools.getCurrentMetadata()) : {};
        // This App tool's ID/schema were live-qualified. Never guess a host alias or cross providers.
        const canInspect = offered.tools?.some(tool => tool.name === "get_session");
        const workers = await mapLimited(ids.slice(0, 16), async id => {
            if (!canInspect) return { Id: id, Error: offered.Error || "App session inspection is not offered by this host." };
            const detail = await read(`session:${id}`, async () =>
                toolData(await rpc.tools.execute({ name: "get_session", arguments: { project_session_id: id } })));
            if (detail.Error) return { Id: id, Error: detail.Error };
            if (detail.id !== id) return { Id: id, Error: "Session inspection returned a different identity." };
            const attention = [
                detail.awaiting_user_input || detail.awaiting_input ? "Needs input" : "",
                detail.pending_plan ? "Plan approval pending" : "",
                detail.repository_trust ? "Repository trust decision" : "",
                detail.was_interrupted ? "Interrupted" : "",
                detail.last_error ? `Error: ${text(detail.last_error.message)}` : "",
            ].filter(Boolean);
            const worker = { Id: id, Name: text(detail.name), Branch: text(detail.branch),
                Status: text(detail.activity?.status || "unknown"), Attention: attention,
                BusySeconds: nonnegative(detail.activity?.busy_for_seconds) ? detail.activity.busy_for_seconds : null,
                Credits: { Status: "unavailable" }, ObservedAt: new Date().toISOString() };
            if (detail.session_type !== "worktree" || !detail.path || detail.connection?.status === "offline") {
                worker.ChecklistError = "No accessible local linked worktree was supplied.";
                return worker;
            }
            const checklist = await read(`checklist:${id}`, () => load({
                root: detail.path, planId: plan.PlanId, workerOwnerRoot: plan.Root,
            }, plan.Root), 30000);
            if (checklist.Error) worker.ChecklistError = checklist.Error;
            else if (checklist.PlanId !== plan.PlanId) worker.ChecklistError = "Worker plan identity differs.";
            else worker.Steps = checklist.Steps;
            return worker;
        });
        return { Workers: workers, WorkerCount: ids.length };
    };
}
