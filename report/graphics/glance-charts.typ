// Three figures of the report, and the tiles they are made of: in "Usage", use and footprint of the subways and the
// expressways together (@fig-glance-pair) and of the four corridors (@fig-glance); in "Commuter costs", cost and time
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
#let RH = output("ridehail")
#let TM = d.time
#let tt(t) = t.ride + t.wait

// ---------- "at a glance" tiles ----------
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
#let SD = output("subway_delays")
#let drng(key, v) = (lo: v, hi: v + SD.at(key).extra_wait_min_per_trip)
// rows: array of (name, c, v, lab, ext?, lo?, hi?, wv?, mode?); mode picks the icon as in corridor-icon. With gr (the four corridors' grades, in row order), each row
// without its own lo/hi gets a whisker for its grade around wv (default: ext if given, else v). No badges: the
// whiskers show the uncertainty.
// f formats the whisker ends (same unit as lab, which carries the unit). lw: the width of the names' column.
#let tile(title, unit, rows, note: none, grades: none, gr: none, f: x => fmt(x), height: 138pt, lw: 40pt) = block(
  width: 100%,
  height: height,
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
          box(height: 7.5pt, align(horizon, text(weight: "semibold", cname(r.c, r.name, mode: r.at("mode", default: auto))))),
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

// ---------- the four corridors' rows
#let l1r = (name: "Line 1", c: l1c)
#let l2r = (name: "Line 2", c: ttc)
#let hr = (name: "401", c: hwy)
#let gr = (name: "G–DVP", c: gdc)
#let avg-peak(x) = (tt(x.am.typical) + tt(x.pm.typical)) / 2
#let avg-peak-ride(x) = (x.am.typical.ride + x.pm.typical.ride) / 2
// a corridor's likely range of CO2 per year, in tonnes
#let co2r(key) = sig(MC.usage.at(key).co2_t.p10) + "–" + sig(MC.usage.at(key).co2_t.p90)

// Use and environmental footprint of the four corridors (@fig-glance).
#let glance-use-chart() = {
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
        [people/hour one way at the busiest point · solid = use, dotted = capacity],
        (
          (..l1r, v: HRG.l1.peak_published, ext: HRG.l1.capacity_one_track, dash: "dotted",
            lab: fmt(HRG.l1.peak_published) + " of " + fmt(HRG.l1.capacity_one_track)),
          (..l2r, v: HRG.l2.peak_published, ext: HRG.l2.capacity_one_track, dash: "dotted",
            lo2: HRG.l2.capacity_range.at(0), hi2: HRG.l2.capacity_range.at(1),
            lab: fmt(HRG.l2.peak_published) + " of " + fmt(HRG.l2.capacity_one_track)),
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
        [km² of above-ground land per km of route (corridor total)],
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
        [tonnes of CO#sub[2]e (roads: cars only)],
        (
          (
            ..l1r,
            v: L1.co2_t / 1000,
            ..urng("l1", "co2_t", k: 1e-3),
            lab: sig(L1.co2_t) + " t",
          ),
          (
            ..l2r,
            v: L.co2_t / 1000,
            ..urng("l2", "co2_t", k: 1e-3),
            lab: sig(L.co2_t) + " t",
          ),
          (
            ..hr,
            v: H.co2_cars_t / 1000,
            ..urng("h401", "co2_t", k: 1e-3),
            lab: sig(H.co2_cars_t) + " t",
          ),
          (
            ..gr,
            v: G.co2_cars_t / 1000,
            ..urng("gdvp", "co2_t", k: 1e-3),
            lab: sig(G.co2_cars_t) + " t",
          ),
        ),
        note: [Trucks add ≈#sig(H.co2_trucks_t) t on the 401 and ≈#sig(G.co2_trucks_t) t on the
          Gardiner–DVP. Subways run on Ontario's grid.],
        f: x => sig(x * 1000),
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
        note: [Per passenger-km: #sig(L1.co2_g_per_pkm) / #sig(L.co2_g_per_pkm) g by subway vs
          ≈#sig(H.co2_g_per_pkm) g by car.],
        f: x => fmt(x),
        gr: ("C", "C", "C", "C"),
      ),
    )
}

// The subways together and the expressways together: use and footprint (@fig-glance-pair). In the colours of the
// table under it ("Subways and expressways together"). Ranges: each draw's sum of the corridors (backtest.py).
#let sr = (name: "Subways", c: ttc, mode: "subway")
#let er = (name: "Expressways", c: hwy, mode: "road")
#let glance-pair-chart() = {
  let ptile = tile.with(height: 80pt, lw: 64pt)
  let U = MC.usage
  let sw = (
    trips: L1.boardings_M + L.boardings_M,
    pkm: (L1.pkm_M + L.pkm_M) / 1000,
    co2: L1.co2_t + L.co2_t,
    land: L1.land_km2 + L.land_km2,
  )
  let ex = (
    trips: H.car_trips_M + G.car_trips_M,
    pkm: H.car_pkm_B + G.car_pkm_B,
    co2: H.co2_cars_t + G.co2_cars_t,
    land: H.land_km2 + G.land_km2,
  )
  // the land measurement's range for the pair: each corridor's range per km times its length, added
  let land-rng(xs) = {
    let r(i) = xs.map(x => x.land_km2_per_km_range.at(i) * x.land_km2 / x.land_km2_per_km).sum()
    (lo: r(0), hi: r(1))
  }
  tilegrid(
    ptile(
      [Trips per year],
      [millions of one-way trips],
      (
        (..sr, v: sw.trips, ..urng("subways", "trips_M"), lab: fmt(sw.trips) + " M"),
        (..er, v: ex.trips, ..urng("expressways", "trips_M"), lab: fmt(ex.trips) + " M"),
      ),
    ),
    ptile(
      [Distance travelled],
      [billions of passenger-km per year],
      (
        (..sr, v: sw.pkm, ..urng("subways", "pkm_B"), lab: fmt(sw.pkm, dec: 2) + " B"),
        (..er, v: ex.pkm, ..urng("expressways", "pkm_B"), lab: fmt(ex.pkm, dec: 2) + " B"),
      ),
      f: x => fmt(x, dec: 2),
    ),
    ptile(
      [Average trip],
      [km per one-way trip (passenger-km ÷ trips)],
      (
        (..sr, v: sw.pkm * 1000 / sw.trips, ..urng("subways", "trip_km"), lab: fmt(
          sw.pkm * 1000 / sw.trips,
          dec: 1,
        ) + " km"),
        (..er, v: ex.pkm * 1000 / ex.trips, ..urng("expressways", "trip_km"), lab: fmt(
          ex.pkm * 1000 / ex.trips,
          dec: 1,
        ) + " km"),
      ),
      f: x => fmt(x, dec: 1),
    ),
    ptile(
      [Land],
      [km² of above-ground land (roads: all traffic)],
      (
        (..sr, v: sw.land, ..land-rng((L1, L)), lab: fmt(sw.land, dec: 2) + " km²"),
        (..er, v: ex.land, ..land-rng((H, G)), lab: fmt(ex.land, dec: 1) + " km²"),
      ),
      f: x => fmt(x, dec: 1),
    ),
    ptile(
      [CO#sub[2] per year],
      [tonnes of CO#sub[2]e (roads: cars only)],
      (
        (..sr, v: sw.co2 / 1000, ..urng("subways", "co2_t", k: 1e-3), lab: sig(sw.co2) + " t"),
        (..er, v: ex.co2 / 1000, ..urng("expressways", "co2_t", k: 1e-3), lab: sig(ex.co2) + " t"),
      ),
      f: x => sig(x * 1000),
    ),
    ptile(
      [CO#sub[2] per rider-year],
      [kg CO#sub[2]e per rider-year (#RY one-way trips)],
      (
        (..sr, v: sw.co2 * 1000 / (sw.trips * 1e6 / RY), ..urng("subways", "co2_kg_ry"), lab: fmt(
          sw.co2 * 1000 / (sw.trips * 1e6 / RY),
        ) + " kg"),
        (..er, v: ex.co2 * 1000 / (ex.trips * 1e6 / RY), ..urng("expressways", "co2_kg_ry"), lab: fmt(
          ex.co2 * 1000 / (ex.trips * 1e6 / RY),
        ) + " kg"),
      ),
    ),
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
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: TW + 1in, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
// A stand-in for the report section a tile note cites, so the preview compiles.
#hide(place[#heading(numbering: "1.1", outlined: false)[Ride-hailing] <ridehail>])
#glance-pair-chart()
#v(24pt)
#glance-use-chart()
#v(24pt)
#glance-cost-chart()
