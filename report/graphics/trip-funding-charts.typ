// The charts of the report's section "Commuter Costs"
// (@fig-trip-funding and @fig-trip-funding-road). The report imports funding-panels() and adds the
// captions; compiling this file on its own shows its charts, for editing:
//   typst compile --root . --ignore-system-fonts --font-path report/fonts report/graphics/trip-funding-charts.typ
// (or open it in the Tinymist preview). Reads data-analysis/output/model.json (run data-analysis/model.py).
#import "../lib.typ": *
#let d = output("model")
#let RY = d.rider_year_trips
#let ptrip(x) = cad(x / RY, dec: 2) // an amount per rider-year, in $ per one-way trip

#let TF = d.trip_funding
#let FA = d.fares
// Every bar carries its amount in white, so every bar colour is dark enough for it (≥ 4.5:1 against white, but the
// tax purple and the budget greys more). The three sources validated together (dataviz validate_palette.js, light).
#let c-direct = rgb("#a8640f") // what you pay yourself
#let c-tax = rgb("#6a4fb3") // what you pay indirectly, through taxes
#let c-ext = rgb("#00809a") // outside money: advertisers, employers, landlords, shops
// The narrow charts' (funding-panels(narrow: true)) bars below the payers, also the names in funding-table(): the
// budget, what it buys, and parking (more about each where funding-panels() uses them).
#let c-budget = rgb("#2b3a55")
#let c-buys = (rgb("#b8456a"), rgb("#b97c12"), rgb("#2878a8"), luma(155))
#let c-buys-ink = (rgb("#b8456a"), rgb("#8a5c0d"), rgb("#2878a8"), rgb("#6e6e6e"))
#let (c-park, c-space) = (rgb("#1d6a31"), rgb("#2c8541"))
// One rider-year's money, by who pays it and where it goes (all 2026 $ per rider-year, historical basis).
// dfare: $ per subway trip added to the fares, for the alternative fare counts at the end of this file (the report's
// "Fares per trip"). The subway's cost is the same; what the fares add, taxes no longer pay.
// park-k: the roads' parking (costed per trip, a whole space for each one: model.py) times this, with what taxes and
// the all-in pay for it; fund-avg() sets it to 1 ÷ its journeys factor, so a journey has one space, not one a road.
#let fund(k, dfare: 0, park-k: 1) = {
  let R = TF.at(k).ry
  if k in ("l1", "l2") and dfare != 0 {
    R = (..R, fares: R.fares + dfare * RY, taxpayers: R.taxpayers - dfare * RY)
  }
  if k in ("h401", "gdvp") and park-k != 1 {
    let g = park-k - 1
    R = (
      ..R,
      // (taxes pay for the public spaces only where their fees fall short)
      taxpayers: R.taxpayers + g * calc.max(0, R.park_from_pub - R.park_fees_pub),
      allin: R.allin + g * (R.park_from_pub + R.park_fees_priv + R.park_free),
      park_fees_pub: R.park_fees_pub * park-k,
      park_from_pub: R.park_from_pub * park-k,
      park_fees_priv: R.park_fees_priv * park-k,
      park_free: R.park_free * park-k,
      park_direct: R.park_direct * park-k,
    )
  }
  let X = d.at(k)
  let road = k in ("h401", "gdvp")
  // Fees at public parking pay for the public spaces; anything left over is the City's (general revenue, as are
  // the drivers' fuel taxes: not spent on the corridor, so not in the totals), and any shortfall is paid from taxes.
  let fee-park = calc.min(R.park_fees_pub, R.park_from_pub)
  let fee-surplus = R.park_fees_pub - fee-park
  let tax-park = R.park_from_pub - fee-park
  (
    direct: R.fares + fee-park + R.running + R.park_fees_priv,
    tax: R.taxpayers,
    ext: R.ads_rents + R.park_free,
    allin: R.allin,
    road: road,
    // into the corridor's budget (subways: with the TTC's commuter lots)
    budget: if road { R.corridor } else { R.corridor + R.park_from_pub },
    budget-direct: if road { 0 } else { R.fares + R.park_fees_pub },
    budget-tax: if road { R.taxpayers - tax-park } else { R.taxpayers },
    budget-ext: R.ads_rents,
    // what drivers pay that goes into general revenue, not their corridor: fuel taxes and the City's surplus on its
    // parking (a dashed add-on, not in the totals: funding-panels(front: true))
    fuel-tax: R.fuel_taxes,
    fee-surplus: fee-surplus,
    gen-rev: R.fuel_taxes + fee-surplus,
    // running the car: fuel before tax, and maintenance and tires, in the road's ratio (its fuel use depends on its
    // speeds: model.py CAR_L_PER_KM)
    fuel-pre: if road { R.running * X.fuel_per_km / X.running_per_km } else { 0 },
    upkeep: if road { R.running * d.car.maintenance_per_km / X.running_per_km } else { 0 },
    // parking at the destination (roads only)
    park: R.park_from_pub + R.park_direct,
    park-direct: fee-park + R.park_fees_priv,
    park-tax: tax-park,
    park-ext: R.park_free,
    car: R.running,
    // the rest of owning a car (purchase, financing, insurance, registration): a dashed add-on, not in the totals
    own: if road { X.private_ry.full - X.private_ry.marginal } else { 0 },
    // what it is made of: depreciation and insurance, each spread over the same km a year (model.py CAR), so split
    // in the ratio of their yearly costs
    own-dep: if road {
      (
        (X.private_ry.full - X.private_ry.marginal)
          * d.car.depreciation_year
          / (
            d.car.depreciation_year + d.car.insurance_year
          )
      )
    } else { 0 },
    own-ins: if road {
      (
        (X.private_ry.full - X.private_ry.marginal)
          * d.car.insurance_year
          / (
            d.car.depreciation_year + d.car.insurance_year
          )
      )
    } else { 0 },
    // the rest of a whole journey's average fare, which the per-boarding count gives the journey's other boardings
    // (buses, streetcars, the other line): a dashed add-on, not in the totals (funding-panels(front: true))
    transfers: if road { 0 } else { FA.per_journey * RY - R.fares },
    // what "Your direct cost" and "Outside money" are made of
    direct-parts: (
      ([Fares], R.fares),
      ([Parking fees], fee-park + R.park_fees_priv),
      ([Car running costs], R.running),
    ),
    ext-parts: (([Advertising and rents], R.ads_rents), (["Free" parking], R.park_free)),
    // what the budget buys
    // Other: policing, fire, the public health care of collisions and injuries, and (roads) the highway authority's
    // overhead, and (subways) the TTC's commuter lots (model.py; the report's text explains them)
    parts: if road {
      (
        ([Construction], X.ry.amort_hist),
        ([Renewal], X.ry.rehab),
        ([Operations], X.ry.om),
        ([Other], X.ry.other),
      )
    } else {
      (
        ([Construction], X.ry.amort_hist),
        ([Renewal], X.ry.renewal),
        ([Operations], X.ry.opex),
        ([Other], X.parking.ry + X.ry.other),
      )
    },
  )
}
#let fsh(k, p, dfare: 0) = fund(k, dfare: dfare).at(p) / fund(k, dfare: dfare).allin
// Two corridors merged into one average rider-year, weighted by rider-years (each corridor's trips ÷ RY), so a
// corridor counts in proportion to its use. journeys: a trip on both corridors counts once (linked_trips.py, central
// factor), so every amount rises by the pair's journeys factor, except the roads' parking: a journey parks once, so
// it stays one space a trip. The transfers' share of a whole journey's fare is what is left of that fare after the
// subway's (larger) share. false: a trip on each corridor, as each corridor's own figures count it (the report's
// @journeys compares the two).
#let LJ = output("linked_trips")
// fi: which of linked_trips.py's (low, central, high) factors.
#let fund-avg(keys, dfare: 0, journeys: true, fi: 1) = {
  let w = keys.map(k => d.at(k).rider_years_k)
  let tw = w.sum()
  let road = keys.first() in ("h401", "gdvp")
  let f = if not journeys { 1 } else if road { LJ.expressways.factor.at(fi) } else {
    LJ.subways.factor.at(fi)
  }
  let Fs = keys.map(k => fund(k, dfare: dfare, park-k: 1 / f))
  let avg(g) = Fs.zip(w).map(((F, x)) => g(F) * x).sum() / tw * f
  let out = (road: road, weights: keys.zip(w.map(x => x / tw)).to-dict(), journey-factor: f)
  for (key, v) in Fs.first() {
    if type(v) in (int, float) { out.insert(key, avg(F => F.at(key))) }
  }
  // transfers = a whole journey's fare - the subway's fares (fund()); only the subway's fares scale
  if not road {
    out.insert("transfers", calc.max(
      0,
      FA.per_journey * RY - (FA.per_journey * RY * f - out.transfers),
    ))
  }
  for key in ("parts", "direct-parts", "ext-parts") {
    out.insert(
      key,
      Fs.first().at(key).enumerate().map(((i, (n, v))) => (n, avg(F => F.at(key).at(i).at(1)))),
    )
  }
  out
}
// The subway and the expressway averaged, a trip on both lines or both expressways counted once (the report's
// summary and @fig-trip-funding, @fig-trip-funding-road); -each: a trip on each corridor (@journeys's table).
#let SUB = fund-avg(("l1", "l2"))
#let EXP = fund-avg(("h401", "gdvp"))
#let SUB-each = fund-avg(("l1", "l2"), journeys: false)
#let EXP-each = fund-avg(("h401", "gdvp"), journeys: false)

// What makes up "Your direct cost" and "Outside money" in one rider-year (or an averaged one), for annotating the
// charts. Each is a list of (label, $ per rider-year) pairs; zero items are left out.
#let direct-parts(F) = F.direct-parts.filter(((n, v)) => v > 0.5)
#let ext-parts(F) = F.ext-parts.filter(((n, v)) => v > 0.5)

// The breakdowns of @fig-trip-funding and @fig-trip-funding-road as a table, $ per one-way trip: the mode's average
// (a trip on both of its corridors counted once, as in the charts) and each corridor. mode: "subway" or "road".
// Each row looks like its bar in the charts: the whole row filled in the bar's colour with white text (the dashed
// streams not in the totals: their light fill and dark name), the rows touching.
// Each amount has its uncertainty, from its likely (80%) range (backtest.py mc.breakdown): a narrow range as ± its
// larger side, a percentage of the amount, in grey (white on the dark rows); a wide one (±30% or more), which a ± would
// misstate (the errors multiply: a range of ÷2 to ×3 is lopsided, and a percentage past 100% means little), as the
// range itself, in red (a light pink on the dark rows, where red would not read).
// Each amount and its uncertainty are two columns, the amounts right-aligned in tabular figures so that their decimal points
// line up. The web page's export drops table fills and alignment, so there the table is built as HTML.
#let BD = output("backtest").mc.breakdown
#let funding-table(mode) = {
  let road = mode == "road"
  let keys = if road { ("h401", "gdvp") } else { ("l1", "l2") }
  let Fs = (if road { EXP } else { SUB },) + keys.map(k => fund(k))
  let Bs = (if road { "expressways" } else { "subways" },) + keys
  let m(v) = if v < 0 { "−" + cad(-v / RY, dec: 2) } else { cad(v / RY, dec: 2) }
  // the streams not in the totals, as in the charts: a light fill, named in a darker brown
  let (light, light-ink) = (c-direct.lighten(70%), c-direct.darken(18%))
  let pink = rgb("#ffd6d6")
  // a row: its name, its fill and text colour (fill none: plain), and per column the amount and its ± (none: published)
  // with the ±'s colour; q names the range in BD; the ± is the range's larger side as a share of its central value
  // (so the parts of owning a car can share its range)
  let row(name, g, fill, ink: white, q: none, bold: false) = (
    kind: "row",
    name: name,
    fill: fill,
    ink: ink,
    bold: bold,
    vals: Fs
      .zip(Bs)
      .map(((F, b)) => {
        let amt = m(g(F))
        if q == none { return (amt, none, none) }
        let r = BD.at(b).at(q)
        let (p, as-range) = unc-pct(r.central, r.p10, r.p90)
        let dark = fill not in (none, light)
        // (the range as shares of its central value, times the amount: the parts of owning a car share its range)
        let k = g(F) / r.central
        let ink = if p < 30 { if dark { white } else { luma(120) } } else { if dark { pink } else { wide-col } }
        if as-range { (amt, [#m(r.p10 * k)–#m(r.p90 * k)], ink) } else { (amt, [±#p%], ink) }
      }),
  )
  // a group's heading row; unc: also "(uncertainty)" over each uncertainty column (the first group's, under the header)
  let group(name, unc: false) = (kind: "group", name: name, unc: unc)
  let unc-head = text(size: 0.85em, fill: luma(110))[(uncertainty)]
  // a blank band before a group (not the first): the groups apart, the rows within each touching
  let gap = (kind: "gap")
  let fare(F) = F.direct-parts.first().at(1)
  let rows = (
    group([Who pays], unc: true),
    row([Direct cost], F => F.direct, c-direct, q: "direct", bold: true),
    ..if road {
      (
        row([Fuel (before its taxes)], F => F.fuel-pre, c-direct, q: "fuel"),
        row([Maintenance and tires], F => F.upkeep, c-direct, q: "upkeep"),
        row([Parking fees], F => F.park-direct, c-direct, q: "fees"),
      )
    } else {
      (
        row([Fare#super[†]], fare, c-direct, q: "fare"),
        row([Commuter lot fees], F => F.direct - fare(F), c-direct, q: "lots"),
      )
    },
    row([Indirect cost (taxes)], F => F.tax, c-tax, q: "tax", bold: true),
    row(
      if road [Outside money ("free" parking)] else [Outside money (advertising and rents)],
      F => F.ext,
      c-ext,
      q: "ext",
      bold: true,
    ),
    row([All-in cost], F => F.allin, none, ink: black, q: "allin", bold: true),
    gap,
    group[Where it goes],
    row(
      if road [Road budget] else [Subway budget],
      F => F.budget,
      c-budget,
      q: "budget",
      bold: true,
    ),
    // (other's grey, darkened as for its name in the charts, so that white reads on it)
    ..range(4).map(i => row(
      Fs.first().parts.at(i).at(0),
      F => F.parts.at(i).at(1),
      if i == 3 { c-buys-ink.at(3) } else { c-buys.at(i) },
      q: "p" + str(i),
    )),
    ..if road {
      (
        row(
          [Running a car (fuel, tires, maintenance)],
          F => F.car,
          luma(80),
          q: "car",
          bold: true,
        ),
        row([Parking space], F => F.park, c-space, q: "park", bold: true),
      )
    },
    gap,
    group[Not in the totals],
    ..if road {
      (
        row([Owning a car], F => F.own, light, ink: light-ink, q: "own", bold: true),
        row([Purchase cost (depreciation)], F => F.own-dep, luma(115), q: "own"),
        row([Insurance], F => F.own-ins, luma(115), q: "own"),
        row(
          [General revenue (fuel taxes, Green P's surplus)],
          F => F.gen-rev,
          light,
          ink: light-ink,
          q: "gen",
          bold: true,
        ),
      )
    } else {
      (row([Transfers], F => F.transfers, light, ink: light-ink, q: "transfers", bold: true),)
    },
  )
  let heads = (
    [Per trip, 2026 \$#if road [, per car occupant]],
    [Average],
    ..if road { (text(fill: hwy)[401], text(fill: gdc)[Gardiner–DVP]) } else {
      (text(fill: l1c)[Line 1], text(fill: ttc)[Line 2])
    },
  )
  // the key to the ±, as under the at-a-glance tables
  let key = [
    #if not road [#super[†]Only the portion of the fare spent on the subway is included. Line 1's
      also counts the #cad(d.l1.pay_detail_ry.hist_riders / RY, dec: 2) a trip of its 1954
      construction, which was paid from fares. \ ]
    #unc-key
  ]
  let bold(r, body) = if r.bold { strong(body) } else { body }
  context if target() == "html" {
    let css(c) = c.to-hex()
    let td(body, style: "", ..attrs) = html.elem(
      "td",
      attrs: (style: "vertical-align: baseline; border: none; " + style, ..attrs.named()),
      body,
    )
    html.elem("table", {
      html.elem("thead", html.elem("tr", {
        // (ruled in black under the header, as in the PDF)
        let rule = "border-bottom: 1.5px solid #000; "
        html.elem("th", attrs: (style: rule), heads.first())
        for h in heads.slice(1) {
          html.elem("th", attrs: (colspan: "2", style: rule + "text-align: center"), h)
        }
      }))
      html.elem("tbody", {
        for r in rows {
          if r.kind == "gap" {
            html.elem("tr", td(colspan: "7", style: "height: 0.6rem; padding: 0; border: none", []))
          } else if r.kind == "group" {
            let g = "background: #f0f0f0; border: 1px solid #f0f0f0; "
            html.elem("tr", if r.unc {
              td(style: g, strong(r.name))
              for _ in range(3) {
                td(style: g, [])
                td(style: g + "white-space: nowrap", unc-head)
              }
            } else { td(colspan: "7", style: g, strong(r.name)) })
          } else {
            // (the whole row painted, its rule in its own colour, so that the rows touch as in the PDF)
            let paint = if r.fill == none { "" } else {
              let c = css(r.fill)
              "background: " + c + "; color: " + css(r.ink) + "; border: 1px solid " + c + "; "
            }
            html.elem("tr", {
              td(style: paint, bold(r, if r.bold { r.name } else [#indent#r.name]))
              for (amt, pm, pm-ink) in r.vals {
                td(
                  style: paint
                    + "text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums",
                  bold(r, amt),
                )
                td(
                  style: paint
                    + "white-space: nowrap; font-size: 0.85em"
                    + if pm-ink != none {
                      "; color: " + css(pm-ink)
                    } else { "" },
                  if pm == none { [] } else { pm },
                )
              }
            })
          }
        }
        html.elem("tr", td(colspan: "7", style: "font-size: 0.8em; color: #6e6e6e", key))
      })
    })
  } else {
    set text(number-width: "tabular")
    // every cell of a row filled, the ± too, and outlined in its own fill (but for its top, which the row above, or the
    // header's rule, draws), so that no viewer shows a hairline seam between neighbouring cells
    let seal(fill) = if fill == none { none } else { (x: 0.6pt + fill, bottom: 0.6pt + fill) }
    let cell(r, body) = table.cell(fill: r.fill, stroke: seal(r.fill), text(fill: r.ink, bold(
      r,
      body,
    )))
    table(
      columns: (2.6fr,) + (0.55fr, 0.8fr) * 3,
      align: (left,) + (right, left) * 3,
      // only the header ruled; the rows touch
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt) },
      table.header(
        heads.first(), ..heads.slice(1).map(h => table.cell(colspan: 2, align: center, h))
      ),
      ..rows
        .map(r => if r.kind == "gap" {
          (table.cell(colspan: 7, inset: 0pt, v(6pt)),)
        } else if r.kind == "group" {
          let g(body, ..a) = table.cell(fill: luma(240), stroke: seal(luma(240)), ..a, body)
          if r.unc { (g(strong(r.name)), ..((g[], g(unc-head)),) * 3).flatten() } else {
            (g(colspan: 7, strong(r.name)),)
          }
        } else {
          (
            cell(r, if r.bold { r.name } else [#indent#r.name]),
            ..r
              .vals
              .map(((amt, pm, pm-ink)) => (
                cell(r, amt),
                table.cell(fill: r.fill, stroke: seal(r.fill), if pm == none { [] } else {
                  text(size: 0.85em, fill: pm-ink, pm)
                }),
              ))
              .flatten(),
          )
        })
        .flatten(),
      table.cell(colspan: 7, text(size: 7.5pt, fill: luma(110), key)),
    )
  }
}

// One year of commuting, by subway and by expressway: who pays, the budget it goes into and what it buys. With
// by-corridor, the four corridors one by one (Line 1, Line 2, the 401, the Gardiner–DVP) instead of the two averages,
// on the same scale. A chart of panels (lib.typ panels()): side by side in the PDF, one under another on a phone.
// funding-chart() lays it out as in the PDF.
// compare: (dfare, old, new), for the alternative fare counts at the end of this file: the subway's panel (Lines 1
// and 2 averaged) as used (left, labelled old) and with dfare more per trip in fares (right, labelled new).
// front: a column in front of the payers, for what you pay yourself in full: on the subway the whole journey's fare,
// which splits into the subway's share (your direct cost) and the transfers' share (the rest of the journey); on the
// expressway your direct cost and owning a car, which splits off into its own stream. The panels are wider, one
// under another (stacked-chart()).
// down: flowing down the page instead of across (lib.typ alluvial-down()), each panel the text's width, one under
// another (stacked-chart()).
// per-trip: amounts per one-way trip (a rider-year's ÷ #RY) instead of per rider-year; the bars are the same.
// narrow: flowing down, at a phone's width (a picture each on the web page).
#let funding-panels(
  // the chart's title and the line under it, written out by the caller
  title,
  subtitle,
  by-corridor: false,
  dfare: 0,
  compare: none,
  front: false,
  down: false,
  per-trip: false,
  narrow: false,
  // only: "subway" or "road", for one mode's panels alone (its average, or with by-corridor its two corridors)
  only: none,
) = {
  let SUB = fund-avg(("l1", "l2"), dfare: dfare)
  let fund = fund.with(dfare: dfare)
  let down = down or narrow
  let W = if narrow { 328pt } else if down { TW } else if front { 346pt } else { 236pt }
  let xs = if front { (66pt, 140pt, 196pt, 252pt) } else { (66pt, 112pt, 165pt) }
  let gap = if narrow { 6pt } else { 11pt }
  // points per dollar a year, the same in both panels
  // (narrow: wide enough that "Purchase cost (depreciation)" and "(free parking)" fit on their bars, the
  // Gardiner–DVP's included)
  let kk = if narrow { 0.049pt } else if down { 0.07pt } else { 0.036pt }
  // an amount, given per rider-year: as it is, or per trip
  let money(v) = if per-trip { cad(v / RY, dec: 2) } else { cad(v) }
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
    let lab(name, v) = [*#name* \ #money(v)]
    // a bar's label, with its name and amount also apart: the amount goes on the bar and the name beside it (on a
    // middle bar, the whole label goes on the bar when it fits)
    let jlab(name, v) = (lab: lab(name, v), name: [*#name*], amt: money(v))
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
          lines: 1,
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
          // the rest of owning a car: a separate, detached stream, not in the totals
          (
            id: "own-src",
            col: 0,
            fill: c-direct,
            dashed: true,
            detached: true,
            val: F.own,
            lab: [*Owning a car* \ #money(F.own) · also yours, \ not in the totals],
            name: [*Owning a car* \ also yours, \ not in the totals],
            amt: money(F.own),
            lines: 3,
          ),
          (
            id: "own-car",
            col: 1,
            fill: luma(80),
            dashed: true,
            detached: true,
            val: F.own,
            ..jlab([Owning a car], F.own),
          ),
          (
            id: "own-dep",
            col: 2,
            fill: luma(115),
            dashed: true,
            detached: true,
            val: F.own-dep,
            lab-fit: true, // (shrunk to fit on its bar)
            ..jlab([Purchase Cost\ (depreciation)], F.own-dep),
          ),
          (
            id: "own-ins",
            col: 2,
            fill: luma(115),
            dashed: true,
            detached: true,
            val: F.own-ins,
            ..jlab([Insurance], F.own-ins),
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
          ..(("own-dep", F.own-dep), ("own-ins", F.own-ins)).map(((to, v)) => (
            from: "own-car",
            to: to,
            val: v,
            fill: luma(200).transparentize(40%),
            dashed: true,
          )),
          (from: "park", to: "space", val: F.park, fill: luma(150).transparentize(55%)),
        )
      },
    ).filter(l => l.val > 0.5)
    if front {
      // the streams not in the totals (transfers, owning a car), faded well back
      let tert = c-direct.lighten(70%).transparentize(65%)
      // the subway: the fare apart from the commuter lots' fees, so that the top bar is the average fare alone and the
      // lots' fees are a sliver of their own beside your direct cost
      let fare = if road { 0 } else { F.direct-parts.first().at(1) }
      let lots = if road { 0 } else { F.direct - fare }
      // every column moves one to the right; taxes and outside money, which now start in the second column, are
      // named to their left, and your direct cost is the bottom of its column, next to what feeds it
      nodes = nodes.map(n => {
        let n = (..n, col: n.col + 1)
        if n.id in ("tax", "ext") { n.insert("lab-left", true) }
        if n.id == "direct" and not road { n.val = fare }
        if n.id == "direct" { n += (..jlab([Your direct cost], n.val), lab-start: true) }
        if n.id == "own-src" { n += jlab([Other car costs], F.own) }
        // narrow: shorter names, to fit on the bars
        if narrow {
          let short = (
            tax: [Indirect cost (taxes)],
            // (a no-break space keeps "(free parking)" on one line)
            ext: if road [Outside money \ (free~parking)] else [Outside money \ (advertising \ +
              rents)],
            direct: [Direct cost],
            own-car: [Owning a car],
          )
          if n.id in short { n += jlab(short.at(n.id), n.val) }
          // taxes named outside their bar, in the taxes' purple
          if n.id == "tax" { n.insert("lab-ink", c-tax) }
          // outside money, likewise, in its teal (4.6:1)
          if n.id == "ext" { n.insert("lab-ink", c-ext) }
          // the first in its row (outside money on the subway, taxes on the roads) is named to its left
          if n.id == (if road { "tax" } else { "ext" }) { let _ = n.remove("lab-left") }
        }
        n
      })
      let side = if road { F.own } else { F.transfers }
      nodes += (
        (
          id: "pay",
          col: 0,
          fill: c-direct,
          // level with your direct cost, so that the stream into it runs straight (the dashed one beside it bends)
          align-to: "direct",
          lab-whole: true, // its name is the whole bar's
          mark: false, // solid: what you pay, all of it
          shares-all: true, // its split into what you pay is labelled, dashed streams and all
          val: if road { F.direct + side + F.gen-rev } else { fare + side },
          lines: 2,
          ..jlab(
            if road [Fuel/Maintenance/Parking + Owning a car + Fuel taxes] else [Average fare],
            if road { F.direct + side + F.gen-rev } else { fare + side },
          ),
        ),
        ..if road {
          (
            // what drivers pay into general revenue (fuel taxes, Green P's surplus): not spent on their corridor, so
            // a dashed stream that ends here, like the subway's transfers
            (
              id: "gen",
              lab-ink: c-direct.darken(18%),
              col: 1,
              fill: c-direct,
              dashed: true,
              detached: true,
              val: F.gen-rev,
              ..jlab([General revenue], F.gen-rev),
            ),
          )
        },
        ..if not road {
          (
            // the commuter lots' fees: a direct cost too, but not part of the fare (unlabelled: too thin to name)
            (
              id: "lots",
              col: 1,
              fill: c-direct,
              val: lots,
              lab-hide: true,
              ..jlab([Lot fees], lots),
            ),
            (
              id: "transfers",
              lab-ink: c-direct.darken(18%), // its name in the fares' brown, darkened for text (6.4:1)
              col: 1,
              fill: c-direct,
              dashed: true,
              detached: true,
              val: F.transfers,
              ..jlab([Transfers], F.transfers),
            ),
          ) // (it ends here: where the rest of the fare goes is the other rides', not the subway's)
        },
      )
      let order = (
        (if narrow and not road { ("pay", "ext", "tax") } else { ("pay", "tax", "ext") })
          + ("direct", "lots", "transfers", "own-src", "gen", "budget", "park", "car", "own-car")
          + F.parts.enumerate().map(((i, _)) => "p" + str(i))
          + ("space", "run", "own-dep", "own-ins")
      )
      // (the subway: your direct cost reaches the budget as the fare's share, and the lots' fees beside it)
      if not road {
        links = links.map(l => if l.from == "direct" and l.to == "budget" {
          (..l, val: l.val - lots)
        } else { l })
        links.push((from: "lots", to: "budget", val: lots, fill: band(c-direct)))
      }
      if road { links.push((from: "pay", to: "gen", val: F.gen-rev, fill: tert, dashed: true)) }
      links += (
        (from: "pay", to: "direct", val: if road { F.direct } else { fare }, fill: band(c-direct)),
        (
          from: "pay",
          to: if road { "own-src" } else { "transfers" },
          val: side,
          fill: tert,
          dashed: true,
        ),
      )
      // narrow, on the roads: your direct cost by what it is, each its own bar, so that the chart says what pays for
      // the parking and the car (fuel before its taxes: they go to general revenue)
      if narrow and road {
        let part(id, name, v, ..more) = (
          id: id,
          col: 1,
          fill: c-direct,
          val: v,
          ..more.named(),
          ..jlab(name, v),
        )
        nodes = (
          nodes.filter(n => n.id != "direct")
            + (
              // (unlabelled where too narrow for its name, as on the 401: a name below it would sit among the streams)
              part("fees", [Parking fees], F.park-direct, lab-hide: true),
              // fuel before its taxes (they go to general revenue, a stream of their own)
              part("fuel", [Fuel], F.fuel-pre),
              // (named from its left edge, rightward, in a darker brown)
              part(
                "upkeep",
                [Maintenance],
                F.upkeep,
                lab-start: true,
                lab-ink: c-direct.darken(40%),
              ),
            )
        )
        nodes = nodes.map(n => if n.id == "pay" { (..n, align-to: "fees") } else { n })
        links = (
          links.filter(l => "direct" not in (l.from, l.to))
            + (
              (from: "pay", to: "fees", val: F.park-direct, fill: band(c-direct)),
              (from: "pay", to: "fuel", val: F.fuel-pre, fill: band(c-direct)),
              (from: "pay", to: "upkeep", val: F.upkeep, fill: band(c-direct)),
              (from: "fees", to: "park", val: F.park-direct, fill: band(c-direct)),
              (from: "fuel", to: "car", val: F.fuel-pre, fill: band(c-direct)),
              (from: "upkeep", to: "car", val: F.upkeep, fill: band(c-direct)),
            )
        )
      }
      // what the budget buys, each its own colour, the same in both panels: construction raspberry, renewal amber,
      // operations steel blue (validated together: dataviz validate_palette.js, light) and other a neutral grey.
      // Renewal and operations carry white names on their bars: operations' blue is dark enough (4.8:1); the amber
      // is as deep as it can go (3.5:1) before it reads as the direct cost's brown. Names outside their bars take
      // their bar's colour (other's, darker, for text: 5.1:1).
      let buys = c-buys
      // (names outside their bars: the bar's colour, darkened where needed for text: amber 6.0:1, other 5.1:1)
      let buys-ink = c-buys-ink
      let bought = F.parts.enumerate().map(((i, _)) => "p" + str(i))
      nodes = nodes.map(n => if n.id in bought {
        let i = bought.position(x => x == n.id)
        (..n, fill: buys.at(i), lab-ink: buys-ink.at(i), ..if i in (1, 2) { (bar-ink: white) })
      } else { n })
      links = links.map(l => if l.to in bought {
        (..l, fill: band(buys.at(bought.position(x => x == l.to))))
      } else { l })
      // the budgets, one solid colour in both panels: a deep navy ink that sits quietly above what they buy
      nodes = nodes.map(n => if n.id == "budget" { (..n, fill: c-budget) } else { n })
      // parking in a Green P green: the parking, and (lighter) the space it buys, with a white name (4.6:1)
      let (park-c, space-c) = (c-park, c-space)
      nodes = nodes.map(n => if n.id == "park" { (..n, fill: park-c) } else if n.id == "space" {
        (..n, fill: space-c, bar-ink: white)
      } else { n })
      links = links.map(l => if l.from == "park" and l.to == "space" {
        (..l, fill: band(space-c))
      } else { l })
      // owning a car splits straight into depreciation and insurance, which end in the middle bar's place
      if road {
        // (depreciation lines up under owning a car, so the stream's left edge runs straight; insurance follows)
        nodes = nodes
          .filter(n => n.id != "own-car")
          .map(n => if n.id in ("own-dep", "own-ins") { (..n, col: 2) } else { n })
          .map(n => if n.id == "own-dep" { (..n, align-to: "own-src") } else { n })
          // purchase cost and insurance: solid mid-grey (still dashed round), so that their names are white (5.1:1)
          .map(n => if n.id in ("own-dep", "own-ins") { (..n, fill: luma(110), solid: true) } else {
            n
          })
        links = (
          links.filter(l => "own-car" not in (l.from, l.to))
            + (("own-dep", F.own-dep), ("own-ins", F.own-ins)).map((
              (
                to,
                v,
              ),
            ) => (from: "own-src", to: to, val: v, fill: tert, dashed: true))
        )
      }
      let order = (
        order.slice(0, order.position(x => x == "direct"))
          + ("fees", "fuel", "upkeep")
          + order.slice(
            order.position(x => x == "direct"),
          )
      )
      nodes = nodes.filter(n => n.val > 0.5).sorted(key: n => order.position(x => x == n.id))
      // listed so that bands leave and enter each bar top to bottom
      let lorder = (
        (
          "pay>direct",
          "pay>fees",
          "pay>fuel",
          "pay>upkeep",
          "pay>own-src",
          "pay>gen",
          "pay>transfers",
        )
          + if narrow {
            (
              if road { ("tax>budget", "ext>budget") } else { ("ext>budget", "tax>budget") }
                + ("direct>budget", "lots>budget", "fees>budget", "fuel>budget")
                + if road { ("tax>park", "ext>park") } else { ("ext>park", "tax>park") }
                + ("fees>park",)
            )
          } else {
            ("tax>budget", "ext>budget", "direct>budget", "lots>budget", "tax>park", "ext>park")
          }
          + ("direct>park", "direct>car", "fuel>car", "upkeep>car")
          + F.parts.enumerate().map(((i, _)) => "budget>p" + str(i))
          + ("park>space", "car>run", "own-src>own-car", "own-car>own-dep", "own-car>own-ins")
          + ("own-src>own-dep", "own-src>own-ins")
      )
      links = links
        .filter(l => l.val > 0.5)
        .sorted(key: l => lorder.position(x => x == l.from + ">" + l.to))
    }
    // the space between the counted streams and the detached ownership stream (with the front column, narrower, so
    // that the stream into your direct cost, which sits just above it, rises only a little)
    // what is not in the totals (dashed) is drawn a little faded, with dark labels
    let fade = 45%
    let dgap = if narrow { 10pt } else if front { 12pt } else { 22pt }
    // one gap in every column, so that streams passing straight through (parking, the car) run level together
    let gaps = (gap,) * xs.len()
    let hh(n) = calc.max(n.val * kk, 1.4pt)
    let H = (
      calc.max(
        ..range(xs.len()).map(cc => {
          let col = nodes.filter(n => n.col == cc and not n.at("detached", default: false))
          let det = nodes.filter(n => n.col == cc and n.at("detached", default: false))
          (
            col.map(hh).sum(default: 0pt)
              + gaps.at(cc) * calc.max(col.len() - 1, 0)
              + if det.len() > 0 { dgap + det.map(hh).sum() + gaps.at(cc) * (det.len() - 1) } else {
                0pt
              }
          )
        }),
      )
        + 18pt
    )
    // narrow: the panel only as wide as what it draws (its bars and their names: alluvial-down(fit: true)), so that
    // on the web page it is not cropped wider than it needs
    // (in context: the boxed panels measure their name and amounts)
    let body = context {
      set align(left)
      set par(justify: false)
      // a rider-year's amount as a trip's and a year's, the one the chart shows first (`lead`: that one alone), the
      // other after it in parentheses
      let lead(v) = if per-trip { cad(v / RY, dec: 2) } else { cad(v) }
      let tail(v) = if per-trip [ a trip (#cad(v) a year)] else [
        a year (#cad(v / RY, dec: 2) a trip)]
      let both(v) = [#lead(v)#tail(v)]
      // the name and the amounts (narrow: on their own lines below the name), the all-in amount in bold
      let name = text(font: "Fira Sans", size: 8.5pt, weight: "bold", cname(c, title))
      let amount = text(font: "Fira Sans", size: 7.5pt, weight: "bold", lead(F.allin))
      let first = text(font: "Fira Sans", size: 7.5pt)[#amount#tail(F.allin)]
      // the boxed panels (narrow, with the front column): an arrow runs from the bold amount down past the lines
      // after it, which are indented clear of it
      let boxed = narrow and front
      let rest(indent) = text(font: "Fira Sans", size: 7.5pt)[#if road [
          \ #h(indent)with owning a car: #both(F.allin + F.own)]#if weights != none [
          \ #h(indent)#text(fill: luma(90), weights)]]
      if not boxed {
        name
        if narrow { linebreak() } else { h(4pt) }
        first
        rest(0pt)
        v(-2pt)
      }
      if down {
        v(6pt)
        alluvial-down(
          nodes,
          links,
          // (narrow: rows a little closer, so that two panels fit on a page; more room above the second row, for
          // the box's label)
          if narrow { (10pt, 70pt, 126pt, 176pt).slice(0, xs.len()) } else {
            range(xs.len()).map(i => 34pt + i * 70pt)
          },
          kk,
          H - 18pt,
          gap: gap,
          dgap: dgap,
          low: if front and road { (1, 2) } else if front { (1,) } else { () },
          W: W,
          dash-lighten: fade,
          // taller bars, for names of up to three lines and the amount on the narrow ones (four lines in all)
          ..if narrow {
            (
              bottom: 28pt,
              x0: 50pt,
              lw: 44pt, // (names beside a bar wrap narrow, to stay inside the panel)
              jw: 29pt,
              fit: true,
              shares: true,
              inflows: not road,
              beside: not road,
              // what is counted, in one box: the money spent on the trip, and its sum
              boxes: if front {
                (
                  (
                    row: 1,
                    ids: if road { ("tax", "ext", "fees", "fuel", "upkeep") } else {
                      ("ext", "tax", "direct", "lots")
                    },
                    label: [*Money spent on \ your trip*],
                  ),
                )
              } else { () },
              // the name and amounts above the drawing, and the arrow to the box: aimed from the bold amount's
              // centre, starting just below it
              ..if boxed {
                let indent = measure(amount).width + 6pt
                let bottom = measure(block(spacing: 0pt)[#name \ #first]).height
                (
                  head: block(spacing: 0pt)[#name \ #first#rest(indent)],
                  head-from: (
                    measure(amount).width / 2,
                    bottom - measure(amount).height / 2,
                    bottom + 3.5pt,
                  ),
                )
              },
            )
          },
        )
      } else {
        alluvial(
          nodes,
          links,
          xs,
          kk,
          H,
          gap: gaps,
          lw: 62pt,
          lw-last: if front { 78pt } else { 70pt },
          W: W,
          dgap: dgap,
          low: if front and road { (1, 2) } else if front { (1,) } else { () },
          dash-lighten: fade,
        )
      }
    }
    if narrow { box(body) } else { block(width: W, breakable: false, body) }
  }
  let sub-labels = (
    direct-label: [Your direct cost (fares)],
    ext-label: [Outside money (advertising + rents)],
  )
  let exp-labels = (
    direct-label: [Your direct cost (fuel and its taxes, upkeep, parking)],
    ext-label: [Outside money (free parking)],
  )
  let tiles = if compare != none {
    let w = [Assuming #pct(SUB.weights.l1) Line 1 and #pct(SUB.weights.l2) Line 2 usage.]
    let pair(F, name, c, weights, k: none, bar-c: none) = {
      let F1 = if k == none { fund-avg(("l1", "l2"), dfare: compare.dfare) } else {
        fund(k, dfare: compare.dfare)
      }
      (
        panel(F, [#name · #compare.old], [Subway budget], c, weights, bar-c: bar-c, ..sub-labels),
        panel(F1, [#name · #compare.new], [Subway budget], c, weights, bar-c: bar-c, ..sub-labels),
      )
    }
    (
      ..pair(SUB, [Subway], ttc, w),
    )
  } else if by-corridor {
    (
      panel(fund("l1"), [Line 1], [Subway budget], l1c, none, bar-c: rgb("#8a6800"), ..sub-labels),
      panel(fund("l2"), [Line 2], [Subway budget], ttc, none, ..sub-labels),
      panel(fund("h401"), [Highway 401], [Road budget], hwy, none, ..exp-labels),
      panel(fund("gdvp"), [Gardiner–DVP], [Road budget], gdc, none, ..exp-labels),
    )
  } else {
    (
      panel(
        SUB,
        [Subway],
        [Subway budget],
        ttc,
        none, // (the usage split is in the chart's subtitle)
        ..sub-labels,
      ),
      panel(
        EXP,
        [Expressway],
        [Road budget],
        hwy,
        none,
        ..exp-labels,
      ),
    )
  }
  // one mode alone: the first half of the panels (subway) or the second (roads)
  let tiles = if only == none { tiles } else {
    let h = calc.div-euclid(tiles.len(), 2)
    if only == "subway" { tiles.slice(0, h) } else { tiles.slice(h) }
  }
  panels(
    title,
    subtitle,
    row-gutter: if narrow { 24pt } else if by-corridor or compare != none { 14pt } else { 6pt },
    // narrow panels: one under another (on the web page, each its own picture at its width), except a mode's two
    // corridors in the PDF, which sit side by side (the roads' shrunk to fit: lib.typ panels-pdf())
    columns: if narrow { 1 } else { 2 },
    pdf-columns: if narrow and not (by-corridor and only != none) { 1 } else { 2 },
    tile-width: W,
    // (narrow: no colour key; its labels name every bar)
    foot: if narrow { none } else {
      v(2pt)
      // narrow: without "your", as on its bars
      align(center, text(font: "Fira Sans", size: 7.5pt)[#swatch(c-direct, if narrow [Direct
          cost] else [Your direct cost])
        #swatch(
          c-tax,
          if narrow [Indirect cost (taxes)] else [Your indirect cost (taxes)],
        ) #swatch(c-ext, [Outside money])#if front [
          #swatch(c-direct, [Not in the totals], dashed: true)]])
    },
    ..tiles,
  )
}
#let funding-chart(title, subtitle, by-corridor: false, dfare: 0) = panels-pdf(funding-panels(
  title,
  subtitle,
  by-corridor: by-corridor,
  dfare: dfare,
))
// The chart with the front column, or flowing down (funding-panels(front: true) or (down: true)): its panels are too
// wide to sit side by side.
#let stacked-chart(title, subtitle, front: false, down: false, per-trip: false, narrow: false) = {
  let P = funding-panels(
    title,
    subtitle,
    front: front,
    down: down,
    per-trip: per-trip,
    narrow: narrow,
  )
  charttitle(P.title, P.unit)
  set align(left)
  stack(spacing: 30pt, ..P.tiles)
  v(8pt)
  P.foot
}

// Who pays for one commuting trip, corridor by corridor: shares of each all-in cost, amounts per trip.
#let split-chart(dfare: 0) = {
  let fund = fund.with(dfare: dfare)
  let fsh = fsh.with(dfare: dfare)
  let W = 290pt
  charttitle([Who pays for one commuting trip], [Bar length = share of each corridor's all-in cost ·
    amounts in 2026 \$ per one-way trip])
  set align(left)
  v(8pt)
  let row(k) = {
    let F = fund(k)
    bar(
      (
        (v: fsh(k, "direct"), fill: c-direct, name: "Your direct cost", val: ptrip(F.direct)),
        // a sliver too thin to label is named in the end label instead
        (
          v: fsh(k, "tax"),
          fill: c-tax,
          ..if fsh(k, "tax") >= 0.03 {
            (name: "Your taxes", val: ptrip(F.tax))
          },
        ),
        (
          v: fsh(k, "ext"),
          fill: c-ext,
          ..if fsh(k, "ext") >= 0.03 {
            (name: "Outside money", val: ptrip(F.ext))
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
      *#ptrip(F.allin)* a trip \
      #text(fill: luma(90))[#(
        small.map(((p, n)) => n + " " + ptrip(F.at(p)))
          + if F.road { ("+ " + ptrip(F.own) + " owning a car",) } else { () }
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

// Who pays for one commuting trip, by subway and by expressway (each the use-weighted average of its two
// corridors, as in funding-chart()), on one dollar scale so the bars compare directly. Bars are drawn from the
// rider-year amounts; labels and axis are per trip. The rest of owning a car
// is a dotted box at the end of the expressway bar: also yours, but not in the totals.
#let dollar-chart(dfare: 0) = {
  let SUB = fund-avg(("l1", "l2"), dfare: dfare)
  charttitle([One commuting trip, in dollars], [2026 \$ per one-way trip, historical basis · both
    bars drawn to the same scale · dotted = the rest of owning a car, not in the totals])
  set align(left)
  let lw = 64pt // row labels
  let ew = 126pt // room after the longest bar for its total
  let W = TW - lw - 6pt // the bars and their totals
  let top = calc.max(..(SUB, EXP).map(F => F.allin + F.own))
  let sc = (W - ew - 3pt) / top
  // A segment too narrow for its label gets a short one above it, with a tick (bar's `above`).
  let seg(v, fill, name) = (v: v, fill: fill, name: name, val: ptrip(v))
  let row(F) = bar(
    (
      seg(F.direct, c-direct, "Your direct cost"),
      seg(F.tax, c-tax, "Your taxes"),
      seg(F.ext, c-ext, "Outside money"),
      ..if F.own > 0.5 {
        (
          (
            v: F.own,
            fill: c-direct.lighten(85%),
            dashed: true,
            dash: "dotted",
            stroke: c-direct,
            thickness: 1pt,
            tc: c-direct.darken(30%),
            name: "Owning a car",
            val: ptrip(F.own),
          ),
        )
      },
    ).filter(p => p.v > 0.5),
    sc,
  )
  let endl(F) = box(baseline: 30%, text(font: "Fira Sans", size: 7.5pt)[
    *#ptrip(F.allin)* a trip#if F.road [
      \
      #text(fill: luma(90))[with owning a car: #ptrip(F.allin + F.own)]]
  ])
  // a dollar axis under the bars, a tick for each dollar a trip
  let axis = box(width: W, height: 12pt, {
    for t in range(0, calc.floor(top / RY) + 1) {
      place(dx: t * RY * sc, dy: 0pt, line(angle: 90deg, length: 3pt, stroke: 0.5pt + luma(120)))
      place(dx: t * RY * sc - 15pt, dy: 4pt, box(width: 30pt, align(center, text(
        font: "Fira Sans",
        6.5pt,
        fill: luma(90),
        cad(t),
      ))))
    }
  })
  v(10pt)
  grid(
    columns: (lw, W),
    row-gutter: (22pt, 2pt),
    column-gutter: 6pt,
    align: (right + horizon, left + horizon),
    barlabel[#text(fill: ttc, weight: "semibold")[Subway] \ #text(size: 6.5pt, fill: luma(90))[Lines
        1 + 2]],
    barrow(row(SUB), endl(SUB)),

    barlabel[#text(fill: hwy, weight: "semibold")[Expressway] \ #text(
        size: 6.5pt,
        fill: luma(90),
      )[401 + G–DVP, per car occupant]],
    barrow(row(EXP), endl(EXP)),

    [], axis,
  )
  v(4pt)
  align(center, text(font: "Fira Sans", size: 7.5pt)[#swatch(c-direct, [Your direct cost]) #swatch(
      c-tax,
      [Your indirect cost (taxes)],
    ) #swatch(c-ext, [Outside money]) #box(baseline: 1pt)[#box(
        width: 8pt,
        height: 8pt,
        fill: c-direct.lighten(85%),
        stroke: (
          paint: c-direct,
          thickness: 1pt,
          dash: "dotted",
        ),
      )#h(2pt)Owning a car (not in the totals)]])
}

// ---- shown only when this file is compiled on its own (an import takes the definitions, not this content)
#set page(width: TW + 1in, height: auto, margin: 0.5in)
#set text(font: "Libertinus Serif", size: 10.5pt, lang: "en")
#show table: set text(font: "Fira Sans", size: 8.6pt)
#funding-chart(
  [One year of commuting: who pays, and what it pays for],
  [2026 \$ per rider-year (#RY one-way trips), historical basis · all panels drawn to the same scale
    · roads: per car occupant · dashed = the rest of owning a car, not in the totals],
)
#v(24pt)
#funding-chart(
  [One year of commuting, corridor by corridor: who pays, and what it pays for],
  [2026 \$ per rider-year (#RY one-way trips), historical basis · all panels drawn to the same scale
    · roads: per car occupant · dashed = the rest of owning a car, not in the totals],
  by-corridor: true,
)
#v(24pt)
#split-chart()
#v(24pt)
#dollar-chart()

// ---- alternative fare counts: shown only when this file is compiled on its own, for deciding whether the report
// should use them (the report's "Fares per trip" gives the same numbers in a table). The charts above count fares per
// boarding; these count them per journey, and at the bound of a whole journey's fare for every subway trip.
#let alt-fares = (
  (
    title: [Fares counted per journey],
    short: [per journey],
    fare: FA.by_journey,
    why: [The TTC sells journeys, not boardings: one fare covers a whole journey, with free
      transfers between buses, streetcars, and the subway. In 2024 riders made #fmt(FA.n_journeys_M)
      M journeys with #fmt(FA.n_boardings_M) M boardings (#fmt(FA.n_boardings_per_journey, dec: 1)
      per journey) and paid #cad(FA.per_journey, dec: 2) per journey, or #cad(
        FA.per_boarding,
        dec: 2,
      ) per boarding. The charts above give every boarding, on any mode, the same #cad(
        FA.per_boarding,
        dec: 2,
      ). Counted per journey instead, each journey the TTC assigns to the subway (its "Passengers by
      Vehicle Mode", #pct(FA.subway_journey_share) of journeys) brings the subway its average fare,
      spread over the subway's boardings: #cad(FA.by_journey, dec: 2) a trip. The subway then gets
      #pct(FA.subway_journey_share) of all fare revenue instead of #pct(FA.subway_boarding_share).],
  ),
  (
    title: [Bound: a whole journey's fare for every subway trip],
    short: [at the bound],
    fare: FA.full_journey,
    why: [The most the fares could be: every subway boarding credited with a whole journey's average
      fare, #cad(FA.full_journey, dec: 2). This is not a possible split. It would give the subway
      #pct(FA.n_full_journey_revenue_share) of all fare revenue for #pct(FA.subway_boarding_share)
      of the boardings, leaving buses and streetcars #pct(1 - FA.n_full_journey_revenue_share) for
      the other #pct(1 - FA.subway_boarding_share), and it counts a journey with two subway
      boardings (a transfer between Lines 1 and 2) twice. It shows how far the fares could move the
      totals, no further.],
  ),
)
// One rider-year by subway (the use-weighted average of Lines 1 and 2) and on each line, with the fares as used and
// with each alternative.
#let alt-table() = {
  let cases = (
    ((label: [Per boarding (used)], fare: FA.per_boarding),)
      + alt-fares.map(a => (
        label: a.title,
        fare: a.fare,
      ))
  )
  let fares(F) = F.direct-parts.first().at(1)
  table(
    columns: (1.8fr, 1fr, 1fr, 1fr),
    align: (left, right, right, right),
    table.header(
      [2026 \$, #d.usage_year.year usage],
      ..cases.map(c => c.label),
    ),
    [Fare per subway trip],
    ..cases.map(c => cad(c.fare, dec: 2)),
    ..(("Subway (average)", none), ("Line 1", "l1"), ("Line 2", "l2"))
      .map(((name, k)) => {
        let F(c) = if k == none { fund-avg(("l1", "l2"), dfare: c.fare - FA.per_boarding) } else {
          fund(k, dfare: c.fare - FA.per_boarding)
        }
        (
          [*#name*: your fares per rider-year],
          ..cases.map(c => cad(fares(F(c)))),
          [#indent your taxes per rider-year],
          ..cases.map(c => cad(F(c).tax)),
          [#indent your direct cost ÷ all-in cost],
          ..cases.map(c => pct(F(c).direct / F(c).allin)),
          [#indent your taxes ÷ all-in cost],
          ..cases.map(c => pct(F(c).tax / F(c).allin)),
        )
      })
      .flatten(),
  )
}

#pagebreak()
#text(14pt, weight: "bold")[Alternative fare counts (not in the report)]

The charts above count subway fares per boarding, as the report does. Below, the subway's stream
chart (Lines 1 and 2 averaged, as in the report's chart) with the fares counted two other ways,
beside the chart as it is. Only the split of fare revenue between the subway and the TTC's buses and
streetcars changes: each subway rider-year costs the same, and what the fares add, taxes no longer
pay. The roads do not change.

#alt-table()

#for a in alt-fares {
  pagebreak()
  text(13pt, weight: "bold", a.title)
  v(2pt)
  [#a.why Fares per rider-year rise by #cad((a.fare - FA.per_boarding) * RY) on each line (#cad(
      a.fare - FA.per_boarding,
      dec: 2,
    ) a trip × #RY trips), and taxes fall by as much.]
  v(10pt)
  panels-pdf(funding-panels(
    [One year of commuting by subway: fares counted per boarding (left) and #a.short (right)],
    [2026 \$ per rider-year (#RY one-way trips), historical basis · both panels drawn to the same
      scale],
    compare: (
      dfare: a.fare - FA.per_boarding,
      old: [per boarding],
      new: a.short,
    ),
  ))
}

// ---- the chart with a front column for what you pay in full: shown only when this file is compiled on its own
#pagebreak()
#text(14pt, weight: "bold")[What you pay in full (not in the report)]

A first column for your direct cost in full. On the subway it is the whole journey's fare: the
report counts #cad(FA.per_boarding, dec: 2) of it per subway boarding, and the rest of the #cad(
  FA.per_journey,
  dec: 2,
) the average journey pays goes to the journey's other rides (buses, streetcars, the other line). On
the expressway it is your driving costs and owning a car; the ownership splits off into its own
stream, as in the report's chart. Neither the transfers nor the ownership is in the totals.

#v(6pt)
#stacked-chart(
  [One year of commuting, from what you pay in full: who pays, and what it pays for],
  [2026 \$ per rider-year (#RY one-way trips), historical basis · both panels drawn to the same
    scale · roads: per car occupant · dashed = not in the totals: the transfers' share of the fares,
    and the rest of owning a car],
  front: true,
)

// ---- the charts flowing down: shown only when this file is compiled on its own
#pagebreak()
#text(14pt, weight: "bold")[Flowing down (not in the report)]

The report's chart, and the one with the front column, flowing down the page instead of across.

#v(6pt)
#stacked-chart(
  [One year of commuting: who pays, and what it pays for],
  [2026 \$ per rider-year (#RY one-way trips), historical basis · all panels drawn to the same scale
    · roads: per car occupant · dashed = the rest of owning a car, not in the totals],
  down: true,
)
#pagebreak()
#stacked-chart(
  [One commuting trip, from what you pay in full: who pays, and what it pays for],
  [2026 \$ per one-way trip, historical basis · both panels drawn to the same scale · roads: per car
    occupant · dashed = not in the totals: the transfers' share of the fares, and the rest of owning
    a car],
  front: true,
  per-trip: true,
  narrow: true,
)
