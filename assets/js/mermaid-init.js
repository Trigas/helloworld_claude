// Draw ```mermaid code blocks as diagrams on the GitHub Pages site
// (github.com renders them natively; Jekyll does not).
// Pinned version: upgrade on purpose only.
import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@12.4.1/dist/mermaid.esm.min.mjs";

for (const block of document.querySelectorAll("div.language-mermaid, pre > code.language-mermaid")) {
  const host = block.tagName === "CODE" ? block.parentElement : block;
  const diagram = document.createElement("div");
  diagram.className = "mermaid";
  diagram.textContent = block.textContent;
  host.replaceWith(diagram);
}
mermaid.initialize({ startOnLoad: false, securityLevel: "strict" });
await mermaid.run({ querySelector: ".mermaid" });
