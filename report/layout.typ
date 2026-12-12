// The report's look in the PDF and on the web page: page setup, type, show rules, the web page around the text, and
// the pieces the text uses (transparency grades, callouts, the "optimal conditions" styling, benchmark panels). The
// report applies it with #show: report-layout.with(meta) and starts with #title-page(meta), where meta holds its
// title, subtitle, abstract and the other names (see "the report's title, names and date" there).
#import "lib.typ": *

// ---------- transparency grade badge ----------
#let grade-names = (
  A: "From data",
  B: "From data, split by us",
  C: "Partly estimated",
  D: "Estimated",
)
#let grade-colors = (
  A: rgb("#1b7f3b"),
  B: rgb("#6a9a1f"),
  C: rgb("#c27c0e"),
  D: rgb("#b3261e"),
)
#let g(letter) = context if target() == "html" {
  html.elem("span", attrs: (class: "grade grade-" + letter, title: grade-names.at(letter)), letter)
} else {
  box(
    fill: grade-colors.at(letter),
    inset: (x: 3.5pt, y: 1.5pt),
    radius: 2pt,
    baseline: 0pt, // the letter on the text's baseline (the pill reaches below it)
    text(font: "Fira Sans", size: 7.5pt, weight: "bold", fill: white, letter),
  )
}

#let callout(title, body, color: luma(90)) = context if target() == "html" {
  html.elem("aside", attrs: (class: "callout", style: "--c: " + color.to-hex()), {
    html.elem("p", attrs: (class: "callout-title"), title)
    body
  })
} else {
  block(
    width: 100%,
    inset: 9pt,
    radius: 3pt,
    stroke: (left: 2.5pt + color),
    fill: color.lighten(93%),
  )[
    #text(font: "Fira Sans", weight: "semibold", size: 9.5pt, fill: color, title)
    #v(-0.3em)
    #body
  ]
}

#let tot(body) = text(weight: "bold", body)

// ---------- citations on the words they back ----------
// #cited(<key>, <key2>, supplement: [ch. 12])[6.7 million]: in the PDF, the words and then the citation,
// "6.7 million (Statistics Canada, 2022 [95])"; on the web page, the words themselves are the link to the first work's
// entry in the reference list, and the rest of the works (and the supplement) are in a hidden span after it, which
// the page's pop-up reads (site/main.ts). Where a citation must be spelled out (a figure's "Sources:"), use @key.
// The web page takes Typst's own citation of the first work, so the reference list and its back-links still work,
// and puts the words in its link in place of "Author" (form "author" has no parentheses around the link).
#let cited(..args, body) = context {
  let keys = args.pos()
  let supplement = args.named().at("supplement", default: none)
  if target() == "html" {
    html.elem("span", attrs: (class: "cited"), {
      {
        show link: it => if it.body == body { it } else { link(it.dest, body) }
        cite(keys.first(), form: "author")
      }
      if keys.len() > 1 or supplement != none {
        html.elem("span", attrs: (hidden: ""), {
          if supplement != none { html.elem("span", attrs: (class: "cited-supplement"), supplement) }
          for k in keys.slice(1) { cite(k) }
        })
      }
    })
  } else {
    [#body ]
    cite(keys.first(), supplement: supplement)
    for k in keys.slice(1) { cite(k) }
  }
}



// ---------- "optimal conditions" (fantasy) styling ----------
#let fantasy = rgb("#fde4ec")
#let fantasy-edge = rgb("#e7a1bb")
#let fantasy-box(body) = context if target() == "html" {
  html.elem("div", attrs: (class: "fantasy"), body)
} else {
  block(width: 100%, fill: fantasy, stroke: 0.6pt + fantasy-edge, radius: 4pt, inset: 8pt, body)
}
#let opt-tag = box(
  fill: fantasy,
  stroke: 0.5pt + fantasy-edge,
  inset: (x: 3pt, y: 1pt),
  radius: 2pt,
  baseline: 1pt,
  text(font: "Fira Sans", size: 7pt)[optimal],
)

// ---------- web page (Typst's HTML export; see site/) ----------
// The same source builds the PDF and the web page. On the web page, prose and tables are HTML, so they reflow
// on a phone, and every chart is drawn by Typst's own layout as an inline SVG (`html.frame`) at the PDF's text width.
#let REPO = "https://github.com/siefkenj/toronto-transit"
#let PDF-NAME = "toronto-transit-costs.pdf" // published beside the page by site/build.sh
// The title, subtitle, abstract and the other names come from the report (its `meta`).

// The usage-year slider in the top bar (site/main.ts makes it work). The page has one version per year on it:
// index.html for the default year and year-<year>.html for the others (site/build.sh); the slider swaps the page's
// text in place. Years too sparse in data are on the track but skipped. Positions are fractions of the track, which
// style.css turns into places under the slider's thumb.
#let year-note(U) = {
  let roads = (
    counted: [roads counted 2015–19],
    scaled: [roads estimated from the 2022 cordon count],
    held: [roads estimated (held at 2022)],
  ).at(U.road_basis)
  if U.default [Default, #U.year: subways as counted; #roads.] else [Subways #U.year\; #roads.]
}
#let year-control(U) = {
  let S = U.slider
  let (lo, hi) = (calc.min(..S.years, ..S.gaps), calc.max(..S.years, ..S.gaps))
  let p(y) = str(calc.round((y - lo) / (hi - lo), digits: 4))
  let (g0, g1) = (calc.min(..S.gaps), calc.max(..S.gaps))
  html.elem(
    "div",
    attrs: (
      class: "year-control",
      data-year: str(U.year),
      data-default: str(S.default),
      data-years: S.years.map(str).join(","),
      data-gaps: S.gaps.map(str).join(","),
    ),
    {
      html.elem("label", attrs: ("for": "year-input", class: "year-label"), [Usage year #html.elem(
          "output",
          attrs: (id: "year-value", "for": "year-input"),
          str(U.year),
        )])
      html.elem("div", attrs: (class: "year-track"), {
        html.elem("input", attrs: (
          type: "range",
          id: "year-input",
          min: str(lo),
          max: str(hi),
          step: "1",
          value: str(U.year),
          aria-describedby: "year-note",
        ))
        html.elem(
          "div",
          attrs: (
            class: "year-gap",
            style: "--a: " + p(g0 - 0.5) + "; --b: " + p(g1 + 0.5),
            title: str(g0) + "–" + str(g1) + ": not enough road data",
          ),
          html.elem("span", [no data]),
        )
        html.elem("div", attrs: (class: "year-ticks", aria-hidden: "true"), {
          for y in range(lo, hi + 1) {
            let cls = (
              "year-tick"
                + if y in S.gaps { " is-gap" } else { "" }
                + if y == S.default { " is-default" } else { "" }
            )
            html.elem("span", attrs: (class: cls, style: "--p: " + p(y)), {
              html.elem("span", attrs: (class: "long"), str(y))
              html.elem("span", attrs: (class: "short"), "’" + str(y).slice(2))
            })
          }
        })
      })
      html.elem("p", attrs: (id: "year-note", class: "year-note"), [#year-note(U) #link(
          <usage-year>,
        )[How]])
    },
  )
}

// site/critical.css, without its comments, for the page's <head>.
#let CRITICAL-CSS = (
  read("../site/critical.css").replace(regex("(?s)/\*.*?\*/"), "").replace(regex("\n\s*\n+"), "\n")
)
// ---------- footnotes on the web page ----------
// Typst places footnotes only on pages. On the web page each is a numbered link (its text as the link's tooltip) to
// the section's notes, listed at the end of its top-level section (those before the first heading, after the front
// matter), and each note links back.
// The plain text of some content (a footnote's, for its link's tooltip).
#let plain(c) = {
  if type(c) == str { c } else if c == none { "" } else if c.has("text") { plain(c.text) } else if c.has(
    "children",
  ) { c.children.map(plain).join() } else if c.has("body") { plain(c.body) } else if c.func() == [ ].func() {
    " "
  } else if c.func() == smartquote { if c.at("double", default: true) { "\"" } else { "’" } } else { "" }
}
#let fn-section = counter("fn-section") // the top-level sections so far
#let fn-num(loc) = str(counter(footnote).at(loc).first())
#let fn-ref(it) = {
  let n = fn-num(it.location())
  html.elem("sup", attrs: (class: "fn-ref"), html.elem(
    "a",
    attrs: (
      href: "#fn-" + n,
      id: "fnref-" + n,
      role: "doc-noteref",
      title: plain(it.body).trim(),
      aria-describedby: "fn-" + n,
    ),
    n,
  ))
}
// the notes of the footnotes in the current top-level section
#let fn-notes = context {
  let k = fn-section.get().first()
  let notes = query(footnote).filter(f => fn-section.at(f.location()).first() == k)
  if notes.len() > 0 {
    html.elem("section", attrs: (class: "footnotes", role: "doc-endnotes", aria-label: "Notes"), html.elem(
      "ol",
      notes
        .map(f => {
          let n = fn-num(f.location())
          html.elem("li", attrs: (id: "fn-" + n, value: n), {
            f.body
            [ ]
            html.elem("a", attrs: (href: "#fnref-" + n, role: "doc-backlink", aria-label: "Back to text"), "↩")
          })
        })
        .join(),
    ))
  }
}
// The text with each section's notes inserted before the next top-level heading, as elements of their own: added in
// the heading's show rule they would take its anchor (Typst gives a label's id to the first element shown). Looks
// through the text's sequences and set rules (a set rule wraps the rest of the text: "styled").
#let fn-sections(c) = {
  let f = repr(c.func())
  if f == "sequence" { c.children.map(fn-sections).join() } else if f == "styled" {
    c.func()(fn-sections(c.child), c.styles)
  } else if c.func() == heading and c.at("level", default: auto) in (1, auto) and c.at("depth", default: 1) == 1 {
    fn-notes
    fn-section.step()
    c
  } else { c }
}

#let web-page(meta, doc) = context if target() == "html" {
  html.html(lang: "en", {
    html.head({
      html.meta(charset: "utf-8")
      html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
      html.title(meta.full-title)
      html.meta(name: "description", content: meta.description)
      html.meta(name: "theme-color", content: "#00853f")
      // First-screen styles inline, so the page is laid out from its first paint; the rest loads without blocking
      // it (the print-media trick, with a plain link for browsers without scripts).
      html.elem("style", CRITICAL-CSS)
      html.elem("link", attrs: (
        rel: "stylesheet",
        href: "style.css",
        media: "print",
        onload: "this.media='all'",
      ))
      html.elem("noscript", html.elem("link", attrs: (rel: "stylesheet", href: "style.css")))
      html.link(rel: "icon", href: "favicon.svg", type: "image/svg+xml")
      html.elem("script", attrs: (type: "module", src: "main.js"))
    })
    html.body({
      html.elem("header", attrs: (class: "topbar"), {
        html.elem("a", attrs: (class: "brand", href: "#top"), meta.short-title)
        year-control(meta.usage-year)
        html.elem("nav", attrs: (class: "toplinks", aria-label: "Links"), {
          html.elem("a", attrs: (href: PDF-NAME), [PDF])
          html.elem("a", attrs: (href: REPO), [Source])
        })
      })
      html.elem("div", attrs: (class: "layout"), {
        html.elem("details", attrs: (class: "toc", open: "true"), {
          html.elem("summary", [Contents])
          outline(title: none, depth: 2)
        })
        // On a phone the contents start closed (main.ts keeps them in step with the width). Done here, right after
        // them, so they are closed before the page is first drawn. Double quotes only: the text's show rule turns
        // ' into ’, which would break the script.
        html.elem(
          "script",
          "if (matchMedia(\"(max-width: 69.99rem)\").matches) document.currentScript.previousElementSibling.open = false;",
        )
        html.elem("main", attrs: (id: "top"), {
          // footnotes (see "footnotes on the web page" above): each section's notes before the next one's heading
          show footnote: fn-ref
          fn-sections(doc)
          fn-notes
        })
      })
      html.elem("footer", attrs: (class: "footer"), [
        #meta.status, #meta.date.display("[month repr:long] [year]") · Text and charts #link(
          "https://creativecommons.org/licenses/by/4.0/",
        )[CC BY 4.0] · Built from #link(REPO)[the source] with Typst's HTML export · #link(
          PDF-NAME,
        )[Download the PDF]
      ])
    })
  })
} else { doc }

// ---------- the document: everything above applied to the report's text ----------
#let report-layout(meta, doc) = {
  set document(title: meta.full-title, author: meta.author, date: meta.date)
  // The PDF's pages (the web page has none: a page rule there would only be ignored, with a warning).
  show: doc => context if target() == "paged" {
    set page(
      paper: "us-letter",
      margin: (x: 0.9in, y: 0.85in),
      numbering: "1",
      header: context {
        if counter(page).get().first() > 1 [
          #set text(8pt, fill: luma(110), font: "Fira Sans")
          #meta.short-title: cost per trip (#meta.dollar-year CAD) #h(1fr) #meta.status,
          #meta.date.display(
            "[month repr:short] [year]",
          )
        ]
      },
    )
    doc
  } else { doc }
  set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
  set par(justify: true, leading: 0.62em, spacing: 1.05em)
  set heading(numbering: "1.1")
  show heading: set text(font: "Fira Sans", weight: "semibold")
  show heading.where(level: 1): it => context if target() == "html" { it } else {
    v(0.6em)
    block(text(13pt, it))
    v(0.1em)
  }
  show heading.where(level: 2): set text(11pt)
  show table: set text(font: "Fira Sans", size: 8.6pt)
  show table: set par(justify: false)
  // Typed apostrophes become curly ones by themselves; this catches those in text from the data files and the
  // reference list ("the 407's").
  show "'": "’"
  show: approx-space
  // Links, citations and cross-references ("Figure 3", "Section 5.4") in the PDF: a clear mid blue (the web page
  // styles its own). Citations and cross-references are clickable but are not link elements, so each needs its own rule.
  let link-blue = rgb("#1d63c4")
  show link: it => context if target() == "html" { it } else { text(fill: link-blue, it) }
  show cite: it => context if target() == "html" { it } else { text(fill: link-blue, it) }
  show ref: it => context if target() == "html" { it } else { text(fill: link-blue, it) }
  // One author's works cited together share the author: "(City of Toronto, 2021 [15], 2026 [22])". The citation style
  // (apa-numbered.csl) marks the start of each citation (U+2061), each author (between U+2062 and U+2063) and each
  // locator (U+2064); these rules remove the marks, keep the previous author in a state and drop a repeat of it.
  let cite-author = state("cite-author", none) // none: the citation's first work; "": after a locator
  show "\u{2061}": cite-author.update(none)
  show "\u{2064}": cite-author.update("")
  show regex("\u{2062}[^\u{2063}]*\u{2063}(, )?"): it => {
    // the author, and ", " if a year follows
    let (a, rest) = it.text.trim("\u{2062}", at: start).split("\u{2063}")
    context {
      let prev = cite-author.get()
      if prev == none { a + rest } else if prev != a { "; " + a + rest } else if rest == "" {
        ","
      } else { rest }
    }
    cite-author.update(a)
  }
  set table(
    stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + luma(205)) },
    inset: (x: 5pt, y: 4pt),
  )
  show table.cell.where(y: 0): set text(weight: "semibold")
  // Figures stay whole, except toggle displays (lib.typ), whose two views may go on separate pages in the PDF, and
  // the at-a-glance figures, which fill a page: their captions may run on to the next, so that the section's
  // heading shares their page instead of standing alone on the page before.
  show figure: it => {
    let glance = it.has("label") and str(it.label).starts-with("fig-glance")
    set block(breakable: is-toggle(it.body) or glance)
    it
  }
  show figure.caption: set text(font: "Fira Sans", size: 8.6pt)
  show figure.caption: set align(left) // Typst centres a figure's caption with its body
  set figure(gap: 0.8em)
  // Charts: an SVG picture on the web page, with its caption as HTML.
  show figure: it => context if target() == "html" {
    // Figures made of tiles: each tile is its own picture, so a phone shows them one under another. Toggle
    // displays (lib.typ) make their own chart frames, one per view.
    let glance = (
      it.has("label")
        and (str(it.label).starts-with("fig-glance") or str(it.label).starts-with("fig-hourly"))
    )
    let tg = is-toggle(it.body)
    html.elem(
      "figure",
      attrs: (class: if glance { "glance" } else if tg { "chart toggle-figure" } else { "chart" }),
      {
        if glance or tg { it.body } else {
          html.elem(
            "div",
            attrs: (class: "chart-frame", tabindex: "0", title: "Tap to enlarge"),
            html.frame(block(width: TW, it.body)),
          )
        }
        html.elem("figcaption", [#it.supplement #it.counter.display(it.numbering): #it.caption.body])
      },
    )
  } else { it }
  // Coloured words keep their colour on the web page.
  show text: it => context {
    let f = text.fill
    if target() == "html" and type(f) == color and f != black {
      html.elem("span", attrs: (style: "color: " + f.to-hex()), it)
    } else { it }
  }
  show: web-page.with(meta)
  doc
}

// ---------- the title, abstract and (in the PDF) the contents ----------
#let title-page(meta) = context if target() == "html" {
  html.elem("header", attrs: (class: "doc-title"), {
    html.elem("h1", meta.title)
    html.elem("p", attrs: (class: "subtitle"), meta.subtitle)
    html.elem("p", attrs: (class: "abstract"), [*Abstract.* #meta.abstract])
  })
} else [
  #align(center)[
    #text(font: "Fira Sans", size: 18pt, weight: "bold", meta.title)
    #v(-0.6em)
    #text(font: "Fira Sans", size: 12pt, meta.subtitle)
  ]
  #v(0.4em)
  #pad(x: 2em, block[
    #align(center, text(font: "Fira Sans", size: 9.5pt, weight: "semibold")[Abstract])
    #v(-0.3em)
    #set par(justify: true)
    #meta.abstract
  ])
  // ---------- contents (the web page has its own, in the sidebar) ----------
  #v(0.6em)
  #{
    set text(font: "Fira Sans", size: 8.8pt)
    set par(leading: 0.5em)
    show outline.entry: set block(above: 0.5em)
    show outline.entry.where(level: 1): set text(weight: "semibold")
    show outline.entry.where(level: 1): set block(above: 0.75em)
    outline(title: [Contents], depth: 2, indent: auto)
  }
  #pagebreak(weak: true)
]
