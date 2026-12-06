// Planned subway closures and slow zones, 2016-2026: the trips they affected, and how many there were (counts and
// hours, not weighted by riders). Reads data-analysis/output/disruptions.json
// (run data-analysis/disruptions.py). Build from the repository root:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/disruptions-chart.typ  (also -f svg / -f png)
#let d = json("../data-analysis/output/disruptions.json")
#let years = d.years
#let by = d.by_year

// Categorical order (validated: dataviz validate_palette.js, light surface): blue, orange, purple, teal.
#let kinds = (
  (key: (("full_weekend_M", "FW"),), label: "Full-weekend closures", col: rgb("#2b62b0")),
  (key: (("early_closure_M", "EA"),), label: "Early weeknight closures (from 11 p.m.)", col: rgb("#c97d12")),
  (key: (("multi_day_M", "MD"),), label: "4- and 10-day closures", col: rgb("#7a5195")),
  (key: (("single_day_M", "SD"), ("late_opening_M", "LO")), label: "Single days and late Sunday openings", col: rgb("#2a9d8f")),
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
#let panel(title, unit, ymax, step, segs, note: none, ph: 5.2cm, dec: auto) = {
  let dec = if dec == auto { if ymax > 50 { 0 } else { 1 } } else { dec }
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
        place(dx: x - 6pt, dy: yof(base) - 11pt, box(width: bw + 12pt, align(center, text(7pt, fill: luma(30), fmt(base, dec: dec)))))
      }
      place(dx: lm + slot * k, dy: ph + 4pt, box(width: slot, align(center, text(7.5pt, fill: ink2, str(y)))))
    }
    if note != none { place(dx: lm + 6pt, dy: 4pt, box(width: slot * 6.5, text(7.5pt, fill: ink2, note))) }
  })
}

#let swatch(c, hat: false) = box(baseline: 1.5pt, rect(width: 9pt, height: 9pt, radius: 1.5pt,
  fill: if hat { hatch(c) } else { c }, stroke: if hat { 0.5pt + c } else { none }))

// Hatched: a part of the year taken from the TTC's plan rather than from what took place.
#let planned(y, code) = code in d.planned_kinds.at(str(y), default: ())

#set page(width: 17cm, height: auto, margin: (x: 0.8cm, y: 0.8cm), fill: surface)
#set text(font: "Fira Sans", size: 8pt, fill: luma(40))

#let codes = kinds.map(k => (codes: k.key.map(x => x.at(1)), label: k.label, col: k.col))
#let by-code(y, field, cs, col) = cs.map(c => (by.at(str(y)).at(field).at(c), col, planned(y, c)))

// A panel's legend: its own colours, then what hatching means there.
#let plan-note = [Hatched: from the TTC's plan (no year-end review yet for 2025). 2026 runs to 29 November]
#let zone-note = [Hatched: 2023 is estimated; 2026 runs to 29 November]
#let legend(entries, hatched) = {
  v(2pt)
  grid(columns: 2, column-gutter: 14pt, row-gutter: 4pt,
    ..entries.map(((col, label)) => [#swatch(col) #h(2pt) #label]),
    grid.cell(colspan: 2, x: 0)[#swatch(luma(110), hat: true) #h(2pt) #hatched])
  v(10pt)
}
#let kind-legend(ks) = legend(ks.map(k => (k.col, k.label)), plan-note)
#let zone-legend = legend(((slow-col, [Reduced speed zones, as listed on the TTC's page]),), zone-note)

#align(left, text(11pt, weight: "semibold", fill: luma(15))[TTC subway trips hit by planned closures and slow zones, 2016–2026])
#v(-4pt)
#text(8pt, fill: ink2)[Trips (per line) whose route used a closed section, or passed through at least one reduced speed zone in its direction of travel. Estimated from TTC station ridership, closure plans and reviews, and the TTC's reduced-speed-zone page.]
#v(6pt)

#panel([Planned closures], [millions of trips a year on the closed sections], 14, 2, y => kinds.map(k =>
  k.key.map(((x, code)) => (by.at(str(y)).at(x), k.col, planned(y, code)))).flatten().chunks(3))
#kind-legend(kinds)

#panel([Reduced speed zones (slow zones)], [millions of trips a year through at least one zone], 160, 40, y => {
  let b = by.at(str(y))
  ((b.slow_zone_M, slow-col, b.slow_zone_estimated or y == 2026),)
}, note: [Not published before 2023. 2023 is estimated (no archived list); 2026 runs to 29 November, holding the last snapshot (30 October).])
#zone-legend
#text(7.5pt, fill: ink2)[Share of all subway line trips crossing at least one zone: #years.filter(y => by.at(str(y)).slow_zone_M > 0).map(y => [#y #fmt(100 * by.at(str(y)).slow_zone_M / by.at(str(y)).line_trips_M * 365 / by.at(str(y)).days_counted, dec: 0)%]).join(", ").]

#v(14pt)
#line(length: 100%, stroke: 0.5pt + luma(200))
#v(4pt)
#align(left, text(11pt, weight: "semibold", fill: luma(15))[How many closures and slow zones, not how many riders])
#v(-4pt)
#text(8pt, fill: ink2)[Counts of planned closures by type, the hours of subway service they took, and the slow zones in place.]
#v(6pt)

// Weekends, single days, late openings and multi-day closures: closures a year. Early closures are nights, on their own.
#let day-kinds = codes.filter(k => "EA" not in k.codes)
#panel([Weekend, single-day and multi-day closures], [closures a year; a weekend that closes both lines counts twice],
  50, 10, dec: 0, y => day-kinds.map(k => by-code(y, "closures_n", k.codes, k.col)).flatten().chunks(3))
#kind-legend(day-kinds)

#let ea = codes.find(k => "EA" in k.codes)
#panel([Early weeknight closures], [nights a year a section closed at 11 p.m.], 250, 50, dec: 0, ph: 3.6cm,
  y => by-code(y, "closures_n", ea.codes, ea.col),
  note: [Tried on 8 nights in late 2018 (not shown); used from 2019.])
#kind-legend((ea,))

#panel([Hours of service lost to closures], [hours a year that a section of line was closed, whatever its length],
  2500, 500, dec: 0, y => codes.map(k => by-code(y, "closure_hours", k.codes, k.col)).flatten().chunks(3))
#kind-legend(codes)

#panel([Reduced speed zones (slow zones)], [average number in place; each direction of a zone counts once], 15, 5,
  ph: 3.6cm, y => {
    let b = by.at(str(y))
    ((b.slow_zone_days / b.days_counted, slow-col, b.slow_zone_estimated or y == 2026),)
  }, note: [Not published before 2023; 2023 is estimated (no archived list). 2026 runs to 29 November.])
#zone-legend

#v(8pt)
#text(7pt, fill: luma(100))[
  *How it is estimated.* Trips between two stations on a line are taken as proportional to both stations' published weekday usage, with a distance decay set so trips average #fmt(d.trip_km.l1, dec: 1) km on Line 1 and #fmt(d.trip_km.l2, dec: 1) km on Line 2 (as in the cost report, fitted to the 2016 cordon counts). Weekday totals are moved year to year with the TTC's subway passengers; Saturdays are #fmt(100 * d.dayfactor_pre.sat, dec: 0)% and Sundays #fmt(100 * d.dayfactor_pre.sun, dec: 0)% of a weekday before 2020, #fmt(100 * d.dayfactor_now.sat, dec: 0)% and #fmt(100 * d.dayfactor_now.sun, dec: 0)% since (TTC CEO's Report). Where closures fell comes from blogTO's announcements of each closure (2018–19, 2021–26; #d.blogto_closures.len() closures read from 379 articles) or the TTC Board's yearly forecasts (2016–17, 2020); how many there were comes from the TTC's yearly reviews where published (to 2024), otherwise from blogTO. Assumed: #fmt(100 * d.late_share, dec: 0)% of weekday trips start after 11 p.m.; #fmt(100 * d.lo_share, dec: 0)% of Sunday trips before noon. Slow zones are as listed on the TTC's page in #d.snapshots.len() Wayback Machine snapshots (up to #calc.max(..d.snapshots.map(s => s.zones)) at once, each direction counted); the TTC reported a peak of 34 elsewhere in summer 2024, so 2023–24 may be a little low. Trips are counted on each line used, and both ways of a return journey count. Sources and code: data-analysis/disruptions.py.
]
#v(4pt)
#text(7pt, fill: luma(100))[
  *How it is counted.* Closures by type come from the TTC's yearly reviews of what took place (to 2024) and from blogTO's announcements of each closure (2019 full weekends; 2025 and 2026); early closures and late openings in 2025–26 are the TTC's plan (2026 pro-rated to 29 November). For 2016 and 2017 the TTC gave only a total of "closures", shown here as full weekends. Hours: the subway runs #d.service_hours.wkd hours on weekdays and Saturdays and #d.service_hours.sun on Sundays (6 a.m., or 8 a.m. on Sundays, to 2 a.m.; TTC), so a full weekend takes #d.closure_hours_each.FW hours, a single day #d.closure_hours_each.SD, a late opening #d.closure_hours_each.LO (8 a.m. to noon) and an early closure #d.closure_hours_each.EA (11 p.m. to 2 a.m.); the 4- and 10-day closures of 2020–21 take their full days. Each closure counts once on each line it closes, whatever the length of the section. Slow zones are as listed on the TTC's page (#d.snapshots.len() Wayback Machine snapshots); in 2024 the page listed a few fewer than the TTC reported elsewhere, so 2023–24 may be a little low. Sources and code: data-analysis/disruptions.py.
]
