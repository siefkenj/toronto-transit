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
#let usd(x, dec: 0) = "$" + fmt(x, dec: dec)
#let r10(x) = calc.round(x / 10) * 10
#let usd10(x) = usd(r10(x))
#let pct(x) = fmt(x * 100) + "%"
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
#let pm(lo, hi) = "−" + usd(calc.abs(lo)) + " / +" + usd(hi)

// ---------- colours ----------
#let ttc = rgb("#00853f") // Line 2 green
#let l1c = rgb("#b58900") // Line 1 (dark gold for legibility)
#let gdc = rgb("#8b4513") // Gardiner–DVP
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
#let charttitle(main, unit) = context if target() == "html" {
  html.elem("p", attrs: (class: "chart-title"), {
    html.elem("strong", main)
    html.elem("span", unit)
  })
} else {
  align(center, block(below: 16pt, text(font: "Fira Sans")[
    #text(9pt, weight: "semibold", main) \
    #text(7.5pt, fill: luma(90), unit)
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
// Alluvial (Sankey) diagram. nodes: (id, col, val, fill, lab, lines); links: (from, to, val, fill).
// Each column is stacked in the order given and centred; bands leave and enter each node in the order the links are listed.
// Where each node sits: top and height, column by column (shared with the side panels below).
// A node with `detached: true` is pinned to the bottom of its column, below a wider gap (dgap), so that a stream of
// detached nodes runs level across the diagram, apart from the rest, which is centred in the space above it.
// `gap` is the space between a column's nodes: one length for every column, or an array with one per column.
#let alluvial-pos(nodes, ncols, k, H, gap: 6pt, minh: 1.4pt, dgap: 18pt) = {
  let pos = (:)
  let gaps = gap
  for c in range(ncols) {
    let gap = if type(gaps) == array { gaps.at(c) } else { gaps }
    let det = nodes.filter(n => n.col == c and n.at("detached", default: false))
    let dh = det.map(n => calc.max(n.val * k, minh)).sum(default: 0pt)
    let yd = H - dh
    for n in det {
      let h = calc.max(n.val * k, minh)
      pos.insert(n.id, (y: yd, h: h, out: 0pt, inn: 0pt))
      yd += h
    }
    let top = if det.len() > 0 { H - dh - dgap } else { H }
    let col = nodes.filter(n => n.col == c and not n.at("detached", default: false))
    let tot = (
      col.map(n => calc.max(n.val * k, minh)).sum(default: 0pt) + gap * calc.max(col.len() - 1, 0)
    )
    let y = (top - tot) / 2
    for n in col {
      let h = calc.max(n.val * k, minh)
      pos.insert(n.id, (y: y, h: h, out: 0pt, inn: 0pt))
      y += h + gap
    }
  }
  pos
}
// A link with `dashed: true` is an add-on: its band gets a dashed outline, and the parts of its two nodes it
// touches are drawn light with a dashed outline. A node with `dashed: true` is drawn that way whole. A junction's
// inside label sits on its solid part (dashed add-ons are listed last, so they sit at the bottom).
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
  dgap: 18pt,
  dash-lighten: 70%, // how pale dashed nodes are; below 40% they are dark enough for white labels
  band-min: 60%, // the least a band may thin, measured square to its path, where it runs steep
) = {
  let pos = alluvial-pos(nodes, xs.len(), k, H, gap: gap, minh: minh, dgap: dgap)
  let junction(id) = links.any(l => l.to == id) and links.any(l => l.from == id)
  // a node that gives its name and amount apart (`name`, `amt`) carries its amount on the bar, so it is drawn as
  // wide as a junction
  let split(n) = "amt" in n and "name" in n
  let width(id) = if junction(id) or split(nodes.find(n => n.id == id)) { jw } else { nw }
  let ink = luma(25)
  set text(font: "Fira Sans")
  let pale = dash-lighten >= 40%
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
      let dashed = l.at("dashed", default: false)
      if dashed {
        marks.push((col: s.col, id: s.id, y: y0, h: th, c: s.fill))
        marks.push((col: t.col, id: t.id, y: y1, h: th, c: t.fill))
        for id in (s.id, t.id) { dh.insert(id, dh.at(id, default: 0pt) + th / 2) }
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
    for m in marks {
      place(dx: xs.at(m.col), dy: m.y, rect(width: width(m.id), height: m.h, ..dashed-box(m.c)))
    }
    // a junction's solid part: its height less the dashed add-on at its bottom (each dashed link counted once
    // on each side, so halved above)
    let solid(id) = if nodes.find(n => n.id == id).at("dashed", default: false) { pos.at(id).h } else {
      pos.at(id).h - dh.at(id, default: 0pt)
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
        if n.at("lab-dashed", default: false) and dh.at(n.id, default: 0pt) > 0pt {
          // labelled on its light, dashed part, in dark ink
          place(dx: xs.at(c), dy: p.y + solid(n.id), box(width: width(n.id), height: dh.at(n.id), align(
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
          let up = n.at("above", default: false)
          let lh = (if split(n) { 1 } else { n.at("lines", default: 2) }) * 7.2pt
          place(dx: xs.at(c) + jw / 2 - 40pt, dy: if up { p.y - lh - 1.5pt } else { p.y + p.h + 1.5pt }, box(width: 80pt, {
            set par(leading: 0.3em)
            align(center, text(6.2pt, fill: ink, if split(n) { n.name } else { n.lab }))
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

// ---------- tile layout ----------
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

// ---------- charts of side-by-side panels ----------
// A chart whose panels a phone should show one under another: panels(title, unit, ..tiles) is a description, not
// content; panels-pdf() lays it out (title, the tiles two to a row, the footer). On the web page (panels-html(), and
// toggle() when given one) each tile is its own picture in a .tiles grid (one column on a phone, two on a wider
// screen; site/critical.css), drawn at tile-width and scaled to fit, with the title as text above and the footer as a
// small picture below. Each tile still opens full screen when tapped.
#let panels(title, unit, foot: none, tile-width: 238pt, row-gutter: 6pt, ..tiles) = (
  kind: "panels",
  title: title,
  unit: unit,
  foot: foot,
  tiles: tiles.pos(),
  tile-width: tile-width,
  row-gutter: row-gutter,
)
#let is-panels(x) = type(x) == dictionary and x.at("kind", default: none) == "panels"
#let panels-pdf(P) = {
  charttitle(P.title, P.unit)
  set align(left)
  grid(columns: (1fr, 1fr), column-gutter: 10pt, row-gutter: P.row-gutter, align: top, ..P.tiles)
  P.foot
}
// On the web page each panel is a chart of its own: its own picture, sized to what it draws, with the footer (the
// colour key) under it, so that it reads on its own wherever the grid puts it.
#let panels-html(P) = html.elem("div", attrs: (class: "panels"), {
  charttitle(P.title, P.unit)
  html.elem("div", attrs: (class: "tiles panel-tiles"), P.tiles.map(t => html.elem(
    "div",
    attrs: (class: "chart-frame fits", tabindex: "0", title: "Tap to enlarge"),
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
    block(breakable: false, view(main))
    v(gap)
    block(breakable: false, view(detail))
  }]
#let is-toggle(body) = (
  body.has("children") and body.children.any(c => c.func() == metadata and c.value == "toggle")
)
