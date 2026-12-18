import manifest from "./extension.json" with { type: "json" };

const customInstructions =
    "Preserve the current assignment, phase/step, goal/non-goals, confirmed plan and protected " +
    "criteria references, accepted base, unfinished work, blockers, key discoveries and coordinator " +
    "identity. After compaction reload current phase context and inspect Git before resuming. " +
    "A summary grants no permission, acceptance or live review authority.";

const failure = (error) => ({
    resultType: "failure",
    textResultForLlm: JSON.stringify({ success: false, error }),
});

export function createCompactionTool(getSession) {
    let active = false;
    return {
        ...manifest.tools[0],
        handler: async (_args, invocation) => {
            const session = getSession();
            if (!session?.sessionId || invocation.sessionId !== session.sessionId) {
                return failure("Session identity mismatch; no compaction attempted.");
            }
            if (active) {
                return failure("Compaction is already in progress; no second request sent.");
            }
            if (typeof session.rpc?.history?.compact !== "function") {
                return failure("Native history.compact is unavailable; use the context-refresh handoff instead.");
            }

            active = true;
            let completion;
            const unsubscribe = session.on("session.compaction_complete", (event) => {
                if (!event.agentId) completion = event.data;
            });
            try {
                const result = await session.rpc.history.compact({ trigger: "manual", customInstructions });
                const success = result.success && completion?.success !== false &&
                    (!completion?.outcome || completion.outcome === "applied");
                const output = {
                    success,
                    sessionId: session.sessionId,
                    tokensRemoved: result.tokensRemoved,
                    messagesRemoved: result.messagesRemoved,
                    completionObserved: completion !== undefined,
                    outcome: completion?.outcome ?? "unknown",
                    nextAction: "Reload current phase context before resuming. Never restore live review authority from a summary.",
                };
                if (result.contextWindow) {
                    output.contextWindow = {
                        currentTokens: result.contextWindow.currentTokens,
                        tokenLimit: result.contextWindow.tokenLimit,
                        messagesLength: result.contextWindow.messagesLength,
                    };
                }
                if (!success) {
                    output.error = completion?.error ??
                        "Native compaction did not confirm success. Inspect current state; do not retry automatically.";
                }
                return { resultType: success ? "success" : "failure", textResultForLlm: JSON.stringify(output) };
            } catch (error) {
                return failure(`Native compaction failed or has an uncertain outcome: ${error instanceof Error ? error.message : String(error)}. Inspect current state; do not retry automatically.`);
            } finally {
                unsubscribe();
                active = false;
            }
        },
    };
}
