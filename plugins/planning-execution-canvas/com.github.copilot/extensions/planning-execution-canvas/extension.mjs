import { joinSession, createCanvas } from "@microsoft/copilot-sdk/extension";
import { createPlanCanvas } from "./provider.mjs";

await joinSession({
    canvases: { definitions: [createPlanCanvas(createCanvas)] },
});
