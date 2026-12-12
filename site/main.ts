// The web page's script. The page is Typst's HTML export of the report (see build.sh);
// this adds what a static export cannot: tables that scroll sideways on a phone, charts
// that open full screen when tapped, the current section highlighted in the contents, a
// citation's sources in a pop-up, and the usage-year slider, which swaps in another year's
// version of the text.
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

/** A tap (or Enter) on a chart opens it full screen, fitted to the screen whatever its shape. There it zooms (pinch,
 * the mouse wheel or a trackpad pinch, double-tap or double-click, + and −) and pans (one finger, click-and-drag, the
 * arrow keys), and never leaves the screen: a chart smaller than the screen stays centred, a larger one keeps its
 * edges at the screen's. A tap or click without zooming in closes it, as do the Close button and Escape.
 * Returns the function that makes the charts in a piece of the page open it. */
function setUpZoom(): (root: ParentNode) => void {
  const dialog = document.createElement("dialog");
  dialog.className = "zoom";
  dialog.setAttribute("aria-label", "Chart (drag to pan, pinch or scroll to zoom)");
  const close = document.createElement("button");
  close.className = "zoom-close";
  close.type = "button";
  close.textContent = "Close ✕";
  const stage = document.createElement("div");
  stage.className = "zoom-body";
  dialog.append(close, stage);
  document.body.append(dialog);

  const MAX = 8; // the most it zooms in, times the fitted size
  const TAP = 8; // px a tap may move and still be a tap
  let svg: SVGSVGElement | null = null;
  let aspect = 1; // the chart's width / height
  let baseW = 0; // its fitted size, px
  let baseH = 0;
  let s = 1; // zoom, times the fitted size
  let x = 0; // its top-left corner in the stage, px
  let y = 0;

  const draw = () => {
    if (svg) svg.style.transform = `translate(${x}px, ${y}px) scale(${s})`;
    stage.classList.toggle("zoomed", s > 1.001);
  };
  // Keep the chart on the screen: centred along a side it is shorter than, its edges at the screen's along a side it
  // is longer than.
  const clamp = () => {
    const pad = 8;
    const [vw, vh] = [stage.clientWidth, stage.clientHeight];
    const [cw, ch] = [baseW * s, baseH * s];
    x = cw <= vw - 2 * pad ? (vw - cw) / 2 : Math.min(pad, Math.max(vw - cw - pad, x));
    y = ch <= vh - 2 * pad ? (vh - ch) / 2 : Math.min(pad, Math.max(vh - ch - pad, y));
  };
  // Fit the whole chart in the screen, below the Close button.
  const fit = () => {
    const top = close.offsetHeight + 16;
    const [vw, vh] = [stage.clientWidth - 16, stage.clientHeight - top - 8];
    baseW = Math.min(vw, vh * aspect);
    baseH = baseW / aspect;
    if (svg) Object.assign(svg.style, { width: `${baseW}px`, height: `${baseH}px` });
    s = 1;
    x = (stage.clientWidth - baseW) / 2;
    y = top + (vh - baseH) / 2;
    draw();
  };
  // Zoom by f about the point (px, py) of the stage, which stays where it is.
  const zoomAt = (f: number, px: number, py: number) => {
    const next = Math.min(MAX, Math.max(1, s * f));
    x = px - ((px - x) * next) / s;
    y = py - ((py - y) * next) / s;
    s = next;
    if (s === 1) fit();
    else {
      clamp();
      draw();
    }
  };
  const local = (e: { clientX: number; clientY: number }) => {
    const r = stage.getBoundingClientRect();
    return { x: e.clientX - r.left, y: e.clientY - r.top };
  };

  const shut = () => {
    if (dialog.open) dialog.close();
  };
  dialog.addEventListener("close", () => {
    clearTimeout(tapTimer);
    stage.replaceChildren();
    svg = null;
  });
  close.addEventListener("click", shut);

  // Pointers: one drags, two pinch. A tap is one pointer that barely moved; a second tap soon after at the same
  // place zooms in there (or back out); a lone tap while not zoomed in closes the viewer.
  const pts = new Map<number, { x: number; y: number }>();
  let downAt = { x: 0, y: 0 };
  let moved = false;
  let multi = false;
  let lastTap = { t: 0, x: 0, y: 0 };
  let tapTimer = 0;
  const pair = () => {
    const [a, b] = [...pts.values()];
    return { mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2, d: Math.hypot(a.x - b.x, a.y - b.y) || 1 };
  };
  let prev = { mx: 0, my: 0, d: 1 };
  stage.addEventListener("pointerdown", (e) => {
    if (e.button > 0) return;
    stage.setPointerCapture(e.pointerId);
    const p = local(e);
    pts.set(e.pointerId, p);
    if (pts.size === 1) {
      downAt = p;
      moved = false;
      multi = false;
    } else {
      multi = true;
      prev = pair();
    }
    stage.classList.toggle("dragging", true);
  });
  stage.addEventListener("pointermove", (e) => {
    const old = pts.get(e.pointerId);
    if (!old) return;
    const p = local(e);
    pts.set(e.pointerId, p);
    if (Math.hypot(p.x - downAt.x, p.y - downAt.y) > TAP) moved = true;
    if (pts.size === 1) {
      x += p.x - old.x;
      y += p.y - old.y;
      clamp();
      draw();
    } else if (pts.size >= 2) {
      const now = pair();
      x += now.mx - prev.mx;
      y += now.my - prev.my;
      zoomAt(now.d / prev.d, now.mx, now.my);
      prev = now;
    }
  });
  const lift = (e: PointerEvent) => {
    if (!pts.delete(e.pointerId)) return;
    if (pts.size >= 2) prev = pair();
    if (pts.size > 0) return;
    stage.classList.toggle("dragging", false);
    if (e.type !== "pointerup" || moved || multi) return;
    const p = local(e);
    const t = performance.now();
    if (t - lastTap.t < 300 && Math.hypot(p.x - lastTap.x, p.y - lastTap.y) < 30) {
      // a double tap: zoom in there, or back out
      clearTimeout(tapTimer);
      lastTap.t = 0;
      if (s > 1.001) fit();
      else zoomAt(2.5, p.x, p.y);
      return;
    }
    lastTap = { t, x: p.x, y: p.y };
    clearTimeout(tapTimer);
    if (s <= 1.001) tapTimer = window.setTimeout(shut, 300);
  };
  stage.addEventListener("pointerup", lift);
  stage.addEventListener("pointercancel", lift);
  // The wheel (and a trackpad pinch, which browsers report as the wheel with Ctrl) zooms about the pointer.
  stage.addEventListener(
    "wheel",
    (e) => {
      e.preventDefault();
      const p = local(e);
      const unit = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? stage.clientHeight : 1;
      zoomAt(Math.exp(-e.deltaY * unit * (e.ctrlKey ? 0.01 : 0.002)), p.x, p.y);
    },
    { passive: false },
  );
  dialog.addEventListener("keydown", (e) => {
    const [cx, cy] = [stage.clientWidth / 2, stage.clientHeight / 2];
    const step = 60;
    const keys: Record<string, () => void> = {
      "+": () => zoomAt(1.5, cx, cy),
      "=": () => zoomAt(1.5, cx, cy),
      "-": () => zoomAt(1 / 1.5, cx, cy),
      "0": fit,
      ArrowLeft: () => (x += step),
      ArrowRight: () => (x -= step),
      ArrowUp: () => (y += step),
      ArrowDown: () => (y -= step),
    };
    const act = keys[e.key];
    if (!act) return;
    e.preventDefault();
    act();
    if (e.key.startsWith("Arrow")) {
      clamp();
      draw();
    }
  });
  // A turned phone or a resized window fits the chart again.
  window.addEventListener("resize", () => {
    if (dialog.open) fit();
  });

  const open = (frame: HTMLElement) => {
    const original = frame.querySelector("svg");
    if (!original) return;
    svg = original.cloneNode(true) as SVGSVGElement;
    const vb = svg.viewBox.baseVal;
    const r = original.getBoundingClientRect();
    aspect = vb && vb.width && vb.height ? vb.width / vb.height : r.width / r.height || 1;
    stage.replaceChildren(svg);
    pts.clear();
    dialog.showModal();
    fit();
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

/** A citation shows its works' entries from the reference list in a pop-up beside it: on hover or keyboard focus,
 * or on a tap (a tap no longer jumps to the reference list; the pop-up's numbers do). A citation on words
 * (`cited` in report/layout.typ, a span.cited) shows every work it cites: the first is its link, the rest are
 * in a hidden span after it, with the supplement ("ch. 12"). Returns the function that closes the pop-up. */
function setUpCitations(): () => void {
  const pop = document.createElement("div");
  pop.className = "cite-pop";
  pop.id = "cite-pop";
  pop.setAttribute("role", "dialog");
  pop.setAttribute("aria-label", "Sources");
  pop.hidden = true;
  document.body.append(pop);

  const REF = "a[role='doc-biblioref']";
  let anchor: HTMLAnchorElement | null = null; // the link the pop-up is showing
  let touch = false; // the last pointer was a finger or a pen
  let showTimer = 0;
  let hideTimer = 0;

  const refOf = (t: EventTarget | null) => (t instanceof Element ? t.closest<HTMLAnchorElement>(REF) : null);
  const entryFor = (a: HTMLAnchorElement, supplement: string) => {
    const li = document.getElementById(decodeURIComponent(a.hash.slice(1)));
    if (!li) return null;
    const entry = document.createElement("div");
    entry.className = "cite-pop-entry";
    entry.append(...[...li.childNodes].map((n) => n.cloneNode(true)));
    // The entry's number links to it in the reference list, where its own link went back to the text.
    const back = entry.querySelector<HTMLAnchorElement>(".prefix a");
    if (back) {
      back.href = `#${li.id}`;
      back.removeAttribute("role");
    }
    if (supplement) {
      const s = document.createElement("span");
      s.className = "cite-pop-supplement";
      s.textContent = supplement;
      entry.append(" ", s);
    }
    return entry;
  };

  const show = (a: HTMLAnchorElement) => {
    clearTimeout(hideTimer);
    if (anchor === a && !pop.hidden) return;
    const group = a.closest<HTMLElement>(".cited");
    const links = group ? [...group.querySelectorAll<HTMLAnchorElement>(REF)] : [a];
    const supplement = group?.querySelector(".cited-supplement")?.textContent?.trim() ?? "";
    const seen = new Set<string>();
    const entries = links.flatMap((l, i) => {
      if (seen.has(l.hash)) return [];
      seen.add(l.hash);
      return entryFor(l, i === 0 ? supplement : "") ?? [];
    });
    if (entries.length === 0) return;
    pop.replaceChildren(...entries);
    anchor = a;
    a.setAttribute("aria-describedby", pop.id);
    pop.hidden = false;
    place(a);
  };
  const hide = () => {
    clearTimeout(showTimer);
    clearTimeout(hideTimer);
    anchor?.removeAttribute("aria-describedby");
    anchor = null;
    pop.hidden = true;
  };
  // Below the link, or above it where there is more room there; inside the page's width.
  const place = (a: HTMLAnchorElement) => {
    // A link broken over two lines has a box on each: the pop-up goes under the last or over the first.
    const rects = a.getClientRects();
    const first = rects[0] ?? a.getBoundingClientRect();
    const last = rects[rects.length - 1] ?? first;
    const gap = 6;
    const margin = 8;
    const bar = document.querySelector<HTMLElement>(".topbar")?.offsetHeight ?? 0;
    const below = window.innerHeight - last.bottom - gap - margin;
    const above = first.top - bar - gap - margin;
    pop.style.maxHeight = "";
    const up = below < pop.offsetHeight && above > below;
    pop.style.maxHeight = `min(22rem, 60vh, ${Math.max(up ? above : below, 120)}px)`; // it scrolls inside
    const h = pop.offsetHeight;
    const left = Math.max(
      margin,
      Math.min(last.left, document.documentElement.clientWidth - pop.offsetWidth - margin),
    );
    const top = up ? first.top - h - gap : last.bottom + gap;
    pop.style.left = `${left + window.scrollX}px`;
    pop.style.top = `${top + window.scrollY}px`;
  };

  document.addEventListener("pointerdown", (e) => {
    touch = e.pointerType !== "mouse";
    if (!pop.hidden && !pop.contains(e.target as Node) && !refOf(e.target)) hide();
  });
  document.addEventListener("pointerover", (e) => {
    if (e.pointerType !== "mouse") return;
    const a = refOf(e.target);
    if (a) {
      clearTimeout(hideTimer);
      clearTimeout(showTimer);
      showTimer = window.setTimeout(() => show(a), 150);
    } else if (pop.contains(e.target as Node)) {
      clearTimeout(hideTimer);
    }
  });
  document.addEventListener("pointerout", (e) => {
    if (e.pointerType !== "mouse") return;
    const to = e.relatedTarget as Node | null;
    const from = e.target as Node;
    if (!(refOf(from) || pop.contains(from))) return;
    if (to && (pop.contains(to) || (anchor && refOf(to) === anchor))) return;
    clearTimeout(showTimer);
    hideTimer = window.setTimeout(hide, 250);
  });
  document.addEventListener("click", (e) => {
    const a = refOf(e.target);
    if (!a || pop.contains(a)) return;
    if (!touch) return hide(); // a click jumps to the reference list
    e.preventDefault();
    e.stopImmediatePropagation();
    if (anchor === a && !pop.hidden) hide();
    else show(a);
  }, true);
  document.addEventListener("focusin", (e) => {
    const a = refOf(e.target);
    // Only keyboard focus: a tap focuses the link too, and the tap itself opens the pop-up.
    if (a && !pop.contains(a) && a.matches(":focus-visible")) show(a);
  });
  document.addEventListener("focusout", (e) => {
    const to = e.relatedTarget as Node | null;
    if (pop.hidden || (to && (pop.contains(to) || to === anchor))) return;
    if (refOf(e.target) || pop.contains(e.target as Node)) hide();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key !== "Escape" || pop.hidden) return;
    const a = anchor;
    hide();
    if (a && pop.contains(document.activeElement)) a.focus();
  });
  window.addEventListener("resize", hide);
  // A jump to the reference list from the pop-up closes it.
  pop.addEventListener("click", (e) => {
    if ((e.target as Element).closest("a[href^='#']")) hide();
  });
  return hide;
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
const hideCitation = setUpCitations();
const refresh = (root: HTMLElement) => {
  wrapTables(root);
  addChartHints(root);
  bindZoom(root);
  followHeadings();
  hideCitation();
};
refresh(document.querySelector<HTMLElement>("main") ?? document.body);
trackTopBar();
revealLinkTargets();
setUpYearSlider(refresh);
