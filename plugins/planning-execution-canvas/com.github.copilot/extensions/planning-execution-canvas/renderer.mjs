import { createHash } from "node:crypto";
import { posix } from "node:path";
import { Marked, Renderer } from "./vendor/marked.mjs";
import "./vendor/mermaid.cjs";

// The standalone Mermaid bundle exposes its headless API on globalThis.
const mermaid = globalThis.mermaid;
const maxDiagramText = 12000;
mermaid.initialize({
    securityLevel: "strict", startOnLoad: false, imageLabels: false, linkSchemes: [],
    secure: ["theme", "darkMode"], maxTextSize: maxDiagramText, maxEdges: 200,
});
await mermaid.preload({
    types: mermaid.getRegisteredDiagramsMetadata().map(({ id }) => id).filter(id => id !== "error" && id !== "---"),
    themes: ["dark"],
});

function renderMermaidImage(text, tone) {
    const darkMode = tone === "dark";
    const { svg, width, height } = mermaid.renderSync(text, { config: { theme: darkMode ? "dark" : "default", darkMode } });
    if (!svg || !Number.isFinite(width) || !Number.isFinite(height) || width <= 0 || height <= 0) {
        throw new Error("Mermaid did not produce a usable SVG.");
    }
    // An SVG loaded as an image cannot run scripts, follow links or load external resources.
    return `<img src="data:image/svg+xml;base64,${Buffer.from(svg).toString("base64")}" alt="Mermaid diagram" width="${Math.ceil(width)}" height="${Math.ceil(height)}" loading="lazy" class="mermaid-${tone}">`;
}

function renderMermaid(text, source, id) {
    const fallback = message => `<div class="mermaid-source"><p class="muted">${message} Showing Mermaid source.</p>${source}</div>\n`;
    if (text.length > maxDiagramText) return fallback("Diagram too large to preview.");
    let images;
    try {
        images = renderMermaidImage(text, "light") + renderMermaidImage(text, "dark");
    } catch {
        return fallback("Could not render this diagram.");
    }
    return `<figure class="mermaid-diagram">${images}
<details${id ? ` id="${escapeHtml(id)}"` : ""}><summary>Mermaid source</summary>${source}</details></figure>\n`;
}

// Marked 15.0.12 (MIT), bundled locally; artifact content never supplies active HTML or URLs.
function markdownDocument(text, prefix, { decisionHistory = false, stackTables = false } = {}) {
    const headings = [];
    let diagrams = 0;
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
                if (!stackTables || !token.rows.length) {
                    return Renderer.prototype.table.call(this, token).replace("<table>", '<table tabindex="0" aria-label="Document table">');
                }
                const labels = token.header.map(({ tokens }, index) => this.parser.parseInline(tokens) || `Column ${index + 1}`);
                const rows = token.rows.map(row => {
                    const fields = row.map(({ tokens }, index) =>
                        `<div><dt>${labels[index]}:</dt> <dd>${this.parser.parseInline(tokens)}</dd></div>`).join("\n");
                    return `<li><dl>${fields}</dl></li>`;
                });
                return `<ul class="markdown-table-rows">\n${rows.join("\n")}\n</ul>\n`;
            },
            code(token) {
                if (decisionHistory && token.lang?.trim() === "requirement-disposition") return renderDecisionEntry(token.text);
                const source = Renderer.prototype.code.call(this, token);
                if (!/^mermaid(?:\s|$)/i.test(token.lang?.trim() ?? "")) return source;
                return renderMermaid(token.text, source, prefix ? `${prefix}-mermaid-${++diagrams}` : "");
            },
            heading({ tokens, depth }) {
                const level = Math.min(depth + 2, 6);
                const content = this.parser.parseInline(tokens);
                const id = `${prefix}-heading-${headings.length + 1}`;
                headings.push({ id, content, depth });
                return `<h${level}${prefix ? ` id="${escapeHtml(id)}" tabindex="-1"` : ""}>${content}</h${level}>\n`;
            },
        },
    });
    return { html: markdown.parse(String(text ?? "")), headings };
}

export function renderMarkdown(text, prefix) {
    return markdownDocument(text, prefix).html;
}

function renderDecisionEntry(text) {
    let record;
    try { record = JSON.parse(text); }
    catch { return '<p class="observation-error">A saved decision could not be read.</p>'; }
    const outcome = new Map([
        ["delivered", "Delivered"], ["alternative", "Alternative used"], ["omitted", "Omitted"],
    ]).get(record?.Outcome) ?? "Recorded decision";
    if (typeof record?.StepId !== "string" || typeof record.RequirementId !== "string") {
        return '<p class="observation-error">A saved decision is missing its step or requirement.</p>';
    }
    const value = key => typeof record[key] === "string" ? record[key].trim() : "";
    const summary = value("Consequence") || value("Reason");
    const role = new Map([["orchestrator", "Coordinator"], ["implementor", "Implementer"], ["operator", "Operator"]])
        .get(value("Role") || value("DecidingRole")) ?? (value("Role") || value("DecidingRole"));
    const details = [
        ["Recorded by", role],
        ["Reason", summary !== value("Reason") ? value("Reason") : ""],
        ["Selected criteria", value("Branch")],
    ].filter(([, detail]) => detail);
    return `<article class="decision-entry">
<header class="overview-heading"><h3>Step ${escapeHtml(record.StepId)} <span class="tile-source">${escapeHtml(record.RequirementId)}</span></h3>${overviewBadge(outcome)}</header>
<p>${escapeHtml(summary || "No summary recorded.")}</p>
${details.length ? `<details><summary>Decision details</summary><dl>${details.map(([label, detail]) =>
        `<dt>${escapeHtml(label)}</dt><dd>${escapeHtml(detail)}</dd>`).join("")}</dl></details>` : ""}
</article>`;
}

export function planLabel(plan) {
    return `${plan.PlanId} \u2014 ${plan.Slug}`;
}

export const maxDocumentQuote = 4000;
export const maxDocumentQuestion = 1000;

// The provider's CSP allows only this fixed script, not content from the snapshot.
export const refreshScript = `let planFilter = "active";
let planSearch = "";
let planRows = [];
let selectedArtifact = null;
let selectedTrigger = null;
let activeTab = null;
let reviewKind = "all";
let reviewFocus = "all";
let historyBackdropPressed = false;
const questionDialog = document.getElementById("canvas-question-dialog");
const questionInput = document.getElementById("canvas-question-input");
const questionSend = document.getElementById("canvas-question-send");
const questionCancel = document.getElementById("canvas-question-cancel");
const questionStatus = document.getElementById("canvas-question-status");
const questionFeedback = document.getElementById("canvas-question-feedback");
const questionMenu = document.getElementById("canvas-question-menu");
const staleQuestion = "This selection is no longer current. Cancel and select the passage again.";
const failedQuestionRefresh = "The document could not be refreshed. The question has not been sent.";
let questionDraft = null;
let questionSending = false;
let questionReadFailed = false;
let menuSelection = null;
function questionSource() {
    return activeTab === "canvas-tab-documents" && selectedArtifact
        ? document.getElementById(selectedArtifact)?.querySelector("[data-question-source]")
        : null;
}
function updateQuestionSource() {
    dismissQuestionMenu();
    const source = questionSource()?.dataset?.questionSource;
    const ask = document.getElementById("canvas-ask-copilot");
    if (ask) ask.hidden = !source || questionReadFailed;
    if (!questionDraft) return;
    if (!questionReadFailed) questionDraft.stale ||= source !== questionDraft.source;
    questionSend.disabled = questionSending || questionDraft.attempted || questionDraft.stale || questionReadFailed ||
        document.getElementById("canvas-refresh").disabled;
    if (!questionDraft.attempted) {
        if (questionDraft.stale) questionStatus.textContent = staleQuestion;
        else if (questionReadFailed) questionStatus.textContent = failedQuestionRefresh;
        else if (questionStatus.textContent === failedQuestionRefresh) questionStatus.textContent = "";
    }
}
function selectedQuote(body, point) {
    const selection = window.getSelection();
    const range = selection?.rangeCount === 1 && selection.getRangeAt(0);
    if (!range || !body?.contains(range.startContainer) || !body.contains(range.endContainer)) return "";
    if (point && !Array.from(range.getClientRects()).some(rect => point.clientX >= rect.left &&
        point.clientX <= rect.right && point.clientY >= rect.top && point.clientY <= rect.bottom)) return "";
    return selection.toString();
}
function canComposeQuestion() {
    return !questionDraft && !questionReadFailed && !document.getElementById("canvas-refresh").disabled;
}
function askAboutSelection() {
    if (questionDraft) return;
    const body = questionSource();
    const quote = selectedQuote(body);
    if (!quote.trim() || questionReadFailed || document.getElementById("canvas-refresh").disabled) {
        questionFeedback.textContent = questionReadFailed
            ? "Refresh the document before asking about a passage."
            : "Select text inside the open document and wait for any refresh to finish.";
        return;
    }
    if (quote.length > ${maxDocumentQuote}) {
        questionFeedback.textContent = "Select at most ${maxDocumentQuote} characters to ask about.";
        return;
    }
    openQuestion(body, quote, false);
}
function openQuestion(body, quote, contextual) {
    questionDraft = { source: body.dataset.questionSource, quote, attempt: crypto.randomUUID(), contextual };
    document.getElementById("canvas-question-source").textContent = body.dataset.questionLabel;
    document.getElementById("canvas-question-quote").textContent = quote;
    questionInput.value = "";
    questionStatus.textContent = "";
    questionFeedback.textContent = "";
    updateQuestionSource();
    questionDialog.showModal();
    questionInput.focus();
}
function closeQuestion() {
    if (questionSending) return;
    const contextual = questionDraft?.contextual;
    questionDraft = null;
    questionInput.value = "";
    document.getElementById("canvas-question-source").textContent = "";
    document.getElementById("canvas-question-quote").textContent = "";
    questionDialog.close();
    if (contextual) {
        (questionSource() ?? document.getElementById("canvas-refresh")).focus({ preventScroll: true });
        return;
    }
    const ask = document.getElementById("canvas-ask-copilot");
    (ask && !ask.hidden ? ask : document.getElementById("canvas-refresh")).focus();
}
function dismissQuestionMenu(restoreFocus = false) {
    if (!menuSelection) return false;
    const { body } = menuSelection;
    menuSelection = null;
    questionMenu.hidden = true;
    if (restoreFocus && body === questionSource()) body.focus({ preventScroll: true });
    return true;
}
document.addEventListener("contextmenu", event => {
    dismissQuestionMenu();
    const body = questionSource();
    if (event.defaultPrevented || event.button !== 2 || !body?.contains(event.target) || !canComposeQuestion()) return;
    const quote = selectedQuote(body, event);
    if (!quote.trim() || quote.length > ${maxDocumentQuote}) return;
    event.preventDefault();
    menuSelection = { body, quote, source: body.dataset.questionSource };
    questionMenu.hidden = false;
    const { width, height } = questionMenu.getBoundingClientRect();
    const viewport = document.documentElement;
    questionMenu.style.left = Math.max(4, Math.min(event.clientX + 4, viewport.clientWidth - width - 4)) + "px";
    questionMenu.style.top = Math.max(4, Math.min(event.clientY + 4, viewport.clientHeight - height - 4)) + "px";
    questionMenu.focus({ preventScroll: true });
});
questionMenu.addEventListener("click", () => {
    const selection = menuSelection;
    dismissQuestionMenu();
    if (selection && selection.body === questionSource() && selection.source === selection.body.dataset.questionSource &&
        canComposeQuestion()) openQuestion(selection.body, selection.quote, true);
});
document.addEventListener("scroll", () => dismissQuestionMenu(), true);
window.addEventListener("resize", () => dismissQuestionMenu());
async function sendQuestion() {
    if (!questionDraft || questionSend.disabled) return;
    const question = questionInput.value.trim();
    if (!question || question.length > ${maxDocumentQuestion}) {
        questionStatus.textContent = "Enter a question of 1 to ${maxDocumentQuestion} characters.";
        questionInput.focus();
        return;
    }
    const { source, quote, attempt } = questionDraft;
    questionDraft.attempted = questionSending = questionInput.readOnly = questionCancel.disabled = true;
    updateQuestionSource();
    questionStatus.textContent = "Queuing question in this conversation...";
    try {
        const response = await fetch("./question", {
            method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
            headers: { "X-Skalary-Canvas-Question": "1", "Content-Type": "application/json" },
            body: JSON.stringify({ source, quote, question, attempt }),
            signal: AbortSignal.timeout(15000),
        });
        if (response.status === 204) {
            questionSending = false;
            closeQuestion();
            questionFeedback.textContent = "Question queued in this conversation.";
        } else if (response.headers.get("content-type") === "text/plain; charset=utf-8") {
            questionStatus.textContent = await response.text();
            questionDraft.attempted = ![400, 409, 413].includes(response.status);
        } else {
            throw new Error("Unrecognized question response");
        }
    } catch {
        questionStatus.textContent = "Could not confirm queuing the question. Check this conversation before sending again.";
    } finally {
        questionSending = questionInput.readOnly = questionCancel.disabled = false;
        updateQuestionSource();
    }
}
questionSend?.addEventListener("click", sendQuestion);
questionInput?.addEventListener("keydown", event => {
    if (event.key !== "Enter" || !event.ctrlKey || event.altKey || event.metaKey || event.shiftKey ||
        event.isComposing || event.keyCode === 229) return;
    event.preventDefault();
    if (!event.repeat) return sendQuestion();
});
questionCancel?.addEventListener("click", closeQuestion);
questionDialog?.addEventListener("cancel", event => {
    event.preventDefault();
    closeQuestion();
});
let zoomPercent = 100;
function setZoom(percent) {
    zoomPercent = Math.min(200, Math.max(50, percent));
    document.getElementById("canvas-snapshot").style.zoom = zoomPercent + "%";
    document.getElementById("canvas-zoom-out").disabled = zoomPercent === 50;
    document.getElementById("canvas-zoom-in").disabled = zoomPercent === 200;
    document.getElementById("canvas-zoom-reset").disabled = zoomPercent === 100;
    document.getElementById("canvas-zoom-level").textContent = zoomPercent + "%";
}
document.getElementById("canvas-zoom-out").addEventListener("click", () => setZoom(zoomPercent - 10));
document.getElementById("canvas-zoom-in").addEventListener("click", () => setZoom(zoomPercent + 10));
document.getElementById("canvas-zoom-reset").addEventListener("click", () => setZoom(100));
setZoom(100);
function currentReader() {
    const drawer = document.getElementById("canvas-history-drawer");
    return drawer?.open ? drawer : document.getElementById("canvas-reader");
}
function showTab(id, focus = false) {
    const tabs = Array.from(document.querySelectorAll("[data-canvas-tab]"));
    const selected = tabs.find(tab => tab.id === id) ?? tabs[0];
    activeTab = selected?.id ?? null;
    for (const tab of tabs) {
        const current = tab === selected;
        tab.setAttribute("aria-selected", String(current));
        tab.tabIndex = current ? 0 : -1;
        document.getElementById(tab.getAttribute("aria-controls")).hidden = !current;
    }
    updateQuestionSource();
    if (focus) selected?.focus();
}
function showArtifact(id, focus = false, triggerId = null) {
    const reader = document.getElementById("canvas-reader");
    const drawer = document.getElementById("canvas-history-drawer");
    let selected = null;
    for (const panel of document.querySelectorAll("[data-artifact-panel]")) {
        panel.hidden = panel.id !== id;
        if (!panel.hidden) selected = panel;
    }
    selectedArtifact = selected ? id : null;
    if (!selected || focus) selectedTrigger = selected ? triggerId : null;
    const inDrawer = selected && drawer?.contains(selected);
    if (focus && selected && !inDrawer) showTab("canvas-tab-documents");
    if (reader) reader.hidden = !selected || inDrawer;
    if (inDrawer && !drawer.open) drawer.showModal();
    else if (!inDrawer && drawer?.open) drawer.close();
    for (const tile of document.querySelectorAll("button[data-artifact-id]")) {
        tile.setAttribute("aria-pressed", String(tile.dataset.artifactId === selectedArtifact));
    }
    updateQuestionSource();
    if (focus && selected) {
        currentReader().scrollTop = 0;
        selected.querySelector("h2").focus({ preventScroll: true });
        if (!inDrawer) reader.scrollIntoView({ block: "nearest" });
    }
}
function closeArtifact() {
    if (!selectedArtifact) return;
    const previous = selectedArtifact;
    const origin = selectedTrigger && document.getElementById(selectedTrigger);
    showArtifact(null);
    const trigger = document.querySelector('button[data-artifact-id="' + previous + '"]');
    (origin || trigger || document.getElementById("canvas-run"))?.focus();
}
document.addEventListener("keydown", event => {
    if (event.isComposing || event.defaultPrevented) return;
    if (event.key === "Escape" && dismissQuestionMenu(true)) {
        event.preventDefault();
        return;
    }
    const picker = event.target.closest?.(".plan-picker[open]");
    if (picker && handlePlanKey(event, picker)) return;
    const tab = event.target.closest?.("[data-canvas-tab]");
    if (tab && ["ArrowLeft", "ArrowRight", "Home", "End"].includes(event.key)) {
        const tabs = Array.from(document.querySelectorAll("[data-canvas-tab]"));
        const index = tabs.indexOf(tab);
        const next = event.key === "Home" ? 0 : event.key === "End" ? tabs.length - 1 :
            (index + (event.key === "ArrowLeft" ? -1 : 1) + tabs.length) % tabs.length;
        event.preventDefault();
        showTab(tabs[next].id, true);
        return;
    }
    if (event.key === "Escape" && selectedArtifact && !questionDialog?.open &&
        (activeTab === "canvas-tab-documents" || document.getElementById("canvas-history-drawer")?.open) &&
        !event.target.closest?.("select")) {
        event.preventDefault();
        closeArtifact();
    }
});
document.addEventListener("cancel", event => {
    if (event.target.id !== "canvas-history-drawer") return;
    event.preventDefault();
    closeArtifact();
}, true);
function historyBackdrop(event) {
    if (event.target.id !== "canvas-history-drawer") return false;
    const rect = event.target.getBoundingClientRect();
    return event.clientX < rect.left || event.clientX > rect.right ||
        event.clientY < rect.top || event.clientY > rect.bottom;
}
document.addEventListener("pointerdown", event => {
    if (!questionMenu.contains(event.target)) dismissQuestionMenu();
    if (event.target.id === "canvas-ask-copilot") event.preventDefault();
    historyBackdropPressed = historyBackdrop(event);
});
document.addEventListener("toggle", event => {
    if (event.newState !== "open" || !event.target.matches?.(".cockpit-actions details")) return;
    for (const other of document.querySelectorAll(".cockpit-actions details[open]")) {
        if (other !== event.target) other.open = false;
    }
}, true);
function planSearchTerms(value) {
    return value.toLowerCase().split(/[\\s_\\p{Pd}]+/u).filter(Boolean);
}
function oneTypoAway(term, word) {
    if (Math.abs(term.length - word.length) > 1) return false;
    if (term.length > word.length) [term, word] = [word, term];
    let i = 0;
    while (i < term.length && term[i] === word[i]) i++;
    if (term.length < word.length) return term.slice(i) === word.slice(i + 1);
    return term.slice(i + 1) === word.slice(i + 1) ||
        (term[i] === word[i + 1] && term[i + 1] === word[i] && term.slice(i + 2) === word.slice(i + 2));
}
function planMatchScore(button, terms) {
    if (!terms.length) return 0;
    const id = button.dataset.planId.toLowerCase();
    const words = planSearchTerms(button.dataset.planName);
    const query = terms.join(" ");
    if (query === id || query === words.join(" ")) return 0;
    let score = 1;
    for (const term of terms) {
        if (id.startsWith(term) || words.some(word => word.startsWith(term))) continue;
        if (id.includes(term) || words.some(word => word.includes(term))) score++;
        else if (term.length >= 4 && words.some(word => oneTypoAway(term, word))) score += terms.length + 1;
        else return Infinity;
    }
    return score;
}
function applyPlanFilter() {
    const filter = document.getElementById("canvas-plan-filter");
    if (!filter) return;
    filter.value = planFilter;
    const search = document.getElementById("canvas-plan-search");
    if (search.value !== planSearch) search.value = planSearch;
    document.getElementById("canvas-plan-clear").hidden = !planSearch;
    const terms = planSearchTerms(planSearch);
    const matches = [];
    for (const row of planRows) {
        const score = planFilter === "all" || row.dataset.planState === planFilter
            ? planMatchScore(row.firstElementChild, terms) : Infinity;
        row.hidden = !Number.isFinite(score);
        if (!row.hidden) matches.push({ row, score });
    }
    const list = document.getElementById("canvas-plan-options");
    list.append(...matches.sort((a, b) => a.score - b.score).map(match => match.row));
    list.scrollTop = 0;
    document.getElementById("canvas-filter-empty").hidden = matches.length > 0;
}
function handlePlanKey(event, picker) {
    const { key, target } = event;
    if (key === "Escape" && !target.closest?.("select")) {
        event.preventDefault();
        picker.open = false;
        picker.querySelector("summary").focus();
        return true;
    }
    const search = document.getElementById("canvas-plan-search");
    const fromSearch = target === search;
    if (event.altKey || event.ctrlKey || event.metaKey ||
        !(fromSearch ? ["ArrowUp", "ArrowDown", "Enter"].includes(key) :
            target.matches?.("button[data-plan-id]") && ["ArrowUp", "ArrowDown", "Home", "End"].includes(key))) return false;
    const buttons = Array.from(document.querySelectorAll("#canvas-plan-options li:not([hidden]) > button"));
    if (!buttons.length || (key === "Enter" && !planSearchTerms(planSearch).length)) return false;
    event.preventDefault();
    if (key === "Enter") buttons[0].click();
    else {
        const index = buttons.indexOf(target);
        const next = key === "Home" ? buttons[0] : key === "End" ? buttons.at(-1) :
            key === "ArrowDown" ? buttons[index + 1] ?? buttons.at(-1) :
            fromSearch ? buttons.at(-1) : buttons[index - 1] ?? search;
        next.focus();
    }
    return true;
}
function updateView(focusPlan = false) {
    const picker = document.querySelector("#canvas-snapshot > .plan-picker");
    if (picker) {
        document.getElementById("canvas-plan-control").replaceChildren(picker);
        planRows = Array.from(picker.querySelectorAll("[data-plan-state]"));
    }
    applyPlanFilter();
    applyReviewFilter();
    showTab(focusPlan ? null : activeTab);
    showArtifact(selectedArtifact);
    const title = document.getElementById("canvas-plan-title");
    const heading = document.querySelector("h1");
    heading.textContent = title?.dataset.title || title?.textContent || "Planning and execution";
    document.title = title?.textContent || "Planning and execution";
    document.getElementById("canvas-plan-summary").textContent =
        document.getElementById("canvas-plan-summary-data")?.textContent ?? "";
    const stamp = document.getElementById("canvas-app-observed")?.dateTime;
    document.getElementById("canvas-last-checked").textContent = stamp ?
        "Sessions checked " + new Date(stamp).toLocaleTimeString([], { hour: "numeric", minute: "2-digit" }) : "";
    if (focusPlan && title) {
        heading.focus();
        heading.scrollIntoView({ block: "start" });
    }
}
document.getElementById("canvas-main").addEventListener("change", async event => {
    if (event.target.id === "canvas-review-kind" || event.target.id === "canvas-review-focus") {
        if (event.target.id === "canvas-review-kind") reviewKind = event.target.value;
        else reviewFocus = event.target.value;
        applyReviewFilter();
    } else if (event.target.id === "canvas-plan-filter") {
        planFilter = event.target.value;
        applyPlanFilter();
    } else if (event.target.id === "canvas-run") {
        const runId = event.target.value;
        if (selectedArtifact === "canvas-run-journal") showArtifact(null);
        const accepted = await refreshView("./run/" + encodeURIComponent(runId), "X-Skalary-Canvas-Run");
        if (accepted && runId && activeTab === "canvas-tab-history" && document.getElementById("canvas-run")?.value === runId) {
            showArtifact("canvas-run-journal", true);
        }
    }
});
function applyReviewFilter() {
    const kind = document.getElementById("canvas-review-kind");
    if (!kind) return;
    kind.value = reviewKind;
    document.getElementById("canvas-review-focus").value = reviewFocus;
    let visible = 0;
    for (const row of document.querySelectorAll("[data-review-kind]")) {
        row.hidden = (reviewKind !== "all" && row.dataset.reviewKind !== reviewKind) ||
            (reviewFocus === "attention" && row.dataset.reviewAttention !== "true");
        if (!row.hidden) visible++;
    }
    document.getElementById("canvas-review-empty").hidden = visible !== 0;
}
document.getElementById("canvas-main").addEventListener("input", event => {
    if (event.target.id !== "canvas-plan-search") return;
    planSearch = event.target.value;
    applyPlanFilter();
});
updateView();
function viewState() {
    return {
        details: Array.from(document.querySelectorAll("details")).map(node => ({
            key: node.id || node.querySelector("summary")?.textContent, open: node.open,
        })),
        reader: currentReader()?.scrollTop ?? 0,
        scroll: globalThis.scrollY ?? 0, focus: document.activeElement?.id,
    };
}
function restoreView(state) {
    for (const node of document.querySelectorAll("details")) {
        const key = node.id || node.querySelector("summary")?.textContent;
        const saved = state.details.find(item => item.key === key);
        if (saved) node.open = saved.open;
    }
    const reader = currentReader();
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
    updateQuestionSource();
    const runSelect = document.getElementById("canvas-run");
    if (runSelect) runSelect.disabled = true;
    if (path.startsWith("./run/")) {
        for (const id of ["canvas-activity-data", "canvas-execution"]) {
            const previous = document.getElementById(id);
            if (previous) previous.hidden = true;
        }
    }
    status.textContent = "Reading selected sources...";
    status.dataset.loading = "true";
    snapshot.setAttribute("aria-busy", "true");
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
        if (response.status !== 409) questionReadFailed = response.status === 503;
        updateView();
        restoreView(state);
        status.textContent = response.status === 200 ? "" :
            response.status === 409 ? "Another read took priority. Try Refresh again." : "Refresh failed.";
        return response.status === 200;
    } catch {
        questionReadFailed = true;
        status.textContent = "Canvas provider unavailable. Displayed snapshot is stale / unverified. Reconnect before relying on it.";
        document.getElementById("canvas-last-checked").textContent = "";
        const attention = document.getElementById("canvas-needs-attention");
        if (attention) attention.hidden = true;
        if (selectedArtifact === "canvas-run-journal" || selectedArtifact === "canvas-plan-decisions") closeArtifact();
        const execution = document.getElementById("canvas-execution");
        if (execution) execution.hidden = true;
        const activity = document.getElementById("canvas-activity-data");
        if (activity) activity.hidden = true;
        const overview = document.getElementById("canvas-session-status-data");
        if (overview) overview.hidden = true;
        const stale = document.getElementById("canvas-session-status-stale");
        if (stale) stale.hidden = false;
    } finally {
        status.dataset.loading = "false";
        snapshot.setAttribute("aria-busy", "false");
        button.disabled = false;
        updateQuestionSource();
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
document.getElementById("canvas-main").addEventListener("click", async event => {
    const dismissHistory = historyBackdropPressed && historyBackdrop(event);
    historyBackdropPressed = false;
    if (dismissHistory) {
        closeArtifact();
        return;
    }
    const summary = event.target.closest("#canvas-plan-picker-summary");
    if (summary && !summary.parentElement.open) {
        event.preventDefault();
        summary.parentElement.open = true;
        document.getElementById("canvas-plan-search").focus();
        return;
    }
    if (event.target.closest("#canvas-plan-clear")) {
        planSearch = "";
        applyPlanFilter();
        document.getElementById("canvas-plan-search").focus();
        return;
    }
    const tab = event.target.closest("[data-canvas-tab]");
    if (tab) {
        showTab(tab.id);
        return;
    }
    if (event.target.id === "canvas-ask-copilot") {
        askAboutSelection();
        return;
    }
    const focusButton = event.target.closest("button[data-session-focus]");
    if (focusButton) {
        const status = document.getElementById("canvas-refresh-status");
        focusButton.disabled = true;
        status.textContent = "Opening session...";
        try {
            const response = await fetch("./focus/" + encodeURIComponent(focusButton.dataset.sessionFocus), {
                method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
                headers: { "X-Skalary-Canvas-Focus": "1" },
            });
            status.textContent = response.status === 204 ? "Session opened in Copilot." : "Could not open session. Refresh and try again.";
        } catch {
            status.textContent = "Could not reach the canvas. Reopen the preview and try again.";
        } finally {
            focusButton.disabled = false;
        }
        return;
    }
    const artifact = event.target.closest("button[data-artifact-id]");
    if (artifact) {
        showArtifact(artifact.dataset.artifactId, true, artifact.id || null);
        return;
    }
    if (event.target.closest("#canvas-reader-close, #canvas-history-close")) {
        closeArtifact();
        return;
    }
    const button = event.target.closest("button[data-plan-id]");
    if (!button || button.disabled || document.getElementById("canvas-refresh").disabled) return;
    const snapshot = document.getElementById("canvas-snapshot");
    const status = document.getElementById("canvas-refresh-status");
    const refresh = document.getElementById("canvas-refresh");
    const id = button.dataset.planId;
    const picker = button.closest(".plan-picker");
    if (picker) {
        picker.open = false;
        picker.querySelector("summary").focus({ preventScroll: true });
    }
    selectedArtifact = null;
    refresh.disabled = true;
    updateQuestionSource();
    snapshot.textContent = "";
    status.textContent = "Reading selected plan... Previous plan and run data cleared.";
    status.dataset.loading = "true";
    snapshot.setAttribute("aria-busy", "true");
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
        questionReadFailed = response.status === 503;
        updateView(response.status === 200);
        status.textContent = response.status === 200 ? "Plan selected. No run inferred." : "Selection failed. Refresh the list and choose again.";
    } catch {
        if (picker) picker.open = true;
        status.textContent = "Canvas provider unavailable. No plan is displayed; reconnect and choose again.";
    } finally {
        status.dataset.loading = "false";
        snapshot.setAttribute("aria-busy", "false");
        refresh.disabled = false;
        updateQuestionSource();
    }
});`;

function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({
        "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
    })[char]);
}

function renderRecord(id, title, record, explanation, missing, question) {
    const document = markdownDocument(record?.Text, id, { stackTables: true });
    return `<section id="${id}" class="artifact" data-artifact-panel hidden>
<h2 tabindex="-1">${escapeHtml(title)}</h2>
<p class="muted">${escapeHtml(explanation)}</p>
${record?.Source ? `<p class="document-source">Source: <code>${escapeHtml(record.Source)}</code></p>` : ""}
${!record?.Error && document.headings.length ? `<details class="document-toc"><summary>On this page (${document.headings.length})</summary><nav aria-label="${escapeHtml(title)} contents">${document.headings.map(heading => `<a href="#${heading.id}"${heading.depth > 1 ? ' class="nested-heading"' : ""}>${heading.content}</a>`).join("")}</nav></details>` : ""}
${record?.Error || record?.Text == null ? `<p>${escapeHtml(record?.Error ?? missing)}</p>` :
        `<div class="markdown"${question ? ` tabindex="-1" data-question-source="${question.source}" data-question-label="${escapeHtml(question.label)}"` : ""}>${document.html}</div>`}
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
    if (!run) return "";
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
    return `<section class="activity-section canvas-section" aria-labelledby="activity-heading">
<h2 id="activity-heading">Recorded assignments</h2>
<div id="canvas-activity-data">
<p class="muted">Writer ${escapeHtml(run.WriterId)} &middot; ${run.CriteriaMatches ? "Matches the selected criteria baseline" : "Different or unverified criteria baseline - historical context only"}.</p>
<p class="activity-summary"><strong>${run.Assignments?.length ?? 0}</strong> recorded assignments &middot; <strong>${workers.filter(w => !w.Error).length} / ${observation?.WorkerCount ?? 0}</strong> sessions observed &middot; <strong>${workers.filter(w => w.Status === "busy").length}</strong> observed busy &middot; <strong>${workers.filter(w => w.Attention?.length).length}</strong> observed attention flags</p>
<p class="muted">Current session activity may include later work. Idle is not done. Worker checklist marks are observations, not accepted integration.</p>
${lastEvent ? `<p><strong>Last run record: ${escapeHtml(lastEvent.Kind)} / ${escapeHtml(lastEvent.Outcome)}</strong> &mdash; ${escapeHtml(lastEvent.Reason)} <span class="muted">(historical)</span></p>` : ""}
${rows || '<p class="muted">No step assignments recorded in this run.</p>'}
</div>
</section>`;
}

function renderHistory(plan) {
    return `<section class="canvas-section" aria-labelledby="history-heading">
<h2 id="history-heading">History</h2>
<div class="history-tools">
<button type="button" class="history-link" data-artifact-id="canvas-plan-decisions" aria-controls="canvas-plan-decisions" aria-pressed="false">Plan decision history <span aria-hidden="true">&rarr;</span></button>
${plan.Runs?.length ? `<div class="history-run"><label for="canvas-run">Run journal</label>
<select id="canvas-run"><option value="">Choose a run</option>
${plan.Runs.map(item => `<option value="${escapeHtml(item.RunId)}"${item.RunId === plan.Run?.RunId ? " selected" : ""}>${escapeHtml(item.RunId)}</option>`).join("")}</select>
${plan.Run ? '<button id="canvas-journal-timeline" type="button" class="history-link" data-artifact-id="canvas-run-journal" aria-controls="canvas-run-journal" aria-pressed="false">Open journal <span aria-hidden="true">&rarr;</span></button>' : ""}
</div>` : '<span class="tile-source">No runs recorded for this plan.</span>'}
</div>
${plan.RunError ? `<p class="observation-error" role="status">${escapeHtml(plan.RunError)}</p>` : ""}
</section>`;
}

function renderRunJournal(run) {
    if (!run) return "";
    const events = run.Events ?? [];
    return `<section id="canvas-run-journal" class="artifact" data-artifact-panel hidden>
<h2 id="canvas-run-journal-heading" tabindex="-1">Recorded run journal</h2>
<p><code>${escapeHtml(run.RunId)}</code></p>
<p class="muted">Read-only history. Showing ${events.length} of ${escapeHtml(run.EventCount)} events, newest first. These entries are not current status or acceptance.</p>
${events.length ? `<ol class="journal-timeline">${[...events].reverse().map(event =>
        `<li><span class="muted">${escapeHtml(event.TimeUtc)}</span> <strong>${escapeHtml(event.Kind)} / ${escapeHtml(event.Outcome)}</strong>${event.SliceId ? ` &middot; ${escapeHtml(event.SliceId)}` : ""}<p>${escapeHtml(event.Reason)}</p></li>`).join("")}</ol>` :
        '<p>No journal entries are available.</p>'}
</section>`;
}

function renderPlanDecisions(history) {
    const text = history?.Text?.replace(/^\s*# Ordinary App decision history[ \t]*\r?\n/, "");
    return `<section id="canvas-plan-decisions" class="artifact" data-artifact-panel hidden>
<h2 id="canvas-plan-decisions-heading" tabindex="-1">Plan decision history</h2>
<p class="muted">Decisions saved for this plan, not live status or approvals.</p>
${history?.Error || !text?.trim()
        ? `<p>${history?.Error ? "Decision history is unavailable." : history?.Missing
            ? `No ${escapeHtml(history.Source)} found.` : "No decisions recorded."}</p>`
        : markdownDocument(text, "canvas-plan-decisions", { decisionHistory: true }).html}
<details class="source-details"><summary>Source details</summary>
<p><code>${escapeHtml(history?.Source ?? "assets/unattended-decissions.md")}</code></p>
${history?.Error ? `<p class="observation-error">${escapeHtml(history.Error)}</p>` : ""}
</details>
</section>`;
}

function renderChecklist(plan) {
    const phases = plan.Phases ?? [];
    const completedPhases = phases.filter(phase => phase.Total > 0 && phase.Completed === phase.Total).length;
    return `<section class="canvas-section" id="canvas-checklist-details">
<h2>Checklist details</h2>
<p class="tile-source">${completedPhases} of ${phases.length} phases marked complete</p>
${plan.Progress.Total > 0 ? `<progress max="${Number(plan.Progress.Total)}" value="${Number(plan.Progress.Completed)}" aria-label="Checklist steps complete"></progress>` : ""}
<p class="muted">Checklist marks only, not accepted work.</p>
<div class="phase-list">${phases.map(phase => `<details class="phase" open><summary><span>${escapeHtml(phase.Title.replace(/^##\s+/, ""))}</span><span class="phase-count">${escapeHtml(phase.Completed)} / ${escapeHtml(phase.Total)} done</span></summary>
<ul>${(plan.Steps ?? []).filter(step => step.Phase === phase.Title).map(step => `<li><span class="step-state">${step.Status === "x" ? "Done" : step.Status === "~" ? "In progress" : "Pending"}</span> <strong>${escapeHtml(step.Id)}</strong> ${escapeHtml(step.Body)}</li>`).join("") || "<li>No steps recorded.</li>"}</ul></details>`).join("") || '<p class="muted">No structural phases recorded.</p>'}</div>
</section>`;
}

function planDocumentRecords(plan, verified) {
    const planning = plan.Planning;
    const protectedNote = verified ? "Protected criteria at the verified baseline." : "Draft / unverified criteria.";
    return [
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
            "Explanatory context, not baseline-protected promises. Current prose is not independently approved by criteria verification."],
        ["references", "References", planning?.References, "Recorded sources and supporting context, not independently verified."],
        ["capture", "Captured follow-ups", planning?.Capture,
            "Context only, not baseline-protected criteria. Pending questions, later answers and dispositions remain as recorded; this is not a live picker or approval."],
    ];
}

function questionBinding(plan, freshness, id, record) {
    if (freshness === "stale" || record?.Error || !record?.Source || !record.Text?.trim()) return null;
    const label = `${planLabel(plan)} / ${record.Source}`;
    const source = createHash("sha256").update(JSON.stringify([
        plan.Root, plan.FolderName, plan.IsArchived, id, label, record.Text,
    ])).digest("hex");
    return { source, label };
}

export function planDocumentQuestion(plan, freshness, source) {
    if (!plan) return null;
    for (const [id, title, record] of planDocumentRecords(plan)) {
        const binding = questionBinding(plan, freshness, id, record);
        if (binding?.source === source) {
            const path = record.Source === `plan.md ## ${title}` ? "plan.md" : record.Source;
            return { ...binding, filename: posix.basename(path) };
        }
    }
    return null;
}

function renderPlanDocuments(plan, freshness) {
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
    const artifacts = planDocumentRecords(plan, verified);
    const tile = (id, title, subtitle, state = "Read document") => `<button id="${id}-trigger" type="button" data-artifact-id="${id}" aria-controls="${id}" aria-pressed="false" class="artifact-tile"><strong>${escapeHtml(title)}</strong><span class="tile-source">${escapeHtml(subtitle)}</span><span class="tile-state">${escapeHtml(state)} <span aria-hidden="true">&rarr;</span></span></button>`;
    return `<div class="workspace-layout canvas-section">
<div class="plan-overview">
<section class="canvas-section" aria-labelledby="artifacts-heading">
<h2 id="artifacts-heading">Plan documents</h2>
<p class="muted">Choose a document to read beside this overview.</p>
<div class="artifact-grid plan-document-grid">
${artifacts.map(([id, title, record]) => tile(`artifact-${id}`, title, record?.Source ?? "No source recorded",
        record?.Error ? "Read error" : record?.Text != null ? "Read document" : "Not recorded")).join("")}
${tile("artifact-return", "Return to planning", "Copyable /cip references", "View references")}
${tile("canvas-execution", "Execution snapshot", "Owner-bound results, separate from checklist marks", plan.Execution?.Status ?? "No run supplied")}
</div>
</section>
<details class="canvas-section"><summary>Source and checklist details</summary>
<p><strong>${criteria}</strong></p>
<p>${escapeHtml(detail)}</p>
<p class="muted">${freshnessLabel}</p>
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
<div class="reader-toolbar"><span>Read-only viewer</span><div class="question-actions">
<button id="canvas-ask-copilot" type="button" aria-haspopup="dialog" hidden>Ask Copilot</button><button id="canvas-reader-close" type="button">Close</button>
</div></div>
${artifacts.map(([id, title, record, note]) => renderRecord(`artifact-${id}`, title, record, note,
        id === "capture" ? "No captured follow-ups found. Pending questions are unknown, not assumed resolved. Consult any follow-ups recorded in intent or decisions." :
            `No ${title.toLowerCase()} found.`, questionBinding(plan, freshness, id, record))).join("")}
${renderReturn(plan)}
${renderExecution(plan)}
</aside>
</div>
`;
}

function reviewPending(run, finding) {
    const decisions = (run.Decisions ?? []).filter(decision => decision.FindingId === finding.Id);
    return !decisions.length || decisions.at(-1).Outcome === "needs-operator";
}

function renderReviews(history, plan) {
    const runs = history?.Runs ?? [];
    const omitted = history?.OmittedCount ?? 0;
    return `<section id="canvas-review-history" class="artifact" data-artifact-panel hidden>
<h2 tabindex="-1">Reviews and decisions</h2>
<p class="muted">Repository-wide DR/CR history across linked worktrees and sessions. Recorded reasons, not private reasoning, live approvals or execution evidence. Saving history never answers a question.</p>
${history?.Error ? `<p class="observation-error">${escapeHtml(history.Error)}</p>` : ""}
${omitted > 0 ? `<p class="muted">Showing ${runs.length} of ${escapeHtml(history.TotalCount)} review records by latest file update. ${escapeHtml(omitted)} older ${omitted === 1 ? "record" : "records"} omitted; their contents were not checked.</p>` : ""}
<label for="canvas-review-kind">Review type</label>
<select id="canvas-review-kind"><option value="all">DR and CR</option><option value="dr">Design review (DR)</option><option value="cr">Code review (CR)</option></select>
<label for="canvas-review-focus">Show</label>
<select id="canvas-review-focus"><option value="all">All runs</option><option value="attention">Needs decision / unfinished runs</option></select>
<p id="canvas-review-empty"${runs.length ? " hidden" : ""}>No matching recorded reviews. Earlier chat-only runs and their decisions cannot be reconstructed from missing records.</p>
${runs.map(run => {
        const pending = (run.Findings ?? []).filter(finding => reviewPending(run, finding)).length;
        return `<details id="review-${escapeHtml(run.Id)}" class="review-run" data-review-kind="${escapeHtml(run.Kind)}" data-review-attention="${pending > 0 || run.Status !== "complete"}">
<summary><strong>${escapeHtml(run.Kind.toUpperCase())}: ${escapeHtml(run.Title)}</strong> ${overviewBadge(run.Verdict ?? run.Status)}${pending ? ` ${overviewBadge(`${pending} awaiting decision`)}` : ""}</summary>
<dl><dt>Start recorded</dt><dd>${escapeHtml(run.StartedAt)}</dd><dt>Plan</dt><dd>${escapeHtml(run.PlanId || "No plan associated")}</dd>
<dt>Scope</dt><dd>${escapeHtml(run.Scope)}</dd><dt>Reviewed source</dt><dd><code>${escapeHtml(run.Source)}</code></dd>
<dt>Session</dt><dd>${escapeHtml(run.SessionId || "Not recorded")}</dd>
${run.ReportReference ? `<dt>Report reference</dt><dd>${escapeHtml(run.ReportReference)}</dd>` : ""}</dl>
${run.Report ? `<details id="review-${escapeHtml(run.Id)}-report"><summary>Open full review report</summary><div class="markdown">${renderMarkdown(run.Report, `review-${run.Id}-report`)}</div></details>` :
            '<p class="muted">No result recorded. The review may still be running or may have been interrupted; no clean result is inferred.</p>'}
<h3>Findings and decisions</h3>
${!run.Findings?.length ? '<p class="muted">No findings recorded.</p>' : run.Findings.map((finding, index) => {
            const decisions = (run.Decisions ?? []).filter(decision => decision.FindingId === finding.Id);
            const latest = decisions.at(-1);
            return `<article class="review-finding"><h4>${escapeHtml(finding.Id)} ${overviewBadge(latest?.Outcome ?? "Not assessed")}</h4>
<div class="markdown">${renderMarkdown(finding.Text, `review-${run.Id}-finding-${index}`)}</div>
${latest ? `<p><strong>${escapeHtml(latest.Actor)}:</strong> ${escapeHtml(latest.Reason)}</p>` :
                '<p class="muted">No decision recorded. This does not imply acceptance or operator approval.</p>'}
${decisions.length ? `<details id="review-${escapeHtml(run.Id)}-decision-${index}"><summary>Decision trail (${decisions.length})</summary>${decisions.map(decision =>
                `<dl><dt>${escapeHtml(decision.RecordedAt)} — ${escapeHtml(decision.Actor)} / ${escapeHtml(decision.Outcome)}</dt>
<dd>${escapeHtml(decision.Reason)}${decision.Reference ? `<p class="muted">Reference: ${escapeHtml(decision.Reference)}</p>` : ""}</dd></dl>`).join("")}</details>` : ""}
</article>`;
        }).join("")}
</details>`;
    }).join("")}
${plan?.SavedReviews?.length || plan?.SavedReviewsError ? `<details><summary>Saved plan reports (${plan.SavedReviews?.length ?? 0})</summary>
<p class="muted">Earlier reports may not record review type or finding dispositions. No decisions are inferred.</p>
${plan.SavedReviewsError ? `<p class="observation-error">${escapeHtml(plan.SavedReviewsError)}</p>` : ""}
${(plan.SavedReviews ?? []).map((report, index) => `<details><summary>${escapeHtml(report.Source)}</summary><div class="markdown">${renderMarkdown(report.Text, `canvas-saved-review-${index}`)}</div></details>`).join("")}</details>` : ""}
${history?.Directory ? `<p class="tile-source">Saved locally: <code>${escapeHtml(history.Directory)}</code>. History is advisory; it does not restore a review's live evidence.</p>` : ""}
</section>`;
}

function renderReviewTile(history) {
    const runs = history?.Runs ?? [];
    const unresolved = runs.reduce((count, run) => count + (run.Findings ?? []).filter(finding => reviewPending(run, finding)).length, 0);
    return `<section class="canvas-section" aria-label="Reviews">
<button id="canvas-review-history-trigger" type="button" data-artifact-id="canvas-review-history" aria-controls="canvas-review-history" aria-pressed="false" class="artifact-tile">
<strong>Reviews</strong><span class="tile-source">DR / CR reports, findings and decision trails</span>
<span class="tile-state">${history?.Error ? "History unavailable" : `${runs.length} runs · ${unresolved} awaiting decision`} <span aria-hidden="true">&rarr;</span></span></button>
</section>`;
}

export function renderSelector(inventory) {
    return `<section aria-label="Plan selection">
<label for="canvas-plan-search">Find a plan</label>
<div class="plan-search-field">
<input id="canvas-plan-search" type="search" placeholder="Search by ID or name" autocomplete="off">
<button id="canvas-plan-clear" type="button" aria-label="Clear plan search" hidden>Clear</button>
</div>
<p class="muted">Choose a plan explicitly, even when only one is listed. Archived plans are historical.
No alternate folders are discovered. A recorded run requires its own explicit selection.</p>
${inventory.LinkWarning ? `<p class="observation-error" role="status">${escapeHtml(inventory.LinkWarning)}</p>` : ""}
<p role="status"><strong>${escapeHtml(inventory.Status)}</strong>: ${escapeHtml(inventory.Detail)}</p>
<label for="canvas-plan-filter">Show plans</label>
<select id="canvas-plan-filter">
<option value="active" selected>Active</option>
<option value="archived">Archived</option>
<option value="all">All</option>
</select>
<p id="canvas-filter-empty" role="status"${(inventory.Plans ?? []).some(plan => !plan.IsArchived) ? " hidden" : ""}>No plans match this search and filter.</p>
<ul id="canvas-plan-options" class="plan-options" aria-label="Matching plans">${(inventory.Plans ?? []).map(plan => {
        const id = escapeHtml(plan.PlanId);
        return `<li data-plan-state="${plan.IsArchived ? "archived" : "active"}"${plan.IsArchived ? " hidden" : ""}><button id="canvas-plan-choice-${id}" type="button" data-plan-id="${id}" data-plan-name="${escapeHtml(plan.Slug)}">${escapeHtml(planLabel(plan))}${plan.IsArchived ? " (archived)" : ""}</button></li>`;
    }).join("")}</ul>
</section>`;
}

function renderRuntimeAgents(runtime) {
    if (runtime.TaskError || !runtime.Tasks.length) {
        return `<section class="runtime-agents runtime-agents-empty overview-heading" aria-labelledby="canvas-runtime-agents-heading">
<h4 id="canvas-runtime-agents-heading">Runtime subagents</h4>
${runtime.TaskError ? '<span class="observation-error">Status unavailable</span>' :
        '<span class="tile-source">None reported</span>'}
</section>`;
    }
    const tasks = runtime.Tasks.map(task => {
        const activity = task.Activity.replace(/\s+/g, " ").trim();
        const shortActivity = activity.length > 120 ? `${activity.slice(0, 120).trimEnd()}...` : activity;
        const key = Buffer.from(task.Id).toString("base64url");
        return `<li class="runtime-agent">
<header class="overview-heading"><h5>${escapeHtml(task.Name || task.Id)}</h5>${overviewBadge(task.Status || "Status unavailable", task.Status === "running" ? "working" : "")}</header>
<p class="tile-source">Latest activity: ${escapeHtml(shortActivity || "Unavailable")}</p>
<details id="canvas-agent-details-${key}"><summary>Agent details</summary>
<dl class="work-facts">${fact("Active time", duration(task.ActiveMs))}${fact("Model", task.Model || "Unavailable")}${fact("Invocation AI credits", "Unavailable")}</dl>
${task.Activity && task.Activity !== shortActivity ? `<h6>Full reported activity</h6><p>${escapeHtml(task.Activity)}</p>` : ""}
${task.Result ? `<h6>Latest response / result</h6><pre>${escapeHtml(task.Result)}</pre>` : ""}
${task.Error ? `<h6>Error</h6><pre class="observation-error">${escapeHtml(task.Error)}</pre>` : ""}
</details></li>`;
    });
    return `<section class="runtime-agents" aria-labelledby="canvas-runtime-agents-heading">
<h4 id="canvas-runtime-agents-heading">Runtime subagents <span class="overview-count">${runtime.TaskCount}</span></h4>
<ul class="runtime-agent-list" role="list">${tasks.join("")}</ul>
${runtime.TaskCount > tasks.length ? `<p class="muted">Showing the latest ${tasks.length} runtime agents.</p>` : ""}
</section>`;
}

function overviewBadge(label, tone = "") {
    return `<span class="overview-badge${tone ? ` ${tone}` : ""}">${escapeHtml(label)}</span>`;
}

function sessionTileTitle(session) {
    const status = { busy: "Working", idle: "Idle", offline: "Offline", reconnecting: "Reconnecting" }[session.Status];
    const mode = { interactive: "Interactive", plan: "Plan", autopilot: "Autopilot" }[session.Mode];
    const metadata = [
        session.Branch ? `Branch: <code>${escapeHtml(session.Branch)}</code>` : "",
        mode ? `Mode: ${mode}` : "",
        session.BusySeconds == null ? "" : `Current busy period: ${duration(session.BusySeconds * 1000)}`,
    ].filter(Boolean);
    return `<header class="overview-heading"><h4>${escapeHtml(session.Name || "Unnamed session")}</h4>
${overviewBadge(status ?? "Status unknown", session.Status === "busy" ? "working" : "")}</header>
${session.Attention.length ? `<div class="overview-badges">${session.Attention.map(flag => overviewBadge(flag, "needs-attention")).join("")}</div>` : ""}
${metadata.length ? `<p class="tile-source overview-meta">${metadata.map(item => `<span>${item}</span>`).join("")}</p>` : ""}`;
}

const assignmentIcon = `<svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M5.5 3H4a1 1 0 0 0-1 1v9a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1V4a1 1 0 0 0-1-1h-1.5M5.5 2h5v3h-5zM5.5 8h5m-5 3h3"/></svg>`;
const reportIcon = `<svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M3 2.5h10a1.5 1.5 0 0 1 1.5 1.5v6A1.5 1.5 0 0 1 13 11.5H7l-4 3v-3A1.5 1.5 0 0 1 1.5 10V4A1.5 1.5 0 0 1 3 2.5Zm2 3.5h6M5 8.5h4"/></svg>`;

function childCanFocus(child, app) {
    return app.CanFocus && /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i.test(child.Id);
}

function renderAttention(plan, freshness, app) {
    const live = !app || app.Unavailable ? [] :
        [app.Current, ...app.Descendants].filter(session => session?.Attention?.length);
    const steps = plan?.Steps ?? [];
    const next = steps.find(step => step.Status !== "x");
    const checked = new Set(steps.filter(step => step.Status === "x").map(step => step.Id));
    const human = freshness !== "stale" && !plan?.IsArchived && plan?.Baseline?.Status === "ready" &&
        next?.Role === "human" && (next.After ?? []).every(id => checked.has(id)) ? next : null;
    if (!live.length && !human) return "";
    const humanTitle = human?.Body?.replace(/\s+`[SML]`\s*$/, "")
        .replace(/\s+@human\s*$/, "")
        .replace(/\s+\[after:[^\]]+\]\s*$/, "")
        .replace(/\s+\((?:REQ|RISK)-\d+(?:,\s*(?:REQ|RISK)-\d+)*\)\s*$/, "");
    return `<section id="canvas-needs-attention" class="canvas-section" aria-labelledby="canvas-attention-heading">
<h2 id="canvas-attention-heading">Needs attention</h2>
<ul class="attention-list" role="list">
${live.map(session => `<li><div><strong>${escapeHtml(session.Name || "Current session")}</strong>
<p class="attention-kind">${escapeHtml(session.Attention.join(" · "))}</p></div>
${childCanFocus(session, app) ? `<button type="button" data-session-focus="${escapeHtml(session.Id)}"
aria-label="Open session: ${escapeHtml(session.Name || "Unnamed session")}">Open session</button>` : ""}</li>`).join("")}
${human ? `<li><div><strong>${escapeHtml(humanTitle || `Step ${human.Id}`)}</strong>
<p class="attention-kind">Human checklist step &middot; ${escapeHtml(human.Id)}</p></div>
<button id="canvas-view-human-step" type="button" data-artifact-id="artifact-plan" aria-controls="artifact-plan" aria-pressed="false">View plan</button></li>` : ""}
</ul>
</section>`;
}

function renderSessionOverview(overview) {
    if (!overview) return "";
    const { App: app, Runtime: runtime } = overview;
    const descendants = app.Descendants ?? [];
    const tree = [];
    let depth = 0;
    for (const child of descendants) {
        // The preordered rows descend one level at a time; ascend by closing the intervening lists.
        if (child.Depth > depth) tree.push('<ul class="artifact-grid session-tree" role="list">');
        else tree.push("</li>", "</ul></li>".repeat(depth - child.Depth));
        const focus = childCanFocus(child, app)
            ? `<button type="button" class="session-focus" data-session-focus="${escapeHtml(child.Id)}" aria-label="Open session: ${escapeHtml(child.Name || "Unnamed session")}">Open session <span aria-hidden="true">&rarr;</span></button>`
            : "";
        const progress = overview.ChildProgress?.get(child.Id);
        const assignment = progress?.assignment ? `<p class="child-assignment">${assignmentIcon}<span><span class="child-field-label">Assigned: </span>${escapeHtml(progress.assignment)}</span></p>` : "";
        const report = progress?.report;
        const update = report ? `<p class="child-report">${reportIcon}<span><span class="child-field-label">Latest reported update: </span>${escapeHtml(report.text)}<br>
<time class="tile-source child-report-time" datetime="${escapeHtml(report.reportedAt)}">${escapeHtml(report.reportedAt.replace("T", " ").slice(0, 19))} UTC</time></span></p>` : "";
        tree.push(`<li><article class="overview-card">${sessionTileTitle(child)}${assignment}${update}${focus}</article>`);
        depth = child.Depth;
    }
    if (depth) tree.push("</li></ul>".repeat(depth));
    return `<section id="canvas-session-overview" class="canvas-section" aria-labelledby="canvas-session-overview-heading">
<h2 id="canvas-session-overview-heading">Sessions</h2>
${app.ObservedAt ? `<time id="canvas-app-observed" datetime="${escapeHtml(app.ObservedAt)}" hidden></time>` : ""}
<p id="canvas-session-status-stale" class="observation-error" role="status" hidden>Session and agent observations are stale / unverified.</p>
<div id="canvas-session-status-data">
<article class="overview-card" aria-labelledby="canvas-current-session-heading">
<h3 id="canvas-current-session-heading">Current session</h3>
${app.Unavailable ? `<p class="observation-error" role="status">${escapeHtml(app.Unavailable)}</p>` : sessionTileTitle(app.Current)}
<p class="tile-source">Viewing-session credits: <strong>${escapeHtml(creditsLabel(runtime.Credits))}</strong></p>
<details id="canvas-session-details"><summary>Viewing session details</summary>
<p class="muted">Session ${escapeHtml(runtime.SessionId)}. Credits cover this conversation, including runtime subagents, not the current plan or separate App child sessions. Per-invocation credits are unavailable.</p>
<p class="muted">Runtime activity: ${escapeHtml(runtime.Status)}. Observed ${escapeHtml(runtime.ObservedAt)}.</p>
${[runtime.CreditError, runtime.ActivityError, runtime.TaskError].filter(Boolean).map(error =>
        `<p class="observation-error">${escapeHtml(error)}</p>`).join("")}
<h4>Credits by configured agent</h4>
${runtime.AgentUsage.length ? `<p class="muted">Across invocations in this session, already included in the total. Not App child sessions or individual invocations.</p>
<dl class="work-facts">${runtime.AgentUsage.map(group => fact(group.Name,
        `${creditsLabel(group.Credits)}${Number.isInteger(group.Invocations) ? ` across ${group.Invocations} invocations` : ""}`)).join("")}</dl>` :
        `<p class="muted">${runtime.CreditError ? "Configured-agent usage unavailable." : "No configured-agent usage reported."}</p>`}
</details>
${renderRuntimeAgents(runtime)}
</article>
${app.Unavailable ? "" : `<details id="canvas-coordinated-sessions" open>
<summary><h3>Coordinated sessions <span class="overview-count">${descendants.length}</span></h3></summary>
${tree.length ? tree.join("") : '<p class="overview-card tile-source">No visible coordinated sessions.</p>'}
<p class="tile-source">Idle does not mean work is done.</p>
</details>`}
</div>
</section>`;
}

function renderPlanIdentity(plan, freshness) {
    const identity = planLabel(plan);
    const heading = plan.Planning?.Plan?.Text?.match(/^#\s+([^\r\n]+)/)?.[1];
    const title = heading?.startsWith(plan.PlanId + ": ") ? heading.slice(plan.PlanId.length + 2) : identity;
    return `<h2 id="canvas-plan-title" data-title="${escapeHtml(title)}" tabindex="-1">${escapeHtml(identity)}</h2>
<span id="canvas-plan-summary-data" hidden>${escapeHtml(plan.PlanId)} &middot; ${escapeHtml(plan.Progress.Completed)} of ${escapeHtml(plan.Progress.Total)} checklist steps marked${freshness === "stale" ? " (stale)" : ""}${plan.IsArchived ? " &middot; Archived" : ""}</span>`;
}

export function renderView(plan, freshness, inventory, overview) {
    const selector = inventory ? renderSelector(inventory) : "";
    const failed = inventory && (inventory.LinkWarning || !["ready", "empty"].includes(inventory.Status));
    const reviews = plan?.Reviews ?? inventory?.Reviews;
    const tabs = [
        ...(plan ? [["checklist", "Checklist", renderChecklist(plan)]] : []),
        ...(overview ? [["sessions", "Sessions", renderSessionOverview(overview)]] : []),
        ...(plan ? [["documents", "Plan docs", renderPlanDocuments(plan, freshness)]] : []),
        ["history", "History", `${plan ? renderHistory(plan) + renderActivity(plan) : "<h2>History</h2>"}${renderReviewTile(reviews)}`],
    ];
    return `${selector ? `<details class="plan-picker"${failed ? " open" : ""}><summary id="canvas-plan-picker-summary">${plan ? "Change plan" : "Choose a plan"}</summary>${selector}</details>` : ""}${plan ? renderPlanIdentity(plan, freshness) : ""}${renderAttention(plan, freshness, overview?.App)}
<div class="canvas-tablist" role="tablist" aria-label="Planning and execution views">
${tabs.map(([id, label], index) => `<button type="button" role="tab" data-canvas-tab id="canvas-tab-${id}" aria-controls="canvas-panel-${id}" aria-selected="${index === 0}" tabindex="${index === 0 ? 0 : -1}">${label}</button>`).join("\n")}
</div>
${tabs.map(([id, , content], index) => `<div role="tabpanel" id="canvas-panel-${id}" aria-labelledby="canvas-tab-${id}" tabindex="0"${index > 0 ? " hidden" : ""}>${content}</div>`).join("\n")}
<dialog id="canvas-history-drawer" class="history-drawer" aria-label="Review and plan history">
<div class="reader-toolbar"><span>Read-only history</span><button id="canvas-history-close" type="button">Close</button></div>
${renderReviews(reviews, plan)}
${renderRunJournal(plan?.Run)}
${renderPlanDecisions(plan?.AppDecisionHistory)}
</dialog>`;
}

export function renderPlan(plan, freshness, inventory, overview) {
    const label = plan ? escapeHtml(planLabel(plan)) : "Planning and execution";
    return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${label}</title>
<style>
:root {
    --status-bar-color: var(--background-color-default, #ffffff);
    --canvas-divider: color-mix(in srgb, var(--border-color-default, #d1d9e0) 70%, transparent);
}
body {
    margin: 0; padding: 24px; background: var(--background-color-default, #ffffff);
    color: var(--text-color-default, #1f2328);
    font-family: var(--font-sans, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif);
    font-size: var(--text-body-medium, 14px); line-height: 1.6;
}
main { max-width: 1240px; margin-inline: auto; overflow-wrap: anywhere; }
[hidden] { display: none !important; }
.cockpit-header {
    position: sticky; top: 0; z-index: 3; margin: -24px -24px 20px; padding: 14px 24px;
    background: var(--background-color-default, #ffffff); border-bottom: 1px solid var(--border-color-default, #d1d9e0);
    display: grid; grid-template-columns: minmax(0, 1fr) auto; align-items: start; gap: 8px 20px;
}
.cockpit-header h1 { margin: 0; font-size: 20px; }
.cockpit-header p { margin: 2px 0 0; }
.cockpit-header p:empty { display: none; }
.cockpit-heading { min-width: 0; }
.cockpit-actions { grid-column: 1 / -1; display: flex; flex-wrap: wrap; gap: 6px; align-items: start; }
.canvas-zoom { display: flex; align-items: center; gap: 4px; zoom: .75; }
.canvas-zoom button { padding: 3px 8px; line-height: 24px; }
.canvas-zoom svg { width: 1em; height: 1em; vertical-align: middle; fill: none; stroke: currentColor; stroke-width: 1.5; }
.canvas-zoom output { min-width: 4ch; text-align: center; font-variant-numeric: tabular-nums; }
.cockpit-actions details { position: relative; margin: 0; }
.cockpit-actions details > summary, .cockpit-actions > button {
    padding: 3px 10px; line-height: 24px; white-space: nowrap;
}
#canvas-refresh { display: inline-flex; align-items: center; gap: .35em; }
.cockpit-actions details > section {
    position: absolute; z-index: 1; inset-block-start: calc(100% + 6px); inset-inline-end: 0;
    box-sizing: border-box; inline-size: min(24rem, calc(100vw - 32px)); max-block-size: 66dvh;
    overflow-y: auto; padding: 0 12px 12px; border: 1px solid var(--border-color-default, #d1d9e0);
    border-radius: 6px; background: var(--background-color-default, #ffffff);
}
.cockpit-actions #canvas-last-checked { flex-basis: 100%; }
.cockpit-actions details:has(#canvas-refresh-interval) { border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; }
.cockpit-header #canvas-refresh-status { grid-column: 1 / -1; }
#canvas-refresh-status[data-loading="true"]::before {
    content: ""; display: inline-block; width: .85em; height: .85em; margin-right: .5rem;
    border: 2px solid var(--border-color-default, #d1d9e0);
    border-top-color: var(--color-focus-outline, #0969da); border-radius: 50%; vertical-align: -.1em;
    animation: canvas-spin .8s linear infinite;
}
@keyframes canvas-spin { to { transform: rotate(360deg); } }
@media (prefers-reduced-motion: reduce) { #canvas-refresh-status[data-loading="true"]::before { animation: none; } }
.canvas-tablist { display: flex; flex-wrap: wrap; gap: 2px; border-block-end: 1px solid var(--border-color-default, #d1d9e0);
    margin-block: 16px; }
.canvas-tablist > button { padding: 8px 12px; margin-block-end: -1px; border: 0; border-block-end: 3px solid transparent;
    border-radius: 0; background: transparent; cursor: pointer; }
.canvas-tablist > button:hover { background: var(--true-color-blue-muted, #ddf4ff); }
.canvas-tablist > button[aria-selected="true"] { border-block-end-color: var(--color-focus-outline, #0969da); font-weight: 600; }
[role="tabpanel"] > .canvas-section + .canvas-section,
.plan-overview > .canvas-section + .canvas-section {
    margin-block-start: 16px; padding-block-start: 16px; border-block-start: 1px solid var(--canvas-divider);
}
.canvas-section > h2 { margin-block-start: 0; }
.attention-list { list-style: none; padding: 0; margin: 0; border-top: 1px solid var(--border-color-default, #d1d9e0); }
.attention-list > li {
    display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 8px 16px;
    padding-block: 8px; border-bottom: 1px solid var(--border-color-default, #d1d9e0);
}
.attention-kind { color: var(--true-color-red, #b42318); margin: 2px 0 0; font-size: 12px; }
#canvas-session-status-data { display: grid; gap: 16px; }
#canvas-session-status-data h3 { margin: 0 0 8px; font-size: 15px; }
#canvas-coordinated-sessions { border-block-start: 1px solid var(--canvas-divider); }
#canvas-coordinated-sessions > summary h3 { display: inline; }
.overview-card { min-width: 0; margin: 0; }
.overview-card > :last-child { margin-block-end: 0; }
.overview-card details > summary { color: var(--text-color-muted, #59636e); }
.overview-heading, .overview-badges, .overview-meta { display: flex; flex-wrap: wrap; gap: 4px 8px; align-items: baseline; }
.overview-heading { justify-content: space-between; }
.overview-heading h4 { margin: 0; font-size: 16px; }
.overview-badges { margin-block-start: 6px; }
.overview-meta { column-gap: 12px; }
.overview-badge, .overview-count {
    display: inline-block; padding: 0 8px; border: 1px solid var(--border-color-default, #d1d9e0);
    border-radius: 12px; font-size: 12px; font-weight: normal;
}
.overview-count { margin-inline-start: 4px; color: var(--text-color-muted, #59636e); }
.overview-badge.working { background: var(--true-color-blue-muted, #ddf4ff); color: var(--text-color-default, #1f2328); }
.overview-badge.needs-attention { background: var(--true-color-red-muted, #ffebe9); color: var(--text-color-default, #1f2328); }
.runtime-agents { margin-block-start: 10px; padding-block-start: 12px; border-block-start: 1px solid var(--border-color-default, #d1d9e0); }
.runtime-agents h4, .runtime-agent h5 { margin: 0; font-size: 14px; }
.runtime-agent-list { margin: 4px 0 0; padding: 0; list-style: none; }
.runtime-agent { padding-block-start: 8px; }
.runtime-agent + .runtime-agent { margin-block-start: 8px; border-block-start: 1px solid var(--border-color-default, #d1d9e0); }
.runtime-agent details h6 { margin: 12px 0 4px; font-size: 13px; }
.session-tree { list-style: none; padding: 0; margin: 0; }
.session-tree > li { min-width: 0; }
.session-tree .overview-card { position: relative; }
.session-focus { padding: 4px 0 0; border: 0; background: transparent; color: var(--text-color-muted, #59636e); font-size: 12px; cursor: pointer; }
.session-focus::after { content: ""; position: absolute; inset: 0; border-radius: 6px; }
.session-tree .overview-card:has(.session-focus:hover) { border-color: var(--text-color-default, #1f2328); }
.session-focus:focus-visible::after { outline: 2px solid var(--color-focus-outline, #0969da); outline-offset: 2px; }
.child-assignment, .child-report { display: grid; grid-template-columns: 16px minmax(0, 1fr); align-items: start; gap: 8px; font-size: 13px; }
.child-assignment svg, .child-report svg { width: 16px; height: 16px; margin-block-start: 2px; color: var(--text-color-muted, #59636e); fill: none; stroke: currentColor; stroke-width: 1.25; stroke-linecap: round; stroke-linejoin: round; }
.child-field-label { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
.child-report { padding-block-start: 8px; border-block-start: 1px solid var(--border-color-default, #d1d9e0); }
.child-report-time { font-variant-numeric: tabular-nums; }
.session-tree > li:has(> .session-tree) { grid-column: 1 / -1; }
.session-tree .session-tree { margin-block-start: 8px; padding-inline-start: 12px; border-inline-start: 1px solid var(--border-color-default, #d1d9e0); }
.session-tree .session-tree .session-tree .session-tree { padding-inline-start: 0; border-inline-start: 0; }
#canvas-plan-title { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
.workspace-layout { display: grid; grid-template-columns: minmax(0, 1fr); gap: 32px; align-items: start; }
.workspace-layout:has(.document-reader:not([hidden])) { grid-template-columns: minmax(260px, 0.8fr) minmax(0, 1.6fr); }
.plan-overview { min-width: 0; }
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
.decision-entry { margin-block: 12px; padding: 12px 16px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; }
.decision-entry h3 { margin: 0; font-size: 15px; }
.decision-entry h3 > span { margin-inline-start: 4px; font-weight: normal; }
.decision-entry > p { margin-block: 8px 0; }
.decision-entry dl { display: block; margin-block: 4px 8px; }
.decision-entry dt { margin-block-start: 8px; font-size: 12px; }
.decision-entry dd { white-space: pre-wrap; }
.history-tools, .history-run { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 16px; }
.history-run label { margin: 0; }
.history-run select { max-inline-size: 100%; }
.history-link[aria-pressed="true"], .attention-list button[aria-pressed="true"] { border-color: var(--color-focus-outline, #0969da); }
progress { display: block; width: 100%; height: 6px; margin-block: 16px 8px; accent-color: var(--text-color-default, #1f2328); }
.phase { border-bottom: 1px solid var(--border-color-default, #d1d9e0); }
.phase summary { padding-block: 12px; }
.phase-count { color: var(--text-color-muted, #59636e); white-space: nowrap; margin-left: 8px; font-size: 0.9em; }
.phase ul { list-style: none; padding-left: 0; }
.phase li { margin-block: 12px; }
.step-state { display: inline-block; min-width: 5em; color: var(--text-color-muted, #59636e); font-size: 0.9em; }
.artifact-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 180px), 1fr)); gap: 12px; }
.plan-document-grid { grid-template-columns: repeat(auto-fit, minmax(min(100%, 144px), 1fr)); }
.artifact-tile, .overview-card { padding: 16px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; }
.artifact-tile { display: flex; flex-direction: column; align-items: start; gap: 8px; text-align: left; min-height: 118.8px; cursor: pointer; }
.artifact-tile strong { font-size: 16px; }
.review-run { border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; padding: 12px; margin-block: 12px; }
.review-run > summary { cursor: pointer; }
.review-finding { border-top: 1px solid var(--border-color-default, #d1d9e0); margin-top: 16px; padding-top: 8px; }
.tile-source { color: var(--text-color-muted, #59636e); font-size: 12px; overflow-wrap: anywhere; }
.tile-state { margin-top: auto; font-size: 12px; }
.tile-state > span { margin-left: 4px; }
.artifact-tile:hover { border-color: var(--text-color-default, #1f2328); }
.artifact-tile[aria-pressed="true"] { border-color: var(--color-focus-outline, #0969da); background: var(--true-color-blue-muted, #ddf4ff); }
.document-reader { position: sticky; top: 16px; max-height: calc(100vh - 32px); overflow-y: auto; min-width: 0; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 8px; }
.history-drawer {
    position: fixed; inset-block: 0; inset-inline: auto 0; margin: 0; box-sizing: border-box;
    inline-size: 80%; block-size: 100%; max-inline-size: none; max-block-size: none;
    padding: 0; overflow-y: auto; overscroll-behavior: contain;
    border: 0; border-inline-start: 1px solid var(--border-color-default, #d1d9e0);
    background: var(--background-color-default, #ffffff); color: inherit;
}
.history-drawer::backdrop { background: rgb(0 0 0 / 35%); }
.reader-toolbar { position: sticky; top: 0; display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 12px 20px; border-bottom: 1px solid var(--border-color-default, #d1d9e0); background: var(--background-color-default, #ffffff); z-index: 1; font-size: 12px; }
.reader-toolbar button { cursor: pointer; white-space: nowrap; }
.question-actions { display: flex; flex-wrap: wrap; gap: 8px; }
#canvas-question-menu { position: fixed; z-index: 5; inline-size: max-content; max-inline-size: calc(100vw - 8px); overflow-wrap: anywhere; }
#canvas-question-dialog { box-sizing: border-box; inline-size: min(36rem, calc(100% - 32px)); max-block-size: 85vh; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 8px; background: var(--background-color-default, #ffffff); color: inherit; }
#canvas-question-dialog::backdrop { background: rgb(0 0 0 / 35%); }
#canvas-question-dialog blockquote { margin: 8px 0 16px; padding-inline-start: 12px; border-inline-start: 2px solid var(--canvas-divider); white-space: pre-wrap; max-block-size: 10rem; overflow: auto; }
#canvas-question-dialog textarea { display: block; box-sizing: border-box; width: 100%; margin: 4px 0 12px; font: inherit; color: inherit; background: inherit; resize: vertical; }
#canvas-question-dialog .question-actions { justify-content: flex-end; }
#canvas-question-send { --question-send-bg: #1f883d; display: inline-flex; align-items: center; gap: 8px;
    color: #fff; background: var(--question-send-bg); border-color: rgb(255 255 255 / 16%); }
:root:is([data-theme-tone="dark"], [data-color-mode="dark"]:not([data-theme-tone])) #canvas-question-send { --question-send-bg: #238636; }
#canvas-question-send:hover:not(:disabled) { background: color-mix(in srgb, var(--question-send-bg) 90%, #000); }
#canvas-question-send:disabled { cursor: not-allowed; }
.question-shortcut { display: inline-flex; gap: 3px; }
.question-shortcut kbd { display: grid; place-items: center; min-inline-size: 1.2rem; min-block-size: 1.1rem;
    padding-inline: 3px; border: 1px solid rgb(255 255 255 / 32%); border-radius: 4px;
    background: rgb(0 0 0 / 15%); font: inherit; font-size: .8em; line-height: 1; }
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
.canvas-footer { border-block-start: 1px solid var(--border-color-default, #d1d9e0); margin-block-start: 24px; padding-block-start: 12px; }
.markdown h3 { font-size: 1.25em; margin: 24px 0 8px; }
.markdown h4, .markdown h5, .markdown h6 { font-size: 1em; margin: 20px 0 8px; }
.markdown ul, .markdown ol { padding-left: 24px; }
.markdown li { margin-block: 6px; }
.markdown .markdown-table-rows { margin-block: 16px; padding-inline-start: 20px; overflow-wrap: anywhere; }
.markdown-table-rows > li { margin: 0; padding-block: 8px; }
.markdown-table-rows > li + li { border-block-start: 1px solid var(--canvas-divider); }
.markdown-table-rows dl { display: block; margin: 0; }
.markdown-table-rows dl > div + div { margin-block-start: 4px; }
.markdown-table-rows dt, .markdown-table-rows dd { display: inline; margin: 0; }
.markdown-table-rows dt { color: inherit; font-weight: 600; }
.markdown table { display: block; max-width: 100%; overflow-x: auto; border-collapse: collapse; margin-block: 16px; }
.markdown th, .markdown td { min-width: 16ch; padding: 8px 12px; border: 1px solid var(--border-color-default, #d1d9e0); text-align: left; vertical-align: top; overflow-wrap: normal; }
.markdown th:first-child, .markdown td:first-child { min-width: 6ch; }
.markdown pre { padding: 12px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; margin-block: 16px; }
.mermaid-diagram { margin: 16px 0; }
.mermaid-diagram img {
    display: block; box-sizing: border-box; max-width: 100%; height: auto; margin: 0 auto 8px;
    padding: 8px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px;
}
.mermaid-diagram .mermaid-light { background: #fff; }
.mermaid-diagram .mermaid-dark { display: none; background: var(--background-color-default, #161b22); }
:root:is([data-theme-tone="dark"], [data-color-mode="dark"]:not([data-theme-tone])) .mermaid-light { display: none; }
:root:is([data-theme-tone="dark"], [data-color-mode="dark"]:not([data-theme-tone])) .mermaid-dark { display: block; }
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
.plan-search-field { display: flex; gap: 6px; }
#canvas-plan-search { min-width: 0; }
#canvas-plan-search::-webkit-search-cancel-button { display: none; }
.plan-picker { margin-block: 16px; border: 1px solid var(--border-color-default, #d1d9e0); border-radius: 6px; }
.plan-picker > summary { padding: 8px 12px; }
.plan-picker > section { padding: 0 12px 12px; }
.plan-options { max-height: 18rem; overflow-y: auto; margin-bottom: 0; padding: 0; list-style: none; }
.plan-options button { width: 100%; }
button:disabled { opacity: 0.6; }
button[data-plan-id] { margin-block: 4px; text-align: start; overflow-wrap: anywhere; max-width: 100%; }
summary { cursor: pointer; padding-block: 8px; }
textarea:focus-visible, summary:focus-visible, button:focus-visible, select:focus-visible, input:focus-visible, a:focus-visible, table:focus-visible, [role="tabpanel"]:focus-visible { outline: 2px solid var(--color-focus-outline, #0969da); outline-offset: 2px; }
.plan-options button:focus-visible { outline-offset: -2px; }
@media (max-width: 520px) {
    .history-drawer { inline-size: calc(100% - 24px); }
    .cockpit-actions details { position: static; }
    .cockpit-actions details > section { inset-inline: 16px; inline-size: auto; }
}
@media (max-width: 760px) {
    .work-facts { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .worker-heading { display: block; }
    .workspace-layout:has(.document-reader:not([hidden])) { grid-template-columns: minmax(0, 1fr); gap: 24px; }
    .document-reader { position: relative; top: 0; max-height: 80vh; grid-row: 1; }
    .artifact { padding: 16px; }
}
@media (max-width: 420px) {
    body { padding: 16px; }
    .cockpit-header { margin: -16px -16px 16px; padding-inline: 16px; }
    dl { grid-template-columns: 1fr; gap: 2px; }
    dd { margin-bottom: 10px; }
}
</style>
</head>
<body>
<main id="canvas-main">
<header class="cockpit-header">
<div class="cockpit-heading"><h1 tabindex="-1">${label}</h1><p id="canvas-plan-summary" class="tile-source"></p></div>
<div class="canvas-zoom" role="group" aria-label="Content zoom">
<button id="canvas-zoom-out" type="button" aria-label="Zoom out" title="Zoom out"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M3 8h10"/></svg></button>
<output id="canvas-zoom-level" aria-label="Zoom level">100%</output>
<button id="canvas-zoom-in" type="button" aria-label="Zoom in" title="Zoom in"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M3 8h10M8 3v10"/></svg></button>
<button id="canvas-zoom-reset" type="button">Reset</button>
</div>
<div class="cockpit-actions"><div id="canvas-plan-control"></div>
<button id="canvas-refresh" type="button">
<svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M13.5 2.5v4h-4M13.3 6.5a5.5 5.5 0 1 0-.4 4.5"/></svg>
Refresh</button>
<details id="canvas-refresh-settings"><summary>Refresh settings</summary><section aria-label="Refresh settings">
<label title="Re-read at the selected interval while this page is visible. No overlapping reads."><input id="canvas-auto-refresh" type="checkbox" role="switch" checked> Auto-refresh</label>
<select id="canvas-refresh-interval" aria-label="Auto-refresh interval"><option value="1" selected>1 minute</option><option value="2">2 minutes</option><option value="5">5 minutes</option><option value="10">10 minutes</option></select>
</section></details>
<p id="canvas-last-checked" class="tile-source"></p></div>
<p id="canvas-refresh-status" role="status" class="muted"></p>
<p id="canvas-question-feedback" role="status" class="muted"></p>
</header>
<div id="canvas-snapshot">${renderView(plan, freshness, inventory, overview)}</div>
<footer class="canvas-footer tile-source" aria-label="Canvas auto-open settings">
<strong>Auto-open this canvas</strong>
<p>Disable: <code>/skalary-config disable planning canvas auto-open</code><br>
Enable: <code>/skalary-config enable planning canvas auto-open</code></p>
</footer>
<dialog id="canvas-question-dialog" aria-labelledby="canvas-question-title">
<h2 id="canvas-question-title">Ask Copilot</h2>
<p class="document-source">Source: <code id="canvas-question-source"></code></p>
<blockquote id="canvas-question-quote" tabindex="0"></blockquote>
<label for="canvas-question-input">Question for this conversation</label>
<textarea id="canvas-question-input" rows="3" maxlength="${maxDocumentQuestion}"></textarea>
<div class="question-actions">
<button id="canvas-question-cancel" type="button">Cancel</button>
<button id="canvas-question-send" type="button" aria-keyshortcuts="Control+Enter">Send
<span class="question-shortcut" aria-hidden="true"><kbd>Ctrl</kbd><kbd>&#8629;</kbd></span></button>
</div>
<p id="canvas-question-status" role="status" class="muted"></p>
</dialog>
</main>
<button id="canvas-question-menu" type="button" aria-haspopup="dialog" hidden>Ask Copilot</button>
<script>${refreshScript}</script>
</body>
</html>`;
}
