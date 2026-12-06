// Three figures of the report, and the tiles they are made of: in "Usage", use and footprint of the subways and the
// expressways together (@fig-glance-pair) and of the four corridors (@fig-glance); in "Commuter Costs", cost and time
// (@fig-glance2). The report imports glance-pair-chart(), glance-use-chart() and glance-cost-chart() and adds the
// captions; compiling this file on its own shows all three, for editing:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/graphics/glance-charts.typ
// (or open it in the Tinymist preview). Reads data-analysis/output/ (run data-analysis/run_all.py).
#import "../lib.typ": *
#let d = output("model")
#let L1 = d.l1
#let L = d.l2
#let H = d.h401
#let G = d.gdvp
#let RY = d.rider_year_trips
#let BT = output("backtest")
#let MC = BT.mc
#let HRG = output("hourly")
#let TR = output("trips") // trips per hour (@fig-hourly-total, @fig-hourly)
#let LJ = output("linked_trips") // a trip on both lines or both expressways counted once (@journeys)
#let RH = output("ridehail")
#let TM = d.time
#let tt(t) = t.ride + t.wait

// ---------- "at a glance" tiles ----------
// A bar (v), an optional dashed extension (to ext) and an optional whisker (lo to hi): an 80% range.
// One row of a tile: the bar (solid to v, dashed to ext) with its value (an estimate: "≈") at its end, and under it the
// whisker (lo–hi) with its two ends labelled at the caps. Where either end's label does not fit, the whisker sits on
// the bar instead and the row gives the range in brackets after the value, "(uncertainty: lo–hi)". A whisker under the
// bar is named by a grey "(uncertainty)" at the row's right edge (once a row); it must fit beside the whisker's right
// label. The range in brackets is grey, as that label, with u, the unit (" M", " kg"), after its upper end.
// Call inside a context (layout); W is the whole row's width, w the bars' scale width.
#let gbar(
  v,
  vmax,
  w,
  W,
  c,
  lab,
  f,
  ext: none,
  lo: none,
  hi: none,
  lo2: none,
  hi2: none,
  ext-dash: "dashed",
  u: none,
) = {
  let x(t) = t / vmax * w
  let bh = 7.5pt
  let wy = 0pt
  let ink = 0.7pt + c.darken(45%) // a whisker drawn over its own bar: a darker shade of the bar's colour
  let small(t) = text(6.2pt, fill: luma(80), t)
  let fu(t) = if u == none { f(t) } else { [#f(t)#u] } // the upper end of a range in brackets, with its unit
  let has-w = lo != none and hi != none
  let has-w2 = lo2 != none and hi2 != none // a second, dashed whisker (around ext)
  let lo-lab = if has-w { small(f(lo)) }
  let hi-lab = if has-w { small(f(hi)) }
  let ulab = text(6.2pt, fill: luma(140))[(uncertainty)]
  let uw = measure(ulab).width
  let fits = (
    has-w
      and (x(lo) - 1.5pt - measure(lo-lab).width >= 0pt)
      and (x(hi) + 1.5pt + measure(hi-lab).width + 4pt + uw <= W)
  )
  let val = text(weight: "semibold")[≈#lab]
  let end = x(calc.max(v, if ext != none { ext } else { v }))
  let below = has-w and fits // whisker under the bar, ends labelled; else on the bar
  if has-w and not fits { end = calc.max(end, x(hi)) }
  if below { wy = bh + 3.5pt } else { wy = bh / 2 }
  let wy2 = wy + 6.5pt
  // A labelled whisker under the bar, in the bar's colour (so it is clear which bar it belongs to), with its two
  // ends' values beside the caps.
  let under(lo, hi, y, dash, tag: true) = {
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
    if tag { place(dx: W - uw, dy: y - 3pt, box(height: 6pt, align(horizon, ulab))) }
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
      // the range in brackets at the row's right edge (as the "(uncertainty)" labels): level with the bar, or under it
      // where it would run into the value
      let inline = if has-w { text(6.2pt, fill: luma(140))[(uncertainty: #f(lo)–#fu(hi))] } else {
        []
      }
      let iw = measure(inline).width
      let level = end + 3pt + measure(val).width + 4pt + iw <= W
      place(dx: end + 3pt, box(height: bh, align(horizon, val)))
      if has-w and not fits {
        place(
          dx: W - iw,
          dy: if level { 0pt } else { bh + 0.5pt },
          box(
            height: if level { bh } else { 6pt },
            align(horizon, inline),
          ),
        )
      }
      if has-w and below {
        under(lo, hi, wy, none)
      } else if has-w {
        place(dx: x(lo), dy: wy, line(length: x(hi) - x(lo), stroke: ink))
        for t in (lo, hi) {
          place(dx: x(t), dy: wy - 2.5pt, line(angle: 90deg, length: 5pt, stroke: ink))
        }
      }
      // the second whisker (a capacity's range) is tagged only when the row has no other
      if has-w2 { under(lo2, hi2, wy2, "dotted", tag: not has-w) }
    },
  )
}
// The 80% range around an estimate of grade gr, from the back-tests (@fig-grade-bars): ×/÷ e^(1.28 σ).
#let grade-factor(gr) = calc.exp(1.2816 * BT.pool.at(gr))
// The simulated 80% range of a corridor's yearly usage (q: "trips_M" or "pkm_B"), from its own inputs (@bt-totals).
#let urng(key, q, k: 1) = (lo: MC.usage.at(key).at(q).p10 * k, hi: MC.usage.at(key).at(q).p90 * k)
// Trips per day (an average weekday, trips.py): the range of the trips per year, as a share of their value.
#let day-rng(key, year-M, day) = urng(key, "trips_M", k: day / year-M)
// Measured land per km of route: the measurement's range (land.py).
#let lrng(x) = (lo: x.land_km2_per_km_range.at(0), hi: x.land_km2_per_km_range.at(1))
// The same range for the corridor's whole land (km²): per km times its length.
#let ltot(x) = (
  lo: lrng(x).lo * x.land_km2 / x.land_km2_per_km,
  hi: lrng(x).hi * x.land_km2 / x.land_km2_per_km,
)
// Land per rider-km: cm² of land per passenger-km travelled in a year (land in km², passenger-km in billions). Its
// range combines the land's range (lr) and the passenger-km's (pr), each an 80% range, as independent errors on a log
// scale. Roads: the whole road's land (all traffic) over its car occupants' passenger-km.
#let land-pkm(land, lr, pkm, pr) = {
  let v = land * 10 / pkm
  let d(a, b) = calc.abs(calc.ln(a / b))
  let sq(a, b) = calc.sqrt(calc.pow(a, 2) + calc.pow(b, 2))
  (
    v: v,
    lo: v / calc.exp(sq(d(land, lr.lo), d(pr.hi, pkm))),
    hi: v * calc.exp(sq(d(lr.hi, land), d(pkm, pr.lo))),
  )
}
#let lpk-unit = [cm² of land per passenger-km travelled in a year]
// Road travel times: the travel-time back-test.
#let trng(v) = (lo: v / BT.factors.road_time, hi: v * BT.factors.road_time)
// Subway trip times: the schedule, up to the schedule plus the average unplanned delay per trip (TTC delay log, 2019).
// Delays only ever lengthen a trip, so the range is one-sided.
#let SD = output("subway_delays")
#let drng(key, v) = (lo: v, hi: v + SD.at(key).extra_wait_min_per_trip)
// rows: array of (name, c, v, lab, ext?, lo?, hi?, wv?, mode?); mode picks the icon as in corridor-icon. With gr (the
// four corridors' grades, in row order), each row without its own lo/hi gets a whisker for its grade around wv
// (default: ext if given, else v). No badges: the whiskers show the uncertainty.
// f formats the whisker ends (without the unit, which lab carries); u is the unit after the upper end of a range in
// brackets. lw: the width of the names' column.
// The bars of a tile: a row per corridor, on the tile's own scale.
#let tile-bars(rows, gr, f, lw, u: none) = {
  layout(size => {
    // room after the longest bar for its value: 66pt, or the widest value if wider
    let vw = calc.max(66pt, ..rows.map(r => measure(text(weight: "semibold")[≈#r.lab]).width + 4pt))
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
          box(height: 7.5pt, align(horizon, text(weight: "semibold", cname(r.c, r.name, mode: r.at(
            "mode",
            default: auto,
          ))))),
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
            u: u,
          ),
        ))
        .flatten(),
    )
  })
}
// A tile's contents: its title (what is measured, and per what), its unit, its bars and its note. u: the unit after the
// upper end of a range in brackets (" M"; none where the values have none). foot: a footnote under the note, for an
// asterisk in the unit (CO2: "* Roads: cars only."). grades and height are tile's.
#let tile-content(
  title,
  unit,
  rows,
  note: none,
  foot: none,
  grades: none,
  gr: none,
  f: x => fmt(x),
  height: auto,
  lw: 40pt,
  u: none,
  table-unit: none,
) = {
  text(9pt, weight: "bold", title)
  v(-3pt)
  text(7pt, fill: luma(95), unit)
  v(3pt)
  tile-bars(rows, gr, f, lw, u: u)
  if note != none {
    v(2pt)
    text(7pt, fill: luma(70), note)
  }
  if foot != none {
    v(1pt)
    text(6.5pt, fill: luma(110), foot)
  }
}
// The rounded box of a tile.
#let tile-box(body, height: auto) = block(
  width: 100%,
  height: height,
  breakable: false,
  inset: (x: 8pt, y: 6pt),
  radius: 4pt,
  fill: luma(248),
  stroke: 0.4pt + luma(210),
  {
    set text(font: "Fira Sans", size: 7.5pt)
    set par(justify: false, leading: 0.45em)
    set align(left)
    body
  },
)
// A tile of the at-a-glance charts (tile-content's arguments). Every tile is as tall as its content; the grid centres it
// in its cell.
#let tile(..args) = tile-box(tile-content(..args), height: args.named().at("height", default: auto))
// Two tiles in one box, one above the other under a thin line, e.g. a total and the same thing per person: each
// section(..) takes tile's arguments. The box spans two rows of the tile grid (tilegrid in lib.typ) and is as tall as
// its content.
#let section(..args) = args
#let stacked(..secs) = grid.cell(rowspan: 2, tile-box(secs.pos().map(s => tile-content(..s)).join({
  v(5pt)
  line(length: 100%, stroke: 0.5pt + luma(200))
  v(5pt)
})))

// ---------- the four corridors' rows
#let l1r = (name: "Line 1", c: l1c)
#let l2r = (name: "Line 2", c: ttc)
#let hr = (name: "401", c: hwy)
#let gr = (name: "G–DVP", c: gdc)
#let avg-peak(x) = (tt(x.am.typical) + tt(x.pm.typical)) / 2
#let avg-peak-ride(x) = (x.am.typical.ride + x.pm.typical.ride) / 2
// a corridor's likely range of CO2 per year, in tonnes
#let co2r(key) = sig(MC.usage.at(key).co2_t.p10) + "–" + sig(MC.usage.at(key).co2_t.p90)

// A chart's panels as a table (under @fig-glance-pair and @fig-glance): one row per panel, its title (with a * when it
// has a footnote), and one column per bar: the bar's value and its range (the chart's whisker)
// where it has one, as one percentage of the value: ±, its larger side (so ± covers the whole range; many ranges are
// lopsided), in grey after the value (in red from ±30%). The footnotes follow, once each, then a key to the red.
#let wide-col = rgb("#b3261e")
#let glance-table(secs, header, columns: auto) = {
  let n = secs.first().pos().at(2).len() + 1
  let row(s) = {
    let (title, _, rows) = s.pos()
    let a = s.named()
    let mark = if a.at("foot", default: none) != none { super[\*] }
    // a unit too long for the cells goes after the title instead, and the values are given bare
    let tu = a.at("table-unit", default: none)
    let f = a.at("f", default: x => fmt(x))
    (
      if tu == none [#title#mark] else [#title (#tu)#mark],
      ..rows.map(r => {
        let (lo, hi) = (r.at("lo", default: none), r.at("hi", default: none))
        let lab = if tu == none { r.lab } else { f(r.v) }
        if lo == none or hi == none or lo == hi { [#lab] } else {
          let p = calc.round(calc.max(r.v - lo, hi - r.v) / r.v * 100)
          // the wide ranges (±30% or more) stand out
          if p >= 30 [#lab #text(fill: wide-col)[±#p%]] else [#lab #text(fill: luma(120))[±#p%]]
        }
      }),
    )
  }
  let foots = secs.map(s => s.named().at("foot", default: none)).filter(x => x != none).dedup()
  // kept on one page: a short table split across two reads badly
  block(breakable: false, std.table(
    columns: columns,
    align: (left,) + (right,) * (n - 1),
    std.table.header(..header),
    ..secs.map(row).flatten(),
    ..(..foots, [#text(fill: wide-col)[Red]: a large possible error, ±30% or more.]).map(ft => std.table.cell(
      colspan: n,
      stroke: none,
      text(size: 7.5pt, fill: luma(110), ft),
    )),
  ))
}

// Use and environmental footprint of the four corridors (@fig-glance).
#let glance-use-chart(table: false, header: (), columns: auto) = {
  let r100(x) = fmt(calc.round(x / 100) * 100)
  let co2-foot = [#super[\*]Excludes emissions due to trucks and construction.]
  // the panels, each once: the chart arranges them, the table (glance-table) lists them
  let secs = (
    trips: section(
      [Trips per year],
      [Millions of one-way trips],
      (
        (..l1r, v: L1.boardings_M, ..urng("l1", "trips_M"), lab: fmt(L1.boardings_M) + " M"),
        (..l2r, v: L.boardings_M, ..urng("l2", "trips_M"), lab: fmt(L.boardings_M) + " M"),
        (..hr, v: H.car_trips_M, ..urng("h401", "trips_M"), lab: fmt(H.car_trips_M) + " M"),
        (..gr, v: G.car_trips_M, ..urng("gdvp", "trips_M"), lab: fmt(G.car_trips_M) + " M"),
      ),
      // note: [The 401 stretch carries the most trips, and the longest ones.],
      f: x => fmt(x),
      u: " M",
    ),
    // one-way trips on an average weekday (trips.py; @fig-hourly adds them up hour by hour)
    day: section(
      [Trips per weekday],
      [Millions of one-way trips on an average weekday],
      (("l1", l1r, L1.boardings_M), ("l2", l2r, L.boardings_M), ("h401", hr, H.car_trips_M), ("gdvp", gr, G.car_trips_M))
        .map(((k, r, y)) => {
          let v = TR.at(k).day / 1e6
          (..r, v: v, ..day-rng(k, y, v), lab: fmt(v, dec: 2) + " M")
        }),
      f: x => fmt(x, dec: 2),
      u: " M",
    ),
    // each corridor's trips per hour at the busiest time of the day, both directions: the highest point of its curve in
    // @fig-hourly (trips.py), with its range
    peak: section(
      [Peak trips per hour],
      [One-way trips per hour in both directions at the busiest time of an average weekday.],
      table-unit: [trips/hour],
      (("l1", l1r), ("l2", l2r), ("h401", hr), ("gdvp", gr)).map(((k, r)) => {
        let x = TR.at(k)
        (..r, v: x.peak, lo: x.peak_range.at(0), hi: x.peak_range.at(1), lab: r100(x.peak) + " trips/hour")
      }),
      f: x => r100(x),
    ),
    // table only: each corridor's maximum capacity at its busiest point, both directions (hourly.py): the subways' two
    // tracks, each at the line's scheduled capacity (Line 2's down to what its 2024 trains carry); a road's, twice what
    // its busier direction passes when queued at its peak (@road-capacity)
    cap: section(
      [Maximum capacity at the busiest point],
      [],
      table-unit: [people/hour],
      (("l1", l1r), ("l2", l2r), ("h401", hr), ("g427", gr)).map(((k, r)) => {
        let x = HRG.at(k)
        (
          ..r,
          v: x.capacity_both,
          lo: x.capacity_both_range.at(0),
          hi: x.capacity_both_range.at(1),
          lab: "",
        )
      }),
      f: x => r100(x),
    ),
    dist: section(
      [Distance travelled],
      [Billions of passenger-km per year],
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
      // note: [Roads: counted vehicle-km × occupancy. Subways: boardings × an assumed trip.],
      f: x => fmt(x, dec: 2),
      u: " B",
    ),
    trip: section(
      [Average trip],
      [km per one-way trip],
      (
        (..l1r, v: L1.trip_km, ..urng("l1", "trip_km"), lab: fmt(L1.trip_km, dec: 1) + " km"),
        (..l2r, v: L.trip_km, ..urng("l2", "trip_km"), lab: fmt(L.trip_km, dec: 1) + " km"),
        (..hr, v: H.trip_km, ..urng("h401", "trip_km"), lab: fmt(H.trip_km, dec: 1) + " km"),
        (..gr, v: G.trip_km, ..urng("gdvp", "trip_km"), lab: fmt(G.trip_km, dec: 1) + " km"),
      ),
      note: [Trip length is estimated and has a lot of uncertainty.],
      f: x => fmt(x, dec: 1),
      u: " km",
    ),
    co2: section(
      [CO#sub[2] emissions per year (total)],
      [Millions of kg of CO#sub[2]#super[\*]],
      foot: co2-foot,
      (
        (
          ..l1r,
          v: L1.co2_t / 1000,
          ..urng("l1", "co2_t", k: 1e-3),
          lab: sig(L1.co2_t / 1000) + " M kg",
        ),
        (
          ..l2r,
          v: L.co2_t / 1000,
          ..urng("l2", "co2_t", k: 1e-3),
          lab: sig(L.co2_t / 1000) + " M kg",
        ),
        (
          ..hr,
          v: H.co2_cars_t / 1000,
          ..urng("h401", "co2_t", k: 1e-3),
          lab: sig(H.co2_cars_t / 1000) + " M kg",
        ),
        (
          ..gr,
          v: G.co2_cars_t / 1000,
          ..urng("gdvp", "co2_t", k: 1e-3),
          lab: sig(G.co2_cars_t / 1000) + " M kg",
        ),
      ),
      // note: [Trucks add ≈#sig(H.co2_trucks_t / 1000) M kg on the 401 and ≈#sig(
      //     G.co2_trucks_t / 1000,
      //   ) M kg on the Gardiner–DVP. Subways run on Ontario's grid.],
      f: x => sig(x),
      u: " M kg",
    ),
    co2ry: section(
      [CO#sub[2] emissions per year per rider],
      [kg of CO#sub[2]e (#RY one-way trips)#super[\*]],
      foot: co2-foot,
      (
        (..l1r, v: L1.co2_kg_per_ry, ..urng("l1", "co2_kg_ry"), lab: fmt(L1.co2_kg_per_ry) + " kg"),
        (..l2r, v: L.co2_kg_per_ry, ..urng("l2", "co2_kg_ry"), lab: fmt(L.co2_kg_per_ry) + " kg"),
        (..hr, v: H.co2_kg_per_ry, ..urng("h401", "co2_kg_ry"), lab: fmt(H.co2_kg_per_ry) + " kg"),
        (..gr, v: G.co2_kg_per_ry, ..urng("gdvp", "co2_kg_ry"), lab: fmt(G.co2_kg_per_ry) + " kg"),
      ),
      // note: [Per passenger-km: #sig(L1.co2_g_per_pkm) / #sig(L.co2_g_per_pkm) g by subway vs
      //   ≈#sig(H.co2_g_per_pkm) g by car.],
      f: x => fmt(x),
      u: " kg",
    ),
    land: section(
      [Land usage (total)],
      [km² of above-ground land],
      (
        (..l1r, v: L1.land_km2, ..ltot(L1), lab: fmt(L1.land_km2, dec: 2) + " km²"),
        (..l2r, v: L.land_km2, ..ltot(L), lab: fmt(L.land_km2, dec: 2) + " km²"),
        (..hr, v: H.land_km2, ..ltot(H), lab: fmt(H.land_km2, dec: 1) + " km²"),
        (..gr, v: G.land_km2, ..ltot(G), lab: fmt(G.land_km2, dec: 1) + " km²"),
      ),
      // note: [Average width of the strip: #fmt(L1.land_km2_per_km * 1000) / #fmt(
      //     L.land_km2_per_km * 1000,
      //   ) m for the mostly underground subways vs #fmt(H.land_km2_per_km * 1000) m (401) and #fmt(
      //     G.land_km2_per_km * 1000,
      //   ) m (G–DVP). Measured on the City's parcel map and OpenStreetMap.],
      f: x => fmt(x, dec: 1),
      u: " km²",
    ),
    lpk: section(
      [Land per passenger-km],
      lpk-unit,
      // (row, corridor, passenger-km in billions, key of its usage range)
      (
        (l1r, L1, L1.pkm_M / 1000, "l1"),
        (l2r, L, L.pkm_M / 1000, "l2"),
        (hr, H, H.car_pkm_B, "h401"),
        (gr, G, G.car_pkm_B, "gdvp"),
      ).map(((r, x, pkm, k)) => {
        // roads: the car occupants' share of the land (as their share of the cost; trucks' left out)
        let cs = x.at("car_cost_share", default: 1.0)
        let q = land-pkm(x.land_km2 * cs, (lo: ltot(x).lo * cs, hi: ltot(x).hi * cs), pkm, urng(k, "pkm_B"))
        (..r, ..q, lab: sig(q.v) + " cm²")
      }),
      // note: [Roads: the car occupants' share of the road's land over their passenger-km.],
      f: x => sig(x),
      u: " cm²",
    ),
  )
  if table { return glance-table(secs.values(), header, columns: columns) }
  tilecolumns(
    (stacked(secs.trips, secs.day, secs.peak), stacked(secs.dist, secs.trip)),
    (stacked(secs.co2, secs.co2ry), stacked(secs.land, secs.lpk)),
  )
}

// The subways together and the expressways together: use and footprint (@fig-glance-pair). In the colours of the
// table under it ("Subways and expressways together"). Ranges: each draw's sum of the corridors (backtest.py).
#let sr = (name: "Subways", c: ttc, mode: "subway")
#let er = (name: "Expressways", c: hwy, mode: "road")
#let glance-pair-chart(table: false, header: (), columns: auto) = {
  let ptile = tile.with(lw: 64pt)
  let psection = section.with(lw: 64pt)
  // average trip (km) and CO2 per rider-year (kg), from the totals, per trip with a trip on both of the pair's
  // corridors counted once (as the summary's costs are)
  let more(x) = (..x, trip: x.pkm * 1000 / x.trips, co2ry: x.co2 * 1000 / (x.trips * 1e6 / RY))
  // Each pair together: a trip on both of its corridors is counted once (linked_trips.py), though it is a ride or a
  // corridor trip on each. The ranges (backtest.py, per ride) scale by the same share.
  let PB = LJ.subways.share.at(1)
  let EB = LJ.expressways.share.at(1)
  let sw = more((
    rides: L1.boardings_M + L.boardings_M,
    trips: (L1.boardings_M + L.boardings_M) * PB,
    pkm: (L1.pkm_M + L.pkm_M) / 1000,
    co2: L1.co2_t + L.co2_t,
    land: L1.land_km2 + L.land_km2,
  ))
  let ex = more((
    rides: H.car_trips_M + G.car_trips_M,
    trips: (H.car_trips_M + G.car_trips_M) * EB,
    pkm: H.car_pkm_B + G.car_pkm_B,
    co2: H.co2_cars_t + G.co2_cars_t,
    land: H.land_km2 + G.land_km2,
  ))
  // the land measurement's range for the pair: each corridor's range per km times its length, added
  let land-rng(xs) = {
    let r(i) = xs.map(x => x.land_km2_per_km_range.at(i) * x.land_km2 / x.land_km2_per_km).sum()
    (lo: r(0), hi: r(1))
  }
  // Each tile's note: the larger of the two as a percentage more than the smaller (always positive), so the
  // sentence follows the data in every usage year. say(big, small, p) writes it, with "subway" or "expressway".
  let sw-lpk = land-pkm(sw.land, land-rng((L1, L)), sw.pkm, urng("subways", "pkm_B"))
  // roads: the car occupants' share of the land, as for each corridor
  let ex-car-land = H.land_km2 * H.car_cost_share + G.land_km2 * G.car_cost_share
  let ex-lr = land-rng((H, G))
  let ex-lpk = land-pkm(
    ex-car-land,
    (lo: ex-lr.lo * ex-car-land / ex.land, hi: ex-lr.hi * ex-car-land / ex.land),
    ex.pkm,
    urng("expressways", "pkm_B"),
  )
  let sw = (..sw, lpk: sw-lpk.v, day: TR.subways.day / 1e6)
  let ex = (..ex, lpk: ex-lpk.v, day: TR.expressways.day / 1e6)
  // how much more, in words: "21%" below twice as much, "about 55 times" from there (as the style guide asks)
  let more-by(r) = if r < 2 { fmt((r - 1) * 100) + "%" } else {
    "about " + (if r < 10 { fmt(r, dec: 1) } else { sig(r) }) + " times"
  }
  let compare(q, say) = {
    let (big, small, r) = if sw.at(q) >= ex.at(q) {
      ("subway", "expressway", sw.at(q) / ex.at(q))
    } else {
      ("expressway", "subway", ex.at(q) / sw.at(q))
    }
    say(big, small, more-by(r))
  }
  // Peak trips per hour: the highest point of the two corridors' curve added hour by hour (@fig-hourly-total; trips.py),
  // with its range; and, for the table, the corridors' maximum capacities at their busiest points, both directions,
  // added.
  let r100(x) = fmt(calc.round(x / 100) * 100)
  let both(T, ks) = (
    use: T.peak,
    lo: T.peak_range.at(0),
    hi: T.peak_range.at(1),
    cap: ks.map(k => HRG.at(k).capacity_both).sum(),
    cap-lo: ks.map(k => HRG.at(k).capacity_both_range.at(0)).sum(),
    cap-hi: ks.map(k => HRG.at(k).capacity_both_range.at(1)).sum(),
  )
  let pk = (sw: both(TR.subways, ("l1", "l2")), ex: both(TR.expressways, ("h401", "g427")))
  let users(m) = if m == "subway" [subway riders] else [expressway users]
  let Users(m) = if m == "subway" [Subway riders] else [Expressway users]
  let an(m) = if m == "subway" [a] else [an]
  let An(m) = if m == "subway" [A] else [An]
  // by column, so that Distance travelled comes right after Trips per year and peak use (on a phone too)
  // the panels, each once: the chart arranges them, the table (glance-table) lists them
  let secs = (
    trips: psection(
      [Trips per year],
      [Millions of one-way trips],
      (
        (..sr, v: sw.trips, ..urng("subways", "trips_M", k: PB), lab: fmt(sw.trips) + " M"),
        (..er, v: ex.trips, ..urng("expressways", "trips_M", k: EB), lab: fmt(ex.trips) + " M"),
      ),
      note: compare("trips", (b, s, p) => [#Users(b) make #p more one-way trips than #users(
          s,
        ).]),
      u: " M",
    ),
    // one-way trips on an average weekday, as @fig-hourly-total adds them up hour by hour
    day: psection(
      [Trips per weekday],
      [Millions of one-way trips on an average weekday],
      (
        (..sr, v: sw.day, ..day-rng("subways", sw.rides, sw.day), lab: fmt(sw.day, dec: 2) + " M"),
        (..er, v: ex.day, ..day-rng("expressways", ex.rides, ex.day), lab: fmt(ex.day, dec: 2) + " M"),
      ),
      note: compare("day", (b, s, p) => [On an average weekday, #users(b) make #p more one-way trips than
        #users(s).]),
      f: x => fmt(x, dec: 2),
      u: " M",
    ),
    // the two corridors' trips per hour at the busiest time of the day, both directions, added (as @fig-glance shows
    // them one by one)
    peak: psection(
      [Peak trips per hour],
      [One-way trips per hour (both directions combined) at the busiest time of an average weekday.],
      table-unit: [trips/hour],
      ((sr, pk.sw), (er, pk.ex)).map(((r, x)) => (
        ..r,
        v: x.use,
        lo: x.lo,
        hi: x.hi,
        lab: r100(x.use) + " trips/hour",
      )),
      // the busier of the two as a percentage more than the other, as compare() writes the other notes
      note: {
        let (b, o, r) = if pk.sw.use >= pk.ex.use {
          ("subway", "expressway", pk.sw.use / pk.ex.use)
        } else {
          ("expressway", "subway", pk.ex.use / pk.sw.use)
        }
        let p = (r - 1) * 100
        [At its busiest, the #b carries #more-by(r) more trips an hour than
          the #o at its busiest.]
      },
      f: x => r100(x),
    ),
    // table only, as in @fig-glance's: the two corridors' capacities at their busiest points, both directions, added
    cap: psection(
      [Maximum capacity at the busiest point],
      [],
      table-unit: [people/hour],
      ((sr, pk.sw), (er, pk.ex)).map(((r, x)) => (
        ..r,
        v: x.cap,
        lo: x.cap-lo,
        hi: x.cap-hi,
        lab: "",
      )),
      f: x => r100(x),
    ),
    dist: psection(
      [Distance travelled],
      [Billions of passenger-km per year],
      (
        (..sr, v: sw.pkm, ..urng("subways", "pkm_B"), lab: fmt(sw.pkm, dec: 2) + " B"),
        (..er, v: ex.pkm, ..urng("expressways", "pkm_B"), lab: fmt(ex.pkm, dec: 2) + " B"),
      ),
      note: compare("pkm", (b, s, p) => [#Users(b) travel #p more passenger-km than #users(
          s,
        ).]),
      f: x => fmt(x, dec: 2),
      u: " B",
    ),
    trip: psection(
      [Average trip],
      [km per one-way trip],
      (
        (..sr, v: sw.trip, ..urng("subways", "trip_km", k: 1 / PB), lab: fmt(sw.trip, dec: 1) + " km"),
        (..er, v: ex.trip, ..urng("expressways", "trip_km", k: 1 / EB), lab: fmt(ex.trip, dec: 1) + " km"),
      ),
      note: compare("trip", (b, s, p) => [#An(b) #b trip is #p longer than #an(s) #s trip, though
        trip length is estimated and only includes the portion of the journey spent on the subway or expressway.]),
      f: x => fmt(x, dec: 1),
      u: " km",
    ),
    co2: psection(
      [CO#sub[2] emissions per year (total)],
      [Millions of kg of CO#sub[2]#super[\*]],
      foot: [#super[\*]Excludes emissions due to trucks and construction.],
      (
        (
          ..sr,
          v: sw.co2 / 1000,
          ..urng("subways", "co2_t", k: 1e-3),
          lab: sig(sw.co2 / 1000) + " M kg",
        ),
        (
          ..er,
          v: ex.co2 / 1000,
          ..urng("expressways", "co2_t", k: 1e-3),
          lab: sig(ex.co2 / 1000) + " M kg",
        ),
      ),
      note: compare("co2", (b, s, p) => [The #b emits #p more CO#sub[2] than the #s.]),
      f: x => sig(x),
      u: " M kg",
    ),
    co2ry: psection(
      [CO#sub[2] emissions per year per rider],
      [kg of CO#sub[2]e (#RY one-way trips)#super[\*]],
      foot: [#super[\*]Excludes emissions due to trucks and construction.],
      (
        (..sr, v: sw.co2ry, ..urng("subways", "co2_kg_ry", k: 1 / PB), lab: fmt(sw.co2ry) + " kg"),
        (..er, v: ex.co2ry, ..urng("expressways", "co2_kg_ry", k: 1 / EB), lab: fmt(ex.co2ry) + " kg"),
      ),
      note: compare("co2ry", (b, s, p) => [#Users(b) each emit #p more CO#sub[2] than #users(
          s,
        ).]),
      u: " kg",
    ),
    land: psection(
      [Land usage (total)],
      [km² of above-ground land],
      (
        (..sr, v: sw.land, ..land-rng((L1, L)), lab: fmt(sw.land, dec: 2) + " km²"),
        (..er, v: ex.land, ..land-rng((H, G)), lab: fmt(ex.land, dec: 1) + " km²"),
      ),
      note: compare("land", (b, s, p) => [The #(b)s take up #p more land than the #(s)s.]),
      f: x => fmt(x, dec: 1),
      u: " km²",
    ),
    lpk: psection(
      [Land per passenger-km],
      lpk-unit,
      (
        (..sr, ..sw-lpk, lab: sig(sw-lpk.v) + " cm²"),
        (..er, ..ex-lpk, lab: sig(ex-lpk.v) + " cm²"),
      ),
      note: compare("lpk", (b, s, p) => [#Users(b) use #p more land per km travelled than #users(
          s,
        ).]),
      f: x => sig(x),
      u: " cm²",
    ),
  )
  if table { return glance-table(secs.values(), header, columns: columns) }
  tilecolumns(
    (stacked(secs.trips, secs.day, secs.peak), stacked(secs.dist, secs.trip)),
    (stacked(secs.co2, secs.co2ry), stacked(secs.land, secs.lpk)),
  )
}

// Cost and travel time of the four corridors (@fig-glance2).
#let glance-cost-chart() = {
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
          lab: cad(L1.per_trip_hist, dec: 2),
        ),
        (
          ..l2r,
          v: L.net_public_trip.hist,
          ext: L.per_trip_hist,
          lo: MC.l2.hist.p10 / RY,
          hi: MC.l2.hist.p90 / RY,
          lab: cad(L.per_trip_hist, dec: 2),
        ),
        (
          ..hr,
          v: H.per_trip_hist,
          lo: MC.h401.hist.p10 / RY,
          hi: MC.h401.hist.p90 / RY,
          lab: cad(H.per_trip_hist, dec: 2),
        ),
        (
          ..gr,
          v: G.per_trip_hist,
          lo: MC.gdvp.hist.p10 / RY,
          hi: MC.gdvp.hist.p90 / RY,
          lab: cad(G.per_trip_hist, dec: 2),
        ),
      ),
      note: [Total cost per one-way trip. Public money per subway trip:
        #cad(L1.net_public_trip.hist, dec: 2) / #cad(L.net_public_trip.hist, dec: 2). Fares: #cad(
          d.fares.per_boarding,
          dec: 2,
        ) a subway trip, under the adult fare, as one fare covers #fmt(
          d.fares.n_boardings_per_journey,
          dec: 1,
        ) boardings and passes and discounts lower it. Drivers supply their own cars (next tile).],
      f: x => cad(x, dec: 2),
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
          lab: cad(L1.per_trip_hist + L1.parking.trip, dec: 2),
        ),
        (
          ..l2r,
          v: L.per_trip_hist + L.parking.trip,
          lo: MC.allin_trip.l2.lo.p10,
          hi: MC.allin_trip.l2.lo.p90,
          lab: cad(L.per_trip_hist + L.parking.trip, dec: 2),
        ),
        (
          ..hr,
          v: (H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / RY,
          ext: (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
          lo: MC.allin_trip.h401.lo.p10,
          hi: MC.allin_trip.h401.hi.p90,
          lab: cad((H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / RY, dec: 2)
            + "–"
            + cad((H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY, dec: 2),
        ),
        (
          ..gr,
          v: (G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / RY,
          ext: (G.ry.total_hist + G.private_ry.full + G.parking.ry) / RY,
          lo: MC.allin_trip.gdvp.lo.p10,
          hi: MC.allin_trip.gdvp.hi.p90,
          lab: cad((G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / RY, dec: 2)
            + "–"
            + cad((G.ry.total_hist + G.private_ry.full + G.parking.ry) / RY, dec: 2),
        ),
      ),
      note: [Parking: a space at the destination for drivers (#cad(H.parking.trip, dec: 2) / #cad(
          G.parking.trip,
          dec: 2,
        ) a trip), TTC commuter lots for subway riders (#cad(L.parking.trip, dec: 2)). Dashed: full
        car ownership. By Uber or Lyft: #cad(RH.l1.all.fare, dec: 2) / #cad(
          RH.l2.all.fare,
          dec: 2,
        ) / #cad(RH.h401.all.fare, dec: 2) / #cad(RH.gdvp.all.fare, dec: 2) (@ridehail).],
      f: x => cad(x, dec: 2),
      gr: ("C", "C", "D", "D"),
    ),
    tile(
      [Time per trip: rush hour],
      [minutes per typical trip, weekday peaks, peak direction; dashed = waiting],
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
      note: [Trips are #fmt(L1.trip_km, dec: 1) / #fmt(L.trip_km, dec: 1) / #fmt(H.trip_km, dec: 1) / #fmt(G.trip_km, dec: 1) km. Hours per rider-year:
        #fmt(TM.hours_ry.l1_rush) / #fmt(TM.hours_ry.l2_rush) / #fmt(
          TM.hours_ry.h401_rush,
        ) / #fmt(TM.hours_ry.gdvp_rush).],
      f: x => fmt(x, dec: 1),
      gr: ("A", "A", "B", "A"),
      u: " min",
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
      u: " min",
    ),
  )
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: TW + 1in, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#show: approx-space
// A stand-in for the report section a tile note cites, so the preview compiles.
#hide(place[#heading(numbering: "1.1", outlined: false)[Ride-hailing] <ridehail>])
#glance-pair-chart()
#v(24pt)
#glance-use-chart()
#v(24pt)
#glance-cost-chart()
