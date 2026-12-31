import { Marked, Renderer } from "./vendor/marked.mjs";
import "./vendor/mermaid.cjs";

const mermaid = globalThis.mermaid;
const maxDiagramText = 12000;
mermaid.initialize({
    securityLevel: "strict", startOnLoad: false, imageLabels: false, linkSchemes: [],
    secure: ["theme", "darkMode"], maxTextSize: maxDiagramText, maxEdges: 200,
});
await mermaid.preload({
    types: mermaid.getRegisteredDiagramsMetadata().map(({ id }) => id).filter(id => id !== "error" && id !== "---"),
    themes: ["dark"],
});

function escapeHtml(text) {
    return String(text).replace(/[&<>"']/g, character =>
        ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[character]);
}

function diagramImage(text, tone) {
    const darkMode = tone === "dark";
    const { svg, width, height } = mermaid.renderSync(text, { config: { theme: darkMode ? "dark" : "default", darkMode } });
    if (!svg || !Number.isFinite(width) || !Number.isFinite(height) || width <= 0 || height <= 0) {
        throw new Error("Mermaid did not produce a usable SVG.");
    }
    return `<img src="data:image/svg+xml;base64,${Buffer.from(svg).toString("base64")}" alt="Mermaid diagram" width="${Math.ceil(width)}" height="${Math.ceil(height)}" loading="lazy" class="mermaid-${tone}">`;
}

function diagram(text, source) {
    const fallback = reason => `<p class="muted">${reason} Showing Mermaid source.</p>${source}`;
    if (text.length > maxDiagramText) return fallback("Diagram too large to preview.");
    let images;
    try {
        images = diagramImage(text, "light") + diagramImage(text, "dark");
    } catch {
        return fallback("Could not render this diagram.");
    }
    return `<figure class="mermaid-diagram">${images}<details><summary>Mermaid source</summary>${source}</details></figure>\n`;
}

// Keep native wiki packages self-contained; use the planning canvas's inert rendering rules.
export function renderWikiMarkdown(text, { sourceLink = true } = {}) {
    const markdown = new Marked({
        gfm: true,
        renderer: {
            html({ text }) {
                if (/^\s*<!--(?:(?!-->)[\s\S])*-->\s*$/.test(text)) return "";
                const details = text.match(/^\s*<details>\s*<summary>([^<>]*)<\/summary>\s*$/i);
                if (details) return `<details class="markdown-details"><summary>${escapeHtml(details[1])}</summary>`;
                if (/^\s*<\/details>\s*$/i.test(text)) return "</details>";
                return escapeHtml(text);
            },
            link({ tokens }) { return this.parser.parseInline(tokens); },
            image({ text }) { return escapeHtml(text); },
            paragraph(token) {
                const link = token.tokens.length === 1 && token.tokens[0];
                const href = link?.type === "link" ? link.href.replaceAll("&amp;", "&") : "";
                if (sourceLink && link?.text === "Source" && URL.canParse(href)) {
                    const url = new URL(href);
                    if (url.protocol === "https:" && !url.username && !url.password) {
                        return `<p><a href="${escapeHtml(url.href)}" target="_blank" rel="noopener noreferrer" class="wiki-source">${escapeHtml(url.href)}</a></p>\n`;
                    }
                }
                return Renderer.prototype.paragraph.call(this, token);
            },
            table(token) {
                return Renderer.prototype.table.call(this, token).replace("<table>", '<table tabindex="0" aria-label="Document table">');
            },
            heading({ tokens, depth }) {
                const level = Math.min(depth + 2, 6);
                return `<h${level}>${this.parser.parseInline(tokens)}</h${level}>\n`;
            },
            code(token) {
                const source = Renderer.prototype.code.call(this, token);
                return /^mermaid(?:\s|$)/i.test(token.lang?.trim() ?? "") ? diagram(token.text, source) : source;
            },
        },
    });
    return markdown.parse(text);
}
