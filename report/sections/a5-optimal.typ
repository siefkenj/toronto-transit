// Appendix E: Under Optimal Conditions: A Thought Experiment.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Under Optimal Conditions: A Thought Experiment <optimal>

#let O = d.optimal
#let opt-car(X) = X.private_ry.marginal + X.parking.ry // the driver's car and parking, held at today's cost
// the share of today's cost (replacement basis) that one lever saves: the drop from step a to step b
#let opt-lever(o, a, b) = (o.steps.at(a) - o.steps.at(b)) / o.steps.actual

This section estimates what each corridor would cost if it were rebuilt and run at the lowest unit
costs documented in other countries. Figures on a #box(
  fill: fantasy,
  stroke: 0.5pt + fantasy-edge,
  inset: (x: 3pt, y: 1pt),
  radius: 2pt,
)[pink background] belong to this hypothetical scenario, and figures on white are the actual 2024
costs from the rest of the report. The comparison uses the replacement-cost basis (what rebuilding
would cost), because best-practice construction costs only apply to something built today.

Each corridor could cost about half as much or less, but only a subway trip would get that much
cheaper. The subways' cost per trip would fall by about #pct(1 - O.l2.total_ry / O.l2.steps.actual),
the 401's by about #pct(1 - O.h401.total_ry / O.h401.steps.actual) and the Gardiner–DVP's by about
#pct(1 - O.gdvp.total_ry / O.gdvp.steps.actual) (@fig-opt-cost). The corridor is almost the whole
cost of a subway trip, but only a small part of a trip by car. Nothing in the scenario changes the
price of a car, its insurance, or a parking space, so a 401 trip would cost only about #pct(
  1 - (O.h401.total_ry + opt-car(H)) / (O.h401.steps.actual + opt-car(H)),
) less and a Gardiner–DVP trip about #pct(
  1 - (O.gdvp.total_ry + opt-car(G)) / (O.gdvp.steps.actual + opt-car(G)),
) less.

On the subways, cheaper construction does most of the saving (about #pct(opt-lever(
  O.l2,
  "actual",
  "construction",
)) of today's cost), and more riders spread what remains. On the Gardiner–DVP, most of the saving
(about #pct(opt-lever(O.gdvp, "construction", "renewal"))) comes from renewing the road on a steady
schedule instead of rebuilding it all at once. With the same fares, riders would pay about #pct(
  O.l2.fare_share_opt,
) of a subway trip's cost instead of #pct(O.l2.fare_share_actual). Tolls of about #fmt(
  O.h401.toll_per_vkm * 100,
  dec: 1,
)¢ per vehicle-km on the 401 and #fmt(O.gdvp.toll_per_vkm * 100, dec: 1)¢ on the Gardiner–DVP would
pay for each road in full.

#figure(
  {
    charttitle([Cost per trip: actual vs. optimal], [2026 \$ per one-way trip, replacement-cost
      basis · pink rows = optimal scenario])
    let sc = 0.07pt
    // X: the road's model output, whose car and parking are added at today's cost (none for a subway)
    let row(nm, c, comps, total, X: none, base: none, opt: false) = {
      let f = if opt { fantasy } else { none }
      let car = if X == none { 0 } else { opt-car(X) }
      let note = if not opt { none } else if X == none { pctchg(base, total) } else [road #pctchg(
          base,
          total,
        ) · trip #pctchg(base + car, total + car)]
      (
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt), barlabel[#cname(c)[#nm]
          #if opt [#opt-tag]]),
        grid.cell(fill: f, inset: (x: 3pt, y: 3pt))[#bar(
            (
              (v: comps.opex, fill: c-ops, name: "Operations", val: ptrip(comps.opex)),
              (v: comps.renewal, fill: c-renew, name: "Renewal", val: ptrip(comps.renewal)),
              (v: comps.amort, fill: c-amort, name: "Construction", val: ptrip(comps.amort)),
              ..if X == none { () } else {
                (
                  (
                    v: X.private_ry.marginal,
                    fill: c-priv,
                    name: "Car",
                    val: ptrip(X.private_ry.marginal),
                  ),
                  (v: X.parking.ry, fill: c-park, name: "Parking", val: ptrip(X.parking.ry)),
                )
              },
            ),
            sc,
            h: 18pt,
            above: false,
          )#h(4pt)#endlabel[#ptrip(total + car)]#if X != none [
            #text(
              font: "Fira Sans",
              size: 7pt,
              fill: luma(80),
            )[road #ptrip(total)]]#if note != none [
            #text(font: "Fira Sans", size: 7.5pt, weight: "bold", fill: rgb("#c2185b"), note)]],
      )
    }
    set align(left)
    v(10pt)
    grid(
      columns: (92pt, 1fr),
      row-gutter: 0pt,
      column-gutter: 0pt,
      align: (right + horizon, left + horizon),
      ..row("Line 1", l1c, O.l1.actual_components_ry, O.l1.steps.actual),
      ..row("Line 1", l1c, O.l1.components_ry, O.l1.total_ry, base: O.l1.steps.actual, opt: true),
      grid.cell(colspan: 2, v(8pt)),
      ..row("Line 2", ttc, O.l2.actual_components_ry, O.l2.steps.actual),
      ..row("Line 2", ttc, O.l2.components_ry, O.l2.total_ry, base: O.l2.steps.actual, opt: true),
      grid.cell(colspan: 2, v(8pt)),
      ..row("401", hwy, O.h401.actual_components_ry, O.h401.steps.actual, X: H),
      ..row(
        "401",
        hwy,
        O.h401.components_ry,
        O.h401.total_ry,
        X: H,
        base: O.h401.steps.actual,
        opt: true,
      ),
      grid.cell(colspan: 2, v(8pt)),
      ..row("Gardiner–DVP", gdc, O.gdvp.actual_components_ry, O.gdvp.steps.actual, X: G),
      ..row(
        "Gardiner–DVP",
        gdc,
        O.gdvp.components_ry,
        O.gdvp.total_ry,
        X: G,
        base: O.gdvp.steps.actual,
        opt: true,
      ),
    )
  },
  caption: [Cost per trip today (white) and under optimal conditions (pink). The corridor's cost is
    split into operations, renewal and construction (dark), on the replacement basis. For the
    expressways, a car's running cost and parking at one end are added at today's cost for one car
    occupant, as in @fig-trip-funding-road. Car ownership is left out, as in the rest of the
    report.

    Sources: today's costs as in @fig-trip-funding and @fig-trip-funding-road; benchmarks for subway
    construction, trains and operation @transitcosts-final-report @levy-rolling-stock-2024
    @levy-subway-operating-costs-2026 and for road construction @sustainablehighways-cost-per-mile
    @eu-road-infrastructure-costs-2008.],
) <fig-opt-cost>

#fantasy-box[
  #set text(size: 9pt)
  #table(
    columns: (1.25fr, 1.2fr, 2.4fr, 0.35fr),
    align: (left, left, left, center),
    fill: (x, y) => if y == 0 { fantasy.darken(4%) } else { white.transparentize(40%) },
    table.header[Lever][Optimal value][Basis][Grade],
    [Subway construction],
    [#cad(O.best.subway_construction_per_km / 1e6) M per km],
    [#cited(<uoft-transit-costs-canada-2025>)[Typical cost of mostly tunnelled metros in the cheapest
        countries], not the single cheapest project, in 2023 international dollars. Seoul's Shinbundang
      Line cost INT\$149 M/km, Helsinki's Länsimetro and Istanbul's M5 about INT\$130–150 M/km and
      Milan's automated M5 INT\$108 M/km. Rebuilding Line 1 would cost #cad(O.l1.construction_M) M
      and Line 2 #cad(
        O.l2.construction_M,
      ) M, against this report's #cad(L1.repl_cost_M / 1000, dec: 1) B and #cad(
        L.repl_cost_M / 1000,
        dec: 1,
      ) B],
    [#g("C")],

    [Subway trains],
    [#cad(O.best.train_per_m / 1e3) k per metre],
    [#cited(<levy-rolling-stock-2024>)[About US\$100,000 per metre (2017 PPP) for European and
        Chinese metro trains], against about #cad(O.bench.train_per_m.toronto / 1e3) k per metre
      for Toronto's Line 2 order. Line 2’s 55 trains would cost #cad(O.l2.trains_M) M, not #cad(
        L.trains_cost_M,
      ) M. Line 1’s 76 trains are priced at the same order (@sub-cost), and would cost #cad(
        O.l1.trains_M,
      ) M, not #cad(L1.trains_cost_M) M],
    [#g("C")],

    [Subway operations],
    [#cad(O.best.opex_per_car_km, dec: 2) per car-km],
    [#cited(<levy-subway-operating-costs-2026>)[London \$6.2, Berlin \$6–7, Paris about \$6 per
        car-km (2024 PPP US\$)], against about #cad(O.bench.opex_per_car_km.line2, dec: 2)
      on Line 2. Same service as today],
    [#g("C")],

    [Subway ridership],
    [+#fmt((O.ridership_gain - 1) * 100)%],
    [*Pure assumption,* added to #UY.year’s ridership (@usage-year). Both lines have spare capacity
      off-peak (@fig-hourly)],
    [#g("D")],

    [Road construction],
    [#cad(O.best.road_construction_per_lane_km / 1e6, dec: 1) M per lane-km],
    [#cited(<sustainablehighways-cost-per-mile>)[FHWA "normal cost" for adding a lane in a major
        urbanized area (US\$15.4 M per lane-mile, 2014)], which assumes the land is already owned, as it is for both
      corridors. Elevated Gardiner lanes are counted twice. The 401 would cost #cad(
        O.h401.construction_M / 1000,
        dec: 1,
      ) B and the Gardiner–DVP #cad(O.gdvp.construction_M / 1000, dec: 1) B, against this report's
      #cad(
        H.repl_cost_M / 1000,
        dec: 1,
      ) B and #cad(G.repl_cost_M / 1000, dec: 1) B],
    [#g("C")],

    [Road renewal],
    [#cad(O.best.road_renewal_per_lane_km / 1e3) k per lane-km per year],
    [#cited(<eu-road-infrastructure-costs-2008>)[German federal motorways' "investive maintenance"
        (€83,826 per km, 2005) per lane, times 1.5 for urban roads]. Renewal is assumed to stay on schedule,
      with no catch-up like the Gardiner rebuild],
    [#g("C")],

    [Road operations],
    [#cad(O.best.road_om_per_lane_km / 1e3) k per lane-km per year],
    [#cited(<eu-road-infrastructure-costs-2008>)[German federal motorways' routine maintenance and
        operation (€39,383 per km, 2005) per lane, times 1.5 for urban roads]],
    [#g("C")],

    [Road usage],
    [10% fewer cars; #O.usage.occupancy people per car],
    [*Assumption.* Congestion pricing diverts about 10% of traffic, in line with the City's 2015
      model, which found 9–12% for a \$3 toll @toronto-83671-road-pricing-2015. Carpooling raises
      occupancy from #H.occupancy to #O.usage.occupancy],
    [#g("D")],

    [Car and parking],
    [today's cost],
    [*Held fixed.* No lever changes the price of a car, its insurance or a parking space. The
      carpooling above would share them among more people, cutting each occupant's share by about
      #pct(1 - H.occupancy / O.usage.occupancy), which is left out],
    [—],
  )
]

The low-cost examples are real, but they depend on conditions Toronto does not currently meet.
#cited(<transitcosts-final-report>, <uoft-transit-costs-canada-2025>)[Low-cost metro builders] have
in-house engineering staff, standardized shallow stations, design-bid-build contracts with itemized
prices, and fast approvals. The low road upkeep assumes maintenance is never deferred, and
congestion pricing needs provincial permission that was refused in 2017. Some levers are within
reach. Line 1 already has automatic train control, Line 2 is getting it, and the 407 shows that
priced roads flow freely.

]

#show: standalone.with(5, appendix: true)
#body
