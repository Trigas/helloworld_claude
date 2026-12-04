// Two-column layout for the GitHub Pages site: a navigation sidebar built
// from the page's headings (left) and the content filling the rest (right).

const main = document.querySelector("main#content, .main-content");
const headings = main ? [...main.querySelectorAll("h2[id], h3[id]")] : [];

if (main && headings.length) {
  // --- Sidebar --------------------------------------------------------------
  const nav = document.createElement("nav");
  nav.className = "toc";
  nav.setAttribute("aria-label", "Contents");

  const title = document.createElement("div");
  title.className = "toc-title";
  title.textContent = "Contents";
  nav.append(title);

  const list = document.createElement("ul");
  const links = new Map();
  for (const h of headings) {
    const li = document.createElement("li");
    li.className = h.tagName.toLowerCase();
    const a = document.createElement("a");
    a.href = `#${h.id}`;
    a.textContent = h.textContent;
    li.append(a);
    list.append(li);
    links.set(h, a);
  }
  nav.append(list);

  // --- Toggle button for narrow screens -----------------------------------
  const toggle = document.createElement("button");
  toggle.className = "toc-toggle";
  toggle.type = "button";
  toggle.setAttribute("aria-expanded", "false");
  toggle.textContent = "☰ Contents";

  // --- Grid: [sidebar | content] ------------------------------------------
  const shell = document.createElement("div");
  shell.className = "shell";
  main.before(shell);
  shell.append(toggle, nav, main);

  toggle.addEventListener("click", () => {
    const open = shell.classList.toggle("open");
    toggle.setAttribute("aria-expanded", String(open));
  });
  // On narrow screens, close the menu after picking a section.
  nav.addEventListener("click", (e) => {
    if (e.target.closest("a")) {
      shell.classList.remove("open");
      toggle.setAttribute("aria-expanded", "false");
    }
  });

  // --- Highlight the section being read -----------------------------------
  let active = null;
  const setActive = (h) => {
    if (active === h) return;
    links.get(active)?.classList.remove("active");
    active = h;
    const a = links.get(h);
    a.classList.add("active");
    // Keep the active link visible by scrolling the sidebar only (never the page).
    const link = a.getBoundingClientRect();
    const box = nav.getBoundingClientRect();
    if (link.top < box.top || link.bottom > box.bottom) {
      nav.scrollTop += link.top - box.top - box.height / 3;
    }
  };
  const observer = new IntersectionObserver(
    (entries) => {
      const visible = entries.filter((e) => e.isIntersecting).map((e) => e.target);
      if (visible.length) setActive(visible[0]);
    },
    { rootMargin: "0px 0px -70% 0px" }
  );
  headings.forEach((h) => observer.observe(h));
  setActive(headings[0]);
}
