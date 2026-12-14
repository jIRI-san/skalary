const text = value => typeof value === "string" ? value.slice(0, 500) : "";
const nonnegative = value => typeof value === "number" && Number.isFinite(value) && value >= 0;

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

// One observer per panel. Timed-out RPCs remain in flight; refresh never duplicates them.
export function createObserver(session, load) {
    const pending = new Map();
    async function read(key, action, timeout = 10000) {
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
    }
    return async plan => {
        const rpc = session?.rpc;
        const [usage, activity, taskList] = await Promise.all([
            read("usage", () => rpc.usage.getMetrics()),
            read("activity", () => rpc.metadata.activity()),
            read("tasks", () => rpc.tasks.list()),
        ]);
        const allTasks = Array.isArray(taskList.tasks) ? taskList.tasks.filter(t => t.type === "agent") : [];
        const tasks = await mapLimited(allTasks.slice(-20), async task => {
            const progress = await read(`task:${task.id}`, () => rpc.tasks.getProgress({ id: task.id }));
            const recent = progress.progress?.recentActivity?.at(-1);
            let activeMs = nonnegative(task.activeTimeMs) ? task.activeTimeMs : null;
            const started = Date.parse(task.activeStartedAt);
            if (activeMs !== null && task.status === "running" && Number.isFinite(started)) {
                activeMs += Math.max(0, Date.now() - started);
            }
            return { Id: task.id, Name: text(task.displayName || task.description), Status: task.status,
                Activity: text(progress.progress?.latestIntent || recent?.message),
                ActivityAt: recent?.timestamp, ActiveMs: activeMs,
                Result: text(task.result || task.latestResponse), Error: text(task.error || progress.Error),
                Model: text(task.resolvedModel), Credits: { Status: "unavailable" } };
        });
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
            SessionStart: usage.sessionStartTime, Tasks: tasks, TaskError: taskList.Error,
            TaskCount: allTasks.length, Workers: workers, WorkerCount: ids.length,
            AgentUsage: agentUsage,
        };
    };
}
