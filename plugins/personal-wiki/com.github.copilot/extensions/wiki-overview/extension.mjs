import { createCanvas, joinSession } from "@microsoft/copilot-sdk/extension";
import { createWikiCanvas } from "./provider.mjs";

await joinSession({ canvases: { definitions: [createWikiCanvas(createCanvas)] } });
