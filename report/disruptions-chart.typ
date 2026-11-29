// Subway trips affected by planned closures and slow zones, 2016-2026. Reads data-analysis/output/disruptions.json
// (run data-analysis/disruptions.py). Build from the repository root:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/disruptions-chart.typ  (also -f svg / -f png)
#let d = json("/data-analysis/output/disruptions.json")
#let years = d.years
#let by = d.by_year

#set page(width: 17cm, height: auto, margin: (x: 0.8cm, y: 0.8cm), fill: rgb("#fcfcfb"))
#set text(font: "Fira Sans", size: 8pt, fill: luma(40))

// Categorical order (validated: dataviz validate_palette.js, light surface): blue, orange, purple, teal.
#let kinds = (
  (key: ("full_weekend_M",), label: "Full-weekend closures", col: rgb("#2b62b0")),
  (key: ("early_closure_M",), label: "Early weeknight closures (from 11 p.m.)", col: rgb("#c97d12")),
  (key: ("multi_day_M",), label: "4- and 10-day closures", col: rgb("#7a5195")),
  (key: ("single_day_M", "late_opening_M"), label: "Single days and late Sunday openings", col: rgb("#2a9d8f")),
)
#let slow-col = rgb("#3a4a5c")
#let ink2 = luma(90)
#let grid-col = luma(225)
#let surface = rgb("#fcfcfb")

// Planned, estimated or part-year values: the same hue, hatched on a pale tint.
#let hatch(c) = tiling(size: (4pt, 4pt), {
  place(rect(width: 4pt, height: 4pt, fill: c.lighten(78%)))
  place(line(start: (0pt, 4pt), end: (4pt, 0pt), stroke: 1.1pt + c))
})

#let fmt(v, dec: 1) = {
  let s = str(calc.round(v, digits: dec))
  if dec > 0 and not s.contains(".") { s + ".0" } else { s }
}

// One panel: stacked bars per year. segs(y) -> array of (value, colour, hatched); labels the total above each bar.
#let panel(title, unit, ymax, step, segs, note: none, ph: 5.2cm) = {
  let w = 15.4cm
  let lm = 0.9cm
  let pw = w - lm
  let n = years.len()
  let slot = pw / n
  let bw = slot * 0.58
  let yof(v) = ph - ph * v / ymax
  block(below: 12pt, {
    text(9pt, weight: "semibold", fill: luma(20), title)
    h(6pt)
    text(7.5pt, fill: ink2, unit)
  })
  box(width: w, height: ph + 0.55cm, {
    // grid and y labels
    let v = 0
    while v <= ymax {
      place(dx: lm, dy: yof(v), line(length: pw, stroke: (if v == 0 { 0.6pt + luma(150) } else { 0.4pt + grid-col })))
      place(dx: 0pt, dy: yof(v) - 4pt, box(width: lm - 5pt, align(right, text(7pt, fill: ink2, fmt(v, dec: 0)))))
      v += step
    }
    for (k, y) in years.enumerate() {
      let x = lm + slot * k + (slot - bw) / 2
      let base = 0.0
      let parts = segs(y).filter(p => p.at(0) > 0)
      for (m, p) in parts.enumerate() {
        let (val, c, hat) = p
        let top = m == parts.len() - 1
        let hh = ph * val / ymax
        // 1pt surface gap between stacked segments; a rounded end on the top segment only
        let gap = if m > 0 { 1pt } else { 0pt }
        place(dx: x, dy: yof(base + val), rect(width: bw, height: calc.max(hh - gap, 0.4pt),
          fill: if hat { hatch(c) } else { c }, stroke: if hat { 0.5pt + c } else { none },
          radius: if top { (top-left: 2pt, top-right: 2pt) } else { 0pt }))
        base += val
      }
      if base > 0 {
        place(dx: x - 6pt, dy: yof(base) - 11pt, box(width: bw + 12pt, align(center, text(7pt, fill: luma(30), fmt(base, dec: if ymax > 50 { 0 } else { 1 })))))
      }
      place(dx: lm + slot * k, dy: ph + 4pt, box(width: slot, align(center, text(7.5pt, fill: ink2, str(y)))))
    }
    if note != none { place(dx: lm + 6pt, dy: 4pt, box(width: slot * 6.5, text(7.5pt, fill: ink2, note))) }
  })
}

#let swatch(c, hat: false) = box(baseline: 1.5pt, rect(width: 9pt, height: 9pt, radius: 1.5pt,
  fill: if hat { hatch(c) } else { c }, stroke: if hat { 0.5pt + c } else { none }))

#align(left, text(11pt, weight: "semibold", fill: luma(15))[TTC subway trips hit by planned closures and slow zones, 2016–2026])
#v(-4pt)
#text(8pt, fill: ink2)[Trips (per line) whose route used a closed section, or passed through at least one reduced speed zone in its direction of travel. Estimated from TTC station ridership, closure plans and reviews, and the TTC's reduced-speed-zone page.]
#v(6pt)

#let planned(y) = d.basis.at(str(y)) != "actual"
#panel([Planned closures], [millions of trips a year on the closed sections], 14, 2, y => kinds.map(k =>
  (k.key.map(x => by.at(str(y)).at(x)).sum(), k.col, planned(y))))
#v(2pt)
#grid(columns: 2, column-gutter: 14pt, row-gutter: 4pt,
  ..kinds.map(k => [#swatch(k.col) #h(2pt) #k.label]),
  grid.cell(colspan: 2)[#swatch(luma(110), hat: true) #h(2pt) Hatched: 2025 is the TTC's plan (no year-end review yet); 2026 is its preliminary plan],
)
#v(10pt)

#panel([Reduced speed zones (slow zones)], [millions of trips a year through at least one zone], 160, 40, y => {
  let b = by.at(str(y))
  ((b.slow_zone_M, slow-col, b.slow_zone_estimated or y == 2026),)
}, note: [Not published before 2023. 2023 is estimated (no archived list); 2026 runs to the last snapshot, 30 October, then holds that list.])
#v(2pt)
#text(7.5pt, fill: ink2)[Average zones in place: #years.filter(y => by.at(str(y)).slow_zone_M > 0).map(y => [#y #fmt(by.at(str(y)).slow_zone_days / 365)]).join(", "). Share of all subway line trips crossing one: #years.filter(y => by.at(str(y)).slow_zone_M > 0).map(y => [#y #fmt(100 * by.at(str(y)).slow_zone_M / by.at(str(y)).line_trips_M, dec: 0)%]).join(", ").]

#v(8pt)
#text(7pt, fill: luma(100))[
  *How it is estimated.* Trips between two stations on a line are taken as proportional to both stations' published weekday usage, with a distance decay set so trips average 9.0 km on Line 1 and 7.5 km on Line 2 (as in the cost report). Weekday totals are moved year to year with the TTC's subway passengers; Saturdays are #fmt(100 * d.dayfactor_pre.sat, dec: 0)% and Sundays #fmt(100 * d.dayfactor_pre.sun, dec: 0)% of a weekday before 2020, #fmt(100 * d.dayfactor_now.sat, dec: 0)% and #fmt(100 * d.dayfactor_now.sun, dec: 0)% since (TTC CEO's Report). Closure sections come from each year's Board forecast, scaled to the year's actual counts. Assumed: #fmt(100 * d.late_share, dec: 0)% of weekday trips start after 11 p.m.; #fmt(100 * d.lo_share, dec: 0)% of Sunday trips before noon. Slow zones are as listed on the TTC's page in 69 Wayback Machine snapshots; in 2024 the page listed fewer zones than the TTC reported elsewhere (a peak of 34 that summer), so 2023–24 are likely low. Trips are counted on each line used, and both ways of a return journey count. Sources and code: disruptions.py.
]
