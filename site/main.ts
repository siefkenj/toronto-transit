// The web page's script. The page is Typst's HTML export of the report (see build.sh);
// this adds what a static export cannot: tables that scroll sideways on a phone, charts
// that open full screen when tapped, the current section highlighted in the contents, and
// the usage-year slider, which swaps in another year's version of the text.
import "./style.css";

/** Wrap each table in a box that scrolls sideways, so a wide table never widens the page. */
function wrapTables(root: ParentNode): void {
  for (const table of root.querySelectorAll<HTMLTableElement>("table")) {
    if (table.parentElement?.classList.contains("table-scroll")) continue;
    const box = document.createElement("div");
    box.className = "table-scroll";
    table.replaceWith(box);
    box.append(table);
  }
}

/** On a phone, say that a wide chart scrolls and can be opened full screen. */
function addChartHints(root: ParentNode): void {
  // Charts that fit the screen (the panels of a chart of panels, class "fits") need no hint.
  for (const frame of root.querySelectorAll<HTMLElement>(".chart-frame:not(.fits)")) {
    if (frame.nextElementSibling?.classList.contains("chart-hint")) continue;
    const hint = document.createElement("p");
    hint.className = "chart-hint";
    hint.textContent = "Swipe to see the whole chart, or tap to enlarge.";
    frame.after(hint);
  }
}

/** A tap (or Enter) on a chart opens it full screen, where it can be pinch-zoomed and scrolled; another tap closes it.
 * Returns the function that makes the charts in a piece of the page open it. */
function setUpZoom(): (root: ParentNode) => void {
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
  dialog.addEventListener("cancel", () => body.replaceChildren());
  // A click or tap anywhere in the viewer (the chart, the space around it, or the close button) zooms back out;
  // a swipe that scrolls the enlarged chart does not.
  let moved = false;
  body.addEventListener("pointerdown", () => (moved = false));
  body.addEventListener("scroll", () => (moved = true), { passive: true });
  dialog.addEventListener("click", (event) => {
    if (event.target === close || !moved) shut();
  });

  const open = (frame: HTMLElement) => {
    const svg = frame.querySelector("svg");
    if (!svg) return;
    body.replaceChildren(svg.cloneNode(true));
    dialog.showModal();
    body.scrollTo(0, 0);
  };

  return (root) => {
    for (const frame of root.querySelectorAll<HTMLElement>(".chart-frame")) {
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
  };
}

/** Highlight the section being read in the contents; on a phone, close the contents after a jump.
 * Returns the function that follows the headings again after the text has been swapped. */
function setUpContents(): () => void {
  const toc = document.querySelector<HTMLDetailsElement>("details.toc");
  if (!toc) return () => {};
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
  const follow = () => {
    observer.disconnect();
    for (const h of document.querySelectorAll<HTMLElement>("main h2[id], main h3[id]")) {
      if (links.has(h.id)) observer.observe(h);
    }
  };
  follow();
  return follow;
}

/** Keep the CSS's --bar at the sticky top bar's real height (it grows when the year slider wraps on a phone). */
function trackTopBar(): void {
  const bar = document.querySelector<HTMLElement>(".topbar");
  if (!bar) return;
  const set = () => document.documentElement.style.setProperty("--bar", `${bar.offsetHeight}px`);
  new ResizeObserver(set).observe(bar);
  set();
}

/** A link to something in a toggle's hidden view (a figure in the section's other version) switches that view in
 * first, so the jump lands on it. Also for the address's own #target when the page opens. */
function revealLinkTargets(): void {
  const reveal = (id: string) => {
    const view = id ? document.getElementById(id)?.closest<HTMLElement>(".toggle-view") : null;
    const input = view?.parentElement?.querySelector<HTMLInputElement>(":scope > .toggle-input");
    if (view && input) input.checked = view.classList.contains("toggle-detail");
  };
  document.addEventListener("click", (event) => {
    const a = (event.target as HTMLElement).closest<HTMLAnchorElement>("a[href^='#']");
    if (a) reveal(decodeURIComponent(a.hash.slice(1)));
  });
  reveal(decodeURIComponent(location.hash.slice(1)));
}

// ---------- the usage-year slider ----------

/** The elements the reader's place is measured against when the text is swapped. */
const BLOCKS = "main h2, main h3, main h4, main p, main li, main figure, main table, main aside";
const HEADINGS = new Set(["H2", "H3", "H4"]);

interface Place {
  heading: string | null; // the id of the last heading at or above the first visible block
  after: number; // how many blocks after that heading the first visible block is
  index: number; // the first visible block's index in the whole text (when there is no heading)
  top: number; // where that block's top was on the screen
}

/** Where the reader is: the first block at least partly below the top bar. */
function placeOf(): Place | null {
  const bar = document.querySelector<HTMLElement>(".topbar")?.offsetHeight ?? 0;
  const blocks = [...document.querySelectorAll<HTMLElement>(BLOCKS)];
  const index = blocks.findIndex((b) => b.getBoundingClientRect().bottom > bar);
  if (index < 0) return null;
  let h = index;
  while (h >= 0 && !(HEADINGS.has(blocks[h].tagName) && blocks[h].id)) h--;
  return {
    heading: h >= 0 ? blocks[h].id : null,
    after: index - h,
    index,
    top: blocks[index].getBoundingClientRect().top,
  };
}

/** Scroll the new text so that the same block is where the old one was. */
function restorePlace(place: Place): void {
  const blocks = [...document.querySelectorAll<HTMLElement>(BLOCKS)];
  let i = place.index;
  if (place.heading) {
    const h = blocks.findIndex((b) => b.id === place.heading);
    if (h >= 0) i = h + place.after;
  }
  const target = blocks[Math.min(i, blocks.length - 1)];
  if (target) window.scrollBy(0, target.getBoundingClientRect().top - place.top);
}

/** Each year on the slider has its own version of the page: index.html for the default year and year-<year>.html for
 * the others (build.sh). Moving the slider fetches that year's page and swaps its text into this one, keeping the
 * reader's place; the address keeps the year (?year=2022). The years too sparse in data are on the track but
 * skipped: the slider jumps over them and says why. */
function setUpYearSlider(refresh: (root: HTMLElement) => void): void {
  const control = document.querySelector<HTMLElement>(".year-control");
  const input = control?.querySelector<HTMLInputElement>("#year-input");
  const shown = control?.querySelector<HTMLOutputElement>("#year-value");
  const note = control?.querySelector<HTMLElement>("#year-note");
  if (!control || !input || !shown || !note) return;
  const years = (control.dataset.years ?? "").split(",").filter(Boolean).map(Number);
  const gaps = (control.dataset.gaps ?? "").split(",").filter(Boolean).map(Number);
  const defaultYear = Number(control.dataset.default);
  let showing = Number(control.dataset.year); // the year whose text is on the page
  let wanted = showing; // the year the reader last chose
  let last = showing; // the slider's last position that is a year with data

  const pageFor = (year: number) => (year === defaultYear ? "index.html" : `year-${year}.html`);
  const pages = new Map<number, Promise<Document>>();
  const fetchPage = (year: number): Promise<Document> => {
    let page = pages.get(year);
    if (!page) {
      page = fetch(pageFor(year))
        .then((r) => {
          if (!r.ok) throw new Error(`${r.status}`);
          return r.text();
        })
        .then((html) => new DOMParser().parseFromString(html, "text/html"));
      page.catch(() => pages.delete(year));
      pages.set(year, page);
    }
    return page;
  };

  let noteHtml = note.innerHTML;
  let flashTimer: ReturnType<typeof setTimeout> | undefined;
  const flash = (message: string) => {
    note.textContent = message;
    note.classList.add("is-flash");
    clearTimeout(flashTimer);
    flashTimer = setTimeout(() => {
      note.innerHTML = noteHtml;
      note.classList.remove("is-flash");
    }, 3000);
  };
  const gapText =
    gaps.length > 1 ? `${gaps[0]}–${gaps[gaps.length - 1]}` : gaps.length === 1 ? `${gaps[0]}` : "";

  /** A year with data: the one asked for, or, for a skipped year, the next one in the direction of travel (a key
   * press). While the slider is being dragged, the nearest year with data to the pointer instead: the browser keeps
   * reporting the year under the pointer, and the direction of travel would flip with each report. */
  const withData = (year: number, from: number): number => {
    if (years.includes(year)) return year;
    if (dragging) {
      const d = Math.min(...years.map((y) => Math.abs(y - year)));
      const nearest = years.filter((y) => Math.abs(y - year) === d);
      return nearest.length === 1 ? nearest[0] : (nearest.find((y) => Math.sign(y - year) === Math.sign(from - year)) ?? nearest[0]);
    }
    const ahead = years.filter((y) => (year > from ? y > year : y < year));
    if (ahead.length === 0) return from;
    return year > from ? Math.min(...ahead) : Math.max(...ahead);
  };
  let dragging = false;
  input.addEventListener("pointerdown", () => (dragging = true));
  for (const end of ["pointerup", "pointercancel"]) window.addEventListener(end, () => (dragging = false));

  const swapIn = (doc: Document, year: number) => {
    const main = document.querySelector<HTMLElement>("main");
    const next = doc.querySelector("main");
    if (!main || !next) return;
    const place = placeOf();
    // The charts' "show more" switches stay as the reader left them.
    const switched = [...main.querySelectorAll<HTMLInputElement>(".toggle-input:checked")].map((t) => t.id);
    main.replaceChildren(...[...next.childNodes].map((n) => document.importNode(n, true)));
    for (const id of switched) {
      const t = document.getElementById(id) as HTMLInputElement | null;
      if (t) t.checked = true;
    }
    refresh(main);
    if (place) restorePlace(place);
    const nextNote = doc.querySelector("#year-note");
    if (nextNote) noteHtml = nextNote.innerHTML;
    if (!note.classList.contains("is-flash")) note.innerHTML = noteHtml;
    control.dataset.year = String(year);
    showing = year;
    const url = new URL(location.href);
    if (year === defaultYear) url.searchParams.delete("year");
    else url.searchParams.set("year", String(year));
    history.replaceState(history.state, "", url);
  };

  const show = async (year: number) => {
    wanted = year;
    if (year === showing) {
      control.classList.remove("is-loading");
      return;
    }
    control.classList.add("is-loading");
    let doc: Document;
    try {
      doc = await fetchPage(year);
    } catch {
      if (wanted === year) {
        control.classList.remove("is-loading");
        flash(`The ${year} version could not be loaded.`);
      }
      return;
    }
    if (wanted !== year) return; // the reader has moved on to another year
    swapIn(doc, year);
    control.classList.remove("is-loading");
  };

  let loadTimer: ReturnType<typeof setTimeout> | undefined;
  input.addEventListener("input", () => {
    const asked = Number(input.value);
    const year = withData(asked, last);
    if (year !== asked) {
      input.value = String(year);
      // Said once on entering the skipped years, not again with every move of the pointer within them.
      if (year !== last || !note.classList.contains("is-flash")) {
        flash(`${gapText} skipped: there is not enough data on road traffic in those years.`);
      }
    }
    last = year;
    shown.value = String(year);
    // While the slider is dragged, load the year it rests on.
    clearTimeout(loadTimer);
    loadTimer = setTimeout(() => void show(year), 250);
  });
  input.addEventListener("change", () => {
    clearTimeout(loadTimer);
    void show(Number(input.value));
  });
  // Fetch a year's page as soon as the reader reaches for the slider, so the first move is quick.
  const warm = () => {
    for (const y of years) if (Math.abs(y - showing) <= 3) void fetchPage(y).catch(() => {});
  };
  input.addEventListener("pointerenter", warm, { once: true });
  input.addEventListener("focus", warm, { once: true });

  // A link to another year (?year=2022) opens on that year.
  const asked = Number(new URL(location.href).searchParams.get("year"));
  if (years.includes(asked) && asked !== showing) {
    input.value = String(asked);
    shown.value = String(asked);
    last = asked;
    void show(asked);
  }
}

const bindZoom = setUpZoom();
const followHeadings = setUpContents();
const refresh = (root: HTMLElement) => {
  wrapTables(root);
  addChartHints(root);
  bindZoom(root);
  followHeadings();
};
refresh(document.querySelector<HTMLElement>("main") ?? document.body);
trackTopBar();
revealLinkTargets();
setUpYearSlider(refresh);
