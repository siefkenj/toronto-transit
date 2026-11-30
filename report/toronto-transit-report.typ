// TTC Lines 1 and 2 vs. Highway 401 (Hwy 427 – Kennedy Rd) and the Gardiner–DVP:
// annual cost per trip and per rider, who pays, how transparent each number is, and how good our estimates are.
// All dollar figures are 2026 Canadian dollars (2024 costs, inflated by CPI) unless marked otherwise.
// Every computed number comes from the analysis outputs in data-analysis/output/ (see data-analysis/run_all.py),
// read by relative path. The compiler's root must contain the repository (the build uses --root .).
// 
// 
// 
// TODO: add opportunity cost of land used by the highway?

#let d = json("../data-analysis/output/model.json")
#let L1 = d.l1
#let L = d.l2
#let H = d.h401
#let G = d.gdvp
#let S = d.sens
#let RY = d.rider_year_trips
#let BT = json("../data-analysis/output/backtest.json")
#let MC = BT.mc
#let LD = d.land
#let HRG = json("../data-analysis/output/hourly.json")
// An assumption stated in 2024 dollars, in the report's (2026) dollars.
#let D(x) = x * d.dollars.from_2024
#let RH = json("../data-analysis/output/ridehail.json")
#let yard-names(y) = y.keys().map(n => n.trim("TTC ", at: start)).join(" and ")
#let RMP = json("../data-analysis/output/ramps.json")
#let tk(k) = BT.tests.find(t => t.key == k)

// ---------- number formatting ----------
#let fmt(x, dec: 0) = {
  let neg = x < 0
  let a = calc.abs(x)
  let p = calc.pow(10, dec)
  let scaled = calc.round(a * p)
  let ip = int(calc.floor(scaled / p))
  let fp = int(scaled - ip * p)
  let s = str(ip)
  let n = s.len()
  let out = ""
  for (i, c) in s.clusters().enumerate() {
    if i > 0 and calc.rem(n - i, 3) == 0 { out += "," }
    out += c
  }
  if dec > 0 {
    let f = str(fp)
    while f.len() < dec { f = "0" + f }
    out += "." + f
  }
  if neg { "−" + out } else { out }
}
#let usd(x, dec: 0) = "$" + fmt(x, dec: dec)
#let r10(x) = calc.round(x / 10) * 10
#let usd10(x) = usd(r10(x))
#let pct(x) = fmt(x * 100) + "%"
// Scientific notation as a plain string, e.g. sci(23400000) = "2.3 × 10⁷" (Unicode superscripts work in chart labels too).
// exp: write x with this power of ten (to compare several values at a glance); the mantissa keeps one decimal below 10.
#let sci(x, dec: 1, exp: none) = {
  if x == 0 { return "0" }
  let e = if exp != none { exp } else { int(calc.floor(calc.log(calc.abs(x), base: 10))) }
  let m = x / calc.pow(10.0, e)
  if exp == none and calc.round(calc.abs(m), digits: dec) >= 10 {
    m = m / 10
    e = e + 1
  }
  if exp != none and calc.abs(m) >= 9.95 { dec = 0 }
  let sup = (
    "0": "⁰",
    "1": "¹",
    "2": "²",
    "3": "³",
    "4": "⁴",
    "5": "⁵",
    "6": "⁶",
    "7": "⁷",
    "8": "⁸",
    "9": "⁹",
    "-": "⁻",
    "−": "⁻",
  )
  let es = str(e).clusters().map(c => sup.at(c)).join()
  if e == 0 { fmt(m, dec: dec) } else { fmt(m, dec: dec) + " × 10" + es }
}
#let pm(lo, hi) = "−" + usd(calc.abs(lo)) + " / +" + usd(hi)

#set document(
  title: "What a Year of Riding Costs: TTC Lines 1 and 2 vs. Highway 401 and the Gardiner–DVP",
  author: "Prepared with Claude",
)
#set page(
  paper: "us-letter",
  margin: (x: 0.9in, y: 0.85in),
  numbering: "1",
  header: context {
    if counter(page).get().first() > 1 [
      #set text(8pt, fill: luma(110), font: "Fira Sans")
      Subways vs. expressways: annual cost per rider (2026 CAD) #h(1fr) Draft estimate, Nov 2026
    ]
  },
)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#set par(justify: true, leading: 0.62em, spacing: 1.05em)
#set heading(numbering: "1.1")
#show heading: set text(font: "Fira Sans", weight: "semibold")
#show heading.where(level: 1): it => {
  v(0.6em)
  block(text(13pt, it))
  v(0.1em)
}
#show heading.where(level: 2): set text(11pt)
#show table: set text(font: "Fira Sans", size: 8.6pt)
#show table: set par(justify: false)
#show link: it => context if target() == "html" { it } else { text(fill: rgb("#1f4e8c"), it) }
#set table(
  stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + luma(205)) },
  inset: (x: 5pt, y: 4pt),
)
#show table.cell.where(y: 0): set text(weight: "semibold")
#show figure: set block(breakable: false)
#show figure.caption: set text(font: "Fira Sans", size: 8.6pt)
#set figure(gap: 0.8em)

// ---------- colours ----------
#let ttc = rgb("#00853f") // Line 2 green
#let l1c = rgb("#b58900") // Line 1 (dark gold for legibility)
#let gdc = rgb("#8b4513") // Gardiner–DVP
#let hwy = rgb("#1f5aa6")
#let c-ops = rgb("#2f5d8a")
#let c-renew = rgb("#6f9fcf")
#let c-amort = rgb("#14283f")
#let c-repl = rgb("#d5e2f0")
#let c-priv = rgb("#d9922e")
#let c-priv2 = rgb("#f4dcb3")
#let c-rider = rgb("#d9922e")
#let c-city = rgb("#7a5195")
#let c-ont = rgb("#c8414f")
#let c-ont2 = rgb("#e9a3aa")
#let c-can = rgb("#2a9d8f")
#let c-other = rgb("#9aa0a6")
#let c-park = rgb("#8c6d9e")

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
    baseline: 1.5pt,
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

// ---------- chart helpers (plain Typst boxes) ----------
// A stacked horizontal bar. `parts` is an array of dictionaries:
//   (v: value, fill: colour, lab: label or none, dashed: bool, tc: label colour)
#let bar(parts, scale, h: 24pt, above: true) = {
  set text(font: "Fira Sans")
  for p in parts {
    let w = p.v * scale
    let dashed = p.at("dashed", default: false)
    let tc = p.at("tc", default: white)
    let name = p.at("name", default: none)
    let val = p.at("val", default: p.at("lab", default: none))
    let inside = if name != none and val != none {
      stack(dir: ttb, spacing: 2.5pt, align(center, text(6.8pt, name)), align(center, text(
        7.4pt,
        weight: "bold",
        val,
      )))
    } else if val != none { text(7.4pt, weight: "bold", val) } else if name != none {
      text(6.8pt, name)
    } else { none }
    box(
      width: w,
      height: h,
      fill: p.fill,
      stroke: if dashed { (paint: p.fill.darken(35%), thickness: 0.6pt, dash: "dashed") } else {
        0.4pt + white
      },
      baseline: 30%,
      if inside != none {
        context {
          let m = measure(inside)
          if m.width + 4pt <= w and m.height + 3pt <= h {
            // placed, not in flow, so every segment's baseline is its bottom edge whether or not it has a label
            place(center + horizon, text(fill: tc, inside))
          } else if above {
            // Too narrow: label above the segment with a short tick.
            place(left + top, dx: w / 2, dy: -3.5pt, line(
              length: 3.5pt,
              angle: 90deg,
              stroke: 0.5pt + luma(90),
            ))
            place(left + top, dx: calc.max(w / 2 - 6pt, 0pt), dy: -12pt, box(width: 220pt, text(
              6.8pt,
              fill: luma(35),
            )[
              #if name != none [#name ]#if val != none [*#val*]
            ]))
          }
        }
      },
    )
  }
}
// A bar followed by its label, centred on each other vertically
#let barrow(b, lab) = grid(
  columns: (auto, auto),
  column-gutter: 3pt,
  align: horizon,
  b, lab,
)
#let swatch(c, label, dashed: false) = box(baseline: 1pt)[
  #box(
    width: 8pt,
    height: 8pt,
    fill: c,
    stroke: if dashed { (paint: c.darken(35%), thickness: 0.6pt, dash: "dashed") } else { none },
  )
  #h(2pt)#text(font: "Fira Sans", size: 7.5pt, label)#h(8pt)
]
// Chart title stating what the chart measures and in what unit
#let charttitle(main, unit) = align(center, block(below: 16pt, text(font: "Fira Sans")[
  #text(9pt, weight: "semibold", main) \
  #text(7.5pt, fill: luma(90), unit)
]))
#let barlabel(body) = text(font: "Fira Sans", size: 8pt, body)
// Two-line total label: bold as-built (historical) total over grey rebuild-today (replacement) total
#let totlabel(a, b) = box(baseline: 30%, text(font: "Fira Sans", size: 7.5pt)[
  *#a* as built \
  #text(fill: luma(110))[#b to rebuild today]
])
#let endlabel(body) = text(font: "Fira Sans", size: 8pt, weight: "semibold", body)


// ---------- "at a glance" tiles ----------
#let tg(a1, a2, b, c) = text(6.5pt, fill: luma(90))[L1 #g(a1) L2 #g(a2) 401 #g(b) G–D #g(c)]
// A bar (v), an optional dashed extension (to ext) and an optional whisker (lo to hi): an 80% range.
// One row of a tile: the bar (solid to v, dashed to ext) with its value (an estimate: "≈") at its end, and under it the
// whisker (lo–hi) with its two ends labelled at the caps. Where either end's label does not fit, the whisker sits on
// the bar instead and the row gives the range in brackets after the value. Call inside a context (layout); W is the
// whole row's width, w the bars' scale width.
#let gbar(v, vmax, w, W, c, lab, f, ext: none, lo: none, hi: none, lo2: none, hi2: none, ext-dash: "dashed") = {
  let x(t) = t / vmax * w
  let bh = 7.5pt
  let wy = 0pt
  let ink = 0.7pt + c.darken(45%) // a whisker drawn over its own bar: a darker shade of the bar's colour
  let small(t) = text(6.2pt, fill: luma(80), t)
  let has-w = lo != none and hi != none
  let has-w2 = lo2 != none and hi2 != none // a second, dashed whisker (around ext)
  let lo-lab = if has-w { small(f(lo)) }
  let hi-lab = if has-w { small(f(hi)) }
  let fits = (
    has-w
      and (x(lo) - 1.5pt - measure(lo-lab).width >= 0pt)
      and (x(hi) + 1.5pt + measure(hi-lab).width <= W)
  )
  let val = text(weight: "semibold")[≈#lab]
  let end = x(calc.max(v, if ext != none { ext } else { v }))
  let below = has-w and fits // whisker under the bar, ends labelled; else on the bar
  if has-w and not fits { end = calc.max(end, x(hi)) }
  if below { wy = bh + 3.5pt } else { wy = bh / 2 }
  let wy2 = wy + 6.5pt
  // A labelled whisker under the bar, in the bar's colour (so it is clear which bar it belongs to), with its two
  // ends' values beside the caps.
  let under(lo, hi, y, dash) = {
    let st = (paint: c, thickness: 0.7pt, dash: dash)
    let ll = small(f(lo))
    let hl = small(f(hi))
    place(dx: x(lo), dy: y, line(length: x(hi) - x(lo), stroke: st))
    for t in (lo, hi) {
      place(dx: x(t), dy: y - 2pt, line(angle: 90deg, length: 4pt, stroke: (
        paint: c,
        thickness: 0.7pt,
      )))
    }
    place(dx: x(lo) - 1.5pt - measure(ll).width, dy: y - 3pt, box(height: 6pt, align(horizon, ll)))
    place(dx: x(hi) + 1.5pt, dy: y - 3pt, box(height: 6pt, align(horizon, hl)))
  }
  box(
    width: W,
    height: if has-w2 { wy2 + 3pt } else { bh + 6.5pt },
    {
      // the same for every row with one whisker
      place(rect(width: x(v), height: bh, fill: c, stroke: none))
      if ext != none {
        place(dx: x(v), rect(width: x(ext - v), height: bh, fill: c.lighten(75%), stroke: (
          paint: c,
          thickness: 0.5pt,
          dash: ext-dash,
        )))
      }
      place(dx: end + 3pt, box(height: bh, align(horizon, if has-w and not fits {
        [#val#h(3pt)#small[(#f(lo)–#f(hi))]]
      } else { val })))
      if has-w and below {
        under(lo, hi, wy, none)
      } else if has-w {
        place(dx: x(lo), dy: wy, line(length: x(hi) - x(lo), stroke: ink))
        for t in (lo, hi) {
          place(dx: x(t), dy: wy - 2.5pt, line(angle: 90deg, length: 5pt, stroke: ink))
        }
      }
      if has-w2 { under(lo2, hi2, wy2, "dotted") }
    },
  )
}
// The 80% range around an estimate of grade gr, from the back-tests (@fig-grade-bars): ×/÷ e^(1.28 σ).
#let grade-factor(gr) = calc.exp(1.2816 * BT.pool.at(gr))
// The simulated 80% range of a corridor's yearly usage (q: "trips_M" or "pkm_B"), from its own inputs (@bt-totals).
#let urng(key, q, k: 1) = (lo: MC.usage.at(key).at(q).p10 * k, hi: MC.usage.at(key).at(q).p90 * k)
// Measured land per km of route: the measurement's range (land.py).
#let lrng(x) = (lo: x.land_km2_per_km_range.at(0), hi: x.land_km2_per_km_range.at(1))
// Road travel times: the travel-time back-test. Road capacity: queue discharge (10% below) to the HCM value.
#let trng(v) = (lo: v / BT.factors.road_time, hi: v * BT.factors.road_time)
#let caprng(v) = (
  lo: v * BT.factors.queue_discharge / BT.factors.occupancy,
  hi: v * BT.factors.occupancy,
)
// Subway trip times: the schedule, up to the schedule plus the average unplanned delay per trip (TTC delay log, 2019).
// Delays only ever lengthen a trip, so the range is one-sided.
#let SD = json("../data-analysis/output/subway_delays.json")
#let drng(key, v) = (lo: v, hi: v + SD.at(key).extra_wait_min_per_trip)
// rows: array of (name, c, v, lab, ext?, lo?, hi?, wv?). With gr (the four corridors' grades, in row order), each row
// without its own lo/hi gets a whisker for its grade around wv (default: ext if given, else v). No badges: the
// whiskers show the uncertainty.
// f formats the whisker ends (same unit as lab, which carries the unit).
#let tile(title, unit, rows, note: none, grades: none, gr: none, f: x => fmt(x)) = block(
  width: 100%,
  height: 138pt,
  breakable: false,
  inset: (x: 8pt, y: 6pt),
  radius: 4pt,
  fill: luma(248),
  stroke: 0.4pt + luma(210),
)[
  #set text(font: "Fira Sans", size: 7.5pt)
  #set par(justify: false, leading: 0.45em)
  #set align(left)
  #text(9pt, weight: "bold", title)
  #v(-3pt)
  #text(7pt, fill: luma(95), unit)
  #v(3pt)
  #layout(size => {
    let lw = 30pt
    let vw = 66pt
    let W = size.width - lw - 4pt
    let w = W - vw - 2pt
    let rows = rows
      .enumerate()
      .map(((i, r)) => {
        if "lo" in r or gr == none { return r }
        let fac = grade-factor(gr.at(i))
        let wv = r.at("wv", default: r.at("ext", default: r.v))
        let r = (..r, lo: wv / fac, hi: wv * fac)
        // whisker around v, and the dashed extension gets its own dashed whisker
        if "wv" in r and "ext" in r { r = (..r, lo2: r.ext / fac, hi2: r.ext * fac) }
        r
      })
    let vmax = calc.max(..rows.map(r => calc.max(
      r.at("ext", default: r.v),
      r.at("hi", default: r.v),
      r.at("hi2", default: r.v),
    )))
    grid(
      columns: (lw, 1fr),
      row-gutter: 2pt,
      column-gutter: 4pt,
      align: (right + top, left + top),
      ..rows
        .map(r => (
          box(height: 7.5pt, align(horizon, text(fill: r.c, weight: "semibold", r.name))),
          gbar(
            r.v,
            vmax,
            w,
            W,
            r.c,
            r.lab,
            f,
            ext: r.at("ext", default: none),
            lo: r.at("lo", default: none),
            hi: r.at("hi", default: none),
            lo2: r.at("lo2", default: none),
            hi2: r.at("hi2", default: none),
            ext-dash: r.at("dash", default: "dashed"),
          ),
        ))
        .flatten(),
    )
  })
  #if note != none {
    v(2pt)
    text(7pt, fill: luma(70), note)
  }
]
// The "at a glance" tiles: two columns in the PDF; on the web page each tile is its own picture,
// so that a phone shows them one under another.
#let tilegrid(..tiles) = context if target() == "html" {
  html.elem(
    "div",
    attrs: (class: "tiles"),
    tiles.pos().map(t => html.frame(block(width: 238pt, t))).join(),
  )
} else {
  grid(columns: (1fr, 1fr), gutter: 6pt, ..tiles)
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
// A benchmark panel: rows of (label, v, lab, opt?, c?). Rows marked opt are shaded pink.
#let benchpanel(title, unit, rows) = block(
  width: 100%,
  inset: 6pt,
  stroke: 0.4pt + luma(210),
  radius: 4pt,
  breakable: false,
)[
  #set text(font: "Fira Sans", size: 7.5pt)
  #set par(justify: false, leading: 0.45em)
  #set align(left)
  #text(9pt, weight: "bold", title) \
  #text(7pt, fill: luma(95), unit)
  #v(2pt)
  #layout(size => {
    let lw = 96pt
    let vw = 34pt
    let w = size.width - lw - vw - 12pt
    let vmax = calc.max(..rows.map(r => r.v))
    grid(
      columns: (lw, 1fr),
      row-gutter: 1pt,
      column-gutter: 0pt,
      align: (right + horizon, left + horizon),
      ..rows
        .map(r => {
          let f = if r.at("opt", default: false) { fantasy } else { none }
          (
            grid.cell(fill: f, inset: (x: 3pt, y: 2pt), text(size: 7pt, r.label)),
            grid.cell(fill: f, inset: (x: 3pt, y: 2pt))[#box(
                width: r.v / vmax * w,
                height: 7pt,
                fill: r.at("c", default: luma(130)),
                baseline: 15%,
              )#h(3pt)#text(weight: "semibold", r.lab)],
          )
        })
        .flatten(),
    )
  })
]

// ---------- web page (Typst's HTML export; see site/) ----------
// The same source builds the PDF and the web page. On the web page, prose and tables are HTML, so they reflow
// on a phone, and every chart is drawn by Typst's own layout as an inline SVG (`html.frame`) at the PDF's text width.
#let REPO = "https://github.com/siefkenj/toronto-transit"
#let PDF-NAME = "toronto-transit-costs.pdf" // published beside the page by site/build.sh
#let TW = 6.7in // the PDF's text width: charts are laid out at it
#let doc-title = [What a Year of Riding Costs]
#let doc-subtitle = [TTC Line 1 and Line 2 vs. Highway 401 and the Gardiner–DVP]
#let doc-blurb = [Construction (amortized), renewal and operating costs; who pays them; and how much
  of each number is actually published. All figures in 2026 Canadian dollars.]

#let web-page(doc) = context if target() == "html" {
  html.html(lang: "en", {
    html.head({
      html.meta(charset: "utf-8")
      html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
      html.title[What a Year of Riding Costs: TTC subways vs. Toronto expressways]
      html.meta(
        name: "description",
        content: "Cost per trip and per rider-year of TTC Lines 1 and 2, Highway 401 and the Gardiner–DVP, in 2026 Canadian dollars: who pays, how transparent each number is, and how good the estimates are.",
      )
      html.meta(name: "theme-color", content: "#00853f")
      html.link(rel: "stylesheet", href: "style.css")
      html.link(rel: "icon", href: "favicon.svg", type: "image/svg+xml")
      html.elem("script", attrs: (type: "module", src: "main.js"))
    })
    html.body({
      html.elem("header", attrs: (class: "topbar"), {
        html.elem("a", attrs: (class: "brand", href: "#top"), [Subways vs. expressways])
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
        html.elem("main", attrs: (id: "top"), doc)
      })
      html.elem("footer", attrs: (class: "footer"), [
        Draft estimate, November 2026 · Text and charts #link(
          "https://creativecommons.org/licenses/by-sa/4.0/",
        )[CC BY-SA 4.0] · Built from #link(REPO)[the source] with Typst's HTML export · #link(
          PDF-NAME,
        )[Download the PDF]
      ])
    })
  })
} else { doc }

// Charts: an SVG picture on the web page, with its caption as HTML.
#show figure: it => context if target() == "html" {
  // Figures made of tiles: each tile is its own picture, so a phone shows them one under another.
  let glance = (
    it.has("label") and (str(it.label).starts-with("fig-glance") or str(it.label) == "fig-hourly")
  )
  html.elem("figure", attrs: (class: if glance { "glance" } else { "chart" }), {
    if glance { it.body } else {
      html.elem(
        "div",
        attrs: (class: "chart-frame", tabindex: "0", title: "Tap to enlarge"),
        html.frame(block(width: TW, it.body)),
      )
    }
    html.elem("figcaption", [#it.supplement #it.counter.display(it.numbering): #it.caption.body])
  })
} else { it }
// Coloured words keep their colour on the web page.
#show text: it => context {
  let f = text.fill
  if target() == "html" and type(f) == color and f != black {
    html.elem("span", attrs: (style: "color: " + f.to-hex()), it)
  } else { it }
}
#show: web-page

// ---------- title ----------
#context if target() == "html" {
  html.elem("header", attrs: (class: "doc-title"), {
    html.elem("h1", doc-title)
    html.elem("p", attrs: (class: "subtitle"), [#text(fill: l1c)[TTC Line 1] and #text(
        fill: ttc,
      )[Line 2] vs. #text(fill: hwy)[Highway 401] and the #text(fill: gdc)[Gardiner–DVP]])
    html.elem("p", attrs: (class: "blurb"), doc-blurb)
  })
} else [
  #align(center)[
    #text(font: "Fira Sans", size: 18pt, weight: "bold")[What a Year of Riding Costs]
    #v(-0.6em)
    #text(font: "Fira Sans", size: 12pt)[
      #text(fill: l1c)[TTC Line 1] and #text(fill: ttc)[Line 2] vs. #text(fill: hwy)[Highway 401]
      and the #text(fill: gdc)[Gardiner–DVP]
    ]
    #v(-0.4em)
    #text(size: 9.5pt, fill: luma(90))[
      Construction (amortized), renewal and operating costs; who pays them; and how much of each
      number is actually published. All figures in 2026 Canadian dollars.
    ]
  ]
]

= At a glance <glance>

#let TM = d.time
#let tt(t) = t.ride + t.wait
#let l1r = (name: "Line 1", c: l1c)
#let l2r = (name: "Line 2", c: ttc)
#let hr = (name: "401", c: hwy)
#let gr = (name: "G–DVP", c: gdc)
#let avg-peak(x) = (tt(x.am.typical) + tt(x.pm.typical)) / 2
#let avg-peak-ride(x) = (x.am.typical.ride + x.pm.typical.ride) / 2
// The CO2-per-year tile writes every value with the power of ten of the smallest one.
#let co2e = int(calc.floor(calc.log(
  calc.min(L1.co2_t, L.co2_t, H.co2_cars_t, G.co2_cars_t) * 1000,
  base: 10,
)))
#let co2r(key) = (
  sci(MC.usage.at(key).co2_t.p10 * 1000, exp: co2e)
    + "–"
    + sci(MC.usage.at(key).co2_t.p90 * 1000, exp: co2e)
)
#let gl-caption = [Whiskers show likely ranges, each built from that figure's own inputs (@whiskers). Peak use (solid)
  and capacity (dotted) are at Line 1 entering downtown, Line 2 at the Don, the 401 at Weston Rd and the Gardiner east of
  Hwy 427. Every value is an estimate (≈). Road figures are for car occupants unless noted (2024 costs in 2026 \$;
  pre-pandemic usage and road speeds, @usage-year). Methods: travel time in @travel-time; ridership, capacity, land and
  CO#sub[2] in @glance-methods.]
#figure(
  {
    tilegrid(
      tile(
        [Trips per year],
        [millions of one-way trips],
        (
          (..l1r, v: L1.boardings_M, ..urng("l1", "trips_M"), lab: fmt(L1.boardings_M) + " M"),
          (..l2r, v: L.boardings_M, ..urng("l2", "trips_M"), lab: fmt(L.boardings_M) + " M"),
          (..hr, v: H.car_trips_M, ..urng("h401", "trips_M"), lab: fmt(H.car_trips_M) + " M"),
          (..gr, v: G.car_trips_M, ..urng("gdvp", "trips_M"), lab: fmt(G.car_trips_M) + " M"),
        ),
        note: [The 401 stretch carries the most trips, and the longest ones.],
        f: x => fmt(x),
        gr: ("B", "B", "C", "C"),
      ),
      tile(
        [Distance travelled],
        [billions of passenger-km per year],
        (
          (
            ..l1r,
            v: L1.pkm_M / 1000,
            ..urng("l1", "pkm_B"),
            lab: fmt(L1.pkm_M / 1000, dec: 2) + " B",
          ),
          (
            ..l2r,
            v: L.pkm_M / 1000,
            ..urng("l2", "pkm_B"),
            lab: fmt(L.pkm_M / 1000, dec: 2) + " B",
          ),
          (..hr, v: H.car_pkm_B, ..urng("h401", "pkm_B"), lab: fmt(H.car_pkm_B, dec: 2) + " B"),
          (..gr, v: G.car_pkm_B, ..urng("gdvp", "pkm_B"), lab: fmt(G.car_pkm_B, dec: 2) + " B"),
        ),
        note: [Roads: counted vehicle-km × occupancy, so no trip length is needed. Subways:
          boardings × an assumed trip (#L1.trip_km and #L.trip_km km).],
        f: x => fmt(x, dec: 2),
        gr: ("C", "C", "B", "B"),
      ),
      tile(
        [Peak usage and capacity],
        [people/hour one way at the busiest counted point · solid = use, dotted = capacity],
        (
          (..l1r, v: HRG.l1.peak, ext: HRG.l1.capacity, dash: "dotted", lo: HRG.l1.peak_range.at(0), hi: HRG.l1.peak_range.at(1),
            lab: fmt(calc.round(HRG.l1.peak / 100) * 100) + " of " + fmt(HRG.l1.capacity)),
          (..l2r, v: HRG.l2.peak, ext: HRG.l2.capacity, dash: "dotted", lo: HRG.l2.peak_range.at(0), hi: HRG.l2.peak_range.at(1),
            lo2: HRG.l2.capacity_range.at(0), hi2: HRG.l2.capacity_range.at(1),
            lab: fmt(calc.round(HRG.l2.peak / 100) * 100) + " of " + fmt(calc.round(HRG.l2.capacity / 100) * 100)),
          (..hr, v: HRG.h401.peak, ext: HRG.h401.capacity, dash: "dotted", lo: HRG.h401.peak_range.at(0), hi: HRG.h401.peak_range.at(1),
            lo2: caprng(HRG.h401.capacity).lo, hi2: caprng(HRG.h401.capacity).hi,
            lab: fmt(calc.round(HRG.h401.peak / 100) * 100) + " of " + fmt(calc.round(HRG.h401.capacity / 100) * 100)),
          (..gr, v: HRG.g427.peak, ext: HRG.g427.capacity, dash: "dotted", lo: HRG.g427.peak_range.at(0), hi: HRG.g427.peak_range.at(1),
            lo2: caprng(HRG.g427.capacity).lo, hi2: caprng(HRG.g427.capacity).hi,
            lab: fmt(calc.round(HRG.g427.peak / 100) * 100) + " of " + fmt(calc.round(HRG.g427.capacity / 100) * 100)),
        ),
        f: x => fmt(calc.round(x / 100) * 100),
      ),
      tile(
        [Land per km of route],
        [km² of surface land per km of route (corridor total)],
        (
          (
            ..l1r,
            v: L1.land_km2_per_km,
            ..lrng(L1),
            lab: fmt(L1.land_km2_per_km, dec: 3) + " (" + fmt(L1.land_km2, dec: 2) + " km²)",
          ),
          (
            ..l2r,
            v: L.land_km2_per_km,
            ..lrng(L),
            lab: fmt(L.land_km2_per_km, dec: 3) + " (" + fmt(L.land_km2, dec: 2) + " km²)",
          ),
          (
            ..hr,
            v: H.land_km2_per_km,
            ..lrng(H),
            lab: fmt(H.land_km2_per_km, dec: 3) + " (" + fmt(H.land_km2, dec: 1) + " km²)",
          ),
          (
            ..gr,
            v: G.land_km2_per_km,
            ..lrng(G),
            lab: fmt(G.land_km2_per_km, dec: 3) + " (" + fmt(G.land_km2, dec: 1) + " km²)",
          ),
        ),
        note: [Average width of the strip: #fmt(L1.land_km2_per_km * 1000) / #fmt(
            L.land_km2_per_km * 1000,
          ) m for the mostly underground subways vs #fmt(H.land_km2_per_km * 1000) m (401) and #fmt(
            G.land_km2_per_km * 1000,
          ) m (G–DVP). Measured on the City's parcel map and OpenStreetMap.],
        f: x => fmt(x, dec: 3),
        gr: ("C", "C", "B", "B"),
      ),
      tile(
        [CO#sub[2] per year],
        [kg CO#sub[2]e (roads: cars only)],
        (
          (
            ..l1r,
            v: L1.co2_t / 1000,
            ..urng("l1", "co2_t", k: 1e-3),
            lab: sci(L1.co2_t * 1000, exp: co2e) + " kg",
          ),
          (
            ..l2r,
            v: L.co2_t / 1000,
            ..urng("l2", "co2_t", k: 1e-3),
            lab: sci(L.co2_t * 1000, exp: co2e) + " kg",
          ),
          (
            ..hr,
            v: H.co2_cars_t / 1000,
            ..urng("h401", "co2_t", k: 1e-3),
            lab: sci(H.co2_cars_t * 1000, exp: co2e) + " kg",
          ),
          (
            ..gr,
            v: G.co2_cars_t / 1000,
            ..urng("gdvp", "co2_t", k: 1e-3),
            lab: sci(G.co2_cars_t * 1000, exp: co2e) + " kg",
          ),
        ),
        note: [Trucks add ≈#sci(H.co2_trucks_t * 1000, exp: co2e) kg on the 401 and ≈#sci(
            G.co2_trucks_t * 1000,
            exp: co2e,
          ) kg on the Gardiner–DVP. Subways run on Ontario's grid.],
        f: x => sci(x * 1e6, exp: co2e),
        gr: ("C", "C", "B", "B"),
      ),
      tile(
        [CO#sub[2] per rider-year],
        [kg CO#sub[2]e per rider-year (480 one-way trips)],
        (
          (
            ..l1r,
            v: L1.co2_kg_per_ry,
            ..urng("l1", "co2_kg_ry"),
            lab: fmt(L1.co2_kg_per_ry) + " kg",
          ),
          (..l2r, v: L.co2_kg_per_ry, ..urng("l2", "co2_kg_ry"), lab: fmt(L.co2_kg_per_ry) + " kg"),
          (
            ..hr,
            v: H.co2_kg_per_ry,
            ..urng("h401", "co2_kg_ry"),
            lab: fmt(H.co2_kg_per_ry) + " kg",
          ),
          (
            ..gr,
            v: G.co2_kg_per_ry,
            ..urng("gdvp", "co2_kg_ry"),
            lab: fmt(G.co2_kg_per_ry) + " kg",
          ),
        ),
        note: [Per passenger-km: #sci(L1.co2_g_per_pkm / 1000) / #sci(L.co2_g_per_pkm / 1000) kg by
          subway vs ≈#sci(H.co2_g_per_pkm / 1000) kg by car.],
        f: x => fmt(x),
        gr: ("C", "C", "C", "C"),
      ),
    )
  },
  caption: [Use and environmental footprint of the four corridors. #gl-caption],
) <fig-glance>

#figure(
  {
    tilegrid(
      tile(
        [Cost per trip],
        [2026 \$ per one-way trip, as built · solid = public money, dashed = paid by riders and TTC
          revenue],
        (
          (
            ..l1r,
            v: L1.net_public_trip.hist,
            ext: L1.per_trip_hist,
            lo: MC.l1.hist.p10 / RY,
            hi: MC.l1.hist.p90 / RY,
            lab: usd(L1.per_trip_hist, dec: 2) + " · ≈" + usd(L1.ry.total_hist) + "/yr",
          ),
          (
            ..l2r,
            v: L.net_public_trip.hist,
            ext: L.per_trip_hist,
            lo: MC.l2.hist.p10 / RY,
            hi: MC.l2.hist.p90 / RY,
            lab: usd(L.per_trip_hist, dec: 2) + " · ≈" + usd(L.ry.total_hist) + "/yr",
          ),
          (
            ..hr,
            v: H.per_trip_hist,
            lo: MC.h401.hist.p10 / RY,
            hi: MC.h401.hist.p90 / RY,
            lab: usd(H.per_trip_hist, dec: 2) + " · ≈" + usd(H.ry.total_hist) + "/yr",
          ),
          (
            ..gr,
            v: G.per_trip_hist,
            lo: MC.gdvp.hist.p10 / RY,
            hi: MC.gdvp.hist.p90 / RY,
            lab: usd(G.per_trip_hist, dec: 2) + " · ≈" + usd(G.ry.total_hist) + "/yr",
          ),
        ),
        note: [Total cost per trip; "/yr" is a rider-year of #RY trips. Public money per subway
          trip: #usd(L1.net_public_trip.hist, dec: 2) / #usd(L.net_public_trip.hist, dec: 2).
          Drivers supply their own cars (next tile).],
        f: x => usd(x, dec: 2),
        gr: ("C", "C", "D", "B"),
      ),
      tile(
        [All-in cost per trip],
        [2026 \$ per one-way trip: total cost + own vehicle + parking at one end],
        (
          (
            ..l1r,
            v: L1.per_trip_hist + L1.parking.trip,
            lo: MC.allin_trip.l1.lo.p10,
            hi: MC.allin_trip.l1.lo.p90,
            lab: usd(L1.per_trip_hist + L1.parking.trip, dec: 2),
          ),
          (
            ..l2r,
            v: L.per_trip_hist + L.parking.trip,
            lo: MC.allin_trip.l2.lo.p10,
            hi: MC.allin_trip.l2.lo.p90,
            lab: usd(L.per_trip_hist + L.parking.trip, dec: 2),
          ),
          (
            ..hr,
            v: (H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / RY,
            ext: (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
            lo: MC.allin_trip.h401.lo.p10,
            hi: MC.allin_trip.h401.hi.p90,
            lab: usd((H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / RY, dec: 2)
              + "–"
              + usd((H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY, dec: 2),
          ),
          (
            ..gr,
            v: (G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / RY,
            ext: (G.ry.total_hist + G.private_ry.full + G.parking.ry) / RY,
            lo: MC.allin_trip.gdvp.lo.p10,
            hi: MC.allin_trip.gdvp.hi.p90,
            lab: usd((G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / RY, dec: 2)
              + "–"
              + usd((G.ry.total_hist + G.private_ry.full + G.parking.ry) / RY, dec: 2),
          ),
        ),
        note: [Parking: a space at the destination for drivers (#usd(H.parking.trip, dec: 2) / #usd(
            G.parking.trip,
            dec: 2,
          ) a trip), TTC commuter lots for subway riders (#usd(L.parking.trip, dec: 2)). Dashed:
          full car ownership. By Uber or Lyft: #usd(RH.l1.all.fare, dec: 2) / #usd(
            RH.l2.all.fare,
            dec: 2,
          ) / #usd(RH.h401.all.fare, dec: 2) / #usd(RH.gdvp.all.fare, dec: 2) (@ridehail).],
        f: x => usd(x, dec: 2),
        gr: ("C", "C", "D", "D"),
      ),
      tile(
        [Time per trip: rush hour],
        [minutes per typical trip, weekday peaks; dashed = waiting],
        (
          (
            ..l1r,
            v: avg-peak-ride(TM.l1),
            ext: avg-peak(TM.l1),
            ..drng("l1", avg-peak(TM.l1)),
            lab: fmt(avg-peak(TM.l1), dec: 1) + " min",
          ),
          (
            ..l2r,
            v: avg-peak-ride(TM.l2),
            ext: avg-peak(TM.l2),
            ..drng("l2", avg-peak(TM.l2)),
            lab: fmt(avg-peak(TM.l2), dec: 1) + " min",
          ),
          (
            ..hr,
            v: avg-peak(TM.h401),
            ..trng(avg-peak(TM.h401)),
            lab: fmt(avg-peak(TM.h401), dec: 1) + " min",
          ),
          (
            ..gr,
            v: avg-peak(TM.gdvp),
            ..trng(avg-peak(TM.gdvp)),
            lab: fmt(avg-peak(TM.gdvp), dec: 1) + " min",
          ),
        ),
        note: [Trips are #L1.trip_km / #L.trip_km / #H.trip_km / #G.trip_km km. Hours per
          rider-year: #fmt(TM.hours_ry.l1_rush) / #fmt(TM.hours_ry.l2_rush) / #fmt(
            TM.hours_ry.h401_rush,
          ) / #fmt(TM.hours_ry.gdvp_rush).],
        f: x => fmt(x, dec: 1),
        gr: ("A", "A", "B", "A"),
      ),
      tile(
        [Time per trip: off-peak],
        [minutes per typical trip, weekday midday; dashed = waiting],
        (
          (
            ..l1r,
            v: TM.l1.midday.typical.ride,
            ext: tt(TM.l1.midday.typical),
            ..drng("l1", tt(TM.l1.midday.typical)),
            lab: fmt(tt(TM.l1.midday.typical), dec: 1) + " min",
          ),
          (
            ..l2r,
            v: TM.l2.midday.typical.ride,
            ext: tt(TM.l2.midday.typical),
            ..drng("l2", tt(TM.l2.midday.typical)),
            lab: fmt(tt(TM.l2.midday.typical), dec: 1) + " min",
          ),
          (
            ..hr,
            v: tt(TM.h401.midday.typical),
            ..trng(tt(TM.h401.midday.typical)),
            lab: fmt(tt(TM.h401.midday.typical), dec: 1) + " min",
          ),
          (
            ..gr,
            v: tt(TM.gdvp.midday.typical),
            ..trng(tt(TM.gdvp.midday.typical)),
            lab: fmt(tt(TM.gdvp.midday.typical), dec: 1) + " min",
          ),
        ),
        note: [Hours per rider-year if all trips were off-peak: #fmt(TM.hours_ry.l1_off) / #fmt(
            TM.hours_ry.l2_off,
          ) / #fmt(TM.hours_ry.h401_off) / #fmt(TM.hours_ry.gdvp_off).],
        f: x => fmt(x, dec: 1),
        gr: ("A", "A", "B", "A"),
      ),
    )
  },
  caption: [Cost and travel time of the four corridors. #gl-caption],
) <fig-glance2>

= The answer

== How the totals are built

Each corridor's *total annual cost* is three things added together, whoever pays for them:

#align(center)[
  #box(inset: 6pt, stroke: 0.5pt + luma(180), radius: 3pt)[
    #set text(font: "Fira Sans", size: 9.5pt)
    *construction, amortized* #h(4pt) + #h(4pt) *renewal (repairs and replacements)* #h(4pt) + #h(
      4pt,
    ) *day-to-day operations*
  ]
]

That total is divided by the corridor's annual trips to get a *cost per trip*. It is then multiplied
by #RY trips (2 trips × 240 workdays) to get a *rider-year*: the cost of one person commuting on the
corridor for a year. A rider-year is only a convenient scale (cost per trip × #RY); it adds no
assumption beyond the cost per trip. Part of the total is not public money: subway riders pay fares,
and the TTC earns some revenue of its own (advertising, parking, rents). Subtracting both gives the
*net public cost*. The roads charge no tolls, so their whole cost is public.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Step][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(fill: hwy)[401 (car
    occupants)]][#text(fill: gdc)[Gardiner–DVP (car occupants)]],
  [Total annual cost of the corridor],
  [#usd(L1.total_hist_M) M],
  [#usd(L.total_hist_M) M],
  [#usd(H.total_hist_M) M],
  [#usd(G.total_hist_M) M],

  [#h(1em) share borne by car occupants (trucks bear the rest)],
  [—],
  [—],
  [× #pct(H.car_cost_share) = #usd(H.car_total_hist_M) M],
  [× #pct(G.car_cost_share) = #usd(G.car_total_hist_M) M],

  [÷ trips per year],
  [÷ #fmt(L1.boardings_M, dec: 1) M boardings],
  [÷ #fmt(L.boardings_M, dec: 1) M boardings],
  [÷ #fmt(H.car_trips_M) M person-trips],
  [÷ #fmt(G.car_trips_M) M person-trips],

  [\= *total cost per trip*],
  [*#usd(L1.per_trip_hist, dec: 2)*],
  [*#usd(L.per_trip_hist, dec: 2)*],
  [*#usd(H.per_trip_hist, dec: 2)*],
  [*#usd(G.per_trip_hist, dec: 2)*],

  [#h(1em) minus fares and TTC revenue = *net public cost per trip*],
  [#usd(L1.net_public_trip.hist, dec: 2)],
  [#usd(L.net_public_trip.hist, dec: 2)],
  [#usd(H.net_public_trip.hist, dec: 2) (no tolls)],
  [#usd(G.net_public_trip.hist, dec: 2) (no tolls)],

  [× #RY trips = *total cost per rider-year*],
  [*#usd(L1.ry.total_hist)*],
  [*#usd(L.ry.total_hist)*],
  [*#usd(H.ry.total_hist)*],
  [*#usd(G.ry.total_hist)*],

  [Typical trip length (a rider-year covers…)],
  [#L1.trip_km km (#fmt(RY * L1.trip_km) km/yr)],
  [#L.trip_km km (#fmt(RY * L.trip_km) km/yr)],
  [#H.trip_km km (#fmt(H.ry_pkm) km/yr)],
  [#G.trip_km km (#fmt(G.ry_pkm) km/yr)],
)

These figures use the *historical-cost basis*: what was actually spent to build each corridor,
inflated to 2024 dollars. A *replacement-cost basis* (what it would cost to build today) is shown
alongside in later tables. It raises the totals to #usd(L1.ry.total_repl) for Line 1, #usd(
  L.ry.total_repl,
) for Line 2, #usd(H.ry.total_repl) for the 401 and #usd(G.ry.total_repl) for the Gardiner–DVP.

== The headline numbers <headline>

#let rng(x) = usd10(x.p10) + "–" + usd10(x.p90)
#let rngt(x) = usd(x.p10 / RY, dec: 2) + "–" + usd(x.p90 / RY, dec: 2)
#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[2026 CAD, historical basis][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line
    2]][#text(fill: hwy)[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  table.cell(colspan: 5, fill: luma(240))[*Per trip*],
  [*Total cost* (construction + renewal + operations)],
  [*#usd(L1.per_trip_hist, dec: 2)*],
  [*#usd(L.per_trip_hist, dec: 2)*],
  [*#usd(H.per_trip_hist, dec: 2)*],
  [*#usd(G.per_trip_hist, dec: 2)*],
  [*Net public cost* (total − fares − TTC's own revenue)],
  [*#usd(L1.net_public_trip.hist, dec: 2)*],
  [*#usd(L.net_public_trip.hist, dec: 2)*],
  [*#usd(H.net_public_trip.hist, dec: 2)*],
  [*#usd(G.net_public_trip.hist, dec: 2)*],
  [Likely range of the total (80%, back-tested, @backtest)],
  [#rngt(MC.l1.hist)],
  [#rngt(MC.l2.hist)],
  [#rngt(MC.h401.hist)],
  [#rngt(MC.gdvp.hist)],
  [With 2024 ridership instead (still below pre-pandemic): total · net public (@usage-year)],
  [#usd(L1.y2024.per_trip_hist, dec: 2) · #usd(L1.y2024.net_public_trip.hist, dec: 2)],
  [#usd(L.y2024.per_trip_hist, dec: 2) · #usd(L.y2024.net_public_trip.hist, dec: 2)],
  [no 2024 counts],
  [no 2024 counts],
  [All-in: + own vehicle (running costs → full ownership) + parking at one end (@parking)],
  [#usd(L1.per_trip_hist + L1.parking.trip, dec: 2)],
  [#usd(L.per_trip_hist + L.parking.trip, dec: 2)],
  [#usd((H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / RY, dec: 2)–#usd(
      (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
      dec: 2,
    )],
  [#usd((G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / RY, dec: 2)–#usd(
      (G.ry.total_hist + G.private_ry.full + G.parking.ry) / RY,
      dec: 2,
    )],
  [The same trip by Uber or Lyft (2024 average weekday fare; @ridehail)],
  [#usd(RH.l1.all.fare, dec: 2)],
  [#usd(RH.l2.all.fare, dec: 2)],
  [#usd(RH.h401.all.fare, dec: 2)],
  [#usd(RH.gdvp.all.fare, dec: 2)],
  table.cell(colspan: 5, fill: luma(240))[*Per rider-year* (#RY one-way trips)],
  [*Total cost*],
  [*#usd(L1.ry.total_hist)*],
  [*#usd(L.ry.total_hist)*],
  [*#usd(H.ry.total_hist)*],
  [*#usd(G.ry.total_hist)*],
  [#h(1em) paid by the rider (fares / tolls)],
  [#usd(L1.nonpublic_ry - L1.pay_detail_ry.op_ancillary)],
  [#usd(L.nonpublic_ry - L.pay_detail_ry.op_ancillary)],
  [\$0 (no tolls)],
  [\$0 (tolls rejected, 2017)],
  [#h(1em) paid from the TTC's own revenue (ads, parking, rents)],
  [#usd(L1.pay_detail_ry.op_ancillary)],
  [#usd(L.pay_detail_ry.op_ancillary)],
  [—],
  [—],
  [#h(1em) *net public cost* (governments)],
  [*#usd(L1.net_public_ry.hist)*],
  [*#usd(L.net_public_ry.hist)*],
  [*#usd(H.ry.total_hist)* (all Ontario)],
  [*#usd(G.ry.total_hist)* (#pct(G.pay_ry.prov / G.ry.total_hist) Ontario in 2024)],
  [Car-specific taxes the rider pays into general revenue (not earmarked)],
  [—],
  [—],
  [#usd(H.tax_ry.car_prov + H.tax_ry.car_fed)],
  [#usd(G.tax_ry.car_prov + G.tax_ry.car_fed)],
  [*Rider's own vehicle costs* (marginal → full ownership)],
  [none],
  [none],
  [#usd(H.private_ry.marginal) → #usd(H.private_ry.full)],
  [#usd(G.private_ry.marginal) → #usd(G.private_ry.full)],
  [*Parking at one end* (TTC commuter lots / a space at the destination)],
  [#usd(L1.parking.ry)],
  [#usd(L.parking.ry)],
  [#usd(H.parking.ry)],
  [#usd(G.parking.ry)],
  [#h(1em) paid by the driver · by employers, landlords and shops · by the City or TTC after fees
    (@park-pay)],
  [#usd(L1.parking.by_ry.driver) · — · #usd(L1.parking.by_ry.city)],
  [#usd(L.parking.by_ry.driver) · — · #usd(L.parking.by_ry.city)],
  [#usd(H.parking.driver_covers_ry) · #usd(H.parking.by_ry.bundled) · City gains #usd(
      H.parking.city_surplus_ry,
    )],
  [#usd(G.parking.driver_covers_ry) · #usd(G.parking.by_ry.bundled) · City gains #usd(
      G.parking.city_surplus_ry,
    )],
  [*All-in cost* (total + vehicle + parking)],
  [*#usd(L1.ry.total_hist + L1.parking.ry)*],
  [*#usd(L.ry.total_hist + L.parking.ry)*],
  [*#usd(H.ry.total_hist + H.private_ry.marginal + H.parking.ry) → #usd(
    H.ry.total_hist + H.private_ry.full + H.parking.ry,
  )*],
  [*#usd(G.ry.total_hist + G.private_ry.marginal + G.parking.ry) → #usd(
    G.ry.total_hist + G.private_ry.full + G.parking.ry,
  )*],
  [Likely range of the total (80%, back-tested)],
  [#rng(MC.l1.hist)],
  [#rng(MC.l2.hist)],
  [#rng(MC.h401.hist)],
  [#rng(MC.gdvp.hist)],
  [Stress-test range (assumptions pushed together)],
  [#usd(L1.sens.range_hist.at(0)) – #usd(L1.sens.range_hist.at(1))],
  [#usd(L.sens.range_hist.at(0)) – #usd(L.sens.range_hist.at(1))],
  [#usd(S.h_range_hist.at(0)) – #usd(S.h_range_hist.at(1))],
  [#usd(G.sens.range_hist.at(0)) – #usd(G.sens.range_hist.at(1))],
)

#text(size: 9pt, fill: luma(80))[Values are shown to the cent or dollar so the arithmetic can be
  followed. The *likely ranges* come from testing our estimating methods against published values
  (@backtest). There is an 80% chance the true value lies in the range if our estimates miss as
  often and by as much as they did in those tests. The 401's range is the widest, because its 1960s
  widening cost is unpublished and its trip length is assumed (tested on one road, the DVP;
  @bt-findings).]

=== Which year's riders and traffic <usage-year>

Costs are 2024's, but *usage is pre-pandemic for all four corridors*, so that they are compared like
for like. The roads' traffic volumes come from counts made in 2015–2019 (MTO publishes counts a few
years late, and no 2024 count exists for these stretches) and their occupancy from the 2016 cordon
count. For the subways, 2024 ridership had not recovered: the TTC counted #fmt(
  d.ridership_2019.subway_2024 / 1e6,
  dec: 1,
) M subway passengers in 2024 against #fmt(d.ridership_2019.subway_2019 / 1e6, dec: 1) M in 2019. So
the subway figures use 2024's costs with 2019's ridership, #pct(d.ridership_2019.subway_vs_2024 - 1)
more than 2024's. That is a fair pairing: TTC service in 2024 was already at #pct(
  d.ridership_2019.service_2024,
) of its pre-pandemic level, so carrying 2019's riders would not need more trains.
- *Assumptions:* subway boardings are 2024's scaled by the TTC's passengers by mode (2019 ÷ 2024),
  with the split between the lines kept at 2024's. Fares rise with ridership, so the fare per trip
  is unchanged.
- *With 2024's riders instead,* Line 1's total cost per trip would be #usd(
    L1.y2024.per_trip_hist,
    dec: 2,
  ) rather than #usd(L1.per_trip_hist, dec: 2) (net public #usd(
    L1.y2024.net_public_trip.hist,
    dec: 2,
  ) rather than #usd(L1.net_public_trip.hist, dec: 2)), and Line 2's #usd(
    L.y2024.per_trip_hist,
    dec: 2,
  ) rather than #usd(L.per_trip_hist, dec: 2) (net public #usd(L.y2024.net_public_trip.hist, dec: 2)
  rather than #usd(L.net_public_trip.hist, dec: 2)).
- *The roads* have no comparable 2024 figures. Car occupancy on GTHA expressways had fallen to
  1.08–1.09 by 2022; at that rate every road figure per person would be about 6% higher
  (@bt-findings).

=== For comparison: the same trip by Uber or Lyft <ridehail>

A ride-hail trip is the one way to make each corridor's average trip with no vehicle, parking or
fare system of your own. The City of Toronto publishes the fare of every Uber and Lyft trip in the
city, by ward and hour (City fees and HST included, tips and promotions not). Among #fmt(
  RH.weekday_trips / 1e6,
) M weekday trips in 2024, those within #RH.half_width_km km of each corridor's average trip length
cost:

#table(
  columns: (1.6fr, 1fr, 1fr, 1fr, 1fr),
  align: (left, right, right, right, right),
  table.header[2026 \$ per trip (2024 fares), weekday, before tip][#text(fill: l1c)[Line 1,
    #L1.trip_km km]][#text(fill: ttc)[Line 2, #L.trip_km km]][#text(fill: hwy)[401, #H.trip_km
    km]][#text(fill: gdc)[Gardiner–DVP, #G.trip_km km]],
  ..(
    ("am", [a.m. peak (6–9)]),
    ("midday", [midday (9–3)]),
    ("pm", [p.m. peak (3–7)]),
    ("all", [*all day*]),
  )
    .map(((k, lab)) => (
      lab,
      ..("l1", "l2", "h401", "gdvp").map(c => [#usd(RH.at(c).at(k).fare, dec: 2)]),
    ))
    .flatten(),
  [per rider-year (× #RY)], ..("l1", "l2", "h401", "gdvp").map(c => [#usd(RH.at(c).ry)]),
)

A ride-hail trip costs about #fmt(RH.l2.all.fare / L.per_trip_hist, dec: 1)× the full cost of a Line
2 trip (#usd(L.per_trip_hist, dec: 2), of which the rider pays #usd(L.fare_per_trip, dec: 2)), and
about #fmt(RH.h401.all.fare / ((H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY), dec: 1)×
the all-in cost of driving the same 401 trip in one's own car with full ownership (#usd(
  (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
  dec: 2,
)). The fare pays for a driver's time, which neither the subway's cost per rider nor a private car's
includes for the traveller, and the car's empty trips between riders. For the subways it is a
door-to-door trip of the same length by road, not the same route.

#figure(
  {
    let sc = 0.112pt
    charttitle([What one rider-year costs, by component], [2026 \$ per rider-year · one rider-year =
      480 one-way trips (2 a day × 240 workdays)])
    set align(left)
    v(8pt)
    grid(
      columns: (78pt, 1fr),
      row-gutter: 16pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#text(fill: l1c)[Line 1]],
      [
        #barrow(
          bar(
            (
              (v: L1.ry.opex, fill: c-ops, name: "Operations", val: usd(L1.ry.opex)),
              (v: L1.ry.renewal, fill: c-renew, name: "Renewal", val: usd(L1.ry.renewal)),
              (
                v: L1.ry.amort_hist,
                fill: c-amort,
                name: "Construction, as built",
                val: usd(L1.ry.amort_hist),
              ),
              (
                v: L1.ry.amort_repl - L1.ry.amort_hist,
                fill: c-repl,
                dashed: true,
                name: "Extra to rebuild today",
                val: "+" + usd(L1.ry.amort_repl - L1.ry.amort_hist),
                tc: c-amort,
              ),
            ),
            sc,
          ),
          [#totlabel(usd(L1.ry.total_hist), usd(L1.ry.total_repl))],
        )
      ],

      barlabel[#text(fill: ttc)[Line 2]],
      [
        #barrow(
          bar(
            (
              (v: L.ry.opex, fill: c-ops, name: "Operations", val: usd(L.ry.opex)),
              (v: L.ry.renewal, fill: c-renew, name: "Renewal", val: usd(L.ry.renewal)),
              (
                v: L.ry.amort_hist,
                fill: c-amort,
                name: "Construction, as built",
                val: usd(L.ry.amort_hist),
              ),
              (
                v: L.ry.amort_repl - L.ry.amort_hist,
                fill: c-repl,
                dashed: true,
                name: "Extra to rebuild today",
                val: "+" + usd(L.ry.amort_repl - L.ry.amort_hist),
                tc: c-amort,
              ),
            ),
            sc,
          ),
          [#totlabel(usd(L.ry.total_hist), usd(L.ry.total_repl))],
        )
      ],

      barlabel[#text(fill: hwy)[401]],
      [
        #barrow(
          bar(
            (
              (
                v: H.ry.om + H.ry.rehab + H.ry.amort_hist,
                fill: c-ops,
                name: [Operations + rehabilitation + construction (breakdown in @fig-401-zoom)],
                val: none,
              ),
              (v: H.ry.amort_repl - H.ry.amort_hist, fill: c-repl, dashed: true),
            ),
            sc,
          ),
          [#totlabel(usd(H.ry.total_hist), usd(H.ry.total_repl))],
        )
      ],

      barlabel[#text(fill: gdc)[Gardiner–DVP]],
      [
        #barrow(
          bar(
            (
              (
                v: G.ry.om,
                fill: c-ops,
                name: [Operations #usd(G.ry.om) + renewal #usd(G.ry.rehab) + construction #usd(
                    G.ry.amort_hist,
                  ) (details in @gdvp)],
                val: none,
              ),
              (v: G.ry.rehab, fill: c-renew, name: "Renewal", val: usd(G.ry.rehab)),
              (v: G.ry.amort_hist, fill: c-amort),
              (v: G.ry.amort_repl - G.ry.amort_hist, fill: c-repl, dashed: true),
            ),
            sc,
          ),
          [#totlabel(usd(G.ry.total_hist), usd(G.ry.total_repl))],
        )
      ],
    )
  },
  caption: [Cost per rider-year, by component. "As built" values construction at what was actually
    spent, inflated to 2026 dollars (historical-cost basis); "to rebuild today" adds the dashed
    segment, valuing construction at today's prices (replacement-cost basis). Divide by #RY for the
    cost per trip. The road bars are short because drivers supply their own vehicles and parking;
    @fig-allin adds them.],
) <fig-components>

#figure(
  {
    let sc = 0.04pt
    charttitle([All-in cost of one rider-year: corridor + own vehicle + parking at one end], [2026
      \$ per rider-year (480 one-way trips), as built · per trip = ÷ 480])
    set align(left)
    v(8pt)
    let row(nm, c, X, car: true) = (
      barlabel[#text(fill: c)[#nm]],
      barrow(
        bar(
          (
            (v: X.ry.total_hist, fill: c-ops, name: "Corridor", val: usd(X.ry.total_hist)),
            ..if car {
              (
                (
                  v: X.private_ry.marginal,
                  fill: c-priv,
                  name: "Car running",
                  val: usd(X.private_ry.marginal),
                ),
              )
            } else { () },
            (v: X.parking.ry, fill: c-park, name: "Parking, one end", val: usd(X.parking.ry)),
            ..if car {
              (
                (
                  v: X.private_ry.full - X.private_ry.marginal,
                  fill: c-priv2,
                  dashed: true,
                  name: "Rest of ownership",
                  val: "+" + usd(X.private_ry.full - X.private_ry.marginal),
                  tc: c-priv.darken(45%),
                ),
              )
            } else { () },
          ),
          sc,
          above: false,
        ),
        text(font: "Fira Sans", size: 7.5pt)[#if car [*#usd(
            X.ry.total_hist + X.private_ry.marginal + X.parking.ry,
          )* · #usd((X.ry.total_hist + X.private_ry.marginal + X.parking.ry) / RY, dec: 2)/trip \
          #text(fill: luma(60), size: 6.8pt)[corridor #usd(X.ry.total_hist) + car #usd(
              X.private_ry.marginal,
            ) + parking #usd(X.parking.ry)] \ #text(fill: luma(100))[#usd(
              X.ry.total_hist + X.private_ry.full + X.parking.ry,
            ) with full ownership]] else [*#usd(X.ry.total_hist + X.parking.ry)* · #usd(
            (X.ry.total_hist + X.parking.ry) / RY,
            dec: 2,
          )/trip]],
      ),
    )
    grid(
      columns: (70pt, 1fr),
      row-gutter: 12pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      ..row([Line 1], l1c, L1, car: false),
      ..row([Line 2], ttc, L, car: false),
      ..row([401], hwy, H),
      ..row([Gardiner–DVP], gdc, G),
    )
  },
  caption: [All-in cost per rider-year. "Corridor" is the as-built total cost from @fig-components.
    For drivers, the car's running cost is pro-rated by the kilometres driven on the corridor; the
    dashed segment adds the rest of full car ownership. "Parking, one end" is a space at the
    destination for drivers and the TTC's commuter lots for subway riders (#usd(L.parking.ry), too
    small to see; @parking). Counted this way, driving these corridors costs as much as riding the
    subway or more, but most of the driving cost is paid privately: by drivers, employers, landlords
    and shops.],
) <fig-allin>

#figure(
  {
    let W = 290pt
    charttitle([Who pays for one rider-year], [Bar length = share of each corridor's cost · amounts
      in 2026 \$ per rider-year (480 one-way trips)])
    let t = L.ry.total_hist
    let ht = H.ry.total_hist
    set align(left)
    v(8pt)
    grid(
      columns: (78pt, auto, 1fr),
      row-gutter: 16pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      barlabel[#text(fill: l1c)[Line 1]],
      bar(
        (
          (
            v: L1.pay_ry.riders / L1.ry.total_hist,
            fill: c-rider,
            name: "Riders (fares)",
            val: usd(L1.pay_ry.riders),
          ),
          (
            v: L1.pay_ry.city / L1.ry.total_hist,
            fill: c-city,
            name: "City of Toronto (+ York Region)",
            val: usd(L1.pay_ry.city),
          ),
          (
            v: L1.pay_ry.prov / L1.ry.total_hist,
            fill: c-ont,
            name: "Ontario",
            val: usd(L1.pay_ry.prov),
          ),
          (
            v: L1.pay_ry.fed / L1.ry.total_hist,
            fill: c-can,
            name: "Canada",
            val: usd(L1.pay_ry.fed),
          ),
          (
            v: L1.pay_detail_ry.op_ancillary / L1.ry.total_hist,
            fill: c-rider.lighten(45%),
            name: "TTC revenue " + usd(L1.pay_detail_ry.op_ancillary) + " · other public",
            val: usd(L1.pay_ry.other - L1.pay_detail_ry.op_ancillary),
            tc: c-rider.darken(50%),
          ),
          (v: (L1.pay_ry.other - L1.pay_detail_ry.op_ancillary) / L1.ry.total_hist, fill: c-other),
        ),
        W,
      ),
      endlabel[#usd(L1.ry.total_hist)],

      barlabel[#text(fill: ttc)[Line 2]],
      bar(
        (
          (
            v: L.pay_ry.riders / t,
            fill: c-rider,
            name: "Riders (fares)",
            val: usd(L.pay_ry.riders),
          ),
          (v: L.pay_ry.city / t, fill: c-city, name: "City of Toronto", val: usd(L.pay_ry.city)),
          (v: L.pay_ry.prov / t, fill: c-ont, name: "Ontario", val: usd(L.pay_ry.prov)),
          (v: L.pay_ry.fed / t, fill: c-can, name: "Canada", val: usd(L.pay_ry.fed)),
          (
            v: L.pay_detail_ry.op_ancillary / t,
            fill: c-rider.lighten(45%),
            name: "TTC revenue " + usd(L.pay_detail_ry.op_ancillary) + " · other public",
            val: usd(L.pay_ry.other - L.pay_detail_ry.op_ancillary),
            tc: c-rider.darken(50%),
          ),
          (v: (L.pay_ry.other - L.pay_detail_ry.op_ancillary) / t, fill: c-other),
        ),
        W,
      ),
      endlabel[#usd(t)],

      barlabel[#text(fill: hwy)[401 (car occupant)]],
      bar(
        (
          (
            v: H.tax_ry.car_prov / ht,
            fill: c-ont2,
            name: "Ontario (gas tax)",
            val: usd(H.tax_ry.car_prov),
            tc: c-ont.darken(45%),
          ),
          (
            v: (ht - H.tax_ry.car_prov) / ht,
            fill: c-ont,
            name: "Ontario (other general revenue)",
            val: usd(ht - H.tax_ry.car_prov),
          ),
        ),
        W,
      ),
      endlabel[#usd(ht)],

      barlabel[#text(fill: gdc)[Gardiner–DVP]],
      bar(
        (
          (
            v: G.tax_ry.car_prov / G.ry.total_hist,
            fill: c-ont2,
            name: "Ont. (gas tax)",
            val: usd(G.tax_ry.car_prov),
            tc: c-ont.darken(45%),
          ),
          (
            v: (G.pay_ry.prov - G.tax_ry.car_prov) / G.ry.total_hist,
            fill: c-ont,
            name: "Ontario (2024 New Deal transfer; most of original construction)",
            val: usd(G.pay_ry.prov - G.tax_ry.car_prov),
          ),
          (v: G.pay_ry.city / G.ry.total_hist, fill: c-city, name: "City", val: usd(G.pay_ry.city)),
        ),
        W,
      ),
      endlabel[#usd(G.ry.total_hist)],

      [],
      bar(
        (
          (
            v: H.tax_ry.car_fed / ht,
            fill: c-can.lighten(60%),
            dashed: true,
            name: "Federal excise drivers also pay",
            val: usd(H.tax_ry.car_fed),
            tc: c-can.darken(45%),
          ),
        ),
        W,
      ),
      text(font: "Fira Sans", size: 7.5pt, fill: luma(70))[← 401 drivers' federal excise; Ottawa
        spends \$0 on either road],
    )
  },
  caption: [Who pays each rider-year (historical basis), as shares of each corridor's cost. Line 1's
    rider share includes \$#fmt(L1.pay_detail_ry.hist_riders) of 1950s construction paid from TTC
    fares. "TTC revenue" is the TTC's own non-fare income (advertising, parking, rents): like fares,
    it is not public money. "Other public" is TTC reserves and minor capital sources. For the roads,
    "Ontario (gas tax)" is the part of Ontario's spending matched by these drivers' own Ontario gas
    tax. The Gardiner–DVP was City-owned in 2024, but Ontario's New Deal transfer (\$204.4 M)
    covered almost all of that year's costs ahead of the 2027 upload. Bars are the same length
    because they show shares, not dollars; the dollar amount of each total is at the right.],
) <fig-payers>

== Eight things to take away

#let sub-lo = calc.min(L1.ry.total_hist, L.ry.total_hist)
#let sub-hi = calc.max(L1.ry.total_hist, L.ry.total_hist)
// "a to b", or just "a" when both round the same
#let span(a, b) = {
  let (x, y) = (calc.round(calc.min(a, b)), calc.round(calc.max(a, b)))
  if x == y { fmt(x) } else { fmt(x) + " to " + fmt(y) }
}
+ *Per trip, a subway line costs about #span(
    L1.ry.total_hist / H.ry.total_hist,
    L.ry.total_hist / H.ry.total_hist,
  ) times as much as the 401 in total* (#usd(L1.per_trip_hist, dec: 2) and #usd(
    L.per_trip_hist,
    dec: 2,
  ) against #usd(H.per_trip_hist, dec: 2)), and about #span(
    L1.net_public_ry.hist / H.ry.total_hist,
    L.net_public_ry.hist / H.ry.total_hist,
  ) times as much in public money once fares are taken off. The TTC's bill includes the trains, the
  electricity and the drivers; 401 users buy and run their own cars. With their car costs and a
  parking space at the destination added, a 401 rider-year costs #usd10(
    H.ry.total_hist + H.private_ry.marginal + H.parking.ry,
  )–#usd10(H.ry.total_hist + H.private_ry.full + H.parking.ry), more than the subways' #usd10(
    sub-lo + L.parking.ry,
  )–#usd10(sub-hi + L.parking.ry) (@fig-allin). Parking alone (#usd(H.parking.trip, dec: 2) a trip)
  costs about as much as a subway trip; most of it is paid by employers, landlords and shops rather
  than the driver.
+ *Line 1 and Line 2 cost almost the same per rider-year* (#usd(L1.ry.total_hist) and #usd(
    L.ry.total_hist,
  )). Line 1 is longer, older and includes the \$3.2 B 2017 extension to Vaughan, but it carries
  #fmt((L1.boardings_M / L.boardings_M - 1) * 100)% more riders.
#let share(X, k) = X.pay_ry.at(k) / X.ry.total_hist
+ *Subway riders pay about #span(share(L1, "riders") * 100, share(L, "riders") * 100)% of their
  line's cost in fares.* The City of Toronto pays #span(
    share(L1, "city") * 100,
    share(L, "city") * 100,
  )%, Ontario #span(share(L1, "prov") * 100, share(L, "prov") * 100)% and Ottawa #span(
    share(L1, "fed") * 100,
    share(L, "fed") * 100,
  )% (@fig-payers).
+ *Ontario pays all of the 401's cost, and Ottawa pays none of it.* Drivers' car-specific taxes
  (#usd(H.tax_ry.car_prov + H.tax_ry.car_fed) per rider-year) equal about #pct(
    (H.tax_ry.car_prov + H.tax_ry.car_fed) / H.ry.total_hist,
  ) of the road's historical-basis cost, but only the Ontario part (#usd(H.tax_ry.car_prov)) goes to
  the government that pays for the road. That part is not earmarked either: it goes into general
  revenue. The federal excise (#usd(H.tax_ry.car_fed)) goes to Ottawa.
+ *The Gardiner–DVP costs the public #fmt(calc.round(G.ry.total_hist / H.ry.total_hist))× as much
  per trip as the 401* (#usd(G.per_trip_hist, dec: 2) a trip, #usd(G.ry.total_hist) per rider-year),
  mainly because the City is rebuilding the 60-year-old elevated Gardiner (≈#usd(G.annual_M.rehab) M
  a year of renewal). The City's own 2015 study found that a toll of about 10¢/km (≈#fmt(
    G.toll_break_even_per_km_2024 * 100,
  )¢ today) would have paid for both roads in full. That is ≈#usd(G.toll_break_even_ry) per
  rider-year, against #usd(G.tax_ry.car_prov + G.tax_ry.car_fed) in fuel taxes. Ontario refused to
  allow tolls and is now taking the roads over.
+ *Under optimal conditions, every corridor could cost about half as much per rider, or less*
  (@optimal). Building at best-practice costs and running at European rates would cut the subways'
  replacement-basis cost by ≈50%. It would cut the Gardiner–DVP's by ≈75%, mostly by never letting
  renewal fall behind. Tolls of 3–7¢/km would then pay for each road in full.
+ *Transparency runs in opposite directions.* The TTC publishes its money in detail, including
  fares, subsidies and every capital funding source, but only for the agency as a whole, never per
  line. MTO publishes excellent traffic counts and provincewide budgets, but no cost of any kind for
  this stretch of the 401. The City is the most open of the three: it published the Gardiner–DVP's
  capital budget, rehabilitation contracts and a full-cost tolling study (@transparency).
+ *The 401 numbers are much shakier than the others, but the ranking is not.* When each estimating
  method is tested against published values (@backtest), the likely range for a 401 trip is #rngt(
    MC.h401.hist,
  ) against #rngt(MC.l2.hist) for Line 2. In #fmt(MC.p_l2_gt_h401_hist * 100, dec: 1)% of
  simulations Line 2 costs more per trip than the 401, by a factor of #fmt(
    MC.ratios.l2_h401_hist.p10,
  )–#fmt(MC.ratios.l2_h401_hist.p90). The weakest inputs are the 401's 1960s widening cost,
  replacement costs, road maintenance and trip length.

== The corridors in the GTA's transportation money <gta-flows>

#let GF = json("../data-analysis/output/gta_flows.json")
#let GM = GF.M
#let GP = GF.pop
#let bn(x) = "$" + fmt(x / 1e9, dec: 1) + " B"
#let mn(x) = "$" + fmt(x / 1e6) + " M"
#let mp(x) = fmt(x / 1e6, dec: 2) + " M"
// a share, with a decimal when it is under 10%
#let pc(x) = if x < 0.1 { fmt(x * 100, dec: 1) + "%" } else { pct(x) }
// Alluvial (Sankey) diagram. nodes: (id, col, val, fill, lab, lines); links: (from, to, val, fill).
// Each column is stacked in the order given and centred; bands leave and enter each node in the order the links are listed.
// Where each node sits: top and height, column by column (shared with the side panels below).
#let alluvial-pos(nodes, ncols, k, H, gap: 6pt, minh: 1.4pt) = {
  let pos = (:)
  for c in range(ncols) {
    let col = nodes.filter(n => n.col == c)
    let tot = (
      col.map(n => calc.max(n.val * k, minh)).sum(default: 0pt) + gap * calc.max(col.len() - 1, 0)
    )
    let y = (H - tot) / 2
    for n in col {
      let h = calc.max(n.val * k, minh)
      pos.insert(n.id, (y: y, h: h, out: 0pt, inn: 0pt))
      y += h + gap
    }
  }
  pos
}
// Labels have no background. A node with flows on both sides (a junction) is drawn wider and labelled inside, rotated
// along its middle in white, so the label reads as belonging to the whole bar; if that label is longer than the bar,
// it goes just below the bar instead. Other nodes are labelled beside: the first column's to the left, the rest to the
// right, centred on the node and nudged down to clear the label above.
#let alluvial(
  nodes,
  links,
  xs,
  k,
  H,
  gap: 6pt,
  nw: 6pt,
  jw: 16pt,
  minh: 1.4pt,
  lw: 98pt,
  lw-last: 118pt,
  W: TW,
) = {
  let pos = alluvial-pos(nodes, xs.len(), k, H, gap: gap, minh: minh)
  let junction(id) = links.any(l => l.to == id) and links.any(l => l.from == id)
  let width(id) = if junction(id) { jw } else { nw }
  let ink = luma(25)
  set text(font: "Fira Sans")
  box(width: W, height: H, context {
    let pos = pos // a local copy: the bands below advance each node's in/out offsets
    for l in links {
      let s = nodes.find(n => n.id == l.from)
      let t = nodes.find(n => n.id == l.to)
      let th = calc.max(l.val * k, 0.8pt)
      let (x0, x1) = (xs.at(s.col) + width(s.id), xs.at(t.col))
      let y0 = pos.at(l.from).y + pos.at(l.from).out
      let y1 = pos.at(l.to).y + pos.at(l.to).inn
      pos.at(l.from).out += th
      pos.at(l.to).inn += th
      let xm = (x0 + x1) / 2
      place(curve(
        fill: l.fill,
        stroke: none,
        curve.move((x0, y0)),
        curve.cubic((xm, y0), (xm, y1), (x1, y1)),
        curve.line((x1, y1 + th)),
        curve.cubic((xm, y1 + th), (xm, y0 + th), (x0, y0 + th)),
        curve.close(mode: "straight"),
      ))
    }
    for n in nodes {
      let p = pos.at(n.id)
      place(dx: xs.at(n.col), dy: p.y, rect(
        width: width(n.id),
        height: p.h,
        fill: n.fill,
        stroke: none,
      ))
    }
    // which junction labels fit inside their bar
    let inside(n) = {
      let m = measure(block(text(6.2pt, n.lab)))
      junction(n.id) and m.width + 4pt <= pos.at(n.id).h and m.height <= jw + 1pt
    }
    for c in range(xs.len()) {
      let last = -100pt
      for n in nodes.filter(n => n.col == c) {
        let p = pos.at(n.id)
        if inside(n) {
          place(dx: xs.at(c), dy: p.y, box(width: jw, height: p.h, align(center + horizon, rotate(
            -90deg,
            reflow: true,
            block({
              set par(leading: 0.3em)
              align(center, text(6.2pt, fill: white, n.lab))
            }),
          ))))
          continue
        }
        if junction(n.id) {
          // too long for its bar: centred just below it, clear of the next column's labels
          place(dx: xs.at(c) + jw / 2 - 40pt, dy: p.y + p.h + 1.5pt, box(width: 80pt, {
            set par(leading: 0.3em)
            align(center, text(6.2pt, fill: ink, n.lab))
          }))
          continue
        }
        let lh = n.at("lines", default: 2) * 8pt
        let top = calc.max(p.y + p.h / 2 - lh / 2, last + 1.5pt)
        last = top + lh
        let body = text(6.6pt, fill: ink, n.lab)
        if c == 0 {
          place(dx: xs.at(c) - lw - 3pt, dy: top, box(width: lw, align(right, body)))
        } else {
          place(dx: xs.at(c) + width(n.id) + 2pt, dy: top, box(
            width: if c == xs.len() - 1 { lw-last } else { lw },
            body,
          ))
        }
      }
    }
  })
}

Where do the four corridors sit among everything governments spend on transportation? @fig-gta-flows
follows one year of *public* money (fares and other user fees left out) from the government that
provides it, to where it is spent, to the mode, to the corridors. Unlike the rest of this document,
it counts money *spent in the year*: operating spending plus capital investment, not the amortized
construction cost. Below it, a parallel stream follows Ontario's population to the GTA and to the
people who use each corridor, counted as full-time commuters (a rider-year of #RY trips, as
elsewhere). Each stream is drawn twice, with the same nodes and links: once sized by its own
quantity, and once, to its right, sized by the other. The money stream sized by people shows how
many people each flow of money serves; the population stream sized by money shows how much money
reaches each group of people.

#let ccol(c) = c.transparentize(55%)
#let grey-band = luma(150).transparentize(60%)
#let gta-fig = [#figure(
  {
    charttitle(
      [Transportation money and people: Ontario → the GTA → mode → the four corridors],
      [public money spent in 2024 (municipalities: calendar 2024; Province and Metrolinx: 2024–25),
        in 2026 \$ per year · population: 2021 Census · corridor users: full-time-commuter
        equivalents · each stream is drawn twice, sized by money and by people],
    )
    set align(left)
    let xs = (60pt, 133pt, 199pt, 242pt)
    let (W, gutter) = (322pt, 18pt)
    let (HM, HP) = (186pt, 112pt)
    let C = GM.corridors
    let U = GP.users
    // A stream: node spec (id, col, fill, name, lines) and links (from, to, fill); `lv` gives each link's size.
    // A node's size is the larger of what flows in and what flows out.
    let build(spec, links, lv) = {
      let ls = links.map(l => (..l, val: lv.at(l.from + ">" + l.to)))
      let size(id) = calc.max(
        ls.filter(l => l.from == id).map(l => l.val).sum(default: 0),
        ls.filter(l => l.to == id).map(l => l.val).sum(default: 0),
      )
      (spec.map(n => (..n, val: size(n.id))), ls)
    }
    let draw(spec, links, lv, H, labf) = {
      let (nodes, ls) = build(spec, links, lv)
      let top = calc.max(
        ..range(4).map(c => nodes.filter(n => n.col == c).map(n => n.val).sum(default: 0)),
      )
      let k = (H - 14pt) / top
      let nodes = nodes.map(n => (..n, lab: labf(n, nodes)))
      alluvial(nodes, ls, xs, k, H, lw: 56pt, lw-last: 80pt, W: W)
    }
    let gtav(nodes) = nodes.find(n => n.id == "gta").val
    let share(n, nodes) = if n.col >= 2 { " · " + pc(n.val / gtav(nodes)) } else { "" }
    let money-lab(n, nodes) = [*#n.name* \ #(
        if n.val < 0.995e9 { mn(n.val) } else { bn(n.val) }
      )#share(n, nodes)]
    let people-lab(n, nodes) = [*#n.name* \ #mp(n.val)#share(n, nodes)]

    // ---- the money topology
    let mspec = (
      (id: "ont", col: 0, fill: c-ont, name: "Ontario"),
      (id: "can", col: 0, fill: c-can, name: "Federal"),
      (id: "mun", col: 0, fill: c-city, name: "Municipal"),
      (id: "gta", col: 1, fill: luma(70), name: "The GTA"),
      (id: "rest", col: 1, fill: luma(170), name: "Rest of Ontario"),
      (id: "roads", col: 2, fill: luma(110), name: "Roads"),
      (id: "transit", col: 2, fill: luma(110), name: "Transit"),
      (id: "hwys", col: 3, fill: hwy, name: "401 + Gardiner–DVP"),
      (id: "oroads", col: 3, fill: luma(185), name: "Other roads"),
      (id: "subs", col: 3, fill: ttc, name: "Lines 1 + 2"),
      (id: "otransit", col: 3, fill: luma(185), name: "Other transit"),
    )
    let mlinks = (
      (from: "ont", to: "gta", fill: ccol(c-ont)),
      (from: "ont", to: "rest", fill: ccol(c-ont)),
      (from: "can", to: "gta", fill: ccol(c-can)),
      (from: "can", to: "rest", fill: ccol(c-can)),
      (from: "mun", to: "gta", fill: ccol(c-city)),
      (from: "gta", to: "roads", fill: grey-band),
      (from: "gta", to: "transit", fill: grey-band),
      (from: "roads", to: "hwys", fill: ccol(hwy)),
      (from: "roads", to: "oroads", fill: grey-band),
      (from: "transit", to: "subs", fill: ccol(ttc)),
      (from: "transit", to: "otransit", fill: grey-band),
    )
    let m-in-money = (
      "ont>gta": GM.ont_gta,
      "ont>rest": GM.ont_rest,
      "can>gta": GM.can_gta,
      "can>rest": GM.can_rest,
      "mun>gta": GM.mun_gta,
      "gta>roads": GM.gta_roads,
      "gta>transit": GM.gta_transit,
      "roads>hwys": C.h401 + C.gdvp,
      "roads>oroads": GM.other_roads,
      "transit>subs": C.l1 + C.l2,
      "transit>otransit": GM.other_transit,
    )
    let m-in-people = GF.money_topology_in_people.links

    // ---- the population topology
    let pspec = (
      (id: "on", col: 0, fill: luma(90), name: "Ontario"),
      (id: "gta", col: 1, fill: luma(70), name: "The GTA"),
      (id: "rest", col: 1, fill: luma(170), name: "Rest of Ontario"),
      (id: "hwys", col: 3, fill: hwy, name: "401 + Gardiner–DVP users"),
      (id: "subs", col: 3, fill: ttc, name: "Lines 1 + 2 users"),
      (id: "other", col: 3, fill: luma(185), name: "Other GTA residents"),
    )
    let plinks = (
      (from: "on", to: "gta", fill: grey-band),
      (from: "on", to: "rest", fill: grey-band),
      (from: "gta", to: "hwys", fill: ccol(hwy)),
      (from: "gta", to: "subs", fill: ccol(ttc)),
      (from: "gta", to: "other", fill: grey-band),
    )
    let p-in-people = (
      "on>gta": GP.gta,
      "on>rest": GP.rest,
      "gta>hwys": U.h401 + U.gdvp,
      "gta>subs": U.l1 + U.l2,
      "gta>other": GP.other_gta,
    )
    let p-in-money = GF.population_topology_in_money.links

    let heads(a, b, c, d) = box(width: W, height: 12pt, {
      for (x, t) in xs.zip((a, b, c, d)) {
        place(dx: x - 32pt, box(width: 70pt, align(center, text(
          font: "Fira Sans",
          6.8pt,
          weight: "semibold",
          fill: luma(60),
          t,
        ))))
      }
    })
    let ptitle(t) = box(width: W, height: 11pt, align(center, text(
      font: "Fira Sans",
      7.6pt,
      weight: "bold",
      t,
    )))
    grid(
      columns: (W, W),
      column-gutter: gutter,
      row-gutter: 2pt,
      ptitle([Money, sized by dollars]),
      ptitle([The same money stream, sized by the people it serves]),

      heads([Who pays], [Where], [Mode], [Corridor]),
      heads([Who pays], [Where], [Mode], [Corridor]),

      draw(mspec, mlinks, m-in-money, HM, money-lab),
      draw(mspec, mlinks, m-in-people, HM, people-lab),
    )
    v(10pt)
    grid(
      columns: (W, W),
      column-gutter: gutter,
      row-gutter: 2pt,
      ptitle([People, sized by population]),
      ptitle([The same population stream, sized by the money that reaches them]),

      heads([Population], [Where they live], [], [Who uses the corridors]),
      heads([Population], [Where they live], [], [Who uses the corridors]),

      draw(pspec, plinks, p-in-people, HP, people-lab),
      draw(pspec, plinks, p-in-money, HP, money-lab),
    )
  },
  caption: [Each stream drawn twice with the same nodes and links. Top left: public money for
    transportation, by payer, place, mode and corridor; top right: the same stream sized by people.
    Each place's residents are split among the payers by their share of its money, the GTA's between
    roads and transit by how its residents commuted in 2016 (#pct(
      GF.money_topology_in_people.transit_share,
    ) by transit; walking and cycling count with roads), and each corridor by its users. Bottom
    left: Ontario's population down to the corridors' users; bottom right: the same stream sized by
    the public money that reaches each group. Percentages are shares of the GTA's. Corridor users
    are full-time-commuter equivalents and overlap. The rest of Ontario's money leaves out its
    municipalities' own, which the diagram does not follow.],
) <fig-gta-flows>]
#context if target() == "html" { gta-fig } else { page(flipped: true, gta-fig) }

*What the diagram shows.*
- *Per user, the subways get about #fmt(calc.round(
    ((GM.corridors.l1 + GM.corridors.l2) / (GP.users.l1 + GP.users.l2))
      / ((GM.corridors.h401 + GM.corridors.gdvp) / (GP.users.h401 + GP.users.gdvp)),
  ))× as much as the expressways:*
  #usd((GM.corridors.l1 + GM.corridors.l2) / (GP.users.l1 + GP.users.l2)) against #usd(
    (GM.corridors.h401 + GM.corridors.gdvp) / (GP.users.h401 + GP.users.gdvp),
  ) per full-time user in 2024. By corridor, it was about #usd(GM.corridors.h401 / GP.users.h401) on
  the 401, #usd(GM.corridors.gdvp / GP.users.gdvp) on the Gardiner–DVP, #usd(
    GM.corridors.l1 / GP.users.l1,
  ) on Line 1 and #usd(GM.corridors.l2 / GP.users.l2) on Line 2. These match the net public costs
  per rider-year in @headline in order of magnitude; they differ because they count 2024 spending
  rather than amortized cost, and 2024 fares.
- *Transit gets most of the GTA's public transportation money,* #pct(GM.gta_transit / GM.gta) of it,
  but most of that is Metrolinx building new lines (#bn(GF.parts.metrolinx_gta) in the GTA, mainly
  capital: the Ontario Line, the Scarborough and Yonge North subway extensions, the Eglinton and
  Finch West LRTs, GO Expansion). Running and renewing Lines 1 and 2 takes #pct(
    (GM.corridors.l1 + GM.corridors.l2) / GM.gta_transit,
  ) of the transit money.
- *The GTA's municipalities pay #pct(GM.mun_gta / GM.gta) of it* from their own revenue, mostly
  property tax: #bn(GF.parts.muni.toronto_transit.own) of the City's own money for the TTC and #bn(
    GF.parts.muni.toronto_roads.own + GF.parts.muni.gta_other_roads.own,
  ) for municipal roads across the GTA. The Province pays #pct(GM.ont_gta / GM.gta), and the federal
  government #pct(GM.can_gta / GM.gta).
- *The GTA has #pct(GP.gta / GP.ontario) of Ontario's people* and receives #pct(
    (GM.ont_gta + GM.can_gta) / (GM.ontario + GM.canada),
  ) of the provincial and federal transportation money. Per resident, all public transportation
  money comes to #usd(GF.per_person.gta) a year in the GTA against #usd(
    GF.per_person.rest_with_municipal,
  ) in the rest of Ontario, counting each area's municipalities' own money (#usd(GF.per_person.rest)
  without it).

*Where the numbers come from.*
- *Municipal money* #g("A"): the 2024 Financial Information Returns that every Ontario municipality
  files with the Province (schedules 40, 51, 12 and 10): operating spending (expenses less
  amortization) plus new capital assets, for roads and transit, less user fees and grants from other
  municipalities, and split by the grants received from Ontario and Canada. The GTA is the City of
  Toronto and the regions of Durham, Halton, Peel and York with their lower-tier municipalities.
  Toronto puts all of its Canada Community-Building Fund money into the TTC; elsewhere half is
  assumed to go to roads (#g("D")).
- *Metrolinx* #g("A"): its 2024–25 audited statements, #bn(GF.parts.metrolinx_total) from the
  Province (operating subsidy and capital contributions). The share spent in the GTA, #pct(
    GF.parts.mx_gta_share,
  ), is our estimate (#g("D")): the Hamilton LRT and the outer ends of GO lines are outside it.
- *Provincial highways* #g("A"): #bn(GF.parts.highways_total) in 2024–25 (capital #bn(3387e6),
  Ontario Budget 2025; operations #bn(652e6), MTO Estimates). The GTA's share, #pct(
    GF.parts.hwy_gta_share,
  ), is our estimate (#g("D")): the GTA has about 5% of the provincial highway lane-km but much of
  the expansion and the costliest maintenance. No public source splits MTO's spending by region.
- *Federal money passing through the Province* (#g("D")): Ontario received #bn(
    GF.parts.fed_infra_to_ontario,
  ) from federal infrastructure programs in 2024–25, for every sector. We take 70% as transit (its
  share of Ontario's Investing in Canada allocation) and, after what reached municipalities, #bn(
    GF.parts.fed_via_ontario_to_metrolinx,
  ) as Canada's share of Metrolinx's capital.
- *The corridors*: 2024 operations and renewal from this document's model (@line2, @line1, @h401,
  @gdvp), less 2024 fares and the TTC's own revenue.
- *People* #g("A"): the 2021 Census. Corridor users are the model's rider-years at pre-pandemic
  usage (@usage-year).

= Scope, units and method

== The four corridors

#table(
  columns: (0.75fr, 1.4fr, 1.4fr, 1.6fr, 1.6fr),
  align: (left, left, left, left, left),
  table.header[][#text(fill: l1c)[Line 1 Yonge–University]][#text(fill: ttc)[Line 2
    Bloor–Danforth]][#text(fill: hwy)[Highway 401, Hwy 427 → Kennedy Rd]][#text(fill: gdc)[Gardiner
    Expressway + Don Valley Parkway]],
  [Length],
  [38.4 km, Vaughan–Union–Finch (U-shaped), 38 stations],
  [26.2 km, Kipling to Kennedy, 31 stations],
  [≈27 km. 8 lanes through the 427 junction, 12 lanes to Hwy 409, then 12–16-lane
    collector–express],
  [33 km: Gardiner 18.0 km (Hwy 427 to the Don; 6.8 km elevated; 6 lanes, 10 west of the Humber) +
    DVP 15.0 km (Gardiner to Hwy 401; mostly 6 lanes)],

  [Opened],
  [1954 (Union–Eglinton); extended 1963, 1973–74, 1978, 1996 and 2017],
  [1966 (Keele–Woodbine); extended 1968 and 1980],
  [1956 as the Toronto Bypass; widened 1963–72],
  [Gardiner 1955–65; DVP 1961–66],

  [Use (pre-pandemic; @usage-year)],
  [669,000 weekday boardings (Nov 2024); ≈#fmt(L1.boardings_M) M a year at 2019 ridership],
  [438,000 weekday boardings (Nov 2024); ≈#fmt(L.boardings_M) M a year at 2019 ridership],
  [≈360,000–417,000 vehicles/day (2016–2019 counts); ≈#fmt(H.vkm_B, dec: 1) B vehicle-km a year],
  [Gardiner ≈140,000, DVP ≈100,000–110,000 vehicles per weekday (2015 counts); ≈#fmt(
      G.vkm_B,
      dec: 2,
    ) B vehicle-km a year],

  [Owner],
  [TTC (City of Toronto agency)],
  [TTC],
  [Ontario Ministry of Transportation (MTO)],
  [City of Toronto; transfer to Ontario agreed in the 2023 New Deal, due fall 2027],
)

The 401 stretch was chosen to match Line 2's length and its east–west extent. Both run from
Etobicoke near Highway 427 to Kennedy Road in Scarborough, about 8 km apart. Line 1 runs north–south
and crosses the 401 at Yonge Street and at Allen Road. No stretch of highway parallels it, so it is
compared with the same 401 stretch on a per-rider-year basis. The Gardiner–DVP is the closest road
counterpart to Line 1: an L-shaped, City-built pair of expressways that carries commuters into and
out of downtown. It is treated as one corridor.

== Cost categories

- *Construction (amortized).* Two bases are used, because they answer different questions:
  - _Historical cost_: what was actually spent, inflated to 2026 dollars and spread evenly over the
    asset's life (100 years for subway tunnels and structures, 75 years for freeway grading and
    structures). This is the accounting view.
  - _Replacement cost_: what building the corridor today would cost, spread over the same life. This
    is the economic view: what the corridor is "worth" each year.
- *Renewal*: repaving, bridge rehabilitation, new trains, signals, escalators. This is shown as a
  steady annual average rather than 2024's actual spending, which goes up and down from year to
  year.
- *Operations & maintenance*: for the subway lines, TTC operating costs (staff, power, vehicle
  maintenance, overhead). For the 401, MTO's snow and ice control, lighting, traffic management,
  patrol and minor repairs.

- *Parking, both ends.* Every car trip needs a parking space at each end. At home it is a driveway,
  garage or street space. At the destination it is a space at work, at school or at the shops, or a
  paid lot downtown. A subway trip needs none, unless the rider drives to a commuter lot (≈2% of TTC
  riders do). Parking is not part of the corridor, and most of it is not paid by the person parking.
  It is still a real cost of making the trip by car. We count *one end*: the destination space for
  drivers, and the TTC's commuter lots for subway riders (@parking). The home end is excluded,
  because a household usually keeps its home parking whether or not it commutes by car.

Land (under the corridors and under parking alike), policing beyond the TTC's own budget,
collisions, emissions, noise and travel time are excluded (@excluded).

== Normalization to 2026 dollars <norm>

Every dollar figure is in 2026 Canadian dollars. Most inputs are 2024 budget or actual figures, the
latest full year of accounts; they are raised by the CPI's rise from 2024 to 2026, #fmt(
  (d.dollars.from_2024 - 1) * 100,
  dec: 1,
)% (the 2026 index is the average of the #d.dollars.cpi_months months published so far; Bank of
Canada). Historical amounts are inflated with Statistics Canada's annual all-items CPI from the year
each section opened. Spending ran over several years before each opening, so this slightly
understates the older costs. A few inputs are from 2025 or 2026 (the Line 2 signalling contract,
\$407.7 M in 2026; Green P's 2025 accounts) and are treated as 2024 figures, which overstates them
by 2–5%: immaterial at this level of precision. Amounts quoted from sources in the text keep their
own year's dollars, and say so.

#let segrows(X, c) = (
  X
    .segments
    .map(sg => (
      text(fill: c)[#X.name: ] + sg.label,
      str(sg.year),
      usd(sg.nominal_M) + " M",
      fmt(sg.factor, dec: 2),
      usd(sg.real_M) + " M",
    ))
    .flatten()
)
#table(
  columns: (2.6fr, 0.6fr, 0.9fr, 0.7fr, 0.9fr),
  align: (left, center, right, right, right),
  table.header[Item][Opened][Nominal][CPI factor][2026 CAD],
  ..segrows(L1, l1c),
  [#tot[Line 1 total original construction]], [], [], [], [#tot[#usd(L1.hist_cost_M) M]],
  ..segrows(L, ttc),
  [#tot[Line 2 total original construction]], [], [], [], [#tot[#usd(L.hist_cost_M) M]],
  ..G
    .hist_items
    .map(it => (
      text(fill: gdc)[Gardiner–DVP: ] + it.label,
      if it.year == none [—] else { str(it.year) },
      if it.year == none [—] else { usd(it.nominal_M) + " M" },
      if it.factor == none [—] else { fmt(it.factor, dec: 2) },
      usd(it.real_M) + " M",
    ))
    .flatten(),
  [#tot[Gardiner–DVP total original construction]], [], [], [], [#tot[#usd(G.hist_cost_M) M]],
  [#text(fill: hwy)[401:] Toronto Bypass (Islington–Markham Rd, 37 km)],
  [1956],
  [\$17 M],
  [#fmt(float(d.cpi_2024.at("1956")), dec: 2)],
  [#usd(17 * float(d.cpi_2024.at("1956"))) M],
  [#h(1em) pro-rated to the 27 km study segment], [], [], [], [#usd(H.bypass_M) M],
)

The \$200 M recorded for 1966 paid for the whole 10-mile Bloor–Danforth–University project (TTC 1966
Annual Report), so 2 miles of it (the University section, Union–St George) are allocated to Line 1
and 8 miles to Line 2. The Gardiner's 10-lane section west of the Humber (4.5 km) was built by the
province as part of the QEW and transferred to Metro in 1997. Its original cost is not published,
but it carries the corridor's heaviest traffic, so it is included at the DVP's cost per lane-km (an
estimate, #g("D")) and counted as provincial money.

== Transparency grades <grades>

Every input carries a grade saying whether it comes straight from published data or is our estimate:

#table(
  columns: (auto, auto, 1fr),
  align: (center, left, left),
  table.header[Grade][In short][What it means],
  [#g("A")],
  [*#grade-names.A*],
  [Published for this specific line or highway segment, and recent. We only convert units or
    inflation.],

  [#g("B")],
  [*#grade-names.B*],
  [Published for the whole TTC or MTO network; we split it to the line or segment with a simple,
    stated rule (e.g. share of boardings).],

  [#g("C")],
  [*#grade-names.C*],
  [Some published data, but a key share, rate or allocation is our judgment, or comes from
    comparable projects.],

  [#g("D")],
  [*#grade-names.D*],
  [Nothing published for this item. Our estimate rests on outside comparables or engineering rules
    of thumb.],
)

= Line 2 Bloor–Danforth <line2>

== Usage <l2-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Weekday boardings (Nov 2024)], [438,000], [#g("A")], [TTC 2024 boardings by line],
  [Annual boardings],
  [#fmt(L.boardings_M, dec: 1) M],
  [#g("B")],
  [2024 subway boardings (331.8 M) scaled to 2019 ridership (× #fmt(
      d.ridership_2019.subway_vs_2024,
      dec: 2,
    )\; @usage-year) × Line 2's share of weekday subway boardings (#pct(L.share_of_subway))],

  [Average trip length on Line 2],
  [#L.trip_km km],
  [#g("D")],
  [Not published. Assumed from station spacing and transfer patterns; plausible range 6–9 km],

  [Passenger-km], [≈#fmt(L.pkm_M) M], [#g("C")], [Boardings × trip length],
)

== Annual cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr][\$ / rider-yr][Grade][Basis],
  [Construction, historical],
  [#fmt(L.annual_M.amort_hist)],
  [#usd(L.ry.amort_hist)],
  [#g("B")],
  [#usd(L.hist_cost_M) M (2026 \$) over 100 years (@norm). The 1966 section is 8/10 of the \$200 M
    Bloor–Danforth–University project],

  [Renewal: new trains],
  [#fmt(L.annual_M.trains)],
  [],
  [#g("A")],
  [≈\$2.27 B for 55 trains (\$758 M each from Ottawa, Ontario and the City), over a 40-year life],

  [Renewal: signalling (ATC)],
  [#fmt(L.annual_M.atc)],
  [],
  [#g("C")],
  [Hitachi contract \$407.7 M (2026); whole project assumed at ≈\$0.8 B, over 25 years],

  [Renewal: track, power, structures, stations, escalators],
  [#fmt(L.annual_M.other_sogr)],
  [],
  [#g("C")],
  [TTC's capital budget is not reported by line. Cross-check: the subway-specific items in the TTC's
    2024 actual capital spending total ≈\$460 M (2024 \$), and 37% of that is ≈#usd(D(170)) M in
    2026 \$, before shared items],

  [#h(1em) renewal subtotal], [#fmt(L.annual_M.renewal)], [#usd(L.ry.renewal)], [], [],
  [Operations],
  [#fmt(L.annual_M.opex)],
  [#usd(L.ry.opex)],
  [#g("C")],
  [2024 actual TTC conventional spending \$2,336 M × subway share 36% (our estimate) × Line 2's
    share 37% (route-km and boardings)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#usd(L.ry.total_hist)]],
  [],
  [Range #usd(L.sens.range_M_hist.at(0))–#usd(L.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(L.annual_M.amort_repl)],
  [#usd(L.ry.amort_repl)],
  [#g("C")],
  [≈#usd(D(30), dec: 1) B over 100 years. The Scarborough Subway Extension's estimate rose from
    \$5.5 B (2020) to \$10.2 B (2025) for 7.8 km, ≈\$1.3 B/km],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(L.total_repl_M)]],
  [#tot[#usd(L.ry.total_repl)]],
  [],
  [],
)

Per unit (historical / replacement basis): *#usd(L.per_trip_hist, dec: 2) / #usd(
  L.per_trip_repl,
  dec: 2,
) per boarding*; *#usd(L.per_pkm_hist, dec: 2) / #usd(L.per_pkm_repl, dec: 2) per passenger-km*.

== Who pays, and from which pool of money <l2-pay>

- *Fares* are allocated to Line 2 by its share of all TTC boardings (#pct(
    L.share_of_all_boardings,
  )): #usd(L.annual_M.fares) M at 2019 ridership (2024's fares, which rise with ridership;
  @usage-year), or #usd(L.fare_per_trip, dec: 2) per boarding. An adult paying full fare pays more
  than this per trip. The allocation uses the systemwide average fare, which is spread across every
  bus, streetcar and subway leg of a trip.
- *The operating subsidy* (#usd(L.annual_M.opex - L.annual_M.fares) M) is split in the proportions
  of the TTC's 2024 actual non-fare funding: City #pct(L.op_share.city), provincial gas tax #pct(
    L.op_share.prov_pgt,
  ), provincial "New Deal" #pct(L.op_share.prov_new_deal), and TTC advertising, parking and reserves
  #pct(L.op_share.other).
- *Renewal* is split by the TTC's 2024–2033 capital funding table (City 64.8%, Canada 21.2%, Ontario
  11.6%, other 2.4%). The exception is the new trains, which are split one-third to each government.

#table(
  columns: (2.1fr, 0.7fr, 0.75fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr][\$ / rider-yr][Grade][Where the money comes from],
  table.cell(colspan: 5, fill: c-rider.lighten(85%))[*Riders*],
  [Fares],
  [#fmt(L.annual_M.fares)],
  [#usd(L.pay_ry.riders)],
  [#g("B")],
  [PRESTO, passes, cash. 2024 actual: \$1,019 M systemwide; × #fmt(
      d.ridership_2019.all_vs_2024,
      dec: 2,
    ) for 2019 ridership],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto: #usd(L.pay_ry.city) per
  rider-year*],
  [Operating subsidy],
  [#fmt(L.pay_detail_M.op_city)],
  [#usd(L.pay_detail_ry.op_city)],
  [#g("B")],
  [Property tax and general revenue. Net City funding to TTC Conventional was \$1,073 M in 2024;
    this excludes the \$91.6 M provincial gas-tax pass-through],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_city)],
  [#usd(L.pay_detail_ry.cap_city)],
  [#g("B")],
  [City Building Fund (a dedicated property-tax levy, 42% of the 10-year plan), development charges,
    debt, and one-third of the trains],
  [Original construction],
  [#fmt(L.pay_detail_M.hist_city)],
  [#usd(L.pay_detail_ry.hist_city)],
  [#g("C")],
  [Metro Toronto property tax and debentures. Metro bore the land and right-of-way costs (TTC 1966
    Annual Report)],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #usd(L.pay_ry.prov) per
  rider-year*],
  [Operating: gas-tax transfer],
  [#fmt(L.pay_detail_M.op_pgt)],
  [#usd(L.pay_detail_ry.op_pgt)],
  [#g("B")],
  [Dedicated Gas Tax Funds for Public Transportation: 2¢/L of provincial gasoline tax, allocated by
    ridership (70%) and population (30%). Toronto got \$185.5 M in 2022–23, of which \$91.6 M went
    to operating],
  [Operating: "New Deal"],
  [#fmt(L.pay_detail_M.op_new_deal)],
  [#usd(L.pay_detail_ry.op_new_deal)],
  [#g("A")],
  [2023 Ontario–Toronto New Deal, from the Ontario Consolidated Revenue Fund (CRF). \$108.0 M actual
    in 2024 (budget: \$175.3 M)],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_prov)],
  [#usd(L.pay_detail_ry.cap_prov)],
  [#g("B")],
  [Gas tax, capital portion (≈\$94 M/yr); PTIF matching; one-third of the trains (via the New
    Deal)],
  [Original construction],
  [#fmt(L.pay_detail_M.hist_prov)],
  [#usd(L.pay_detail_ry.hist_prov)],
  [#g("D")],
  [A \$60 M loan (1962), contributions to right-of-way costs from April 1964, and a \$10 M grant for
    the extensions (1965). Overall ≈#fmt(L.hist_payers_share.prov)% (our estimate)],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: #usd(L.pay_ry.fed) per
  rider-year*],
  [Operating], [0], [\$0], [#g("A")], [No federal operating funding in 2024],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_fed)],
  [#usd(L.pay_detail_ry.cap_fed)],
  [#g("B")],
  [Canada Community-Building Fund (\$181.7 M/yr to the TTC; formerly the federal Gas Tax Fund, now
    allocated per capita, not by fuel-tax receipts); PTIF; one-third of the trains from the Canada
    Public Transit Fund's Baseline stream],
  [Original construction], [0], [\$0], [#g("B")], [None found],
  table.cell(colspan: 5, fill: c-other.lighten(75%))[*Other*],
  [TTC non-fare revenue and reserves],
  [#fmt(L.pay_M.other)],
  [#usd(L.pay_ry.other)],
  [#g("B")],
  [Advertising, parking, third-party recoveries, reserve draws],
  [#tot[Total (historical basis)]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#usd(L.ry.total_hist)]],
  [],
  [],
)

On a replacement-cost basis, the construction share grows by #usd(L.ry.amort_repl - L.ry.amort_hist)
per rider-year. Who would pay for a hypothetical rebuild is unknown, so that amount is left
unallocated.

= Line 1 Yonge–University <line1>

== Usage <l1-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Weekday boardings (Nov 2024)], [669,000], [#g("A")], [TTC 2024 boardings by line],
  [Annual boardings],
  [#fmt(L1.boardings_M, dec: 1) M],
  [#g("B")],
  [2024 subway boardings (331.8 M) scaled to 2019 ridership (× #fmt(
      d.ridership_2019.subway_vs_2024,
      dec: 2,
    )\; @usage-year) × Line 1's share of weekday subway boardings (#pct(L1.share_of_subway))],

  [Average trip length on Line 1],
  [#L1.trip_km km],
  [#g("D")],
  [Not published. Longer than Line 2's because of commutes from North York and Vaughan to downtown;
    plausible range 7–11 km],

  [Passenger-km], [≈#fmt(L1.pkm_M) M], [#g("C")], [Boardings × trip length],
)

== Annual cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr][\$ / rider-yr][Grade][Basis],
  [Construction, historical],
  [#fmt(L1.annual_M.amort_hist)],
  [#usd(L1.ry.amort_hist)],
  [#g("A")],
  [#usd(L1.hist_cost_M) M (2026 \$) over 100 years: six sections, 1954–2017 (@norm). The 2017
    extension to Vaughan is #usd(L1.segments.last().real_M) M of it],

  [Renewal: trains (Toronto Rocket)],
  [#fmt(L1.annual_M.trains)],
  [],
  [#g("B")],
  [456 cars (76 six-car trains), priced from a 2010 order of 78 cars for \$236.7 M: ≈#usd(
      L1.trains_cost_M,
    ) M in 2026 \$, over a 40-year life],

  [Renewal: signalling (ATC)],
  [#fmt(L1.annual_M.atc)],
  [],
  [#g("A")],
  [\$562.3 M (installed 2017–22; ≈#usd(L1.atc_cost_M) M in 2026 \$), over 25 years],

  [Renewal: track, power, structures, stations, escalators],
  [#fmt(L1.annual_M.other_sogr)],
  [],
  [#g("C")],
  [Not reported by line. Our estimate of Line 1's share of subway state-of-good-repair spending
    (Line 2: \$#fmt(L.annual_M.other_sogr) M)],

  [#h(1em) renewal subtotal], [#fmt(L1.annual_M.renewal)], [#usd(L1.ry.renewal)], [], [],
  [Operations],
  [#fmt(L1.annual_M.opex)],
  [#usd(L1.ry.opex)],
  [#g("C")],
  [2024 actual TTC conventional spending \$2,336 M × subway share 36% × Line 1's share 56% (route-km
    54.8%, boardings 58.3%)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#usd(L1.ry.total_hist)]],
  [],
  [Range #usd(L1.sens.range_M_hist.at(0))–#usd(L1.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(L1.annual_M.amort_repl)],
  [#usd(L1.ry.amort_repl)],
  [#g("C")],
  [≈#usd(D(44), dec: 1) B (38.4 km at ≈#usd(D(1.15), dec: 2) B/km) over 100 years. For comparison,
    the Yonge North extension (≈8 km) was estimated at \$5.6 B in 2021],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(L1.total_repl_M)]],
  [#tot[#usd(L1.ry.total_repl)]],
  [],
  [],
)

Per unit (historical / replacement basis): *#usd(L1.per_trip_hist, dec: 2) / #usd(
  L1.per_trip_repl,
  dec: 2,
) per boarding*; *#usd(L1.per_pkm_hist, dec: 2) / #usd(L1.per_pkm_repl, dec: 2) per passenger-km*.

== Who pays, and from which pool of money

Fares, the operating subsidy and general renewal are split exactly as for Line 2 (@l2-pay). The
exceptions are the trains, split as the 2010 Toronto Rocket order was (Canada #fmt(
  92.3 / 236.7 * 100,
)%, Ontario #fmt(83.7 / 236.7 * 100)%, City #fmt(60.7 / 236.7 * 100)%), and the signalling, for
which Metrolinx (provincial) paid \$424 M of \$562 M. Original construction is split by who paid for
each section; overall that is riders #fmt(L1.hist_payers_share.riders)%, municipalities #fmt(
  L1.hist_payers_share.city,
)%, Ontario #fmt(L1.hist_payers_share.prov)% and Canada #fmt(L1.hist_payers_share.fed)%.

#table(
  columns: (2.1fr, 0.7fr, 0.75fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr][\$ / rider-yr][Grade][Where the money comes from],
  table.cell(colspan: 5, fill: c-rider.lighten(85%))[*Riders: #usd(L1.pay_ry.riders) per
  rider-year*],
  [Fares],
  [#fmt(L1.annual_M.fares)],
  [#usd(L1.annual_M.fares / L1.boardings_M * RY)],
  [#g("B")],
  [Allocated by Line 1's #pct(L1.share_of_all_boardings) share of all TTC boardings],
  [Original construction (1954 Yonge line)],
  [#fmt(L1.pay_detail_M.hist_riders, dec: 1)],
  [#usd(L1.pay_detail_ry.hist_riders)],
  [#g("B")],
  [The first subway (\$67 M) was paid for from TTC revenue, i.e. past riders' fares, after a
    promised 20% federal share fell through],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto (and York Region): #usd(
    L1.pay_ry.city,
  ) per rider-year*],
  [Operating subsidy],
  [#fmt(L1.pay_detail_M.op_city)],
  [#usd(L1.pay_detail_ry.op_city)],
  [#g("B")],
  [Property tax and general revenue],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_city)],
  [#usd(L1.pay_detail_ry.cap_city)],
  [#g("B")],
  [City Building Fund, development charges, debt; 26% of the Toronto Rocket order; ≈25% of the
    signalling],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_city)],
  [#usd(L1.pay_detail_ry.hist_city)],
  [#g("C")],
  [Metro Toronto for the 1963–96 sections; Toronto and York Region for half of the Vaughan
    extension. Shares before 2006 are our estimates],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #usd(L1.pay_ry.prov) per
  rider-year*],
  [Operating: gas tax and "New Deal"],
  [#fmt(L1.pay_detail_M.op_pgt + L1.pay_detail_M.op_new_deal)],
  [#usd(L1.pay_detail_ry.op_pgt + L1.pay_detail_ry.op_new_deal)],
  [#g("B")],
  [As for Line 2],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_prov)],
  [#usd(L1.pay_detail_ry.cap_prov)],
  [#g("A")],
  [Metrolinx's \$424 M for signalling; 35% of the Toronto Rocket order; gas tax, capital portion],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_prov)],
  [#usd(L1.pay_detail_ry.hist_prov)],
  [#g("C")],
  [≈45–75% of the 1974–96 extensions (our estimates, from contemporary reports); \$870 M for the
    Vaughan extension through the Move Ontario Trust],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: #usd(L1.pay_ry.fed) per
  rider-year*],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_fed)],
  [#usd(L1.pay_detail_ry.cap_fed)],
  [#g("B")],
  [39% of the Toronto Rocket order; Canada Community-Building Fund],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_fed)],
  [#usd(L1.pay_detail_ry.hist_fed)],
  [#g("A")],
  [\$697 M for the Vaughan extension (2017). Nothing for earlier sections],
  table.cell(colspan: 5, fill: c-other.lighten(75%))[*Other*],
  [TTC non-fare revenue and reserves],
  [#fmt(L1.pay_M.other)],
  [#usd(L1.pay_ry.other)],
  [#g("B")],
  [Advertising, parking, third-party recoveries, reserve draws],
  [#tot[Total (historical basis)]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#usd(L1.ry.total_hist)]],
  [],
  [],
)

= Highway 401, Highway 427 to Kennedy Road <h401>

== Usage <h401-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Average traffic across the segment],
  [≈400,000/day],
  [#g("B")],
  [Pre-pandemic MTO counts: 416,500 at Weston Rd–Hwy 400, the busiest point (2016), and 360,300 at
    Hogg's Hollow (2019); our round average for the segment. (424,600 at Weston Rd in 2021.) Counts
    are published by segment, a few years late],

  [Truck share],
  [#pct(H.truck_share)],
  [#g("C")],
  [Published figures range from ≈5% to ≈10% depending on what counts as a truck; plausible range
    5–10%],

  [Vehicle-km per year], [#fmt(H.vkm_B, dec: 2) B], [#g("B")], [Traffic × 27 km × 365],
  [Car occupancy],
  [#H.occupancy],
  [#g("C")],
  [Typical GTA weekday figure; not published for this segment],

  [Average distance travelled on the segment],
  [#H.trip_km km],
  [#g("D")],
  [Not published. What the 407's trips would drive in a 27 km stretch (#fmt(
      BT.xcheck.h401_window,
      dec: 1,
    ) km). On the DVP, measured from ramp counts, that rule is #fmt(
      (tk("trip_len_road").bias - 1) * 100,
    )% high (@bt-findings)],

  [Car-occupant passenger-km per year],
  [#fmt(H.car_pkm_B, dec: 2) B],
  [#g("C")],
  [≈#fmt(H.car_pkm_B * 1000 / L.pkm_M, dec: 1)× Line 2's passenger-km],

  [Car occupants' share of road costs],
  [#pct(H.car_cost_share)],
  [#g("C")],
  [Allocated by passenger-car equivalents (a truck counts as 2.5 cars). This flatters trucks, which
    cause most pavement wear],
)

== Annual cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr (all traffic)][\$ / rider-yr][Grade][Basis],
  [Construction, historical],
  [#fmt(H.annual_M.amort_hist)],
  [#usd(H.ry.amort_hist)],
  [#g("D")],
  [The bypass (#usd(H.bypass_M) M) plus the 1960s collector–express widening and later interchange
    rebuilds, estimated at #usd(D(2.0), dec: 1) B (range #usd(D(1.5), dec: 1)–#usd(D(3.0), dec: 1)
    B), over 75 years. *No published cost for the 1963–72 Toronto widening was found*],

  [Rehabilitation (pavement, bridges, barriers, lighting)],
  [#fmt(H.annual_M.rehab)],
  [#usd(H.ry.rehab)],
  [#g("C")],
  [Inferred from tenders. E.g. eastbound Victoria Park–Neilson, ≈9.5 km: \$250–500 M (2026–30). Two
    more ≈10 km contracts are planned for the westbound lanes east of Neilson and the eastbound
    express lanes Avenue–Warden. That is ≈\$35 M per km per direction on a 25–30-year cycle],

  [Operations & maintenance],
  [#fmt(H.annual_M.om)],
  [#usd(H.ry.om)],
  [#g("C")],
  [MTO's 2024–25 highway operations and maintenance estimate is ≈\$635 M for ≈40,700 lane-km (#usd(
      H.om_per_lane_km_k,
      dec: 1,
    ) k per lane-km). Doubled for an urban freeway, × ≈#H.lane_km lane-km],

  [#tot[Total, historical basis]],
  [#tot[#fmt(H.total_hist_M)]],
  [#tot[#usd(H.ry.total_hist)]],
  [],
  [Range #usd(S.h_range_M_hist.at(0))–#usd(S.h_range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(H.annual_M.amort_repl)],
  [#usd(H.ry.amort_repl)],
  [#g("D")],
  [≈#usd(D(9), dec: 1) B (range #usd(D(5), dec: 1)–#usd(D(15), dec: 1) B): ≈400 lane-km of urban
    freeway with about 20 interchanges and 100 structures at ≈#usd(D(20)) M per lane-km, over 75
    years. Excludes land],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(H.total_repl_M)]],
  [#tot[#usd(H.ry.total_repl)]],
  [],
  [],
)

Rider-year amounts cover car occupants only: #pct(H.car_cost_share) of each cost, divided by #fmt(
  H.car_trips_M,
) M person-trips, × #RY. Per car occupant: *#usd(H.per_trip_hist, dec: 2) per trip* and *#usd(
  H.per_pkm_hist,
  dec: 3,
) per passenger-km* (historical basis). Trucks bear the remaining #usd(
  H.total_hist_M - H.car_total_hist_M,
) M a year and pay #usd(H.tax_M.trk_prov + H.tax_M.trk_fed) M in diesel taxes on this segment.

#callout(color: hwy)[What the 401 figures include for ramps and interchanges][
  - *Included in costs:* the ≈#fmt(H.ramp_lane_km) lane-km of on/off-ramps and express–collector
    transfers are part of the ≈#H.lane_km lane-km used for maintenance (#fmt(H.through_lane_km)
    lane-km of through lanes plus ramps). The historical and replacement construction estimates
    include the ≈20 interchanges and their bridges. The rehabilitation figure comes from contracts
    that cover interchange structures (e.g. the Leslie and Bayview interchanges).
  - *Included in land:* the interchanges' ramps and infields, measured with the right-of-way on the
    City's parcel map (#fmt(H.land_km2, dec: 1) km² in all; @glance-methods).
  - *Not included:* the City-owned arterial roads that feed the ramps; the time spent on ramps and
    in interchange queues (the travel times in @travel-time are on the highway itself); and the fuel
    burned there. All three would raise the 401's cost or time per trip somewhat.
  - *Transparency:* the ramp share is our estimate (#g("D")). MTO publishes no lane-km or cost
    breakdown by interchange.
]

#figure(
  {
    let sc = 1.25pt
    charttitle([The 401: what one rider-year costs, and what the rider pays in fuel taxes], [2026 \$
      per rider-year for one car occupant (480 one-way trips)])
    set align(left)
    v(8pt)
    grid(
      columns: (78pt, 1fr),
      row-gutter: 16pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#text(fill: hwy)[401, total cost]],
      [
        #barrow(
          bar(
            (
              (v: H.ry.om, fill: c-ops, name: "Operations & maintenance", val: usd(H.ry.om)),
              (v: H.ry.rehab, fill: c-renew, name: "Rehabilitation", val: usd(H.ry.rehab)),
              (
                v: H.ry.amort_hist,
                fill: c-amort,
                name: "Construction, as built",
                val: usd(H.ry.amort_hist),
              ),
              (
                v: H.ry.amort_repl - H.ry.amort_hist,
                fill: c-repl,
                dashed: true,
                name: "Extra to rebuild today",
                val: "+" + usd(H.ry.amort_repl - H.ry.amort_hist),
                tc: c-amort,
              ),
            ),
            sc,
          ),
          [#totlabel(usd(H.ry.total_hist), usd(H.ry.total_repl))],
        )
      ],

      barlabel[paid by the rider],
      [
        #barrow(
          bar(
            (
              (
                v: H.tax_ry.car_prov,
                fill: c-ont2,
                name: "Ontario gas tax",
                val: usd(H.tax_ry.car_prov),
                tc: c-ont.darken(45%),
              ),
              (
                v: H.tax_ry.car_fed,
                fill: c-can.lighten(60%),
                name: "Federal excise",
                val: usd(H.tax_ry.car_fed),
                tc: c-can.darken(45%),
              ),
            ),
            sc,
          ),
          [#endlabel[#usd(H.tax_ry.car_prov + H.tax_ry.car_fed) in fuel taxes]],
        )
      ],
    )
  },
  caption: [The 401's total cost per rider-year (all of it public, as there are no tolls), zoomed in
    (about #fmt(1.25 / 0.112)× the scale of @fig-components), against the car-specific taxes a rider
    pays. Rehabilitation, not original construction, is the largest part.],
) <fig-401-zoom>

*Cross-checks.* MTO's highway amortization is \$1.31 B a year provincewide (2024–25 estimates), or
≈\$32 k per lane-km. Our historical construction plus rehabilitation total comes to ≈#usd(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e3 / H.lane_km,
) k per lane-km (2026 \$), about #fmt(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e6 / H.lane_km / D(32e3),
)× the provincial average, which is plausible for the busiest and most structure-heavy stretch of
highway in the province. MTO's Central Region completed ≈\$74 k per lane-km per year of
rehabilitation in 2016–22 (Auditor General, 2022).

== Who pays, and from which pool of money

Fuel use is estimated at 9 L/100 km for cars (gasoline) and 35 L/100 km for trucks (diesel). Taxes
are divided by car occupancy to get a per-person figure; a solo driver pays about 15% more.

#figure(
  {
    charttitle([Where a 401 rider's fuel taxes go], [2026 \$ per rider-year · one rider-year = 480
      one-way trips (2 a day × 240 workdays)])
    set text(font: "Fira Sans", size: 8pt)
    let node(body, fill) = box(fill: fill, inset: 6pt, radius: 3pt, body)
    grid(
      columns: (auto, auto, auto, auto, auto),
      column-gutter: 6pt,
      row-gutter: 8pt,
      align: horizon,
      node(
        [*401 car occupant* \ #usd(H.tax_ry.car_prov + H.tax_ry.car_fed)/yr in fuel taxes],
        hwy.lighten(80%),
      ),
      [→ #usd(H.tax_ry.car_prov) →],
      node([*Ontario CRF* \ (general revenue)], c-ont.lighten(80%)),
      [→],
      node(
        [MTO pays *100%* of the 401: #usd(H.ry.total_hist)/rider-yr \ ≈#usd(H.transit_2c_ry) of the
          #usd(H.tax_ry.car_prov) sets the size of the transit gas-tax fund],
        c-ont.lighten(88%),
      ),

      [],
      [→ #usd(H.tax_ry.car_fed) →],
      node([*Federal CRF* \ (general revenue)], c-can.lighten(80%)),
      [→],
      node(
        [\$0 to the 401. \ Ottawa funds transit through \ separate federal programs],
        c-can.lighten(88%),
      ),
    )
  },
  caption: [Where a 401 rider's car-specific taxes go (per rider-year, 2024). Neither tax is
    earmarked for roads.],
) <fig-flows>

#table(
  columns: (2.1fr, 0.75fr, 0.7fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr (cars)][\$ / rider-yr][Grade][Where the money goes or comes
    from],
  table.cell(colspan: 5, fill: hwy.lighten(88%))[*Paid by users: car-specific taxes (go into general
  revenue)*],
  [Ontario gasoline tax, 9¢/L],
  [#fmt(H.tax_M.car_prov, dec: 1)],
  [#usd(H.tax_ry.car_prov)],
  [#g("C")],
  [Into the Ontario Consolidated Revenue Fund. The rate was cut from 14.7¢ in July 2022 and made
    permanent in 2025],
  [Federal gasoline excise, 10¢/L],
  [#fmt(H.tax_M.car_fed, dec: 1)],
  [#usd(H.tax_ry.car_fed)],
  [#g("C")],
  [Into the federal Consolidated Revenue Fund. (Suspended from April 2026 to January 2027)],
  [Licence-plate renewal],
  [0],
  [\$0],
  [#g("A")],
  [Abolished for passenger vehicles in 2022. Driver's-licence fees are small and can't be attributed
    to a road],
  [#tot[Subtotal, car-specific taxes]],
  [#tot[#fmt(H.tax_M.car_prov + H.tax_M.car_fed, dec: 1)]],
  [#tot[#usd(H.tax_ry.car_prov + H.tax_ry.car_fed)]],
  [],
  [],
  table.cell(colspan: 5, fill: luma(240))[*Government funding*],
  [Province of Ontario (MTO)],
  [#fmt(H.car_total_hist_M)],
  [#usd(H.ry.total_hist)],
  [#g("B")],
  [*100%* of construction, rehabilitation and maintenance, from the Ontario CRF (income taxes, HST,
    fuel taxes, federal transfers). MTO's highway capital for 2024–25 is ≈\$3.1 B provincewide],
  [Government of Canada],
  [0],
  [\$0],
  [#g("B")],
  [None found. The 401 is not part of the Trans-Canada Highway, so the 1950s–60s federal
    cost-sharing for that route never applied],
  [City of Toronto],
  [0],
  [\$0],
  [#g("A")],
  [Provincial highway. The City pays for the local roads that feed it],
  table.cell(colspan: 5, fill: luma(245))[*For completeness: taxes not counted as road-user
  charges*],
  [Federal fuel charge (carbon), 2024 avg. 16.8¢/L],
  [#fmt(H.tax_M.car_carbon, dec: 1)],
  [#usd(H.tax_ry.car_carbon)],
  [#g("B")],
  [About 90% was returned to households as the Canada Carbon Rebate. Set to zero from April 1,
    2025],
  [HST on fuel (13%)],
  [#fmt(H.tax_M.car_hst, dec: 1)],
  [#usd(H.tax_ry.car_hst)],
  [#g("C")],
  [A general sales tax (5% federal GST, 8% Ontario), not car-specific. Businesses recover it],
)

== The rider's own costs

The TTC's operating budget pays for the vehicles, energy and drivers. A fair comparison therefore
adds what 401 users pay themselves. At an indicative *#usd(D(0.20), dec: 2) per vehicle-km in
running costs* (fuel before tax, tires, maintenance, mileage-related wear), a 401 rider-year costs
the rider #usd(H.private_ry.marginal). At *≈#usd(D(0.65), dec: 2) per vehicle-km for full ownership*
it costs #usd(H.private_ry.full). Both figures are per person at #H.occupancy occupancy. Grade #g(
  "C",
): these are national-average costs of the kind the CAA publishes, not data for this segment.

These car costs are *pro-rated by distance*: each rider-year is charged only for the kilometres
driven on the highway segment (#fmt(H.ry_pkm) km a year on the 401, #fmt(G.ry_pkm) km on the
Gardiner–DVP), not for the car's whole use. At a typical ≈20,000 km a year, that attributes roughly
a quarter to a third of the car's ownership cost to the commute. This understates the cost for
someone who owns a car mainly for this trip, because insurance and depreciation do not shrink with
distance. Driving on city streets to and from the highway is not counted, just as walking and feeder
buses are not counted for the subway.

== Parking at one end <parking>

#let PK = d.parking
A driver needs somewhere to leave the car at the destination. We price that space at its *annualized
cost* of construction and operation, whoever pays it. *Land is left out*, as it is for the corridors
themselves (@excluded); it would add about #usd10(H.parking.land_ry) (401) and #usd10(
  G.parking.land_ry,
) (Gardiner–DVP) per rider-year. VTPI's parking calculator gives 2022 US values by facility type.
Converted to 2026 Canadian dollars and without land, a space costs a year: suburban surface #usd(
  PK.space_year.suburban_surface,
), urban surface #usd(PK.space_year.urban_surface), urban structure #usd(
  PK.space_year.urban_structure,
), downtown underground #usd(PK.space_year.cbd_underground). Toronto figures agree. Underground
spaces cost ≈\$64–100 k each to build (Altus Group), which is ≈\$3,500–4,300 a year at 3% over 40
years before operating costs. Downtown monthly parking was ≈\$316 in 2012 (Colliers).

#table(
  columns: (2fr, 1fr, 1fr),
  align: (left, right, right),
  table.header[Destination parking (one space per commuting car)][#text(fill: hwy)[401]][#text(
    fill: gdc,
  )[Gardiner–DVP]],
  [Suburban surface lot],
  [#pct(H.parking.mix.suburban_surface)],
  [#pct(G.parking.mix.suburban_surface)],

  [Urban surface lot], [#pct(H.parking.mix.urban_surface)], [#pct(G.parking.mix.urban_surface)],
  [Urban parking structure],
  [#pct(H.parking.mix.urban_structure)],
  [#pct(G.parking.mix.urban_structure)],

  [Downtown underground],
  [#pct(H.parking.mix.cbd_underground)],
  [#pct(G.parking.mix.cbd_underground)],

  [#h(1em) of all these, City-run (Green P lots and garages, street meters; costed at Green P's own
    #usd(PK.tpa.resource_per_space) a space-year, @park-pay)],
  [#pct(H.parking.public_share)],
  [#pct(G.parking.public_share)],

  [Average cost per space-year], [#usd(H.parking.space_year)], [#usd(G.parking.space_year)],
  [*Per rider-year* (÷ #H.occupancy people per car)],
  [*#usd(H.parking.ry)*],
  [*#usd(G.parking.ry)*],

  [*Per trip*], [*#usd(H.parking.trip, dec: 2)*], [*#usd(G.parking.trip, dec: 2)*],
  [Share of the cost paid directly by the driver (estimate)],
  [#pct(H.parking.paid_share)],
  [#pct(G.parking.paid_share)],
)

The mix of destinations is our assumption (#g("D")): the 401 serves mostly suburban workplaces,
while the Gardiner–DVP feeds downtown. Most destination parking is free to the driver. Employers,
landlords and shops pay for it and pass the cost on through wages, rents and prices. VTPI estimates
that US drivers pay directly for only about 5% of non-residential parking. Our shares are higher
because they are shares of *cost*: the downtown and structured spaces that cost the most are also
the ones most often paid for. We assume drivers pay #pct(PK.paid.cbd_underground) of a downtown
underground space's cost, #pct(PK.paid.urban_structure) of a structure's, #pct(
  PK.paid.urban_surface,
) of an urban lot's and #pct(PK.paid.suburban_surface) of a suburban lot's (#g("D")). Unlike the car
costs above, parking is *not* pro-rated by distance. A trip needs the whole space however much of it
is spent on the highway.

Subway riders' parking at one end is the TTC's commuter lots. In 2024 the TTC had 12,043 spaces at
17 stations, about #fmt(6040) cars a weekday; only ≈2% of subway customers park there. The lots cost
#usd(L.parking.lots_cash_M, dec: 1) M to run, mostly Hydro One licence fees (#g("A"), TTC Commuter
Parking Lot Strategy 2025). The City-owned land under them (≈#usd(L.parking.lots_land_M, dec: 1) M a
year at 3%, #g("D")) is left out, like all land. Parkers paid #usd(L.parking.lots_revenue_M, dec: 1)
M, and the TTC covered the rest. Spread over all subway boardings, that is #usd(
  L.parking.trip,
  dec: 2,
) a trip, or #usd(L.parking.ry) per rider-year. Parking at the home end (driveways, garages,
residential street parking) is excluded for every mode (@excluded).

=== Who pays for parking <park-pay>

#let TP = PK.tpa
Studies of the full cost of driving handle parking the same way. A space costs what its construction
and upkeep (and land) cost, *whoever pays*; fees only decide who pays it. Delucchi's US social-cost
accounts count public parking as a public-sector cost and private parking at its resource cost. They
treat parking fees and taxes as payments, not costs. VTPI splits each space's cost into the part
drivers pay directly and the rest, which is bundled into rents, wages and prices or paid by
governments. Shoup defines the parking subsidy as the cost of a space minus what its user pays. We
follow that split:

- *The driver* pays fees: most of a downtown space, little of a suburban one.
- *Employers, landlords and shops* pay for the "free" parking at workplaces, malls and apartment
  buildings.
- *The City* runs Toronto's public parking through the Toronto Parking Authority (Green P): about
  #fmt(TP.spaces / 1000) k spaces, ≈40 k off-street and ≈21 k at street meters. In 2025 it took in
  #usd(TP.revenue / 1e6, dec: 1) M from parking, #usd(TP.fee_per_space) per space. After all its
  costs, including #usd(TP.property_tax / 1e6, dec: 1) M of property tax paid to the City, it
  returned a #usd(TP.dividend / 1e6, dec: 1) M dividend (TPA 2025 Annual Report, #g("A")). *On the
  City's books, public parking makes money:* #usd(-TP.net_cash_per_space) per space a year, counting
  the dividend and the property tax. Leaving out property tax (a payment to the City, not a cost), a
  Green P space costs #usd(TP.resource_per_space) a year to run against #usd(TP.fee_per_space) in
  fees, so the City gains about #usd(-TP.net_resource_per_space) per space either way. Its books
  charge nothing for the City land under the lots or the road space under the meters. Land is left
  out here for every corridor; counted at VTPI's urban rate (≈#usd(TP.land_per_space) a space-year,
  #g("D")), it would turn the City's gain into a cost of about #usd(TP.net_resource_with_land) per
  space.

#figure(
  {
    let W = 300pt
    charttitle([Who pays for parking at one end], [2026 \$ per rider-year (480 one-way trips), cost
      without land; the City's part is after the fees it collects])
    let parts(X) = {
      let b = X.parking.by_ry
      let t = X.parking.ry
      // drivers' fees net of any City surplus (fees above the cost of City-run spaces)
      let drv = X.parking.at("driver_covers_ry", default: b.driver)
      (
        (v: drv / t, fill: c-rider, name: "Driver", val: usd(drv)),
        (v: b.bundled / t, fill: c-park, name: "Employers, landlords, shops", val: usd(b.bundled)),
        (v: calc.max(b.city, 0) / t, fill: c-city, name: "City / TTC", val: usd(b.city)),
      ).filter(p => p.v > 0)
    }
    set align(left)
    v(14pt)
    grid(
      columns: (78pt, auto, 1fr),
      row-gutter: 18pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      barlabel[#text(fill: hwy)[401]], bar(parts(H), W), endlabel[#usd(H.parking.ry)],
      barlabel[#text(fill: gdc)[Gardiner–DVP]], bar(parts(G), W), endlabel[#usd(G.parking.ry)],
      barlabel[#text(fill: ttc)[Subways]], bar(parts(L), W), endlabel[#usd(L.parking.ry)],
    )
  },
  caption: [Who pays for one rider-year's parking at one end, as shares of its cost (without land).
    For drivers this is a space at the destination, of which #pct(H.parking.public_share) (401) and
    #pct(G.parking.public_share) (Gardiner–DVP) are assumed to be City-run (#g("D")). For subway
    riders it is the TTC's commuter lots, spread over all subway trips. Green P's fees more than
    cover its spaces, so the City has no share of the drivers' bars: part of what they pay is a City
    surplus, #usd(H.parking.city_surplus_ry) (401) and #usd(G.parking.city_surplus_ry)
    (Gardiner–DVP) per rider-year, not shown. The TTC's lots lose #usd(L.parking.city_cash_ry) per
    rider-year.],
) <fig-park-pay>

*So the fees the City collects more than cover its parking costs, and the City's share is small
either way.* For a 401 commuter the City gains about #usd(H.parking.city_surplus_ry) per rider-year
(#usd(-H.parking.city_cash_ry) on its own cash books), against #usd(H.parking.ry) for the space as a
whole; counting the City's land would turn that into a cost of about #usd(
  H.parking.public_share * TP.net_resource_with_land / H.occupancy,
). Most destination parking is private and "free". Employers, landlords and shops pay for it, and so
does everyone who pays their rents and prices, drivers or not. None of this enters the corridors'
net public cost; it appears only in the all-in cost.

= Gardiner Expressway + Don Valley Parkway <gdvp>

== Usage <gdvp-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Gardiner weekday traffic],
  [≈140,000],
  [#g("A")],
  [City of Toronto, weekday average. The City's 2015 tolling report counted 228,000 just east of Hwy
    427 and 164,000 west of Spadina],

  [DVP weekday traffic],
  [≈105,000],
  [#g("B")],
  [110,000 north of the Bloor/Bayview interchange (City, 2015); "some sections" ≈100,000],

  [Vehicle-km per year],
  [#fmt(G.vkm_B, dec: 2) B],
  [#g("C")],
  [Weekday traffic × length × 0.9 (weekends are lighter; our factor) × 365],

  [Truck share],
  [#pct(G.truck_share)],
  [#g("C")],
  [Our estimate: lower than the 401's; plausible range 3–8%],

  [Average distance travelled on the corridor],
  [#G.trip_km km],
  [#g("D")],
  [Not published for the corridor. The DVP on its own averages #fmt(RMP.trip_km, dec: 1) km,
    measured from the City's counts of its ramps (@bt-findings); the Gardiner's ramps were not all
    counted],

  [Car-occupant passenger-km per year],
  [#fmt(G.car_pkm_B, dec: 2) B],
  [#g("C")],
  [At #G.occupancy people per car],

  [Car occupants' share of road costs],
  [#pct(G.car_cost_share)],
  [#g("C")],
  [Passenger-car equivalents, as for the 401],
)

== Annual cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr (all traffic)][\$ / rider-yr][Grade][Basis],
  [Construction, historical],
  [#fmt(G.annual_M.amort_hist, dec: 1)],
  [#usd(G.ry.amort_hist)],
  [#g("B")],
  [Gardiner \$103 M (completed 1965) + DVP \$40 M (1966) + the 10-lane section west of the Humber,
    built by the province as the QEW (≈#usd(G.hist_items.at(2).real_M) M, estimated at the DVP's
    cost per lane-km) = #usd(G.hist_cost_M) M in 2026 \$, over 75 years (@norm)],

  [Renewal (rehabilitation)],
  [#fmt(G.annual_M.rehab)],
  [#usd(G.ry.rehab)],
  [#g("A")],
  [The City's 2024–2033 capital plan held \$1,888 M for the two roads, ≈\$189 M a year. Most of it
    is the Gardiner Strategic Rehabilitation Plan: rebuilding the elevated deck in stages, 2018–2030
    (e.g. Strachan–Dufferin, \$260 M plus \$73 M from Ontario to finish a year early). Renewal
    should fall once that rebuild is done],

  [Operations & maintenance],
  [#fmt(G.annual_M.om, dec: 1)],
  [#usd(G.ry.om)],
  [#g("C")],
  [Gardiner maintenance \$12 M a year (2011) in 2026 \$, plus the DVP at the urban lane-km rate used
    for the 401. Toronto Police patrols both roads from its own budget],

  [#tot[Total, historical basis]],
  [#tot[#fmt(G.total_hist_M)]],
  [#tot[#usd(G.ry.total_hist)]],
  [],
  [Range #usd(G.sens.range_M_hist.at(0))–#usd(G.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(G.annual_M.amort_repl)],
  [#usd(G.ry.amort_repl)],
  [#g("D")],
  [≈#usd(D(8), dec: 1) B (range #usd(D(5), dec: 1)–#usd(D(12), dec: 1) B) over 75 years: 6.8 km of
    elevated expressway, the Don Valley structures and ≈20 interchanges. Partly overlaps the renewal
    line, which is itself rebuilding much of the elevated section],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(G.total_repl_M)]],
  [#tot[#usd(G.ry.total_repl)]],
  [],
  [],
)

Per car occupant: *#usd(G.per_trip_hist, dec: 2) per trip* and *#usd(G.per_pkm_hist, dec: 3) per
passenger-km* (historical basis), about #fmt(G.per_pkm_hist / H.per_pkm_hist)× the 401's per km.
Ramps (≈#fmt(G.ramp_lane_km) of the ≈#fmt(G.lane_km) lane-km, our estimate) are included in
maintenance and construction; the City roads leading to them are not.

== Who pays, and from which pool of money

#table(
  columns: (2.1fr, 0.75fr, 0.7fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr (cars)][\$ / rider-yr][Grade][Where the money goes or comes
    from],
  table.cell(colspan: 5, fill: gdc.lighten(85%))[*Paid by users: car-specific taxes (go into general
  revenue); no tolls*],
  [Ontario gasoline tax, 9¢/L],
  [#fmt(G.tax_M.car_prov, dec: 1)],
  [#usd(G.tax_ry.car_prov)],
  [#g("C")],
  [Ontario CRF, as for the 401],
  [Federal gasoline excise, 10¢/L],
  [#fmt(G.tax_M.car_fed, dec: 1)],
  [#usd(G.tax_ry.car_fed)],
  [#g("C")],
  [Federal CRF; none of it returns to these roads],
  [Tolls],
  [0],
  [\$0],
  [#g("A")],
  [Council asked in 2016 for authority to toll both roads (a flat toll of about \$2 was proposed);
    Ontario refused to pass the required regulation in 2017],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #usd(G.pay_ry.prov) per
  rider-year*],
  [Current costs (2024)],
  [#fmt(
    G.annual_M.rehab * G.car_cost_share * G.current_split.prov
      + G.annual_M.om * G.car_cost_share * G.current_split.prov,
  )],
  [#usd(G.pay_ry.prov - G.hist_pay_ry.prov)],
  [#g("A")],
  [Under the 2023 New Deal, Ontario paid the City \$204.4 M in 2024 (\$154.3 M in 2025) for the
    roads' operating and capital costs, from the Ontario CRF. Up to \$353 M more is promised for
    2026–27],
  [Original construction],
  [],
  [#usd(G.hist_pay_ry.prov)],
  [#g("D")],
  [Metro Toronto built both roads with provincial highway funds (the Gardiner was also Highway 2
    until 1998); the 50% share is our estimate. Plus all of the section west of the Humber, built by
    the province as the QEW],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto: #usd(G.pay_ry.city) per
  rider-year*],
  [Current costs (2024)],
  [],
  [#usd(G.pay_ry.city - G.hist_pay_ry.city)],
  [#g("B")],
  [Property tax: whatever the provincial transfer did not cover],
  [Original construction],
  [],
  [#usd(G.hist_pay_ry.city)],
  [#g("D")],
  [Metro Toronto property tax and debentures (50%, our estimate)],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: \$0*],
  [All costs], [0], [\$0], [#g("B")], [None found],
)

#callout(color: gdc)[What the upload changes][
  - *Before 2024:* the City paid for both roads from property tax. In 2015 it estimated their
    30-year cost at \$4.0 B, and found that a toll of 10¢/km for cars (20¢ for trucks), in 2015
    dollars, would have covered all of it. That is ≈#usd(G.toll_break_even_ry) per rider-year at
    today's prices, roughly #fmt(G.toll_break_even_ry / (G.tax_ry.car_prov + G.tax_ry.car_fed))×
    what drivers now pay in fuel taxes.
  - *2024–2027:* still City-owned, but Ontario is paying almost all the costs.
  - *From fall 2027:* Ontario will own both roads and pay for them from its general revenue, like
    the 401. The City has reallocated the ≈\$1.9 B it no longer has to spend, including \$500 M for
    TTC base-system improvements.
  - *Transparency:* the City published the capital plan, the rehabilitation contracts and the
    tolling study, so this corridor's costs are better documented than the 401's. Whether MTO will
    keep reporting them at that level after the upload is not yet known.
]

= Side by side

== Per 1,000 passenger-km (removes the trip-length difference)

#table(
  columns: (2fr, 0.85fr, 0.85fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[\$ per 1,000 passenger-km][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 car occupant]][#text(fill: gdc)[Gardiner–DVP car occupant]],
  [Total cost, historical basis],
  [#usd(L1.per_pkm_hist * 1000)],
  [#usd(L.per_pkm_hist * 1000)],
  [#usd(H.per_pkm_hist * 1000)],
  [#usd(G.per_pkm_hist * 1000)],

  [Total cost, replacement basis],
  [#usd(L1.per_pkm_repl * 1000)],
  [#usd(L.per_pkm_repl * 1000)],
  [#usd(H.per_pkm_repl * 1000)],
  [#usd(G.per_pkm_repl * 1000)],

  [Paid by the user as fares / car-specific taxes],
  [#usd(L1.fare_per_pkm * 1000)],
  [#usd(L.fare_per_pkm * 1000)],
  [#usd(H.tax_per_pkm * 1000)],
  [#usd(G.tax_per_pkm * 1000)],

  [\+ the rider's own vehicle (running → full ownership)],
  [—],
  [—],
  [+#usd(200 / H.occupancy) → +#usd(650 / H.occupancy)],
  [+#usd(200 / G.occupancy) → +#usd(650 / G.occupancy)],

  [\+ parking at one end],
  [+#usd(L1.parking.trip / L1.trip_km * 1000)],
  [+#usd(L.parking.trip / L.trip_km * 1000)],
  [+#usd(H.parking.ry / H.ry_pkm * 1000)],
  [+#usd(G.parking.ry / G.ry_pkm * 1000)],

  [*All-in cost, historical basis*],
  [*#usd((L1.per_pkm_hist + L1.parking.trip / L1.trip_km) * 1000)*],
  [*#usd((L.per_pkm_hist + L.parking.trip / L.trip_km) * 1000)*],
  [*#usd(H.per_pkm_hist * 1000 + 200 / H.occupancy + H.parking.ry / H.ry_pkm * 1000) – #usd(
    H.per_pkm_hist * 1000 + 650 / H.occupancy + H.parking.ry / H.ry_pkm * 1000,
  )*],
  [*#usd(G.per_pkm_hist * 1000 + 200 / G.occupancy + G.parking.ry / G.ry_pkm * 1000) – #usd(
    G.per_pkm_hist * 1000 + 650 / G.occupancy + G.parking.ry / G.ry_pkm * 1000,
  )*],
)

Per kilometre, the corridor alone makes the subway look far costlier than driving. Once drivers' own
car costs and a parking space at the destination are added, the 401 costs about as much as Line 1
and Line 2, or more with full car ownership, and the Gardiner–DVP costs more than either line. The
parking figure is the least certain of these (#g("D")). The bigger difference is who pays. Transit
costs are pooled through taxes, while driving costs are mostly paid privately. Line 1's longer
average trip makes it cheaper per passenger-km than Line 2 (#usd(L1.per_pkm_hist * 1000) vs #usd(
  L.per_pkm_hist * 1000,
) per 1,000 km), although the two cost about the same per rider-year. Both lines have spare off-peak
capacity, so their cost per passenger-km falls with every rider they add. The 401 is at capacity for
much of the day.

== Travel time: rush hour vs off-peak <travel-time>

#let pername = (
  am: [A.M. peak \ #text(6.5pt, fill: luma(100))[≈6–9 a.m.]],
  midday: [Midday \ #text(6.5pt, fill: luma(100))[≈9 a.m.–3 p.m.]],
  pm: [P.M. peak \ #text(6.5pt, fill: luma(100))[≈3–7 p.m.]],
  late: [Late evening \ #text(6.5pt, fill: luma(100))[≈10 p.m.–1:30 a.m.]],
)
#figure(
  {
    charttitle([How long one typical trip takes, by time of day], [minutes per one-way trip on a
      weekday · subways: #L1.trip_km km (Line 1) and #L.trip_km km (Line 2) of riding + waiting ·
      driving: #H.trip_km km (401) and #G.trip_km km (Gardiner–DVP)])
    let sc = 11pt
    set align(left)
    let subrow(X, c, nm, tcol) = {
      let a = X.typical
      (
        barlabel[#text(fill: c)[#nm]],
        [#bar(
            (
              (v: a.ride, fill: c, val: "ride " + fmt(a.ride, dec: 1), tc: tcol),
              (v: a.wait, fill: c.lighten(70%), dashed: true),
            ),
            sc,
            h: 13pt,
          )#h(3pt)#endlabel[#fmt(tt(a), dec: 1) min] #text(
            font: "Fira Sans",
            size: 7pt,
            fill: luma(90),
          )[(incl. #fmt(a.wait, dec: 1) min wait)]],
      )
    }
    grid(
      columns: (70pt, 34pt, 1fr),
      row-gutter: 3pt,
      column-gutter: 5pt,
      align: (right + horizon, right + horizon, left + horizon),
      ..TM
        .periods
        .map(per => {
          let b = TM.h401.at(per).typical
          (
            grid.cell(rowspan: 4, text(
              font: "Fira Sans",
              size: 8pt,
              weight: "semibold",
              pername.at(per),
            )),
            ..subrow(TM.l1.at(per), l1c, "Line 1", black),
            ..subrow(TM.l2.at(per), ttc, "Line 2", white),
            barlabel[#text(fill: hwy)[401]],
            [#bar(((v: b.ride, fill: hwy, val: "drive " + fmt(b.ride, dec: 1)),), sc, h: 13pt)#h(
                3pt,
              )#endlabel[#fmt(tt(b), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.h401_speeds.at(per)) km/h)]],
            barlabel[#text(fill: gdc)[G–DVP]],
            [#bar(
                (
                  (
                    v: TM.gdvp.at(per).typical.ride,
                    fill: gdc,
                    val: "drive " + fmt(TM.gdvp.at(per).typical.ride, dec: 1),
                  ),
                ),
                sc,
                h: 13pt,
              )#h(3pt)#endlabel[#fmt(tt(TM.gdvp.at(per).typical), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.gdvp_speeds.at(per)) km/h)]],
          )
        })
        .flatten(),
    )
  },
  caption: [On-corridor time for a typical trip on each corridor. Trips differ in length
    (#L1.trip_km, #L.trip_km, #H.trip_km and #G.trip_km km), so the end-to-end and same-distance
    comparisons in the tables below matter too. Walking, feeder buses, ramps and parking are not
    included.],
) <fig-time>

#let ivs(iv) = {
  let sec = int(calc.round((iv - calc.floor(iv)) * 60))
  str(int(calc.floor(iv))) + "′" + (if sec < 10 { "0" } else { "" }) + str(sec) + "″"
}
#table(
  columns: (0.95fr, 1.3fr, 1.3fr, 1.3fr, 0.3fr, 1.35fr, 0.3fr),
  align: (left, left, left, left, center, left, center),
  table.header(
    [Weekday period],
    [#text(fill: l1c)[Line 1] #g("A") \ #text(size: 7pt)[train interval; #L1.trip_km km trip;
        Vaughan → Finch]],
    [#text(fill: ttc)[Line 2] #g("A") \ #text(size: 7pt)[train interval; #L.trip_km km trip; Kipling
        → Kennedy]],
    [#text(fill: hwy)[401] \ #text(size: 7pt)[speed; #H.trip_km km trip; 427 → Kennedy Rd]],
    [],
    [#text(fill: gdc)[Gardiner–DVP] \ #text(size: 7pt)[speed; #G.trip_km km trip; 427 → Gardiner →
        DVP → 401]],
    [],
  ),
  ..TM
    .periods
    .map(per => (
      pername.at(per),
      [every #ivs(TM.l1_intervals.at(per)) \ #fmt(tt(TM.l1.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l1.at(per).end)) min],
      [every #ivs(TM.l2_intervals.at(per)) \ #fmt(tt(TM.l2.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l2.at(per).end)) min],
      [≈#fmt(TM.h401_speeds.at(per)) km/h \ #fmt(tt(TM.h401.at(per).typical), dec: 1) min · full
        stretch #fmt(tt(TM.h401.at(per).end)) min],
      g("B"),
      [≈#fmt(TM.gdvp_speeds.at(per)) km/h \ #fmt(tt(TM.gdvp.at(per).typical), dec: 1) min · full 33
        km #fmt(tt(TM.gdvp.at(per).end)) min],
      g("A"),
    ))
    .flatten(),
)

#table(
  columns: (1.8fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.85fr),
  align: (left, right, right, right, right, right, right),
  table.header[Hours on the corridor per rider-year (480 trips)][#text(fill: l1c)[L1, #L1.trip_km
    km]][#text(fill: l1c)[L1, 12 km]][#text(fill: ttc)[L2, #L.trip_km km]][#text(fill: ttc)[L2, 12
    km]][#text(fill: hwy)[401, 12 km]][#text(fill: gdc)[G–DVP, #G.trip_km km]],
  [Rush-hour commuter (240 a.m. + 240 p.m. peak trips)],
  [#fmt(TM.hours_ry.l1_rush) h],
  [#fmt(TM.hours_ry.l1_rush_12km) h],
  [#fmt(TM.hours_ry.l2_rush) h],
  [#fmt(TM.hours_ry.l2_rush_12km) h],
  [#fmt(TM.hours_ry.h401_rush) h],
  [#fmt(TM.hours_ry.gdvp_rush) h],

  [Off-peak rider (480 midday trips)],
  [#fmt(TM.hours_ry.l1_off) h],
  [#fmt(TM.hours_ry.l1_off_12km) h],
  [#fmt(TM.hours_ry.l2_off) h],
  [#fmt(TM.hours_ry.l2_off_12km) h],
  [#fmt(TM.hours_ry.h401_off) h],
  [#fmt(TM.hours_ry.gdvp_off) h],
)

*What this shows.*
- *Even at rush hour, the roads are faster than the subways for a typical trip,* but by much less
  than off-peak. A typical 401 trip takes #fmt(tt(TM.h401.am.typical), dec: 1) min in the a.m. peak
  and #fmt(tt(TM.h401.pm.typical), dec: 1) min in the p.m. peak, against #fmt(
    tt(TM.l2.am.typical),
    dec: 1,
  )–#fmt(tt(TM.l2.pm.typical), dec: 1) min on Line 2, whose trips are shorter. The p.m. peak is the
  slowest period on both roads: #fmt(TM.h401_speeds.pm) km/h on the 401 and #fmt(TM.gdvp_speeds.pm)
  km/h on the Gardiner–DVP.
- *Off-peak, the highways are much faster.* At midday, trains run every 4–4½ minutes, while the 401
  moves at ≈#fmt(TM.h401_speeds.midday) km/h and the Gardiner–DVP at ≈#fmt(TM.gdvp_speeds.midday)
  km/h.
- *These are averages over each period.* The worst half hour is much slower: a median 29 km/h on the
  Gardiner eastbound at 8:30 a.m. and 28 km/h on the DVP northbound at 4:30 p.m. (@road-capacity).
  During the 2024–25 Gardiner rebuild, the Gardiner's peak speed fell to ≈#fmt(
    TM.gdvp_construction_speeds.am,
  ) km/h, slower than either subway line.
#let ratio12(per) = (
  (H.trip_km / TM.l2_speeds.at(per) * 60 + TM.l2_intervals.at(per) / 2)
    / (H.trip_km / TM.h401_speeds.at(per) * 60)
)
- *Over the same distance, driving is faster at every hour.* Both lines' scheduled ≈29–30 km/h is
  below even the slowest road period. For a 12 km trip, Line 2 takes ≈#fmt(ratio12("pm"), dec: 1)×
  as long as the 401 in the p.m. peak and ≈#fmt(ratio12("am"), dec: 1)× in the a.m. peak, rising to
  ≈#fmt(ratio12("midday"), dec: 1)× at midday and ≈#fmt(ratio12("late"), dec: 1)× late in the
  evening. Line 1's ratios are similar, a little higher late in the evening, when its trains run
  only every 6 minutes.
- *Time is not money here.* Neither travel time nor its value is included in the cost figures
  elsewhere in this document.

*Where these numbers come from.* Like the usage figures, the road speeds are pre-pandemic (2016)
measurements.
- *Lines 1 and 2* #g("A"): the TTC's scheduled speeds and train intervals for October–November 2024
  (Service Summary, Monday–Friday; round trips 76.78 km and 52.46 km). Waiting time is half the
  interval between trains. Real trips are slower when there are delays; the TTC does not publish
  actual average speeds for each line.
- *401* #g("B"): MTO's 2016 average weekday car speeds by hour, from the GPS traces of a
  traveller-information app, for Hwy 427 → Kennedy Rd, express and collector lanes and both
  directions together (@road-capacity). Periods: a.m. 6–9, midday 9–3, p.m. 3–7, late 10 p.m.–1:30
  a.m.; each period's speed is its distance over its average time. On the Gardiner and DVP, this
  sample reads lower than the City's Bluetooth medians at midday, so the 401's midday speed may be
  low. For comparison, MTO's GPS data obtained by Global News put the eastbound a.m.-peak trip from
  Hwy 427 to Hwy 404, the most congested part, at 56 km/h in 2016 and 47 km/h in 2024; MTO modelling
  projects 26 km/h by 2051.
- *Gardiner–DVP* #g("A"): the City's 2016 Bluetooth travel times (median weekday): Islington → Don
  Roadway on the Gardiner and Don Roadway ↔ York Mills on the DVP; inbound in the a.m. peak
  (Gardiner eastbound, DVP southbound), outbound in the p.m. peak, both directions otherwise. The
  two roads are combined by length (18 and 15 km). Geotab's 2024 data for Hwy 427 → Cherry St (16.5
  km) gave 23 min in the a.m. peak, 25 min in the p.m. peak and 11 min at midday before the rebuild
  began, and 33, 35 and 18–21 min during it.

== Through the day: people per hour at key points <hourly>

#let HR = json("../data-analysis/output/hourly.json")
#let CG = json("../data-analysis/output/congestion.json")
How many people pass key points of each corridor, hour by hour, on an average weekday, in each
direction, and how fast are they moving? For the roads, people are drivers plus passengers (about
85% of the people in cars are drivers). For the subways, they are riders. No agency publishes these
hourly flows, so each line combines a published daily or period total at the point with an hourly
pattern measured elsewhere. *All of it predates the pandemic* (2012–2016 data). Travel in 2020–2024
was still recovering and would distort the pattern, so these are typical pre-pandemic weekdays, not
2024:

- *401, Weston Road – Highway 400* (the busiest stretch in Canada): #fmt(416500) vehicles a day in
  2016 (MTO AADT), ≈#fmt(calc.round(HR.h401.daily_vehicles / 1000) * 1000) on a weekday. The hourly
  pattern is MTO's modelled 2012 weekday counts at the nearest 401 stations with data (Milton and
  Whitby) #g("C"). Occupancy by hour is from the 2016 GTHA cordon counts on expressways (1.13–1.18
  people per car).
- *Gardiner–DVP at three points*, from the City's 2015 tolling study #g("A"), half each way: the
  Gardiner *east of Highway 427* (#fmt(HR.g427.daily_vehicles) vehicles a weekday on #HR.g427.lanes
  lanes each way, the corridor's busiest point); the Gardiner *west of Spadina* (#fmt(
    HR.gspa.daily_vehicles,
  ) on #HR.gspa.lanes lanes each way, the elevated downtown section and the corridor's bottleneck);
  and the *DVP north of Bloor* (#fmt(HR.dvp.daily_vehicles) on #HR.dvp.lanes lanes each way). No
  pre-2020 hourly count of either road is published, so all three borrow the 401's pattern at
  Milton, where eastbound is likewise the inbound commute #g("C").
- *Line 2 crossing the Don River* (one station east of its busiest stretch) and *Line 1 entering
  downtown* (both branches together): subway riders counted by the TTC for the 2016 cordon count,
  for 6–9 a.m., 3–6 p.m. and 6 a.m.–7 p.m. #g("B"). The lines are flat because only period totals
  exist: each step is the average hour of its period, so the busiest single hour is higher. There
  are no counts after 7 p.m.

#let RC = HR.road_capacity
#let CR = CG.routes
#let hm(bin) = {
  let m = bin * CG.bin_minutes
  str(calc.floor(m / 60)) + ":" + if calc.rem(m, 60) < 10 { "0" } else { "" } + str(calc.rem(m, 60))
}
=== Capacity, and why the flows stay under it <road-capacity>

For the roads, the dotted line in @fig-hourly is the Highway Capacity Manual's capacity (HCM, 7th
edition, chapter 12): the highest flow a freeway lane sustains for 15 minutes, 2,200 + 10 ×
(free-flow speed − 50) cars per lane per hour, with speed in mi/h, at most 2,400. Trucks count as
two cars. With free-flow speeds of 10 km/h over the limit (an assumption), that is ≈#fmt(
  RC.h401.veh_lane,
) vehicles per lane on the 401 and ≈#fmt(RC.g427.veh_lane) on the Gardiner and the DVP, times the
lanes at each point. For the subways the line is the TTC's scheduled capacity, which counts standing riders at its loading standard; for Line 2, whose published figure counts riders, it is Line 1's people per car on Line 2's trains (@glance-methods).

*Capacity is reached only while traffic is still moving fast.* As a road fills, speed hardly drops
at first. At capacity, HCM speeds are still about #fmt(RC.h401.speed_at_capacity) km/h on the 401
and #fmt(RC.g427.speed_at_capacity) km/h on the Gardiner: about 80% of the free-flow speed, and
above 80% of the limits (#fmt(RC.h401.eighty_pct_limit) and #fmt(RC.g427.eighty_pct_limit) km/h). So
the dotted line is also the most cars the road can carry while moving at 80% of its limit. If still
more cars arrive, a queue forms at the narrowest point. Cars in a queue are closer together but much
slower, so *fewer* get through each hour. On the QEW, flow leaving a queue ran 6–10% below the
pre-breakdown maximum (Hall and Agyemang-Duah 1991), and a point inside the queue passes even less.
A traffic count therefore never shows a road above capacity: a full road shows up as *low speed with
flow below the line*, not as flow above it.

That is what the grey speed lines in @fig-hourly show: 2016 speeds on the stretch that contains each
counted point. The shaded hours are those when the point is *queued*: slower, in at least one
direction, than 80% of its own free-flow speed (its median speed from 10 p.m. to 5 a.m.). Using the
point's own free-flow speed rather than the limit keeps a stretch that curves and ramps hold below
the limit at every hour, such as the Gardiner eastbound at Spadina (≈70–85 km/h even at night), from
reading as queued all day. Along the whole corridors:

- *Gardiner, Islington → Don Roadway* (#fmt(CR.gardiner_eb.km, dec: 1) km): a median of #fmt(
    CR.gardiner_eb.worst_min,
  ) min eastbound at #hm(CR.gardiner_eb.worst_bin) a.m. (#fmt(CR.gardiner_eb.worst_speed) km/h),
  against #fmt(CR.gardiner_eb.free_min) min with the road clear. Just east of the Humber, from Park
  Lawn to Jameson, the median falls to #fmt(calc.min(..CG.segments.B_B1.speed.map(b => b.p50)))
  km/h. In the 8 a.m. hour that stretch is below 72 km/h in #pct(CG.segments.B_B1.slow_share.at(8))
  of 5-minute intervals. Westbound, the worst is #fmt(CR.gardiner_wb.worst_min) min at #hm(
    CR.gardiner_wb.worst_bin - 48,
  ) p.m. #g("A")
- *DVP, York Mills → Don Roadway* (#fmt(CR.dvp_sb.km, dec: 1) km): #fmt(CR.dvp_sb.worst_min) min
  southbound at #hm(CR.dvp_sb.worst_bin) a.m. and #fmt(CR.dvp_nb.worst_min) min northbound at #hm(
    CR.dvp_nb.worst_bin - 48,
  ) p.m. (#fmt(CR.dvp_nb.worst_speed) km/h), against ≈#fmt(CR.dvp_sb.free_min) min clear #g("A").
- *401, Hwy 427 → Kennedy Rd* (≈#fmt(CG.mto.h401_eb.km) km, express and collector lanes together):
  average speeds of #fmt(CG.mto.h401_eb.min_speed) km/h eastbound at #(
    CG.mto.h401_eb.min_hour - 12
  )–#(CG.mto.h401_eb.min_hour - 11) p.m. and #fmt(CG.mto.h401_wb.min_speed) km/h westbound at #(
    CG.mto.h401_wb.min_hour - 12
  )–#(CG.mto.h401_wb.min_hour - 11) p.m., and below 80 km/h in every hour from 7 a.m. to 8 p.m. #g(
    "C",
  ). These come from MTO's GPS sample, not Bluetooth. On the Gardiner and DVP, that sample agrees
  with the Bluetooth medians within about 10 km/h at the height of the rush hours but reads 10–40
  km/h lower at midday, so the 401's midday shading is the least certain part of the chart. An
  independent source agrees on the peaks. CAA's 2017 study of HERE probe data ranks the 401 from Hwy
  427 to Yonge St as Canada's worst bottleneck. It finds speeds below 50 km/h there in the p.m.
  peak, and below 50 km/h in both peaks on the DVP and the Gardiner (ranked second and fourth),
  which also stay slow through the day.

*Why the Gardiner east of Hwy 427 looks less full than the 401, though both are jammed.* Each road's
curve spreads its daily count over the same borrowed hourly pattern, so how close its peak comes to
the dotted line mostly reflects how many vehicles each lane carries in a day. The 401 at Weston Rd
carries ≈#fmt(calc.round(HR.h401.day_veh_lane / 100) * 100) vehicles per lane each weekday and peaks
at ≈#pct(HR.h401.peak_share_of_capacity) of capacity. The Gardiner east of Hwy 427 carries only
≈#fmt(calc.round(HR.g427.day_veh_lane / 100) * 100) and peaks at ≈#pct(
  HR.g427.peak_share_of_capacity,
), even though it crawls in both rush hours. It sits *upstream of the corridor's bottleneck*: east
of the Humber the road narrows from five lanes each way to three. A queue on the wide section can
pass only what the narrow section discharges, plus the traffic that leaves before it (Kipling,
Islington, Park Lawn, Lake Shore). So the wide road fills with slow cars but passes well under its
own capacity. *At the bottleneck itself*, west of Spadina, the Gardiner carries ≈#fmt(
  calc.round(HR.gspa.day_veh_lane / 100) * 100,
) vehicles per lane, like the 401, and peaks at ≈#pct(HR.gspa.peak_share_of_capacity) of capacity.
The DVP north of Bloor carries ≈#fmt(calc.round(HR.dvp.day_veh_lane / 100) * 100) per lane and peaks
at ≈#pct(HR.dvp.peak_share_of_capacity), yet it too is queued in both rush hours, behind narrower
points elsewhere on the parkway.

*Two cautions.* The hourly shapes are borrowed from 401 stations that rarely queue, so the curves
show how large each road's volume is against its capacity, not in which hours it reaches capacity. A
queued road's real curve is flatter, with a lower peak and fuller shoulders. The speed lines, which
are measured, show when each point is queued. And hourly averages smooth over the worst 15 minutes.

#let subway-speeds(P) = range(24).map(h => if h < 6 { none } else if h < 9 { P.am.speed } else if h
  < 15 { P.midday.speed } else if h < 19 { P.pm.speed } else { P.late.speed })
// Speeds drawn on each panel's right-hand axis, matched to the flow directions (none = no data that hour).
#let panel-speeds = (
  l1: (([scheduled], subway-speeds(L1.periods)),),
  l2: (([scheduled], subway-speeds(L.periods)),),
  ..CG
    .point_speeds
    .pairs()
    .map(((k, v)) => (k, v.pairs().map(((dn, xs)) => (dn.split(" (").at(0), xs))))
    .to-dict(),
)
// One panel: people per hour (left axis, corridor colour) and average speed (right axis, dark grey).
// The two scales are tied so that their gridlines coincide: 20k people/h ↔ 40 km/h.
#let hourpanel(key, title, sub, c, W: 172pt, Hh: 84pt, ymax: 60000, smax: 120) = {
  let D = HR.at(key)
  let x(h) = h / 24 * W
  let y(v) = Hh - calc.min(v, ymax) / ymax * Hh
  let ys(v) = Hh - calc.min(v, smax) / smax * Hh
  let dirs = D.dirs.keys()
  let styles = (
    (paint: c, thickness: 1.6pt),
    (paint: c.lighten(45%), thickness: 1.6pt, dash: "dashed"),
  )
  let sstyles = (
    (paint: luma(45), thickness: 0.8pt),
    (paint: luma(45), thickness: 0.8pt, dash: (2pt, 1.5pt)),
  )
  let road = key in CG.point_speeds
  let draw(vals, st, yf, step) = {
    let segs = ()
    let started = false
    for h in range(24) {
      let v = vals.at(h)
      if v == none {
        if segs.len() > 0 { place(curve(stroke: st, ..segs)) }
        segs = ()
        started = false
        continue
      }
      if step {
        if not started {
          segs.push(curve.move((x(h), yf(v))))
          started = true
        } else { segs.push(curve.line((x(h), yf(v)))) }
        segs.push(curve.line((x(h + 1), yf(v))))
      } else {
        let pt = (x(h + 0.5), yf(v))
        if not started {
          segs.push(curve.move(pt))
          started = true
        } else { segs.push(curve.line(pt)) }
      }
    }
    if segs.len() > 0 { place(curve(stroke: st, ..segs)) }
  }
  set text(font: "Fira Sans")
  block(width: W + 50pt, breakable: false, {
    text(8pt, weight: "semibold", fill: c, title)
    linebreak()
    text(6.5pt, fill: luma(90), sub)
    v(2pt)
    box(width: W + 50pt, height: Hh + 28pt, inset: (left: 26pt, top: 14pt), {
      // axis titles
      place(dx: -26pt, dy: -15pt, text(5.8pt, fill: c.darken(15%))[people/h])
      place(dx: W - 4pt, dy: -15pt, text(5.8pt, fill: luma(45))[km/h])
      for (i, t) in range(4).map(i => i * ymax / 3).enumerate() {
        place(dx: 0pt, dy: y(t), line(
          length: W,
          stroke: 0.3pt + luma(if t == 0 { 140 } else { 222 }),
        ))
        place(dx: -26pt, dy: y(t) - 4pt, box(width: 22pt, align(right, text(
          6pt,
          fill: c.darken(15%),
          if t == 0 { "0" } else { fmt(t / 1000) + "k" },
        ))))
        place(dx: W + 3pt, dy: y(t) - 4pt, text(6pt, fill: luma(45), str(i * 40)))
      }
      for (h, lab) in ((0, "0"), (6, "6 am"), (12, "noon"), (18, "6 pm"), (24, "24")) {
        place(dx: x(h) - 12pt, dy: Hh + 3pt, box(width: 24pt, align(center, text(
          6pt,
          fill: luma(100),
          lab,
        ))))
      }
      // queued hours: slower than 80% of the point's free-flow speed in either direction (2016 speeds)
      if key in CG.slow_hours {
        for (h, slow) in CG.slow_hours.at(key).enumerate() {
          if slow {
            place(dx: x(h), dy: 0pt, rect(
              width: W / 24 + 0.2pt,
              height: Hh,
              fill: luma(234),
              stroke: none,
            ))
          }
        }
      }
      // capacity in one direction
      place(dx: 0pt, dy: y(D.capacity), line(length: W, stroke: (
        paint: luma(90),
        thickness: 0.7pt,
        dash: "dotted",
      )))
      for (i, dname) in dirs.enumerate() { draw(D.dirs.at(dname), styles.at(i), y, not road) }
      for (i, sp) in panel-speeds.at(key).enumerate() {
        draw(sp.at(1), sstyles.at(i), ys, not road)
      }
      place(dx: 2pt, dy: y(D.capacity) - 9pt, box(
        fill: white.transparentize(20%),
        inset: (x: 1pt),
        text(6pt, fill: luma(60))[#if road [capacity when not queued] else [capacity]:
          #fmt(calc.round(D.capacity / 100) * 100)/h],
      ))
    })
    v(-2pt)
    set par(leading: 0.5em)
    text(6.5pt)[
      #box(baseline: -2pt, line(length: 12pt, stroke: styles.at(0))) #dirs.at(0) #h(5pt) #box(
        baseline: -2pt,
        line(length: 12pt, stroke: styles.at(1)),
      ) #dirs.at(1) \
      speed (right axis):
      #for (i, sp) in panel-speeds.at(key).enumerate() [#box(baseline: -2pt, line(
          length: 12pt,
          stroke: sstyles.at(i),
        )) #sp.at(0) #h(4pt)]
      #if key in CG.slow_hours [#box(baseline: 0pt, rect(
          width: 8pt,
          height: 6pt,
          fill: luma(225),
          stroke: none,
        )) queued]
    ]
  })
}

#figure(
  {
    charttitle(
      [People per hour through key points of each corridor, and how fast they move],
      [average pre-pandemic weekday, each direction · left axis: people per hour, *0–60k* for the
        subways and the 401, *0–15k* for the Gardiner–DVP · right axis: speed, km/h · dotted =
        capacity, one direction · shaded = queued],
    )
    set align(left)
    let seg(k) = CG.point_segs.at(k)
    tilegrid(
      hourpanel(
        "l1",
        [Line 1, both branches entering downtown],
        [riders: 2016 counts, average of each counted period · speed: TTC schedule],
        l1c,
      ),
      hourpanel(
        "l2",
        [Line 2, crossing the Don River],
        [riders: 2016 counts, average of each counted period · speed: TTC schedule],
        ttc,
      ),
      hourpanel(
        "h401",
        [Highway 401 at Weston Rd – Hwy 400 (8 lanes each way)],
        [people: 2016 volume, borrowed hourly pattern · speed: MTO GPS 2016, #seg("h401")],
        hwy,
      ),
      hourpanel(
        "g427",
        [Gardiner east of Hwy 427 (5 lanes each way)],
        [people: 2015 volume, borrowed hourly pattern · speed: Bluetooth 2016, #seg("g427")],
        gdc,
        ymax: 15000,
      ),
      hourpanel(
        "gspa",
        [Gardiner west of Spadina, the bottleneck (3 lanes)],
        [people: 2015 volume, borrowed hourly pattern · speed: Bluetooth 2016, #seg("gspa")],
        gdc,
        ymax: 15000,
      ),
      hourpanel(
        "dvp",
        [DVP north of Bloor (3 lanes each way)],
        [people: 2015 volume, borrowed hourly pattern · speed: Bluetooth 2016, #seg("dvp")],
        gdc,
        ymax: 15000,
      ),
    )
  },
  caption: [People per hour (coloured, left axis) and average speed (grey, right axis), by
    direction, on an average weekday. The subways run far below capacity outside the rush hours
    (Line 1 fills about #pct(HR.l1.peak / HR.l1.capacity) at its busiest hour) at the same speed all
    day. A road reaches its dotted capacity only while traffic moves at about 80% of free-flow
    speed; in the shaded hours it is slower, so it is queued and passes fewer people. The Gardiner's
    wide section east of Hwy 427 sits upstream of its three-lane bottleneck and never fills; at the
    bottleneck the flow reaches capacity, as on the 401 (@road-capacity). The roads' hourly shapes
    are borrowed, so their curves are smoother than the real ones.],
) <fig-hourly>

Over the counted 13 hours (6 a.m.–7 p.m.; @fig-hourly), the busiest point of Line 1 passes ≈#fmt(
  calc.round(HR.l1.sixteen_h_people / 1000),
) k riders (both branches), Line 2 ≈#fmt(calc.round(HR.l2.sixteen_h_people / 1000)) k, the 401
≈#fmt(calc.round(HR.h401.sixteen_h_people / 1000)) k people, the Gardiner ≈#fmt(calc.round(
  HR.g427.sixteen_h_people / 1000,
)) k east of Hwy 427 and ≈#fmt(calc.round(HR.gspa.sixteen_h_people / 1000)) k at its downtown
bottleneck, and the DVP ≈#fmt(calc.round(HR.dvp.sixteen_h_people / 1000)) k. The 401's busiest point
carries more people than either subway line's, and it runs near capacity much longer. A pair of
subway tracks has room for about #fmt(28000 / HR.h401.capacity, dec: 1)× the people of the 401's
eight lanes each way at this, its widest and busiest point (Line 1's scheduled 28,000 an hour;
≈#fmt(L1.capacity / H.capacity, dec: 1)× the 401's typical #fmt(H.lanes_per_dir, dec: 1) lanes),
but outside the rush most of that room is empty.

== Ridership, capacity, land and emissions <glance-methods>

#table(
  columns: (1.15fr, 0.85fr, 0.85fr, 0.9fr, 0.9fr, 2.2fr),
  align: (left, right, right, right, right, left),
  table.header[Measure][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401]][#text(fill: gdc)[Gardiner–DVP]][Basis],
  [Trips per year],
  [#fmt(L1.boardings_M, dec: 1) M #g("B")],
  [#fmt(L.boardings_M, dec: 1) M #g("B")],
  [#fmt(H.car_trips_M) M #g("C")],
  [#fmt(G.car_trips_M) M #g("C")],
  [Subways: TTC boardings (@l2-usage, @l1-usage). Roads: vehicle-km × occupancy ÷ average trip
    (@h401-usage, @gdvp-usage)],

  [Rider-years served],
  [#fmt(L1.rider_years_k) k],
  [#fmt(L.rider_years_k) k],
  [#fmt(H.rider_years_k) k],
  [#fmt(G.rider_years_k) k],
  [Trips ÷ 480],

  [Peak capacity, per line or typical cross-section (people/hour, one direction)],
  [#fmt(L1.capacity) #g("A")],
  [#fmt(calc.round(L.capacity / 100) * 100) #g("C")],
  [#fmt(calc.round(H.capacity / 100) * 100) #g("B")],
  [#fmt(calc.round(G.capacity / 100) * 100) #g("B")],
  [Line 1: "scheduled capacity of 28,000 passengers per hour". Line 2: its a.m.-peak trains (every
    #fmt(d.time.l2_intervals.am, dec: 2) min) × 6 cars × Line 1's #fmt(L.load_per_car) people per car;
    its published "almost #fmt(L.peak_riders)" counts peak-hour riders (2016), not capacity. Roads:
    lanes per direction (401 ≈6.5; Gardiner and DVP 3) × the Highway Capacity Manual's lane capacity
    (≈#fmt(H.veh_per_lane_hr) vehicles/lane/hour; @road-capacity) × #fmt(H.occupancy, dec: 2)
    people per car (trucks 1). Rounded to the nearest 100. @fig-glance shows instead each corridor's
    busiest counted point, with its peak-hour use (@fig-hourly)],

  [Land at the surface, per km of route (total)],
  [#fmt(L1.land_km2_per_km, dec: 4) km² per km (#fmt(L1.land_km2, dec: 2) km² over #L1.route_km km)
    #g("C")],
  [#fmt(L.land_km2_per_km, dec: 4) km² per km (#fmt(L.land_km2, dec: 2) km² over #L.route_km km) #g(
      "C",
    )],
  [#fmt(H.land_km2_per_km, dec: 3) km² per km (#fmt(H.land_km2, dec: 1) km² over #H.route_km km) #g(
      "B",
    )],
  [#fmt(G.land_km2_per_km, dec: 3) km² per km (#fmt(G.land_km2, dec: 1) km² over #G.route_km km) #g(
      "B",
    )],
  [Per km of route, so corridors of different lengths compare; km² per km is the strip's average
    width. *Roads*, measured on the City's parcel map: highways are not parcels, so a highway's land
    is unparcelled land; each 5 m cell of it goes to the nearest line of the City's street
    centreline file (its own carriageways and ramps, or a crossing street, railway, river or trail),
    and the highway keeps the cells within 100 m of its lines. Gardiner #fmt(
      LD.roads.gardiner.central / 100,
      dec: 2,
    ) km², DVP #fmt(LD.roads.dvp.central / 100, dec: 2) km². Where the Gardiner is elevated over
    Lake Shore Blvd, the strip is split between them by distance. Range: 30–200 m, ±5% for the map.
    *Subways*, from OpenStreetMap: yards (Line 1: #yard-names(LD.subways.l1.yards) #fmt(
      LD.subways.l1.yards_ha,
    ) ha; Line 2: #yard-names(LD.subways.l2.yards) #fmt(LD.subways.l2.yards_ha) ha), surface track
    outside them (#fmt(LD.subways.l1.surface_route_km, dec: 1) and #fmt(
      LD.subways.l2.surface_route_km,
      dec: 1,
    ) km) as a #LD.surface_width_m.at(0) m strip (#LD.surface_width_m.at(1)–#LD.surface_width_m.at(
      2,
    ) m), and the bus terminals at their stations (mapped areas, plus the median area for each
    terminal mapped only as a point). Viaducts are left out, like elevated expressway over other
    land. Commuter lots are left out too, like the drivers' parking: both are counted in @parking],

  [Land per rider-year],
  [#fmt(L1.land_m2_per_ry, dec: 1) m²],
  [#fmt(L.land_m2_per_ry, dec: 1) m²],
  [#fmt(H.land_m2_per_ry, dec: 1) m²],
  [#fmt(G.land_m2_per_ry, dec: 1) m²],
  [Roads: car occupants' share of the land],

  [CO#sub[2]e per year],
  [≈#sci(L1.co2_t * 1000, exp: co2e) kg (#co2r("l1")) #g("C")],
  [≈#sci(L.co2_t * 1000, exp: co2e) kg (#co2r("l2")) #g("C")],
  [≈#sci(H.co2_cars_t * 1000, exp: co2e) kg cars (#co2r("h401")) + ≈#sci(
      H.co2_trucks_t * 1000,
      exp: co2e,
    ) kg trucks #g("B")],
  [≈#sci(G.co2_cars_t * 1000, exp: co2e) kg cars (#co2r("gdvp")) + ≈#sci(
      G.co2_trucks_t * 1000,
      exp: co2e,
    ) kg trucks #g("B")],
  [Ranges: 80%, simulated from the inputs' tested errors (@bt-totals), as in @fig-glance. Subways:
    average of two methods. (1) The line's share of the TTC's 81.4 M subway car-km × ≈3.0
    kWh/car-km + 25% for stations, at Ontario's 2024 grid average of #sci(d.grid_g_per_kwh / 1000)
    kg/kWh. (2) The TTC's 2022 electricity emissions (#sci(1.25e7) kg) × 75% subway × the line's
    share, rescaled to the 2024 grid. Roads: estimated fuel × 2.31 kg/L (gasoline) and 2.68 kg/L
    (diesel), tailpipe only],

  [CO#sub[2]e per passenger-km],
  [#sci(L1.co2_g_per_pkm / 1000) kg],
  [#sci(L.co2_g_per_pkm / 1000) kg],
  [#sci(H.co2_g_per_pkm / 1000) kg],
  [#sci(G.co2_g_per_pkm / 1000) kg],
  [The subway figures move with the grid: Ontario's rose from #sci(0.029) kg/kWh (2019) to #sci(
      0.073,
    ) kg/kWh (2024)],
)

=== How the whiskers in @fig-glance and @fig-glance2 are built <whiskers>

Trips, distance, CO#sub[2] and costs: 80% ranges from simulations that give every input its back-tested error
(@bt-totals). Land: the measurement's own range (above). Road travel times: our one travel-time test (2016 Bluetooth
against Geotab's 2024 Gardiner times, applied to both roads; @bt-cases); subway times run from the schedule to the
schedule plus the average unplanned delay per trip (TTC delay log, 2019). Peak use (solid whiskers): for the roads, the
peak under each borrowed MTO station's hourly pattern; for the subways, from the counted 6–9 a.m. average to the busiest
hour at the MTO stations' ratio (×#fmt(HRG.peak_hour_factor, dec: 2)). Capacity (dotted whiskers): for the roads, from
the flow out of a queue (10% below capacity; Hall and Agyemang-Duah) to the Highway Capacity Manual's capacity; Line 2's
down to 10% lower, if its older cars hold less than Line 1's; none for Line 1's scheduled figure. The Gardiner's
three-lane Spadina bottleneck runs #pct(HRG.gspa.peak_share_of_capacity) full at its peak (@road-capacity).

The TTC publishes its electricity emissions only as one combined figure (subways, streetcars and
facilities) and does not report energy use per line. That is why the subway CO#sub[2] figures are
ranges. No collision or casualty data for any of the corridors was found in a form that could be
attributed to these segments.

= Under optimal conditions: a thought experiment <optimal>

#let O = d.optimal
#let B = O.bench
#let pctchg(a, b) = "−" + fmt((1 - b / a) * 100) + "%"

What would each corridor cost if it were rebuilt and run at the cheapest costs that other countries
have actually achieved? This section applies documented best-practice unit costs to the four
corridors. Everything on a #box(
  fill: fantasy,
  stroke: 0.5pt + fantasy-edge,
  inset: (x: 3pt, y: 1pt),
  radius: 2pt,
)[pink background] is that fantasy; everything on white is the actual 2024 situation from the rest
of this document.

The comparison uses the *replacement-cost basis* (what rebuilding would cost), because best-practice
construction costs only matter for something built today.

== The cheapest documented costs

#figure(
  {
    charttitle(
      [Building and running costs: Toronto against the cheapest well-documented examples],
      [2026 C\$ (foreign costs converted at purchasing-power parity) · pink rows = the value used in
        the optimal scenario],
    )
    grid(
      columns: (1fr, 1fr),
      gutter: 6pt,
      benchpanel(
        [Subway construction],
        [C\$ millions per km (mostly tunnelled lines, incl. stations)],
        (
          (
            label: [Scarborough extension (2025 est.)],
            v: B.subway_per_km.sse / 1e6,
            lab: usd(B.subway_per_km.sse / 1e6) + " M",
            c: ttc,
          ),
          (
            label: [Toronto rebuild (our assumption)],
            v: B.subway_per_km.toronto_repl / 1e6,
            lab: usd(B.subway_per_km.toronto_repl / 1e6) + " M",
            c: ttc,
          ),
          (
            label: [Canada, average],
            v: B.subway_per_km.canada_avg / 1e6,
            lab: usd(B.subway_per_km.canada_avg / 1e6) + " M",
          ),
          (
            label: [World, average],
            v: B.subway_per_km.world_avg / 1e6,
            lab: usd(B.subway_per_km.world_avg / 1e6) + " M",
          ),
          (
            label: [Seoul, Shinbundang Line],
            v: B.subway_per_km.seoul / 1e6,
            lab: usd(B.subway_per_km.seoul / 1e6) + " M",
          ),
          (
            label: [Milan, M5 (automated)],
            v: B.subway_per_km.milan_m5 / 1e6,
            lab: usd(B.subway_per_km.milan_m5 / 1e6) + " M",
          ),
          (
            label: [Spain, average],
            v: B.subway_per_km.spain_avg / 1e6,
            lab: usd(B.subway_per_km.spain_avg / 1e6) + " M",
          ),
          (
            label: [*Optimal scenario*],
            v: O.best.subway_construction_per_km / 1e6,
            lab: usd(O.best.subway_construction_per_km / 1e6) + " M",
            opt: true,
            c: rgb("#c2185b"),
          ),
        ),
      ),
      benchpanel([Subway trains], [C\$ thousands per metre of train], (
        (
          label: [Toronto, Line 2 order],
          v: B.train_per_m.toronto / 1e3,
          lab: usd(B.train_per_m.toronto / 1e3) + " k",
          c: ttc,
        ),
        (
          label: [Canada, typical order],
          v: B.train_per_m.canada / 1e3,
          lab: usd(B.train_per_m.canada / 1e3) + " k",
        ),
        (
          label: [*Europe and China (optimal)*],
          v: O.best.train_per_m / 1e3,
          lab: usd(O.best.train_per_m / 1e3) + " k",
          opt: true,
          c: rgb("#c2185b"),
        ),
      )),

      benchpanel([Subway operations], [C\$ per car-km (staff, power, maintenance, overhead)], (
        (label: [New York], v: B.opex_per_car_km.nyc, lab: usd(B.opex_per_car_km.nyc, dec: 2)),
        (
          label: [TTC Line 1 / Line 2 (our est.)],
          v: B.opex_per_car_km.line2,
          lab: usd(B.opex_per_car_km.line2, dec: 2),
          c: ttc,
        ),
        (label: [Berlin], v: B.opex_per_car_km.berlin, lab: usd(B.opex_per_car_km.berlin, dec: 2)),
        (label: [London], v: B.opex_per_car_km.london, lab: usd(B.opex_per_car_km.london, dec: 2)),
        (
          label: [*Optimal scenario*],
          v: O.best.opex_per_car_km,
          lab: usd(O.best.opex_per_car_km, dec: 2),
          opt: true,
          c: rgb("#c2185b"),
        ),
      )),
      benchpanel([Urban freeway construction], [C\$ millions per lane-km], (
        (
          label: [US, major city, hardest case],
          v: B.road_per_lane_km.fhwa_urban_high / 1e6,
          lab: usd(B.road_per_lane_km.fhwa_urban_high / 1e6, dec: 1) + " M",
        ),
        (
          label: [Gardiner–DVP rebuild (ours)],
          v: B.road_per_lane_km.gdvp_repl / 1e6,
          lab: usd(B.road_per_lane_km.gdvp_repl / 1e6, dec: 1) + " M",
          c: gdc,
        ),
        (
          label: [401 rebuild (our assumption)],
          v: B.road_per_lane_km.h401_repl / 1e6,
          lab: usd(B.road_per_lane_km.h401_repl / 1e6, dec: 1) + " M",
          c: hwy,
        ),
        (
          label: [*US, major city, normal (optimal)*],
          v: B.road_per_lane_km.fhwa_urban_normal / 1e6,
          lab: usd(B.road_per_lane_km.fhwa_urban_normal / 1e6, dec: 1) + " M",
          opt: true,
          c: rgb("#c2185b"),
        ),
        (
          label: [US, rural, flat (not urban)],
          v: B.road_per_lane_km.fhwa_rural_flat_new / 1e6,
          lab: usd(B.road_per_lane_km.fhwa_rural_flat_new / 1e6, dec: 1) + " M",
        ),
      )),

      benchpanel([Freeway upkeep], [renewal + operations, C\$ thousands per lane-km per year], (
        (
          label: [Gardiner–DVP, 2024],
          v: B.road_upkeep_per_lane_km.gdvp / 1e3,
          lab: usd(B.road_upkeep_per_lane_km.gdvp / 1e3) + " k",
          c: gdc,
        ),
        (
          label: [401 (our estimate)],
          v: B.road_upkeep_per_lane_km.h401 / 1e3,
          lab: usd(B.road_upkeep_per_lane_km.h401 / 1e3) + " k",
          c: hwy,
        ),
        (
          label: [*Germany ×1.5 for urban (optimal)*],
          v: B.road_upkeep_per_lane_km.germany_urban / 1e3,
          lab: usd(B.road_upkeep_per_lane_km.germany_urban / 1e3) + " k",
          opt: true,
          c: rgb("#c2185b"),
        ),
        (
          label: [Germany, motorway average],
          v: B.road_upkeep_per_lane_km.germany_avg / 1e3,
          lab: usd(B.road_upkeep_per_lane_km.germany_avg / 1e3) + " k",
        ),
      )),
      block(width: 100%, inset: 8pt, radius: 4pt, fill: fantasy, stroke: 0.6pt + fantasy-edge)[
        #set text(font: "Fira Sans", size: 7.5pt)
        #set par(justify: false)
        *How to read these panels.* Each bar is a real, documented cost. The pink row in each panel
        is the unit cost the optimal scenario assumes for Toronto. For subway construction it is a
        typical cost for the cheapest countries, not the single cheapest project. For roads, the
        urban "normal cost" figure assumes the right-of-way is already owned, which it is for both
        corridors.
      ],
    )
  },
  caption: [Construction and operating costs per unit. Sources: U of T School of Cities (2025) for
    subway construction (2023 international dollars); Alon Levy (2024, 2026) for trains and
    operations; FHWA Conditions & Performance report (2014 US\$) for freeway construction; EU
    road-cost study (2008, German federal motorways) for upkeep.],
) <fig-bench>

== What a rider-year could cost

#figure(
  {
    charttitle([Total cost per rider-year: actual vs. optimal], [2026 \$ per rider-year (480 one-way
      trips), replacement-cost basis · pink rows = optimal scenario])
    let sc = 0.088pt
    let row(nm, c, comps, total, opt: false, note: none) = {
      let f = if opt { fantasy } else { none }
      (
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt), barlabel[#text(fill: c)[#nm]
          #if opt [#opt-tag]]),
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt))[#bar(
            (
              (v: comps.opex, fill: c-ops, name: "Operations", val: usd(comps.opex)),
              (v: comps.renewal, fill: c-renew, name: "Renewal", val: usd(comps.renewal)),
              (v: comps.amort, fill: c-amort, name: "Construction", val: usd(comps.amort)),
            ),
            sc,
            h: 18pt,
            above: false,
          )#h(4pt)#endlabel[#usd(total)]#if note != none [
            #text(font: "Fira Sans", size: 7.5pt, weight: "bold", fill: rgb("#c2185b"), note)]],
      )
    }
    set align(left)
    v(10pt)
    grid(
      columns: (92pt, 1fr),
      row-gutter: 0pt,
      column-gutter: 0pt,
      align: (right + horizon, left + horizon),
      ..row("Line 1", l1c, O.l1.actual_components_ry, O.l1.steps.actual),
      ..row("Line 1", l1c, O.l1.components_ry, O.l1.total_ry, opt: true, note: pctchg(
        O.l1.steps.actual,
        O.l1.total_ry,
      )),
      grid.cell(colspan: 2, v(8pt)),
      ..row("Line 2", ttc, O.l2.actual_components_ry, O.l2.steps.actual),
      ..row("Line 2", ttc, O.l2.components_ry, O.l2.total_ry, opt: true, note: pctchg(
        O.l2.steps.actual,
        O.l2.total_ry,
      )),
      grid.cell(colspan: 2, v(8pt)),
      ..row("401", hwy, O.h401.actual_components_ry, O.h401.steps.actual),
      ..row("401", hwy, O.h401.components_ry, O.h401.total_ry, opt: true, note: pctchg(
        O.h401.steps.actual,
        O.h401.total_ry,
      )),
      grid.cell(colspan: 2, v(8pt)),
      ..row("Gardiner–DVP", gdc, O.gdvp.actual_components_ry, O.gdvp.steps.actual),
      ..row("Gardiner–DVP", gdc, O.gdvp.components_ry, O.gdvp.total_ry, opt: true, note: pctchg(
        O.gdvp.steps.actual,
        O.gdvp.total_ry,
      )),
    )
  },
  caption: [Total cost per rider-year as it is (white) and under optimal conditions (pink), split
    into operations, renewal and construction (dark). Segments too narrow to label are listed in the
    waterfall below. Road figures are per car occupant. The subways' total cost per rider would
    still be roughly #fmt(calc.round(O.l2.total_ry / O.h401.total_ry))× the 401's, but less than
    half of what it is now.],
) <fig-opt-cost>

#figure(
  fantasy-box({
    charttitle([Where the savings come from], [each bar is 100% of today's cost (replacement basis);
      the dark part is what would remain under optimal conditions])
    let W = 250pt
    let wfnote(o, nms) = {
      let st = o.steps
      let ks = st.keys()
      let a = st.actual
      text(font: "Fira Sans", size: 7pt)[*from #usd(a)*, saved by: \
        #(
          range(1, ks.len())
            .map(i => nms.at(i - 1) + " " + pct((st.at(ks.at(i - 1)) - st.at(ks.at(i))) / a))
            .join(" · ")
        )]
    }
    let lever(v, a, c, nm) = (v: v / a, fill: c, name: nm, val: pct(v / a), tc: black)
    let wf(o, labels) = {
      let s = o.steps
      let a = s.actual
      let ks = s.keys()
      let parts = ((v: o.total_ry / a, fill: luma(60), name: "Remains", val: usd(o.total_ry)),)
      for i in range(1, ks.len()) {
        parts.push(lever(
          s.at(ks.at(i - 1)) - s.at(ks.at(i)),
          a,
          (rgb("#f8bbd0"), rgb("#f48fb1"), rgb("#ec407a"), rgb("#f06292").lighten(40%)).at(i - 1),
          labels.at(i - 1),
        ))
      }
      parts
    }
    set align(left)
    v(8pt)
    grid(
      columns: (92pt, auto, 1fr),
      row-gutter: 14pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      barlabel[#text(fill: l1c)[Line 1]],
      bar(
        wf(O.l1, ("Cheaper construction", "Cheaper trains", "Cheaper operations", "More riders")),
        W,
        h: 20pt,
        above: false,
      ),
      wfnote(O.l1, ("construction", "trains", "operations", "riders")),

      barlabel[#text(fill: ttc)[Line 2]],
      bar(
        wf(O.l2, ("Cheaper construction", "Cheaper trains", "Cheaper operations", "More riders")),
        W,
        h: 20pt,
        above: false,
      ),
      wfnote(O.l2, ("construction", "trains", "operations", "riders")),

      barlabel[#text(fill: hwy)[401]],
      bar(
        wf(O.h401, (
          "Cheaper construction",
          "Cheaper renewal",
          "Cheaper operations",
          "More people per car",
        )),
        W,
        h: 20pt,
        above: false,
      ),
      wfnote(O.h401, ("construction", "renewal", "operations", "people per car")),

      barlabel[#text(fill: gdc)[Gardiner–DVP]],
      bar(
        wf(O.gdvp, (
          "Cheaper construction",
          "Steady-state renewal",
          "Cheaper operations",
          "More people per car",
        )),
        W,
        h: 20pt,
        above: false,
      ),
      wfnote(O.gdvp, ("construction", "renewal", "operations", "people per car")),
    )
  }),
  caption: [The savings in @fig-opt-cost, split by lever. Levers are applied in order (construction,
    then trains or renewal, then operations, then usage), so each share depends slightly on the
    order.],
) <fig-opt-levers>

== Time and who pays

#figure(
  {
    charttitle([Rush-hour trip time: actual vs. optimal], [minutes per typical one-way trip, average
      of the a.m. and p.m. peaks · pink rows = optimal scenario])
    let sc = 13pt
    let avgp(t) = (t.am.ride + t.am.wait + t.pm.ride + t.pm.wait) / 2
    let row(nm, c, mins, hours, opt: false) = {
      let f = if opt { fantasy } else { none }
      (
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt), barlabel[#text(fill: c)[#nm]
          #if opt [#opt-tag]]),
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt))[#box(
            width: mins * sc,
            height: 12pt,
            fill: c,
            baseline: 25%,
          )#h(4pt)#endlabel[#fmt(mins, dec: 1) min] #text(
            font: "Fira Sans",
            size: 7pt,
            fill: luma(80),
          )[(#fmt(hours) h per rider-year)]],
      )
    }
    let actual-t(k) = (am: TM.at(k).am.typical, pm: TM.at(k).pm.typical)
    set align(left)
    v(4pt)
    grid(
      columns: (92pt, 1fr),
      row-gutter: 0pt,
      align: (right + horizon, left + horizon),
      ..row("Line 1", l1c, avgp(actual-t("l1")), TM.hours_ry.l1_rush),
      ..row("Line 1", l1c, avgp(O.l1.time), O.l1.hours_rush, opt: true),
      grid.cell(colspan: 2, v(5pt)),
      ..row("Line 2", ttc, avgp(actual-t("l2")), TM.hours_ry.l2_rush),
      ..row("Line 2", ttc, avgp(O.l2.time), O.l2.hours_rush, opt: true),
      grid.cell(colspan: 2, v(5pt)),
      ..row("401", hwy, avgp(actual-t("h401")), TM.hours_ry.h401_rush),
      ..row("401", hwy, avgp(O.h401.time), O.h401.hours_rush, opt: true),
      grid.cell(colspan: 2, v(5pt)),
      ..row("Gardiner–DVP", gdc, avgp(actual-t("gdvp")), TM.hours_ry.gdvp_rush),
      ..row("Gardiner–DVP", gdc, avgp(O.gdvp.time), O.gdvp.hours_rush, opt: true),
    )
  },
  caption: [Optimal: trains every 2 minutes all day and 10% faster (automatic train control, shorter
    station stops); roads priced so traffic flows freely at rush hour (401 at #O.opt_speed.h401
    km/h, Gardiner–DVP at #O.opt_speed.gdvp km/h), as the tolled 407 does today.],
) <fig-opt-time>

#figure(
  {
    charttitle([Share of the total cost paid directly by users], [fares (subways) or tolls (roads),
      % of total cost per rider-year, replacement basis · pink rows = optimal scenario])
    let W = 170pt
    let row(nm, c, share, note, opt: false) = {
      let f = if opt { fantasy } else { none }
      (
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt), barlabel[#text(fill: c)[#nm]
          #if opt [#opt-tag]]),
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt))[#box(
            width: calc.max(share, 0.005) * W,
            height: 12pt,
            fill: c,
            baseline: 25%,
          )#h(4pt)#endlabel[#pct(share)] #text(font: "Fira Sans", size: 7pt, fill: luma(80), note)],
      )
    }
    set align(left)
    v(4pt)
    grid(
      columns: (92pt, 1fr),
      row-gutter: 0pt,
      align: (right + horizon, left + horizon),
      ..row("Line 1", l1c, O.l1.fare_share_actual, [fares #usd(O.l1.fare_ry) of #usd(
          O.l1.steps.actual,
        )]),
      ..row(
        "Line 1",
        l1c,
        O.l1.fare_share_opt,
        [same fares, #usd(O.l1.fare_ry) of #usd(O.l1.total_ry)],
        opt: true,
      ),
      grid.cell(colspan: 2, v(5pt)),
      ..row("Line 2", ttc, O.l2.fare_share_actual, [fares #usd(O.l2.fare_ry) of #usd(
          O.l2.steps.actual,
        )]),
      ..row(
        "Line 2",
        ttc,
        O.l2.fare_share_opt,
        [same fares, #usd(O.l2.fare_ry) of #usd(O.l2.total_ry)],
        opt: true,
      ),
      grid.cell(colspan: 2, v(5pt)),
      ..row("401", hwy, 0, [no tolls (fuel taxes #usd(H.tax_ry.car_prov + H.tax_ry.car_fed) go to
        general revenue)]),
      ..row(
        "401",
        hwy,
        1,
        [toll of ≈#fmt(O.h401.toll_per_vkm * 100, dec: 1)¢ per vehicle-km covers everything],
        opt: true,
      ),
      grid.cell(colspan: 2, v(5pt)),
      ..row("Gardiner–DVP", gdc, 0, [no tolls (fuel taxes #usd(G.tax_ry.car_prov + G.tax_ry.car_fed)
        go to general revenue)]),
      ..row(
        "Gardiner–DVP",
        gdc,
        1,
        [toll of ≈#fmt(O.gdvp.toll_per_vkm * 100, dec: 1)¢ per vehicle-km covers everything],
        opt: true,
      ),
    )
  },
  caption: [With the same fares, cheaper construction and operations plus 25% more riders would
    double the share of a subway's full cost that riders pay. The road tolls are the ones needed to
    recover each road's optimal-scenario cost. For comparison, the privately run 407 ETR charges
    heavy trucks up to \$1.87 per km at peak (2023).],
) <fig-opt-pay>

== The fantasy assumptions

#fantasy-box[
  #set text(size: 9pt)
  #table(
    columns: (1.25fr, 1.2fr, 2.4fr, 0.35fr),
    align: (left, left, left, center),
    fill: (x, y) => if y == 0 { fantasy.darken(4%) } else { white.transparentize(40%) },
    table.header[Lever][Optimal value][Basis][Grade],
    [Subway construction],
    [#usd(O.best.subway_construction_per_km / 1e6) M per km],
    [Typical cost of mostly-tunnelled metros in the cheapest countries: Seoul's Shinbundang Line
      INT\$149 M/km, Helsinki's Länsimetro and Istanbul's M5 ≈INT\$130–150 M/km, Milan's automated
      M5 INT\$108 M/km (2023 international dollars, U of T School of Cities 2025). Rebuilding Line 1
      would cost #usd(O.l1.construction_M) M and Line 2 #usd(O.l2.construction_M) M, against our
      \$44 B and \$30 B],
    [#g("C")],

    [Subway trains],
    [#usd(O.best.train_per_m / 1e3) k per metre],
    [≈US\$100,000 per metre (2017 PPP) for European and Chinese metro trains (Levy 2024). Toronto's
      Line 2 order is ≈C\$300,000 per metre. Line 2's 55 trains would cost #usd(O.l2.trains_M) M,
      not \$2,274 M],
    [#g("C")],

    [Subway operations],
    [#usd(O.best.opex_per_car_km, dec: 2) per car-km],
    [London \$6.2, Berlin \$6–7, Paris ≈\$6 per car-km (2024 PPP US\$; Levy 2026). Same service as
      today],
    [#g("C")],

    [Subway ridership],
    [+#fmt((O.ridership_gain - 1) * 100)%],
    [*Pure assumption,* on top of 2019's ridership (the base case, @usage-year). Both lines have
      spare off-peak capacity (@fig-hourly)],
    [#g("D")],

    [Subway service],
    [every 2 min, 10% faster],
    [*Assumption.* Automatic train control (installed on Line 1, coming to Line 2) lets Line 1 run
      up to 28 trains an hour, about every 2 minutes; shorter station stops],
    [#g("D")],

    [Road construction],
    [#usd(O.best.road_construction_per_lane_km / 1e6, dec: 1) M per lane-km],
    [FHWA "normal cost" for adding a lane in a major urbanized area (US\$15.4 M per lane-mile,
      2014). Elevated Gardiner lanes counted twice. The 401 would cost #usd(
        O.h401.construction_M / 1000,
        dec: 1,
      ) B and the Gardiner–DVP #usd(O.gdvp.construction_M / 1000, dec: 1) B, against our \$9 B and
      \$8 B],
    [#g("C")],

    [Road renewal],
    [#usd(O.best.road_renewal_per_lane_km / 1e3) k per lane-km per year],
    [German federal motorways' "investive maintenance" (€83,826 per km, 2005) per lane, ×1.5 for
      urban. Assumes renewal is kept on schedule, with no catch-up like the Gardiner rebuild],
    [#g("C")],

    [Road operations],
    [#usd(O.best.road_om_per_lane_km / 1e3) k per lane-km per year],
    [German federal motorways' routine maintenance and operation (€39,383 per km, 2005) per lane,
      ×1.5 for urban],
    [#g("C")],

    [Road usage],
    [10% fewer cars; 1.4 people per car],
    [*Assumption.* Congestion pricing diverts ≈10% of traffic (the City's 2015 model found 9–12% for
      a \$3 toll); carpooling raises occupancy from 1.15 to 1.4],
    [#g("D")],

    [Road speed],
    [#O.opt_speed.h401 / #O.opt_speed.gdvp km/h at rush hour],
    [*Assumption.* Priced to free flow, as on the 407 ETR],
    [#g("D")],
  )
]

*Why this is a fantasy.* The cheap examples are real, but they come with conditions Toronto does not
currently meet. The low-cost metro builders have in-house engineering staff, standardized shallow
stations, design-bid-build contracts with itemized prices, and fast approvals (Transit Costs
Project; U of T School of Cities). The cheap road upkeep assumes maintenance is never deferred.
Congestion pricing needs provincial permission that was refused in 2017. Not every lever is out of
reach, though. Line 1 already has automatic train control, Line 2 is getting it, and the 407 shows
that priced roads flow freely.

Even under optimal conditions, the total cost per rider-year stays far higher for the subways (#usd(
  O.l1.total_ry,
) and #usd(O.l2.total_ry)) than for the roads (#usd(O.h401.total_ry) and #usd(O.gdvp.total_ry)),
because the roads' vehicles and drivers are still paid for privately. The gap per rider narrows from
about #fmt(calc.round(O.l2.steps.actual / O.h401.steps.actual))× to #fmt(calc.round(
  O.l2.total_ry / O.h401.total_ry,
))× for Line 2 against the 401.

= How good are our estimates? Back-testing <backtest>

Most of the numbers in this document graded #g("B"), #g("C") or #g("D") come from an estimating
rule: split a systemwide cost by vehicle-km, assume 1.15 people per car, price a road at so much per
lane-km, and so on. To see how far such rules can be trusted, we ran *each rule on cases where the
answer is published* and compared. The cases come from Toronto and the rest of Canada where
possible. Where Toronto has no published answer, they come from other cities: 2024 data from US
transit agencies (National Transit Database) and US highways (FHWA), German, Austrian and Swiss
motorway accounts, and a 258-project world sample of cost overruns.

#block(breakable: false, callout([How to read the tests], color: luma(70))[
  Each test case gives a ratio: *what our rule predicts ÷ the published value*. A ratio of 1 is a
  perfect hit; 2 means we would have doubled the true value; 0.5 means we would have halved it. A
  test's *typical miss* is the root-mean-square of the log-ratios ("sigma"). It works like a
  percentage error, so ±25% means our rule usually lands within about a quarter of the truth. The
  tests are then *pooled by grade*: each grade's typical miss is the average over the tests of that
  grade, with each test weighted equally. Inputs with a test of their own use that test's miss; the
  others use their grade's.
])

#let lnr(r) = calc.ln(r)
#let xpos(r, lo, hi, W) = (
  (calc.ln(calc.max(lo, calc.min(hi, r))) - calc.ln(lo)) / (calc.ln(hi) - calc.ln(lo)) * W
)
#let miss(s) = if s < 0.405 { "±" + fmt((calc.exp(s) - 1) * 100) + "%" } else {
  "×/÷ " + fmt(calc.exp(s), dec: 1)
}
#let where-fill = (toronto: rgb("#202020"), canada: rgb("#6b6b6b"), other: white)
#let dot(c) = circle(radius: 2.3pt, fill: where-fill.at(c.where), stroke: 0.7pt + rgb("#202020"))

#figure(
  {
    let W = 205pt
    let lo = 0.125
    let hi = 8.0
    charttitle([Our estimating rules tested against published values], [Each dot is one case: our
      rule's prediction ÷ the published value (log scale) · shaded band = the test's typical miss])
    set align(left)
    set text(font: "Fira Sans", size: 7pt)
    let ticks = (
      (0.125, "÷8"),
      (0.25, "÷4"),
      (0.5, "÷2"),
      (1, "right"),
      (2, "×2"),
      (4, "×4"),
      (8, "×8"),
    )
    let axis = box(width: W, height: 10pt, {
      for (r, t) in ticks {
        place(left + bottom, dx: xpos(r, lo, hi, W) - 10pt, box(width: 20pt, align(center, text(
          6.5pt,
          fill: luma(80),
          t,
        ))))
      }
    })
    let plotrow(cases, s, gr) = box(width: W, height: 11pt, {
      // band
      let a = xpos(calc.exp(-s), lo, hi, W)
      let b = xpos(calc.exp(s), lo, hi, W)
      place(left + horizon, dx: a, rect(
        width: b - a,
        height: 9pt,
        fill: grade-colors.at(gr).lighten(78%),
        stroke: none,
      ))
      for (r, _) in ticks {
        place(left + top, dx: xpos(r, lo, hi, W), line(length: 11pt, angle: 90deg, stroke: (
          paint: luma(if r == 1 { 60 } else { 200 }),
          thickness: if r == 1 { 0.7pt } else { 0.3pt },
        )))
      }
      for c in cases { place(left + horizon, dx: xpos(c.ratio, lo, hi, W) - 2.3pt, dot(c)) }
    })
    let rows = ()
    for gr in ("A", "B", "C", "D") {
      for t in BT.tests.filter(t => t.grade == gr) {
        rows.push((
          [#g(gr) #h(2pt) #t.title#if t.key == "overrun" [ #super[†]]],
          plotrow(t.cases, t.sigma, gr),
          text(weight: "semibold", miss(t.sigma)),
        ))
      }
    }
    grid(
      columns: (148pt, W, 40pt),
      row-gutter: 3.2pt,
      column-gutter: 5pt,
      align: (right + horizon, left + horizon, left + horizon),
      [], axis, text(6.5pt, fill: luma(80))[typical miss],
      ..rows.flatten(),
      [], axis, [],
    )
    v(4pt)
    align(center)[
      #box(baseline: 1pt, circle(radius: 2.3pt, fill: where-fill.toronto, stroke: 0.7pt + black))
      Toronto #h(8pt) #box(baseline: 1pt, circle(
        radius: 2.3pt,
        fill: where-fill.canada,
        stroke: 0.7pt + black,
      )) elsewhere in Canada #h(8pt) #box(baseline: 1pt, circle(
        radius: 2.3pt,
        fill: white,
        stroke: 0.7pt + black,
      )) other countries (mostly US) #h(8pt) † forecasting test, not pooled
    ]
  },
  caption: [Back-tests of every estimating rule we could test (#BT.tests.map(t => t.n).sum() cases).
    Dots left of "right" mean our rule would have *underestimated*, dots to the right that it would
    have *overestimated*. Points beyond ÷8 or ×8 are drawn at the edge. The cases are listed in
    @bt-cases.],
) <fig-backtest>

#figure(
  {
    let W = 230pt
    let lo = 0.125
    let hi = 8.0
    charttitle([Error bars by grade, from the tests], [80% range around an estimate of that grade
      (×/÷ e#super[1.28 σ]), log scale])
    set align(left)
    set text(font: "Fira Sans", size: 7.5pt)
    let ticks = (
      (0.125, "÷8"),
      (0.25, "÷4"),
      (0.5, "÷2"),
      (1, "estimate"),
      (2, "×2"),
      (4, "×4"),
      (8, "×8"),
    )
    grid(
      columns: (120pt, W, 92pt),
      row-gutter: 6pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      [],
      box(width: W, height: 9pt, {
        for (r, t) in ticks {
          place(left + bottom, dx: xpos(r, lo, hi, W) - 14pt, box(width: 28pt, align(center, text(
            6.5pt,
            fill: luma(80),
            t,
          ))))
        }
      }),
      [],
      ..("A", "B", "C", "D")
        .map(gr => {
          let s = BT.pool.at(gr)
          let f = calc.exp(1.28 * s)
          (
            [#g(gr) #h(2pt) #grade-names.at(gr)],
            box(width: W, height: 14pt, {
              for (r, _) in ticks {
                place(left + top, dx: xpos(r, lo, hi, W), line(length: 14pt, angle: 90deg, stroke: (
                  paint: luma(if r == 1 { 60 } else { 205 }),
                  thickness: if r == 1 { 0.8pt } else { 0.3pt },
                )))
              }
              let a = xpos(1 / f, lo, hi, W)
              let b = xpos(f, lo, hi, W)
              place(left + horizon, dx: a, rect(
                width: b - a,
                height: 10pt,
                fill: grade-colors.at(gr),
                radius: 2pt,
              ))
            }),
            [typical miss *#miss(s)* \ 80% range ÷#fmt(f, dec: 1) to ×#fmt(f, dec: 1)],
          )
        })
        .flatten(),
    )
  },
  caption: [Pooled typical miss for each transparency grade. #g("A") items have a floor of ±10% and
    are tested against budget execution: the TTC spent #fmt(
      1 / BT.tests.find(t => t.key == "budget").bias * 100,
    )% of its 2023 base capital budget. The pooled #g("C") value is pulled up by one very poor rule
    (road upkeep per lane-km); without it, #g("C") rules miss by #miss(BT.pool_c_ex_om).],
) <fig-grade-bars>

== What the tests show

#let bias-text(b) = if b > 1.05 { "too high: ours ≈ " + fmt(b, dec: 2) + "× the truth" } else if (
  b < 0.95
) { "too low: truth ≈ " + fmt(1 / b, dec: 2) + "× ours" } else { "no clear bias" }

#table(
  columns: (0.35fr, 1.5fr, 2.3fr, 0.75fr, 1.35fr, 1.5fr),
  align: (center, left, left, center, left, left),
  table.header[Grade][Test][Rule tested][Typical miss][Our rule was…][Used for],
  ..BT
    .tests
    .map(t => (
      g(t.grade),
      [#t.title (#t.n)],
      [#t.method],
      [*#miss(t.sigma)*],
      [#bias-text(t.bias)],
      [#t.used_for],
    ))
    .flatten(),
)

*Rules that test well.* Car occupancy (#miss(tk("occupancy").sigma)), the weekday-to-average-day
traffic factor (#miss(tk("weekday").sigma)) and fuel use (#miss(tk("fuel").sigma)) are close to
measured values in Toronto and the US. Splitting an agency's operating cost between subway and bus
by vehicle-km, the rule behind our 36% subway share, misses by #miss(tk("mode_share").sigma) across
eight US agencies. That is wider than the ±4 points used in the stress test, so the subway lines'
error bars now carry it. Splitting fares by boardings misses by #miss(tk("fare_split").sigma). That
rule fails mainly where rail fares are higher than bus fares, which is not the case with the TTC's
flat fare.

*Road travel times* are tested only on the Gardiner, and against Geotab's 2024 times, so the miss
mixes measurement error with eight years of change (the Gardiner was slower in 2024 at midday and
faster at the p.m. peak). The 401's times come from MTO's GPS sample, a different source, so the
test borrowed for them is a weaker check.

*Rules that test badly.* Pricing road operations and maintenance per lane-km from MTO's provincewide
average misses by #miss(tk("om_rule").sigma). The City's own figures are #fmt(
  1 / tk("om_rule").cases.at(0).ratio,
  dec: 1,
)× our rule for the elevated Gardiner but only #fmt(1 / tk("om_rule").cases.at(1).ratio, dec: 2)× of
it for the DVP. Inferring a road's unpublished construction cost from other 1950s–60s Toronto
expressways misses by #miss(tk("hist_road").sigma): the elevated Gardiner cost ≈9× per lane-km what
the 1956 bypass did. Replacement costs scatter by #miss(tk("repl_sub").sigma) (subways) and #miss(
  tk("repl_road").sigma,
) (roads) around comparable projects. These are the weakest links, and they sit mostly in the road
estimates.

*Forecasts drift upward.* Toronto's recent rail projects grew #(
  tk("overrun").cases.map(c => c.note.split(" ").at(0)).join(", ")
) in real terms between early estimate and later figure. The world sample of 258 projects shows the
same direction: rail +#BT.flyvbjerg.rail.at(0)% on average, roads +#BT.flyvbjerg.roads.at(0)%. Our
replacement costs are built from today's estimates, so they are more likely to be low than high.

== What the tests suggest about our central values <bt-findings>

#let h401cal = BT.xcheck.h401_window / tk("trip_len_road").bias

These are *not* applied to the figures in this document; they show which way the evidence leans:

- *Subway share of TTC operating cost:* the vehicle-km rule overstated the subway's share by #fmt(
    (BT.hints.subway_share_bias - 1) * 100,
  )% on average in US agencies, which would put the TTC's share near #pct(
    BT.hints.subway_share_if_corrected,
  ) rather than 36%. This is a small effect.
- *Line 1's trains:* pricing the fleet from the 2010 funding announcement gives #fmt(
    BT.hints.fleet_bias,
    dec: 2,
  )× the Toronto Rocket contract values. Part of the gap is the TTC's own project costs, which
  contracts exclude, so our Line 1 train figure is probably 10–40% high.
- *Car occupancy* fell to 1.08–1.09 on GTHA expressways in 2022 (1.15–1.16 in 2016). Our usage
  figures are pre-pandemic (@usage-year), so we keep 1.15; at 2022's rate every road figure per
  rider-year would be about 6% higher.
- *Trip lengths:* on single-line US subways the average trip is #fmt(
    BT.hints.trip_ratio_us,
    dec: 2,
  )× the line's length. On that basis Line 1's trips would average ≈#fmt(BT.hints.trip_implied.l1)
  km and Line 2's ≈#fmt(BT.hints.trip_implied.l2) km, longer than our #L1.trip_km and #L.trip_km km.
  This changes only the per-passenger-km and CO#sub[2]-per-km figures, not the cost per trip. For
  the roads, the 407 gives our rule. Its trips average #fmt(BT.xcheck.trip_407, dec: 1) km, and
  trips like that would drive ≈#fmt(BT.xcheck.h401_window, dec: 1) km inside a 27-km stretch,
  consistent with our 12 km for the 401. The DVP is the one Toronto expressway whose trips can be
  measured: the City has counted almost all of its ramps (#RMP.n_counted counted, #RMP.n_imputed
  imputed; 2005–2011). Its #fmt(RMP.entries_weekday / 1000) k entries a weekday and #fmt(
    RMP.two_way_avg_volume / 1000,
  ) k average traffic give an average trip of #fmt(RMP.trip_km, dec: 1) km (80%: #fmt(
    RMP.p10,
    dec: 1,
  )–#fmt(RMP.p90, dec: 1)) on its #RMP.length_km km, where the 407 rule predicts #fmt(
    tk("trip_len_road").cases.at(0).est,
    dec: 1,
  ) km. If the rule is as far off on the 401, its trips average ≈#fmt(h401cal, dec: 1) km, and it
  carries #fmt((H.trip_km / h401cal - 1) * 100)% more trips than we count, each #fmt(
    (1 - h401cal / H.trip_km) * 100,
  )% cheaper. This one test now sets the roads' trip-length error. One case cannot pin down a
  spread: the error could be larger on a road unlike the DVP. The measured range lies mostly above
  6.9 km because the only other count of the DVP's own traffic (1997, ≈69,000–70,000 a weekday each
  way) is higher than the City's 2015 figure used here.
- *Subway electricity:* US heavy-rail systems use #fmt(
    calc.min(..tk("kwh").cases.map(c => c.act)),
    dec: 1,
  )–#fmt(calc.max(..tk("kwh").cases.map(c => c.act)), dec: 1) kWh per car-km (New York #fmt(
    tk("kwh").cases.find(c => c.label.starts-with("New York (MTA")).act,
    dec: 1,
  )). Our 3.0 kWh is at the low end, so the bottom-up subway CO#sub[2] figure may be low.
- *DVP maintenance:* the City's 2015 tolling study put it at ≈\$#fmt(
    BT.hints.dvp_om_city_2024,
    dec: 1,
  ) M a year in 2026 dollars, against our rule's \$#fmt(BT.hints.dvp_om_rule_M, dec: 1) M. The City
  figure probably leaves out winter work; either way the difference is under #usd(
    (BT.hints.dvp_om_rule_M - BT.hints.dvp_om_city_2024) * 1e6 * G.k,
  ) per rider-year.

== Error bars on the totals <bt-totals>

Putting each input's tested error into the model at once gives a likely range for every total. This
is a Monte Carlo simulation: #fmt(BT.N) runs, each input drawn from a log-normal error centred on
our estimate, inputs independent.

#let mcrow(lab, c, x, lo, hi, W) = (
  barlabel[#text(fill: c)[#lab]],
  box(width: W, height: 13pt, {
    let a5 = xpos(x.p05, lo, hi, W)
    let b5 = xpos(x.p95, lo, hi, W)
    let a = xpos(x.p10, lo, hi, W)
    let b = xpos(x.p90, lo, hi, W)
    place(left + horizon, dx: a5, line(length: b5 - a5, stroke: 0.8pt + c.lighten(30%)))
    place(left + horizon, dx: a, rect(
      width: b - a,
      height: 8pt,
      fill: c.lighten(55%),
      stroke: 0.5pt + c,
      radius: 1.5pt,
    ))
    place(left + horizon, dx: xpos(x.central, lo, hi, W) - 2.6pt, circle(
      radius: 2.6pt,
      fill: c,
      stroke: 0.6pt + white,
    ))
  }),
  text(font: "Fira Sans", size: 7pt)[*#usd(x.central)* (#usd10(x.p10)–#usd10(x.p90))],
)
#figure(
  {
    let W = 215pt
    let lo = 30.0
    let hi = 10000.0
    charttitle([Total cost per rider-year with back-tested error bars], [2026 \$, log scale · dot =
      our estimate · box = 80% range · line = 90% range · per trip = ÷ #RY (top axis)])
    set align(left)
    set text(font: "Fira Sans", size: 7pt)
    let ticks = (30, 100, 300, 1000, 3000, 10000)
    let axis(top) = box(width: W, height: 9pt, {
      for t in ticks {
        place(left + bottom, dx: xpos(t, lo, hi, W) - 16pt, box(width: 32pt, align(center, text(
          6.5pt,
          fill: luma(80),
          if top { usd(t / RY, dec: if t < 300 { 2 } else { 1 }) + "/trip" } else { usd(t) },
        ))))
      }
    })
    grid(
      columns: (112pt, W, 100pt),
      row-gutter: 4pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      [], axis(true), [],
      ..mcrow([Line 1, as built], l1c, MC.l1.hist, lo, hi, W),
      ..mcrow([Line 1, rebuild today], l1c, MC.l1.repl, lo, hi, W),
      ..mcrow([Line 1, net public, as built], l1c, MC.l1.net_hist, lo, hi, W),
      ..mcrow([Line 2, as built], ttc, MC.l2.hist, lo, hi, W),
      ..mcrow([Line 2, rebuild today], ttc, MC.l2.repl, lo, hi, W),
      ..mcrow([Line 2, net public, as built], ttc, MC.l2.net_hist, lo, hi, W),
      ..mcrow([401, as built], hwy, MC.h401.hist, lo, hi, W),
      ..mcrow([401, rebuild today], hwy, MC.h401.repl, lo, hi, W),
      ..mcrow([Gardiner–DVP, as built], gdc, MC.gdvp.hist, lo, hi, W),
      ..mcrow([Gardiner–DVP, rebuild today], gdc, MC.gdvp.repl, lo, hi, W),
      [], axis(false), [],
    )
  },
  caption: [Likely ranges of each corridor's cost. The roads' net public cost equals their total.
    The ranges are lopsided upward because errors multiply: a rule that can miss by ×/÷ 3 adds more
    when it is too low than it removes when it is too high. That is also why the 401's median (#usd(
      MC.h401.hist.p50,
    )) is above our estimate (#usd(MC.h401.hist.central)).],
) <fig-mc>

*Use and footprint.* The same input errors give the ranges in @fig-glance. What is counted is
narrow; what needs a trip length is wide. The subways count boardings, so their trips are tight
(Line 1 #fmt(MC.usage.l1.trips_M.p10)–#fmt(MC.usage.l1.trips_M.p90) M), but their passenger-km need
a trip length. The roads are the other way around. Traffic counts × occupancy give their
passenger-km directly (401: #fmt(MC.usage.h401.pkm_B.p10, dec: 2)–#fmt(
  MC.usage.h401.pkm_B.p90,
  dec: 2,
) B), and their car CO#sub[2] needs only fuel use on top (#sci(MC.usage.h401.co2_t.p10 * 1000)–#sci(
  MC.usage.h401.co2_t.p90 * 1000,
) kg). Their trips are passenger-km ÷ the average trip, which no count or speed reading gives: a
count or a speed at a point says how many vehicles pass, not how far each one goes. The DVP's ramp
counts do (@bt-findings), and with that test the 401's #fmt(H.car_trips_M) M trips range over #fmt(
  MC.usage.h401.trips_M.p10,
)–#fmt(MC.usage.h401.trips_M.p90) M. Anything per rider-year inherits that range.

*What survives the error bars.* Line 2 costs more per trip than the 401 in #fmt(
  MC.p_l2_gt_h401_hist * 100,
  dec: 1,
)% of runs. The ratio is #fmt(MC.ratios.l2_h401_hist.p10)–#fmt(MC.ratios.l2_h401_hist.p90)× (80%
range; our estimate #fmt(MC.ratios.l2_h401_hist.central)×). Counting only public money, it is #fmt(
  MC.ratios.l2_h401_net.p10,
)–#fmt(MC.ratios.l2_h401_net.p90)× (#fmt(MC.ratios.l2_h401_net.central)×). The Gardiner–DVP costs
more per trip than the 401 in #fmt(MC.p_gdvp_gt_h401_hist * 100)% of runs. What does *not* survive
is any precise multiple: "the subway costs #fmt(MC.ratios.l2_h401_hist.central)× the 401" should be
read as "roughly #fmt(MC.ratios.l2_h401_hist.p10) to #fmt(
  calc.round(MC.ratios.l2_h401_hist.p90 / 5) * 5,
) times".

*Limits of this check.* The tests compare our rules with similar cases, not with the very item
estimated, and most tests have only a handful of cases. Errors are assumed independent; in reality
the 401's replacement cost and its historical widening cost would likely err together, which would
widen its range further. The simulation does not move our central estimates to correct the biases
listed above. And it cannot test the costs left out of every corridor (@excluded).

== All test cases <bt-cases>

#{
  set text(size: 7.6pt)
  table(
    columns: (2.6fr, 2.2fr, 0.5fr),
    align: (left, left, right),
    inset: (x: 5pt, y: 2.6pt),
    table.header[Case][Published value / note][Ratio],
    ..BT
      .tests
      .map(t => (
        (table.cell(colspan: 3, fill: luma(242))[#g(t.grade) #h(2pt) *#t.title* — #t.method],)
          + t
            .cases
            .map(c => ([#c.label#if c.where == "other" [ °]], [#c.note], [#fmt(c.ratio, dec: 2)]))
            .flatten()
      ))
      .flatten(),
  )
}
#text(size: 8pt, fill: luma(80))[° outside Canada. Ratio = our rule's prediction ÷ the published
  value. Data files: `sources/backtest/`; calculation: `data-analysis/backtest.py`.]

= How much of each total is published <transparency>

#figure(
  {
    let W = 300pt
    charttitle([How much of each corridor's total cost rests on published data], [Share of the
      corridor's total annual cost (historical basis), not per rider-year])
    let g1 = d.grades_M.l1
    let gl = d.grades_M.l2
    let gh = d.grades_M.h401
    let gg = d.grades_M.gdvp
    let tg2 = gg.A + gg.B + gg.C + gg.D
    let t1 = g1.A + g1.B + g1.C + g1.D
    let tl = gl.A + gl.B + gl.C + gl.D
    let th = gh.A + gh.B + gh.C + gh.D
    let parts(gr, t) = ("A", "B", "C", "D")
      .filter(k => gr.at(k) > 0)
      .map(k => (
        v: gr.at(k) / t,
        fill: grade-colors.at(k),
        name: if gr.at(k) / t > 0.2 { k + ": " + grade-names.at(k) } else { k },
        val: pct(gr.at(k) / t),
      ))
    set align(left)
    v(4pt)
    grid(
      columns: (78pt, auto),
      row-gutter: 10pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#text(fill: l1c)[Line 1]], bar(parts(g1, t1), W),
      barlabel[#text(fill: ttc)[Line 2]], bar(parts(gl, tl), W),
      barlabel[#text(fill: hwy)[401]], bar(parts(gh, th), W),
      barlabel[#text(fill: gdc)[Gardiner–DVP]], bar(parts(gg, tg2), W),
    )
    v(2pt)
    align(center, text(font: "Fira Sans", size: 7.5pt)[#g("A") #grade-names.A #h(6pt) #g("B")
      #grade-names.B #h(6pt) #g("C") #grade-names.C #h(6pt) #g("D") #grade-names.D])
  },
  caption: [Share of each corridor's historical-basis annual cost, by the grade of its
    least-transparent input. For the subway lines, only original construction, Line 2's new trains
    and Line 1's signalling are line-specific published costs; Line 1's trains are priced from one
    published order. For the 401, no cost component is published for the segment. For the
    Gardiner–DVP, the City's published capital plan covers the largest cost.],
) <fig-grades>

#table(
  columns: (1.15fr, 0.32fr, 0.32fr, 0.36fr, 0.42fr, 3fr),
  align: (left, center, center, center, center, left),
  table.header[Item][#text(fill: l1c)[L1]][#text(fill: ttc)[L2]][#text(fill: hwy)[401]][#text(
    fill: gdc,
  )[G–D]][Why],
  [Usage counts],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [Weekday boardings by line (TTC); traffic by segment (MTO, 2–5 years late; City counts)],

  [Trip length / occupancy],
  [#g("D")],
  [#g("D")],
  [#g("D")],
  [#g("C")],
  [No one publishes passenger-km by line or origin–destination data by road segment. The City's ramp
    counts give the DVP's average trip (@bt-findings), but not the Gardiner's or the corridor's],

  [Original construction cost],
  [#g("A")],
  [#g("B")],
  [#g("D")],
  [#g("B")],
  [Subway sections and both City expressways are on record (the 1966 subway project is split by
    length). The 401's 1960s widening cost is in no public source we found],

  [Replacement cost],
  [#g("C")],
  [#g("C")],
  [#g("D")],
  [#g("D")],
  [Comparable subway projects publish budgets. MTO publishes no unit costs and has not released a
    cost for Highway 413 (outside estimates \$6–10 B+); no rebuild estimate exists for the
    Gardiner–DVP as a whole],

  [Renewal],
  [#g("B")],
  [#g("C")],
  [#g("C")],
  [#g("A")],
  [The City's capital plan lists the Gardiner–DVP total (\$1,888 M over 10 years). The TTC's plan is
    by portfolio, not line (Line 1's signalling is itemized). MTO has only individual tenders],

  [Operations / maintenance],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [The TTC reports systemwide costs only; MTO a provincewide total only; the City's expressway
    maintenance figures are dated (2011) and scattered],

  [User payments],
  [#g("B")],
  [#g("B")],
  [#g("C")],
  [#g("C")],
  [Fare revenue is published systemwide; road users' fuel taxes have to be inferred. Neither road is
    tolled],

  [Funding sources],
  [#g("A")],
  [#g("A")],
  [#g("B")],
  [#g("A")],
  [TTC tables list every capital funding source by year; the City and Province published the
    Gardiner–DVP transfer amounts; the 401's funder is clear but its revenue sources are
    untraceable],
)

*Reading the scorecard.* The City is the most open about its expressways, and the TTC about its
agency-wide money; MTO is the least open. The TTC publishes more financial detail than MTO, but only
for the agency as a whole. Anyone who wants a cost for one subway line has to allocate it, as this
document does. MTO's spending is visible as provincewide program totals and individual tender
notices, and nothing more. No segment-level 401 cost can be checked against an official figure. The
401's low cost per rider is real, but it is the least verifiable result here.

= Costs excluded from all four <excluded>

#table(
  columns: (1.4fr, 2.2fr, 2.2fr),
  align: (left, left, left),
  table.header[Cost][#text(fill: l1c)[Line 1] and #text(fill: ttc)[Line 2]][#text(fill: hwy)[401]
    and #text(fill: gdc)[Gardiner–DVP]],
  [Land (opportunity cost)],
  [Mostly under city streets: #fmt(L1.land_km2, dec: 2) km² (Line 1) and #fmt(L.land_km2, dec: 2)
    km² (Line 2) at the surface (@glance-methods). The main holdings are the yards (Wilson,
    Davisville, Greenwood, Keele) and Line 1's open sections in the Allen Road median. The Prince
    Edward Viaduct's lower deck (1918) is excluded. The City land under the TTC's commuter lots
    (≈#usd(L.parking.lots_land_M, dec: 1) M a year) is left out too: ≈#usd(L.parking.land_ry) per
    rider-year],
  [A strip #fmt(H.land_km2_per_km * 1000) m wide on average with its interchanges, #fmt(
      H.land_km2,
      dec: 1,
    ) km² in total (@glance-methods). At Toronto land values of \$0.5–2 B per km², that is #usd(
      H.land_km2 * 0.5e9 / 1e9,
      dec: 1,
    )–#usd(H.land_km2 * 2e9 / 1e9, dec: 1) B, or #usd(H.land_km2 * 0.5e9 * 0.03 / 1e6)–#usd(
      H.land_km2 * 2e9 * 0.03 / 1e6,
    ) M a year at a 3% real return. This could exceed every other 401 cost combined, and it appears
    in no budget. The Gardiner–DVP's ≈#fmt(G.land_ha / 100, dec: 1) km² include waterfront and
    ravine land of similar or higher value. The land under destination parking is left out too:
    ≈#usd10(H.parking.land_ry) (401) and ≈#usd10(G.parking.land_ry) (Gardiner–DVP) per rider-year at
    VTPI's land values],

  [Parking at the home end],
  [Only for riders who own a car anyway; not caused by the subway trip],
  [The driveway, garage or street space where the car sleeps: roughly \$1,000–3,000 a year per car
    at the VTPI rates above. Excluded because most households keep it whether or not they commute by
    car],

  [Policing / emergency],
  [TTC Special Constables are in the operating budget],
  [OPP on the 401 and Toronto Police on the Gardiner–DVP (moving to the OPP after the upload), fire
    and EMS response: not quantified],

  [Collisions], [Very low], [Material: injuries, property damage, insurance],
  [Emissions, noise, air quality],
  [≈#sci(L1.co2_t * 1000, exp: co2e) kg (Line 1) and ≈#sci(L.co2_t * 1000, exp: co2e) kg (Line 2)
    CO#sub[2]e/yr (@fig-glance); not given a dollar value],
  [≈#sci((H.co2_cars_t + H.co2_trucks_t) * 1000, exp: co2e) kg (401) and ≈#sci(
      (G.co2_cars_t + G.co2_trucks_t) * 1000,
      exp: co2e,
    ) kg (Gardiner–DVP) CO#sub[2]e/yr including trucks; not given a dollar value. The federal fuel
    charge priced part of this until April 2025],

  [Travel time], [Not costed], [Not costed (congestion is severe)],
)

= Key assumptions to stress-test

#table(
  columns: (2fr, 1.2fr, 2.4fr),
  align: (left, center, left),
  table.header[Assumption][Central (range)][Effect on rider-year cost],
  [Subway share of TTC conventional operating cost],
  [36% (32–40%)],
  [±#usd(L1.sens.subway_share) for Line 1; ±#usd(L.sens.subway_share) for Line 2],

  [Each line's share of subway operating cost],
  [L1 56%, L2 37% (±4 points)],
  [±#usd(L1.sens.line_share) for Line 1; ±#usd(L.sens.line_share) for Line 2],

  [Renewal],
  [L1 \$#fmt(L1.annual_M.renewal) M, L2 \$#fmt(L.annual_M.renewal) M (−25% / +22%)],
  [#pm(L1.sens.renewal_lo, L1.sens.renewal_hi) for Line 1; #pm(L.sens.renewal_lo, L.sens.renewal_hi)
    for Line 2],

  [Replacement cost],
  [L1 #usd(D(44), dec: 1) B, L2 #usd(D(30), dec: 1) B (±⅓)],
  [±#usd(L1.sens.repl) for Line 1; ±#usd(L.sens.repl) for Line 2 (replacement basis)],

  [401 original construction],
  [\$#fmt(H.hist_cost_M / 1000, dec: 2) B (#fmt(D(1.65), dec: 2)–#fmt(D(3.15), dec: 2))],
  [#pm(S.h_orig_lo, S.h_orig_hi) for the 401],

  [401 replacement cost],
  [#usd(D(9), dec: 1) B (#fmt(D(5), dec: 1)–#fmt(D(15), dec: 1))],
  [#pm(S.h_repl_lo, S.h_repl_hi) for the 401 (replacement basis)],

  [401 rehabilitation + maintenance],
  [\$#fmt(H.annual_M.rehab + H.annual_M.om) M (#fmt(D(53))–#fmt(D(130)))],
  [#pm(S.h_rehab_om_lo, S.h_rehab_om_hi) for the 401],

  [401 average trip on the segment],
  [12 km (8–18); the DVP test points to the lower half (@bt-findings)],
  [Rider-year scales with distance: #usd(S.h_trip.at(0)) – #usd(S.h_trip.at(1))],

  [Car occupancy; traffic volume],
  [1.15; 400k/day],
  [≈±10% each for the 401, on both costs and taxes],

  [Gardiner–DVP renewal],
  [\$#fmt(G.annual_M.rehab) M (−40% / +20%)],
  [#pm(G.sens.renewal_lo, G.sens.renewal_hi) for the Gardiner–DVP. The low end is what renewal might
    settle to after the Gardiner rebuild],

  [Gardiner–DVP operations and maintenance],
  [\$#fmt(G.annual_M.om) M (−40% / +60%)],
  [#pm(G.sens.om_lo, G.sens.om_hi) for the Gardiner–DVP],

  [Gardiner–DVP replacement cost],
  [#usd(D(8), dec: 1) B (#fmt(D(5), dec: 1)–#fmt(D(12), dec: 1))],
  [#pm(G.sens.repl_lo, G.sens.repl_hi) for the Gardiner–DVP (replacement basis)],

  [Gardiner–DVP average trip],
  [10 km (6–15)],
  [Rider-year scales with distance: #usd(G.sens.trip.at(0)) – #usd(G.sens.trip.at(1))],
)

These ranges move one assumption at a time and then push them all one way together. The back-tested
likely ranges (@fig-mc) are wider for the roads, because they also allow for the size of error our
estimating rules showed on published cases.

Even with every assumption pushed against them, the subway lines' total cost per rider-year stays
above ≈#usd10(calc.min(L1.sens.range_hist.at(0), L.sens.range_hist.at(0))). The 401's stays below
≈#usd10(S.h_worst), and that requires the replacement basis, 18 km trips and low occupancy together.
The Gardiner–DVP's range is #usd(G.sens.range_hist.at(0))–#usd(G.sens.range_hist.at(1)) per
rider-year on the historical basis (#usd(G.sens.trip.at(0))–#usd(G.sens.trip.at(1)) if its trip
length varies): always well below the subways, and above the 401's central #usd(H.ry.total_hist).

= Sources

This report is licensed under #link("https://creativecommons.org/licenses/by-sa/4.0/")[CC BY-SA
  4.0]\; its source, model and data are at #link(REPO)[github.com/siefkenj/toronto-transit]. The
sources listed below belong to their authors and publishers and keep their own licences
(`sources/NOTICE.md`).

Local copies of every source are in `sources/` (plain text in `sources/text/`). The calculations are
in `data-analysis/`: `model.py` (the cost model), `backtest.py` (back-tests and error bars),
`hourly.py` (hourly flows), `congestion.py` (the 2016 speed data), `land.py` (surface land,
measured), `ramps.py` (the DVP's average trip, from ramp counts), `subway_delays.py` (delay per
subway trip), `ridehail.py` (Uber and Lyft fares) and `gta_flows.py` (the funding and population
streams); `fetch_open_data.py` downloads the open data the land, ramp and delay scripts use. Each
writes one file in `data-analysis/output/`, named after it, which this document reads; `run_all.py`
runs them in order.

#set text(size: 9pt)
- TTC, #link(
    "https://www.ttc.ca/transparency-and-accountability/Operating-Statistics/Operating-Statistics---2024/2024-Boardings",
  )[2024 Operating Statistics: Boardings] and #link(
    "https://www.ttc.ca/transparency-and-accountability/Operating-Statistics/Operating-Statistics---2024/Conventional-System",
  )[Conventional System] (`ttc-2024-boardings`, `ttc-2024-conventional`).
- TTC, #link(
    "https://www.ttc.ca/transparency-and-accountability/Operating-Statistics/Operating-Statistics---2019/Conventional-System",
  )[2019 Operating Statistics: Conventional System] (`ttc-2019-conventional`): passengers by vehicle
  mode in 2019, used to scale 2024 boardings to pre-pandemic ridership (@usage-year).
- TTC, #link(
    "https://www.toronto.ca/legdocs/mmis/2025/ttc/bgrd/backgroundfile-254429.pdf",
  )[Financial and Major Projects Update for the Year Ended December 31, 2024]: actual operating
  results (Table 8) and capital spending by program (Appendix 3) (`ttc-2024-yearend-254429`).
- City of Toronto / TTC, #link(
    "https://www.toronto.ca/legdocs/mmis/2024/bu/bgrd/backgroundfile-242455.pdf",
  )[Staff Recommended 2024 TTC Budgets and 2024–2033 Capital Plan], Table 6 and Appendix F
  (`ttc-2024-budget-capital-plan`).
- City of Toronto, #link(
    "https://www.toronto.ca/legdocs/mmis/2024/cc/bgrd/backgroundfile-243004.pdf",
  )[Intergovernmental Infrastructure Funding (2024)]: Provincial Gas Tax and CCBF
  (`toronto-243004-gas-tax`); #link(
    "https://www.toronto.ca/city-government/accountability-operations-customer-service/city-administration/city-managers-office/intergovernmental-affairs/canada-community-building-fund",
  )[CCBF page] (`toronto-ccbf`).
- TTC, #link(
    "https://cdn.ttc.ca/-/media/Project/TTC/TheCoupler/Documents/Annual-Reports/1966-Annual-Report.pdf",
  )[1966 Annual Report] (`ttc-1966-annual-report`); #link(
    "https://transittoronto.ca/subway/5104.shtml",
  )[Transit Toronto, Bloor–Danforth history] (`transittoronto-5104`); #link(
    "https://en.wikipedia.org/wiki/Line_2_Bloor%E2%80%93Danforth",
  )[Wikipedia, Line 2] (`wiki-line2`).
- Line 1: #link("https://en.wikipedia.org/wiki/Line_1_Yonge%E2%80%93University")[Wikipedia, Line 1]
  (`wiki-line1`; capacity, ATC cost and funding); #link(
    "https://en.wikipedia.org/wiki/Yonge_subway_extension_(1974)",
  )[Yonge extension (1974)] (`wiki-yonge-ext-1974`); #link(
    "https://en.wikipedia.org/wiki/Spadina_subway_line",
  )[Spadina line] (`wiki-spadina-line`; 1978 and 1996 costs); #link(
    "https://en.wikipedia.org/wiki/Toronto%E2%80%93York_Spadina_subway_extension",
  )[Toronto–York Spadina extension] (`wiki-tysse`; cost and funding); #link(
    "https://www.canada.ca/en/news/archive/2010/10/governments-unveil-new-toronto-rocket.html",
  )[Government of Canada, Toronto Rocket order (2010)] (verified online, `NOTES-web-verified`);
  Yonge subway final cost (\$67 M) from #link(
    "https://thecanadianencyclopedia.ca/en/article/toronto-subway",
  )[The Canadian Encyclopedia].
- Inflation: Statistics Canada annual CPI (2002 = 100), via #link(
    "https://catalogue.data.gov.bc.ca/dataset/2c75c627-3eb6-41ee-bb54-7b089eade484",
  )[BC Data Catalogue] (`cpi-annual-statcan-via-bc.csv`; Statistics Canada's own site blocks
  automated downloads).
- Line 2 trains and signalling: #link("https://www.cbc.ca/lite/story/1.7397051")[CBC, Nov 2024]
  (`cbc-line2-trains`); #link(
    "https://www.ttc.ca/news/2024/December/Request-for-Proposals-Issued-for-New-TTC-Line-2-Subway-Trains-and-Automatic-Train-Control",
  )[TTC RFP, Dec 2024] (`ttc-rfp-line2-trains`); #link(
    "https://www.ttc.ca/news/2026/July/TTC-awards-contract-for-Line-2-signalling-upgrade-to-support-more-frequent-and-reliable-service",
  )[TTC, July 2026] (`ttc-line2-atc-contract`); #link("https://stevemunro.ca/2026/07/15/")[Steve
    Munro, July 2026] (\$407.7 M value) (`munro-2026-07-hitachi`).
- #link("https://stevemunro.ca/2014/01/30/allocating-transit-costs-and-revenues/")[Steve Munro,
    Allocating Transit Costs and Revenues] (`munro-allocating-costs`); #link(
    "https://fao-on.org/en/report/transit-subsidies-2024/",
  )[FAO, Transit Subsidies 2024] (`fao-transit-subsidies-2024`).
- Highway 401: #link("https://en.wikipedia.org/wiki/Ontario_Highway_401")[Wikipedia] (`wiki-401`);
  #link("https://media.blogto.com/city/2014/10/a_brief_history_of_highway_401_in_toronto")[blogTO,
    history] (`blogto-401-history`); #link(
    "https://www.thekingshighway.ca/PHOTOS/Hwy401photos3.htm",
  )[The King's Highway] (`kingshighway-401-photos3`); #link(
    "https://environmentaldefence.ca/wp-content/uploads/2023/11/Eunomia-Research-The-Freight-Escape.pdf",
  )[Eunomia, The Freight Escape (2023)] (`eunomia-freight-escape-2023`).
- MTO: #link(
    "https://www.ontario.ca/page/expenditure-estimates-ministry-transportation-2024-25",
  )[2024–25 Expenditure Estimates] (`mto-estimates-2024-25`); #link(
    "https://tcp.mto.gov.on.ca/sites/default/files/2023-11/Central-%20ORBA%20President%27s%20Tour%202023%20Presentation-%20Director%20Approved.pdf",
  )[Central Region capital program 2023] (`mto-central-region-2023`); #link(
    "https://projects.constructconnect.com/details/5527077-hwy-401-eb-core-and-collector-rehabilitation&find_loc=ON-M6A-1X4",
  )[ConstructConnect, 401 eastbound rehabilitation] (`constructconnect-401-eb-rehab`); #link(
    "https://www.auditor.on.ca/en/content/annualreports/arreports/en22/AR_ProvHighways_en22.pdf",
  )[Auditor General of Ontario 2022, Highway Planning and Management]
  (`auditor-general-2022-highways`).
- Travel time: #link(
    "https://pw.ttc.ca/-/media/Project/TTC/DevProto/Documents/Home/Transparency-and-accountability/Service-Summary-2024-10-06.pdf",
  )[TTC Service Summary, Oct 6 – Nov 16, 2024] (`ttc-service-summary-2024-10-06`, p. 5, Lines 1 and
  2); #link(
    "https://globalnews.ca/news/11095945/ontario-highway-401-congestion-lanes-added/",
  )[Global News, Apr 2025: MTO 401 travel-time data obtained by FOI]
  (`globalnews-401-bottleneck-2025`); #link(
    "https://altitude.geotab.com/news-and-releases/comparing-torontos-407-and-401/",
  )[Geotab Altitude, 407 vs 401 (2024 data)] (`geotab-407-vs-401`).
- Ridership, land and emissions: #link(
    "https://www.ttc.ca/about-the-ttc/Moving-toward-a-sustainable-future/GHG-emissions-inventory",
  )[TTC GHG emissions inventory (2022)] (`ttc-ghg-inventory`; figures verified online because they
  are published as images); #link(
    "https://taf.ca/custom/uploads/2025/10/2025TAF-EmissionsFactors.pdf",
  )[The Atmospheric Fund, Ontario electricity emissions factors (2025 edition)]
  (`taf-ontario-emissions-factors-2025`); Line 2 capacity from `wiki-line2`.
- Gardiner–DVP: #link("https://en.wikipedia.org/wiki/Gardiner_Expressway")[Wikipedia, Gardiner
    Expressway] (`wiki-gardiner`); #link(
    "https://en.wikipedia.org/wiki/Don_Valley_Parkway",
  )[Wikipedia, Don Valley Parkway] (`wiki-dvp`); #link(
    "https://www.toronto.ca/services-payments/streets-parking-transportation/road-maintenance/bridges-and-expressways/expressways/gardiner-expressway/about-the-gardiner-expressway",
  )[City of Toronto, About the Gardiner] (`toronto-about-gardiner`); #link(
    "https://www.toronto.ca/legdocs/mmis/2015/ex/bgrd/backgroundfile-83671.pdf",
  )[City of Toronto, Tolling Options for the Gardiner and DVP (2015)]
  (`toronto-83671-road-pricing-2015`; traffic, 30-year costs, break-even tolls, a.m.-peak speeds);
  #link("https://www.toronto.ca/legdocs/mmis/2024/ex/bgrd/backgroundfile-247388.pdf")[City of
    Toronto, reallocation of the upload funding (2024)] (`toronto-247388-upload-reallocation`);
  #link("https://www.toronto.ca/legdocs/mmis/2026/cc/bgrd/backgroundfile-288630.pdf")[City of
    Toronto, Advancing the Expressways Upload (2026)] (`toronto-288630-gardiner-dvp-transfer-2026`);
  #link(
    "https://www.toronto.ca/news/city-of-toronto-and-province-of-ontario-advancing-transfer-of-gardiner-expressway-and-don-valley-parkway/",
  )[City news release on the transfer] (`toronto-news-gardiner-dvp-transfer`); #link(
    "https://altitude.geotab.com/news-and-releases/gardiner-expressway-follow-up-report/",
  )[Geotab Altitude, Gardiner travel times 2024–25] (`geotab-gardiner-follow-up`).
- Optimal-conditions benchmarks: #link(
    "https://schoolofcities.utoronto.ca/wp-content/uploads/2025/04/Understanding-the-Drivers-of-Transit-Construction-Costs-in-Canada_Feb-2025_FINAL.pdf",
  )[U of T School of Cities, Understanding the Drivers of Transit Construction Costs in Canada
    (2025)] (`uoft-transit-costs-canada-2025`); #link(
    "https://transitcosts.com/transit-costs-study-final-report/",
  )[Transit Costs Project, final report] (`transitcosts-final-report`); #link(
    "https://pedestrianobservations.com/2024/07/13/quick-preliminary-notes-on-rolling-stock-costs/",
  )[Alon Levy, rolling stock costs (2024)] (`levy-rolling-stock-2024`); #link(
    "https://pedestrianobservations.com/2026/05/22/quick-note-on-subway-operating-costs/",
  )[Alon Levy, subway operating costs (2026)] (`levy-subway-operating-costs-2026`); #link(
    "https://content.tfl.gov.uk/rup-20150212-part-1-item08-international-benchmarking.pdf",
  )[TfL international metro benchmarking (2015)] (`tfl-international-benchmarking-2015`); #link(
    "https://sustainablehighways.org/highways/cost-to-build-a-mile-of-interstate/",
  )[FHWA Conditions & Performance cost matrix, as summarized by sustainablehighways.org]
  (`sustainablehighways-cost-per-mile`); #link(
    "https://transport.ec.europa.eu/system/files/2016-09/2008_road_infrastructure_costs_and_revenues.pdf",
  )[EU, Road Infrastructure Cost and Revenue in Europe (2008)]
  (`eu-road-infrastructure-costs-2008`); #link(
    "https://www.nber.org/system/files/working_papers/w30989/w30989.pdf",
  )[Turner et al., NBER w30989 (2023)] (`nber-w30989-us-infrastructure-costs`).
- Back-testing (@backtest; files in `sources/backtest/`): US National Transit Database 2024 annual
  data via #link("https://data.transportation.gov/resource/ekg5-frzt.json")[data.transportation.gov]
  (metrics `ekg5-frzt`, service `wwdp-t4re`, energy `8ehq-7his`; `ntd-*.json`); #link(
    "https://dmg.utoronto.ca/wp-content/uploads/2025/07/cordon_2022trends.pdf",
  )[GTHA Cordon Count Program, Analysis of Trends 2001–2022] (`dmg-cordon-2022-trends`; occupancy
  and truck counts); #link("https://www.tac-atc.ca/wp-content/uploads/Sureshan.pdf")[Sureshan (MTO),
    Impact of Intercity Trucking on Urban Environment, TAC] (`tac-sureshan-401`; 40,000 trucks a day
  on the 401); #link("https://www.fhwa.dot.gov/policyinformation/statistics/2024/pdf/vm1.pdf")[FHWA
    Highway Statistics 2024, Table VM-1] (`fhwa-vm1-2024`); #link(
    "https://newsroom.407etr.com/2025-02-13-407-International-Reports-2024-Results",
  )[407 International, 2024 results] (trips, workday trips, vehicle-km; verified online); #link(
    "https://arxiv.org/pdf/1303.7400",
  )[Flyvbjerg, Policy and Planning for Large Infrastructure Projects]
  (`flyvbjerg-2013-policy-planning`; Table 1); #link(
    "https://infrastructureontario.ca/Highway-427-Expansion/",
  )[Infrastructure Ontario, Highway 427 expansion] (`io-427-expansion`) and #link(
    "https://infrastructureontario.ca/Hwy-401-Expansion/",
  )[Highway 401 expansion] (`io-401-expansion`); Wikipedia: #link(
    "https://en.wikipedia.org/wiki/Line_4_Sheppard",
  )[Line 4 Sheppard], #link("https://en.wikipedia.org/wiki/Broadway_Subway_Project")[Broadway
    Subway], #link("https://en.wikipedia.org/wiki/Yonge_North_Subway_Extension")[Yonge North
    extension], #link("https://en.wikipedia.org/wiki/Ontario_Line")[Ontario Line], #link(
    "https://en.wikipedia.org/wiki/Scarborough_Subway_Extension",
  )[Scarborough extension] (`wiki-*`); Toronto Rocket contract values (\$473 M for 234 cars; \$378 M
  for 186 more) from #link(
    "https://www.metro-magazine.com/news/bombardier-wins-473m-toronto-subway-car-contract",
  )[Metro Magazine] and #link(
    "https://www.metro-magazine.com/news/toronto-exercises-options-for-bombardier-subway-cars",
  )[Metro Magazine (options)]\; Canadian light-vehicle fuel use (2009) from #link(
    "https://oee.nrcan.gc.ca/publications/statistics/cvs/2009/chapter1.cfm",
  )[NRCan, Canadian Vehicle Survey 2009] (verified online).
- Parking (@parking; files in `sources/parking/`): #link(
    "https://www.vtpi.org/tca/tca0504.pdf",
  )[VTPI, Transportation Cost and Benefit Analysis: Parking Costs (2022)] (`vtpi-tca-parking-costs`;
  Tables 5.4.3-8 and 5.4.3-9); #link(
    "https://www.toronto.ca/legdocs/mmis/2025/ttc/bgrd/backgroundfile-255188.pdf",
  )[TTC Commuter Parking Lot Strategy (2025)] (`ttc-255188-commuter-parking-2025`; 2024 spaces,
  costs, revenue, transactions); Toronto cross-checks verified online: Altus Group construction cost
  guides (underground parking ≈\$64–100 k per space) and the #link(
    "https://www.theparkingstore.winnipeg.ca/theparkingstore/pdfs/news/ColliersParkingRateSurvey2012.pdf",
  )[Colliers Parking Rate Survey 2012] (Toronto median monthly unreserved \$316).
- Hourly flows (@hourly; files in `sources/hourly/`): MTO, #link(
    "https://icorridor-mto-on-ca.hub.arcgis.com/datasets/7882c0fdd4c54ca78ace56e0d7c7ea44_0/about",
  )[Commercial Vehicle Survey traffic counts] (modelled 2012 weekday hourly counts;
  `mto-cvs-hourly-401.json`, `mto-cvs-field-descriptions.txt`); Ontario Open Data, #link(
    "https://data.ontario.ca/dataset/cordon-data-directional-traffic-counts",
  )[Cordon data – directional traffic counts] (2016 Toronto screenlines, `cc2016_toronto_*.csv`);
  City of Toronto tolling study (`toronto-83671-road-pricing-2015`; Gardiner and DVP weekday
  volumes). Road capacity: Transportation Research Board, _Highway Capacity Manual_, 7th ed. (2022),
  chapter 12, basic freeway segments (equations as summarized at #link(
    "https://open-exam-prep.com/study-guides/ptoe/capacity-analysis-highways/basic-freeway-segments",
  )[open-exam-prep.com]); F. L. Hall and K. Agyemang-Duah, "Freeway capacity drop and the definition
  of capacity", _Transportation Research Record_ 1320 (1991), #link(
    "https://swov.nl/nl/publicatie/freeway-capacity-drop-and-definition-capacity",
  )[abstract] (QEW detector data).
- Speeds and travel times (@road-capacity, @fig-hourly, @travel-time; files in
  `sources/congestion/`): City of Toronto Open Data, #link(
    "https://open.toronto.ca/dataset/travel-times-bluetooth/",
  )[Travel Times – Bluetooth] (2016 five-minute medians and route definitions; Open Government
  Licence – Toronto); MTO via Ontario Open Data,
  #link("https://data.ontario.ca/dataset/average-car-travel-speed")[Average car travel speed and
    performance indices]
  (2016 car GPS speeds by hour, `mto-car-speeds-2016-toronto.json`; Open Government Licence –
  Ontario); CAA and CPCS, #link(
    "https://www.fia.com/sites/default/files/16170_canadian_national_bottlenecks_study_en_1_4_17.pdf",
  )[_Grinding to a Halt: Evaluating Canada's Worst Bottlenecks_] (2017; HERE probe data for 2015;
  `caa-bottlenecks-2017`).
- Land, ramp counts and subway delays (@glance-methods, @bt-cases, @fig-glance2; clipped extracts in
  `sources/opendata/`, made by `data-analysis/fetch_open_data.py`): City of Toronto Open Data,
  #link("https://open.toronto.ca/dataset/property-boundaries/")[Property Boundaries], #link(
    "https://open.toronto.ca/dataset/ttc-subway-delay-data/",
  )[TTC Subway Delay Data] (2019), #link(
    "https://open.toronto.ca/dataset/private-transportation-companies-summary-and-trip-data/",
  )[Private Transportation Companies – Trip Data] (2024, @ridehail), #link(
    "https://open.toronto.ca/dataset/toronto-centreline-tcl/",
  )[Toronto Centreline (TCL)] and
  #link(
    "https://open.toronto.ca/dataset/traffic-volumes-midblock-vehicle-speed-volume-and-classification-counts/",
  )[Traffic Volumes – Midblock Vehicle Speed, Volume and Classification Counts]
  (Open Government Licence – Toronto); TTC track, yards and bus terminals from #link(
    "https://www.openstreetmap.org/copyright",
  )[OpenStreetMap] (© OpenStreetMap contributors, ODbL), via the Overpass API.
- Transportation money in Ontario and the GTA (@gta-flows; files in `sources/funding/`): Ontario
  Ministry of Municipal Affairs and Housing, #link(
    "https://efis.fma.csc.gov.on.ca/fir/index.php/open-data/fir-by-schedule-and-year/",
  )[Financial Information Return 2024, by schedule] (schedules 10, 12, 40 and 51; transportation
  lines extracted to `fir2024-transport.csv`; column definitions in `fir2024-s12-instructions`; Open
  Government Licence – Ontario); Metrolinx, #link(
    "https://assets.metrolinx.com/image/upload/v1755877649/Documents/Metrolinx/Metrolinx_Audited_Financial_Statements_FY24-25_EN.pdf",
  )[Audited Financial Statements 2024–25] (`metrolinx-fs-2024-25`); #link(
    "https://budget.ontario.ca/2025/chapter-3.html",
  )[Ontario Budget 2025, chapter 3] (Tables 3.9 and 3.11; `ontario-budget-2025-ch3`); MTO
  Expenditure Estimates 2024–25 (`mto-estimates-2024-25`); Statistics Canada, 2021 Census of
  Population.
- Public parking: #link(
    "https://parking.greenp.com/app/uploads/2026/06/TPA_2025_Annual_Report.pdf",
  )[Toronto Parking Authority, 2025 Annual Report] (`tpa-2025-annual-report`; revenue by segment,
  income statement, dividend); City of Toronto 2026 budget notes for the TPA
  (`toronto-2026-budget-tpa`; spaces and transactions).
- Fuel taxes: #link("https://budget.ontario.ca/2025/chapter-1b-costs.html")[Ontario Budget 2025]
  (`ontario-budget-2025-ch1b`); #link(
    "https://www.canada.ca/en/revenue-agency/services/forms-publications/publications/fcrates/fuel-charge-rates.html",
  )[CRA fuel charge rates]\; #link(
    "https://www.canada.ca/en/revenue-agency/services/forms-publications/publications/currate/current-rates-excise-taxes.html",
  )[CRA excise tax rates]\; #link(
    "https://www.canada.ca/en/department-finance/news/2026/04/temporarily-suspending-the-federal-fuel-excise-tax.html",
  )[Finance Canada, excise suspension (2026)]. canada.ca could not be downloaded here, so these were
  verified online (`NOTES-web-verified`).
