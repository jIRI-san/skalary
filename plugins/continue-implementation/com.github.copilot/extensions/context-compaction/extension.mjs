import { joinSession } from "@microsoft/copilot-sdk/extension";
import { createCompactionTool } from "./provider.mjs";

const session = await joinSession({
    tools: { definitions: [createCompactionTool(() => session)] },
});
