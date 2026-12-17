import { Marked, Renderer } from "./vendor/marked.mjs";

// Marked 15.0.12 (MIT), bundled locally; artifact content never supplies active HTML or URLs.
function markdownDocument(text, prefix) {
    const headings = [];
    const markdown = new Marked({
        gfm: true,
        renderer: {
            html({ text }) {
                if (/^\s*<!--(?:(?!-->)[\s\S])*-->\s*$/.test(text)) return "";
                const details = text.match(/^\s*<details>\s*<summary>([^<>]*)<\/summary>\s*$/i);
                if (details) return `<details class="markdown-details"><summary>${escapeHtml(details[1])}</summary>`;
                if (/^\s*<\/details>\s*$/i.test(text)) return "</details>";
                return escapeHtml(text);
            },
            link({ tokens }) { return this.parser.parseInline(tokens); },
            image({ text }) { return escapeHtml(text); },
            table(token) {
                return Renderer.prototype.table.call(this, token).replace("<table>", '<table tabindex="0" aria-label="Document table">');
            },
            heading({ tokens, depth }) {
                const level = Math.min(depth + 2, 6);
                const content = this.parser.parseInline(tokens);
                const id = `${prefix}-heading-${headings.length + 1}`;
                headings.push({ id, content, depth });
                return `<h${level}${prefix ? ` id="${id}" tabindex="-1"` : ""}>${content}</h${level}>\n`;
            },
        },
    });
    return { html: markdown.parse(String(text ?? "")), headings };
}

export function renderMarkdown(text) {
    return markdownDocument(text).html;
}

export function planLabel(plan) {
    return `${plan.PlanId} \u2014 ${plan.Slug}`;
}

// The provider's CSP allows only this fixed script, not content from the snapshot.
export const refreshScript = `let planFilter = "active";
let planSearch = "";
let selectedArtifact = null;
function showArtifact(id, focus = false) {
    const reader = document.getElementById("canvas-reader");
    if (!reader) return;
    let selected = null;
    for (const panel of document.querySelectorAll("[data-artifact-panel]")) {
        panel.hidden = panel.id !== id;
        if (!panel.hidden) selected = panel;
    }
    selectedArtifact = selected ? id : null;
    reader.hidden = !selected;
    for (const tile of document.querySelectorAll("button[data-artifact-id]")) {
        tile.setAttribute("aria-pressed", String(tile.dataset.artifactId === selectedArtifact));
    }
    if (focus && selected) {
        reader.scrollTop = 0;
        selected.querySelector("h2").focus({ preventScroll: true });
        reader.scrollIntoView({ block: "nearest" });
    }
}
function applyPlanFilter() {
    const filter = document.getElementById("canvas-plan-filter");
    if (!filter) return;
    filter.value = planFilter;
    document.getElementById("canvas-plan-search").value = planSearch;
    let visible = 0;
    for (const row of document.querySelectorAll("[data-plan-state]")) {
        row.hidden = (planFilter !== "all" && row.dataset.planState !== planFilter) ||
            !row.textContent.toLowerCase().includes(planSearch.trim().toLowerCase());
        if (!row.hidden) visible++;
    }
    document.getElementById("canvas-filter-empty").hidden = visible !== 0;
}
function updateView(focusPlan = false) {
    applyPlanFilter();
    showArtifact(selectedArtifact);
    const title = document.getElementById("canvas-plan-title");
    const heading = document.querySelector("h1");
    heading.textContent = title ? title.textContent : "Choose a plan";
    document.title = title ? title.textContent : "Choose a plan";
    if (focusPlan && title) {
        heading.focus();
        heading.scrollIntoView({ block: "start" });
    }
}
document.getElementById("canvas-snapshot").addEventListener("change", async event => {
    if (event.target.id === "canvas-plan-filter") {
        planFilter = event.target.value;
        applyPlanFilter();
    } else if (event.target.id === "canvas-run") {
        await refreshView("./run/" + encodeURIComponent(event.target.value), "X-Skalary-Canvas-Run");
    }
});
document.getElementById("canvas-snapshot").addEventListener("input", event => {
    if (event.target.id !== "canvas-plan-search") return;
    planSearch = event.target.value;
    applyPlanFilter();
});
applyPlanFilter();
function viewState() {
    return {
        details: Array.from(document.querySelectorAll("details")).map(node => ({
            key: node.id || node.querySelector("summary")?.textContent, open: node.open,
        })),
        reader: document.getElementById("canvas-reader")?.scrollTop ?? 0,
        scroll: globalThis.scrollY ?? 0, focus: document.activeElement?.id,
    };
}
function restoreView(state) {
    for (const node of document.querySelectorAll("details")) {
        const key = node.id || node.querySelector("summary")?.textContent;
        const saved = state.details.find(item => item.key === key);
        if (saved) node.open = saved.open;
    }
    const reader = document.getElementById("canvas-reader");
    if (reader) reader.scrollTop = state.reader;
    if (state.focus) document.getElementById(state.focus)?.focus({ preventScroll: true });
    globalThis.scrollTo?.(0, state.scroll);
}
async function refreshView(path = "./refresh", header = "X-Skalary-Canvas-Refresh") {
    const button = document.getElementById("canvas-refresh");
    if (button.disabled) return;
    const status = document.getElementById("canvas-refresh-status");
    const snapshot = document.getElementById("canvas-snapshot");
    button.disabled = true;
    const runSelect = document.getElementById("canvas-run");
    if (runSelect) runSelect.disabled = true;
    if (path.startsWith("./run/")) {
        for (const id of ["canvas-activity-data", "canvas-execution"]) {
            const previous = document.getElementById(id);
            if (previous) previous.hidden = true;
        }
    }
    status.textContent = "Reading selected sources...";
    try {
        const response = await fetch(path, {
            method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
            headers: { [header]: "1" },
        });
        if (![200, 409, 503].includes(response.status) ||
            response.headers.get("content-type") !== "text/html; charset=utf-8") {
            throw new Error("Canvas refresh response unavailable");
        }
        const html = await response.text();
        const state = viewState();
        if (snapshot.innerHTML !== html) snapshot.innerHTML = html;
        updateView();
        restoreView(state);
        status.textContent = response.status === 200 ? "Last checked " + new Date().toLocaleTimeString() + "." :
            response.status === 409 ? "Another read took priority. Try Refresh again." : "Refresh failed.";
    } catch {
        status.textContent = "Canvas provider unavailable. Displayed snapshot is stale / unverified. Reconnect before relying on it.";
        const execution = document.getElementById("canvas-execution");
        if (execution) execution.hidden = true;
        const activity = document.getElementById("canvas-activity-data");
        if (activity) activity.hidden = true;
        const overview = document.getElementById("canvas-session-status-data");
        if (overview) overview.hidden = true;
        const stale = document.getElementById("canvas-session-status-stale");
        if (stale) stale.hidden = false;
    } finally {
        button.disabled = false;
        const run = document.getElementById("canvas-run");
        if (run) run.disabled = false;
    }
}
document.getElementById("canvas-refresh").addEventListener("click", () => refreshView());
let autoRefresh = null;
const autoRefreshToggle = document.getElementById("canvas-auto-refresh");
const refreshInterval = document.getElementById("canvas-refresh-interval");
function scheduleAutoRefresh() {
    clearInterval(autoRefresh);
    autoRefresh = autoRefreshToggle.checked ? setInterval(() => {
        if (!document.hidden) return refreshView();
    }, Number(refreshInterval.value) * 60000) : null;
}
autoRefreshToggle.addEventListener("change", scheduleAutoRefresh);
refreshInterval.addEventListener("change", scheduleAutoRefresh);
scheduleAutoRefresh();
document.getElementById("canvas-snapshot").addEventListener("click", async event => {
    const artifact = event.target.closest("button[data-artifact-id]");
    if (artifact) {
        showArtifact(artifact.dataset.artifactId, true);
        return;
    }
    if (event.target.closest("#canvas-reader-close")) {
        const previous = selectedArtifact;
        showArtifact(null);
        document.querySelector('button[data-artifact-id="' + previous + '"]')?.focus();
        return;
    }
    const button = event.target.closest("button[data-plan-id]");
    if (!button || button.disabled || document.getElementById("canvas-refresh").disabled) return;
    const snapshot = document.getElementById("canvas-snapshot");
    const status = document.getElementById("canvas-refresh-status");
    const refresh = document.getElementById("canvas-refresh");
    const id = button.dataset.planId;
    selectedArtifact = null;
    refresh.disabled = true;
    snapshot.textContent = "Reading selected plan...";
    status.textContent = "Previous plan and run data cleared.";
    try {
        const response = await fetch("./select/" + id, {
            method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
            headers: { "X-Skalary-Canvas-Select": "1" },
        });
        if (![200, 409, 503].includes(response.status) ||
            response.headers.get("content-type") !== "text/html; charset=utf-8") {
            throw new Error("Plan selection response unavailable");
        }
        snapshot.innerHTML = await response.text();
        updateView(response.status === 200);
        status.textContent = response.status === 200 ? "Plan selected. No run inferred." : "Selection failed. Refresh the list and choose again.";
    } catch {
        status.textContent = "Canvas provider unavailable. No plan is displayed; reconnect and choose again.";
    } finally {
        refresh.disabled = false;
    }
});`;

function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({
        "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
    })[char]);
}

function renderRecord(id, title, record, explanation, missing) {
    const document = markdownDocument(record?.Text, id);
    return `<section id="${id}" class="artifact" data-artifact-panel hidden>
<h2 tabindex="-1">${escapeHtml(title)}</h2>
<p class="muted">${escapeHtml(explanation)}</p>
${record?.Source ? `<p class="document-source">Source: <code>${escapeHtml(record.Source)}</code></p>` : ""}
${!record?.Error && document.headings.length ? `<details class="document-toc"><summary>On this page (${document.headings.length})</summary><nav aria-label="${escapeHtml(title)} contents">${document.headings.map(heading => `<a href="#${heading.id}"${heading.depth > 1 ? ' class="nested-heading"' : ""}>${heading.content}</a>`).join("")}</nav></details>` : ""}
${record?.Error || record?.Text == null ? `<p>${escapeHtml(record?.Error ?? missing)}</p>` :
        `<div class="markdown">${document.html}</div>`}
</section>`;
}

function renderReturn(plan) {
    const label = planLabel(plan);
    const reference = item => `/cip ${plan.PlanId}\nPlan: ${label}${item ? `\nRevisit: ${item.Source} ${item.Id}` : ""}`;
    const references = (plan.ReturnReferences ?? []).map(item => `
<label>${escapeHtml(item.Id)}
<textarea readonly rows="3" spellcheck="false" aria-label="${escapeHtml(`Planning reference for ${label}, ${item.Id}`)}">${escapeHtml(reference(item))}</textarea>
</label>`).join("");
    return `<section id="artifact-return" class="artifact" data-artifact-panel hidden>
<h2 tabindex="-1">Return to planning</h2>
<p>No original live owner picker was supplied. Copy a reference into the planning conversation yourself.
Nothing is submitted or answered here. Changes to confirmed promises require scoped <code>/cip</code> reconfirmation.</p>
<label>Plan reference
<textarea readonly rows="2" spellcheck="false" aria-label="${escapeHtml(`Planning reference for ${label}`)}">${escapeHtml(reference())}</textarea>
</label>
${references ? `<details><summary>Existing decision and criterion references</summary>${references}</details>` :
        '<p class="muted">No decision or criterion identifier is recorded for a targeted return. Use the plan reference; no identifier has been invented.</p>'}
<p class="muted">References identify recorded context, not a live question or approval. Check the current owner record before revisiting it.</p>
</section>`;
}

function renderExecution(plan) {
    const execution = plan.Execution;
    const decisionText = item => {
        const summary = `${item.SliceId || "scope unavailable"}: ${item.Reason} (${item.Outcome})`;
        const decision = item.UnattendedDecision;
        return decision ? `${summary}; Criterion: ${decision.Criterion}; Choice: ${decision.Choice}; Assumption: ${decision.Assumption}; Rationale: ${decision.Rationale}; Consequence: ${decision.Consequence}; Disposition: ${decision.Disposition}` : summary;
    };
    const rows = (items, format, missing) => items?.length
        ? `<ul>${items.map(item => `<li>${escapeHtml(format(item))}</li>`).join("")}</ul>`
        : `<p class="muted">${escapeHtml(missing)}</p>`;
    return `<section id="canvas-execution" class="artifact" data-artifact-panel hidden>
<h2 tabindex="-1">Execution snapshot</h2>
<p><strong>${escapeHtml(execution?.Status ?? "unavailable")}</strong>:
${escapeHtml(execution?.Detail ?? "No known owner result supplied; the plan selects no run.")}</p>
${execution?.RunId ? `<p>Run: <code>${escapeHtml(execution.RunId)}</code>; writer: <code>${escapeHtml(execution.WriterId)}</code></p>
<p>Journal: <code>${escapeHtml(execution.Journal)}</code></p>
<p>Source: <code>${escapeHtml(execution.SourceCommit)}</code></p>` : ""}
<h3>Structural phase / step / checklist</h3>
<p class="muted">Checklist marks and dependencies describe the plan, not accepted work or live readiness.</p>
${rows(plan.Steps, step => `Phase ${step.Phase}; ${step.Id} [${step.Status || " "}] ${step.Body}; role: ${step.Role}; after: ${(step.After ?? []).join(", ") || "none"}`,
        "No structural steps are available.")}
<h3>Checked integration acceptance</h3>
${rows(execution?.Acceptance, item => `${item.StepId} / ${item.SliceId}: ${item.Status}; result ${item.ResultCommit}; integration ${item.IntegrationCommit}`,
        "No matched checked integration acceptance is available. Checklist, attempts and activity do not establish acceptance.")}
<h3>Owner assignments and supplied observations</h3>
<p class="muted">Live means matched at transfer only; snapshot freshness is unverified. Pending input is a status, never question text or an answer.</p>
${rows(execution?.Assignments, item => `${item.StepId} / ${item.SliceId}: ${item.SessionId || "assignment unavailable"}; observation ${item.Status}${item.Activity ? `; activity ${item.Activity}` : ""}${typeof item.PendingInput === "boolean" ? `; pending input ${item.PendingInput ? "yes" : "no"}` : ""}`,
        "Assignments and live activity are unavailable.")}
${execution?.UnmatchedObservations ? `<p>${escapeHtml(execution.UnmatchedObservations)} unmatched observations: unavailable mapping; not live activity.</p>` : ""}
<h3>Podman observation</h3>
<p><strong>${escapeHtml(execution?.Podman?.Status ?? "unavailable")}</strong>:
${escapeHtml(execution?.Podman?.Detail ?? "No exact owner-supplied container/engine observation; status unverified.")}</p>
${execution?.Podman?.Status === "live" ? `<p>Engine: <code>${escapeHtml(execution.Podman.Engine)}</code>;
connection: <code>${escapeHtml(execution.Podman.Connection)}</code>;
container: <code>${escapeHtml(execution.Podman.ContainerId)}</code>;
observed state: <strong>${escapeHtml(execution.Podman.State)}</strong></p>` : ""}
<h3>Owner-recorded decisions</h3>
<p class="muted">History, not a live question or new approval.</p>
${rows(execution?.Decisions, decisionText,
        "No owner-recorded execution decisions are available.")}
<h3>Recorded blockers and affected scope</h3>
<p class="muted">Recorded blockers are history; they do not establish acceptance or block unrelated independent steps.</p>
${rows(execution?.Blockers, item => `${item.StepId || "step unavailable"} / ${item.SliceId || "slice unavailable"}: ${item.Scope}; ${item.Reason} (${item.Outcome})`,
        "Blocker scope is unavailable; absence is not proof of no blockers.")}
</section>`;
}

function creditsLabel(credits) {
    if (credits?.Value == null || !["complete", "partial"].includes(credits.Status)) return "Unavailable";
    return `${credits.Value.toLocaleString("en", { maximumFractionDigits: 2 })} AI credits${credits.Status === "partial" ? " (reported subtotal)" : ""}`;
}

function duration(ms) {
    if (ms == null || !Number.isFinite(ms) || ms < 0) return "Unavailable";
    const minutes = Math.floor(ms / 60000);
    return minutes >= 60 ? `${Math.floor(minutes / 60)}h ${minutes % 60}m` : `${minutes}m ${Math.floor(ms / 1000) % 60}s`;
}

function fact(label, value) {
    return `<div><dt>${escapeHtml(label)}</dt><dd>${escapeHtml(value)}</dd></div>`;
}

export function renderActivity(plan) {
    const observation = plan.Observation;
    const run = plan.Run;
    const mark = step => !step ? "Unknown" : step.Status === "x" ? "Done" : step.Status === "~" ? "In progress" : "Pending";
    const workers = observation?.Workers ?? [];
    const lastEvent = run?.Events?.at(-1);
    const rows = (run?.Assignments ?? []).map(assignment => {
        const parent = (plan.Steps ?? []).find(s => s.Id === assignment.StepId);
        const worker = workers.find(w => w.Id === assignment.SessionId);
        const matches = parent ? (worker?.Steps ?? []).filter(s => s.Id === parent.Id && s.Body === parent.Body && s.Phase === parent.Phase) : [];
        const child = matches.length === 1 ? matches[0] : null;
        const attention = worker?.Attention?.join("; ");
        const latest = assignment.Latest;
        return `<article class="worker-row">
<div class="worker-heading"><h3>${escapeHtml(assignment.StepId ? `Step ${assignment.StepId}` : assignment.SliceId)} <span class="muted">${escapeHtml(parent?.Body ?? "No unique step mapping")}</span></h3>
<strong class="${attention ? "needs-attention" : ""}">${escapeHtml(attention || worker?.Status || "Status unknown")}</strong></div>
<p>${escapeHtml(worker?.Name || assignment.SessionId || "No unique App session assignment")} ${worker?.Branch ? `<span class="muted">&middot; ${escapeHtml(worker.Branch)}</span>` : ""}</p>
<dl class="work-facts">
${fact("Worker checklist", `${mark(child)}${child?.Status === "x" && parent?.Status !== "x" ? " - not reflected in parent" : ""}`)}
${fact("Parent checklist", mark(parent))}
${fact("Current busy period", worker?.BusySeconds == null ? "Unavailable; not lifetime active time" : duration(worker.BusySeconds * 1000))}
${fact("Session AI credits", creditsLabel(worker?.Credits))}
${fact("Latest recorded activity", latest ? `${latest.TimeUtc} - ${latest.Kind}: ${latest.Reason} (${latest.Outcome})` : "No journal event")}
${fact("Recorded result", assignment.ResultCommit ? `Result ${assignment.ResultCommit}; integration ${assignment.IntegrationCommit} (history, not current acceptance)` : "No checked integration recorded")}
</dl>
${worker?.Error || worker?.ChecklistError ? `<p class="observation-error">${escapeHtml(worker.Error || worker.ChecklistError)}</p>` : ""}
${worker?.Steps && !child ? '<p class="observation-error">Worker checklist structure differs; completion is unknown.</p>' : ""}
${assignment.SessionId && !worker ? '<p class="muted">Session details not observed in this refresh.</p>' : ""}
</article>`;
    }).join("");
    return `<section class="activity-section" aria-labelledby="activity-heading">
<h2 id="activity-heading">Execution at a glance</h2>
<label for="canvas-run">Recorded run</label>
<select id="canvas-run"><option value="">Choose a run - no automatic selection</option>
${(plan.Runs ?? []).map(item => `<option value="${escapeHtml(item.RunId)}"${item.RunId === run?.RunId ? " selected" : ""}>${escapeHtml(item.RunId)}</option>`).join("")}</select>
${plan.RunError ? `<p class="observation-error" role="status">${escapeHtml(plan.RunError)}</p>` : ""}
${!plan.Runs?.length ? '<p class="muted">No coordination journals recorded for this plan.</p>' : ""}
<details id="canvas-app-decision-history"><summary>Ordinary App decision history</summary>
<p class="muted">Source: <code>${escapeHtml(plan.AppDecisionHistory?.Source ?? "assets/unattended-decissions.md")}</code>.
Plan-level history only: no exact run identity binding. Not attributed to the selected run; not acceptance, current status or a live question.</p>
${plan.AppDecisionHistory?.Error || !plan.AppDecisionHistory?.Text
        ? `<p class="observation-error" role="status">${escapeHtml(plan.AppDecisionHistory?.Error ?? "Ordinary App decision history is unavailable.")}</p>`
        : renderMarkdown(plan.AppDecisionHistory.Text)}
</details>
<div id="canvas-activity-data">
${run ? `<p class="muted">Writer ${escapeHtml(run.WriterId)} &middot; ${run.CriteriaMatches ? "Matches the selected criteria baseline" : "Different or unverified criteria baseline - historical context only"}.</p>
<p class="activity-summary"><strong>${run.Assignments?.length ?? 0}</strong> recorded assignments &middot; <strong>${workers.filter(w => !w.Error).length} / ${observation?.WorkerCount ?? 0}</strong> sessions observed &middot; <strong>${workers.filter(w => w.Status === "busy").length}</strong> observed busy &middot; <strong>${workers.filter(w => w.Attention?.length).length}</strong> observed attention flags</p>
<p class="muted">Current session activity may include later work. Idle is not done. Worker checklist marks are observations, not accepted integration.</p>
${lastEvent ? `<p><strong>Last run record: ${escapeHtml(lastEvent.Kind)} / ${escapeHtml(lastEvent.Outcome)}</strong> &mdash; ${escapeHtml(lastEvent.Reason)} <span class="muted">(historical)</span></p>` : ""}
${rows || '<p class="muted">No step assignments recorded in this run.</p>'}
<details id="canvas-journal-timeline"><summary>Journal activity (${run.EventCount} events; latest ${run.Events?.length ?? 0})</summary>
<ol class="journal-timeline">${[...(run.Events ?? [])].reverse().map(event => `<li><span class="muted">${escapeHtml(event.TimeUtc)}</span> <strong>${escapeHtml(event.Kind)} / ${escapeHtml(event.Outcome)}</strong>${event.SliceId ? ` &middot; ${escapeHtml(event.SliceId)}` : ""}<p>${escapeHtml(event.Reason)}</p></li>`).join("")}</ol>
</details>` : '<p class="muted">Choose a recorded run for step assignments, worker checklists and journal activity. This does not resume it.</p>'}
</div>
</section>`;
}

export function renderSnapshot(plan, freshness) {
    const stale = freshness === "stale";
    const wasVerified = plan.Baseline?.Status === "ready";
    const verified = wasVerified && !stale;
    const criteria = verified ? "Verified criteria baseline" :
        wasVerified ? "Previously verified criteria baseline" : "Draft / unverified criteria";
    const detail = stale ? "The latest read failed; none of this snapshot was reverified." : verified
        ? `Git baseline ${plan.Baseline.BaselineCommit}. This verifies protected criteria, not execution acceptance or current RFC/capture prose.`
        : plan.BaselineError;
    const freshnessLabel = stale ? "Stale / unverified snapshot. Retained from the last read of this plan." :
        freshness === "refreshed" ? "Read-only snapshot. Selected sources were re-read; live freshness is not established." :
            "Read-only snapshot. Freshness is unverified; source changes are not watched.";
    const planning = plan.Planning;
    const protectedNote = verified ? "Protected criteria at the verified baseline." : "Draft / unverified criteria.";
    const artifacts = [
        ["plan", "Plan", planning?.Plan, "Phases and implementation checklist. Marks are not execution acceptance."],
        ["intent", "Intent", { Text: plan.Intent, Error: plan.IntentError, Source: planning?.Intent?.Source },
            "Captured wording and interpretation, as recorded."],
        ["domain", "Domain", planning?.Domain, "Domain concepts and boundaries."],
        ["decisions", "Decisions", planning?.Decisions, verified ?
            "Protected criteria at the verified baseline. Settled decisions are not live questions or new approval." :
            "Draft / unverified decisions. Recorded wording is not verified approval or a live question."],
        ["requirements", "Requirements", planning?.Requirements, protectedNote],
        ["risks", "Risks", planning?.Risks, protectedNote],
        ["design", "Design / RFC", planning?.Design,
            "Explanatory context, not baseline-protected promises. Diagrams remain code; current prose is not independently approved by criteria verification."],
        ["references", "References", planning?.References, "Recorded sources and supporting context, not independently verified."],
        ["capture", "Captured follow-ups", planning?.Capture,
            "Context only, not baseline-protected criteria. Pending questions, later answers and dispositions remain as recorded; this is not a live picker or approval."],
    ];
    const phases = plan.Phases ?? [];
    const completedPhases = phases.filter(phase => phase.Total > 0 && phase.Completed === phase.Total).length;
    const tile = (id, title, subtitle, state = "Read document") => `<button type="button" data-artifact-id="${id}" aria-controls="${id}" aria-pressed="false" class="artifact-tile"><strong>${escapeHtml(title)}</strong><span class="tile-source">${escapeHtml(subtitle)}</span><span class="tile-state">${escapeHtml(state)} <span aria-hidden="true">&rarr;</span></span></button>`;
    return `<h2 id="canvas-plan-title" tabindex="-1">${escapeHtml(planLabel(plan))}</h2>
<section class="status" aria-label="Criteria verification">
<strong>${criteria}</strong>
<details><summary>Verification details</summary>
<p>${escapeHtml(detail)}</p>
<p class="muted">${freshnessLabel}</p>
</details>
</section>
<div class="workspace-layout">
<div class="plan-overview">
<section class="progress-section" aria-labelledby="progress-heading">
<h2 id="progress-heading">Plan progress</h2>
<p class="progress-summary"><strong>${completedPhases} / ${phases.length}</strong> phases complete
<span aria-hidden="true">&middot;</span> <strong>${escapeHtml(plan.Progress.Completed)} / ${escapeHtml(plan.Progress.Total)}</strong> steps done</p>
${plan.Progress.Total > 0 ? `<progress max="${Number(plan.Progress.Total)}" value="${Number(plan.Progress.Completed)}" aria-label="Checklist steps complete"></progress>` : ""}
<p class="muted">Checklist marks only, not accepted work.</p>
<div class="phase-list">${phases.map(phase => `<details class="phase"><summary><span>${escapeHtml(phase.Title.replace(/^##\s+/, ""))}</span><span class="phase-count">${escapeHtml(phase.Completed)} / ${escapeHtml(phase.Total)} done</span></summary>
<ul>${(plan.Steps ?? []).filter(step => step.Phase === phase.Title).map(step => `<li><span class="step-state">${step.Status === "x" ? "Done" : step.Status === "~" ? "In progress" : "Pending"}</span> <strong>${escapeHtml(step.Id)}</strong> ${escapeHtml(step.Body)}</li>`).join("") || "<li>No steps recorded.</li>"}</ul></details>`).join("") || '<p class="muted">No structural phases recorded.</p>'}</div>
</section>
${renderActivity(plan)}
<section aria-labelledby="artifacts-heading">
<h2 id="artifacts-heading">Plan documents</h2>
<p class="muted">Choose a document to read beside this overview.</p>
<div class="artifact-grid">
${artifacts.map(([id, title, record]) => tile(`artifact-${id}`, title, record?.Source ?? "No source recorded",
        record?.Error ? "Read error" : record?.Text != null ? "Read document" : "Not recorded")).join("")}
${tile("artifact-return", "Return to planning", "Copyable /cip references", "View references")}
${tile("canvas-execution", "Execution snapshot", "Owner-bound results, separate from checklist marks", plan.Execution?.Status ?? "No run supplied")}
</div>
</section>
<details class="source-details"><summary>Source and checklist details</summary>
<dl>
<dt>Workspace</dt><dd><code>${escapeHtml(plan.Root)}</code></dd>
<dt>Plan folder</dt><dd><code>${escapeHtml(plan.FolderName)}</code></dd>
<dt>Record</dt><dd>${plan.IsArchived ? "Archived / historical" : "Active plan"}</dd>
<dt>Recorded stage</dt><dd>${escapeHtml(plan.Stage || "Not recorded")} (not confirmation)</dd>
<dt>Scope</dt><dd>${escapeHtml(plan.Scope || "Not recorded")}</dd>
<dt>Checklist</dt><dd>${escapeHtml(plan.Progress.Completed)} / ${escapeHtml(plan.Progress.Total)} marked complete; not accepted work</dd>
</dl>
</details>
</div>
<aside id="canvas-reader" class="document-reader" aria-label="Document reader" hidden>
<div class="reader-toolbar"><span>Read-only document</span><button id="canvas-reader-close" type="button">Close document</button></div>
${artifacts.map(([id, title, record, note]) => renderRecord(`artifact-${id}`, title, record, note,
        id === "capture" ? "No capture record is present. Pending questions are unknown, not assumed resolved. Consult any follow-ups recorded in intent or decisions." :
            `No ${title.toLowerCase()} document is recorded for this plan.`)).join("")}
${renderReturn(plan)}
${renderExecution(plan)}
</aside>
</div>`;
}

export function renderSelector(inventory) {
    return `<section aria-label="Plan selection">
<label for="canvas-plan-search">Find a plan</label>
<input id="canvas-plan-search" type="search" placeholder="Search by ID or name" autocomplete="off">
<p class="muted">Choose a plan explicitly, even when only one is listed. Archived plans are historical.
No alternate folders are discovered. A recorded run requires its own explicit selection.</p>
<p role="status"><strong>${escapeHtml(inventory.Status)}</strong>: ${escapeHtml(inventory.Detail)}</p>
<label for="canvas-plan-filter">Show plans</label>
<select id="canvas-plan-filter">
<option value="active" selected>Active</option>
<option value="archived">Archived</option>
<option value="all">All</option>
</select>
<p id="canvas-filter-empty"${(inventory.Plans ?? []).some(plan => !plan.IsArchived) ? " hidden" : ""}>No plans match this filter.</p>
<ul class="plan-options">${(inventory.Plans ?? []).map(plan => `<li data-plan-state="${plan.IsArchived ? "archived" : "active"}"${plan.IsArchived ? " hidden" : ""}><button type="button" data-plan-id="${escapeHtml(plan.PlanId)}">${escapeHtml(planLabel(plan))}${plan.IsArchived ? " (archived)" : ""}</button></li>`).join("")}</ul>
</section>`;
}

function renderAgentCards(runtime) {
    const tasks = runtime.Tasks.map(task => {
        const activity = task.Activity.replace(/\s+/g, " ").trim();
        const shortActivity = activity.length > 120 ? `${activity.slice(0, 120).trimEnd()}...` : activity;
        const key = Buffer.from(task.Id).toString("base64url");
        return `<article class="overview-card">
<header class="agent-heading"><h4>${escapeHtml(task.Name || task.Id)}</h4><strong>${escapeHtml(task.Status || "Status unavailable")}</strong></header>
<p>Latest activity: ${escapeHtml(shortActivity || "Unavailable")}</p>
<details id="canvas-agent-details-${key}"><summary>Agent details</summary>
<dl class="work-facts">${fact("Active time", duration(task.ActiveMs))}${fact("Model", task.Model || "Unavailable")}${fact("Invocation AI credits", "Unavailable")}</dl>
${task.Activity && task.Activity !== shortActivity ? `<h5>Full reported activity</h5><p>${escapeHtml(task.Activity)}</p>` : ""}
${task.Result ? `<h5>Latest response / result</h5><pre>${escapeHtml(task.Result)}</pre>` : ""}
${task.Error ? `<h5>Error</h5><pre class="observation-error">${escapeHtml(task.Error)}</pre>` : ""}
</details></article>`;
    });
    return `<section aria-labelledby="canvas-runtime-agents-heading">
<h3 id="canvas-runtime-agents-heading">Runtime subagents${runtime.TaskError ? "" : ` (${runtime.TaskCount})`}</h3>
${runtime.TaskError ? '<p class="observation-error">Runtime agent status unavailable.</p>' :
        tasks.length ? `<div class="agent-grid">${tasks.join("")}</div>` : '<p class="muted">No runtime agents reported.</p>'}
${runtime.TaskCount > tasks.length ? `<p class="muted">Showing the latest ${tasks.length} runtime agents.</p>` : ""}
</section>
<section aria-labelledby="canvas-configured-agents-heading">
<h3 id="canvas-configured-agents-heading">Credits by configured agent</h3>
<p class="muted">Across invocations in this viewing session, already included in its total. Not App child sessions or individual invocations.</p>
${runtime.AgentUsage.length ? `<dl class="work-facts">${runtime.AgentUsage.map(group => fact(group.Name,
        `${creditsLabel(group.Credits)}${Number.isInteger(group.Invocations) ? ` across ${group.Invocations} invocations` : ""}`)).join("")}</dl>` :
        `<p class="muted">${runtime.CreditError ? "Configured-agent usage unavailable." : "No configured-agent usage reported."}</p>`}
</section>`;
}

function renderSessionOverview(overview) {
    if (!overview) return "";
    const { App: app, Runtime: runtime } = overview;
    const row = session => {
        const status = { busy: "Working", idle: "Idle", offline: "Offline", reconnecting: "Reconnecting" }[session.Status];
        return `<strong>${escapeHtml(session.Name || "Unnamed session")}</strong> &middot; ${status ?? "Status unknown"}${
            session.Attention.map(flag => ` &middot; <strong class="needs-attention">${escapeHtml(flag)}</strong>`).join("")}${
            session.BusySeconds == null ? "" : ` &middot; Current busy period: ${duration(session.BusySeconds * 1000)}`}`;
    };
    const tree = [];
    let depth = 0;
    for (const child of app.Descendants ?? []) {
        // The preordered rows descend one level at a time; ascend by closing the intervening lists.
        if (child.Depth > depth) tree.push("<ul>");
        else tree.push("</li>", "</ul></li>".repeat(depth - child.Depth));
        tree.push(`<li>${row(child)}`);
        depth = child.Depth;
    }
    if (depth) tree.push("</li></ul>".repeat(depth));
    return `<section id="canvas-session-overview" aria-labelledby="canvas-session-overview-heading">
<h2 id="canvas-session-overview-heading">Session overview</h2>
<p id="canvas-session-status-stale" class="observation-error" role="status" hidden>Session and agent observations are stale / unverified.</p>
<div id="canvas-session-status-data">
<article class="overview-card" aria-label="Viewing session">
${app.Unavailable ? `<p class="observation-error" role="status">${escapeHtml(app.Unavailable)}</p>` : `<p>Current session: ${row(app.Current)}</p>`}
<p>Viewing-session credits: <strong>${escapeHtml(creditsLabel(runtime.Credits))}</strong></p>
<details id="canvas-session-details"><summary>Viewing session details</summary>
<p class="muted">Session ${escapeHtml(runtime.SessionId)}. Credits cover this conversation, including runtime subagents, not the current plan or separate App child sessions. Per-invocation credits are unavailable.</p>
<p class="muted">Runtime activity: ${escapeHtml(runtime.Status)}. Observed ${escapeHtml(runtime.ObservedAt)}.</p>
${[runtime.CreditError, runtime.ActivityError, runtime.TaskError].filter(Boolean).map(error =>
        `<p class="observation-error">${escapeHtml(error)}</p>`).join("")}
</details>
</article>
${app.Unavailable ? "" : `${tree.length ? `<h3>Coordinated sessions</h3>\n${tree.join("")}` : '<p>No visible coordinated sessions.</p>'}
<p class="muted">Observed ${escapeHtml(app.ObservedAt)}. Idle is not done.</p>`}
${renderAgentCards(runtime)}
</div>
</section>`;
}

export function renderView(plan, freshness, inventory, overview) {
    const selector = inventory ? renderSelector(inventory) : "";
    const failed = inventory && !["ready", "empty"].includes(inventory.Status);
    return `${selector ? `<details class="plan-picker"${failed ? " open" : ""}><summary>${plan ? "Change plan" : "Choose a plan"}</summary>${selector}</details>` : ""}${renderSessionOverview(overview)}${plan ? renderSnapshot(plan, freshness) : ""}`;
}

export function renderPlan(plan, freshness, inventory, overview) {
    const label = plan ? escapeHtml(planLabel(plan)) : "Choose a plan";
    return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${label}</title>
<style>
:root { --status-bar-color: var(--background-color-default, #ffffff); }
body {
    margin: 0; padding: 24px; background: var(--background-color-default, #ffffff);
    color: var(--text-color-default, #1f2328);
    font-family: var(--font-sans, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif);
    font-size: var(--text-body-medium, 14px); line-height: 1.6;
}
main { max-width: 1240px; margin-inline: auto; overflow-wrap: anywhere; }
[hidden] { display: none !important; }
#canvas-session-overview ul { padding-inline-start: 1.15em; }
.agent-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 220px), 1fr)); gap: 12px; align-items: start; }
.overview-card { min-width: 0; padding: 12px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 8px; }
.overview-card > p:first-child, .agent-heading h4 { margin: 0; }
.overview-card summary, .agent-heading strong { color: var(--text-color-muted, #59636e); }
.agent-heading { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: baseline; gap: 4px 12px; }
#canvas-plan-title { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
.workspace-layout { display: grid; grid-template-columns: minmax(0, 1fr); gap: 32px; align-items: start; }
.workspace-layout:has(.document-reader:not([hidden])) { grid-template-columns: minmax(260px, 0.8fr) minmax(0, 1.6fr); }
.plan-overview { min-width: 0; }
.activity-section { margin-block: 28px 32px; }
.activity-section > select { max-width: 100%; }
.activity-summary { margin-block: 16px; }
.worker-row { border-top: 1px solid var(--border-color-default, #d1d9e0); padding-block: 16px; }
.worker-heading { display: flex; gap: 16px; justify-content: space-between; align-items: baseline; }
.worker-heading h3 { margin: 0; font-size: 15px; }
.worker-heading h3 span { font-weight: normal; }
.worker-heading > strong { white-space: nowrap; }
.work-facts { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 150px), 1fr)); gap: 12px 20px; margin-block: 12px 0; }
.work-facts > div:nth-child(n+5) { grid-column: 1 / -1; }
.work-facts dt { font-size: 12px; }
.work-facts dd { font-size: 13px; }
.observation-error, .needs-attention { color: var(--true-color-red, #b42318); }
.journal-timeline { padding-left: 20px; }
.journal-timeline li { padding-block: 8px; }
.refresh-toolbar { display: flex; flex-wrap: wrap; gap: 20px; align-items: center; }
.refresh-toolbar label { margin: 0; }
.progress-section { margin-bottom: 32px; }
.progress-summary { font-size: 16px; }
.progress-summary > span { margin-inline: 8px; }
progress { display: block; width: 100%; height: 6px; margin-block: 16px 8px; accent-color: var(--text-color-default, #1f2328); }
.phase { border-bottom: 1px solid var(--border-color-default, #d1d9e0); }
.phase summary { padding-block: 12px; }
.phase-count { color: var(--text-color-muted, #59636e); white-space: nowrap; margin-left: 8px; font-size: 0.9em; }
.phase ul { list-style: none; padding-left: 0; }
.phase li { margin-block: 12px; }
.step-state { display: inline-block; min-width: 5em; color: var(--text-color-muted, #59636e); font-size: 0.9em; }
.artifact-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 180px), 1fr)); gap: 12px; }
.artifact-tile { display: flex; flex-direction: column; align-items: start; gap: 8px; text-align: left; padding: 16px; min-height: 132px; cursor: pointer; }
.artifact-tile strong { font-size: 16px; }
.tile-source { color: var(--text-color-muted, #59636e); font-size: 12px; overflow-wrap: anywhere; }
.tile-state { margin-top: auto; font-size: 12px; }
.tile-state > span { margin-left: 4px; }
.artifact-tile:hover { border-color: var(--text-color-default, #1f2328); }
.artifact-tile[aria-pressed="true"] { border-color: var(--color-focus-outline, #0969da); background: var(--true-color-blue-muted, #ddf4ff); }
.document-reader { position: sticky; top: 16px; max-height: calc(100vh - 32px); overflow-y: auto; min-width: 0; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 8px; }
.reader-toolbar { position: sticky; top: 0; display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 12px 20px; border-bottom: 1px solid var(--border-color-default, #d1d9e0); background: var(--background-color-default, #ffffff); z-index: 1; font-size: 12px; }
.reader-toolbar button { cursor: pointer; white-space: nowrap; }
.artifact { padding: 24px; max-width: 75ch; margin-inline: auto; }
.artifact > h2 { margin-top: 0; }
.document-source { color: var(--text-color-muted, #59636e); font-size: 12px; }
.document-toc { border-block: 1px solid var(--border-color-default, #d1d9e0); margin-block: 20px 24px; padding-block: 4px; }
.document-toc nav { padding-bottom: 12px; }
.document-toc a { display: block; padding-block: 4px; color: inherit; text-decoration: none; }
.document-toc a:hover { text-decoration: underline; }
.document-toc .nested-heading { padding-left: 16px; }
.markdown [id] { scroll-margin-top: 80px; }
.source-details { margin-block: 16px 28px; }
.markdown h3 { font-size: 1.25em; margin: 24px 0 8px; }
.markdown h4, .markdown h5, .markdown h6 { font-size: 1em; margin: 20px 0 8px; }
.markdown ul, .markdown ol { padding-left: 24px; }
.markdown li { margin-block: 6px; }
.markdown table { display: block; max-width: 100%; overflow-x: auto; border-collapse: collapse; margin-block: 16px; }
.markdown th, .markdown td { min-width: 16ch; padding: 8px 12px; border: 1px solid var(--border-color-default, #d1d9e0); text-align: left; vertical-align: top; overflow-wrap: normal; }
.markdown th:first-child, .markdown td:first-child { min-width: 6ch; }
.markdown pre { padding: 12px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; margin-block: 16px; }
.markdown blockquote { margin-inline: 0; padding-inline: 16px; border-left: 1px solid var(--border-color-default, #d1d9e0); }
.markdown-details { margin-block: 12px 20px; }
h1 { margin: 0 0 16px; font-size: var(--text-title-large, 26px); line-height: 1.25; }
h2 { margin: 28px 0 8px; font-size: 18px; }
p { margin: 8px 0; }
.muted, dt { color: var(--text-color-muted, #59636e); }
.status { padding-block: 16px; border-block: 1px solid var(--border-color-default, #d1d9e0); }
.status strong { display: block; }
dl { display: grid; grid-template-columns: auto 1fr; gap: 8px 16px; margin-block: 24px; }
dd { margin: 0; min-width: 0; }
pre { white-space: pre-wrap; overflow-wrap: anywhere; font: inherit; margin: 0; }
code { font-family: var(--font-mono, Consolas, monospace); font-size: 0.9em; }
label { display: block; margin-block: 16px 8px; }
textarea, button, select, input {
    font: inherit; color: inherit; background: var(--background-color-default, #ffffff);
    border: 1px solid var(--border-color-default, #d1d9e0);
}
textarea { display: block; box-sizing: border-box; width: 100%; margin-top: 6px; padding: 8px; resize: vertical; }
button { padding: 4px 12px; border-radius: 6px; }
select { padding: 4px 8px; }
input[type="search"] { box-sizing: border-box; width: 100%; padding: 8px; }
.plan-picker { margin-block: 16px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; }
.plan-picker > summary { padding: 8px 12px; }
.plan-picker > section { padding: 0 12px 12px; }
.plan-options { max-height: 18rem; overflow-y: auto; margin-bottom: 0; padding: 0; list-style: none; }
.plan-options button { width: 100%; }
button:disabled { opacity: 0.6; }
button[data-plan-id] { margin-block: 4px; text-align: start; overflow-wrap: anywhere; max-width: 100%; }
summary { cursor: pointer; padding-block: 8px; }
textarea:focus-visible, summary:focus-visible, button:focus-visible, select:focus-visible, input:focus-visible, a:focus-visible, table:focus-visible { outline: 2px solid var(--color-focus-outline, #0969da); outline-offset: 2px; }
@media (max-width: 760px) {
    .work-facts { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .worker-heading { display: block; }
    .workspace-layout:has(.document-reader:not([hidden])) { grid-template-columns: minmax(0, 1fr); gap: 24px; }
    .document-reader { position: relative; top: 0; max-height: 80vh; grid-row: 1; }
    .artifact { padding: 16px; }
}
@media (max-width: 420px) { body { padding: 16px; } dl { grid-template-columns: 1fr; gap: 2px; } dd { margin-bottom: 10px; } }
</style>
</head>
<body>
<main>
<h1 tabindex="-1">${label}</h1>
<div class="refresh-toolbar"><button id="canvas-refresh" type="button">Refresh</button>
<label title="Re-read at the selected interval while this page is visible. No overlapping reads."><input id="canvas-auto-refresh" type="checkbox" role="switch" checked> Auto-refresh</label>
<select id="canvas-refresh-interval" aria-label="Auto-refresh interval"><option value="1" selected>1 minute</option><option value="2">2 minutes</option><option value="5">5 minutes</option><option value="10">10 minutes</option></select></div>
<p id="canvas-refresh-status" role="status" class="muted"></p>
<div id="canvas-snapshot">${renderView(plan, freshness, inventory, overview)}</div>
</main>
<script>${refreshScript}</script>
</body>
</html>`;
}
