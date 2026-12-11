// Shared helpers for the report and its stand-alone chart files: number formatting, colours and chart
// building blocks. Imported by toronto-transit-report.typ and the chart files in graphics/.

#let TW = 6.7in // the PDF's text width: charts are laid out at it

// ---------- the analysis outputs, for one usage year ----------
// The web page has a version for each year on its year slider (site/build.sh compiles with `--input year=2022`, …).
// Without that input this is the report's default year. Usage-dependent outputs then come from
// data-analysis/output/years/<year>/ (see data-analysis/common.py); every other output is the same for all years.
#let YEAR = sys.inputs.at("year", default: none)
#let YEARLY = ("model", "backtest", "gta_flows")
#let output(name) = json(
  if YEAR != none and name in YEARLY { "../data-analysis/output/years/" + YEAR + "/" + name + ".json" } else {
    "../data-analysis/output/" + name + ".json"
  },
)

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
#let cad(x, dec: 0) = "$" + fmt(x, dec: dec)
#let r10(x) = calc.round(x / 10) * 10
#let cad10(x) = cad(r10(x))
#let pct(x) = fmt(x * 100) + "%"
// A hairline space (U+200A) between "≈" and the value it qualifies: "≈ 17 M kg", "≈ $1.3 B", "≈ ±10%". Not where "≈"
// stands alone ("(≈)") or between spaces as an operator ("ours ≈ 1.2× the truth"). Apply with #show: approx-space.
#let approx-space(body) = {
  show regex("≈[0-9$±−A-Z]"): it => "≈\u{200A}" + it.text.slice("≈".len())
  body
}
// x rounded to n significant figures, with thousands separators: sig(753978) = "750,000", sig(4.56) = "4.6".
#let sig(x, n: 2) = {
  if x == 0 { return "0" }
  let e = int(calc.floor(calc.log(calc.abs(x), base: 10)))
  let dec = calc.max(0, n - 1 - e)
  let p = calc.pow(10.0, e - n + 1)
  fmt(if dec > 0 { x } else { calc.round(x / p) * p }, dec: dec)
}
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
#let pm(lo, hi) = "−" + cad(calc.abs(lo)) + " / +" + cad(hi)

// ---------- colours ----------
#let ttc = rgb("#00853f") // Line 2 green
#let l1c = rgb("#b58900") // Line 1 (dark gold for legibility)
#let gdc = rgb("#8b4513") // Gardiner–DVP
// a large possible error (±30% or more), in the tables that give each value its uncertainty (glance-charts.typ,
// trip-funding-charts.typ)
#let wide-col = rgb("#b3261e")
// How such a table gives a range (lo–hi) around a value c: p, its larger side as a percentage of c (the ± that covers
// the whole range), and whether to give the range itself instead: where it is wide (±30% or more) and lopsided, its two
// sides more than 10 percentage points apart, which a ± would misstate.
#let unc-pct(c, lo, hi) = {
  let (dn, up) = ((c - lo) / calc.abs(c) * 100, (hi - c) / calc.abs(c) * 100)
  let p = calc.round(calc.max(dn, up))
  (p: p, as-range: p >= 30 and calc.abs(up - dn) > 10)
}
// The key to such a table's uncertainties (the @fig-trip-funding tables and those beside @fig-cost-pair, @fig-cost).
#let unc-key = [Error is specified as ±, or as a range where it is large and lopsided. See @whiskers.]
#let hwy = rgb("#1f5aa6")

// ---------- corridor icons ----------
// Font Awesome Free 6.5.2 icons (CC BY 4.0, https://fontawesome.com/license/free): train-subway for the subway
// lines and road for the expressways, in the corridor's colour. They go in front of a corridor's name in charts and
// major headings. The mode follows the colour: l1c and ttc are subways, hwy and gdc expressways.
#let corridor-icons = (subway: read("graphics/icons/train-subway.svg"), road: read("graphics/icons/road.svg"))
#let icon-mode(c) = if c == hwy or c == gdc { "road" } else { "subway" }
// `mode` ("subway" or "road") picks the icon when the colour does not say, e.g. a black one for a whole mode.
#let corridor-icon(c, size: 0.9em, mode: auto) = {
  let svg = corridor-icons.at(if mode == auto { icon-mode(c) } else { mode }).replace("<svg ", "<svg fill=\"" + c.to-hex() + "\" ")
  let img = image(bytes(svg), format: "svg", height: size)
  // Charts are drawn as SVG even on the web page (target() is "paged" inside html.frame); outside them, the
  // stylesheet aligns the icon (.corridor-icon in site/style.css).
  context if target() == "html" { html.elem("span", attrs: (class: "corridor-icon"), img) } else {
    box(baseline: 0.1em, img)
  }
}
// Fixed horizontal space, in the PDF only: Typst's HTML export would drop it with a warning, and the web page leaves
// spacing to its stylesheet.
#let hspace(amount) = context if target() == "paged" { h(amount) }
// Indents a table row's label under the row above: 1em in the PDF; on the web page a span of that width (.indent in
// site/style.css).
#let indent = context if target() == "html" { html.elem("span", attrs: (class: "indent")) } else { h(1em) }
// A corridor's name in its colour, with its icon in front: cname(hwy)[401]. `mode` as in corridor-icon.
#let cname(c, body, size: 0.9em, mode: auto) = [#corridor-icon(c, size: size, mode: mode)#hspace(
    0.25em,
  )#text(fill: c, body)]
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

// ---------- chart helpers (plain Typst boxes) ----------
// A stacked horizontal bar. `parts` is an array of dictionaries:
//   (v: value, fill: colour, lab: label or none, dashed: bool, dash: outline style ("dashed", "dotted"), tc: label colour)
#let bar(parts, scale, h: 24pt, above: true) = {
  set text(font: "Fira Sans")
  for p in parts {
    let w = p.v * scale
    let dashed = p.at("dashed", default: false)
    let dash = p.at("dash", default: "dashed")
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
      stroke: if dashed { (paint: p.at("stroke", default: p.fill.darken(35%)), thickness: p.at("thickness", default: 0.6pt), dash: dash) } else {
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
// (on the web page, outside a chart's picture, a paragraph styled by .chart-title in site/critical.css).
// (unit: the line under the title; none: the title alone)
#let charttitle(main, unit) = context if target() == "html" {
  html.elem("p", attrs: (class: "chart-title"), {
    html.elem("strong", main)
    if unit != none { html.elem("span", unit) }
  })
} else {
  align(center, block(below: 16pt, text(font: "Fira Sans")[
    #text(9pt, weight: "semibold", main)#if unit != none [ \
      #text(7.5pt, fill: luma(90), unit)]
  ]))
}
#let barlabel(body) = text(font: "Fira Sans", size: 8pt, body)
// Two-line total label: bold as-built (historical) total over grey rebuild-today (replacement) total
#let totlabel(a, b) = box(baseline: 30%, text(font: "Fira Sans", size: 7.5pt)[
  *#a* as built \
  #text(fill: luma(110))[#b to rebuild today]
])
#let endlabel(body) = text(font: "Fira Sans", size: 8pt, weight: "semibold", body)

// a share, with a decimal when it is under 10%
#let pc(x) = if x < 0.1 { fmt(x * 100, dec: 1) + "%" } else { pct(x) }
// A colour's relative luminance (WCAG), and its contrast with another.
#let luminance(c) = {
  let lin(x) = { let v = x / 100%; if v <= 0.04045 { v / 12.92 } else { calc.pow((v + 0.055) / 1.055, 2.4) } }
  let (r, g, b, ..) = c.rgb().components()
  0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
}
#let contrast(a, b) = {
  let (x, y) = (luminance(a), luminance(b))
  (calc.max(x, y) + 0.05) / (calc.min(x, y) + 0.05)
}
// The ink for a label on a colour: white where it reads (4.5:1 contrast or more), else the dark ink given.
#let ink-on(c, dark) = if contrast(c, white) >= 4.5 { white } else { dark }
// A see-through colour as it shows on white.
#let on-white(c) = {
  let (r, g, b, a) = c.rgb().components()
  color.mix((rgb(r, g, b), a), (white, 100% - a), space: rgb)
}
// A colour as text: itself, opaque, darkened in steps until it reads on the given ground (4.5:1).
#let text-ink(c, on: white) = {
  let c = c.opacify(100%)
  while contrast(c, on) < 4.5 { c = c.darken(12%) }
  c
}

// Alluvial (Sankey) diagram. nodes: (id, col, val, fill, lab, lines); links: (from, to, val, fill).
// Each column is stacked in the order given and centred; bands leave and enter each node in the order the links are listed.
// Where each node sits: top and height, column by column (shared with the side panels below).
// A node with `detached: true` is pinned to the bottom of its column, below a wider gap (dgap), so that a stream of
// detached nodes runs level across the diagram, apart from the rest, which is centred in the space above it.
// `gap` is the space between a column's nodes: one length for every column, or an array with one per column.
// `low`: the columns whose other nodes sit at the bottom of the space above the detached ones, not centred in it.
// links: with them, a stream that passes straight through (the whole of one bar into the whole of the next) runs level:
// the next column moves, as a whole, to meet it (and if it would leave the top, the column before moves down instead).
// The first such stream into a column sets where it sits. A node with `align-to: <id>` sits level with that node,
// whatever its column (for a column of that node alone).
#let alluvial-pos(nodes, ncols, k, H, gap: 6pt, minh: 1.4pt, dgap: 18pt, low: (), links: ()) = {
  let pos = (:)
  let gaps = gap
  let free(n) = not n.at("detached", default: false)
  let node(id) = nodes.find(n => n.id == id)
  let through = links.filter(l => (
    links.filter(m => m.from == l.from).len() == 1
      and links.filter(m => m.to == l.to).len() == 1
      and free(node(l.from))
      and free(node(l.to))
      and node(l.to).col == node(l.from).col + 1
  ))
  let tops = (:) // each column's free space: (top, bottom) of where its nodes may sit
  for c in range(ncols) {
    let gap = if type(gaps) == array { gaps.at(c) } else { gaps }
    let det = nodes.filter(n => n.col == c and n.at("detached", default: false))
    // detached nodes stack at the bottom, the column's gap apart
    let dh = det.map(n => calc.max(n.val * k, minh)).sum(default: 0pt) + gap * calc.max(det.len() - 1, 0)
    let yd = H - dh
    for n in det {
      let h = calc.max(n.val * k, minh)
      pos.insert(n.id, (y: yd, h: h, out: 0pt, inn: 0pt))
      yd += h + gap
    }
    let top = if det.len() > 0 { H - dh - dgap } else { H }
    let col = nodes.filter(n => n.col == c and not n.at("detached", default: false))
    let tot = (
      col.map(n => calc.max(n.val * k, minh)).sum(default: 0pt) + gap * calc.max(col.len() - 1, 0)
    )
    let y = if c in low { top - tot } else { (top - tot) / 2 }
    for n in col {
      let h = calc.max(n.val * k, minh)
      pos.insert(n.id, (y: y, h: h, out: 0pt, inn: 0pt))
      y += h + gap
    }
    tops.insert(str(c), (top, tot))
    let l = through.find(l => node(l.to).col == c)
    if l != none and col.len() > 0 {
      let y0 = pos.at(col.first().id).y
      // move this column to meet the stream, within its space; if that takes it past the top, the two columns
      // together are centred in the space instead (as far as the column before has room to move)
      let d = calc.min(pos.at(l.from).y - pos.at(l.to).y, top - tot - y0)
      for n in col { pos.at(n.id).y += d }
      let pc = node(l.from).col
      let (ptop, ptot) = tops.at(str(pc))
      let prev = nodes.filter(n => n.col == pc and free(n))
      let py0 = pos.at(prev.first().id).y
      let a = calc.min(y0 + d, py0)
      let b = calc.max(y0 + d + tot, py0 + ptot)
      if a < 0pt {
        let s = calc.min((calc.min(top, ptop) - (b - a)) / 2 - a, ptop - ptot - py0, top - tot - y0 - d)
        s = calc.max(s, -a)
        for n in col + prev { pos.at(n.id).y += s }
      }
    }
  }
  for n in nodes.filter(n => "align-to" in n) {
    pos.at(n.id).y = pos.at(n.align-to).y
    // a detached node moved so: those after it in its column follow on, the column's gap apart
    if n.at("detached", default: false) {
      let g = if type(gaps) == array { gaps.at(n.col) } else { gaps }
      let y = pos.at(n.id).y + pos.at(n.id).h + g
      let after = false
      for m in nodes.filter(m => m.col == n.col and m.at("detached", default: false)) {
        if after {
          pos.at(m.id).y = y
          y += pos.at(m.id).h + g
        }
        if m.id == n.id { after = true }
      }
    }
  }
  pos
}
// A link with `dashed: true` is an add-on: its band gets a dashed outline, and the parts of its two nodes it
// touches are drawn light with a dashed outline. A node with `dashed: true` is drawn that way whole. A junction's
// inside label sits on its solid part (dashed add-ons are listed last, so they sit at the bottom).
// Labels have no background. A node with flows on both sides (a junction) is drawn wider and labelled inside, rotated
// along its middle in white, so the label reads as belonging to the whole bar; if that label is longer than the bar,
// it goes just below the bar instead. Other nodes are labelled beside: the first column's to the left (and any with
// `lab-left: true`), the rest to the right, centred on the node and nudged down to clear the label above.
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
  dgap: 18pt,
  low: (),
  dash-lighten: 70%, // how pale dashed nodes are; from 20% on, their labels are dark, not white
  band-min: 60%, // the least a band may thin, measured square to its path, where it runs steep
  // shares: where a bar splits, each stream's share of what leaves it, on the stream just after the bar, in the
  // stream's colour darkened to read on it. A stream too thin for its share has it just above (the first stream of
  // the split) or just below (the last); one between others is left unlabelled.
  shares: false,
) = {
  let pos = alluvial-pos(nodes, xs.len(), k, H, gap: gap, minh: minh, dgap: dgap, low: low, links: links)
  let junction(id) = links.any(l => l.to == id) and links.any(l => l.from == id)
  // a node that gives its name and amount apart (`name`, `amt`) carries its amount on the bar, so it is drawn as
  // wide as a junction
  let split(n) = "amt" in n and "name" in n
  let width(id) = if junction(id) or split(nodes.find(n => n.id == id)) { jw } else { nw }
  let ink = luma(25)
  set text(font: "Fira Sans")
  let pale = dash-lighten >= 20% // pale enough that labels on it are dark
  let dashed-box(c) = (fill: c.lighten(dash-lighten), stroke: (
    paint: c.darken(if pale { 10% } else { 45% }),
    thickness: 0.6pt,
    dash: "dashed",
  ))
  let dashed-ink = if pale { ink } else { white } // labels on a dashed node
  box(width: W, height: H, context {
    let pos = pos // a local copy: the bands below advance each node's in/out offsets
    let marks = () // node segments touched by dashed links
    let dh = (:) // per node: the height of its dashed part
    let share-labels = () // drawn last, over the bands and bars
    for l in links {
      let s = nodes.find(n => n.id == l.from)
      let t = nodes.find(n => n.id == l.to)
      let th = calc.max(l.val * k, 0.8pt)
      let (x0, x1) = (xs.at(s.col) + width(s.id), xs.at(t.col))
      let y0 = pos.at(l.from).y + pos.at(l.from).out
      let y1 = pos.at(l.to).y + pos.at(l.to).inn
      let sib = links.filter(m => m.from == l.from)
      if shares and sib.len() > 1 {
        let sh = pc(l.val / sib.map(m => m.val).sum())
        let m = measure(text(5.8pt, sh))
        let inside = m.height + 1.5pt <= th
        let dy = if inside { y0 + th / 2 - m.height / 2 } else if sib.first() == l {
          y0 - m.height - 1.5pt
        } else if sib.last() == l { y0 + th + 1.5pt } else { none }
        // In the stream's own colour, darkened until it reads (4.5:1) on the stream's tint, or on the page beside it;
        // semibold on the stream.
        let a = text(5.8pt, weight: if inside { "semibold" } else { "regular" }, fill: text-ink(l.fill, on: on-white(l.fill)), sh)
        if dy != none { share-labels.push((x: x0 + 2.5pt, y: dy, body: a)) }
      }
      pos.at(l.from).out += th
      pos.at(l.to).inn += th
      let xm = (x0 + x1) / 2
      let dashed = l.at("dashed", default: false)
      if dashed {
        marks.push((col: s.col, id: s.id, y: y0, h: th, c: s.fill))
        marks.push((col: t.col, id: t.id, y: y1, h: th, c: t.fill))
        for (id, side) in ((s.id, "leave"), (t.id, "enter")) {
          let d = dh.at(id, default: (enter: 0pt, leave: 0pt))
          d.at(side) += th
          dh.insert(id, d)
        }
      }
      // The band's edges are its centre line (an S-curve that leaves and enters level) moved up and down by half its
      // height. That height is its value's height, so measured square to its path a band thins where it runs steep;
      // where it would thin below `band-min` of that, the height grows, smoothly along the whole band: it is the
      // value's height times 1 + λ(sec θ − 1), θ the centre line's slope, with λ (0 to 1) just large enough to hold
      // `band-min` at the steepest point, the middle (λ = 1 would keep the square-on width constant). Sampled along
      // the curve and joined by smooth (Catmull–Rom) segments.
      let (ax, ay, bx, by) = (x0.pt(), (y0 + th / 2).pt(), x1.pt(), (y1 + th / 2).pt())
      let mx = (ax + bx) / 2
      let sec-mid = calc.sqrt(1 + calc.pow(1.5 * (by - ay) / (bx - ax), 2)) // at t = 1/2: dx = 3(bx−ax)/4, dy = 3(by−ay)/2
      let lam = if sec-mid <= 1 { 0 } else { calc.max(0, band-min / 100% * sec-mid - 1) / (sec-mid - 1) }
      let N = 48
      let samples = range(N + 1).map(i => {
        let t = i / N
        let u = 1 - t
        let px = u * u * u * ax + 3 * u * u * t * mx + 3 * u * t * t * mx + t * t * t * bx
        let py = u * u * u * ay + 3 * u * u * t * ay + 3 * u * t * t * by + t * t * t * by
        let dx = 3 * u * u * (mx - ax) + 3 * t * t * (bx - mx)
        let dy = 6 * u * t * (by - ay)
        let sec = calc.sqrt(dx * dx + dy * dy) / dx
        (px, py, th.pt() / 2 * (1 + lam * (sec - 1)))
      })
      let smooth(ps) = {
        let n = ps.len()
        let P(i) = ps.at(calc.clamp(i, 0, n - 1))
        let pt2(x, y) = (x * 1pt, y * 1pt)
        range(n - 1).map(i => {
          let (a, b, c, d) = (P(i - 1), P(i), P(i + 1), P(i + 2))
          curve.cubic(
            pt2(b.at(0) + (c.at(0) - a.at(0)) / 6, b.at(1) + (c.at(1) - a.at(1)) / 6),
            pt2(c.at(0) - (d.at(0) - b.at(0)) / 6, c.at(1) - (d.at(1) - b.at(1)) / 6),
            pt2(..c),
          )
        })
      }
      let top = samples.map(((x, y, h)) => (x, y - h))
      let bot = samples.rev().map(((x, y, h)) => (x, y + h))
      place(curve(
        fill: l.fill,
        stroke: if dashed { (paint: l.fill.opacify(100%).darken(15%), thickness: 0.5pt, dash: "dashed") } else { none },
        curve.move((x0, y0)),
        ..smooth(top),
        curve.line((x1, y1 + th)),
        ..smooth(bot),
        curve.close(mode: "straight"),
      ))
    }
    for n in nodes {
      let p = pos.at(n.id)
      place(dx: xs.at(n.col), dy: p.y, rect(
        width: width(n.id),
        height: p.h,
        ..if n.at("dashed", default: false) { dashed-box(n.fill) } else { (fill: n.fill, stroke: none) },
      ))
    }
    // (not on a node drawn dashed whole: its outline already says it, and the parts would divide it; nor on one with
    // `mark: false`, drawn solid whatever leaves it)
    let marked(id) = {
      let n = nodes.find(n => n.id == id)
      not n.at("dashed", default: false) and n.at("mark", default: true)
    }
    for m in marks.filter(m => marked(m.id)) {
      place(dx: xs.at(m.col), dy: m.y, rect(width: width(m.id), height: m.h, ..dashed-box(m.c)))
    }
    // the dashed add-on at a node's bottom: the more of what enters and what leaves it on dashed links
    let dash(id) = { let d = dh.at(id, default: (enter: 0pt, leave: 0pt)); calc.max(d.enter, d.leave) }
    // a junction's solid part: its height less the dashed add-on at its bottom
    let solid(id) = if nodes.find(n => n.id == id).at("dashed", default: false) { pos.at(id).h } else {
      pos.at(id).h - dash(id)
    }
    // A split node's amount, in white on its bar: along the bar if it fits, else across it. Where the bar is too
    // thin to hold it, it goes just above the bar, in dark ink (below, if the node's name is already above it).
    let on-bar(n) = {
      let p = pos.at(n.id)
      let hh = solid(n.id)
      let m = measure(text(6.2pt, n.amt))
      let along = m.width + 4pt <= hh
      let below = not along and m.height + 2pt > hh
      let fill = if below { ink } else if n.at("dashed", default: false) { dashed-ink } else { white }
      let a = text(6.2pt, fill: fill, n.amt)
      let x = xs.at(n.col)
      if below {
        let up = not (junction(n.id) and n.at("above", default: false))
        let dy = if up { p.y - m.height - 1.5pt } else { p.y + hh + 1pt }
        place(dx: x + width(n.id) / 2 - 20pt, dy: dy, box(width: 40pt, align(center, a)))
      } else if along {
        place(dx: x, dy: p.y, box(width: width(n.id), height: hh, align(center + horizon, rotate(
          -90deg,
          reflow: true,
          a,
        ))))
      } else {
        // across the bar, centred on it by its measured size (cap height to baseline, so the digits look centred)
        place(dx: x + width(n.id) / 2 - m.width / 2, dy: p.y + hh / 2 - m.height / 2, box(a))
      }
    }
    // which junction labels fit inside their bar
    let inside(n) = {
      let m = measure(block(text(6.2pt, n.lab)))
      junction(n.id) and m.width + 4pt <= solid(n.id) and m.height <= jw + 1pt
    }
    for c in range(xs.len()) {
      let last = -100pt
      for n in nodes.filter(n => n.col == c) {
        let p = pos.at(n.id)
        if n.at("lab-dashed", default: false) and dash(n.id) > 0pt {
          // labelled on its light, dashed part, in dark ink
          place(dx: xs.at(c), dy: p.y + solid(n.id), box(width: width(n.id), height: dash(n.id), align(
            center + horizon,
            rotate(-90deg, reflow: true, block({
              set par(leading: 0.3em)
              align(center, text(6.2pt, fill: dashed-ink, n.lab))
            })),
          )))
          continue
        }
        if inside(n) {
          place(dx: xs.at(c), dy: p.y, box(width: jw, height: solid(n.id), align(center + horizon, rotate(
            -90deg,
            reflow: true,
            block({
              set par(leading: 0.3em)
              align(center, text(6.2pt, fill: if n.at("dashed", default: false) { dashed-ink } else { white }, n.lab))
            }),
          ))))
          continue
        }
        if junction(n.id) {
          // too long for its bar: centred just below it (or above, if the node asks), clear of the next
          // column's labels. A node that gives its name and amount apart (`name`, `amt`) keeps the amount on the
          // bar, along it if it fits and across it if not, and only the name goes outside.
          // `lab-start: true`: the name starts at the bar's left edge and runs right, instead of centred on it
          let up = n.at("above", default: false)
          let start = n.at("lab-start", default: false)
          let lh = (if split(n) { 1 } else { n.at("lines", default: 2) }) * 7.2pt
          place(dx: if start { xs.at(c) } else { xs.at(c) + jw / 2 - 40pt }, dy: if up { p.y - lh - 1.5pt } else { p.y + p.h + 1.5pt }, box(width: 80pt, {
            set par(leading: 0.3em)
            align(if start { left } else { center }, text(6.2pt, fill: ink, if split(n) { n.name } else { n.lab }))
          }))
          if split(n) { on-bar(n) }
          continue
        }
        // beside the bar: a split node's name only, its amount on the bar
        if split(n) { on-bar(n) }
        let lh = n.at("lines", default: 2) * 8pt
        let top = calc.max(p.y + p.h / 2 - lh / 2, last + 1.5pt)
        last = top + lh
        let body = text(6.6pt, fill: ink, if split(n) { n.name } else { n.lab })
        if c == 0 or n.at("lab-left", default: false) {
          place(dx: xs.at(c) - lw - 3pt, dy: top, box(width: lw, align(right, body)))
        } else {
          place(dx: xs.at(c) + width(n.id) + 2pt, dy: top, box(
            width: if c == xs.len() - 1 { lw-last } else { lw },
            body,
          ))
        }
      }
    }
    for o in share-labels { place(dx: o.x, dy: o.y, o.body) }
  })
}

// The words of some content, as a string (for measuring each word).
#let plain(c) = if type(c) == str { c } else if c == none { "" } else if c.has("text") { plain(c.text) } else if (
  c.has("children")
) { (("",) + c.children.map(plain)).join() } else if c.has("body") { plain(c.body) } else { " " }

// Smooth (Catmull–Rom) curve segments through points given in pt, from the first to the last.
#let smooth-through(ps) = {
  let n = ps.len()
  let P(i) = ps.at(calc.clamp(i, 0, n - 1))
  let pt2(x, y) = (x * 1pt, y * 1pt)
  range(n - 1).map(i => {
    let (a, b, c, d) = (P(i - 1), P(i), P(i + 1), P(i + 2))
    curve.cubic(
      pt2(b.at(0) + (c.at(0) - a.at(0)) / 6, b.at(1) + (c.at(1) - a.at(1)) / 6),
      pt2(c.at(0) - (d.at(0) - b.at(0)) / 6, c.at(1) - (d.at(1) - b.at(1)) / 6),
      pt2(..c),
    )
  })
}

// alluvial() flowing down instead of across: the same nodes and links, each node's `col` now its row (ys: each row's
// top), each node a bar across, as wide as its value and jw tall. Across, nodes sit as alluvial-pos() places them
// along Hc (detached ones at the right, `low` rows at the right end of the space beside them), from x0. A label reads
// across, the amount under the name: on its bar (white) when they fit, as they are or wrapped to the bar's width (a node with
// `lab-whole: true` may use its whole bar, dashed part and all), else the amount on the bar if it fits and the name outside:
// above the first row (and above any node with `lab-left`), below the last, and in a middle row left of the row's
// first bar, right of its last, or below. Labels above or below a row that would overlap move apart along it, with a
// hairline back to their bar when moved off it.
#let alluvial-down(
  nodes,
  links,
  ys,
  k,
  Hc,
  gap: 6pt,
  jw: 22pt,
  minh: 1.4pt,
  dgap: 18pt,
  low: (),
  x0: 64pt,
  W: TW,
  lw: 74pt,
  dash-lighten: 0%,
  band-min: 60%,
  // shares: where a bar splits, each stream's share of what leaves it, just below the bar. Dashed streams (add-ons)
  // split only among themselves (but see `shares-all`); a bar with one stream of a kind (100%) is not labelled, nor a
  // share under 5% or one too wide for its stream.
  shares: false,
  // inflows: likewise where streams merge, each stream's share of what enters the bar, just above it
  inflows: false,
  // beside: a split share too wide for its stream sits beside it (left of the first stream, right of the last), named
  // or not; without it, only named ones do
  beside: false,
  // boxes: groups of bars in a row to enclose in a dotted, rounded box, each (row, ids, label); the label sits above
  // the box at its left
  boxes: (),
  // head: what goes above the drawing, at its left edge (e.g. the panel's name and amounts); with head-from, a point
  // in it to aim from and the height at which to start ((x, y, y-start) from its top left), a line runs from it to
  // the first box's top, over the part that nothing above reaches, as thick arrows broken round the box's label
  head: none,
  head-from: none,
  bottom: 36pt, // room under the last row, for its labels
  // fit: the picture only as wide as what it draws (bars and labels), not W
  fit: false,
) = {
  // the drawing centred in its width: the space its bars take (Hc), with x0 of room for names on each side
  let x0 = x0 + calc.max(0pt, (W - Hc - 2 * x0) / 2)
  let pos = alluvial-pos(nodes, ys.len(), k, Hc, gap: gap, minh: minh, dgap: dgap, low: low, links: links)
  let ink = luma(25)
  set text(font: "Fira Sans")
  let pale = dash-lighten >= 20% // pale enough that labels on it are dark
  let dashed-box(c) = (fill: c.lighten(dash-lighten), stroke: (
    paint: c.darken(if pale { 10% } else { 45% }),
    thickness: 0.6pt,
    dash: "dashed",
  ))
  let dashed-ink = if pale { ink } else { white }
  let last-row = ys.len() - 1
  context {
    let pos = pos
    // (a head: the rows moved down below it)
    let head-h = if head == none { 0pt } else { measure(box(head)).height + 4pt }
    let ys = ys.map(y => y + head-h)
    // what is drawn, and how far it reaches left and right (for `fit`)
    let out = []
    let (lo, hi) = (W, 0pt)
    let marks = ()
    let dh = (:)
    let share-labels = ()
    let entries = () // where streams from the rows above enter a boxed row: (row, x)
    let arrows = () // drawn once the left edge is known (the head's arrow starts under it)
    // a box's area: around its bars, `pad` out (its grey ground is drawn first, under everything; its outline later)
    let pad = 4pt
    let box-c = black // the boxes' outline and label: black, which nothing else in the chart is
    let box-area(bx) = {
      let xs = bx.ids.filter(id => id in pos).map(id => (x0 + pos.at(id).y, x0 + pos.at(id).y + pos.at(id).h))
      (
        a: calc.min(..xs.map(p => p.at(0))) - pad,
        z: calc.max(..xs.map(p => p.at(1))) + pad,
        y: ys.at(bx.row) - pad,
      )
    }
    for bx in boxes {
      let (a, z, y) = box-area(bx)
      out += place(dx: a, dy: y, rect(width: z - a, height: jw + 2 * pad, radius: 5pt, fill: luma(236), stroke: none))
      (lo, hi) = (calc.min(lo, a), calc.max(hi, z))
    }
    for l in links {
      let s = nodes.find(n => n.id == l.from)
      let t = nodes.find(n => n.id == l.to)
      let th = calc.max(l.val * k, 0.8pt)
      let (y0, y1) = (ys.at(s.col) + jw, ys.at(t.col))
      let xa = x0 + pos.at(l.from).y + pos.at(l.from).out
      if shares {
        // (a node with `shares-all: true` splits across all its streams, dashed or not)
        let kind(m) = if s.at("shares-all", default: false) { true } else { m.at("dashed", default: false) }
        let sib = links.filter(m => m.from == l.from and kind(m) == kind(l))
        let sh = l.val / sib.map(m => m.val).sum()
        // a stream may name its share (`share-name`); named, a share too wide for its stream sits beside it, outside
        // the split: left of the first stream, right of the last
        let name = l.at("share-name", default: none)
        // (in the stream's colour, darkened to read on the stream's tint)
        let a = text(5.8pt, fill: text-ink(l.fill, on: on-white(l.fill)), if name == none { pct(sh) } else [#name #pct(sh)])
        let w = measure(a).width
        if sib.len() > 1 and sh >= 0.05 {
          let out = name != none or beside
          let lx = if w + 3pt <= th { xa + th / 2 - w / 2 } else if out and sib.first() == l {
            xa - w - 1.5pt
          } else if out and sib.last() == l { xa + th + 1.5pt } else { none }
          // (under a boxed row, clear of the box's edge)
          let below-box = if boxes.any(bx => bx.row == s.col and s.id in bx.ids) { 5pt } else { 0pt }
          if lx != none { share-labels.push((x: lx, w: w, y: y0 + below-box, named: name != none, body: a)) }
        }
      }
      if inflows {
        let kind(m) = m.at("dashed", default: false)
        let sib = links.filter(m => m.to == l.to and kind(m) == kind(l))
        let sh = l.val / sib.map(m => m.val).sum()
        let a = text(5.8pt, fill: text-ink(l.fill, on: on-white(l.fill)), pct(sh))
        let m = measure(a)
        if sib.len() > 1 and sh >= 0.05 and m.width + 3pt <= th {
          // (placed 2.5pt below y, as the split shares are: here so that it ends 2.5pt above the bar)
          let xt = x0 + pos.at(l.to).y + pos.at(l.to).inn // where it enters its bar
          share-labels.push((x: xt + th / 2 - m.width / 2, w: m.width, y: y1 - m.height - 5pt, named: false, body: a))
        }
      }
      let xb = x0 + pos.at(l.to).y + pos.at(l.to).inn
      if s.col < t.col and boxes.any(bx => bx.row == t.col and t.id in bx.ids) { entries.push((row: t.col, x: xb)) }
      pos.at(l.from).out += th
      pos.at(l.to).inn += th
      let dashed = l.at("dashed", default: false)
      if dashed {
        marks.push((row: s.col, id: s.id, x: xa, w: th, c: s.fill))
        marks.push((row: t.col, id: t.id, x: xb, w: th, c: t.fill))
        for (id, side) in ((s.id, "leave"), (t.id, "enter")) {
          let d = dh.at(id, default: (enter: 0pt, leave: 0pt))
          d.at(side) += th
          dh.insert(id, d)
        }
      }
      // as in alluvial(), with the axes swapped: m runs down, c across
      let (am, ac, bm, bc) = (y0.pt(), (xa + th / 2).pt(), y1.pt(), (xb + th / 2).pt())
      let mm = (am + bm) / 2
      let sec-mid = calc.sqrt(1 + calc.pow(1.5 * (bc - ac) / (bm - am), 2))
      let lam = if sec-mid <= 1 { 0 } else { calc.max(0, band-min / 100% * sec-mid - 1) / (sec-mid - 1) }
      let N = 48
      let samples = range(N + 1).map(i => {
        let t = i / N
        let u = 1 - t
        let pm = u * u * u * am + 3 * u * u * t * mm + 3 * u * t * t * mm + t * t * t * bm
        let pc = u * u * u * ac + 3 * u * u * t * ac + 3 * u * t * t * bc + t * t * t * bc
        let dm = 3 * u * u * (mm - am) + 3 * t * t * (bm - mm)
        let dc = 6 * u * t * (bc - ac)
        let sec = calc.sqrt(dm * dm + dc * dc) / dm
        (pc, pm, th.pt() / 2 * (1 + lam * (sec - 1)))
      })
      out += place(curve(
        fill: l.fill,
        stroke: if dashed { (paint: l.fill.opacify(100%).darken(15%), thickness: 0.5pt, dash: "dashed") } else { none },
        curve.move((xa, y0)),
        ..smooth-through(samples.map(((c, m, h)) => (c - h, m))),
        curve.line((xb + th, y1)),
        ..smooth-through(samples.rev().map(((c, m, h)) => (c + h, m))),
        curve.close(mode: "straight"),
      ))
    }
    for n in nodes {
      let p = pos.at(n.id)
      (lo, hi) = (calc.min(lo, x0 + p.y), calc.max(hi, x0 + p.y + p.h))
      out += place(dx: x0 + p.y, dy: ys.at(n.col), rect(
        width: p.h,
        height: jw,
        // (`solid: true`: a dashed node drawn in its full colour, its outline still dashed)
        ..if n.at("dashed", default: false) {
          if n.at("solid", default: false) {
            (fill: n.fill, stroke: (paint: n.fill.darken(45%), thickness: 0.6pt, dash: "dashed"))
          } else { dashed-box(n.fill) }
        } else { (fill: n.fill, stroke: none) },
      ))
    }
    let marked(id) = {
      let n = nodes.find(n => n.id == id)
      not n.at("dashed", default: false) and n.at("mark", default: true)
    }
    for m in marks.filter(m => marked(m.id)) {
      out += place(dx: m.x, dy: ys.at(m.row), rect(width: m.w, height: jw, ..dashed-box(m.c)))
    }
    for bx in boxes {
      let (a, z, y) = box-area(bx)
      out += place(dx: a, dy: y, rect(
        width: z - a,
        height: jw + 2 * pad,
        radius: 5pt,
        stroke: (paint: box-c, thickness: 1.2pt, dash: "dotted", cap: "round"),
      ))
      let lab = block({
        set par(leading: 0.3em)
        text(7pt, fill: box-c, if head-from != none { align(center, bx.label) } else { bx.label })
      })
      let (lw_, lh) = (measure(lab).width, measure(lab).height)
      if head-from != none and bx == boxes.first() {
        // the part of the box's top that nothing above reaches: from its left edge to the first bar or stream
        // above it
        let above = nodes.filter(n => n.col < bx.row).map(n => x0 + pos.at(n.id).y)
        let free-z = calc.min(z, ..above, ..entries.filter(e => e.row == bx.row).map(e => e.x)) - 3pt
        // (placed at the end, with the arrows: where they start depends on the drawing's left edge)
        (lo, hi) = (calc.min(lo, a), calc.max(hi, z))
        arrows.push((lab: lab, lw: lw_, lh: lh, a: a, free-z: free-z, top: y))
      } else {
        out += place(dx: a + 1pt, dy: y - lh - 3pt, lab)
        (lo, hi) = (calc.min(lo, a), calc.max(hi, z, a + 1pt + lw_))
      }
    }
    // the width of a node's solid part: dashed add-ons sit at its right end
    let solid(id) = if nodes.find(n => n.id == id).at("dashed", default: false) { pos.at(id).h } else {
      let d = dh.at(id, default: (enter: 0pt, leave: 0pt))
      pos.at(id).h - calc.max(d.enter, d.leave)
    }
    let stacked(body, fill, size: 6.2pt) = block({
      set par(leading: 0.3em)
      align(center, text(size, fill: fill, body))
    })
    // a named share goes first: an unnamed one it would overlap is left out
    let named = share-labels.filter(o => o.named)
    for o in share-labels {
      if o.named or not named.any(m => m.y == o.y and m.x < o.x + o.w + 2pt and o.x < m.x + m.w + 2pt) {
        out += place(dx: o.x, dy: o.y + 2.5pt, o.body)
        (lo, hi) = (calc.min(lo, o.x), calc.max(hi, o.x + o.w))
      }
    }
    let outside = () // labels above or below a row, placed after, apart
    for n in nodes {
      let p = pos.at(n.id)
      let sw = if n.at("lab-whole", default: false) { p.h } else { solid(n.id) }
      let (r, x, y) = (n.col, x0 + p.y, ys.at(n.col))
      let name = n.at("name", default: n.lab)
      let amt = n.at("amt", default: none)
      // (`bar-ink`: the colour of a name on its bar, chosen by the caller)
      // (on a pale, dashed box: a dark shade of its own colour, to read on its faded fill)
      let fill = if "bar-ink" in n { n.bar-ink } else if n.at("solid", default: false) {
        ink-on(n.fill, ink)
      } else if n.at("dashed", default: false) {
        if pale { text-ink(n.fill.darken(45%), on: n.fill.lighten(dash-lighten)) } else { dashed-ink }
      } else { ink-on(n.fill, ink) }
      let both = if amt == none { name } else [#name \ #amt]
      let two = stacked(both, fill) // the name, and the amount under it
      let on-bar(body) = place(dx: x, dy: y, box(width: sw, height: jw, align(center + horizon, body)))
      let m2 = measure(two)
      if m2.width + 6pt <= sw and m2.height <= jw - 2pt {
        out += on-bar(two)
        continue
      }
      // wrapped to the bar, if no word is wider than it: at the labels' size, or a little smaller
      let wrapped = none
      for size in (6.2pt, 5.8pt, 5.6pt) {
        // (split at ordinary spaces only: a no-break space keeps its words together)
        if wrapped == none and plain(both).split(regex("[ \t\n]+")).all(w => (
          measure(text(size, weight: "bold", w)).width + 3pt <= sw
        )) {
          let wb = block(width: sw - 3pt, stacked(both, fill, size: size))
          if measure(wb).height <= jw - 1pt { wrapped = wb }
        }
      }
      if wrapped != none {
        out += on-bar(wrapped)
        continue
      }
      // (`lab-fit: true`: a name too big for its bar is shrunk to fit on it, with its amount, rather than put
      // beside it)
      if n.at("lab-fit", default: false) {
        let k = calc.min((sw - 4pt) / m2.width, (jw - 2pt) / m2.height)
        out += on-bar(scale(k * 100%, reflow: true, two))
        continue
      }
      // (`lab-hide: true`: a bar too narrow for its name goes unlabelled)
      if n.at("lab-hide", default: false) { continue }
      let amt-on = amt != none and measure(text(6.2pt, amt)).width + 4pt <= sw
      if amt-on { out += on-bar(text(6.2pt, fill: fill, amt)) }
      let body = if amt-on { name } else { both }
      let row = nodes.filter(m => m.col == r).sorted(key: m => pos.at(m.id).y)
      let side = if r == 0 or n.at("lab-left", default: false) { "above" } else if r == last-row { "below" } else if (
        row.first().id == n.id
      ) { "left" } else if row.last().id == n.id { "right" } else { "below" }
      // (`lab-ink`: the colour of a name outside its bar, dark by default)
      let out-ink = n.at("lab-ink", default: text-ink(n.fill)) // (by default its bar's colour, darkened to read)
      if side in ("left", "right") {
        let b = stacked(body, out-ink)
        let h = measure(b).height
        let bw = calc.min(measure(b).width, lw)
        if side == "left" {
          out += place(dx: x - lw - 6pt, dy: y + jw / 2 - h / 2, box(width: lw, align(right, b)))
          lo = calc.min(lo, x - 6pt - bw)
        } else {
          out += place(dx: x + p.h + 3pt, dy: y + jw / 2 - h / 2, box(width: lw, b))
          hi = calc.max(hi, x + p.h + 3pt + bw)
        }
      } else {
        // (`lab-start: true`: it starts at the bar's left edge and runs right, apart from the others)
        outside.push((
          row: r,
          side: side,
          cx: x + sw / 2,
          half: sw / 2,
          body: body,
          ink: out-ink,
          start: if n.at("lab-start", default: false) { x } else { none },
        ))
      }
    }
    for side in ("above", "below") {
      for r in range(ys.len()) {
        // above a row that streams enter, labels stay left of where the first of them comes in, moving apart to the
        // left; elsewhere they move apart to the right
        let fed = nodes.filter(m => m.col == r and links.any(l => l.to == m.id))
        let bound = if side == "above" and fed.len() > 0 {
          calc.min(..fed.map(m => x0 + pos.at(m.id).y)) - 4pt
        } else { none }
        let fixed = outside.filter(o => o.side == side and o.row == r and o.start != none)
        let group = outside.filter(o => o.side == side and o.row == r and o.start == none).sorted(key: o => o.cx)
        if bound != none { group = group.rev() }
        let items = group.map(o => {
          let b = stacked(o.body, o.ink)
          let w = calc.min(measure(b).width, lw)
          (o: o, b: block(width: w, b), w: w)
        })
        // where each label starts: against the bound, one after another leftward; elsewhere labels that would overlap
        // gather into a run, 5pt apart, centred on the middle of the bars they name
        let lxs = ()
        if bound != none {
          let end = bound + 5pt
          for it in items {
            let lx = calc.min(it.o.cx - it.w / 2, end - 5pt - it.w)
            lxs.push(lx)
            end = lx
          }
        } else {
          let width(a, z) = items.slice(a, z + 1).map(it => it.w).sum() + 5pt * (z - a)
          let runs = ()
          for (i, it) in items.enumerate() {
            runs.push((a: i, z: i, left: it.o.cx - it.w / 2))
            while runs.len() > 1 {
              let (p, c) = (runs.at(-2), runs.at(-1))
              if p.left + width(p.a, p.z) + 5pt <= c.left { break }
              let (a, z) = (p.a, c.z)
              let mid = (items.at(a).o.cx + items.at(z).o.cx) / 2
              runs = runs.slice(0, -2) + ((a: a, z: z, left: mid - width(a, z) / 2),)
            }
          }
          for run in runs {
            let x = run.left
            for i in range(run.a, run.z + 1) {
              lxs.push(x)
              x += items.at(i).w + 5pt
            }
          }
        }
        for o in fixed {
          let b = block({
            set par(leading: 0.3em)
            align(left, text(6.2pt, fill: o.ink, o.body))
          })
          let w = calc.min(measure(b).width, lw)
          items.push((o: o, b: block(width: w, b), w: w))
          lxs.push(o.start)
        }
        for (it, lx) in items.zip(lxs) {
          let (o, b, w) = (it.o, it.b, it.w)
          let h = measure(b).height
          let y = ys.at(r)
          // (below a middle row, under its share labels)
          let ly = if side == "above" { y - 5pt - h } else if shares and r < last-row { y + jw + 11pt } else {
            y + jw + 5pt
          }
          out += place(dx: lx, dy: ly, b)
          (lo, hi) = (calc.min(lo, lx), calc.max(hi, lx + w))
          if o.start == none and calc.abs(lx + w / 2 - o.cx) > o.half {
            let (ya, yb) = if side == "above" { (y, ly + h + 0.5pt) } else { (y + jw, ly - 0.5pt) }
            out += place(line(start: (o.cx, ya), end: (lx + w / 2, yb), stroke: 0.4pt + luma(140)))
          }
        }
      }
    }
    // (fit: a little room at each side, for the streams' curves)
    let (lo, hi) = if fit { (lo - 2pt, hi + 2pt) } else { (0pt, W) }
    if head != none {
      out += place(dx: lo, dy: 0pt, head)
      hi = calc.max(hi, lo + measure(box(head)).width)
    }
    // a thick arrow from s to t, curved by the control points c1 and c2 (a cubic curve), with a filled head at t that
    // points along the curve's end
    let arrow-ink = box-c
    let arrow(s, c1, c2, t) = {
      let (dx, dy) = (t.at(0) - c2.at(0), t.at(1) - c2.at(1))
      let n = calc.sqrt(calc.pow(dx.pt(), 2) + calc.pow(dy.pt(), 2))
      let (ux, uy) = (dx.pt() / n, dy.pt() / n)
      let (L, B) = (6, 3.6) // the head's length and half-width, pt
      let base = (t.at(0) - ux * L * 1pt, t.at(1) - uy * L * 1pt)
      place(curve(
        stroke: (paint: arrow-ink, thickness: 2pt, cap: "round"),
        curve.move(s),
        curve.cubic(c1, c2, base),
      ))
      place(polygon(
        fill: arrow-ink,
        t,
        (base.at(0) - uy * B * 1pt, base.at(1) + ux * B * 1pt),
        (base.at(0) + uy * B * 1pt, base.at(1) - ux * B * 1pt),
      ))
    }
    // one arrow from the amount (s) to the box's top (t), the label centred on it. t: the middle of the
    // part of the box's top that nothing above reaches (from its left edge to free-z), but no further left than keeps
    // the label right of the drawing's left edge
    for ar in arrows {
      let (cx, cy) = (lo + head-from.at(0), head-from.at(1))
      // (the tip a little above the box's dotted outline)
      let ty = ar.top - 3.5pt
      let tx = calc.max((ar.a + ar.free-z) / 2, 2 * (lo + ar.lw / 2) - cx)
      // the start: on the line from the aiming point, at the starting height
      let sy = head-from.at(2)
      let sx = cx + (tx - cx) * ((sy - cy) / (ty - cy))
      // one arrow the whole way, a gentle S: it leaves the amount steeply, crosses over, and comes down onto the box
      // straight, so that its head points into the box. The label sits over its middle on a white ground that hides
      // the arrow behind it (the charts are always on white, the web page's included).
      let (dx, dy) = (tx - sx, ty - sy)
      let c1 = (sx + 0.25 * dx, sy + 0.4 * dy)
      let c2 = (tx - 0.08 * dx, ty - 0.35 * dy)
      out += arrow((sx, sy), c1, c2, (tx, ty))
      // the curve's middle (a cubic's point halfway along: an eighth of each end and three eighths of each control)
      let (mx, my) = ((sx + tx + 3 * (c1.at(0) + c2.at(0))) / 8, (sy + ty + 3 * (c1.at(1) + c2.at(1))) / 8)
      let pad = 4pt
      out += place(dx: mx - ar.lw / 2 - pad, dy: my - ar.lh / 2 - pad, box(fill: white, inset: pad, radius: 2pt, ar.lab))
      hi = calc.max(hi, mx + ar.lw / 2 + pad)
    }
    box(width: hi - lo, height: ys.last() + jw + bottom, place(dx: -lo, block(width: W, height: 100%, out)))
  }
}

// ---------- tile layout ----------
// The "at a glance" tiles: two columns in the PDF; on the web page each tile is its own picture,
// so that a phone shows them one under another. Each tile is as tall as its content, centred in its cell.
// A tile given as grid.cell(rowspan: 2, ..) spans two rows (glance-charts.typ, stacked); on the web page it is
// wrapped in a .tile-tall (site/critical.css).
#let tilegrid(..tiles) = context if target() == "html" {
  html.elem(
    "div",
    attrs: (class: "tiles"),
    tiles
      .pos()
      .map(t => if t.func() == grid.cell {
        html.elem("div", attrs: (class: "tile-tall"), html.frame(block(width: 238pt, t.body)))
      } else { html.frame(block(width: 238pt, t)) })
      .join(),
  )
} else {
  grid(columns: (1fr, 1fr), gutter: 6pt, align: horizon, ..tiles)
}
// The same tiles laid out by column: each argument is one column's tiles, top to bottom, e.g.
// tilecolumns((a, b), (c, d)) puts b under a on the left and d under c on the right. A phone, which shows one column,
// reads them in that order: a, b, c, d. Tiles are stacked as they come, so a two-row tile (grid.cell) needs no span.
#let tilecolumns(..cols) = {
  let bare(t) = if t.func() == grid.cell { t.body } else { t }
  context if target() == "html" {
    html.elem(
      "div",
      attrs: (class: "tiles"),
      cols.pos().map(c => html.elem("div", attrs: (class: "tile-col"), c.map(t => html.frame(block(width: 238pt, bare(t)))).join())).join(),
    )
  } else {
    grid(columns: (1fr, 1fr), gutter: 6pt, ..cols.pos().map(c => stack(spacing: 6pt, ..c.map(bare))))
  }
}

// ---------- charts of side-by-side panels ----------
// A chart whose panels a phone should show one under another: panels(title, unit, ..tiles) is a description, not
// content; panels-pdf() lays it out (title, the tiles two to a row, the footer). On the web page (panels-html(), and
// toggle() when given one) each tile is its own picture in a .tiles grid (one column on a phone, two on a wider
// screen; site/critical.css), drawn at tile-width and scaled to fit, with the title as text above and the footer as a
// small picture below. Each tile still opens full screen when tapped.
// columns: panels to a row in the PDF (1: one under another, centred, for panels too wide to pair).
// pdf-columns: the PDF's columns, when they differ from the web page's (columns)
#let panels(title, unit, foot: none, tile-width: 238pt, row-gutter: 6pt, columns: 2, pdf-columns: none, ..tiles) = (
  kind: "panels",
  title: title,
  unit: unit,
  foot: foot,
  tiles: tiles.pos(),
  tile-width: tile-width,
  row-gutter: row-gutter,
  columns: columns,
  pdf-columns: if pdf-columns == none { columns } else { pdf-columns },
)
#let pdf-columns(P) = P.at("pdf-columns", default: P.at("columns", default: 2))
#let is-panels(x) = type(x) == dictionary and x.at("kind", default: none) == "panels"
#let panels-pdf(P) = {
  let n = pdf-columns(P)
  if n == 1 {
    // one under another, each kept whole, the title with the first and the footer with the last (so that a page
    // break between panels leaves neither alone)
    let k = P.tiles.len()
    for (i, t) in P.tiles.enumerate() {
      block(breakable: false, width: 100%, {
        if i == 0 { charttitle(P.title, P.unit) } else { v(P.row-gutter) }
        align(center, t)
        if i == k - 1 { P.foot }
      })
    }
  } else {
    charttitle(P.title, P.unit)
    set align(left)
    // Panels set in columns only for the PDF (pdf-columns) are centred in theirs, and shrunk, all by the same factor
    // (so that they stay on one scale), if the widest is wider than its column.
    let fitted = P.at("pdf-columns", default: none) != P.at("columns", default: 2)
    let gutter = 10pt
    layout(size => context {
      let col = (size.width - gutter * (n - 1)) / n
      let s = if fitted { calc.min(1, col / calc.max(..P.tiles.map(t => measure(t).width))) } else { 1 }
      let tile(t) = if not fitted { t } else if s < 1 { align(center, scale(s * 100%, reflow: true, t)) } else {
        align(center, t)
      }
      grid(columns: (1fr,) * n, column-gutter: gutter, row-gutter: P.row-gutter, align: top, ..P.tiles.map(tile))
    })
    P.foot
  }
}
// On the web page each panel is a chart of its own: its own picture, sized to what it draws, with the footer (the
// colour key) under it, so that it reads on its own wherever the grid puts it.
// Panels one under another (columns: 1) stay so on a wide screen, centred, each card no wider than its drawing.
#let panels-html(P) = html.elem("div", attrs: (class: "panels"), {
  charttitle(P.title, P.unit)
  let single = P.at("columns", default: 2) == 1
  // (a card's drawn width, inset included, in CSS px, plus its padding and border: the panel's own width, which may
  // be narrower than tile-width)
  let card(w) = "max-width: calc(" + str(calc.round((w + 8pt).pt() * 4 / 3)) + "px + 0.8rem + 2px)"
  html.elem("div", attrs: (class: "tiles panel-tiles" + if single { " panel-single" } else { "" }), P.tiles.map(t => context html.elem(
    "div",
    attrs: (
      class: "chart-frame fits",
      tabindex: "0",
      title: "Tap to enlarge",
      ..if single { (style: card(measure(t).width)) },
    ),
    // a small margin, so that no label or key at the chart's edge is cut off
    html.frame(box(inset: 4pt, {
      t
      if P.foot != none { block(width: P.tile-width, P.foot) }
    })),
  )).join())
})

// ---------- toggle displays ----------
// A chart with a second, more detailed view. On the web page the main view shows with a button that swaps in the
// detailed one (a checkbox styled as a button: no script needed; see site/style.css); in the PDF the two are stacked,
// and the figure may break between them. `id` names the pair on the web page (unique on the page); `show-label` and
// `hide-label` are the button's text in each state. Each view is a chart drawn at the PDF's text width.
// A figure whose body is a toggle is recognised by is-toggle() (the report's figure show rule). Either view may be a
// chart of panels (panels() above), which a phone shows one panel under another.
#let toggle(id, show-label, hide-label, main, detail, gap: 16pt) = [#metadata("toggle")#context if target() == "html" {
    let frame(view) = if is-panels(view) { panels-html(view) } else {
      html.elem(
        "div",
        attrs: (class: "chart-frame", tabindex: "0", title: "Tap to enlarge"),
        html.frame(block(width: TW, view)),
      )
    }
    html.elem("div", attrs: (class: "toggle"), {
      html.elem("input", attrs: (type: "checkbox", id: "toggle-" + id, class: "toggle-input"))
      html.elem("label", attrs: ("for": "toggle-" + id, class: "toggle-button"), {
        html.elem("span", attrs: (class: "toggle-show"), show-label)
        html.elem("span", attrs: (class: "toggle-hide"), hide-label)
      })
      html.elem("div", attrs: (class: "toggle-view toggle-main"), frame(main))
      html.elem("div", attrs: (class: "toggle-view toggle-detail"), frame(detail))
    })
  } else {
    let view(v) = if is-panels(v) { panels-pdf(v) } else { v }
    // (panels one under another may break across pages between panels, each panel kept whole)
    let breaks(v) = is-panels(v) and pdf-columns(v) == 1
    block(breakable: breaks(main), view(main))
    v(gap)
    block(breakable: breaks(detail), view(detail))
  }]
#let is-toggle(body) = (
  body.has("children") and body.children.any(c => c.func() == metadata and c.value == "toggle")
)

// A section's two versions, each of text, figures and tables: on the web page the main one shows with a button that
// swaps in the other (the same checkbox button as toggle() above), so the section and figure numbers stay as they are;
// in the PDF the two follow each other, the second under an unnumbered heading, `detail-title`.
#let toggle-section(id, show-label, hide-label, main, detail, detail-title: none) = context if target() == "html" {
  html.elem("div", attrs: (class: "toggle toggle-section"), {
    html.elem("input", attrs: (type: "checkbox", id: "toggle-" + id, class: "toggle-input"))
    html.elem("label", attrs: ("for": "toggle-" + id, class: "toggle-button"), {
      html.elem("span", attrs: (class: "toggle-show"), show-label)
      html.elem("span", attrs: (class: "toggle-hide"), hide-label)
    })
    html.elem("div", attrs: (class: "toggle-view toggle-main"), main)
    html.elem("div", attrs: (class: "toggle-view toggle-detail"), detail)
  })
} else {
  main
  if detail-title != none { heading(level: 3, numbering: none, outlined: false, detail-title) }
  detail
}
