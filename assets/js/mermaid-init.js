// Draw ```mermaid code blocks as diagrams on the GitHub Pages site
// (github.com renders them natively; Jekyll does not).
//
// - Sized from the page: diagrams use the page's own font family, at the
//   page's small-text size, and are shown at their natural width, so their
//   labels always match the text around them. They shrink to fit narrow
//   windows but never grow.
// - Follow the browser's light/dark theme, and redraw when it changes.
//
// Pinned version: upgrade on purpose only.
import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@12.4.1/dist/mermaid.esm.min.mjs";

const LABEL_SCALE = 0.875;   // diagram labels = 0.875 × body text, like small print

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
// The site picks theme and fonts itself, so drop each diagram's own init line.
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

function pageFont() {
  const style = getComputedStyle(document.querySelector(".main-content") ?? document.body);
  const size = Math.round(parseFloat(style.fontSize) * LABEL_SCALE);
  return { size, family: style.fontFamily };
}

// Size each diagram from its natural width (its viewBox: 1 unit = 1 CSS px,
// so labels stay the size they were drawn at). In a narrow column it may
// shrink to MIN_SCALE of that; below that it scrolls sideways instead, so
// labels never become unreadably small.
const MIN_SCALE = 0.75;
function fit(el) {
  const svg = el.querySelector("svg");
  const box = svg?.viewBox?.baseVal;
  if (!box || !box.width) return;
  const natural = Math.ceil(box.width);
  const width = Math.max(Math.min(natural, el.clientWidth), Math.round(natural * MIN_SCALE));
  svg.style.setProperty("width", `${width}px`, "important");
  svg.style.setProperty("max-width", "none", "important");
  svg.style.setProperty("height", "auto", "important");
}
const resized = new ResizeObserver((entries) => entries.forEach((e) => fit(e.target)));

let drawing = Promise.resolve();
function render() {
  // Serialise redraws (theme switches can fire while a draw is running).
  drawing = drawing.then(async () => {
    const dark = darkMode.matches;
    const font = pageFont();
    mermaid.initialize({
      startOnLoad: false,
      securityLevel: "strict",
      look: "neo",
      theme: dark ? "neo-dark" : "neo",
      fontFamily: font.family,
      themeVariables: { fontFamily: font.family, fontSize: `${font.size}px` },
      flowchart: { useMaxWidth: false },
      sequence: { useMaxWidth: false },
    });
    for (const { el, source } of diagrams) {
      el.removeAttribute("data-processed");      // allow mermaid to draw it again
      el.textContent = dark ? toDark(source) : source;
    }
    await mermaid.run({ nodes: diagrams.map((d) => d.el) });
    diagrams.forEach((d) => { fit(d.el); resized.observe(d.el); });
  });
  return drawing;
}

darkMode.addEventListener("change", render);
await document.fonts.ready;   // measure text with the real page font, not a fallback
await render();
