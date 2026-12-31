"use strict";

const content = document.querySelector("#content");
const status = document.querySelector("#status");
const scope = document.querySelector("#scope");
const tabs = document.querySelectorAll("[data-view]");
const refresh = document.querySelector("#refresh");
const openEditor = document.querySelector("#open-editor");
const questionDialog = document.querySelector("#wiki-question");
const questionInput = document.querySelector("#wiki-question-input");
const questionSource = document.querySelector("#wiki-question-source");
const questionQuote = document.querySelector("#wiki-question-quote");
const questionStatus = document.querySelector("#wiki-question-status");
const questionSend = document.querySelector("#wiki-question-send");
const questionRefresh = document.querySelector("#wiki-question-refresh");
const questionCancel = document.querySelector("#wiki-question-cancel");
const questionMenu = document.querySelector("#wiki-question-menu");
const maxQuestion = 1000;
const maxQuote = 4000;
let view = "browse";
let topicId, noteId, vaultKey;
let openQuestionSource, questionPreview, questionDraft;
let questionSending = false;
let menuSelection = null;
let topicQuery = "";
const expandedTopics = new Set();
let week = false;
let busy = false;
let zoomPercent = 100;

function setZoom(percent) {
    zoomPercent = Math.min(200, Math.max(50, percent));
    content.style.zoom = zoomPercent + "%";
    document.querySelector("#zoom-out").disabled = zoomPercent === 50;
    document.querySelector("#zoom-in").disabled = zoomPercent === 200;
    document.querySelector("#zoom-reset").disabled = zoomPercent === 100;
    document.querySelector("#zoom-level").textContent = zoomPercent + "%";
}

document.querySelector("#zoom-out").addEventListener("click", () => setZoom(zoomPercent - 10));
document.querySelector("#zoom-in").addEventListener("click", () => setZoom(zoomPercent + 10));
document.querySelector("#zoom-reset").addEventListener("click", () => setZoom(100));
setZoom(100);

function node(parent, tag, text, className) {
    const element = document.createElement(tag);
    if (text !== undefined) element.textContent = text;
    if (className) element.className = className;
    parent.append(element);
    return element;
}

function button(parent, label, action) {
    const element = node(parent, "button", label);
    element.type = "button";
    element.addEventListener("click", action);
    return element;
}

function decorativeIcon(pathData) {
    const svg = "http://www.w3.org/2000/svg";
    const icon = document.createElementNS(svg, "svg");
    icon.setAttribute("viewBox", "0 0 16 16");
    icon.setAttribute("aria-hidden", "true");
    icon.setAttribute("focusable", "false");
    const path = document.createElementNS(svg, "path");
    path.setAttribute("d", pathData);
    icon.append(path);
    return icon;
}

async function request(input) {
    const response = await fetch("request", {
        method: "POST", headers: { "Content-Type": "application/json", "X-Skalary-Wiki": "1" },
        body: JSON.stringify(input),
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error || "The local wiki request did not complete.");
    return result;
}

function updateQuestionAvailability() {
    if (!questionDraft) return;
    if (!busy && questionDraft.source !== openQuestionSource?.source) questionDraft.stale = true;
    questionSend.disabled = questionRefresh.disabled = busy || questionSending || questionDraft.stale || questionDraft.attempted;
    if (questionDraft.stale && !questionDraft.attempted) {
        questionStatus.textContent = "This selection is no longer current. Cancel and select the passage again.";
    }
}

function canComposeQuestion(preview) {
    return !busy && !questionDraft && openQuestionSource && preview === questionPreview && preview.isConnected && !preview.hidden;
}
function openQuestion(quote) {
    questionDraft = { source: openQuestionSource.source, quote, attempt: crypto.randomUUID() };
    questionSource.textContent = openQuestionSource.label;
    questionQuote.textContent = quote;
    questionInput.value = "";
    questionStatus.textContent = "";
    status.textContent = "";
    updateQuestionAvailability();
    questionDialog.showModal();
    questionInput.focus();
}
function dismissQuestionMenu(restoreFocus = false) {
    if (!menuSelection) return false;
    const { preview } = menuSelection;
    menuSelection = null;
    questionMenu.hidden = true;
    if (restoreFocus && preview === questionPreview && preview.isConnected) preview.focus({ preventScroll: true });
    return true;
}
function showQuestionMenu(body, event, pointer) {
    dismissQuestionMenu();
    if (event.defaultPrevented || !canComposeQuestion(body)) return;
    const selection = window.getSelection();
    const range = selection?.rangeCount === 1 && selection.getRangeAt(0);
    if (!range || !body.contains(range.startContainer) || !body.contains(range.endContainer)) return;
    const quote = selection.toString();
    if (!quote.trim() || quote.length > maxQuote) return;
    const rects = Array.from(range.getClientRects());
    const anchor = pointer
        ? rects.find(rect => event.clientX >= rect.left && event.clientX <= rect.right &&
            event.clientY >= rect.top && event.clientY <= rect.bottom)
        : rects[0];
    if (!anchor) return;

    event.preventDefault();
    menuSelection = { preview: body, quote, source: openQuestionSource.source };
    questionMenu.hidden = false;
    const { width, height } = questionMenu.getBoundingClientRect();
    const viewport = document.documentElement;
    const x = pointer ? event.clientX : anchor.left;
    const y = pointer ? event.clientY : anchor.bottom;
    questionMenu.style.left = Math.max(4, Math.min(x + 4, viewport.clientWidth - width - 4)) + "px";
    questionMenu.style.top = Math.max(4, Math.min(y + 4, viewport.clientHeight - height - 4)) + "px";
    questionMenu.focus({ preventScroll: true });
}
function addQuestionMenus(preview, source) {
    questionPreview = preview;
    for (const body of [preview, source]) {
        body.tabIndex = 0;
        body.addEventListener("contextmenu", event => {
            if (event.button === 2) showQuestionMenu(body, event, true);
        });
        body.addEventListener("keydown", event => {
            if (event.key === "ContextMenu" || (event.key === "F10" && event.shiftKey)) {
                showQuestionMenu(body, event, false);
            }
        });
    }
}

questionMenu.addEventListener("click", () => {
    const selection = menuSelection;
    dismissQuestionMenu();
    if (selection && canComposeQuestion(selection.preview) && selection.source === openQuestionSource.source) {
        openQuestion(selection.quote);
    }
});
document.addEventListener("keydown", event => {
    if (event.key === "Escape" && dismissQuestionMenu(true)) event.preventDefault();
});
document.addEventListener("pointerdown", event => {
    if (!questionMenu.contains(event.target)) dismissQuestionMenu();
});
document.addEventListener("scroll", () => dismissQuestionMenu(), true);
window.addEventListener("resize", () => dismissQuestionMenu());

function closeQuestion() {
    if (questionSending) return;
    questionDraft = null;
    questionInput.value = questionSource.textContent = questionQuote.textContent = "";
    questionDialog.close();
    if (busy) return;
    (questionPreview?.isConnected ? questionPreview : refresh).focus({ preventScroll: true });
}

async function sendQuestion() {
    if (!questionDraft || questionSend.disabled) return;
    const question = questionInput.value.trim();
    if (!question || question.length > maxQuestion) {
        questionStatus.textContent = `Enter a question of 1 to ${maxQuestion} characters.`;
        questionInput.focus();
        return;
    }
    const { source, quote, attempt } = questionDraft;
    questionDraft.attempted = questionSending = questionInput.readOnly = questionCancel.disabled = true;
    questionSend.dataset.saving = "true";
    updateQuestionAvailability();
    questionStatus.textContent = "Queuing question in this conversation...";
    try {
        const response = await fetch("question", {
            method: "POST", mode: "same-origin", credentials: "omit", redirect: "error",
            headers: { "Content-Type": "application/json", "X-Skalary-Wiki": "1" },
            body: JSON.stringify({ source, quote, question, attempt }),
            signal: AbortSignal.timeout(15000),
        });
        if (response.status === 204) {
            questionSending = false;
            closeQuestion();
            status.textContent = "Question queued in this conversation.";
        } else if (response.headers.get("content-type") === "application/json; charset=utf-8") {
            const result = await response.json();
            if (typeof result.error !== "string" || !result.error) throw new Error("Unrecognized question response.");
            questionStatus.textContent = result.error;
            questionDraft.attempted = ![400, 409].includes(response.status);
        } else {
            throw new Error("Unrecognized question response.");
        }
    } catch {
        questionStatus.textContent = "Could not confirm queuing the question. Check this conversation before sending again.";
    } finally {
        delete questionSend.dataset.saving;
        questionSending = questionInput.readOnly = questionCancel.disabled = false;
        updateQuestionAvailability();
    }
}

questionSend.addEventListener("click", sendQuestion);
questionInput.addEventListener("keydown", event => {
    if (event.key !== "Enter" || !event.ctrlKey || event.altKey || event.metaKey || event.shiftKey ||
        event.isComposing || event.keyCode === 229) return;
    event.preventDefault();
    if (!event.repeat) return sendQuestion();
});
questionCancel.addEventListener("click", closeQuestion);
questionDialog.addEventListener("cancel", event => {
    event.preventDefault();
    closeQuestion();
});
questionRefresh.addEventListener("click", async () => {
    if (!questionDraft || questionRefresh.disabled) return;
    questionStatus.textContent = "Refreshing the selected note...";
    await load();
    if (!questionDraft) return;
    if (status.className === "error") questionStatus.textContent = status.textContent;
    else if (!questionDraft.stale) questionStatus.textContent = "";
});

function showTopicRows(parent, childrenByParent, parentId) {
    for (const topic of childrenByParent.get(parentId) ?? []) {
        const card = node(parent, "article", undefined, "topic-card");
        const open = button(node(card, "h3"), topic.Title, () => browse(topic.Id));
        open.className = "topic-open";
        if (topic.Id === topicId) open.setAttribute("aria-current", "true");
        if (topic.Description) node(card, "p", topic.Description, "muted");
        if (!childrenByParent.has(topic.Id)) continue;

        const children = node(parent, "div", undefined, "topic-children");
        children.id = `wiki-children-${topic.Id}`;
        function showChildren() {
            const expanded = expandedTopics.has(topic.Id);
            toggle.textContent = expanded ? "\u2212" : "+";
            toggle.setAttribute("aria-expanded", String(expanded));
            children.replaceChildren();
            if (expanded) showTopicRows(children, childrenByParent, topic.Id);
        }
        const toggle = button(card, "+", () => {
            if (expandedTopics.has(topic.Id)) expandedTopics.delete(topic.Id);
            else expandedTopics.add(topic.Id);
            showChildren();
        });
        toggle.className = "topic-toggle";
        toggle.setAttribute("aria-label", `Subtopics of ${topic.Title}`);
        toggle.setAttribute("aria-controls", children.id);
        showChildren();
    }
}

function* topicPaths(childrenByParent, parentId = null, prefix = "") {
    for (const topic of childrenByParent.get(parentId) ?? []) {
        const path = prefix ? `${prefix} / ${topic.Title}` : topic.Title;
        yield { topic, path };
        yield* topicPaths(childrenByParent, topic.Id, path);
    }
}

function topicSearchTerms(query) {
    return query.toLowerCase().split(/[\s/]+/).filter(Boolean);
}

function createTopicMatcher(entries, keys) {
    const canFuzz = term => term.length >= 4 && term.length <= 32;
    let fuzzy;
    return terms => {
        const exact = entries.filter(entry => terms.every(term => entry.searchText.includes(term)));
        if (exact.length || !terms.some(canFuzz)) return exact;

        fuzzy ??= new Fuse(entries, { keys, ignoreLocation: true, threshold: 0.3, includeScore: true });
        const scores = terms.map(term => canFuzz(term)
            ? new Map(fuzzy.search(term).map(({ item, score }) => [item, score]))
            : null);
        return entries.flatMap(entry => {
            let score = 0;
            for (let i = 0; i < terms.length; i++) {
                if (entry.searchText.includes(terms[i])) continue;
                const termScore = scores[i]?.get(entry);
                if (termScore === undefined) return [];
                score += termScore;
            }
            return [{ entry, score }];
        }).sort((a, b) => a.score - b.score).map(({ entry }) => entry);
    };
}

function topicSearchField(parent, clearLabel, onInput, value = "") {
    const field = node(parent, "div", undefined, "topic-search-field");
    const search = node(field, "input", undefined, "topic-search");
    search.type = "search";
    search.value = value;
    const clear = button(field, undefined, clearSearch);
    clear.className = "topic-search-clear";
    clear.setAttribute("aria-label", clearLabel);
    clear.title = clearLabel;
    clear.hidden = !value;
    clear.append(decorativeIcon("M4 4l8 8M12 4l-8 8"));
    function update() {
        clear.hidden = !search.value;
        onInput(search.value);
    }
    function clearSearch() {
        search.value = "";
        search.focus();
        update();
    }
    search.addEventListener("input", update);
    return { search, clearSearch };
}

function moveTopicResultFocus(event, search, buttons) {
    const down = event.key === "ArrowDown";
    if ((!down && event.key !== "ArrowUp") || !buttons.length) return;
    const index = buttons.indexOf(event.target);
    if (event.target !== search && index < 0) return;
    event.preventDefault();
    const next = event.target === search
        ? (down ? buttons[0] : buttons.at(-1))
        : (down ? buttons[index + 1] ?? buttons[index] : buttons[index - 1] ?? search);
    next.focus();
}

function showTopicNavigation(parent, childrenByParent) {
    const { search, clearSearch } = topicSearchField(parent, "Clear topic search", showMatches, topicQuery);
    search.placeholder = "Search topics";
    search.setAttribute("aria-label", "Search topics");
    const tree = node(parent, "div", undefined, "topic-tree");
    const entries = Array.from(topicPaths(childrenByParent), ({ topic, path }) => ({
        topic, path, searchText: `${path} ${topic.Description ?? ""}`.toLowerCase(),
    }));
    const findTopics = createTopicMatcher(entries, [{ name: "path", weight: 2 }, "topic.Description"]);
    let resultButtons = [];
    function showMatches(value) {
        topicQuery = value;
        const terms = topicSearchTerms(topicQuery);
        tree.replaceChildren();
        resultButtons = [];
        if (!terms.length) {
            showTopicRows(tree, childrenByParent, null);
            return;
        }
        const matches = findTopics(terms);
        if (!matches.length) {
            node(tree, "p", "No matching topics.", "muted");
            return;
        }
        const results = node(tree, "ul", undefined, "wiki-notes topic-search-results");
        results.setAttribute("aria-label", "Matching topics");
        resultButtons = matches.map(({ topic, path }) => {
            const result = button(node(results, "li"), path, () => browse(topic.Id));
            if (topic.Id === topicId) result.setAttribute("aria-current", "true");
            if (topic.Description) node(result, "span", topic.Description, "muted");
            return result;
        });
    }
    parent.addEventListener("keydown", event => {
        if (event.isComposing) return;
        if (event.key === "Escape" && search.value) {
            event.preventDefault();
            clearSearch();
            return;
        }
        moveTopicResultFocus(event, search, resultButtons);
    });
    showMatches(topicQuery);
}

function showInboxMove(reader, childrenByParent) {
    const controls = node(reader, "div", undefined, "controls wiki-move");
    const picker = node(controls, "details", undefined, "topic-picker");
    const choice = node(picker, "summary", "Choose a topic");
    const label = node(picker, "label", "Search destination topics");
    const { search } = topicSearchField(picker, "Clear destination topic search", resetDestination);
    label.htmlFor = search.id = "wiki-destination-search";
    const resultsPanel = node(picker, "div", undefined, "topic-picker-results");
    const results = node(resultsPanel, "ul", undefined, "wiki-notes");
    const empty = node(resultsPanel, "p", "No matching topics.", "muted");
    empty.setAttribute("role", "status");
    const topics = Array.from(topicPaths(childrenByParent), ({ topic, path }) =>
        ({ id: topic.Id, path, searchText: path.toLowerCase() }));
    const findTopics = createTopicMatcher(topics, ["path"]);
    let destination;
    let resultButtons = [];
    const move = button(controls, "Move to topic", async () => {
        if (busy || !destination) return;
        const heading = await load({ view: "moveInbox", vaultKey, noteId, topicId: destination }, move);
        heading?.focus();
    });
    move.disabled = true;
    function closePicker() {
        picker.open = false;
        choice.focus();
    }
    function showMatches() {
        const matches = findTopics(topicSearchTerms(search.value));
        results.replaceChildren();
        empty.hidden = matches.length > 0;
        resultButtons = matches.map(topic => button(node(results, "li"), topic.path, () => {
            destination = topic.id;
            choice.textContent = topic.path;
            move.disabled = false;
            closePicker();
        }));
    }
    function resetDestination() {
        destination = undefined;
        choice.textContent = "Choose a topic";
        move.disabled = true;
        showMatches();
    }
    picker.addEventListener("toggle", () => { if (picker.open) search.focus(); });
    picker.addEventListener("keydown", event => {
        if (!picker.open || event.isComposing) return;
        if (event.key === "Escape") {
            event.preventDefault();
            event.stopPropagation();
            closePicker();
            return;
        }
        moveTopicResultFocus(event, search, resultButtons);
    });
    showMatches();
}

function showWikiEditActions(reader, reading, data) {
    const selection = { vaultKey, topicId, ...(noteId ? { noteId } : {}) };
    const controls = node(reader, "div", undefined, "controls wiki-edit-actions");
    const fields = data.Editor;
    if (fields) {
        const edit = button(controls, "Edit", () => {
            controls.hidden = reading.hidden = true;
            const form = node(reader, "form", undefined, "wiki-editor");
            const title = node(node(form, "label", "Title"), "input");
            title.type = "text";
            title.value = fields.Title;
            title.required = true;
            title.maxLength = 120;
            const description = node(node(form, "label", data.Document ? "Summary" : "Description"), "textarea");
            description.value = fields.Description;
            description.rows = data.Document ? 5 : 3;
            description.maxLength = data.Document ? 1000 : 300;
            description.required = Boolean(data.Document);
            const actions = node(form, "div", undefined, "controls");
            const save = node(actions, "button", "Save");
            save.type = "submit";
            button(actions, "Cancel", () => {
                form.remove();
                controls.hidden = reading.hidden = false;
                edit.focus();
            });
            const feedback = node(form, "p", undefined, "error");
            feedback.hidden = true;
            form.addEventListener("submit", async event => {
                event.preventDefault();
                feedback.hidden = true;
                const heading = await load({ view: "editDocument", ...selection, revision: fields.Revision,
                    title: title.value, description: description.value }, save);
                if (heading) heading.focus();
                else if (form.isConnected) {
                    feedback.textContent = status.textContent;
                    feedback.hidden = false;
                    title.focus();
                }
            });
            title.focus();
        });
    }
    button(controls, "Edit in VS Code", () => load({ view: "openEditor", ...selection }));
}

function showWikiDocument(parent, document) {
    if (typeof document.Html !== "string") throw new Error("Rendered Markdown is unavailable. Refresh to read the note.");
    const controls = node(parent, "div", undefined, "controls wiki-reading-controls");
    const toggle = button(controls, "Source", () => {
        dismissQuestionMenu();
        source.hidden = !source.hidden;
        preview.hidden = !source.hidden;
        toggle.textContent = source.hidden ? "Source" : "Preview";
        if (questionPreview === preview || questionPreview === source) {
            questionPreview = source.hidden ? preview : source;
        }
    });
    const preview = node(parent, "div", undefined, "wiki-markdown");
    preview.innerHTML = document.Html;
    const source = node(parent, "pre", document.Text, "wiki-source-code");
    source.hidden = true;
    if (openQuestionSource) addQuestionMenus(preview, source);
}

function showBrowse(data) {
    const bar = node(content, "nav", undefined, "tabs");
    bar.setAttribute("aria-label", "Wiki browse views");
    const inInbox = topicId === "inbox";
    button(bar, "All topics", () => browse()).setAttribute("aria-pressed", String(!inInbox));
    button(bar, "Inbox", () => browse("inbox")).setAttribute("aria-pressed", String(inInbox));
    const layout = node(content, "div", undefined, topicId ? "wiki-layout has-selection" : "wiki-layout");
    const topics = node(layout, "section", undefined, "wiki-topics");
    const topicsHeading = node(topics, "h2", "Topics");
    topicsHeading.tabIndex = -1;
    if (!data.Topics.length) node(topics, "p", "No topics yet. Use /pw-topic to create one.");
    const childrenByParent = new Map();
    for (const topic of data.Topics) {
        const siblings = childrenByParent.get(topic.ParentId) ?? [];
        siblings.push(topic);
        childrenByParent.set(topic.ParentId, siblings);
    }
    for (const ancestor of data.Breadcrumb.slice(0, -1)) expandedTopics.add(ancestor.Id);
    if (data.Topics.length) showTopicNavigation(topics, childrenByParent);
    const reader = node(layout, "section", undefined, "wiki-reader");
    reader.setAttribute("aria-label", "Wiki reader");
    if (!topicId) {
        node(reader, "p", "Choose a topic or open Inbox to browse notes.", "muted");
        return topicsHeading;
    }
    const topicTitle = inInbox ? "Inbox" : data.Breadcrumb.at(-1).Title;
    button(reader, data.Document ? "\u2190 Back to notes" : "\u2190 Back to topics",
        () => browse(data.Document ? topicId : undefined)).className = data.Document ? "wiki-back" : "wiki-back wiki-back-to-topics";
    if (data.Breadcrumb.length > 1 || data.Document) {
        node(reader, "p", inInbox ? "Inbox" : data.Breadcrumb.map(topic => topic.Title).join(" / "), "muted wiki-breadcrumb");
    }
    const heading = node(reader, "h2", data.Document?.Title ?? topicTitle);
    heading.tabIndex = -1;
    const reading = document.createElement("div");
    if (data.CanOpenSelection) showWikiEditActions(reader, reading, data);
    reader.append(reading);
    if (data.Document) {
        if (data.CanMoveInboxNote && data.Topics.length) showInboxMove(reading, childrenByParent);
        showWikiDocument(reading, data.Document);
        if (data.Document.Locations) {
            const { Document: original, Attachments: attachments } = data.Document.Locations;
            node(reading, "p", `Original or explanation: ${original}`);
            if (attachments.length) {
                node(reading, "p", "Attachments:");
                const list = node(reading, "ul");
                for (const path of attachments) node(list, "li", path);
            }
        }
    } else {
        const description = data.Topics.find(topic => topic.Id === topicId)?.Description;
        if (description) node(reading, "p", description, "muted wiki-description");
        if (data.Notes.length) {
            const notes = node(reading, "ul", undefined, "wiki-notes");
            for (const note of data.Notes) {
                const open = button(node(notes, "li"), note.Title, () => browse(topicId, note.Id));
                open.className = "wiki-note";
                open.prepend(decorativeIcon("M4 1.5h5.5l3.5 3.5v8.5a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-11a1 1 0 0 1 1-1Zm5.5 0V5H13M5.5 8h5m-5 3h5"));
            }
        } else {
            node(reading, "p", "No saved guides, references or meeting notes here.");
        }
    }
    return heading;
}

async function browse(topic, note) {
    if (busy) return;
    topicId = topic;
    noteId = note;
    const heading = await load();
    heading?.focus();
}

function showTaskEditor(row, item, edit, taskControls, changeTask) {
    for (const control of taskControls) control.disabled = true;
    const form = node(row, "form", undefined, "task-editor");
    const description = node(node(form, "label", "Task description"), "input");
    description.type = "text";
    description.required = true;
    description.maxLength = 500;
    description.value = item.Text;
    const due = node(node(form, "label", "Due date (optional)"), "input");
    due.type = "date";
    due.value = item.DueDate ?? "";
    const actions = node(form, "div", undefined, "task-editor-actions");
    const save = node(actions, "button", "Save");
    save.type = "submit";
    const cancel = () => {
        form.remove();
        for (const control of taskControls) control.disabled = false;
        edit.focus();
    };
    button(actions, "Cancel", cancel);
    form.addEventListener("submit", async event => {
        event.preventDefault();
        await changeTask({ view: "editTask", taskText: description.value.trim(), dueDate: due.value }, description, save);
    });
    description.focus();
}

function showTaskRow(list, item, taskControls) {
    const text = item.DueDate ? `${item.Text} (${item.DueDate})` : item.Text;
    if (!item.Id) { node(list, "li", text); return; }
    const selection = { vaultKey, taskId: item.Id, revision: item.Revision };
    const row = node(list, "li");
    const summary = node(row, "div", undefined, "task-summary");
    const checkControl = node(summary, "label", undefined, "task-check");
    const check = node(checkControl, "input");
    check.type = "checkbox";
    check.setAttribute("aria-label", `Mark done: ${item.Text}`);
    node(summary, "span", text, "task-text");
    const edit = button(summary, "Edit", () => showTaskEditor(row, item, edit, taskControls, changeTask));
    edit.setAttribute("aria-label", `Edit task: ${item.Text}`);
    taskControls.push(check, edit);
    const feedback = node(row, "p", undefined, "error task-feedback");
    feedback.hidden = true;
    async function changeTask(changes, source, pendingControl) {
        feedback.hidden = true;
        const heading = await load({ ...changes, ...selection }, pendingControl);
        if (heading) { heading.focus(); return true; }
        if (source.isConnected) {
            feedback.textContent = status.textContent;
            feedback.hidden = false;
            source.focus();
        }
        return false;
    }
    check.addEventListener("change", async () => {
        if (check.checked && !await changeTask({ view: "completeTask" }, check, checkControl)) check.checked = false;
    });
}

function showTasks(data) {
    const controls = node(content, "div", undefined, "controls tabs");
    for (const [label, isWeek] of [["Day", false], ["Week", true]]) {
        button(controls, label, () => {
            if (busy) return;
            week = isWeek;
            content.replaceChildren();
            showTasks(data);
        }).setAttribute("aria-pressed", String(week === isWeek));
    }
    const heading = node(content, "h2", `${data.AsOf} (${data.TimeZone})`);
    heading.tabIndex = -1;
    const taskControls = [];
    const groups = [["Overdue", data.Overdue], ["Due today", data.Today]];
    if (week) groups.push([`Later through Sunday (${data.Through})`, data.LaterThisWeek]);
    groups.push(["Undated", data.Undated]);
    for (const [label, items] of groups) {
        node(content, "h3", label);
        if (!items.length) { node(content, "p", "None.", "muted"); continue; }
        const list = node(content, "ul", undefined, items[0].Id ? "task-list" : undefined);
        for (const item of items) showTaskRow(list, item, taskControls);
    }
    node(content, "h2", "Saved morning brief");
    const brief = data.Brief;
    if (brief.Status === "found") {
        node(content, "p", `Snapshot for ${brief.AsOf} (${brief.TimeZone}), generated at ${brief.GeneratedAt}. It may predate task edits.`, "muted");
        node(content, "pre", brief.Text);
    } else if (brief.Status === "missing") {
        node(content, "p", `No saved brief for ${data.AsOf}. Older briefs are not shown.`, "muted");
    } else {
        node(content, "p", `Saved brief unavailable: ${brief.Error}`, "error");
    }
    return heading;
}

function showReview(data) {
    node(content, "h2", "Meeting review");
    node(content, "p", "Decisions are saved locally. Filing needs an approved import or sync with exact source evidence.", "muted");
    if (!data.Rows.length) node(content, "p", "No saved meeting review in this vault.");
    for (const row of data.Rows) {
        const card = node(content, "article");
        node(card, "h3", row.Subject || "Untitled meeting");
        node(card, "p", `${row.Start} to ${row.End}`, "muted");
        let label;
        if (row.Filed) label = "Filed";
        else if (row.Disposition === "dismissed") label = "Dismissed";
        else if (row.Attendance === "not-attended") label = "Attendance evidence says not attended";
        else if (row.Disposition === "pending") label = "Attendance decision pending";
        else if (row.NeedsTopic && !row.TopicId) label = "Topic choice pending";
        else label = "Decision saved; awaiting approved import";
        node(card, "p", `${label}. Last recorded artifact: ${row.ArtifactStatus}.`);
        if (row.TopicId) {
            node(card, "p", `Saved topic: ${data.Topics.find(topic => topic.Id === row.TopicId)?.Title ?? "unavailable; choose another"}.`);
        }
        const controls = node(card, "div", undefined, "controls");
        if (row.CanSelect) {
            const select = button(controls, "Select for import", () => decide(row, "select", select));
        }
        if (row.CanDismiss) {
            const dismiss = button(controls, "Dismiss", () => decide(row, "dismiss", dismiss));
        }
        if (row.CanChooseTopic) {
            if (!data.Topics.length) { node(controls, "p", "Create a topic with /pw-topic first."); continue; }
            const topics = node(controls, "select");
            topics.setAttribute("aria-label", "Wiki topic");
            node(topics, "option", "Choose a topic").value = "";
            for (const topic of data.Topics) node(topics, "option", topic.Title).value = topic.Id;
            topics.value = row.TopicId || "";
            const save = button(controls, "Save topic", () => decide(row, "topic", save, topics.value));
            save.disabled = !topics.value;
            topics.addEventListener("change", () => { save.disabled = !topics.value; });
        }
    }
}

async function showRuleMatches(section, page) {
    let data;
    try {
        ({ Data: data } = await request({ view: "ruleMatches", vaultKey, rulePage: String(page) }));
    } catch (error) {
        section.replaceChildren();
        node(section, "p", `Saved rule matches unavailable: ${error.message}`, "error");
        return;
    }
    section.replaceChildren();
    if (!data.PageCount) return;
    const heading = node(section, "h3", "Saved rule matches");
    heading.tabIndex = -1;
    if (data.Invalid) node(section, "p", `Invalid saved match records on this page: ${data.Invalid}.`, "error");
    if (data.Rows.length) {
        const list = node(section, "ul");
        for (const match of data.Rows) {
            const item = node(list, "li");
            node(item, "strong", match.RuleLabel);
            node(item, "p", `${match.Subject} - ${match.Occurred}`, "muted");
            node(item, "p", match.Context);
        }
    }
    if (data.PageCount > 1) {
        const controls = node(section, "div", undefined, "controls");
        node(controls, "span", `Page ${data.Page} of ${data.PageCount}`);
        for (const [label, target] of [["Previous matches", data.Page - 1], ["Next matches", data.Page + 1]]) {
            const control = button(controls, label, async () => {
                const next = await load(undefined, control, { section, page: target });
                next?.focus({ preventScroll: true });
            });
            control.disabled = target < 1 || target > data.PageCount;
        }
    }
    return heading;
}

async function load(change, pendingControl, matches) {
    if (busy) return;
    dismissQuestionMenu();
    busy = true;
    updateQuestionAvailability();
    content.inert = true;
    content.setAttribute("aria-busy", "true");
    status.dataset.loading = String(!pendingControl);
    if (pendingControl) pendingControl.dataset.saving = "true";
    for (const tab of tabs) tab.disabled = true;
    refresh.disabled = true;
    openEditor.disabled = true;
    let saved = false;
    let heading;
    const moving = change?.view === "moveInbox";
    const opening = change?.view === "openEditor";
    const editing = change?.view === "editDocument";
    const completing = change?.view === "completeTask";
    const taskChange = completing || change?.view === "editTask";
    const savedMessage = moving ? "Note moved." : editing ? (change.noteId ? "Note saved." : "Topic saved.")
        : completing ? "Task marked done." : taskChange ? "Task saved." : "Decision saved.";
    status.className = "";
    status.textContent = opening ? "Opening VS Code..." : moving ? "Moving note..." : editing ? "Saving Markdown..." :
        taskChange ? "Saving task..." : change ? "Saving decision..." : "Reading local wiki...";
    try {
        if (matches) {
            const next = await showRuleMatches(matches.section, matches.page);
            status.textContent = "";
            return next;
        }
        if (change) {
            const { Data: data } = await request(change);
            if (opening) {
                if (data.Status !== "requested") throw new Error("The VS Code launch was not confirmed.");
                status.textContent = "VS Code launch requested.";
                return;
            }
            if (moving) {
                if (data.Status !== "moved" || data.TopicId !== change.topicId || data.NoteId !== change.noteId) {
                    throw new Error("The move was not confirmed. Refresh before trying again.");
                }
                topicId = data.TopicId;
                noteId = data.NoteId;
            } else if (editing) {
                if (data.Status !== "saved" || data.TopicId !== change.topicId || data.NoteId !== (change.noteId ?? null)) {
                    throw new Error("The edit was not confirmed. Refresh before trying again.");
                }
            } else if (taskChange) {
                if (data.Status !== "saved" || data.TaskId !== change.taskId) {
                    throw new Error("The task change was not confirmed. Refresh before trying again.");
                }
            } else if (data.Status !== "saved") {
                throw new Error("The decision was not confirmed. Refresh before trying again.");
            }
            saved = true;
        }
        const result = await request({ view, ...(topicId ? { vaultKey, topicId, ...(noteId ? { noteId } : {}) } : {}) });
        if (vaultKey !== result.VaultKey) {
            expandedTopics.clear();
            topicQuery = "";
        }
        vaultKey = result.VaultKey;
        openQuestionSource = view === "browse" ? result.Data.Question : null;
        questionPreview = null;
        scope.textContent = "Wiki vault";
        openEditor.hidden = false;
        content.replaceChildren();
        if (view === "browse") heading = showBrowse(result.Data);
        if (view === "tasks") heading = showTasks(result.Data);
        if (view === "review") {
            showReview(result.Data);
            await showRuleMatches(node(content, "section"), 1);
        }
        status.textContent = saved ? savedMessage : "";
    } catch (error) {
        if (opening) {
            status.className = "error";
            status.textContent = `Could not open VS Code: ${error.message}`;
            return;
        }
        if ((taskChange || editing) && !saved) {
            status.className = "error";
            status.textContent = `Could not save ${editing ? (change.noteId ? "note" : "topic") : "task"}: ${error.message}`;
            return;
        }
        content.replaceChildren();
        status.className = "error";
        status.textContent = `${saved ? `${savedMessage} ` : ""}View unavailable or changed: ${error.message}`;
        openQuestionSource = questionPreview = null;
        topicId = noteId = undefined;
    } finally {
        content.inert = false;
        content.setAttribute("aria-busy", "false");
        status.dataset.loading = "false";
        if (pendingControl) delete pendingControl.dataset.saving;
        for (const tab of tabs) tab.disabled = false;
        refresh.disabled = false;
        openEditor.disabled = false;
        busy = false;
        updateQuestionAvailability();
    }
    return heading;
}

function decide(row, decision, pendingControl, topic) {
    return load({ view: "decide", vaultKey, recordId: row.Id, revision: row.Revision, decision,
        ...(topic ? { topicId: topic } : {}) }, pendingControl);
}

for (const tab of tabs) {
    const target = tab.dataset.view;
    tab.setAttribute("aria-pressed", String(view === target));
    tab.addEventListener("click", () => {
        if (busy) return;
        view = target;
        topicId = noteId = undefined;
        for (const item of tabs) item.setAttribute("aria-pressed", String(item === tab));
        return load();
    });
}
refresh.addEventListener("click", () => load());
openEditor.addEventListener("click", () => load({ view: "openEditor", vaultKey }));
void load();
