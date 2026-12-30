import { readFileSync } from "node:fs";
import Fuse from "./vendor/fuse.js-7.1.0/fuse.basic.min.mjs";

const { query, records } = JSON.parse(readFileSync(0, "utf8"));
const fuse = new Fuse(records, {
    keys: [
        { name: "Title", weight: 3 },
        { name: "Aliases", weight: 2 },
        "Text",
        "Source",
        "Key",
    ],
    threshold: 0.3,
    ignoreLocation: true,
});
process.stdout.write(JSON.stringify(fuse.search(query).map(result => result.refIndex)));
