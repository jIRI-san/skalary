export function planLabel(plan) {
    return `${plan.PlanId} \u2014 ${plan.Slug}`;
}

// The provider's CSP allows only this fixed script, not content from the snapshot.
export const refreshScript = `document.getElementById("canvas-refresh").addEventListener("click", async event => {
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
document.getElementById("canvas-snapshot").addEventListener?.("click", async event => {
    const button = event.target.closest("button[data-plan-id]");
    if (!button || button.disabled) return;
    const snapshot = document.getElementById("canvas-snapshot");
    const status = document.getElementById("canvas-refresh-status");
    const refresh = document.getElementById("canvas-refresh");
    const id = button.dataset.planId;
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

function renderRecord(title, record, explanation, missing) {
    return `<section>
<h2>${escapeHtml(title)}</h2>
<p class="muted">${escapeHtml(explanation)}</p>
${record?.Source ? `<p>Source: <code>${escapeHtml(record.Source)}</code></p>` : ""}
<pre>${escapeHtml(record?.Error ?? record?.Text ?? missing)}</pre>
</section>`;
}

function renderReturn(plan) {
    const label = planLabel(plan);
    const reference = item => `/cip ${plan.PlanId}\nPlan: ${label}${item ? `\nRevisit: ${item.Source} ${item.Id}` : ""}`;
    const references = (plan.ReturnReferences ?? []).map(item => `
<label>${escapeHtml(item.Id)}
<textarea readonly rows="3" spellcheck="false" aria-label="${escapeHtml(`Planning reference for ${label}, ${item.Id}`)}">${escapeHtml(reference(item))}</textarea>
</label>`).join("");
    return `<section>
<h2>Return to planning</h2>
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
    return `<section id="canvas-execution">
<h2>Execution snapshot</h2>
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
    return `<h2>${escapeHtml(planLabel(plan))}</h2>
<section class="status" aria-label="Criteria verification">
<strong>${criteria}</strong>
<p>${escapeHtml(detail)}</p>
<p class="muted">${freshnessLabel}</p>
</section>
<dl>
<dt>Workspace</dt><dd><code>${escapeHtml(plan.Root)}</code></dd>
<dt>Plan folder</dt><dd><code>${escapeHtml(plan.FolderName)}</code></dd>
<dt>Record</dt><dd>${plan.IsArchived ? "Archived / historical" : "Active plan"}</dd>
<dt>Recorded stage</dt><dd>${escapeHtml(plan.Stage || "Not recorded")} (not confirmation)</dd>
<dt>Scope</dt><dd>${escapeHtml(plan.Scope || "Not recorded")}</dd>
<dt>Checklist</dt><dd>${escapeHtml(plan.Progress.Completed)} / ${escapeHtml(plan.Progress.Total)} marked complete; not accepted work</dd>
</dl>
<h2>Intent</h2>
<p class="muted">Captured wording and interpretation are shown as recorded, not reconstructed.
All records are inert Markdown source. Embedded HTML, links and diagrams do not execute.</p>
<pre>${escapeHtml(plan.Intent ?? plan.IntentError)}</pre>
${renderRecord("Captured follow-ups", planning?.Capture,
        "Context only, not baseline-protected criteria. Pending questions, later answers and dispositions remain as recorded; this is not a live picker or approval.",
        "No capture record is present. Pending questions are unknown, not assumed resolved. Consult any follow-ups recorded in intent or decisions.")}
${renderRecord("Recorded decisions", planning?.Decisions,
        verified ? "Protected criteria at the verified baseline. Settled decisions are not live questions or new approval." :
            "Draft / unverified decisions. Recorded wording is not verified approval or a live question.",
        "No decision record is present.")}
${renderRecord("Requirements", planning?.Requirements,
        verified ? "Protected criteria at the verified baseline." : "Draft / unverified criteria.",
        "No requirement record is present.")}
${renderRecord("RFC and diagrams", planning?.Design,
        "Explanatory context, not baseline-protected promises. Diagrams remain inert source; current prose is not independently approved by criteria verification.",
        "No RFC/design asset is present.")}
${renderReturn(plan)}
${renderExecution(plan)}`;
}

export function renderSelector(inventory) {
    return `<section aria-label="Plan selection">
<h2>Plans in this worktree</h2>
<p class="muted">Choose a plan explicitly, even when only one is listed. Archived plans are historical.
No alternate folders or runs are discovered.</p>
<p role="status"><strong>${escapeHtml(inventory.Status)}</strong>: ${escapeHtml(inventory.Detail)}</p>
<ul>${(inventory.Plans ?? []).map(plan => `<li><button type="button" data-plan-id="${escapeHtml(plan.PlanId)}">${escapeHtml(planLabel(plan))}${plan.IsArchived ? " (archived)" : ""}</button></li>`).join("")}</ul>
</section>`;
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
main { max-width: 72ch; margin-inline: auto; overflow-wrap: anywhere; }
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
textarea, button {
    font: inherit; color: inherit; background: var(--background-color-default, #ffffff);
    border: 1px solid var(--border-color-default, #d1d9e0);
}
textarea { display: block; box-sizing: border-box; width: 100%; margin-top: 6px; padding: 8px; resize: vertical; }
button { padding: 4px 12px; border-radius: 6px; }
button:disabled { opacity: 0.6; }
button[data-plan-id] { margin-block: 4px; text-align: start; overflow-wrap: anywhere; max-width: 100%; }
summary { cursor: pointer; padding-block: 8px; }
textarea:focus-visible, summary:focus-visible, button:focus-visible { outline: 2px solid var(--color-focus-outline, #0969da); outline-offset: 2px; }
@media (max-width: 420px) { body { padding: 16px; } dl { grid-template-columns: 1fr; gap: 2px; } dd { margin-bottom: 10px; } }
</style>
</head>
<body>
<main>
<h1>${label}</h1>
<button id="canvas-refresh" type="button">Refresh</button>
<p id="canvas-refresh-status" role="status" class="muted"></p>
<div id="canvas-snapshot">${inventory ? renderSelector(inventory) : ""}${plan ? renderSnapshot(plan, freshness) : ""}</div>
</main>
<script>${refreshScript}</script>
</body>
</html>`;
}
