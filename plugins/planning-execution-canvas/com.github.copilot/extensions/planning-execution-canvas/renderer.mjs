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
document.getElementById("canvas-snapshot").addEventListener("change", event => {
    if (event.target.id !== "canvas-plan-filter") return;
    planFilter = event.target.value;
    applyPlanFilter();
});
document.getElementById("canvas-snapshot").addEventListener("input", event => {
    if (event.target.id !== "canvas-plan-search") return;
    planSearch = event.target.value;
    applyPlanFilter();
});
applyPlanFilter();
document.getElementById("canvas-refresh").addEventListener("click", async event => {
    const button = event.currentTarget;
    const status = document.getElementById("canvas-refresh-status");
    const snapshot = document.getElementById("canvas-snapshot");
    button.disabled = true;
    status.textContent = "Reading selected sources...";
    try {
        const response = await fetch("./refresh", {
            method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
            headers: { "X-Skalary-Canvas-Refresh": "1" },
        });
        if (![200, 409, 503].includes(response.status) ||
            response.headers.get("content-type") !== "text/html; charset=utf-8") {
            throw new Error("Canvas refresh response unavailable");
        }
        snapshot.innerHTML = await response.text();
        updateView();
        status.textContent = response.status === 200 ? "Selected sources checked." :
            response.status === 409 ? "Another read took priority. Try Refresh again." : "Refresh failed.";
    } catch {
        status.textContent = "Canvas provider unavailable. Displayed snapshot is stale / unverified. Reconnect before relying on it.";
        const execution = document.getElementById("canvas-execution");
        if (execution) execution.hidden = true;
    } finally {
        button.disabled = false;
    }
});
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
    if (!button || button.disabled) return;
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
No alternate folders or runs are discovered.</p>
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

export function renderView(plan, freshness, inventory) {
    const selector = inventory ? renderSelector(inventory) : "";
    const failed = inventory && !["ready", "empty"].includes(inventory.Status);
    return `${selector ? `<details class="plan-picker"${failed ? " open" : ""}><summary>${plan ? "Change plan" : "Choose a plan"}</summary>${selector}</details>` : ""}${plan ? renderSnapshot(plan, freshness) : ""}`;
}

export function renderPlan(plan, freshness, inventory) {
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
#canvas-plan-title { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
.workspace-layout { display: grid; grid-template-columns: minmax(0, 1fr); gap: 32px; align-items: start; }
.workspace-layout:has(.document-reader:not([hidden])) { grid-template-columns: minmax(260px, 0.8fr) minmax(0, 1.6fr); }
.plan-overview { min-width: 0; }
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
<button id="canvas-refresh" type="button">Refresh</button>
<p id="canvas-refresh-status" role="status" class="muted"></p>
<div id="canvas-snapshot">${renderView(plan, freshness, inventory)}</div>
</main>
<script>${refreshScript}</script>
</body>
</html>`;
}
