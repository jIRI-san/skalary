"use strict";

const content = document.querySelector("#content");
const status = document.querySelector("#status");
const scope = document.querySelector("#scope");
const tabs = document.querySelectorAll("[data-view]");
let view = "browse";
let topicId, noteId, vaultKey;
const expandedTopics = new Set();
let week = false;
let busy = false;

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

async function request(input) {
    const response = await fetch("request", {
        method: "POST", headers: { "Content-Type": "application/json", "X-Skalary-Wiki": "1" },
        body: JSON.stringify(input),
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error || "The local wiki request did not complete.");
    return result;
}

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
    showTopicRows(topics, childrenByParent, null);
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
    if (data.Document) {
        node(reader, "pre", data.Document.Text);
    } else if (data.Notes.length) {
        const notes = node(reader, "ul", undefined, "wiki-notes");
        for (const note of data.Notes) {
            button(node(notes, "li"), note.Title, () => browse(topicId, note.Id));
        }
    } else {
        node(reader, "p", "No saved references or meeting notes here.");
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
    node(content, "h2", `${data.AsOf} (${data.TimeZone})`);
    const groups = [["Overdue", data.Overdue], ["Due today", data.Today]];
    if (week) groups.push([`Later through Friday (${data.Through})`, data.LaterThisWeek]);
    groups.push(["Undated", data.Undated]);
    for (const [label, items] of groups) {
        node(content, "h3", label);
        if (!items.length) { node(content, "p", "None.", "muted"); continue; }
        const list = node(content, "ul");
        for (const item of items) node(list, "li", item.DueDate ? `${item.Text} (${item.DueDate})` : item.Text);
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
        if (row.CanSelect) button(controls, "Select for import", () => decide(row, "select"));
        if (row.CanDismiss) button(controls, "Dismiss", () => decide(row, "dismiss"));
        if (row.CanChooseTopic) {
            if (!data.Topics.length) { node(controls, "p", "Create a work topic with /pw-topic first."); continue; }
            const topics = node(controls, "select");
            topics.setAttribute("aria-label", "Work topic");
            node(topics, "option", "Choose a topic").value = "";
            for (const topic of data.Topics) node(topics, "option", topic.Title).value = topic.Id;
            topics.value = row.TopicId || "";
            const save = button(controls, "Save topic", () => decide(row, "topic", topics.value));
            save.disabled = !topics.value;
            topics.addEventListener("change", () => { save.disabled = !topics.value; });
        }
    }
}

async function load(decision) {
    if (busy) return;
    busy = true;
    content.inert = true;
    content.setAttribute("aria-busy", "true");
    status.dataset.loading = "true";
    for (const tab of tabs) tab.disabled = true;
    document.querySelector("#refresh").disabled = true;
    let saved = false;
    let browseHeading;
    status.className = "";
    status.textContent = decision ? "Saving decision..." : "Reading local wiki...";
    try {
        if (decision) {
            const result = await request(decision);
            if (result.Data.Status !== "saved") throw new Error("The decision was not confirmed. Refresh before trying again.");
            saved = true;
        }
        const result = await request({ view, ...(topicId ? { vaultKey, topicId, ...(noteId ? { noteId } : {}) } : {}) });
        if (vaultKey !== result.VaultKey) expandedTopics.clear();
        vaultKey = result.VaultKey;
        scope.textContent = `${result.Scope} vault`;
        content.replaceChildren();
        if (view === "browse") browseHeading = showBrowse(result.Data);
        if (view === "tasks") showTasks(result.Data);
        if (view === "review") showReview(result.Data);
        status.textContent = saved ? "Decision saved." : "";
    } catch (error) {
        content.replaceChildren();
        status.className = "error";
        status.textContent = `${saved ? "Decision saved. " : ""}View unavailable or changed: ${error.message}`;
        topicId = noteId = undefined;
    } finally {
        content.inert = false;
        content.setAttribute("aria-busy", "false");
        status.dataset.loading = "false";
        for (const tab of tabs) tab.disabled = false;
        document.querySelector("#refresh").disabled = false;
        busy = false;
    }
    return browseHeading;
}

function decide(row, decision, topic) {
    return load({ view: "decide", vaultKey, recordId: row.Id, revision: row.Revision, decision,
        ...(topic ? { topicId: topic } : {}) });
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
document.querySelector("#refresh").addEventListener("click", () => load());
void load();
