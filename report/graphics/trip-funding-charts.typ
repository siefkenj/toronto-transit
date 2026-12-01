// The charts of the report's section "Commuter costs"
// (@fig-trip-funding and @fig-trip-split). The report imports funding-chart() and split-chart() and adds the
// captions; compiling this file on its own shows both charts, for editing:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/graphics/trip-funding-charts.typ
// (or open it in the Tinymist preview). Reads data-analysis/output/model.json (run data-analysis/model.py).
#import "../lib.typ": *
#let d = output("model")
#let RY = d.rider_year_trips

#let TF = d.trip_funding
// Every bar carries its amount in white, so every bar colour is dark enough for it (≥ 4.5:1 against white, but the
// tax purple and the budget greys more). The three sources validated together (dataviz validate_palette.js, light).
#let c-direct = rgb("#a8640f") // what you pay yourself
#let c-tax = rgb("#6a4fb3") // what you pay indirectly, through taxes
#let c-ext = rgb("#00809a") // outside money: advertisers, employers, landlords, shops
// One rider-year's money, by who pays it and where it goes (all 2026 $ per rider-year, historical basis).
#let fund(k) = {
  let R = TF.at(k).ry
  let X = d.at(k)
  let road = k in ("h401", "gdvp")
  // Fees at public parking pay first for the public spaces; anything left over reduces what taxes must pay
  // for the corridor, and any shortfall is paid from taxes.
  let fee-park = calc.min(R.park_fees_pub, R.park_from_pub)
  let fee-surplus = R.park_fees_pub - fee-park
  let tax-park = R.park_from_pub - fee-park
  (
    direct: R.fares + R.park_fees_pub + R.fuel_taxes + R.running + R.park_fees_priv,
    tax: R.taxpayers,
    ext: R.ads_rents + R.park_free,
    allin: R.allin,
    road: road,
    // into the corridor's budget (subways: with the TTC's commuter lots)
    budget: if road { R.corridor } else { R.corridor + R.park_from_pub },
    budget-direct: if road { R.fuel_taxes + fee-surplus } else { R.fares + R.park_fees_pub },
    budget-tax: if road { R.taxpayers - tax-park } else { R.taxpayers },
    budget-ext: R.ads_rents,
    // parking at the destination (roads only)
    park: R.park_from_pub + R.park_direct,
    park-direct: fee-park + R.park_fees_priv,
    park-tax: tax-park,
    park-ext: R.park_free,
    car: R.running,
    // the rest of owning the car (purchase, financing, insurance, registration): a dashed add-on, not in the totals
    own: if road { X.private_ry.full - X.private_ry.marginal } else { 0 },
    // what "Your direct cost" and "Outside money" are made of
    direct-parts: (
      ([Fares], R.fares),
      ([Parking fees], R.park_fees_pub + R.park_fees_priv),
      ([Fuel taxes], R.fuel_taxes),
      ([Car running costs], R.running),
    ),
    ext-parts: (([Advertising and rents], R.ads_rents), (["Free" parking], R.park_free)),
    // what the budget buys
    parts: if road {
      (([Construction], X.ry.amort_hist), ([Repairs and replacement], X.ry.rehab), ([Operations and upkeep], X.ry.om))
    } else {
      (
        ([Construction], X.ry.amort_hist),
        ([Repairs and replacement], X.ry.renewal),
        ([Operations and upkeep], X.ry.opex),
        ([Commuter lots], X.parking.ry),
      )
    },
  )
}
#let fsh(k, p) = fund(k).at(p) / fund(k).allin
// Two corridors merged into one average rider-year, weighted by rider-years (each corridor's trips ÷ 480), so a
// corridor counts in proportion to its use.
#let fund-avg(keys) = {
  let w = keys.map(k => d.at(k).rider_years_k)
  let tw = w.sum()
  let Fs = keys.map(fund)
  let avg(f) = Fs.zip(w).map(((F, x)) => f(F) * x).sum() / tw
  let out = (road: Fs.first().road, weights: keys.zip(w.map(x => x / tw)).to-dict())
  for (key, v) in Fs.first() {
    if type(v) in (int, float) { out.insert(key, avg(F => F.at(key))) }
  }
  for key in ("parts", "direct-parts", "ext-parts") {
    out.insert(
      key,
      Fs.first().at(key).enumerate().map(((i, (n, v))) => (n, avg(F => F.at(key).at(i).at(1)))),
    )
  }
  out
}
#let SUB = fund-avg(("l1", "l2"))
#let EXP = fund-avg(("h401", "gdvp"))

// What makes up "Your direct cost" and "Outside money" in one rider-year (or an averaged one), for annotating the
// charts. Each is a list of (label, $ per rider-year) pairs; zero items are left out.
#let direct-parts(F) = F.direct-parts.filter(((n, v)) => v > 0.5)
#let ext-parts(F) = F.ext-parts.filter(((n, v)) => v > 0.5)

// One year of commuting, by subway and by expressway: who pays, the budget it goes into and what it buys. With
// by-corridor, the four corridors one by one (Line 1, Line 2, the 401, the Gardiner–DVP) instead of the two averages,
// on the same scale. A chart of panels (lib.typ panels()): side by side in the PDF, one under another on a phone.
// funding-chart() lays it out as in the PDF.
#let funding-panels(by-corridor: false) = {
  let W = 236pt
  let xs = (66pt, 112pt, 165pt)
  let gap = 11pt
  let kk = 0.036pt // points per dollar, the same in both panels
  // direct-label, ext-label: each panel's own names for "Your direct cost" and "Outside money" (annotations)
  let panel(
    F,
    title,
    budget-name,
    c,
    weights,
    direct-label: [Your direct cost],
    ext-label: [Outside money],
    bar-c: none, // the budget's bars, where c is too light for white amounts
  ) = {
    let road = F.road
    let c-bar = if bar-c == none { c } else { bar-c }
    let lab(name, v) = [*#name* \ #usd(v)]
    // a bar's label, with its name and amount also apart: the amount goes on the bar and the name beside it (on a
    // middle bar, the whole label goes on the bar when it fits)
    let jlab(name, v) = (lab: lab(name, v), name: [*#name*], amt: usd(v))
    let nodes = (
      (
        id: "tax",
        col: 0,
        fill: c-tax,
        val: F.tax,
        lines: 2,
        ..jlab([Your indirect cost (taxes)], F.tax),
      ),
      (
        id: "direct",
        col: 0,
        lines: 3,
        fill: c-direct,
        val: F.direct,
        ..jlab(direct-label, F.direct),
      ),
      (
        id: "ext",
        col: 0,
        lines: 3,
        fill: c-ext,
        val: F.ext,
        ..jlab(ext-label, F.ext),
      ),
      (
        id: "budget",
        col: 1,
        fill: c-bar.darken(20%),
        val: F.budget,
        above: true,
        ..jlab(budget-name, F.budget),
      ),
      ..if road {
        (
          (id: "car", col: 1, fill: luma(80), val: F.car, ..jlab([Car], F.car)),
          (id: "park", col: 1, fill: luma(80), val: F.park, ..jlab([Parking], F.park)),
        )
      },
      ..F
        .parts
        .enumerate()
        .map(((i, (n, v))) => (
          id: "p" + str(i),
          col: 2,
          fill: c-bar,
          val: v,
          // the two longer names wrap onto a second line
          lines: if n in ([Repairs and replacement], [Operations and upkeep]) { 2 } else { 1 },
          ..jlab(n, v),
        )),
      ..if road {
        (
          (
            id: "run",
            col: 2,
            fill: luma(115),
            val: F.car,
            lines: 1,
            ..jlab([Fuel, tires, upkeep], F.car),
          ),
          (
            id: "space",
            col: 2,
            fill: luma(115),
            val: F.park,
            lines: 1,
            ..jlab([Parking space], F.park),
          ),
        )
      },
      ..if road {
        (
          // the rest of owning the car: a separate, detached stream, not in the totals
          (
            id: "own-src",
            col: 0,
            fill: c-direct,
            dashed: true,
            detached: true,
            val: F.own,
            lab: [*Owning the car* \ #usd(F.own) · also yours, \ not in the totals],
            name: [*Owning the car* \ also yours, \ not in the totals],
            amt: usd(F.own),
            lines: 3,
          ),
          (
            id: "own-car",
            col: 1,
            fill: luma(80),
            dashed: true,
            detached: true,
            val: F.own,
            ..jlab([Your car: owning it], F.own),
          ),
          (
            id: "own",
            col: 2,
            fill: luma(115),
            dashed: true,
            detached: true,
            val: F.own,
            ..jlab([Depreciation and insurance], F.own),
          ),
        )
      },
    ).filter(n => n.val > 0.5)
    let band(c) = c.transparentize(50%)
    let links = (
      // listed so that no two bands cross: taxes on top, then your direct cost, then outside money
      (from: "tax", to: "budget", val: F.budget-tax, fill: band(c-tax)),
      (from: "direct", to: "budget", val: F.budget-direct, fill: band(c-direct)),
      ..if road {
        (
          (from: "direct", to: "car", val: F.car, fill: band(c-direct)),
          (from: "tax", to: "park", val: F.park-tax, fill: band(c-tax)),
          (from: "direct", to: "park", val: F.park-direct, fill: band(c-direct)),
        )
      },
      (from: "ext", to: "budget", val: F.budget-ext, fill: band(c-ext)),
      ..if road { ((from: "ext", to: "park", val: F.park-ext, fill: band(c-ext)),) },
      ..F
        .parts
        .enumerate()
        .map(((i, (n, v))) => (from: "budget", to: "p" + str(i), val: v, fill: band(c-bar))),
      ..if road {
        (
          (from: "car", to: "run", val: F.car, fill: luma(150).transparentize(55%)),
          (
            from: "own-src",
            to: "own-car",
            val: F.own,
            fill: c-direct.lighten(55%).transparentize(45%),
            dashed: true,
          ),
          (
            from: "own-car",
            to: "own",
            val: F.own,
            fill: luma(200).transparentize(40%),
            dashed: true,
          ),
          (from: "park", to: "space", val: F.park, fill: luma(150).transparentize(55%)),
        )
      },
    ).filter(l => l.val > 0.5)
    let dgap = 22pt // the space between the counted streams and the detached ownership stream
    // On the expressway, what the road budget buys is three thin bars whose names take two lines each: more space
    // between the right-hand bars keeps each name beside its own bar.
    let gaps = if road { (gap, gap, 20pt) } else { (gap, gap, gap) }
    let H = (
      calc.max(
        ..range(3).map(cc => {
          let col = nodes.filter(n => n.col == cc)
          let g = gaps.at(cc)
          col.map(n => calc.max(n.val * kk, 1.4pt)).sum() + g * (col.len() - 1) + if road { dgap - g } else { 0pt }
        }),
      )
        + 18pt
    )
    block(width: W, breakable: false, {
      set align(left)
      set par(justify: false)
      text(font: "Fira Sans", size: 8.5pt, weight: "bold", cname(c, title))
      h(4pt)
      text(font: "Fira Sans", size: 7.5pt)[#usd(F.allin) a year · #usd(F.allin / RY, dec: 2) a
        trip#if road [
          \ with car ownership: #usd(F.allin + F.own) a year · #usd((F.allin + F.own) / RY, dec: 2)
          a trip]#if weights != none [
          \ #text(fill: luma(90), weights)]]
      v(-2pt)
      alluvial(
        nodes,
        links,
        xs,
        kk,
        H,
        gap: gaps,
        lw: 62pt,
        lw-last: 70pt,
        W: W,
        dgap: dgap,
        dash-lighten: 0%,
      )
    })
  }
  let sub-labels = (direct-label: [Your direct cost (tickets)], ext-label: [Outside money (advertising)])
  let exp-labels = (
    direct-label: [Your direct cost (parking, fuel fees, maintenance)],
    ext-label: [Outside money (free parking)],
  )
  let tiles = if by-corridor {
    (
      panel(fund("l1"), [Line 1], [Subway budget], l1c, none, bar-c: rgb("#8a6800"), ..sub-labels),
      panel(fund("l2"), [Line 2], [Subway budget], ttc, none, ..sub-labels),
      panel(fund("h401"), [Highway 401], [Road budget], hwy, none, ..exp-labels),
      panel(fund("gdvp"), [Gardiner–DVP], [Road budget], gdc, none, ..exp-labels),
    )
  } else { (
    panel(
      SUB,
      [Subway],
      [Subway budget],
      ttc,
      [weighted by use: Line 1 #pct(SUB.weights.l1) · Line 2 #pct(SUB.weights.l2)],
      ..sub-labels,
    ),
    panel(
      EXP,
      [Expressway],
      [Road budget],
      hwy,
      [weighted by use: 401 #pct(EXP.weights.h401) · Gardiner–DVP #pct(EXP.weights.gdvp)],
      ..exp-labels,
    ),
  ) }
  panels(
    if by-corridor [One year of commuting, corridor by corridor: who pays, and what it pays for] else [One year
      of commuting: who pays, and what it pays for],
    [2026 \$ per rider-year (#RY one-way trips), historical basis · all panels drawn to the same
      scale · roads: per car occupant · dashed = the rest of owning the car, not in the totals],
    row-gutter: if by-corridor { 14pt } else { 6pt },
    foot: {
      v(2pt)
      align(center, text(font: "Fira Sans", size: 7.5pt)[#swatch(c-direct, [Your direct cost]) #swatch(
          c-tax,
          [Your indirect cost (taxes)],
        ) #swatch(c-ext, [Outside money])])
    },
    ..tiles,
  )
}
#let funding-chart(by-corridor: false) = panels-pdf(funding-panels(by-corridor: by-corridor))

// Who pays for one year of commuting, corridor by corridor: shares of each all-in cost.
#let split-chart() = {
  let W = 290pt
  charttitle([Who pays for one year of commuting], [Bar length = share of each corridor's all-in
    cost · amounts in 2026 \$ per rider-year (#RY one-way trips)])
  set align(left)
  v(8pt)
  let row(k) = {
    let F = fund(k)
    bar(
      (
        (v: fsh(k, "direct"), fill: c-direct, name: "Your direct cost", val: usd(F.direct)),
        // a sliver too thin to label is named in the end label instead
        (
          v: fsh(k, "tax"),
          fill: c-tax,
          ..if fsh(k, "tax") >= 0.03 {
            (name: "Your taxes", val: usd(F.tax))
          },
        ),
        (
          v: fsh(k, "ext"),
          fill: c-ext,
          ..if fsh(k, "ext") >= 0.03 {
            (name: "Outside money", val: usd(F.ext))
          },
        ),
      ).filter(p => p.v > 0),
      W,
    )
  }
  let endl(k) = {
    let F = fund(k)
    let small = (("tax", "taxes"), ("ext", "outside")).filter(((p, n)) => fsh(k, p) < 0.03)
    box(baseline: 30%, text(font: "Fira Sans", size: 7.5pt)[
      *#usd(F.allin)* · #usd(F.allin / RY, dec: 2)/trip \
      #text(fill: luma(90))[#(
        small.map(((p, n)) => n + " " + usd(F.at(p)))
          + if F.road { ("+ " + usd(F.own) + " ownership",) } else { () }
      ).join(" · ")]
    ])
  }
  grid(
    columns: (78pt, auto, 1fr),
    row-gutter: 18pt,
    column-gutter: 6pt,
    align: (right + horizon, left + horizon, left + horizon),
    barlabel[#cname(l1c)[Line 1]], row("l1"), endl("l1"),
    barlabel[#cname(ttc)[Line 2]], row("l2"), endl("l2"),
    barlabel[#cname(hwy)[401 (car occupant)]], row("h401"), endl("h401"),
    barlabel[#cname(gdc)[Gardiner–DVP (car occupant)]], row("gdvp"), endl("gdvp"),
  )
}

// Who pays for one year of commuting, by subway and by expressway (each the use-weighted average of its two
// corridors, as in funding-chart()), on one dollar scale so the bars compare directly. The rest of owning the car
// is a dotted box at the end of the expressway bar: also yours, but not in the totals.
#let dollar-chart() = {
  charttitle([One year of commuting, in dollars], [2026 \$ per rider-year (#RY one-way trips), historical basis ·
    both bars drawn to the same scale · dotted = the rest of owning the car, not in the totals])
  set align(left)
  let lw = 64pt // row labels
  let ew = 126pt // room after the longest bar for its total
  let W = TW - lw - 6pt // the bars and their totals
  let top = calc.max(..(SUB, EXP).map(F => F.allin + F.own))
  let step = 1000 // axis ticks
  let vmax = calc.ceil(top / 500) * 500
  let sc = (W - ew - 3pt) / top
  // A segment too narrow for its label gets a short one above it, with a tick (bar's `above`).
  let seg(v, fill, name) = (v: v, fill: fill, name: name, val: usd(v))
  let row(F) = bar(
    (
      seg(F.direct, c-direct, "Your direct cost"),
      seg(F.tax, c-tax, "Your taxes"),
      seg(F.ext, c-ext, "Outside money"),
      ..if F.own > 0.5 {
        ((
          v: F.own,
          fill: c-direct.lighten(85%),
          dashed: true,
          dash: "dotted",
          stroke: c-direct,
          thickness: 1pt,
          tc: c-direct.darken(30%),
          name: "Owning the car",
          val: usd(F.own),
        ),)
      },
    ).filter(p => p.v > 0.5),
    sc,
  )
  let endl(F) = box(baseline: 30%, text(font: "Fira Sans", size: 7.5pt)[
    *#usd(F.allin)* · #usd(F.allin / RY, dec: 2)/trip#if F.road [ \
      #text(fill: luma(90))[with the car: #usd(F.allin + F.own) · #usd((F.allin + F.own) / RY, dec: 2)/trip]]
  ])
  // a dollar axis under the bars
  let axis = box(width: W, height: 12pt, {
    for t in range(0, vmax + 1, step: step).filter(t => t <= top) {
      place(dx: t * sc, dy: 0pt, line(angle: 90deg, length: 3pt, stroke: 0.5pt + luma(120)))
      place(dx: t * sc - 15pt, dy: 4pt, box(width: 30pt, align(center, text(
        font: "Fira Sans",
        6.5pt,
        fill: luma(90),
        usd(t),
      ))))
    }
  })
  v(10pt)
  grid(
    columns: (lw, W),
    row-gutter: (22pt, 2pt),
    column-gutter: 6pt,
    align: (right + horizon, left + horizon),
    barlabel[#text(fill: ttc, weight: "semibold")[Subway] \ #text(size: 6.5pt, fill: luma(90))[Lines 1 + 2]],
    barrow(row(SUB), endl(SUB)),
    barlabel[#text(fill: hwy, weight: "semibold")[Expressway] \ #text(size: 6.5pt, fill: luma(90))[401 + G–DVP,
        per car occupant]],
    barrow(row(EXP), endl(EXP)),
    [], axis,
  )
  v(4pt)
  align(center, text(font: "Fira Sans", size: 7.5pt)[#swatch(c-direct, [Your direct cost]) #swatch(
      c-tax,
      [Your indirect cost (taxes)],
    ) #swatch(c-ext, [Outside money]) #box(baseline: 1pt)[#box(width: 8pt, height: 8pt, fill: c-direct.lighten(85%), stroke: (
        paint: c-direct,
        thickness: 1pt,
        dash: "dotted",
      ))#h(2pt)Owning the car (not in the totals)]])
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: TW + 1in, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#show table: set text(font: "Fira Sans", size: 8.6pt)
#funding-chart()
#v(24pt)
#funding-chart(by-corridor: true)
#v(24pt)
#split-chart()
#v(24pt)
#dollar-chart()
