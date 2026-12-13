// Section 5: Methodology.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

  = Methodology <method>

  == The Corridors <corridors>

  The four corridors chosen are the TTC's Line 1 and Line 2 subways and the busiest sections of the
  Highway 401 and Gardiner–Don Valley Parkway expressways, the main routes of their modes in Toronto
  (@fig-map). Lines 1 and 2 are the
  TTC's two main subway lines and carry #pct(L1.share_of_subway + L.share_of_subway) of its subway
  boardings. Highway 401 and the Gardiner–DVP are the city's two main expressways.

  They are compared in pairs that do the same job for their modes. Line 1 and the Gardiner–DVP carry
  commuters into and out of downtown. Line 2 and the 401 cross the city from east to west, both from
  Etobicoke near Highway 427 to Kennedy Road in Scarborough, about 8 km apart. The two modes cover a
  similar distance, #fmt(L1.length_km + L.length_km) km of subway and #fmt(H.route_km + G.route_km)
  km of expressway.

  On an average weekday about #fmt(
    (GP.people.subs + GP.people.hwys) / 1e6,
    dec: 1,
  ) million people use at least one of the four corridors, a number equal to about #pct(
    (GP.people.subs + GP.people.hwys) / 3213230,
  ) of #cited(<toronto-2016-census-journey-to-work>)[the 3.2 million people in the Greater Toronto and
    Hamilton Area who commuted to work in 2016].

  == Annualized Costs <totals>

  Each corridor's _total annual cost_ is the sum of four parts.

  #context {
    let parts = (
      [*Construction (amortized)*],
      [*Renewal (repairs and replacements)*],
      [*Day-to-day operations*],
      [*Other*],
    )
    // on the web page a boxed paragraph (.formula in site/style.css)
    if target() == "html" { html.elem("p", attrs: (class: "formula"), parts.join(" + ")) } else {
      align(center, box(inset: 6pt, stroke: 0.5pt + luma(180), radius: 3pt, text(
        font: "Fira Sans",
        size: 9.5pt,
        parts.join[ #h(4pt) + #h(4pt) ],
      )))
    }
  }

  The total is divided by the corridor's annual trips to get a _cost per trip_. A commuter's
  _rider-year_ is obtained by multiplying the cost per trip by #RY (which assumes #TPD trips a day for
  #WD workdays).

  For expressway computations, only car traffic was considered (i.e., truck traffic was not
  considered).

  Figures use a _historical-cost basis_. That is, the historical cost of construction/etc. is
  converted to 2026 prices with a construction price index (@norm).

  #table(
    columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
    align: (left, right, right, right, right),
    table.header[][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(fill: hwy)[401]][#text(
      fill: gdc,
    )[Gardiner–DVP]],
    // $M a year. The subways' parts are per rider-year × rider-years. The expressways' are the whole road's, and the
    // subtotal and "other" carry the multiplier that gives the car traffic's share of them, so that the total is
    // subtotal × multiplier + other × multiplier (model.py: car_share for construction, renewal and operations; for
    // "other", the overhead by car_share and policing, fire and health care by the cars' share of the vehicle-km,
    // together the ratio shown).
    ..{
      let pm(X, q) = X.ry.at(q) * X.rider_years_k / 1000
      let m(x) = [#cad(x) M]
      // an amount with the multiplier that gives the car traffic's share of it
      // (the multiplier never bold, in grey; bold: the amount bold, as on the subtotal's row)
      let cm(x, k, bold: false) = {
        let a = [#cad(x) M]
        [#if bold { strong(a) } else { a } #text(weight: "regular", fill: luma(110))[(× #fmt(
              k,
              dec: 2,
            ))]]
      }
      let sub(X) = pm(X, "amort_hist") + pm(X, "renewal") + pm(X, "opex")
      let road(X) = X.annual_M.amort_hist + X.annual_M.rehab + X.annual_M.om
      let grey(body) = table.cell(fill: luma(240), strong(body))
      (
        [#indent Construction (amortized)],
        m(pm(L1, "amort_hist")),
        m(pm(L, "amort_hist")),
        m(H.annual_M.amort_hist),
        m(G.annual_M.amort_hist),

        [#indent Renewal],
        m(pm(L1, "renewal")),
        m(pm(L, "renewal")),
        m(H.annual_M.rehab),
        m(G.annual_M.rehab),

        [#indent Day-to-day operations],
        m(pm(L1, "opex")),
        m(pm(L, "opex")),
        m(H.annual_M.om),
        m(G.annual_M.om),

        [*Subtotal*#super[†]],
        strong(m(sub(L1))),
        strong(m(sub(L))),
        cm(road(H), H.car_cost_share, bold: true),
        cm(road(G), G.car_cost_share, bold: true),

        [#indent Other#super[‡]],
        m(pm(L1, "other")),
        m(pm(L, "other")),
        cm(H.annual_M.other, pm(H, "other") / H.annual_M.other),
        cm(G.annual_M.other, pm(G, "other") / G.annual_M.other),

        grey[Total annual cost of the corridor],
        grey(m(L1.total_hist_M)),
        grey(m(L.total_hist_M)),
        grey(m(H.car_total_hist_M)),
        grey(m(G.car_total_hist_M)),
      )
    },

    [Person trips per year],
    [#fmt(L1.boardings_M) M],
    [#fmt(L.boardings_M) M],
    [#fmt(H.car_trips_M) M],
    [#fmt(G.car_trips_M) M],

    [Average trip length],
    [#fmt(L1.trip_km, dec: 1) km],
    [#fmt(L.trip_km, dec: 1) km],
    [#fmt(H.trip_km, dec: 1) km],
    [#fmt(G.trip_km, dec: 1) km],

    // the average cost per trip, in the light grey of the report's highlighted rows
    table.cell(fill: luma(240))[*Average cost per trip*],
    table.cell(fill: luma(240))[*#cad(L1.per_trip_hist, dec: 2)*],
    table.cell(fill: luma(240))[*#cad(L.per_trip_hist, dec: 2)*],
    table.cell(fill: luma(240))[*#cad(H.per_trip_hist, dec: 2)*],
    table.cell(fill: luma(240))[*#cad(G.per_trip_hist, dec: 2)*],

    // the table's key, inside its frame so that it reads as the table's (2.5: model.py PCE, not in its output)
    table.cell(colspan: 5, stroke: (x: none, bottom: none), text(size: 7.5pt, fill: luma(110))[
      #super[†]On the expressways, construction, renewal, and operations are shared between cars and
      trucks by vehicle-km, with each truck counted as 2.5 cars because trucks wear the road more
      and take more of its room. Trucks are #pct(H.truck_share) of the 401's vehicles and #pct(
        G.truck_share,
      ) of the Gardiner–DVP's, so cars take #pct(H.car_cost_share) and #pct(G.car_cost_share) of
      these costs. \
      #super[‡]The highway authority's overhead is shared in the same way. Policing, fire calls, and
      health care follow collisions and incidents rather than wear, so they are shared by vehicle-km
      with each truck counted as one vehicle, which gives cars a larger share. Together cars take
      #pct(H.ry.other * H.rider_years_k / 1000 / H.annual_M.other) and #pct(
        G.ry.other * G.rider_years_k / 1000 / G.annual_M.other,
      ) of these costs.
    ]),
  )

  == Counting Transfers <journeys>

  The report is phrased in terms of _trips_ on a corridor. If a car starts on the Gardiner–DVP and
  transfers to the 401 or if a rider starts on Line 2 and transfers to Line 1, that counts as a
  single trip for the combined statistics (of Expressway and Subway) but as multiple trips for the
  disaggregated statistics. This results in the per-trip costs being higher for the combined
  statistics than for the disaggregated statistics (by about #pct(SUB.allin / SUB-each.allin - 1)
  for the subways and #pct(EXP.allin / EXP-each.allin - 1) for the expressways).

  // Trips and transfers on an average weekday (linked_trips.py), in thousands, a column for each corridor. The transfers
  // and the trips counting a transfer once belong to a pair of corridors, so they are centred across its two columns.
  // Uncertainty as the report's other tables (glance-charts.typ glance-table): ± in grey after the amount, red from
  // ±30%, the range itself where wide and lopsided; the ranges are the low and high counts of transfers only.
  #context {
    let S = LJ.subways
    let E = LJ.expressways
    // an amount (in thousands) and its uncertainty: (amount, uncertainty or none, its colour)
    let amt(x) = fmt(x / 1e3) + " K"
    let ranged(x) = {
      let (lo, hi) = (calc.min(x.at(0), x.at(2)), calc.max(x.at(0), x.at(2)))
      let (p, as-range) = unc-pct(x.at(1), lo, hi)
      let ink = if p >= 30 { wide-col } else { luma(120) }
      (amt(x.at(1)), if as-range [#fmt(lo / 1e3)–#amt(hi)] else [±#p%], ink)
    }
    let journeys(X) = X.factor.map(f => X.weekday_trips / f)
    // rows: (name, cells), a cell (amount, uncertainty, colour, columns it spans: 1 a corridor, 2 a pair)
    let one(x) = (amt(x), none, none, 1)
    let pair(r) = (..r, 2)
    let blank = ("", none, none, 2)
    let rows = (
      (
        [Trips],
        (
          one(S.weekday_trips_by.l1),
          one(S.weekday_trips_by.l2),
          one(E.weekday_trips_by.h401),
          one(E.weekday_trips_by.gdvp),
        ),
      ),
      // both directions together: each pair's are about the same each way (the subsections below)
      ([Transfers between Line 1 and Line 2], (pair(ranged(S.transfers)), blank)),
      ([Transfers between the 401 and the Gardiner–DVP], (blank, pair(ranged(E.transfers)))),
      ([Trips (with transfers)], (pair(ranged(journeys(S))), pair(ranged(journeys(E))))),
    )
    let heads = (
      text(fill: l1c)[Line 1],
      text(fill: ttc)[Line 2],
      text(fill: hwy)[401],
      text(fill: gdc)[Gardiner–DVP],
    )
    let key = [#unc-key The ranges cover only the counts of transfers (below), not the other
      uncertainties of each figure (@backtest).]
    let unc(pm, ink) = if pm == none { [] } else { text(size: 0.85em, fill: ink, pm) }
    if target() == "html" {
      let td(body, ..a) = html.elem("td", attrs: a.named(), body)
      let num = "text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums"
      let uncs(ink) = "white-space: nowrap; font-size: 0.85em; color: " + ink.to-hex()
      html.elem("table", {
        html.elem("thead", html.elem("tr", {
          html.elem("th", [Average weekday])
          for h in heads { html.elem("th", attrs: (colspan: "2", style: "text-align: center"), h) }
        }))
        html.elem("tbody", {
          for (name, cells) in rows {
            html.elem("tr", {
              td(name)
              for (a, pm, ink, n) in cells {
                if n == 1 {
                  td(style: num, a)
                  td(
                    style: if ink == none { "" } else { uncs(ink) },
                    if pm == none { [] } else { pm },
                  )
                } else {
                  // the amount centred, its uncertainty hanging off to its right
                  td(
                    colspan: "4",
                    style: "text-align: center; white-space: nowrap; font-variant-numeric: tabular-nums",
                  )[
                    #html.elem("span", attrs: (style: "position: relative"))[#a#if pm != none {
                        html.elem(
                          "span",
                          attrs: (
                            style: "position: absolute; left: 100%; margin-left: 0.3em; "
                              + uncs(ink),
                          ),
                          pm,
                        )
                      }]]
                }
              }
            })
          }
          html.elem("tr", td(colspan: "9", style: "font-size: 0.8em; color: #6e6e6e", key))
        })
      })
    } else {
      set text(number-width: "tabular")
      block(breakable: false, table(
        columns: (1fr,) + (auto, auto) * 4,
        align: (left,) + (right, left) * 4,
        table.header([Average weekday], ..heads.map(h => table.cell(colspan: 2, align: center, h))),
        ..rows
          .map(((name, cells)) => (
            name,
            ..cells
              .map(((a, pm, ink, n)) => if n == 1 {
                (
                  table.cell(inset: (left: 12pt, right: 3pt, y: 4pt), a),
                  table.cell(inset: (left: 3pt, right: 5pt, y: 4pt), unc(pm, ink)),
                )
              } else {
                // the amount centred, its uncertainty hanging off to its right: as much blank space on its left
                let u = unc(pm, ink)
                let w = measure(u).width + 0.3em.to-absolute()
                (table.cell(colspan: 4, align: center)[#h(w)#a#h(0.3em)#u],)
              })
              .flatten(),
          ))
          .flatten(),
        table.cell(colspan: 9, stroke: none, text(size: 7.5pt, fill: luma(110), key)),
      ))
    }
  }

  === Subway Transfers <subway-transfers>

  The quality of the data for subway transfers is grade #g("C") (see @grades). Riders change between
  Line 1 and Line 2 at Bloor–Yonge, St George, and Spadina. No dataset counts these changes
  directly, so they are estimated from #cited(<dmg-tts-2016>)[the 2016 Transportation Tomorrow
    Survey], which records each subway trip from the station where the rider got on to the station
  where they got off. A trip between two Line 1 stations is taken to cut across on Line 2 where
  that is the shorter ride, since Line 1 is a U. In the survey, #pct(ST.transfers.tts_share) of the trips on Lines 1 and 2 end in a
  transfer. Applied to #UY.year's weekday trips, that is about #fmt(
    calc.round(LJ.subways.transfers.at(1) / 1000) * 1000,
  ) changes a day. They are split almost evenly by direction, about #fmt(
    calc.round(LJ.subways.transfers_to.l1.at(1) / 1000) * 1000,
  ) from Line 2 to Line 1 and #fmt(calc.round(LJ.subways.transfers_to.l2.at(1) / 1000) * 1000) the
  other way, since most riders who change lines on the way in change back on the way home.

  This share depends on an assumption. A trip is taken to cut across on Line 2 only where that
  saves more than #fmt(ST.tts.change_km, dec: 1) km of riding for each change of trains, about
  three minutes at the subway's speed. With no trips cutting across, the share is
  #pct(ST.transfers.share_no_cut). With a change costing only #fmt(
    ST.transfers.by_change_km.at(0).change_km,
    dec: 1,
  ) km, it is #pct(ST.transfers.by_change_km.at(0).share), slightly more than the upper bound below
  allows. The two bounds below cover the rest of this range.

  A lower-bound estimate for transfers is computed by correcting for the 2016 Transportation
  Tomorrow Survey's bias towards long trips. Scaled to 2016's station usage, the survey has up to #pct(calc.max(..ST.transfers.tts_overstates_cordon.values()) - 1) more
  riders crossing into downtown than were counted there that year (@hourly), and those long trips are the ones
  most likely to change lines, so the survey may overstate the transfers too. Dividing the estimate
  by #fmt(calc.max(..ST.transfers.tts_overstates_cordon.values()), dec: 2) gives about #fmt(
    calc.round(LJ.subways.transfers.at(0) / 1000) * 1000,
  ) transfers a day.

  An upper-bound estimate for transfers is computed from the station counts. A rider changing lines
  is #cited(<ttc-subway-ridership-2019>)[counted on both lines' platforms at the interchange
    station], so the transfers at a station cannot exceed the smaller of its two platform counts. Added over the three
  interchange stations, this gives about #fmt(calc.round(ST.transfers.bound / 1000) * 1000) transfers
  a day in 2019#if UY.year != 2019 [, or about #fmt(calc.round(LJ.subways.transfers.at(2) / 1000) * 1000)
    at #UY.year's ridership].

  === Expressway Transfers <expressway-transfers>

  The quality of the data for expressway transfers is grade #g("C") (see @grades). Drivers can move
  between the 401 and the Gardiner–DVP in two places.

  + *Where the DVP meets the 401.* The City of Toronto's traffic counts of 2000 include both ramps
    from the northbound DVP onto the 401, #cited(<toronto-traffic-volumes>)[about #fmt(
        calc.round(LJ.expressways.dvp_on_2016 / 100) * 100,
      ) vehicles a weekday at 2016 levels] (@hourly). The ramps from the 401 down
    the DVP were not counted, so they are assumed to carry as many over a day.
  + *By way of Highway 427.* A driver can go between the Gardiner and the 401 east of Highway 427.
    The City's counts of the Gardiner–427 ramps (2001 and 2005) give about #fmt(
      calc.round(LJ.expressways.gardiner_427 / 1000) * 1000,
    ) vehicles a weekday, but no dataset shows how many of them continue to or from the 401, so #pct(
      LJ.expressways.via_427_assumed.at(1),
    ) is assumed.

  Scaled to #UY.year's traffic as the corridors' own counts are, and counting cars only at their
  average occupancy, these come to about #fmt(
    calc.round(LJ.expressways.transfers.at(1) / 1000) * 1000,
  ) people a weekday changing between the two corridors, about half in each direction (#fmt(
    calc.round(LJ.expressways.transfers_to.h401.at(1) / 1000) * 1000,
  ) onto the 401 and #fmt(calc.round(LJ.expressways.transfers_to.gdvp.at(1) / 1000) * 1000) onto the
  Gardiner–DVP). This even split is partly assumed, since only the movement from the DVP onto the
  401 was counted, but it matches the subways', where both directions are measured.

  A lower-bound estimate for transfers is computed by assuming that the uncounted ramps from the 401
  down the DVP carry #pct(1 - LJ.expressways.off_ramps_assumed.at(0)) less than the counted ramps
  in the other direction, and that #if LJ.expressways.via_427_assumed.at(0) == 0 [none] else [#pct(
    LJ.expressways.via_427_assumed.at(0),
  )] of the traffic on the
  Gardiner–427 ramps continues to or from the 401. This gives about #fmt(
    calc.round(LJ.expressways.transfers.at(0) / 1000) * 1000,
  ) transfers a weekday.

  An upper-bound estimate for transfers is computed by assuming that the uncounted ramps carry
  #pct(LJ.expressways.off_ramps_assumed.at(2) - 1) more than the counted ones, and that #pct(
    LJ.expressways.via_427_assumed.at(2),
  ) of the traffic on the Gardiner–427 ramps continues to or from the 401. This gives about #fmt(
    calc.round(LJ.expressways.transfers.at(2) / 1000) * 1000,
  ) transfers a weekday.

  == Cost Categories <cost-categories>

  / Construction (amortized): What was actually spent, brought to 2026 prices with Ontario's
    construction price index (@norm) and spread evenly over the asset's life (100 years for subway
    tunnels and structures, 75 years for freeway grading and structures), with no interest charged.
    Parking spaces are treated the same way.
  / Renewal (repairs and replacements): Repaving, bridge rehabilitation, new trains, signals, and
    escalators. A steady annual average is used rather than 2024’s actual spending, which varies
    from year to year.
  / Operations (operations and maintenance): TTC operating costs for the subway lines (e.g., staff,
    power, vehicle maintenance, overhead). For the 401, MTO's snow and ice control, lighting,
    traffic management, patrol, and minor repairs.
  / Other: Costs each corridor causes outside its own operating budget, counted alike for all four:
    police and fire response (@policing) and the public health care of the people hurt on it
    (@collisions). The roads also carry the overhead of the government that runs them, taken as
    #cited(<mto-estimates-2024-25>, <ontario-budget-2025-ch3>)[#pct(H.overhead_rate) of their
      renewal and operations] #g("D"). Together these come to #fmt(
      calc.min(..(L1, L, H, G).map(X => X.ry.other)) / RY * 100,
    )–#fmt(
      calc.max(..(L1, L, H, G).map(X => X.ry.other)) / RY * 100,
    )¢ a trip.
  / Parking at one end: The destination space is counted for drivers, and the TTC's commuter lots
    for subway riders (@parking). Most of it is not paid for by the person parking, but it is still
    a real cost of making the trip by car. Parking at the home end is excluded, since a household
    usually keeps it whether or not it commutes by car.

  Land under the corridors and under parking, the private costs of collisions (property damage,
  insurers' accident benefits), emissions, noise, and travel time are excluded (@excluded).

  == Which Year's Riders and Traffic <usage-year>

  Costs are from 2024 in every version of this report, while usage is from a single chosen year.
  #if not UY.default [*This version uses #UY.year’s usage*, the TTC's subway ridership in #UY.year
    and #road-basis. The default, used in the PDF, is 2024.]

  By default all four corridors use 2024 usage, the same year as the costs. The subways use the
  TTC's 2024 ridership as counted, #cited(<ttc-2024-conventional>, <ttc-2019-conventional>)[about
    #fmt(d.ridership_2019.subway_2024 / 1e6) million subway passengers, against #fmt(
      d.ridership_2019.subway_2019 / 1e6,
    ) million in 2019 before the pandemic]#footnote[The TTC's _subway passengers_ count each
    journey once, under the one mode the TTC assigns it to, so they are fewer than the subway's
    boardings.]. The expressways have no count after 2019, and no 2024 count exists for these
  stretches. MTO last counted these sections of the 401 in
  #H.aadt.last_counted.at(0)–#H.aadt.last_counted.at(1) and has carried its figures forward along
  their trend since. Their 2024 traffic is therefore the 2015–2019 figures scaled by how much
  expressway traffic and car occupancy fell between
  #cited(<dmg-cordon-2022-trends>)[the 2016 and 2022 cordon counts], and held at 2022's level since #g("D").
  MTO's own carried-forward figure for 2024 is about #pct(H.aadt.aadt_2024 / H.aadt.used - 1) above
  2016's, so the 401's traffic could be up to about #pct(
    H.aadt.aadt_2024 / (H.aadt.used * UY.road_vkm_factor) - 1,
  ) higher than the figure used (@bt-findings).

  The web page's year slider shows the same 2024 costs with other years' usage (table below), not
  each year's own costs.

  / Subways: Boardings are 2024’s scaled by #cited(
      <ttc-2016-conventional>,
      <ttc-2017-conventional>,
      <ttc-2018-conventional>,
      <ttc-2019-conventional>,
      <ttc-2020-conventional>,
      <ttc-2021-conventional>,
      <ttc-2022-conventional>,
      <ttc-2023-conventional>,
      <ttc-2024-conventional>,
      <ttc-2025-conventional>,
    )[the ratio of that year's subway passengers to 2024’s], keeping 2024’s split between the lines and its
    fare per trip.
  / Expressways: Years through 2019 use the pre-pandemic counts. For 2022 they are scaled by the
    cordon count, in which #cited(<dmg-cordon-2022-trends>)[expressway auto trips fell 9–10% from
      2016 and expressway occupancy fell from 1.15–1.16 to 1.08–1.09]. Years 2023–2025 have no count and are held
    at 2022’s level #g("D").
  / 2020 and 2021: Left out. Subway ridership fell to a third of normal, and expressway traffic was
    not counted in a usable way.

  #let basis-name = (
    counted: [pre-pandemic counts],
    scaled: [scaled to the 2022 cordon count],
    held: [held at 2022’s],
  )
  #table(
    columns: (0.55fr, 0.95fr, 0.65fr, 0.95fr, 1.05fr, 0.75fr, 1.6fr),
    align: (left, right, right, right, right, right, left),
    table.header[Year][Subway passengers][÷ 2019][All TTC passengers][Expressway vehicle-km ÷
      pre-pandemic][People per car][Expressway basis],
    ..UY
      .series
      .pairs()
      .map(((y, r)) => {
        let w(x) = if int(y) == UY.year { strong(x) } else { x }
        let ttc = (
          w[#y],
          w[#fmt(r.subway / 1e6, dec: 1) M],
          w[#pct(r.subway / UY.series.at("2019").subway)],
          w[#fmt(r.all / 1e6, dec: 1) M],
        )
        if r.road_basis == none {
          (
            ttc
              + (
                table.cell(colspan: 3, text(fill: luma(110))[left out, not enough expressway data]),
              )
          )
        } else {
          (
            ttc
              + (
                w[× #fmt(r.road_vkm_factor, dec: 3)],
                w[#r.occupancy],
                w(basis-name.at(r.road_basis)),
              )
          )
        }
      })
      .flatten(),
  )

  #if UY.year != 2024 [
    - *With 2024’s riders instead,* Line 1’s total cost per trip would be #cad(
        L1.y2024.per_trip_hist,
        dec: 2,
      ) rather than #cad(L1.per_trip_hist, dec: 2), and Line 2’s #cad(
        L.y2024.per_trip_hist,
        dec: 2,
      ) rather than #cad(L.per_trip_hist, dec: 2).
  ]
  #if UY.road_basis == "counted" [
    - *The expressways have no comparable 2024 figures.* Car occupancy on GTHA expressways had
      #cited(<dmg-cordon-2022-trends>)[fallen to 1.08–1.09 by 2022], and at that rate every expressway figure
      per person would be about 6% higher (@bt-findings).
  ]

  == Normalization to 2026 Dollars <norm>

  Every dollar figure is in 2026 Canadian dollars. Most inputs are 2024 budget or actual figures,
  the latest full year of accounts, and are raised by the CPI's #cited(
    <statcan-18100005-cpi-annual>,
    <cpi-monthly-boc>,
  )[#fmt((d.dollars.from_2024 - 1) * 100, dec: 1)% rise from 2024 to 2026]. The 2026 index is the
  average of the #d.dollars.cpi_months months published so far.

  Construction prices have risen faster than prices in general, so past construction spending is
  brought to 2024 prices with Ontario's construction price index rather than the CPI, from the year
  each section opened, and then raised by the CPI to 2026. The index joins Statistics Canada's
  #cited(<statcan-18100096-highway-prices>)[highway construction price index for Ontario, from 1956
    to 1993], to the price of #cited(<statcan-36100608-infrastructure>)[Ontario's investment in
    roads, bridges, tunnels, and railway lines from 1981]. The two agree within #pct(calc.max(
    ..CP.splice_agreement.map(a => calc.abs(a - 1)),
  )) over the #CP.splice_years.at(0)–#CP.splice_years.at(1) years both cover. Line 1's 1954 section,
  before the index begins, takes the CPI back from 1956. Against the CPI, construction prices rose
  about #pct(float(CP.factor_2024.at("1964")) / float(CP.cpi_factor_2024.at("1964")) - 1) more since
  1964 and #pct(float(CP.factor_2024.at("1996")) / float(CP.cpi_factor_2024.at("1996")) - 1) more
  since 1996, but only about #pct(
    float(CP.factor_2024.at("1956"))
      / float(
        CP.cpi_factor_2024.at(
          "1956",
        ),
      )
      - 1,
  ) more since 1956, because road prices fell in the late 1950s. Spending ran over several years
  before each opening, so this slightly understates the older costs. A few inputs from 2025 or 2026,
  such as the Line 2 signalling contract (\$407.7 M in 2026), are treated as 2024 figures. This
  overstates them by 2–5%, which is immaterial at this level of precision. Amounts quoted from sources in the text keep their own year's dollars and say so.

  Items with their own price data use their actual 2026 price instead, because it can move quite
  differently from prices in general.

  #table(
    columns: (2.2fr, 1fr, 1fr, 1fr, 2.4fr),
    align: (left, right, right, right, left),
    table.header[Item][2024][2026][Change][Source],
    [Fuel before tax, Toronto, per litre],
    [#fmt(d.item_prices.nominal.fuel_pretax_2024 * 100, dec: 1)¢],
    [#fmt(d.item_prices.nominal.fuel_pretax_2026 * 100, dec: 1)¢],
    [+#pct(d.item_prices.rise.fuel - 1)],
    [Ontario fuel-price data, monthly averages (2026: first #d.item_prices.nominal.fuel_2026_months
      months) @ontario-fuel-prices],

    [Car insurance, GTA average premium],
    [#cad(d.item_prices.nominal.insurance_gta_2024)],
    [#cad(d.item_prices.nominal.insurance_gta_2026)],
    [+#pct(d.item_prices.rise.insurance - 1)],
    [FSRA, 12 months to October 2024 and to June 2026 @fsra-average-premium],

    [Car depreciation],
    [—],
    [current],
    [—],
    [CAA's calculator gives current prices only @caa-driving-costs-2025],

    [Car maintenance, repairs, and tires],
    [—],
    [—],
    [+#pct(d.dollars.from_2024 - 1)],
    [AAA's 2025 figures, raised by the CPI @aaa-driving-costs-2025],

    [Fuel taxes, per litre],
    [9¢ / 10¢],
    [9¢ / 10¢],
    [0%],
    [Ontario gasoline tax / federal excise: fixed in law, so not inflated @ontario-budget-2025-ch1b
      @cra-excise-rates],

    [General prices (CPI)], [], [], [+#pct(d.dollars.from_2024 - 1)], [Applied to everything else],
  )

  Everything else apart from past construction, from TTC operating costs to renewal, has no
  item-specific price series in these sources and is raised by the CPI.

  #let segrows(X, c) = (
    X
      .segments
      .map(sg => (
        text(fill: c)[#X.name: ] + sg.label,
        str(sg.year),
        cad(sg.nominal_M) + " M",
        fmt(sg.factor, dec: 2),
        cad(sg.real_M) + " M",
      ))
      .flatten()
  )
  #table(
    columns: (2.6fr, 0.6fr, 0.9fr, 0.7fr, 0.9fr),
    align: (left, center, right, right, right),
    table.header[Item][Opened][Nominal][Price factor][2026 CAD],
    ..segrows(L1, l1c),
    [#tot[Line 1 total original construction]], [], [], [], [#tot[#cad(L1.hist_cost_M) M]],
    ..segrows(L, ttc),
    [#tot[Line 2 total original construction]], [], [], [], [#tot[#cad(L.hist_cost_M) M]],
    ..G
      .hist_items
      .map(it => (
        text(fill: gdc)[Gardiner–DVP: ] + it.label,
        if it.year == none [—] else { str(it.year) },
        if it.year == none [—] else { cad(it.nominal_M) + " M" },
        if it.factor == none [—] else { fmt(it.factor, dec: 2) },
        cad(it.real_M) + " M",
      ))
      .flatten(),
    [#tot[Gardiner–DVP total original construction]], [], [], [], [#tot[#cad(G.hist_cost_M) M]],
    [#text(fill: hwy)[401:] Toronto Bypass (Islington–Markham Rd, 37 km), prorated to the 27 km
      here],
    [1956],
    [#cad(H.hist_items.at(0).nominal_M, dec: 1) M],
    [#fmt(H.hist_items.at(0).factor, dec: 2)],
    [#cad(H.bypass_M) M],
    ..H
      .hist_items
      .slice(1)
      .map(it => (
        text(fill: hwy)[401: ] + it.label,
        str(it.year),
        cad(it.nominal_M, dec: 1) + " M",
        fmt(it.factor, dec: 2),
        cad(it.real_M) + " M",
      ))
      .flatten(),
    [#tot[401 total original construction]], [], [], [], [#tot[#cad(H.hist_cost_M) M]],
  )

  The \$200 M recorded for 1966 paid for #cited(<ttc-1966-annual-report>)[the whole 10-mile
    Bloor–Danforth–University project]. The 2-mile University section (Union–St George) is allocated to Line 1
  and the other 8 miles to Line 2. The Gardiner's 10-lane, 4.5 km section west of the Humber was
  #cited(<wiki-gardiner>)[built by the province as part of the QEW and transferred to Metro in
    1997]. Its
  original cost is not published, but since it carries the corridor's heaviest traffic it is
  included as an estimate at the DVP's cost per lane-km #g("D") and counted as provincial money.

  == Ridership, Capacity, Land, and Emissions <glance-methods>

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
    [Subways: TTC boardings (@sub-usage). Expressways: vehicle-km × occupancy ÷ average
      trip length (@road-usage)],

    [Rider-years served],
    [#fmt(L1.rider_years_k) k],
    [#fmt(L.rider_years_k) k],
    [#fmt(H.rider_years_k) k],
    [#fmt(G.rider_years_k) k],
    [Trips ÷ #RY],

    [Trips per weekday],
    ..(("l1", "A"), ("l2", "A"), ("h401", "C"), ("gdvp", "C")).map(((k, gr)) => [#fmt(
        calc.round(TR.at(k).day / 1000) * 1000,
      ) #g(gr)]),
    [Subways: half the stations' usage on a 2019 weekday, scaled to #UY.year's ridership.
      Expressways: trips per year ÷ 365 ÷ 0.90 (@hourly)],

    [Peak trips per hour (both directions)],
    ..("l1", "l2", "h401", "gdvp").map(k => [#fmt(calc.round(TR.at(k).peak / 100) * 100) #g("C")]),
    [The trips in each corridor's busiest hour of an average weekday, each one-way
      trip on the corridor counted once (@fig-hourly). Weekday trips are spread over the day by
      counted and modelled hourly patterns (@hourly)],

    [Maximum capacity at the busiest point (people/hour, both directions)],
    ..(("l1", "A"), ("l2", "B"), ("h401", "C"), ("g427", "C")).map(((k, gr)) => [#fmt(
        calc.round(HR.at(k).capacity_both / 100) * 100,
      ) #g(gr)]),
    [Subways: both tracks, each at #cited(
        <ttc-2019-line1-capacity>,
        <ttc-service-summary-2016>,
        <ttc-line2-modernization-2024>,
      )[the line's published capacity], with a range down to what the trains of its 2024 morning
      schedule carry. Expressways: twice what the busier
      direction passes in its peak hour, when it is queued, at #UY.year's people per car. The Gardiner–DVP's is the Gardiner's
      east of Highway 427 (@road-capacity)],

    [Distance travelled (passenger-km per year)],
    [#fmt(L1.pkm_M / 1000, dec: 2) B #g("C")],
    [#fmt(L.pkm_M / 1000, dec: 2) B #g("C")],
    [#fmt(H.car_pkm_B, dec: 2) B #g("B")],
    [#fmt(G.car_pkm_B, dec: 2) B #g("B")],
    [Subways: boardings × the average trip. Expressways: car-km × #fmt(H.occupancy, dec: 2) people
      per car, trucks left out (@road-usage)],

    [Average trip],
    ..((L1, "C"), (L, "C"), (H, "C"), (G, "C")).map(((X, gr)) => [#fmt(X.trip_km, dec: 1) km #g(
        gr,
      )]),
    [Not published for any corridor. Subways: estimated from the 2016 counts of riders
      crossing into downtown (@hourly). Expressways: fitted to the two Toronto expressways whose
      trips have been measured, the DVP and the 401 (@bt-findings). The ranges are in @fig-glance],

    [CO#sub[2]e per year (total)],
    [≈#sig(L1.co2_t) t (#co2r("l1")) #g("C")],
    [≈#sig(L.co2_t) t (#co2r("l2")) #g("C")],
    [≈#sig(H.co2_cars_t) t cars (#co2r("h401")) + ≈#sig(H.co2_trucks_t) t trucks #g("B")],
    [≈#sig(G.co2_cars_t) t cars (#co2r("gdvp")) + ≈#sig(G.co2_trucks_t) t trucks #g("B")],
    [Subways: #cited(<ttc-2024-conventional>)[the line's share of the TTC's subway car-km] × about #fmt(
        d.subway_kwh.per_car_km,
        dec: 1,
      ) kWh/car-km (@bt-findings), + 25% for stations, at #cited(
        <taf-ontario-emissions-factors-2025>,
      )[Ontario's 2024 grid average of #sig(d.grid_g_per_kwh) g/kWh]. Expressways: car-km × each road's fuel use
      (@road-fuel), plus truck-km × 35 L/100 km, at 2.31 kg/L for gasoline and 2.68 kg/L for diesel,
      tailpipe only. Ranges are 80% intervals (@bt-totals)],

    [CO#sub[2]e per year per rider],
    [#fmt(L1.co2_kg_per_ry) kg #g("C")],
    [#fmt(L.co2_kg_per_ry) kg #g("C")],
    [#fmt(H.co2_kg_per_ry) kg #g("B")],
    [#fmt(G.co2_kg_per_ry) kg #g("B")],
    [CO#sub[2]e per year ÷ rider-years served, cars only on the expressways. Per passenger-km this
      is #sig(L1.co2_g_per_pkm) g (Line 1), #sig(L.co2_g_per_pkm) g (Line 2), #sig(H.co2_g_per_pkm)
      g (401) and #sig(G.co2_g_per_pkm) g (Gardiner–DVP)],

    [Land usage (total)],
    [#fmt(L1.land_km2, dec: 2) km² #g("C")],
    [#fmt(L.land_km2, dec: 2) km² #g("C")],
    [#fmt(H.land_km2, dec: 1) km² #g("B")],
    [#fmt(G.land_km2, dec: 1) km² #g("B")],
    [Above-ground land, tunnels left out, measured on the City's parcel map and from OpenStreetMap
      as described below. The strip averages #fmt(L1.land_km2_per_km * 1000) m wide on Line 1, #fmt(
        L.land_km2_per_km * 1000,
      ) m on Line 2, #fmt(H.land_km2_per_km * 1000) m on the 401 and #fmt(
        G.land_km2_per_km * 1000,
      ) m on the Gardiner–DVP],

    [Land usage per rider per km (cm² per passenger-km)],
    [#sig(L1.land_km2 * 10 / (L1.pkm_M / 1000)) cm² #g("C")],
    [#sig(L.land_km2 * 10 / (L.pkm_M / 1000)) cm² #g("C")],
    [#sig(H.land_km2 * H.car_cost_share * 10 / H.car_pkm_B) cm² #g("C")],
    [#sig(G.land_km2 * G.car_cost_share * 10 / G.car_pkm_B) cm² #g("C")],
    [Land ÷ passenger-km per year. Expressways: the cars' share of the road's land, split with
      trucks as the road's costs are (@totals), over its car occupants' passenger-km],
  )

  Highways are #cited(<toronto-property-boundaries>)[not parcels on the City's parcel map], so an
  expressway's land is the unparcelled land nearest its own carriageways and ramps in
  #cited(<toronto-centreline>)[the City's street centreline file], within 100 m of them (30–200 m in the range). Where the
  Gardiner is elevated over Lake Shore Blvd, the strip is split between the two roads by distance.

  The subways' land is measured on the same parcel map and from #cited(<osm>)[OpenStreetMap]. It is
  their
  yards (Line 1: #yard-names(LD.subways.l1.yards) #fmt(LD.subways.l1.yards_ha) ha; Line 2:
  #yard-names(LD.subways.l2.yards) #fmt(LD.subways.l2.yards_ha) ha), the bus terminals at their
  stations, and the track outside yards and tunnels (#fmt(LD.subways.l1.open_route_km, dec: 1) km
  on Line 1 and #fmt(LD.subways.l2.open_route_km, dec: 1) km on Line 2). Open track counts the TTC's
  own strip of land where it has one, about #fmt(LD.strip_width_m.central) m wide, and a strip of
  that width where it crosses other land. In a road median, mostly Line 1's in Allen Road, it keeps
  the unparcelled land closer to it than to the road. Bridges and viaducts get a
  #LD.bridge_width_m.at(0) m strip. Commuter lots and drivers' parking are counted in @parking
  instead.

  == Trips per Hour <hourly>

  @fig-hourly-total and @fig-hourly show how many trips each corridor carries in each hour of an
  average weekday, and how long a typical trip takes. Each one-way trip on a corridor is counted
  once, whatever its length, so a corridor's hours add up to its trips that day. On the expressways
  these are drivers plus passengers (about #pct(1 / H.occupancy) of the people in cars are drivers), and on the
  subways they are riders. No agency publishes trips by hour, so each curve spreads a published
  daily total over an hourly pattern, counted elsewhere or modelled from older counts. The daily
  totals are #UY.year's, but every hourly pattern predates the pandemic (1990–2019), since no later
  hourly counts of these corridors are published. Travel since 2020 may have spread out over the day,
  so the real peaks are likely somewhat lower and the off-peak hours fuller than shown.

  - *Subways.* Each line's trips a day are half its stations' usage on a 2019 weekday (riders
    entering and leaving, transfers included), scaled to #UY.year's ridership,
    #cited(<ttc-subway-ridership-2019>)[#fmt(calc.round(TR.l1.day / 100) * 100) on Line 1 and #fmt(
        calc.round(TR.l2.day / 100) * 100,
      ) on Line 2] #g("A"). A trip that changes lines counts on each. The
    two lines together count it once: their trips added, × #fmt(LJ.subways.share.at(1), dec: 2), the
    #cited(<dmg-tts-2016>)[share of the 2016 Transportation Tomorrow Survey's trips on Lines 1 and 2
      that are not the second half of a change between them] #g("B") (@journeys). They are spread
    over the day by the 2016 counts of subway riders entering and leaving downtown,
    #cited(<dmg-ccdrs>)[counted by the hour from 6 a.m. to 8 p.m. with both directions added]
    #g("B"). Line 1 uses its count entering downtown (both branches),
    and Line 2 its count crossing the Don. Line 2's count at Bathurst is not used for this, for the
    reason given in the check below.
  - *Subways after 8 p.m.* The 2016 count ends at 8 p.m., so the later hours, until the subway
    closes at about 1:30 a.m., are estimated #g("C"). From 8 to 9 p.m., each direction falls from
    the hour before as much as it did #cited(<dmg-ccdrs>)[in 1998, the most recent count to go past
      8 p.m.].
    Line 2 at the Don takes the fall at Bathurst, as 1998 has no subway count at the Don. After 9
    p.m., the hours fall like the subway trips starting in each hour in the 2016 Transportation
    Tomorrow Survey (TTS), #cited(<dmg-tts-2016>)[a survey of the region's households].
  - *The average subway trip.* Neither line's average trip is published, so it is estimated in two
    ways from the 2016 counts of riders crossing into downtown, and the two are averaged #g("C").
    The counts were taken before Line 1 was extended to Vaughan, and the TTC's station usage was
    #pct(ST.l1.usage_2019_vs_2016_same_stations - 1) higher at the same stations by 2019. Both
    estimates are therefore made with 2016's station usage on the lines as they were in 2016, and
    then carried to today's lines. First, a model of the trips between
    each line's stations is built from #cited(<ttc-subway-ridership-2019>, <osm>)[their usage and
      the distances between them]. The longer the trips, the more of them cross the middle of the
    line, so the average trip is set where the model has as many riders crossing into downtown as were
    #cited(<dmg-ccdrs>)[counted on a weekday in 2016]. With riders as willing to travel far as in
    2016, today's stations give #fmt(ST.l1.fit_km, dec: 1) km on Line 1, where the extension's
    riders travel farther than most, and
    #fmt(ST.l2.fit_km, dec: 1) km on Line 2, from its counts at the Don and at Bathurst. Second, the
    2016 Transportation Tomorrow Survey #cited(<dmg-tts-2016>)[records each subway trip's boarding
      and alighting stations]. Its trips have #pct(1 / ST.tts_scaled.l1.weights.at("0600-0859") - 1) more riders
    crossing into downtown from the north than were counted in the a.m. peak, and #pct(
      1 - 1 / ST.tts_scaled.l1.weights.at("0900-1459"),
    ) fewer at midday, so each period's trips are scaled to its count. The survey records when a
    trip starts and the count when it crosses into downtown, so each period is set beside the count
    a quarter-hour later. The scaled survey accounts for about #pct(
      ST.tts_scaled.l1.rest / ST.tts_scaled.l1.usage_trips,
    ) fewer trips than 2016's station usage on Line 1, and for as many on Line 2. The rest cannot
    cross into downtown and are taken
    to be as long as the survey's own trips that do not. Lengthened for today's lines as the
    model's trips are, this gives #fmt(ST.l1.survey_km, dec: 1)
    km on Line 1 and #fmt(ST.l2.survey_km, dec: 1) km on Line 2. No count since the extension
    opened tests this lengthening. Worked out at the survey's own shorter trip instead of the
    model's, it gives #fmt(ST.l1.survey_km_own_factor, dec: 1) km on Line 1. The averages are #fmt(
      L1.trip_km,
      dec: 1,
    ) and #fmt(L.trip_km, dec: 1) km. Made in other defensible ways, such as with either estimate
    alone, one count alone, or the survey's trips as reported, the estimates run from #fmt(
      ST.l1.trip_km_range.at(0),
      dec: 1,
    ) to #fmt(ST.l1.trip_km_range.at(2), dec: 1) km on Line 1 and from #fmt(
      ST.l2.trip_km_range.at(0),
      dec: 1,
    ) to #fmt(ST.l2.trip_km_range.at(2), dec: 1) km on Line 2. Each end of these ranges is a single
    case, the most extreme of those tried, not a measured error. Line 1's top and Line 2's bottom
    are the trips that match the TTC's busiest-hour figures in the check below.
  - *What the trip length rests on.* Both estimates depend on how the TTC's station usage tables
    for 2016 and 2019 compare. The 2019 table is #pct(ST.l1.usage_2019_vs_2016_same_stations - 1) higher than the
    2016 table at the same stations, while #cited(<ttc-2016-conventional>, <ttc-2019-conventional>)[the
      TTC's annual count of subway passengers] rose only #fmt((ST.usage_base.annual_growth - 1) * 100, dec: 1)%
    between those years, with the extension's riders included. The difference may be growth, a
    change in how the stations were counted, or both, and nothing published tells them apart. The
    fewer riders a line had in 2016, the longer their trips must have been to put the counted
    number across the edge of downtown. Each 1% more riders in 2016 shortens the estimated trip by
    about #fmt(-ST.l1.trip_change_per_usage_change, dec: 1)% on Line 1 and #fmt(
      -ST.l2.trip_change_per_usage_change,
      dec: 1,
    )% on Line 2. With 2016's ridership #pct(ST.l2.usage_level_annual - 1) to
    #pct(ST.l1.usage_level_annual - 1) higher than the 2016
    table has it, as the annual count implies, the averages would be #fmt(
      ST.l1.trip_km_annual_level,
      dec: 1,
    ) and #fmt(ST.l2.trip_km_annual_level, dec: 1) km instead of #fmt(L1.trip_km, dec: 1) and #fmt(
      L.trip_km,
      dec: 1,
    ) km. The 2016 table is the one used, since it is the TTC's own figure for the year of the
    count, and the shorter trips are inside the ranges above.
  - *A check on the fit.* Spread over the day by the hourly counts, the model on the 2016 stations
    gives about #k1000(ST.peaks.l1_bloor_yonge_sb.modelled) riders an hour on Line 1 south of
    Bloor–Yonge at the a.m. peak, against the TTC's counted #fmt(L1.peak_riders), and about #k1000(
      ST.peaks.l2_into_yonge_wb.modelled,
    ) on Line 2 westbound into Bloor–Yonge, against #cited(
      <ttc-2018-crowding>,
      <ttc-2019-line1-capacity>,
    )[about #fmt(ST.peaks.l2_into_yonge_wb.counted)]. Eastbound into St George the TTC counted about
    #fmt(ST.peaks.l2_into_st_george_eb.counted) riders an hour, but the count at Bathurst, on the
    same stretch, has only #k1000(ST.peaks.l2_into_st_george_eb.cordon_hour_at_bathurst) in its
    busiest morning hour. That count was taken on a single weekday, and
    #cited(<dmg-ccdrs>)[it records the trains as well as their riders]. Only
    #fmt(ST.bathurst.trains_8_9.bathurst) trains crossed into downtown at Bathurst in that hour,
    against #fmt(ST.bathurst.trains_8_9.don) at the Don, so about half the usual service ran that
    morning. The morning count into downtown at Bathurst is therefore set aside. A day's
    riders there are taken as twice those counted leaving downtown, and Line 2's trips are spread
    over the day by its count at the Don. This is the higher of the defensible choices,
    #pct(ST.bathurst.day_used / ST.bathurst.day_as_counted - 1) above the count as taken. The 1998
    count at Bathurst, on a morning when trains ran steadily, also has
    #pct(1 - ST.bathurst.count_1998.bathurst.in_out) fewer riders entering downtown than leaving,
    where the count north of downtown has #pct(ST.bathurst.count_1998.north.in_out - 1) more. Part
    of the shortfall may therefore be a lasting feature of the count at Bathurst, not of that
    morning, so the count as taken is kept in the ranges for the trip length and for Line 2's
    busiest hour (@whiskers). Spread over the day by the Don's count, the model gives about
    #k1000(ST.peaks.l2_into_st_george_eb.modelled) riders an hour into St George, above the TTC's
    figure. It matches the figure
    if #pct(ST.peaks.l2_into_st_george_eb.needed_share) of the day's riders on that stretch travel
    in the busiest hour, between the #pct(ST.peaks.l2_into_st_george_eb.share_line_1) counted north
    of downtown and the #pct(ST.peaks.l2_into_st_george_eb.share_don) counted at the Don. That is a
    loose check, since a wide range of trip lengths would pass it. With the Don's share, the trip
    that matches the figure is #fmt(ST.peaks.l2_into_st_george_eb.implied_trip_km, dec: 1) km, the
    bottom of Line 2's range.
    The first two checks, and the gap between the two estimates, are the trip length's test in
    @backtest. Its error range is the range of estimates above.
  - *Expressways.* Each corridor's weekday trips are its trips a year (@road-usage) ÷
    365 ÷ 0.90, since an average day carries about 90% of a weekday's traffic. The two expressways
    together count a trip on both once: their trips added, × #fmt(
      LJ.expressways.share.at(1),
      dec: 2,
    ), from the counts of the ramps between the DVP and the 401 (@journeys). They are spread over
    the day like the corridor's passenger-km, so a trip is taken to be the same length at every
    hour. Occupancy by hour, 1.13–1.18 people per car, is from #cited(<ontario-cordon-2016>)[the 2016
      GTHA cordon counts on expressways].
  - *401.* A flow model follows each direction section by section between interchanges. Each section
    carries #cited(<mto-traffic-volumes>)[MTO's 2016 daily volume] #g("A"). The hours at the two
    ends come from #cited(<mto-cvs-traffic-counts>)[MTO's modelled 2012 weekday counts] at the
    nearest 401 stations with data, Milton to the west and Whitby to the east. In between, the
    traffic changes at each interchange by #cited(<toronto-traffic-volumes>)[the City's counts of
      #FL.n_ramps ramps (1990–2004, scaled to 2016 by MTO's growth there)]. The ramps that were not counted, such as those to Highways 427,
    400, and 404, carry the rest of MTO's change across the interchange in the highway's own hourly
    pattern there #g("C"). Each direction is run from both ends and the two runs are blended by
    distance.
  - *Gardiner–DVP.* The City's 2001 counts of #cited(<toronto-traffic-volumes>)[the Gardiner's main
      lanes at Islington Avenue] #g("C"), over five weekdays eastbound but only one for the westbound
    express lanes. The DVP has no usable count before 2020, so it takes
    the Gardiner's pattern, with southbound as the inbound commute.

  Each curve is drawn smooth, with its area over every hour equal to that hour's trips. The peak
  trips per hour in @fig-glance-pair and @fig-glance are the trips in each corridor's busiest hour,
  which the smooth curve's highest point can exceed by a few percent. On the subways, whose riders
  were counted every 15 minutes, no other 60 minutes are busier. Each peak's range is described
  in @whiskers.

  The maximum capacities in @fig-glance-pair and @fig-glance, and the peaks against capacity in
  @road-capacity, use the people per hour passing each expressway's busiest points instead.
  Vehicles are turned into people at #UY.year's people per car, which
  #cited(<dmg-cordon-2022-trends>)[on the region's expressways] is #if HR.ppv_year == 2016 [1.13 to 1.18] else [1.07 to 1.09]
  depending on the time of day.

  - *401, Weston Road to Highway 400*, the busiest stretch in Canada: #cited(<wiki-401>)[#fmt(416500)
      vehicles a day in 2016 by MTO's count], about #fmt(calc.round(HR.h401.daily_vehicles / 1000) * 1000) on a
    weekday, hour by hour from the flow model above #g("C").
  - *Gardiner–DVP at three points*, from #cited(<toronto-83671-road-pricing-2015>)[the City's 2015
      tolling study] #g("A"), split half each way. The Gardiner east of Highway 427
    is the corridor's busiest point, with #fmt(
      HR.g427.daily_vehicles,
    ) vehicles a weekday on #HR.g427.lanes lanes each way. The Gardiner west of Spadina, the
    elevated downtown section and the corridor's bottleneck, carries #fmt(
      HR.gspa.daily_vehicles,
    ) on #HR.gspa.lanes lanes each way, and the DVP north of Bloor #fmt(HR.dvp.daily_vehicles) on
    #HR.dvp.lanes lanes each way. All three take the Gardiner's 2001 pattern at Islington #g("C").

  On the subways, the TTC #cited(<ttc-2018-crowding>, <ttc-2019-line1-capacity>)[counts the busiest
    stretches directly]. Line 1 carried 28,000 to 30,000 passengers an hour southbound below
  Bloor–Yonge in the morning rush, and Line 2 about 22,200 westbound into Yonge and 22,500 eastbound
  into St George in 2016.

  == Subways <subway-methods>

  === Fares per Trip <fare-allocation>

  A subway trip in this report is one boarding, one rider entering the subway. The TTC, however,
  sells journeys, and one fare covers a whole journey with free transfers between buses, streetcars,
  and the subway. In 2024 riders made #cited(<ttc-2024-conventional>)[#fmt(FA.n_journeys_M) million
    journeys] with #cited(<ttc-2024-boardings>)[#fmt(FA.n_boardings_M) million boardings], about
  #fmt(FA.n_boardings_per_journey, dec: 1) boardings per journey, and paid
  #cited(<ttc-2024-yearend-254429>)[#cad(FA.revenue_M) million in fares] (2026 dollars). That is #cad(FA.per_journey, dec: 2) per journey, well under the adult
  fare, because monthly passes, senior, student, and Fair Pass fares, and free rides for children
  lower the average. Spread over the boardings, it is #cad(FA.per_boarding, dec: 2) per boarding.

  Every boarding, on any mode, gets the same share of fare revenue, #cad(FA.per_boarding, dec: 2)
  per subway trip. This covers #pct(L1.fare_per_trip / L1.per_trip_hist) of Line 1's total cost per
  trip and #pct(L.fare_per_trip / L.per_trip_hist) of Line 2's. No split is exact, because a flat
  fare does not pay for any one leg of a journey. Splitting by boardings is one of the ways the TTC
  itself has divided fare revenue between routes. With about two boardings per journey, it gives
  #cited(<munro-allocating-costs>)[a one-seat journey half a fare and a three-seat journey one and a
    half fares]. The split is tested against US agencies in @bt-rules.

  Counting fares per journey instead, with each journey the TTC assigns to the subway bringing it
  the average fare, gives #cad(FA.by_journey, dec: 2) per subway trip and changes little. Crediting
  every subway boarding with a whole journey's fare (#cad(FA.full_journey, dec: 2)) would overstate
  the subway's share, giving it #pct(FA.n_full_journey_revenue_share) of all fare revenue for #pct(
    FA.subway_boarding_share,
  ) of the boardings.

  === Commuter Lots <commuter-lots>

  Some subway riders park at one end, in the TTC's commuter lots. In 2024 the TTC had 12,043 spaces
  at 17 stations, used by about #fmt(6040) cars a weekday, and only about 2% of subway customers
  park there. The lots cost #cited(<ttc-255188-commuter-parking-2025>)[#cad(
      L.parking.lots_cash_M,
      dec: 1,
    ) M to run, mostly Hydro One licence fees] #g("A"). The City-owned land under them is left out, like
  all land (@excluded). Parkers paid #cad(
    L.parking.lots_revenue_M,
    dec: 1,
  ) M and the TTC covered the rest. Spread over all subway boardings, that is #cad(
    L.parking.trip,
    dec: 2,
  ) a trip. The lots' costs and fees are also in the TTC's operating budget, so they are taken out
  of its expenses and non-fare revenue before the subway's shares are taken, and counted only here.

  == Expressways <expressway-methods>

  === Fuel Use by Speed <road-fuel>

  #let FS = d.fuel_speed
  A car burns more fuel per km in stop-and-go traffic, and more again at high speed. The shape of
  this curve is taken from #cited(<tag-data-book-2026>, supplement: [table A1.3.8])[the UK
    Department for Transport's fuel curve for petrol cars]. It is fitted to real driving at each _average_ speed, so a low
  average speed includes its stops and starts. Fuel use is lowest at about 80 km/h. It is about
  #fmt(
    FS.curve_L_per_100km.at("30") / FS.curve_L_per_100km.at("80"),
    dec: 1,
  ) times that at 30 km/h and #fmt(
    FS.curve_L_per_100km.at("100") / FS.curve_L_per_100km.at("80"),
    dec: 2,
  ) times at 100 km/h. The curve's level reflects the UK fleet's smaller cars, so only its shape is
  used. It is scaled so that its value for all driving equals the fleet average of #fmt(
    FS.fleet_L_per_100km,
    dec: 1,
  ) L/100 km (@bt-findings). All driving is taken as the US EPA's combined rating, 55% of km at its
  city test's average speed (34.1 km/h) and 45% at its highway test's (77.7 km/h) #g("C").

  Each expressway's fuel use is then the curve at each hour's speed, weighted by that hour's traffic
  in both directions (MTO's hourly pattern at Milton and Whitby, @hourly). Speeds on the 401 are
  #cited(<mto-car-speeds-2016>)[MTO's GPS speeds by hour], and on the Gardiner and DVP
  #cited(<toronto-bluetooth-2016>)[the City's Bluetooth travel times by 15 minutes]. The result is #fmt(H.car_L_per_100km, dec: 1)
  L/100 km on the 401 and #fmt(
    G.car_L_per_100km,
    dec: 1,
  ) on the Gardiner–DVP. With no traffic, at 100 km/h all day, both would burn #fmt(
    FS.free_flow_L_per_100km,
    dec: 1,
  ), so congestion adds about #pct(
    H.car_L_per_100km / FS.free_flow_L_per_100km - 1,
  ) on the 401 and #pct(G.car_L_per_100km / FS.free_flow_L_per_100km - 1) on the Gardiner–DVP. Both
  are below the fleet average because an expressway, even a congested one, is more efficient than
  the mix of city and highway driving that the average covers. The same fuel use sets the
  expressways' fuel taxes and the drivers' fuel costs (@own-costs). Trucks are left at 35 L/100 km.

  === Road Capacity and Queues <road-capacity>

  An expressway's maximum capacity is its peak-hour throughput. Once traffic queues, the flow is
  limited by the narrowest segment, so a congested road has no spare capacity at its peak, even
  where it has more lanes. In @fig-glance an expressway's maximum capacity is therefore twice the
  peak-hour throughput of its busier direction, in people at #UY.year's people per car (@hourly). For the subways it is the published capacity, which
  counts standing riders at the TTC's loading standard. This is Line 1’s scheduled #fmt(L1.capacity)
  an hour in each direction and Line 2’s #fmt(L.capacity), 25.5 trains an hour of 1,000 passengers
  each, with both directions added (@glance-methods). Each line's range runs down to what the
  trains of its 2024 morning schedule carry, about #k1000(L1.capacity_trains) an hour on Line 1
  and #k1000(L.capacity_trains) on Line 2.

  Per lane, the Highway Capacity Manual (HCM) gives #cited(
    <hcm-7>,
    <hcm-freeway-summary>,
    supplement: [ch. 12],
  )[the highest flow a freeway lane sustains while traffic is not queued], about #fmt(RC.h401.veh_lane) vehicles
  per lane per hour on the 401 and #fmt(RC.g427.veh_lane) on the Gardiner and DVP, assuming
  free-flow speeds 10 km/h over the limit. That flow is reached while traffic is still moving at
  about 80% of its free-flow speed. If more cars arrive, #cited(<hall-agyemang-duah-1991>)[a queue
    forms at the narrowest point and fewer cars get through each hour]. A traffic count therefore never shows
  a road above its HCM capacity. A full road shows up as low speed with flow below that capacity.

  The shaded hours in @fig-hourly are the hours when a corridor's busiest point is _queued_, meaning
  slower in at least one direction than 80% of its own free-flow speed (its median speed from 10
  p.m. to 5 a.m.). They are based on #cited(<toronto-bluetooth-2016>, <mto-car-speeds-2016>)[2016
    speeds on the stretch that contains each point]. The Gardiner east of Highway 427 lies just
  west of the first measured stretch, from Islington Avenue to Park Lawn Road, and takes its
  speeds. The 401’s hours are less certain, as described below.
  Along the whole corridors:

  - *Gardiner, Islington to Don Roadway* (#fmt(CR.gardiner_eb.km, dec: 1) km): a median of #fmt(
      CR.gardiner_eb.worst_min,
    ) min eastbound at #hm(CR.gardiner_eb.worst_bin) a.m. (#fmt(CR.gardiner_eb.worst_speed) km/h),
    against #fmt(CR.gardiner_eb.free_min) min with the road clear. Westbound, the worst is #fmt(CR.gardiner_wb.worst_min) min at #hm(
      CR.gardiner_wb.worst_bin - 48,
    ) p.m. #g("A")
  - *DVP, York Mills to Don Roadway* (#fmt(CR.dvp_sb.km, dec: 1) km): #fmt(CR.dvp_sb.worst_min) min
    southbound at #hm(CR.dvp_sb.worst_bin) a.m. and #fmt(CR.dvp_nb.worst_min) min northbound at #hm(
      CR.dvp_nb.worst_bin - 48,
    ) p.m. (#fmt(CR.dvp_nb.worst_speed) km/h), against about #fmt(CR.dvp_sb.free_min) min clear #g(
      "A",
    ).
  - *401, Highway 427 to Kennedy Road* (about #fmt(CG.mto.h401_eb.km) km covered by the GPS data,
    express and collector lanes together): average speeds of #fmt(CG.mto.h401_eb.min_speed) km/h
    eastbound at #(
      CG.mto.h401_eb.min_hour - 12
    )–#(CG.mto.h401_eb.min_hour - 11) p.m. and #fmt(CG.mto.h401_wb.min_speed) km/h westbound at #(
      CG.mto.h401_wb.min_hour - 12
    )–#(CG.mto.h401_wb.min_hour - 11) p.m., and below 80 km/h in every hour from 7 a.m. to 8 p.m.
    #g(
      "C",
    ). These come from MTO's GPS sample rather than Bluetooth. On the Gardiner and DVP, that sample
    agrees with the Bluetooth medians within about 10 km/h at the height of the rush hours but reads
    10–40 km/h lower at midday, when traffic is moving. The 401’s night speeds are too sparse
    to measure its free-flow speed, so it is taken as the limit plus 10 km/h, as Bluetooth measures
    at night on the other two roads. The GPS speeds as they stand give #CG.gps_check.hours_h401
    queued hours a weekday on the 401, and those are the hours shaded. The rush hours are certain
    and the hours between them less so. Counting only the hours slow enough that Bluetooth showed a
    queue every time on the other two roads would give #CG.gps_check.hours_h401_sure. In the
    #CG.gps_check.unsure_pairs hours when those roads had GPS speeds like the 401’s in its other
    hours, Bluetooth showed a queue in #CG.gps_check.unsure_pairs_queued, so the comparison does
    not settle them either way.
    CAA's 2017 study of probe data independently agrees on the peaks @caa-bottlenecks-2017.

  How close a point's peak comes to HCM capacity mostly reflects how many vehicles each lane carries
  in a day. The 401 at Weston Road peaks at about #pct(HR.h401.peak_share_of_capacity) of HCM
  capacity, the Gardiner's bottleneck west of Spadina at #pct(HR.gspa.peak_share_of_capacity), the
  Gardiner east of Highway 427 at #pct(HR.g427.peak_share_of_capacity), and the DVP north of Bloor
  at #pct(HR.dvp.peak_share_of_capacity). The last two are queued in both rush hours all the same,
  since a queue on a wide section can pass only what the narrower section downstream discharges.
  The 401’s hours are modelled rather than counted, so a peak within a few percent of capacity, on
  either side, means a full road.

  The 401’s hourly pattern starts from MTO stations outside Toronto that rarely queue, and the
  Gardiner's is from a few days' counts in 2001, so the peaks show how large each road's volume is
  against its HCM capacity more reliably than in which hours it is queued.

  === Drivers' Own Costs <own-costs>

  #let CAR = d.car
  #let IP = d.item_prices
  #let CM = output("car_maintenance") // Ontario households' spending on maintenance, per km
  The TTC's operating budget pays for the subway's vehicles, energy, and drivers, so the comparison
  adds what drivers on the 401 and the Gardiner–DVP pay themselves. _Running costs_ (fuel before
  tax, maintenance, and tires) are #cad(H.running_per_km, dec: 2) per vehicle-km on the 401, or
  #ptrip(
    H.private_ry.marginal,
  ) per 401 trip. _Full ownership_ adds depreciation and insurance, for #cad(
    H.running_per_km + CAR.ownership_per_km,
    dec: 2,
  ) per vehicle-km and #ptrip(H.private_ry.full) per 401 trip. The per-trip figures are per person
  at #H.occupancy people per car. Toronto and GTA figures are used where they exist, and Ontario
  ones otherwise.

  #table(
    columns: (1.3fr, 1fr, 2.6fr, 0.4fr),
    align: (left, right, left, center),
    table.header[Item][2026 \$][Source][Grade],
    [Fuel, before tax],
    [#cad(H.fuel_per_km, dec: 3)/km (401)],
    [#fmt(H.car_L_per_100km, dec: 1) L/100 km on the 401 and #fmt(G.car_L_per_100km, dec: 1) on the
      Gardiner–DVP, at their speeds through the day (@road-fuel), at Toronto's 2026 average pump
      price before tax of #cited(<ontario-fuel-prices>)[#fmt(
          IP.nominal.fuel_pretax_2026 * 100,
          dec: 1,
        )¢/L over the first #IP.nominal.fuel_2026_months months], up #pct(IP.rise.fuel - 1) from #fmt(
        IP.nominal.fuel_pretax_2024 * 100,
        dec: 1,
      )¢ in 2024. The on-road fleet average over all driving is #fmt(
        d.fuel_speed.fleet_L_per_100km,
        dec: 1,
      ) L/100 km, back-tested in @bt-findings. Fuel taxes are counted separately (@road-pay)],
    [#g("B")],

    [Maintenance, repairs, and tires],
    [#cad(CAR.maintenance_per_km, dec: 3)/km],
    [AAA's _Your Driving Costs_ for small sedans and compact SUVs, 10.2 and 11.6 US cents a mile
      over a car's first five years, converted at purchasing-power parity @aaa-driving-costs-2025.
      It covers routine maintenance, repairs to parts that wear out, one set of tires, and the
      price of an extended warranty.
      What Ontario households spend gives a figure close to AAA's. In Statistics Canada's 2023
      survey of household spending, maintenance, repairs, tires, and parts come to
      #cad(CM.survey.latest.with_parts_per_km, dec: 3)/km, when spread over the distance the same
      households' fuel spending buys at the fuel use above
      (#cad(CM.survey.with_parts_per_km_range.at(0), dec: 3)–#cad(CM.survey.with_parts_per_km_range.at(1), dec: 3)
      over the 2019, 2021, and 2023 surveys) @statcan-household-spending. The lowest of the three
      is the low end of the range. Its accounts of all
      household spending give
      #cad(CM.accounts.with_parts_per_km_range.at(0), dec: 3)–#cad(CM.accounts.with_parts_per_km_range.at(1), dec: 3)/km
      for 2018 to 2025, and they also count accessories and repairs paid for by insurers
      @statcan-household-consumption. Both cover cars of every age. CAA's Ontario calculator
      gives #cad(CAR.maintenance_caa_per_km, dec: 3)/km for the same kinds of car when new, for
      routine maintenance alone, so it is not used @caa-driving-costs-2025],
    [#g("C")],

    [Depreciation],
    [#cad(CAR.depreciation_year)/yr],
    [CAA Driving Costs Calculator for Ontario, the average of the 2025 Corolla, Civic, RAV4 and CR-V
      (middle of each range). CAA gives the yearly loss of value at #fmt(CAR.km_year) km a year and
      does not state the period it is spread over. CAA works by province, so there is no GTA figure
      @caa-driving-costs-2025],
    [#g("C")],

    [Insurance],
    [#cad(CAR.insurance_year)/yr],
    [FSRA average premium for private passenger vehicles in the GTA over the 12 months to June 2026,
      up #pct(IP.rise.insurance - 1) from #cad(IP.nominal.insurance_gta_2024) in the 12 months to
      October 2024. Not specific to commuters' cars @fsra-average-premium],
    [#g("B")],

    [Registration],
    [\$0],
    [Ontario abolished plate-renewal fees for passenger vehicles in 2022],
    [#g("A")],

    [Financing],
    [left out],
    [As in CAA's figures, since depreciation already spreads the purchase price over the years],
    [],
  )

  Car costs are prorated by distance, so each trip is charged only for the kilometres driven on the
  expressway segment (#fmt(H.ry_pkm) km a year on the 401, #fmt(G.ry_pkm) km on the Gardiner–DVP),
  not for a car's whole use. Depreciation and insurance are spread over CAA's #fmt(
    CAR.km_year,
  ) km a year, so a car driven only to commute on the 401 has #pct(
    H.ry_pkm / CAR.km_year,
  ) of its ownership cost charged to the commute (#pct(G.ry_pkm / CAR.km_year) on the Gardiner–DVP),
  shared among its #H.occupancy occupants. This understates the cost for someone who owns a car
  mainly for this trip, since insurance and depreciation do not shrink with distance. Driving on
  city streets to and from the expressway is not counted, just as walking and feeder buses are not
  counted for the subway.

  === Parking at One End <parking>

  #let PK = d.parking
  A driver needs a parking space at the destination. Whoever pays for it, the space is priced the
  same way as the corridors, at its construction cost spread evenly over its life with no interest,
  plus operation and maintenance. Land is left out, as it is for the corridors themselves
  (@excluded).

  The Victoria Transport Policy Institute's (VTPI) parking calculator gives 2022 US costs by
  facility type @vtpi-tca-parking-costs. Its annual construction figures are loan payments at 6%
  over 20 years, so the construction cost of a space is worked back from them and spread over an
  assumed life instead, 20 years for a surface lot and 40 for a structure or garage #g("D"). Downtown underground uses Toronto's own figure, the middle of the
  \$64–100 k a space in Altus Group's cost guides @altus-cost-guide. With operation and maintenance,
  a space costs #cad(PK.space_year.suburban_surface) a year in a suburban surface lot, #cad(
    PK.space_year.urban_surface,
  ) in an urban surface lot, #cad(PK.space_year.urban_structure) in an urban structure and #cad(
    PK.space_year.cbd_underground,
  ) downtown underground. These are lower than market prices, which also pay for land, financing,
  and profit. Downtown monthly parking was #cited(<colliers-parking-2012>)[around \$316 in 2012],
  about
  \$5,200 a year in 2026 dollars.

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

    [#indent of which City-run (Green P lots, garages and street meters), at Green P's own #cad(
        PK.tpa.resource_per_space,
      ) a space-year (@park-pay)],
    [#pct(H.parking.public_share)],
    [#pct(G.parking.public_share)],

    [Average cost per space-year], [#cad(H.parking.space_year)], [#cad(G.parking.space_year)],
    [*Per trip* (÷ #H.occupancy people per car)],
    [*#cad(H.parking.trip, dec: 2)*],
    [*#cad(G.parking.trip, dec: 2)*],

    [Share of the cost paid directly by the driver (estimate)],
    [#pct(H.parking.paid_share)],
    [#pct(G.parking.paid_share)],
  )

  The mix of destinations is assumed #g("D"), with the 401 serving mostly suburban workplaces and
  the Gardiner–DVP feeding downtown. Most destination parking is free to the driver. Employers,
  landlords, and shops pay for it and pass the cost on through wages, rents, and prices. Drivers are assumed to pay #pct(PK.paid.cbd_underground) of a downtown underground space's
  cost, #pct(
    PK.paid.urban_structure,
  ) of a structure's, #pct(PK.paid.urban_surface) of an urban lot's and #pct(
    PK.paid.suburban_surface,
  ) of a suburban lot's #g("D"). Unlike a car's costs, parking is not prorated by distance, since a
  trip needs the whole space however much of it is spent on the expressway. A trip that uses both
  the 401 and the Gardiner–DVP is counted on each corridor, and so is its space. The averages over
  both expressways count such a trip, and its space, once (@journeys).

  Parking at the home end (driveways, garages, residential street parking) is excluded for every
  mode (@excluded).

  ==== Who Pays for Parking <park-pay>

  #let TP = PK.tpa
  #cited(<delucchi-social-cost-summary>, <vtpi-tca-parking-costs>)[Studies of the full cost of
    driving] count a parking space at what it costs, whoever pays, and treat fees as payments rather
  than costs.
  #cite(<shoup-2005>, form: "prose") defines the parking subsidy as the cost of a space minus what
  its user pays. This report follows that split.

  - *The driver* pays fees, which cover most of a downtown space and little of a suburban one.
  - *Employers, landlords, and shops* pay for the "free" parking at workplaces, malls, and apartment
    buildings.
  - *The City* runs Toronto's public parking through the Toronto Parking Authority (Green P), with
    #cited(<toronto-2026-budget-tpa>)[about #fmt(TP.spaces / 1000) k spaces]. In 2025 a space took in #cad(
      TP.fee_per_space,
    ) in fees against #cad(TP.resource_per_space) to run, leaving out the property tax it pays the
    City, so #cited(<tpa-2025-annual-report>)[the City gains about #cad(
        -TP.net_resource_per_space,
      ) per space] #g("A"). Its books charge nothing for the City land under the lots or
    the road space under the meters. Counted at VTPI's urban rate (about #cad(TP.land_per_space) a
    space-year #g("D")), land would turn the gain into a cost of about #cad(
      TP.net_resource_with_land,
    ) per space.

  The City's share is small either way. For a 401 commuter it gains about #ptrip(
    H.parking.city_surplus_ry,
  ) per trip, against #ptrip(H.parking.ry) for the space as a whole, and the TTC's commuter lots
  lose #ptrip(L.parking.city_cash_ry) per subway trip (@commuter-lots). Most destination parking is
  private and "free". Employers, landlords, and shops pay for it, and so does everyone who pays
  their rents and prices, drivers or not. This is the expressways' outside money.

]

#show: standalone.with(5)
#body
