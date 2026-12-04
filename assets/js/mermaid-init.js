// Draw ```mermaid code blocks as diagrams on the GitHub Pages site
// (github.com renders them natively; Jekyll does not), following the
// browser's light/dark theme and redrawing when it changes.
// Pinned version: upgrade on purpose only.
import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@12.4.1/dist/mermaid.esm.min.mjs";

// The README's diagrams use a light pastel palette. In dark mode each fill
// becomes a muted dark tone and each text colour a light one; the mid-tone
// borders work on both.
const DARK = {
  "#eff6ff": "#172033", "#1e3a8a": "#bfdbfe",   // blue: runs on your Mac
  "#f5f3ff": "#1f1a33", "#4c1d95": "#ddd6fe",   // purple: internet services
  "#fdf2f8": "#2a1622", "#831843": "#fbcfe8",   // pink: secrets
  "#f0fdf4": "#11261a", "#14532d": "#bbf7d0",   // green: allowed
  "#fef2f2": "#2b1515", "#7f1d1d": "#fecaca",   // red: blocked
  "#fffbeb": "#2a2110", "#78350f": "#fde68a",   // amber: steps you did yourself
};
const toDark = (src) => src.replace(/#[0-9a-f]{6}\b/gi, (hex) => DARK[hex.toLowerCase()] ?? hex);
// The site picks the theme itself, so drop each diagram's own init line.
const stripInit = (src) => src.replace(/^\s*%%\{init:.*\}%%\s*$/m, "");

// Swap the code blocks for diagram containers, keeping the original source.
const diagrams = [];
for (const block of document.querySelectorAll("div.language-mermaid, pre > code.language-mermaid")) {
  const host = block.tagName === "CODE" ? block.parentElement : block;
  const el = document.createElement("div");
  el.className = "mermaid";
  host.replaceWith(el);
  diagrams.push({ el, source: stripInit(block.textContent) });
}

const darkMode = window.matchMedia("(prefers-color-scheme: dark)");

async function render() {
  const dark = darkMode.matches;
  mermaid.initialize({
    startOnLoad: false,
    securityLevel: "strict",
    look: "neo",
    theme: dark ? "neo-dark" : "neo",
    themeVariables: { fontSize: "14px" },
  });
  for (const { el, source } of diagrams) {
    el.removeAttribute("data-processed");      // allow mermaid to draw it again
    el.textContent = dark ? toDark(source) : source;
  }
  await mermaid.run({ nodes: diagrams.map((d) => d.el) });
}

darkMode.addEventListener("change", render);
await render();
