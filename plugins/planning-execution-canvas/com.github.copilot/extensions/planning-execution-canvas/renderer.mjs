export function planLabel(plan) {
    return `${plan.PlanId} \u2014 ${plan.Slug}`;
}

function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({
        "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
    })[char]);
}

export function renderPlan(plan) {
    const label = escapeHtml(planLabel(plan));
    const verified = plan.Baseline?.Status === "ready";
    const criteria = verified ? "Verified criteria baseline" : "Draft / unverified criteria";
    const detail = verified
        ? `Git baseline ${plan.Baseline.BaselineCommit}. This verifies protected criteria, not execution acceptance.`
        : plan.BaselineError;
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
@media (max-width: 420px) { body { padding: 16px; } dl { grid-template-columns: 1fr; gap: 2px; } dd { margin-bottom: 10px; } }
</style>
</head>
<body>
<!-- Read-only plan sheet in the host's semantic theme. Identity and evidence status precede intent.
     No dashboards, executable Markdown, links, or inferred live activity. -->
<main>
<h1>${label}</h1>
<section class="status" aria-label="Criteria verification">
<strong>${criteria}</strong>
<p>${escapeHtml(detail)}</p>
<p class="muted">Read-only snapshot. Freshness is unverified; source changes are not watched.</p>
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
<p class="muted">Inert Markdown source. Embedded HTML, links and diagrams do not execute.</p>
<pre>${escapeHtml(plan.Intent ?? plan.IntentError)}</pre>
</main>
</body>
</html>`;
}
