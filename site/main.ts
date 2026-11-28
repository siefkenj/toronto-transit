// The web page's script. The page is Typst's HTML export of the report (see build.sh);
// this adds what a static export cannot: tables that scroll sideways on a phone, charts
// that open full screen when tapped, and the current section highlighted in the contents.
import "./style.css";

/** Wrap each table in a box that scrolls sideways, so a wide table never widens the page. */
function wrapTables(): void {
  for (const table of document.querySelectorAll<HTMLTableElement>("main table")) {
    if (table.parentElement?.classList.contains("table-scroll")) continue;
    const box = document.createElement("div");
    box.className = "table-scroll";
    table.replaceWith(box);
    box.append(table);
  }
}

/** On a phone, say that a wide chart scrolls and can be opened full screen. */
function addChartHints(): void {
  for (const frame of document.querySelectorAll<HTMLElement>(".chart-frame")) {
    const hint = document.createElement("p");
    hint.className = "chart-hint";
    hint.textContent = "Swipe to see the whole chart, or tap to enlarge.";
    frame.after(hint);
  }
}

/** A tap (or Enter) on a chart opens it full screen, where it can be pinch-zoomed and scrolled. */
function setUpZoom(): void {
  const dialog = document.createElement("dialog");
  dialog.className = "zoom";
  dialog.setAttribute("aria-label", "Chart");
  const close = document.createElement("button");
  close.className = "zoom-close";
  close.type = "button";
  close.textContent = "Close ✕";
  const body = document.createElement("div");
  body.className = "zoom-body";
  dialog.append(close, body);
  document.body.append(dialog);

  const shut = () => {
    dialog.close();
    body.replaceChildren();
  };
  close.addEventListener("click", shut);
  dialog.addEventListener("cancel", () => body.replaceChildren());
  dialog.addEventListener("click", (event) => {
    if (event.target === dialog) shut();
  });

  const open = (frame: HTMLElement) => {
    const svg = frame.querySelector("svg");
    if (!svg) return;
    body.replaceChildren(svg.cloneNode(true));
    dialog.showModal();
    body.scrollTo(0, 0);
  };

  for (const frame of document.querySelectorAll<HTMLElement>(".chart-frame")) {
    let moved = false;
    // A swipe that scrolls the chart sideways is not a tap.
    frame.addEventListener("pointerdown", () => (moved = false));
    frame.addEventListener("scroll", () => (moved = true), { passive: true });
    frame.addEventListener("click", () => {
      if (!moved) open(frame);
    });
    frame.addEventListener("keydown", (event) => {
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        open(frame);
      }
    });
  }
}

/** Highlight the section being read in the contents; on a phone, close the contents after a jump. */
function setUpContents(): void {
  const toc = document.querySelector<HTMLDetailsElement>("details.toc");
  if (!toc) return;
  const narrow = window.matchMedia("(max-width: 69.99rem)");
  if (narrow.matches) toc.open = false;
  narrow.addEventListener("change", (e) => (toc.open = !e.matches));
  toc.addEventListener("click", (event) => {
    if ((event.target as HTMLElement).closest("a") && narrow.matches) toc.open = false;
  });

  const links = new Map<string, HTMLAnchorElement>();
  for (const a of toc.querySelectorAll<HTMLAnchorElement>("a[href^='#']")) {
    links.set(decodeURIComponent(a.hash.slice(1)), a);
  }
  const headings = [...document.querySelectorAll<HTMLElement>("main h2[id], main h3[id]")].filter((h) =>
    links.has(h.id),
  );
  let current: HTMLAnchorElement | undefined;
  const observer = new IntersectionObserver(
    (entries) => {
      const visible = entries.filter((e) => e.isIntersecting).map((e) => e.target as HTMLElement);
      if (visible.length === 0) return;
      const a = links.get(visible[0].id);
      if (a && a !== current) {
        current?.classList.remove("current");
        a.classList.add("current");
        current = a;
      }
    },
    { rootMargin: "-10% 0px -75% 0px" },
  );
  headings.forEach((h) => observer.observe(h));
}

wrapTables();
addChartHints();
setUpZoom();
setUpContents();
