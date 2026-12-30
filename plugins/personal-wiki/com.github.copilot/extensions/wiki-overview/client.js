"use strict";

const content = document.querySelector("#content");
const status = document.querySelector("#status");
const scope = document.querySelector("#scope");
const tabs = document.querySelectorAll("[data-view]");
let view = "browse";
let topicId, noteId, vaultKey;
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

function showBrowse(data) {
    const bar = node(content, "div", undefined, "controls");
    button(bar, "All topics", () => browse());
    button(bar, "Inbox", () => browse("inbox"));
    if (!topicId) {
        node(content, "h2", "Topics");
        if (!data.Topics.length) node(content, "p", "No topics yet. Use /pw-topic to create one.");
        for (const topic of data.Topics) {
            const card = node(content, "article");
            button(card, topic.Title, () => browse(topic.Id));
            node(card, "p", topic.Description, "muted");
        }
        return;
    }
    node(content, "h2", topicId === "inbox" ? "Inbox" : data.Topics.find(topic => topic.Id === topicId)?.Title ?? "Topic");
    if (!data.Notes.length) node(content, "p", "No saved guides, references or meeting notes here.");
    for (const note of data.Notes) {
        button(node(content, "p"), note.Title, () => browse(topicId, note.Id));
    }
    if (data.Document) {
        node(content, "h3", data.Document.Title);
        node(content, "pre", data.Document.Text);
        if (data.Document.Locations) {
            const { Document: original, Attachments: attachments } = data.Document.Locations;
            node(content, "p", `Original or explanation: ${original}`);
            if (attachments.length) {
                node(content, "p", "Attachments:");
                const list = node(content, "ul");
                for (const path of attachments) node(list, "li", path);
            }
        }
    }
}

function browse(topic, note) {
    topicId = topic;
    noteId = note;
    return load();
}

function showTasks(data) {
    const controls = node(content, "div", undefined, "controls");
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
    let saved = false;
    status.className = "";
    status.textContent = decision ? "Saving decision..." : "Reading local wiki...";
    try {
        if (decision) {
            const result = await request(decision);
            if (result.Data.Status !== "saved") throw new Error("The decision was not confirmed. Refresh before trying again.");
            saved = true;
        }
        const result = await request({ view, ...(topicId ? { vaultKey, topicId, ...(noteId ? { noteId } : {}) } : {}) });
        vaultKey = result.VaultKey;
        scope.textContent = `${result.Scope} vault`;
        content.replaceChildren();
        if (view === "browse") showBrowse(result.Data);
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
        busy = false;
    }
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
