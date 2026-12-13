// The report's hour-by-hour charts (@fig-hourly-total and @fig-hourly, section "Trips and Traffic"): trips per hour on
// each corridor through an average weekday, and how long a trip takes. The report imports hourly-total-chart() and
// hourly-corridor-chart() and adds the captions. Reads trips.json, hourly.json and congestion.json (data.typ).
#import "../lib.typ": *
#import "../data.typ": *

// Trips per hour: each one-way trip once, both directions added (trips.py). Average trip time: the corridor's typical
// trip (its trip_km) at that hour's speed along the whole road, plus, on the subway, half the interval between trains;
// averaged over directions (and, for the totals, corridors), weighted by the trips each carries that hour (for one
// trip length, the trip-weighted harmonic mean of the speeds).
// (a list of 24 with gaps (none) filled from its neighbours, the day wrapping round)
#let fill-gaps(xs) = range(24).map(h => if xs.at(h) != none { xs.at(h) } else {
  let prev = range(1, 24).map(i => xs.at(calc.rem(h - i + 24, 24))).find(v => v != none)
  let next = range(1, 24).map(i => xs.at(calc.rem(h + i, 24))).find(v => v != none)
  (prev + next) / 2
})
// Each corridor's parts, one per direction: people (trips, 24, none = not counted), est (estimated trips, or none),
// minutes (a typical trip), limit (the same trip at the speed limit, or none).
#let hour-parts = {
  // the subways: counted 6-20 h; estimated from 8 p.m. until they close at 1:30 a.m. (trips.py); the same speed
  // both ways
  let sub-min(Ln, h) = {
    let per = if h < 2 { "late" } else if h < 6 { none } else if h < 9 { "am" } else if h < 15 {
      "midday"
    } else if (
      h < 19
    ) { "pm" } else { "late" }
    if per == none { none } else {
      let P = Ln.periods.at(per)
      Ln.trip_km / P.speed * 60 + P.interval / 2
    }
  }
  let subway(Ln, D) = D
    .dirs
    .keys()
    .map(d => (
      people: D.dirs.at(d),
      est: D.estimated.at(d),
      minutes: range(24).map(h => sub-min(Ln, h)),
      limit: none,
    ))
  // the roads: speeds along the whole road; the 401's MTO GPS speeds (gaps filled), the Gardiner's and the DVP's
  // Bluetooth speeds, inbound (Gardiner eastbound, DVP southbound) and outbound. The Gardiner–DVP as one corridor (its
  // totals): the two combined by length.
  let mto(k) = fill-gaps(CG.mto.at(k).speed)
  let bt(k) = CR.at(k).speed_by_hour
  let gkm = (g: 18.0, d: 15.0) // (model.py, ROADS: the Gardiner's 18 km and the DVP's 15)
  let gd(gk, dk) = range(24).map(h => (
    (gkm.g + gkm.d) / (gkm.g / bt(gk).at(h) + gkm.d / bt(dk).at(h))
  ))
  let road(C, D, speeds, limit) = D
    .dirs
    .values()
    .zip(speeds)
    .map(((p, v)) => (
      people: p,
      est: none,
      minutes: v.map(x => C.trip_km / x * 60),
      limit: range(24).map(h => C.trip_km / limit * 60),
    ))
  let (lh, lg) = (RC.h401.limit, RC.g427.limit) // (the 401's 100 km/h; the Gardiner's and the DVP's 90)
  (
    l1: subway(L1, TR.l1),
    l2: subway(L, TR.l2),
    h401: road(H, TR.h401, (mto("h401_eb"), mto("h401_wb")), lh),
    gdvp: road(G, TR.gdvp, (gd("gardiner_eb", "dvp_sb"), gd("gardiner_wb", "dvp_nb")), lg),
  )
}
// Parts added up: trips (and estimated trips) summed, minutes averaged by the trips made (counted, or estimated where
// not counted). slow: hours shaded as congested; closed: hours the service is closed.
#let hour-combine(parts, slow: none, closed: none) = {
  let add(xs) = if xs.any(v => v == none) { none } else { xs.sum() }
  let avg(pairs) = {
    let ps = pairs.filter(((p, t)) => p != none and t != none)
    if ps.len() == 0 { none } else { ps.map(((p, t)) => p * t).sum() / ps.map(((p, t)) => p).sum() }
  }
  let who(q, h) = if q.people.at(h) != none { q.people.at(h) } else if q.est != none {
    q.est.at(h)
  } else { none }
  let has-est = parts.all(q => q.est != none)
  let has-limit = parts.all(q => q.limit != none)
  (
    people: range(24).map(h => add(parts.map(q => q.people.at(h)))),
    est: if has-est { range(24).map(h => add(parts.map(q => q.est.at(h)))) } else { none },
    time: range(24).map(h => avg(parts.map(q => (who(q, h), q.minutes.at(h))))),
    limit: if has-limit {
      range(24).map(h => avg(parts.map(q => (who(q, h), q.limit.at(h)))))
    } else { none },
    slow: slow,
    closed: closed,
  )
}
// The totals: subways (Lines 1 + 2) and expressways (the 401 and the Gardiner–DVP, with the Gardiner–DVP's speeds
// along both roads); congested: queued at either road's busiest point. Trips per hour are trips.py's totals, a trip
// on both lines (or both roads) counted once, not the lines' sum; the trip times stay weighted by each line's trips.
#let hour-totals = (
  sub: hour-combine(hour-parts.l1 + hour-parts.l2, closed: HR.subway_closed)
    + (people: TR.subways.trips, est: TR.subways.est),
  exp: hour-combine(
    hour-parts.h401 + hour-parts.gdvp,
    slow: range(24).map(h => CG.slow_hours.h401.at(h) or CG.slow_hours.g427.at(h)),
  )
    + (people: TR.expressways.trips),
)
// Each corridor on its own; congested: queued at its busiest point (slower than 80% of its free-flow speed). The
// Gardiner–DVP as one expressway: speeds along both roads.
#let hour-corridors = (
  l1: hour-combine(hour-parts.l1, closed: HR.subway_closed),
  l2: hour-combine(hour-parts.l2, closed: HR.subway_closed),
  h401: hour-combine(hour-parts.h401, slow: CG.slow_hours.h401),
  gdvp: hour-combine(hour-parts.gdvp, slow: CG.slow_hours.g427),
)
// One mode hour by hour: two charts stacked on one time axis, the hours marked between them, each with its own scale
// rising upward: trips per hour above, the average trip below. lines: ((name, colour, T), ..), T from
// hour-combine(): its people (and estimated people, dashed) above, its trip times (and those at the speed limit,
// dashed) below. top, bot: the charts' axes, each a dictionary: ticks (the values marked, the last its top), lab (a
// tick's text), unit (the axis title, turned, beside the axis), Hh (height), thin (true: drawn in thin lines),
// minor (a step: unlabelled lines at its multiples between the ticks). step:
// values by period, drawn as steps (the subways), otherwise by hour, through each hour's middle. Shaded: hours when
// any of the lines is congested (T.slow); crosshatched: hours closed (T.closed). The key under the charts names the
// lines (when more than one) and the dashed lines. sub: a line under the title.
#let hourstack(
  title,
  c,
  lines,
  top,
  bot,
  sub: none,
  step: false,
  smooth: false,
  est-label: [estimated],
  W: 176pt,
) = {
  let x(h) = h / 24 * W
  let gapH = 15pt // the hours' labels, between the charts
  let tops = (0pt, top.Hh + gapH) // each chart's top edge
  let total = top.Hh + gapH + bot.Hh
  let Ts = lines.map(l => l.at(2))
  let closed = Ts.first().closed
  let slow = if Ts.any(T => T.slow != none) {
    range(24).map(h => Ts.any(T => T.slow != none and T.slow.at(h)))
  } else { none }
  // (a step ends where the service closes)
  let end(h) = if closed != none and h < closed.at(0) and closed.at(0) < h + 1 {
    closed.at(0)
  } else { h + 1 }
  let st(ax, c) = (paint: c, thickness: if ax.at("thin", default: false) { 0.9pt } else { 1.6pt })
  let st-dash(ax, c) = (
    paint: c,
    thickness: if ax.at("thin", default: false) { 0.8pt } else { 1.1pt },
    dash: (3pt, 1.5pt),
  )
  let shade = luma(232)
  // crosshatching: diagonals 4pt apart drawn whole across the area (one path, clipped to it), so that they are
  // continuous in every viewer (a tiled fill shows seams between its tiles)
  let hatch(w, h) = box(width: w, height: h, clip: true, curve(
    stroke: 0.5pt + luma(165),
    ..range(int((w + h) / 4pt) + 2)
      .map(i => (curve.move((i * 4pt - h, h)), curve.line((i * 4pt, 0pt))))
      .flatten(),
  ))
  let draw(vals, st, y, steps, prev: none) = {
    let segs = ()
    for h in range(24) {
      let v = vals.at(h)
      if v == none {
        if segs.len() > 0 { place(curve(stroke: st, ..segs)) }
        segs = ()
        continue
      }
      // (joined to the line it continues)
      if segs.len() == 0 and steps and prev != none and h > 0 and prev.at(h - 1) != none {
        segs.push(curve.move((x(h), y(prev.at(h - 1)))))
      }
      let pts = if steps { ((x(h), y(v)), (x(end(h)), y(v))) } else { ((x(h + 0.5), y(v)),) }
      for pt in pts { segs.push(if segs.len() == 0 { curve.move(pt) } else { curve.line(pt) }) }
    }
    if segs.len() > 0 { place(curve(stroke: st, ..segs)) }
  }
  // smooth: a curve whose area over each hour is that hour's value, through the counted hours and on through the
  // estimated ones (solid, then dashed) as one stretch. It is the slope of a natural cubic spline through the
  // running total at the hour boundaries, so every hour keeps its total and the curve has no corners.
  let draw-smooth(T, st-on, st-est, y) = {
    let c = range(24).map(h => if T.people.at(h) != none { (T.people.at(h), 0) } else if (
      T.est != none and T.est.at(h) != none
    ) { (T.est.at(h), 1) } else { none })
    let h0 = range(24).find(h => c.at(h) != none and c.at(calc.rem(h + 23, 24)) == none)
    // a whole day with no gap (the roads): one repeating day, padded by a day on each side; only the middle is drawn
    let full = h0 == none and c.all(v => v != none)
    if h0 == none and not full { return }
    let iv = () // (from, to, value, estimated)
    if full {
      for t in range(-24, 48) {
        let (v, e) = c.at(calc.rem(t + 48, 24))
        iv.push((float(t), float(t + 1), v, e))
      }
    }
    let (h, t) = (if full { 0 } else { h0 }, if full { 0.0 } else { float(h0) })
    while not full and c.at(calc.rem(h, 24)) != none and iv.len() < 24 {
      let hh = calc.rem(h, 24)
      let b = t + (end(hh) - hh)
      let (v, e) = c.at(hh)
      // hours of equal value (a period average spread evenly) are one stretch: the curve keeps the period's total
      if (
        iv.len() > 0
          and iv.last().at(3) == e
          and calc.abs(iv.last().at(2) - v) <= 1e-9 * calc.max(1, calc.abs(v))
          and iv.last().at(1) != 24
      ) {
        iv.last().at(1) = b
      } else { iv.push((t, b, v, e)) }
      t = b
      h += 1
    }
    let n = iv.len()
    let xs = (iv.first().at(0),) + iv.map(v => v.at(1))
    let ys = (0.0,)
    for v in iv { ys.push(ys.last() + v.at(2) * (v.at(1) - v.at(0))) }
    let hs = range(n).map(i => xs.at(i + 1) - xs.at(i))
    // second derivatives M (natural: 0 at both ends), by the tridiagonal (Thomas) solve
    let M = (0.0,) * (n + 1)
    if n > 1 {
      let (a, bb, cc, d) = ((), (), (), ())
      for i in range(1, n) {
        a.push(hs.at(i - 1))
        bb.push(2 * (hs.at(i - 1) + hs.at(i)))
        cc.push(hs.at(i))
        d.push(
          6 * ((ys.at(i + 1) - ys.at(i)) / hs.at(i) - (ys.at(i) - ys.at(i - 1)) / hs.at(i - 1)),
        )
      }
      let m = n - 1
      for i in range(1, m) {
        let w = a.at(i) / bb.at(i - 1)
        bb.at(i) = bb.at(i) - w * cc.at(i - 1)
        d.at(i) = d.at(i) - w * d.at(i - 1)
      }
      let sol = (0.0,) * m
      sol.at(m - 1) = d.at(m - 1) / bb.at(m - 1)
      for i in range(m - 2, -1, step: -1) {
        sol.at(i) = (d.at(i) - cc.at(i) * sol.at(i + 1)) / bb.at(i)
      }
      for i in range(m) { M.at(i + 1) = sol.at(i) }
    }
    let f(i, t) = {
      let (x0, x1, hi) = (xs.at(i), xs.at(i + 1), hs.at(i))
      (
        -M.at(i) * calc.pow(x1 - t, 2) / (2 * hi)
          + M.at(i + 1) * calc.pow(t - x0, 2) / (2 * hi)
          + (ys.at(i + 1) - ys.at(i)) / hi
          - (M.at(i + 1) - M.at(i)) * hi / 6
      )
    }
    // one line per run of the same style, broken at midnight
    let flush(pts, s) = if pts.len() > 1 {
      place(curve(stroke: s, curve.move(pts.first()), ..pts.slice(1).map(p => curve.line(p))))
    }
    let (pts, style) = ((), none)
    for (i, (a, b, _, e)) in iv.enumerate() {
      if full and (a < 0 or a >= 24) { continue }
      if style != none and (e != style or (a >= 24 and xs.at(i) - 1 < 24 and a - 24 < 0.001)) {
        flush(pts, if style == 1 { st-est } else { st-on })
        pts = if a >= 24 and a - 24 < 0.001 { () } else { (pts.last(),) }
      }
      style = e
      let k = calc.max(2, int((b - a) * 12))
      for j in range(k + 1) {
        let tt = a + (b - a) * j / k
        if j == 0 and pts.len() > 0 { continue }
        let xx = if tt > 24 or (a >= 24) { tt - 24 } else { tt }
        pts.push((x(xx), y(calc.max(0, f(i, tt)))))
      }
    }
    flush(pts, if style == 1 { st-est } else { st-on })
  }
  set text(font: "Fira Sans")
  block(width: W + 49pt, breakable: false, {
    text(8pt, weight: "semibold", cname(c, title))
    if sub != none {
      linebreak()
      text(6.5pt, fill: luma(90), sub)
    }
    v(-1pt)
    box(width: W + 49pt, height: total + 10pt, inset: (left: 41pt, top: 5pt), {
      for (i, (ax, y0)) in (top, bot).zip(tops).enumerate() {
        let ymax = ax.ticks.last()
        let y(v) = y0 + ax.Hh - calc.min(v, ymax) / ymax * ax.Hh
        if slow != none {
          for (h, s) in slow.enumerate() {
            if s {
              place(dx: x(h), dy: y0, rect(
                width: W / 24 + 0.2pt,
                height: ax.Hh,
                fill: shade,
                stroke: none,
              ))
            }
          }
        }
        if closed != none {
          let (a, z) = closed
          place(dx: x(a), dy: y0, hatch(x(z) - x(a), ax.Hh))
        }
        // unlabelled lines at the multiples of `minor` between the ticks
        if "minor" in ax {
          for i in range(1, int(ymax / ax.minor)) {
            let t = i * ax.minor
            if t not in ax.ticks { place(dy: y(t), line(length: W, stroke: 0.3pt + luma(232))) }
          }
        }
        for t in ax.ticks {
          place(dy: y(t), line(length: W, stroke: 0.3pt + luma(if t == 0 { 140 } else { 215 })))
          place(dx: -24pt, dy: y(t) - 4pt, box(width: 20pt, align(right, text(
            6pt,
            fill: luma(90),
            (ax.lab)(t),
          ))))
        }
        // the axis title, turned, beside the axis
        place(dx: -41pt, dy: y0, box(width: 16pt, height: ax.Hh, align(center + horizon, rotate(
          -90deg,
          reflow: true,
          {
            set par(leading: 0.35em)
            align(center, text(6pt, fill: luma(70), ax.unit))
          },
        ))))
        for (name, lc, T) in lines {
          if i == 0 and smooth {
            draw-smooth(T, st(ax, lc), st-dash(ax, lc), y)
          } else if i == 0 {
            draw(T.people, st(ax, lc), y, step)
            if T.est != none { draw(T.est, st-dash(ax, lc), y, step, prev: T.people) }
          } else {
            if T.limit != none { draw(T.limit, st-dash(ax, lc), y, step) }
            draw(T.time, st(ax, lc), y, step)
          }
        }
      }
      // the hours, between the charts
      for (h, l) in ((0, "0"), (6, "6 am"), (12, "noon"), (18, "6 pm"), (24, "24")) {
        place(dx: x(h) - 12pt, dy: top.Hh + 3pt, box(width: 24pt, align(center, text(
          6pt,
          fill: luma(100),
          l,
        ))))
      }
      // names on the hatching (at its top) and the shading (at its foot, below the people's lines)
      // (centred on the hours it names, on one line even where they are narrower)
      let tag(a, z, body, dy: 2pt) = context {
        let b = box(
          fill: if body == [closed] { white } else { shade },
          inset: (x: 1.5pt, y: 1pt),
          text(
            6pt,
            fill: luma(70),
            body,
          ),
        )
        place(dx: (x(a) + x(z)) / 2 - measure(b).width / 2, dy: dy, b)
      }
      if closed != none { tag(..closed, [closed]) }
      // (on the longest run of congested hours)
      if slow != none and slow.any(s => s) {
        let runs = ()
        for (h, s) in slow.enumerate() {
          if not s { continue }
          if runs.len() > 0 and runs.last().at(1) == h { runs.last().at(1) = h + 1 } else {
            runs.push((h, h + 1))
          }
        }
        let (a, z) = runs.sorted(key: r => r.at(0) - r.at(1)).first()
        tag(a, z, [congested], dy: top.Hh - 11pt)
      }
    })
    v(-2pt)
    // the key: the lines by name (when more than one), and what the dashes mean (in the line's colour when it is
    // the only one, grey otherwise)
    let dc = if lines.len() == 1 { lines.first().at(1) } else { luma(90) }
    let key = (
      if lines.len() > 1 { lines.map(((name, lc, T)) => (st(top, lc), name)) } else { () }
        + if Ts.any(T => T.est != none) { ((st-dash(top, dc), est-label),) } else { () }
        + if Ts.any(T => T.limit != none) {
          ((st-dash(bot, dc), [driving at the speed limit]),)
        } else { () }
    )
    box(height: 8pt, text(
      6.5pt,
      key
        .map(((s, k)) => [#box(baseline: -2pt, line(length: 12pt, stroke: s)) #k])
        .join(
          h(
            8pt,
          ),
        ),
    ))
  })
}
// The trips' average lengths, weighted by trips: the subways' (Lines 1 + 2) and the expressways' (401 + Gardiner–DVP)

// the time axis below each chart (both figures)
#let hourly-mins = (
  ticks: (0, 10, 20, 30),
  minor: 5,
  lab: str,
  unit: [average trip \ (minutes)],
  Hh: 52pt,
  thin: true,
)
// ticks every step, up to the first above the highest peak (the curves' highest points, trips.py)
#let hourly-trips(peak, step, minor: none) = (
  ticks: range(0, (calc.floor(peak / step) + 2) * step, step: step),
  ..if minor != none { (minor: minor) },
  lab: t => if t == 0 { "0" } else { fmt(t / 1000) + "k" },
  unit: [trips/hour],
  Hh: 66pt,
)
#let not-counted = [not counted (estimated)]

// The totals: Lines 1 + 2 against 401 + Gardiner–DVP.
#let hourly-total-chart() = {
    charttitle([Trips and trip time for subways and expressways], none)
    set align(left)
    let trips = hourly-trips(
      calc.max(TR.subways.curve_peak, TR.expressways.curve_peak),
      40000,
      minor: 20000,
    )
    let T = hour-totals
    tilegrid(
      hourstack(
        [Subways (Lines 1 + 2)],
        ttc,
        ((none, ttc, T.sub),),
        trips,
        hourly-mins,
        step: true,
        smooth: true,
        est-label: not-counted,
      ),
      hourstack(
        [Expressways (401 + Gardiner–DVP)],
        hwy,
        ((none, hwy, T.exp),),
        trips,
        hourly-mins,
        smooth: true,
      ),
    )
  }

// The four corridors one by one.
#let hourly-corridor-chart() = {
    charttitle([Trips and trip time for each subway and expressway], none)
    set align(left)
    let trips = hourly-trips(
      calc.max(..("l1", "l2", "h401", "gdvp").map(k => TR.at(k).curve_peak)),
      25000,
    )
    let P = hour-corridors
    tilegrid(
      hourstack(
        [Subways (Line 1, Line 2)],
        ttc,
        (([Line 1], l1c, P.l1), ([Line 2], ttc, P.l2)),
        trips,
        hourly-mins,
        step: true,
        smooth: true,
        est-label: not-counted,
      ),
      hourstack(
        [Expressways (401, Gardiner–DVP)],
        hwy,
        (([401], hwy, P.h401), ([Gardiner–DVP], gdc, P.gdvp)),
        trips,
        hourly-mins,
        smooth: true,
      ),
    )
  }
