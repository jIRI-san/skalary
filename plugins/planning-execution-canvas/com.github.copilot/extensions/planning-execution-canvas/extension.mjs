import { joinSession, createCanvas } from "@microsoft/copilot-sdk/extension";
import { createPlanCanvas, createReviewHistoryTool } from "./provider.mjs";

await joinSession({
    canvases: { definitions: [createPlanCanvas(createCanvas)] },
    tools: { definitions: [createReviewHistoryTool()] },
});
