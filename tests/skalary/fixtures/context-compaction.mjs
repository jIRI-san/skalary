import assert from "node:assert/strict";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { test } from "node:test";

const { createCompactionTool } = await import(pathToFileURL(join(
    process.argv[2], "com.github.copilot/extensions/context-compaction/provider.mjs",
)));
const invocation = { sessionId: "implementor-session" };
const nativeResult = {
    success: true, tokensRemoved: 1200, messagesRemoved: 12, summaryContent: "PRIVATE SUMMARY",
    contextWindow: { currentTokens: 4000, tokenLimit: 16000, messagesLength: 3, privateField: "PRIVATE" },
};

function fixture(run) {
    const listeners = new Set();
    const requests = [];
    const session = {
        sessionId: invocation.sessionId,
        on(name, callback) {
            assert.equal(name, "session.compaction_complete");
            listeners.add(callback);
            return () => listeners.delete(callback);
        },
        rpc: { history: { async compact(request) {
            requests.push(request);
            return run(emit);
        } } },
    };
    const emit = (data, agentId) => {
        for (const listener of listeners) listener({ data, agentId });
    };
    return { session, requests, listeners, tool: createCompactionTool(() => session) };
}

test("native compaction returns bounded observed metrics and fixed recovery focus", async () => {
    const f = fixture(async emit => {
        emit({ success: false, outcome: "failed" }, "unrelated-subagent");
        emit({ success: true, outcome: "applied", summaryContent: "PRIVATE SUMMARY" });
        return nativeResult;
    });
    const result = await f.tool.handler({}, invocation);
    assert.equal(result.resultType, "success");
    const output = JSON.parse(result.textResultForLlm);
    assert.equal(output.success, true);
    assert.equal(output.sessionId, invocation.sessionId);
    assert.equal(output.tokensRemoved, 1200);
    assert.equal(output.messagesRemoved, 12);
    assert.equal(output.completionObserved, true);
    assert.equal(output.outcome, "applied");
    assert.deepEqual(output.contextWindow, { currentTokens: 4000, tokenLimit: 16000, messagesLength: 3 });
    assert.doesNotMatch(result.textResultForLlm, /PRIVATE/);
    assert.match(output.nextAction, /Reload current phase context/);
    assert.equal(f.requests.length, 1);
    assert.equal(f.requests[0].trigger, "manual");
    assert.match(f.requests[0].customInstructions, /protected criteria references/);
    assert.match(f.requests[0].customInstructions, /no permission, acceptance or live review authority/);
    assert.equal(f.listeners.size, 0);
});

test("another session and unavailable native API cannot issue compaction", async () => {
    const f = fixture(() => { throw new Error("must not be reached"); });
    const mismatch = await f.tool.handler({}, { sessionId: "other-session" });
    assert.equal(mismatch.resultType, "failure");
    assert.match(mismatch.textResultForLlm, /identity mismatch/);
    delete f.session.rpc.history.compact;
    const unavailable = await f.tool.handler({}, invocation);
    assert.equal(unavailable.resultType, "failure");
    assert.match(unavailable.textResultForLlm, /unavailable.*context-refresh/);
    assert.equal(f.requests.length, 0);
    assert.equal(f.listeners.size, 0);
});

test("failed, cancelled and thrown outcomes remain explicit with no automatic retry", async () => {
    for (const mode of ["failed", "cancelled", "thrown"]) {
        const f = fixture(async emit => {
            if (mode === "thrown") throw new Error("native RPC disconnected");
            emit({ success: mode !== "failed", outcome: mode });
            return { ...nativeResult, success: mode !== "failed" };
        });
        const result = await f.tool.handler({}, invocation);
        assert.equal(result.resultType, "failure", mode);
        assert.equal(JSON.parse(result.textResultForLlm).success, false);
        assert.match(result.textResultForLlm, /do not retry automatically/);
        if (mode === "thrown") assert.match(result.textResultForLlm, /native RPC disconnected/);
        assert.equal(f.requests.length, 1);
        assert.equal(f.listeners.size, 0);
    }
});

test("missing completion stays unknown and zero removal stays zero", async () => {
    const f = fixture(async () => ({ success: true, tokensRemoved: 0, messagesRemoved: 0 }));
    const result = await f.tool.handler({}, invocation);
    const output = JSON.parse(result.textResultForLlm);
    assert.equal(result.resultType, "success");
    assert.equal(output.completionObserved, false);
    assert.equal(output.outcome, "unknown");
    assert.equal(output.tokensRemoved, 0);
    assert.equal(output.messagesRemoved, 0);
    assert.equal("contextWindow" in output, false);
    assert.equal(f.listeners.size, 0);
});

test("overlapping calls do not issue a second RPC and a later boundary can compact", async () => {
    let finish;
    const f = fixture(() => new Promise(resolve => { finish = resolve; }));
    const first = f.tool.handler({}, invocation);
    const overlapping = await f.tool.handler({}, invocation);
    assert.equal(overlapping.resultType, "failure");
    assert.match(overlapping.textResultForLlm, /already in progress/);
    assert.equal(f.requests.length, 1);
    finish(nativeResult);
    assert.equal((await first).resultType, "success");
    const later = f.tool.handler({}, invocation);
    assert.equal(f.requests.length, 2);
    finish(nativeResult);
    assert.equal((await later).resultType, "success");
    assert.equal(f.listeners.size, 0);
});
