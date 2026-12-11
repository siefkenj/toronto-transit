// Section 6: Data and Errors.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Data and Errors <data>

This section lists every input, corridor by corridor, with its basis and transparency grade
(@grades), followed by how far off the results may be (@backtest).

Each corridor's annual cost is also given on a _replacement-cost basis_, what building the corridor
today would cost, spread over the same life as the historical cost (@totals) with no interest
charged. The historical cost is what was actually spent, while the replacement cost is what the
corridor is worth each year.

== Transparency Grades <grades>

Every input carries a grade showing whether it comes straight from published data or is an
estimate made for this report.

#table(
  columns: (auto, auto, 1fr),
  align: (center, left, left),
  table.header[Grade][In short][What it means],
  [#g("A")],
  [*#grade-names.A*],
  [Published for this specific line or highway segment, and recent. Only units or inflation are
    converted.],

  [#g("B")],
  [*#grade-names.B*],
  [Published for the whole TTC or MTO network and split to the line or segment with a simple,
    stated rule (e.g., share of boardings).],

  [#g("C")],
  [*#grade-names.C*],
  [Some published data, but a key share, rate or allocation is a judgment call or comes from
    comparable projects.],

  [#g("D")],
  [*#grade-names.D*],
  [Nothing published for this item. The estimate rests on outside comparables or engineering rules
    of thumb.],
)

A grade describes the figure, not how it was obtained. Several #g("A") figures for the subways,
such as the cost of each Line 1 section and of its signalling, are taken from Wikipedia's
citations of the original reports rather than from the reports themselves @wiki-line1.

== #cname(l1c)[Line 1 Yonge–University] <line1>

=== Usage <l1-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Weekday boardings (Nov 2024)],
  [669,000],
  [#g("A")],
  [TTC 2024 boardings by line @ttc-2024-boardings],

  [Annual boardings],
  [#fmt(L1.boardings_M, dec: 1) M],
  [#g("B")],
  [2024 subway boardings (331.8 M) scaled to #UY.year ridership (× #fmt(
      UY.subway_vs_2024,
      dec: 2,
    )\; @usage-year) × Line 1’s share of weekday subway boardings (#pct(L1.share_of_subway))],

  [Average trip length],
  [#fmt(L1.trip_km, dec: 1) km],
  [#g("C")],
  [Not published. Estimated from the 2016 cordon count entering downtown in two ways, averaged
    (@hourly)],

  [Passenger-km], [≈#fmt(L1.pkm_M) M], [#g("C")], [Boardings × trip length],
)

=== Annual Cost <l1-cost>

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr][\$ / trip][Grade][Basis],
  [Construction, historical],
  [#fmt(L1.annual_M.amort_hist)],
  [#ptrip(L1.ry.amort_hist)],
  [#g("A")],
  [#cad(L1.hist_cost_M) M (2026 \$) over 100 years for six sections built 1954–2017 (@norm). The
    2017 extension to Vaughan is #cad(L1.segments.last().real_M) M of it @wiki-tysse],

  [Renewal: trains (Toronto Rocket)],
  [#fmt(L1.annual_M.trains)],
  [],
  [#g("B")],
  [≈#cad(L1.trains_cost_M) M in 2026 \$ over a 40-year life. 456 cars (76 six-car trains) at what
    replacing them costs today, Line 2's new trains per car (#cad(d.trains_per_car_M, dec: 1) M a
    car in 2026 \$, the whole project), so both lines' trains are priced alike @cbc-line2-trains.
    The original Bombardier contracts (\$473 M for 234 cars in 2006, \$378 M for 186 more in 2010)
    came to less than half as much a car in today's dollars, but left out the TTC's own project
    costs @metro-magazine-bombardier-2006 @metro-magazine-bombardier-2010],

  [Renewal: signalling (ATC)],
  [#fmt(L1.annual_M.atc)],
  [],
  [#g("A")],
  [\$562.3 M installed 2017–22 (≈#cad(L1.atc_cost_M) M in 2026 \$) over 25 years @wiki-line1],

  [Renewal: track, power, structures, stations, escalators],
  [#fmt(L1.annual_M.other_sogr)],
  [],
  [#g("C")],
  [Not reported by line. The TTC's 2024 actual capital spending on subway items (#cad(
      d.subway_sogr.total_M,
    ) M in 2026 \$) × Line 1’s #pct(L1.opex_share) share. The items are track, power, signals and
    communications, station finishes and equipment, bridges and tunnels, fire ventilation and car
    overhauls. New trains, resignalling and capacity-enhancement projects are left out, and so are
    two items that are not lasting renewal: Easier Access (#cad(
      d.subway_sogr.excluded_M.at("Easier Access"),
    ) M), a program to make the last 12 of 70 stations accessible that ends when they are done, and
    yard space for a larger fleet (growth). One year stands in for the long-run average, and some
    items also serve surface routes @ttc-2024-yearend-254429],

  [#indent renewal subtotal], [#fmt(L1.annual_M.renewal)], [#ptrip(L1.ry.renewal)], [], [],
  [Operations],
  [#fmt(L1.annual_M.opex)],
  [#ptrip(L1.ry.opex)],
  [#g("C")],
  [2024 actual TTC conventional spending \$2,336 M × subway share 36% (our estimate) × Line 1’s
    share 56% (route-km 54.8%, boardings 58.3%) @ttc-2024-yearend-254429 × #fmt(
      d.dollars.from_2024,
      dec: 3,
    ) to 2026 \$, less the Special Constables' work on the line (#cad(
      L1.special_constables_M,
      dec: 1,
    ) M), which is counted with the other corridors' policing (@policing)],

  [Other: police, fire and health care],
  [#fmt(L1.annual_M.other, dec: 1)],
  [#ptrip(L1.ry.other)],
  [#g("C")],
  [The TTC's Special Constables on the line (#cad(L1.special_constables_M, dec: 1) M) and half the
    upper bound for the Toronto Police's work in the subway (@policing), #cad(
      L1.other_M.fire,
      dec: 2,
    ) M of Toronto Fire's calls, and #cad(L1.other_M.health, dec: 1) M of public health care for
    riders injured or struck by trains (@collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#ptrip(L1.ry.total_hist)]],
  [],
  [Stress-test range #cad(L1.sens.range_M_hist.at(0))–#cad(L1.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(L1.annual_M.amort_repl)],
  [#ptrip(L1.ry.amort_repl)],
  [#g("C")],
  [≈#cad(D(44), dec: 1) B (38.4 km at ≈#cad(D(1.15), dec: 2) B/km) over 100 years. For comparison,
    the Yonge North extension (≈8 km) was estimated at \$5.6 B in 2021 @wiki-yonge-north],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(L1.total_repl_M)]],
  [#tot[#ptrip(L1.ry.total_repl)]],
  [],
  [],
)

Line 1 costs *#cad(L1.per_trip_hist, dec: 2) per boarding* and *#cad(L1.per_pkm_hist, dec: 2) per
passenger-km* on a historical basis, and #cad(L1.per_trip_repl, dec: 2) and #cad(
  L1.per_pkm_repl,
  dec: 2,
) on a replacement basis.

=== Who Pays, and From Which Pool of Money <l1-pay>

- *Fares* come to #cad(L1.annual_M.fares) M a year, or #cad(L1.fare_per_trip, dec: 2) per boarding,
  allocated by Line 1’s #pct(L1.share_of_all_boardings) share of all TTC boardings. This uses 2024’s
  fares scaled to #UY.year ridership (@usage-year) and the systemwide average fare, which is spread
  across every bus, streetcar, and subway leg of a trip (@fare-allocation). An adult paying full fare
  pays more than this per trip.
- *The operating subsidy* of #cad(L1.annual_M.opex - L1.annual_M.fares) M is split using
  the TTC's 2024 actual non-fare funding @ttc-2024-yearend-254429. The TTC's own non-fare revenue
  (advertising, station concessions, and cost recoveries, less the commuter lots', which are counted
  separately) is allocated by boardings, as fares are: #cad(L1.pay_detail_M.op_ancillary) M. Of the
  rest, the City pays #pct(L1.op_share.city), the provincial gas tax #pct(L1.op_share.prov_pgt), the
  provincial "New Deal" #pct(L1.op_share.prov_new_deal) and TTC reserves #pct(L1.op_share.reserve).
- *Renewal* is split by the TTC's 2024–2033 capital funding table, with the City paying 64.8%,
  Canada 21.2%, Ontario 11.6%, and others 2.4% @ttc-2024-budget-capital-plan. The trains are split as
  the 2010 Toronto Rocket order was (Canada #fmt(92.3 / 236.7 * 100)%, Ontario #fmt(
    83.7 / 236.7 * 100,
  )%, City #fmt(60.7 / 236.7 * 100)%) @canada-toronto-rocket-2010. Metrolinx (provincial) paid \$424
  M of the \$562 M signalling cost @wiki-line1.
- *Original construction* is split by who paid for each section. Overall, riders paid #fmt(
    L1.hist_payers_share.riders,
  )%, municipalities #fmt(L1.hist_payers_share.city)%, Ontario #fmt(L1.hist_payers_share.prov)%, and
  Canada #fmt(L1.hist_payers_share.fed)%.

#table(
  columns: (2.1fr, 0.7fr, 0.75fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr][\$ / trip][Grade][Where the money comes from],
  table.cell(colspan: 5, fill: c-rider.lighten(85%))[*Riders: #ptrip(L1.pay_ry.riders) per trip*],
  [Fares],
  [#fmt(L1.annual_M.fares)],
  [#ptrip(L1.annual_M.fares / L1.boardings_M * RY)],
  [#g("B")],
  [Allocated by Line 1’s #pct(L1.share_of_all_boardings) share of all TTC boardings],
  [Original construction (1954 Yonge line)],
  [#fmt(L1.pay_detail_M.hist_riders, dec: 1)],
  [#ptrip(L1.pay_detail_ry.hist_riders)],
  [#g("B")],
  [The first subway (\$67 M) was paid for from TTC revenue (past riders' fares) after a promised 20%
    federal share fell through @canadian-encyclopedia-toronto-subway],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto (and York Region): #ptrip(
    L1.pay_ry.city,
  ) per trip*],
  [Operating subsidy],
  [#fmt(L1.pay_detail_M.op_city)],
  [#ptrip(L1.pay_detail_ry.op_city)],
  [#g("B")],
  [Property tax and general revenue],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_city)],
  [#ptrip(L1.pay_detail_ry.cap_city)],
  [#g("B")],
  [City Building Fund, development charges and debt, plus 26% of the Toronto Rocket order and ≈25%
    of the signalling @canada-toronto-rocket-2010 @wiki-line1],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_city)],
  [#ptrip(L1.pay_detail_ry.hist_city)],
  [#g("C")],
  [Metro Toronto for the 1963–96 sections, and Toronto and York Region for half of the Vaughan
    extension. Shares before 2006 are our estimates @wiki-tysse],
  [Policing and fire (Other)],
  [#fmt(L1.other_pay_M.city, dec: 1)],
  [#ptrip(L1.other_pay_ry.city)],
  [#g("C")],
  [The Toronto Police's work in the subway and Toronto Fire's calls, and the City's share of the
    Special Constables through its operating subsidy (@policing)],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #ptrip(L1.pay_ry.prov) per
  trip*],
  [Operating: gas tax and "New Deal"],
  [#fmt(L1.pay_detail_M.op_pgt + L1.pay_detail_M.op_new_deal)],
  [#ptrip(L1.pay_detail_ry.op_pgt + L1.pay_detail_ry.op_new_deal)],
  [#g("B")],
  [As for Line 2 (@l2-pay)],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_prov)],
  [#ptrip(L1.pay_detail_ry.cap_prov)],
  [#g("A")],
  [Metrolinx's \$424 M for signalling, 35% of the Toronto Rocket order and the capital portion of
    the gas tax @wiki-line1 @canada-toronto-rocket-2010],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_prov)],
  [#ptrip(L1.pay_detail_ry.hist_prov)],
  [#g("C")],
  [≈45–75% of the 1974–96 extensions (our estimates from contemporary reports) and \$870 M for the
    Vaughan extension through the Move Ontario Trust @wiki-yonge-ext-1974 @wiki-spadina-line
    @wiki-tysse],
  [Health care and policing (Other)],
  [#fmt(L1.other_pay_M.prov, dec: 1)],
  [#ptrip(L1.other_pay_ry.prov)],
  [#g("C")],
  [Hospital, physician and ambulance care of riders hurt (@collisions), and Ontario's share of the
    Special Constables through its operating funding],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: #ptrip(L1.pay_ry.fed) per
  trip*],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_fed)],
  [#ptrip(L1.pay_detail_ry.cap_fed)],
  [#g("B")],
  [39% of the Toronto Rocket order and the Canada Community-Building Fund
    @canada-toronto-rocket-2010 @toronto-ccbf],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_fed)],
  [#ptrip(L1.pay_detail_ry.hist_fed)],
  [#g("A")],
  [\$697 M for the Vaughan extension (2017) and nothing for earlier sections @wiki-tysse],
  table.cell(colspan: 5, fill: c-other.lighten(75%))[*Other*],
  [TTC non-fare revenue and reserves],
  [#fmt(L1.pay_M.other)],
  [#ptrip(L1.pay_ry.other)],
  [#g("B")],
  [Advertising, parking, third-party recoveries and reserve draws (and their share of the Special
    Constables)],
  [#tot[Total (historical basis)]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#ptrip(L1.ry.total_hist)]],
  [],
  [],
)

== #cname(ttc)[Line 2 Bloor–Danforth] <line2>

=== Usage <l2-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Weekday boardings (Nov 2024)],
  [438,000],
  [#g("A")],
  [TTC 2024 boardings by line @ttc-2024-boardings],

  [Annual boardings],
  [#fmt(L.boardings_M, dec: 1) M],
  [#g("B")],
  [2024 subway boardings (331.8 M) scaled to #UY.year ridership (× #fmt(
      UY.subway_vs_2024,
      dec: 2,
    )\; @usage-year) × Line 2’s share of weekday subway boardings (#pct(L.share_of_subway))],

  [Average trip length],
  [#fmt(L.trip_km, dec: 1) km],
  [#g("C")],
  [Not published. Estimated from the 2016 cordon counts at the Don and Bathurst St in two ways,
    averaged (@hourly)],

  [Passenger-km], [≈#fmt(L.pkm_M) M], [#g("C")], [Boardings × trip length],
)

=== Annual Cost <l2-cost>

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr][\$ / trip][Grade][Basis],
  [Construction, historical],
  [#fmt(L.annual_M.amort_hist)],
  [#ptrip(L.ry.amort_hist)],
  [#g("B")],
  [#cad(L.hist_cost_M) M (2026 \$) over 100 years (@norm). The 1966 section is 80% of the \$200 M
    Bloor–Danforth–University project @ttc-1966-annual-report],

  [Renewal: new trains],
  [#fmt(L.annual_M.trains)],
  [],
  [#g("A")],
  [≈\$2.27 B for 55 trains (\$758 M each from Ottawa, Ontario and the City) over a 40-year life
    @cbc-line2-trains],

  [Renewal: signalling (ATC)],
  [#fmt(L.annual_M.atc)],
  [],
  [#g("C")],
  [Hitachi contract \$407.7 M, awarded in 2026, with the whole project assumed at ≈\$0.8 B, over 25
    years @ttc-line2-atc-contract @munro-2026-07-hitachi],

  [Renewal: track, power, structures, stations, escalators],
  [#fmt(L.annual_M.other_sogr)],
  [],
  [#g("C")],
  [Not reported by line. The TTC's 2024 actual capital spending on subway items (#cad(
      d.subway_sogr.total_M,
    ) M in 2026 \$, as for Line 1 in @l1-cost) × Line 2’s #pct(L.opex_share) share],

  [#indent renewal subtotal], [#fmt(L.annual_M.renewal)], [#ptrip(L.ry.renewal)], [], [],
  [Operations],
  [#fmt(L.annual_M.opex)],
  [#ptrip(L.ry.opex)],
  [#g("C")],
  [2024 actual TTC conventional spending \$2,336 M × subway share 36% (our estimate) × Line 2’s
    share 37% (route-km and boardings) @ttc-2024-yearend-254429 × #fmt(d.dollars.from_2024, dec: 3)
    to 2026 \$, less the Special Constables' work on the line (#cad(L.special_constables_M, dec: 1)
    M; @policing)],

  [Other: police, fire and health care],
  [#fmt(L.annual_M.other, dec: 1)],
  [#ptrip(L.ry.other)],
  [#g("C")],
  [The TTC's Special Constables on the line (#cad(L.special_constables_M, dec: 1) M) and half the
    upper bound for the Toronto Police's work in the subway (@policing), #cad(
      L.other_M.fire,
      dec: 2,
    ) M of Toronto Fire's calls, and #cad(L.other_M.health, dec: 1) M of public health care for
    riders injured or struck by trains (@collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#ptrip(L.ry.total_hist)]],
  [],
  [Stress-test range #cad(L.sens.range_M_hist.at(0))–#cad(L.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(L.annual_M.amort_repl)],
  [#ptrip(L.ry.amort_repl)],
  [#g("C")],
  [≈#cad(D(30), dec: 1) B over 100 years. For comparison, the Scarborough Subway Extension's
    estimate rose from \$5.5 B (2020) to \$10.2 B (2025) for 7.8 km, ≈\$1.3 B/km (#cad(
      d.optimal.bench.subway_per_km.sse / 1e9,
      dec: 2,
    ) B/km in 2026 \$) @wiki-scarborough-ext],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(L.total_repl_M)]],
  [#tot[#ptrip(L.ry.total_repl)]],
  [],
  [],
)

Line 2 costs *#cad(L.per_trip_hist, dec: 2) per boarding* and *#cad(L.per_pkm_hist, dec: 2) per
passenger-km* on a historical basis, and #cad(L.per_trip_repl, dec: 2) and #cad(
  L.per_pkm_repl,
  dec: 2,
) on a replacement basis.

=== Who Pays, and From Which Pool of Money <l2-pay>

Fares, the operating subsidy, and renewal are split as for Line 1 (@l1-pay), except for the new
trains, which the three governments split equally @cbc-line2-trains. Line 2’s fares come to #cad(
  L.annual_M.fares,
) M a year, or #cad(L.fare_per_trip, dec: 2) per boarding, allocated by its #pct(
  L.share_of_all_boardings,
) share of all TTC boardings. Its operating subsidy is #cad(L.annual_M.opex - L.annual_M.fares) M.

#table(
  columns: (2.1fr, 0.7fr, 0.75fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr][\$ / trip][Grade][Where the money comes from],
  table.cell(colspan: 5, fill: c-rider.lighten(85%))[*Riders: #ptrip(L.pay_ry.riders) per trip*],
  [Fares],
  [#fmt(L.annual_M.fares)],
  [#ptrip(L.pay_ry.riders)],
  [#g("B")],
  [PRESTO, passes and cash. \$1,019 M systemwide in 2024, × #fmt(
      UY.all_vs_2024,
      dec: 2,
    ) for #UY.year ridership @ttc-2024-yearend-254429],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto: #ptrip(L.pay_ry.city) per
  trip*],
  [Operating subsidy],
  [#fmt(L.pay_detail_M.op_city)],
  [#ptrip(L.pay_detail_ry.op_city)],
  [#g("B")],
  [Property tax and general revenue. Net City funding to TTC Conventional was \$1,073 M in 2024,
    including the \$91.6 M provincial gas-tax pass-through (\$981 M of the City's own)
    @ttc-2024-yearend-254429],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_city)],
  [#ptrip(L.pay_detail_ry.cap_city)],
  [#g("B")],
  [City Building Fund (a dedicated property-tax levy, 42% of the 10-year plan), development charges
    and debt, plus one-third of the trains @ttc-2024-budget-capital-plan],
  [Original construction],
  [#fmt(L.pay_detail_M.hist_city)],
  [#ptrip(L.pay_detail_ry.hist_city)],
  [#g("C")],
  [Metro Toronto property tax and debentures. Metro bore the land and right-of-way costs
    @ttc-1966-annual-report],
  [Policing and fire (Other)],
  [#fmt(L.other_pay_M.city, dec: 1)],
  [#ptrip(L.other_pay_ry.city)],
  [#g("C")],
  [The Toronto Police's work in the subway and Toronto Fire's calls, and the City's share of the
    Special Constables through its operating subsidy (@policing)],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #ptrip(L.pay_ry.prov) per
  trip*],
  [Operating: gas-tax transfer],
  [#fmt(L.pay_detail_M.op_pgt)],
  [#ptrip(L.pay_detail_ry.op_pgt)],
  [#g("B")],
  [Dedicated Gas Tax Funds for Public Transportation, 2¢/L of provincial gasoline tax allocated by
    ridership (70%) and population (30%). Toronto received \$185.5 M in 2022–23, of which \$91.6 M
    went to operations @toronto-243004-gas-tax],
  [Operating: "New Deal"],
  [#fmt(L.pay_detail_M.op_new_deal)],
  [#ptrip(L.pay_detail_ry.op_new_deal)],
  [#g("A")],
  [2023 Ontario–Toronto New Deal, from the Ontario Consolidated Revenue Fund (CRF). \$108.0 M in
    2024 against a budget of \$175.3 M @ttc-2024-yearend-254429],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_prov)],
  [#ptrip(L.pay_detail_ry.cap_prov)],
  [#g("B")],
  [The capital portion of the gas tax (≈\$94 M/yr), matching for the federal Public Transit
    Infrastructure Fund (PTIF), and one-third of the trains (via the New Deal)
    @ttc-2024-budget-capital-plan @cbc-line2-trains],
  [Original construction],
  [#fmt(L.pay_detail_M.hist_prov)],
  [#ptrip(L.pay_detail_ry.hist_prov)],
  [#g("D")],
  [A \$60 M loan (1962), contributions to right-of-way costs from April 1964 and a \$10 M grant for
    the extensions (1965). Overall ≈#fmt(L.hist_payers_share.prov)% (our estimate)
    @transittoronto-5104],
  [Health care and policing (Other)],
  [#fmt(L.other_pay_M.prov, dec: 1)],
  [#ptrip(L.other_pay_ry.prov)],
  [#g("C")],
  [Hospital, physician and ambulance care of riders hurt (@collisions), and Ontario's share of the
    Special Constables through its operating funding],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: #ptrip(L.pay_ry.fed) per
  trip*],
  [Operating], [0], [\$0], [#g("A")], [No federal operating funding in 2024],
  [Renewal],
  [#fmt(L.pay_detail_M.cap_fed)],
  [#ptrip(L.pay_detail_ry.cap_fed)],
  [#g("B")],
  [Canada Community-Building Fund (\$181.7 M/yr to the TTC), formerly the federal Gas Tax Fund and
    now allocated per capita rather than by fuel-tax receipts. Also PTIF, and one-third of the
    trains from the Canada Public Transit Fund's Baseline stream @toronto-ccbf @cbc-line2-trains],
  [Original construction], [0], [\$0], [#g("B")], [None found],
  table.cell(colspan: 5, fill: c-other.lighten(75%))[*Other*],
  [TTC non-fare revenue and reserves],
  [#fmt(L.pay_M.other)],
  [#ptrip(L.pay_ry.other)],
  [#g("B")],
  [Advertising, parking, third-party recoveries and reserve draws (and their share of the Special
    Constables)],
  [#tot[Total (historical basis)]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#ptrip(L.ry.total_hist)]],
  [],
  [],
)

On a replacement-cost basis, the construction share grows by #ptrip(
  L.ry.amort_repl - L.ry.amort_hist,
) per trip. Who would pay for a hypothetical rebuild is unknown, so that amount is left unallocated.

== #cname(hwy)[Highway 401, Highway 427 to Kennedy Road] <h401>

=== Usage <h401-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Average traffic across the segment],
  [≈#fmt(calc.round(H.aadt.used * UY.road_vkm_factor / 1000) * 1000)/day],
  [#g("A")],
  [MTO's 2016 count on each of the 16 sections from Hwy 427 to Kennedy Rd (#fmt(
      H.aadt.mto_km,
      dec: 1,
    ) km), averaged by length. The sections range from 275,000 at Dixon Rd to 416,500 at Weston
    Rd–Hwy 400, the busiest. 2016 is the last year counted before the pandemic, and MTO's estimates
    for 2019 are about #fmt(
      (H.aadt.aadt_2019 / H.aadt.used - 1) * 100,
    )% higher @mto-traffic-volumes.#if UY.road_basis != "counted" [
      For #UY.year: × #fmt(UY.road_vkm_factor, dec: 3), the cordon count's 2016–2022 change in
      expressway auto trips (@usage-year)]],

  [Truck share],
  [#pct(H.truck_share)],
  [#g("C")],
  [Published figures range from ≈5% to ≈10%, depending on what counts as a truck. Plausible range
    5–10% @tac-sureshan-401 @dmg-cordon-2022-trends],

  [Vehicle-km per year], [#fmt(H.vkm_B, dec: 2) B], [#g("B")], [Traffic × 27 km × 365],
  [Car occupancy],
  [#H.occupancy],
  [#g("C")],
  [#if UY.road_basis == "counted" [Typical GTA weekday figure (2016)] else [GTHA expressways in 2022
      (1.08–1.09)]. Not published for this segment @dmg-cordon-2022-trends],

  [Average trip length],
  [#fmt(H.trip_km, dec: 1) km],
  [#g("C")],
  [Not published. MTO's loop counts of the 401's ramps and lanes from Highway 427 to Morningside
    Avenue (35 km) gave #fmt(RMP.road_trip.cases.h401_1992.trip_km, dec: 1) km on a 1992 weekday
    morning @hellinga-1998-401-od. Fitted together with the DVP's measured trips, this gives #fmt(
      H.trip_km,
      dec: 1,
    ) km for the 27 km here (@bt-findings)],

  [Car-occupant passenger-km per year],
  [#fmt(H.car_pkm_B, dec: 2) B],
  [#g("C")],
  [About #fmt(H.car_pkm_B * 1000 / L.pkm_M, dec: 1) times Line 2’s passenger-km],

  [Car occupants' share of road costs],
  [#pct(H.car_cost_share)],
  [#g("C")],
  [Allocated by passenger-car equivalents (a truck counts as 2.5 cars). This understates trucks'
    share, since they cause most pavement wear],
)

=== Annual Cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr (all traffic)][\$ / trip][Grade][Basis],
  [Construction, historical],
  [#fmt(H.annual_M.amort_hist)],
  [#ptrip(H.ry.amort_hist)],
  [#g("B")],
  [The bypass (#cad(H.bypass_M) M) plus the 1960s collector–express widening (#cad(
      H.hist_cost_M - H.bypass_M,
    ) M), over 75 years. The Department of Highways put the widening at \$38 M from Yonge Street to
    Highway 400, \$22 M from Yonge Street to Warden Avenue and \$15.7 M from Highway 400 to Dixon
    Road, in the dollars of 1963–69 @globe-1967-11-17-401, against \$63 M estimated in 1963 for the
    whole widening @globe-1963-05-24-401. The two ends to Highway 427 and Kennedy Road, about 2
    miles, are estimated at the later sections' cost per mile. Later interchange rebuilds are
    counted in renewal],

  [Renewal (pavement, bridges, barriers, lighting)],
  [#fmt(H.annual_M.rehab)],
  [#ptrip(H.ry.rehab)],
  [#g("C")],
  [≈\$35 M per km per direction on a 25–30-year cycle, inferred from tenders. For example, MTO
    estimates its contract for the eastbound core and collector lanes from Victoria Park to Neilson
    (≈9 km) at \$250–500 M @mto-tenders-2025-q4, and two more contracts of ≈10 km are planned for
    the westbound lanes east of Neilson and the eastbound express lanes from Avenue to Warden
    @mto-central-region-2023],

  [Operations],
  [#fmt(H.annual_M.om)],
  [#ptrip(H.ry.om)],
  [#g("C")],
  [MTO's 2024–25 highway operations and maintenance estimate of ≈\$635 M for ≈40,700 lane-km (#cad(
      H.om_per_lane_km_k,
      dec: 1,
    ) k per lane-km), doubled for an urban freeway, × ≈#H.lane_km lane-km @mto-estimates-2024-25],

  [Other: overhead, police, fire and health care],
  [#fmt(H.annual_M.other, dec: 1)],
  [#ptrip(H.ry.other)],
  [#g("D")],
  [MTO's overhead, #pct(H.overhead_rate) of renewal and operations (#cad(H.other_M.overhead, dec: 1)
    M; @cost-categories), OPP patrols scaled from the 407 ETR's (#cad(H.other_M.police, dec: 1) M;
    @policing), #cad(H.other_M.fire, dec: 1) M of Toronto Fire's calls, and #cad(
      H.other_M.health,
      dec: 1,
    ) M of public health care for the people hurt (@collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(H.total_hist_M)]],
  [#tot[#ptrip(H.ry.total_hist)]],
  [],
  [Stress-test range #cad(S.h_range_M_hist.at(0))–#cad(S.h_range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(H.annual_M.amort_repl)],
  [#ptrip(H.ry.amort_repl)],
  [#g("D")],
  [≈#cad(D(9), dec: 1) B (range #cad(D(5), dec: 1)–#cad(D(15), dec: 1) B) over 75 years for ≈400
    lane-km of urban freeway with ≈20 interchanges and 100 structures (≈#cad(
      H.repl_cost_M / H.lane_km,
      dec: 1,
    ) M per lane-km). Excludes land],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(H.total_repl_M)]],
  [#tot[#ptrip(H.ry.total_repl)]],
  [],
  [],
)

The 401 costs *#cad(H.per_trip_hist, dec: 2) per car-occupant trip* and *#cad(
  H.per_pkm_hist,
  dec: 3,
) per passenger-km* on a historical basis. Per-trip amounts cover car occupants only, taking #pct(
  H.car_cost_share,
) of each cost and dividing by #fmt(H.car_trips_M) M person-trips. Trucks bear the remaining #cad(
  H.total_hist_M - H.car_total_hist_M,
) M a year and pay #cad(
  H.tax_M.trk_prov + H.tax_M.trk_fed,
) M in diesel taxes on this segment.

#callout(color: hwy)[What the 401 figures include for ramps and interchanges][
  - *Included in costs:* maintenance covers ≈#H.lane_km lane-km, made up of #fmt(H.through_lane_km)
    lane-km of through lanes and ≈#fmt(H.ramp_lane_km) lane-km of on/off-ramps and express–collector
    transfers. The construction estimates include the ≈20 interchanges and their bridges, and the
    rehabilitation figure comes from contracts that cover interchange structures (e.g., Leslie and
    Bayview).
  - *Included in land:* the interchanges' ramps and infields, measured with the right-of-way on the
    City's parcel map, #fmt(H.land_km2, dec: 1) km² in all (@glance-methods).
  - *Not included:* the City-owned arterial roads that feed the ramps, the time spent on ramps and
    in interchange queues, and the fuel burned there. The travel times in @travel-time are for the
    highway itself. All three would raise the 401’s cost or time per trip somewhat.
  - *Transparency:* the ramp share is our estimate (#g("D")). MTO publishes no lane-km or cost
    breakdown by interchange.
]

#figure(
  {
    let sc = 1.25pt
    charttitle([The 401’s cost per trip and the fuel taxes a rider pays], [2026 \$ per one-way trip
      for one car occupant])
    set align(left)
    v(8pt)
    grid(
      columns: (78pt, 1fr),
      row-gutter: 16pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#cname(hwy)[401, total cost]],
      [
        #barrow(
          bar(
            (
              (v: H.ry.om, fill: c-ops, name: "Operations", val: ptrip(H.ry.om)),
              (v: H.ry.rehab, fill: c-renew, name: "Renewal", val: ptrip(H.ry.rehab)),
              (
                v: H.ry.amort_hist,
                fill: c-amort,
                name: "Construction, as built",
                val: ptrip(H.ry.amort_hist),
              ),
              (
                v: H.ry.amort_repl - H.ry.amort_hist,
                fill: c-repl,
                dashed: true,
                name: "Extra to rebuild today",
                val: "+" + ptrip(H.ry.amort_repl - H.ry.amort_hist),
                tc: c-amort,
              ),
            ),
            sc,
          ),
          [#totlabel(ptrip(H.ry.total_hist), ptrip(H.ry.total_repl))],
        )
      ],

      barlabel[paid by the rider],
      [
        #barrow(
          bar(
            (
              (
                v: H.tax_ry.car_prov,
                fill: c-ont2,
                name: "Ontario gas tax",
                val: ptrip(H.tax_ry.car_prov),
                tc: c-ont.darken(45%),
              ),
              (
                v: H.tax_ry.car_fed,
                fill: c-can.lighten(60%),
                name: "Federal excise",
                val: ptrip(H.tax_ry.car_fed),
                tc: c-can.darken(45%),
              ),
            ),
            sc,
          ),
          [#endlabel[#ptrip(H.tax_ry.car_prov + H.tax_ry.car_fed) in fuel taxes]],
        )
      ],
    )
  },
  caption: [The 401’s total cost per trip against the car-specific taxes a rider pays. Renewal, not
    original construction, is the largest part of the cost. All of it is public, as there are no
    tolls.

    Sources: the Ministry of Transportation's estimates and tenders @mto-estimates-2024-25
    @mto-central-region-2023 @mto-tenders-2025-q4 and 1960s construction @globe-1967-11-17-401;
    federal and Ontario fuel taxes @ontario-budget-2025-ch1b @cra-excise-rates
    @finance-canada-excise-2026; traffic @mto-traffic-volumes, Open Government Licence – Ontario.],
) <fig-401-zoom>

*Cross-checks.* The historical construction and rehabilitation cost comes to about #cad(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e3 / H.lane_km,
) k per lane-km (2026 \$), about #fmt(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e6 / H.lane_km / D(32e3),
) times MTO's provincewide average of about \$32 k per lane-km from \$1.31 B a year in highway
amortization @mto-estimates-2024-25. That is plausible for the busiest and most structure-heavy
stretch of highway in the province. MTO's Central Region completed about \$74 k per lane-km per year
of rehabilitation in 2016–22 @auditor-general-2022-highways.

=== Who Pays, and From Which Pool of Money <h401-pay>

Fuel use is estimated at #fmt(H.car_L_per_100km, dec: 1) L/100 km of gasoline for cars at the 401's
speeds through the day (@road-fuel) and 35 L/100 km of diesel for trucks. Taxes are divided by car
occupancy to get a per-person figure, so a solo driver pays about 15% more.

#figure(
  {
    charttitle([Where a 401 rider's fuel taxes go], [2026 \$ per one-way trip])
    set text(font: "Fira Sans", size: 8pt)
    let node(body, fill) = box(fill: fill, inset: 6pt, radius: 3pt, body)
    grid(
      columns: (auto, auto, auto, auto, auto),
      column-gutter: 6pt,
      row-gutter: 8pt,
      align: horizon,
      node(
        [*401 car occupant* \ #ptrip(H.tax_ry.car_prov + H.tax_ry.car_fed) a trip in fuel taxes],
        hwy.lighten(80%),
      ),
      [→ #ptrip(H.tax_ry.car_prov) →],
      node([*Ontario CRF* \ (general revenue)], c-ont.lighten(80%)),
      [→],
      node(
        [Ontario pays #pct(H.pay_ry.prov / H.ry.total_hist) of the 401, #ptrip(H.pay_ry.prov) a trip
          \ ≈#ptrip(H.transit_2c_ry) of the #ptrip(H.tax_ry.car_prov) sets the size of the transit
          gas-tax fund],
        c-ont.lighten(88%),
      ),

      [],
      [→ #ptrip(H.tax_ry.car_fed) →],
      node([*Federal CRF* \ (general revenue)], c-can.lighten(80%)),
      [→],
      node(
        [\$0 to the 401 \ Ottawa funds transit through \ separate federal programs],
        c-can.lighten(88%),
      ),
    )
  },
  caption: [A 401 rider's car-specific taxes per trip (2024) and where they go. Neither tax is
    earmarked for roads.

    Sources: the Ontario budget @ontario-budget-2025-ch1b @ontario-budget-2025-ch3; federal excise and
    fuel charge rates @cra-excise-rates @cra-fuel-charge-rates @finance-canada-excise-2026.],
) <fig-flows>

#table(
  columns: (2.1fr, 0.75fr, 0.7fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr (cars)][\$ / trip][Grade][Where the money goes or comes
    from],
  table.cell(colspan: 5, fill: hwy.lighten(88%))[*Paid by users: car-specific taxes, which go to
  general revenue*],
  [Ontario gasoline tax, 9¢/L],
  [#fmt(H.tax_M.car_prov, dec: 1)],
  [#ptrip(H.tax_ry.car_prov)],
  [#g("C")],
  [Into the Ontario CRF. The rate was cut from 14.7¢ in July 2022, and the cut was made permanent in
    2025 @ontario-budget-2025-ch1b],
  [Federal gasoline excise, 10¢/L],
  [#fmt(H.tax_M.car_fed, dec: 1)],
  [#ptrip(H.tax_ry.car_fed)],
  [#g("C")],
  [Into the federal Consolidated Revenue Fund. Suspended from April 2026 to January 2027
    @cra-excise-rates @finance-canada-excise-2026],
  [Licence-plate renewal],
  [0],
  [\$0],
  [#g("A")],
  [Abolished for passenger vehicles in 2022. Driver's-licence fees are small and cannot be
    attributed to a road],
  [#tot[Subtotal, car-specific taxes]],
  [#tot[#fmt(H.tax_M.car_prov + H.tax_M.car_fed, dec: 1)]],
  [#tot[#ptrip(H.tax_ry.car_prov + H.tax_ry.car_fed)]],
  [],
  [],
  table.cell(colspan: 5, fill: luma(240))[*Government funding*],
  [Province of Ontario (MTO)],
  [#fmt(H.car_total_hist_M - H.other_pay_M.city)],
  [#ptrip(H.pay_ry.prov)],
  [#g("B")],
  [All of construction, rehabilitation and maintenance, and under Other MTO's overhead, the OPP's
    patrols and the public health care of the people hurt, from the Ontario CRF (income taxes, HST,
    fuel taxes, federal transfers). Ontario's highway infrastructure spending for 2024–25 is ≈\$3.4
    B provincewide @ontario-budget-2025-ch3],
  [Government of Canada],
  [0],
  [\$0],
  [#g("B")],
  [None found. The 401 is not part of the Trans-Canada Highway, so the 1950s–60s federal
    cost-sharing for that route never applied],
  [City of Toronto],
  [#fmt(H.other_pay_M.city, dec: 1)],
  [#ptrip(H.pay_ry.city)],
  [#g("C")],
  [Only Toronto Fire's calls to collisions (Other, @policing). It is a provincial highway, and the
    City pays for the local roads that feed it],
  table.cell(colspan: 5, fill: luma(245))[*Taxes not counted as road-user charges*],
  [Federal fuel charge (carbon), 2024 average 16.8¢/L],
  [#fmt(H.tax_M.car_carbon, dec: 1)],
  [#ptrip(H.tax_ry.car_carbon)],
  [#g("B")],
  [About 90% was returned to households as the Canada Carbon Rebate. Set to zero from April 1, 2025
    @cra-fuel-charge-rates],
  [HST on fuel (13%)],
  [#fmt(H.tax_M.car_hst, dec: 1)],
  [#ptrip(H.tax_ry.car_hst)],
  [#g("C")],
  [A general sales tax (5% federal GST, 8% Ontario), not car-specific. Businesses recover it],
)

== #cname(gdc)[Gardiner Expressway + Don Valley Parkway] <gdvp>

=== Usage <gdvp-usage>

#table(
  columns: (2.4fr, 1fr, 0.5fr, 2.6fr),
  align: (left, right, center, left),
  table.header[Input][Value][Grade][Basis],
  [Gardiner weekday traffic],
  [≈140,000],
  [#g("A")],
  [City of Toronto weekday average for the whole road. The City's 2015 tolling report counted
    228,000 just east of Hwy 427 and 164,000 west of Spadina, both above this average. The same
    report's traffic model puts 180,106 vehicle-km on the Gardiner in the a.m. peak hour, ≈10,000
    vehicles an hour along its 18 km. That is ≈7% of 140,000, a normal peak-hour share of a weekday,
    so the whole-road average is consistent with the point counts @toronto-about-gardiner
    @toronto-83671-road-pricing-2015],

  [DVP weekday traffic],
  [≈#fmt(calc.round(G.weekday.dvp / 1000) * 1000)],
  [#g("B")],
  [The average along its 15 km, from the 2015 count of 110,000 north of the Bloor/Bayview
    interchange @toronto-83671-road-pricing-2015 and the City's counts of its ramps, which add and
    take away traffic along the way (@bt-findings) @toronto-traffic-volumes],

  [Vehicle-km per year],
  [#fmt(G.vkm_B, dec: 2) B],
  [#g("C")],
  [Weekday traffic × length × 0.9 (our factor for lighter weekends) × 365.#if (
      UY.road_basis != "counted"
    ) [
      For #UY.year: × #fmt(UY.road_vkm_factor, dec: 3), the cordon count's 2016–2022 change in
      expressway auto trips (@usage-year)]],

  [Truck share],
  [#pct(G.truck_share)],
  [#g("C")],
  [Our estimate, lower than the 401’s. Plausible range 3–8%],

  [Average trip length],
  [#fmt(G.trip_km, dec: 1) km],
  [#g("C")],
  [Not published. Fitted to the DVP's and the 401's measured trips, as for the 401, for the 33 km
    here (@bt-findings). The DVP alone averages #fmt(RMP.trip_km, dec: 1) km, measured from the
    City's counts of its ramps. The Gardiner's were not all counted @toronto-traffic-volumes. The
    City's 2016 tolling estimates convert a toll per trip to a toll per km at 10 km a trip
    @toronto-98518-revenue-strategy-2016],

  [Car-occupant passenger-km per year],
  [#fmt(G.car_pkm_B, dec: 2) B],
  [#g("C")],
  [At #G.occupancy people per car],

  [Car occupants' share of road costs],
  [#pct(G.car_cost_share)],
  [#g("C")],
  [Allocated by passenger-car equivalents, as for the 401],
)

=== Annual Cost

#table(
  columns: (2.4fr, 0.8fr, 0.8fr, 0.5fr, 2.6fr),
  align: (left, right, right, center, left),
  table.header[Component][\$M / yr (all traffic)][\$ / trip][Grade][Basis],
  [Construction, historical],
  [#fmt(G.annual_M.amort_hist, dec: 1)],
  [#ptrip(G.ry.amort_hist)],
  [#g("B")],
  [In 2026 \$: the Gardiner, #cad(G.hist_items.at(0).real_M) M (\$103 M when completed in 1965) +
    the DVP, #cad(G.hist_items.at(1).real_M) M (\$40 M, 1966) + the 10-lane section west of the
    Humber, built by the province as the QEW (≈#cad(G.hist_items.at(2).real_M) M, estimated at the
    DVP's cost per lane-km) = #cad(G.hist_cost_M) M, over 75 years (@norm) @wiki-gardiner
    @wiki-dvp],

  [Renewal],
  [#fmt(G.annual_M.rehab)],
  [#ptrip(G.ry.rehab)],
  [#g("A")],
  [≈\$189 M a year, from the \$1,888 M for the two roads in the City's 2024–2033 capital plan. Most
    of it is the Gardiner Strategic Rehabilitation Plan, which rebuilds the elevated deck in stages
    from 2018 to 2030 (e.g., Strachan–Dufferin at \$260 M, plus \$73 M from Ontario to finish a year
    early @wiki-gardiner). Renewal should fall once that rebuild is done @toronto-243004-gas-tax
    @toronto-news-gardiner-acceleration],

  [Operations],
  [#fmt(G.annual_M.om, dec: 1)],
  [#ptrip(G.ry.om)],
  [#g("C")],
  [Gardiner maintenance of \$12 M a year (2011) in 2026 \$, plus the DVP at the urban lane-km rate
    used for the 401. Toronto Police patrols are under Other],

  [Other: overhead, police, fire and health care],
  [#fmt(G.annual_M.other, dec: 1)],
  [#ptrip(G.ry.other)],
  [#g("D")],
  [The City's overhead, #pct(G.overhead_rate) of renewal and operations (#cad(
      G.other_M.overhead,
      dec: 1,
    ) M; @cost-categories), Toronto Police patrols scaled from the 407 ETR's (#cad(
      G.other_M.police,
      dec: 1,
    ) M; @policing), #cad(G.other_M.fire, dec: 1) M of Toronto Fire's calls, and #cad(
      G.other_M.health,
      dec: 1,
    ) M of public health care for the people hurt (@collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(G.total_hist_M)]],
  [#tot[#ptrip(G.ry.total_hist)]],
  [],
  [Stress-test range #cad(G.sens.range_M_hist.at(0))–#cad(G.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(G.annual_M.amort_repl)],
  [#ptrip(G.ry.amort_repl)],
  [#g("D")],
  [≈#cad(D(8), dec: 1) B (range #cad(D(5), dec: 1)–#cad(D(12), dec: 1) B) over 75 years for 6.8 km
    of elevated expressway, the Don Valley structures and ≈20 interchanges. This partly overlaps
    renewal, which is itself rebuilding much of the elevated section],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(G.total_repl_M)]],
  [#tot[#ptrip(G.ry.total_repl)]],
  [],
  [],
)

The Gardiner–DVP costs *#cad(G.per_trip_hist, dec: 2) per car-occupant trip* and *#cad(
  G.per_pkm_hist,
  dec: 3,
) per passenger-km* on a historical basis, about #fmt(G.per_pkm_hist / H.per_pkm_hist) times the
401’s per passenger-km. Ramps, about #fmt(G.ramp_lane_km) of the #fmt(G.lane_km) lane-km (our
estimate), are included in maintenance and construction, but the City roads that feed them are not.

=== Who Pays, and From Which Pool of Money

#table(
  columns: (2.1fr, 0.75fr, 0.7fr, 0.5fr, 2.4fr),
  align: (left, right, right, center, left),
  table.header[Payer and pool][\$M / yr (cars)][\$ / trip][Grade][Where the money goes or comes
    from],
  table.cell(colspan: 5, fill: gdc.lighten(85%))[*Paid by users: car-specific taxes, which go to
  general revenue*],
  [Ontario gasoline tax, 9¢/L],
  [#fmt(G.tax_M.car_prov, dec: 1)],
  [#ptrip(G.tax_ry.car_prov)],
  [#g("C")],
  [Into the Ontario CRF, as for the 401],
  [Federal gasoline excise, 10¢/L],
  [#fmt(G.tax_M.car_fed, dec: 1)],
  [#ptrip(G.tax_ry.car_fed)],
  [#g("C")],
  [Into the federal Consolidated Revenue Fund, as for the 401. None of it returns to these roads],
  [Tolls],
  [0],
  [\$0],
  [#g("A")],
  [The City considered tolling both roads in November 2016, and Ontario rejected the request
    @wiki-gardiner. The City's 2015 study had costed flat tolls of \$1.25–\$3.25 a car
    @toronto-83671-road-pricing-2015],
  table.cell(colspan: 5, fill: c-ont.lighten(85%))[*Province of Ontario: #ptrip(G.pay_ry.prov) per
  trip*],
  [Current costs (2024)],
  [#fmt(
    G.annual_M.rehab * G.car_cost_share * G.current_split.prov
      + G.annual_M.om * G.car_cost_share * G.current_split.prov,
  )],
  [#ptrip(G.pay_ry.prov - G.hist_pay_ry.prov - G.other_pay_ry.prov)],
  [#g("A")],
  [Under the 2023 New Deal, Ontario paid the City \$204.4 M in 2024 (\$154.3 M in 2025) for the
    roads' operating and capital costs, from the Ontario CRF. Up to \$353 M more is promised for
    2026–27 @toronto-288630-gardiner-dvp-transfer-2026],
  [Original construction],
  [#fmt(G.hist_pay_ry.prov * G.rider_years_k / 1000, dec: 1)],
  [#ptrip(G.hist_pay_ry.prov)],
  [#g("D")],
  [Metro Toronto built both roads with provincial highway funds (the Gardiner was also Highway 2
    until 1998). The 50% share is our estimate. The province also paid for all of the section west
    of the Humber, built as the QEW @wiki-gardiner],
  [Overhead and health care (Other)],
  [#fmt(G.other_pay_M.prov, dec: 1)],
  [#ptrip(G.other_pay_ry.prov)],
  [#g("D")],
  [Its share of the overhead, as of the current costs, and the public health care of the people hurt
    (@cost-categories, @collisions)],
  table.cell(colspan: 5, fill: c-city.lighten(85%))[*City of Toronto: #ptrip(G.pay_ry.city) per
  trip*],
  [Current costs (2024)],
  [#fmt(
    (G.pay_ry.city - G.hist_pay_ry.city - G.other_pay_ry.city) * G.rider_years_k / 1000,
    dec: 1,
  )],
  [#ptrip(G.pay_ry.city - G.hist_pay_ry.city - G.other_pay_ry.city)],
  [#g("B")],
  [Property tax, for whatever the provincial transfer did not cover],
  [Original construction],
  [#fmt(G.hist_pay_ry.city * G.rider_years_k / 1000, dec: 1)],
  [#ptrip(G.hist_pay_ry.city)],
  [#g("D")],
  [Metro Toronto property tax and debentures (50%, our estimate)],
  [Policing, fire and overhead (Other)],
  [#fmt(G.other_pay_M.city, dec: 1)],
  [#ptrip(G.other_pay_ry.city)],
  [#g("D")],
  [Toronto Police patrols, Toronto Fire's calls and its share of the overhead (@policing,
    @cost-categories)],
  table.cell(colspan: 5, fill: c-can.lighten(85%))[*Government of Canada: \$0*],
  [All costs], [0], [\$0], [#g("B")], [None found],
)

#callout(color: gdc)[What the Upload Changes][
  The _upload_ is the Province's takeover of the Gardiner and the DVP from the City, due in fall
  2027 @toronto-288630-gardiner-dvp-transfer-2026.
  - *Before 2024:* the City paid for both roads from property tax. In 2015 it estimated their
    30-year cost at \$4.0 B, which a toll of 10¢/km for cars and 20¢/km for trucks (2015 dollars)
    would have covered in full @toronto-83671-road-pricing-2015. That toll is about #ptrip(
      G.toll_break_even_ry,
    ) per trip at today's prices, roughly #fmt(
      G.toll_break_even_ry / (G.tax_ry.car_prov + G.tax_ry.car_fed),
    ) times what drivers now pay in fuel taxes.
  - *2024–2027:* the roads are still City-owned, but Ontario is paying almost all the costs.
  - *From fall 2027:* Ontario will own both roads and pay for them from its general revenue, like
    the 401. The City has reallocated the roughly \$1.9 B it no longer has to spend, including \$500
    M for TTC base-system improvements @toronto-247388-upload-reallocation @ctv-upload-fall-2027.
  - *Transparency:* the City published the capital plan, the rehabilitation contracts, and the
    tolling study, so this corridor's costs are better documented than the 401’s. It is not yet
    known whether MTO will keep reporting them at that level after the upload.
]

== GTA Transportation Money <gta-data>

The money in @fig-gta-flows is a typical year of the last ten. Each input below is found for every year
from 2015 to 2024 (fiscal years 2015–16 to 2024–25 for the Province and Metrolinx), brought to 2024
prices with the construction price index (@norm), and its median taken. The streams are then built
from these medians, so a total is the sum of its parts' medians rather than the median of the totals.
A single year would mislead: municipalities record capital when an asset is finished, so Toronto's
transit spending jumps in 2017 when the Spadina subway extension opened, and Metrolinx's capital
spending has grown each year with its projects.

The municipal figures come from the Financial Information Returns that municipalities file with the
Province (schedules 40, 51, 12, and 10) @fir-2015-2024. They are operating spending (expenses less
amortization) plus new capital assets, for roads and transit, less user fees and grants from other
municipalities, and split by the grants received from Ontario and Canada. The GTA is the City of
Toronto and the regions of Durham, Halton, Peel, and York with their lower-tier municipalities.
Toronto puts all of its Canada Community-Building Fund money into the TTC. Elsewhere, half is assumed
to go to roads (#g("D")).
- *Metrolinx* #g("A"): #bn(GF.parts.metrolinx_total) a year in 2026 \$ from the Province in operating
  subsidy and capital contributions, including its grants for land, from Metrolinx's audited
  statements @metrolinx-annual-reports @metrolinx-fs-2024-25. The share spent in the GTA,
  #pct(GF.parts.mx_gta_share), is our estimate (#g("D")), since the Hamilton LRT and the outer ends of
  GO lines are outside it.
- *Provincial highways* #g("A"): #bn(GF.parts.highways_total) a year in 2026 \$, capital from the
  budgets' infrastructure tables @ontario-budgets and operations and maintenance from the Public
  Accounts @ontario-public-accounts. The GTA's share, #pct(GF.parts.hwy_gta_share), is our estimate
  (#g("D")). MTO's Central Region, which takes in the GTA and more, has 14% of provincial highway
  lane-km @auditor-general-2022-highways, but the GTA has much of the expansion and the costliest
  maintenance, and no public source splits MTO's spending by region.
- *Federal money passing through the Province* #g("D"): Ontario received #bn(
    GF.parts.fed_infra_to_ontario,
  ) a year in 2026 \$ from federal infrastructure programs, across all sectors
  @ontario-public-accounts. Transit is taken as 70% of this, its share of Ontario's Investing in
  Canada allocation. After what reached municipalities, #mn(
    GF.parts.fed_via_ontario_to_metrolinx,
  ) is counted as Canada's share of Metrolinx's capital.
- *The corridors*: 2024 operations and renewal from this report's model (@line1, @line2, @h401,
  @gdvp), less 2024 fares and the TTC's own revenue.
- *People* #g("A"): the 2021 Census @statcan-census-2021. Corridor users are each pair's one-way
  trips on an average weekday at #usage-adj usage (@usage-year) ÷ 2. A trip that uses both subway
  lines, or both expressways, is counted once (@journeys). Money per trip divides by each corridor's
  rider-years.

== Quantifying Error <backtest>

The estimates are checked in three ways. Every input carries a transparency grade (@grades). Each
estimating rule is _back-tested_ against cases where the answer is published, and the tested errors
are run through the model together to give likely ranges. Finally, _stress tests_ push the key
assumptions to the ends of their plausible ranges.

=== Back-Testing the Estimating Rules <bt-rules>

Most numbers graded #g("B"), #g("C") or #g("D") come from an estimating rule (e.g., splitting a
systemwide cost by vehicle-km, assuming 1.15 people per car, pricing a road per lane-km). Each rule
is tested by running it on cases where the answer is published and comparing the two. The cases come
from Toronto and the rest of Canada where possible. Where neither has a published answer, the cases
come from 2024 data from US transit agencies @ntd-2024 and US highways @fhwa-vm1-2024, German,
Austrian, and Swiss motorway accounts, and a world sample of cost overruns on 258 projects
@flyvbjerg-2013-policy-planning.

#block(breakable: false, callout([How to Read the Tests], color: luma(70))[
  Each test case gives a ratio of the rule's prediction to the published value. A ratio of 1 is a
  perfect hit, 2 means the rule would have doubled the true value and 0.5 means it would have halved
  it. A test's _typical miss_ is the root-mean-square of the log-ratios (σ). It works like a
  percentage error, so ±25% means the rule usually lands within about a quarter of the true value.
  The tests are then pooled by grade, and each grade's typical miss is the root-mean-square over its
  tests, each weighted equally. Inputs with a test of their own use that test's miss, and the others
  use their grade's.
])

#let lnr(r) = calc.ln(r)
#let xpos(r, lo, hi, W) = (
  (calc.ln(calc.max(lo, calc.min(hi, r))) - calc.ln(lo)) / (calc.ln(hi) - calc.ln(lo)) * W
)
#let miss(s) = if s < 0.405 { "±" + fmt((calc.exp(s) - 1) * 100) + "%" } else {
  "×/÷ " + fmt(calc.exp(s), dec: 1)
}
#let where-fill = (toronto: rgb("#202020"), canada: rgb("#6b6b6b"), other: white)
#let dot(c) = circle(radius: 2.3pt, fill: where-fill.at(c.where), stroke: 0.7pt + rgb("#202020"))

#figure(
  {
    let W = 205pt
    let lo = 0.125
    let hi = 8.0
    charttitle([Estimating rules tested against published values], [Each dot is one case: the rule's
      prediction ÷ the published value (log scale) · shaded band = the test's typical miss])
    set align(left)
    set text(font: "Fira Sans", size: 7pt)
    let ticks = (
      (0.125, "÷8"),
      (0.25, "÷4"),
      (0.5, "÷2"),
      (1, "right"),
      (2, "×2"),
      (4, "×4"),
      (8, "×8"),
    )
    let axis = box(width: W, height: 10pt, {
      for (r, t) in ticks {
        place(left + bottom, dx: xpos(r, lo, hi, W) - 10pt, box(width: 20pt, align(center, text(
          6.5pt,
          fill: luma(80),
          t,
        ))))
      }
    })
    let plotrow(cases, s, gr) = box(width: W, height: 11pt, {
      // band
      let a = xpos(calc.exp(-s), lo, hi, W)
      let b = xpos(calc.exp(s), lo, hi, W)
      place(left + horizon, dx: a, rect(
        width: b - a,
        height: 9pt,
        fill: grade-colors.at(gr).lighten(78%),
        stroke: none,
      ))
      for (r, _) in ticks {
        place(left + top, dx: xpos(r, lo, hi, W), line(length: 11pt, angle: 90deg, stroke: (
          paint: luma(if r == 1 { 60 } else { 200 }),
          thickness: if r == 1 { 0.7pt } else { 0.3pt },
        )))
      }
      for c in cases { place(left + horizon, dx: xpos(c.ratio, lo, hi, W) - 2.3pt, dot(c)) }
    })
    let rows = ()
    for gr in ("A", "B", "C", "D") {
      for t in BT.tests.filter(t => t.grade == gr) {
        rows.push((
          [#g(gr) #h(2pt) #t.title#if t.key == "overrun" [ #super[†]]],
          plotrow(t.cases, t.sigma, gr),
          text(weight: "semibold", miss(t.sigma)),
        ))
      }
    }
    grid(
      columns: (148pt, W, 40pt),
      row-gutter: 3.2pt,
      column-gutter: 5pt,
      align: (right + horizon, left + horizon, left + horizon),
      [], axis, text(6.5pt, fill: luma(80))[typical miss],
      ..rows.flatten(),
      [], axis, [],
    )
    v(4pt)
    align(center)[
      #box(baseline: 1pt, circle(radius: 2.3pt, fill: where-fill.toronto, stroke: 0.7pt + black))
      Toronto #h(8pt) #box(baseline: 1pt, circle(
        radius: 2.3pt,
        fill: where-fill.canada,
        stroke: 0.7pt + black,
      )) elsewhere in Canada #h(8pt) #box(baseline: 1pt, circle(
        radius: 2.3pt,
        fill: white,
        stroke: 0.7pt + black,
      )) other countries (mostly US) #h(8pt) † forecasting test, not pooled
    ]
  },
  caption: [Back-tests of every estimating rule that could be tested (#BT.tests.map(t => t.n).sum()
    cases). Dots left of "right" are underestimates and dots to the right are overestimates. Points
    beyond ÷8 or ×8 are drawn at the edge. See @bt-cases for the cases.

    Sources: each case's published outcome (@bt-cases), including the US National Transit Database
    @ntd-2024, US highway statistics @fhwa-vm1-2024, and the TTC's capital spending
    @ttc-2024-yearend-254429.],
) <fig-backtest>

#figure(
  {
    let W = 230pt
    let lo = 0.125
    let hi = 8.0
    charttitle([Likely range by grade, from the tests], [80% range around an estimate of that grade
      (×/÷ e#super[1.28 σ]), log scale])
    set align(left)
    set text(font: "Fira Sans", size: 7.5pt)
    let ticks = (
      (0.125, "÷8"),
      (0.25, "÷4"),
      (0.5, "÷2"),
      (1, "estimate"),
      (2, "×2"),
      (4, "×4"),
      (8, "×8"),
    )
    grid(
      columns: (120pt, W, 92pt),
      row-gutter: 6pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      [],
      box(width: W, height: 9pt, {
        for (r, t) in ticks {
          place(left + bottom, dx: xpos(r, lo, hi, W) - 14pt, box(width: 28pt, align(center, text(
            6.5pt,
            fill: luma(80),
            t,
          ))))
        }
      }),
      [],
      ..("A", "B", "C", "D")
        .map(gr => {
          let s = BT.pool.at(gr)
          let f = calc.exp(1.28 * s)
          (
            [#g(gr) #h(2pt) #grade-names.at(gr)],
            box(width: W, height: 14pt, {
              for (r, _) in ticks {
                place(left + top, dx: xpos(r, lo, hi, W), line(length: 14pt, angle: 90deg, stroke: (
                  paint: luma(if r == 1 { 60 } else { 205 }),
                  thickness: if r == 1 { 0.8pt } else { 0.3pt },
                )))
              }
              let a = xpos(1 / f, lo, hi, W)
              let b = xpos(f, lo, hi, W)
              place(left + horizon, dx: a, rect(
                width: b - a,
                height: 10pt,
                fill: grade-colors.at(gr),
                radius: 2pt,
              ))
            }),
            [typical miss *#miss(s)* \ 80% range ÷#fmt(f, dec: 1) to ×#fmt(f, dec: 1)],
          )
        })
        .flatten(),
    )
  },
  caption: [Pooled typical miss for each transparency grade. #g("A") items have a floor of ±10% and
    are tested against budget execution. The TTC spent #fmt(
      1 / BT.tests.find(t => t.key == "budget").bias * 100,
    )% of its 2023 base capital budget. The pooled #g("C") value is pulled up by one very poor rule,
    road upkeep per lane-km. Without it, #g("C") rules miss by #miss(BT.pool_c_ex_om).

    Sources: the back-tests in @fig-backtest (@bt-cases).],
) <fig-grade-bars>

=== What the Tests Show

// Each test's bias, as found. REVIEW on re-run: each test's BT.tests bias is still on the stated side (above 1.05 =
// too high, below 0.95 = too low, otherwise no clear bias). Mode share (1.052) and road times (1.058) were close to
// the 1.05 line, and trip length (0.926) to the 0.95 line, as of this writing.
#let too-high(k) = [too high by a factor of #fmt(tk(k).bias, dec: 2)]
#let too-low(k) = [too low by a factor of #fmt(1 / tk(k).bias, dec: 2)]
#let bias-text = (
  mode_share: too-high("mode_share"),
  fare_split: too-low("fare_split"),
  kwh: too-low("kwh"),
  trip_len: too-low("trip_len"),
  trip_len_road: [no clear bias],
  road_time: too-high("road_time"),
  occupancy: [no clear bias],
  trucks: too-low("trucks"),
  weekday: [no clear bias],
  fuel: [no clear bias],
  om_rule: too-low("om_rule"),
  fleet: too-high("fleet"),
  hist_road: [no clear bias],
  repl_road: too-low("repl_road"),
  repl_sub: too-high("repl_sub"),
  overrun: too-low("overrun"),
  budget: too-high("budget"),
)

#table(
  columns: (0.35fr, 1.5fr, 2.3fr, 0.75fr, 1.35fr, 1.5fr),
  align: (center, left, left, center, left, left),
  table.header[Grade][Test][Rule tested][Typical miss][The rule was…][Used for],
  ..BT
    .tests
    .map(t => (
      g(t.grade),
      [#t.title (#t.n)],
      [#t.method],
      [*#miss(t.sigma)*],
      bias-text.at(t.key),
      [#t.used_for],
    ))
    .flatten(),
)

*Rules that test well.* Car occupancy (#miss(tk("occupancy").sigma)), the weekday-to-average-day
traffic factor (#miss(tk("weekday").sigma)) and fuel use (#miss(tk("fuel").sigma)) are close to
measured values in Toronto and the US. Splitting an agency's operating cost between subway and bus
by vehicle-km, the rule behind the 36% subway share, misses by #miss(tk("mode_share").sigma) across
eight US agencies. This is wider than the ±4 points used in the stress test (@stress), so the subway
lines' uncertainty ranges include it. Splitting fares by boardings misses by #miss(
  tk("fare_split").sigma,
), mainly where rail fares are higher than bus fares, which is not the case with the TTC's flat
fare.

*Road travel times are a weak check.* They are tested only on the Gardiner, against Geotab's 2024
times @geotab-gardiner-follow-up, so the miss mixes measurement error with eight years of change.
The Gardiner was slower in 2024 at midday and faster in the p.m. peak. The 401's times come from a
different source, MTO's GPS sample, so the borrowed test is an even weaker check for them.

*Rules that test badly sit mostly in the road estimates.* Pricing road operations and maintenance
per lane-km from MTO's provincewide average misses by #miss(tk("om_rule").sigma). The City's own
figures are about #fmt(1 / tk("om_rule").cases.at(0).ratio) times the rule's value for the elevated
Gardiner but only about #pct(1 / tk("om_rule").cases.at(1).ratio) of it for the DVP. Inferring a
road's unpublished construction cost from other 1950s–60s Toronto expressways misses by #miss(
  tk("hist_road").sigma,
). The elevated Gardiner cost about 9 times as much per lane-km as the 1956 bypass. The 401's
widening is therefore taken from the costs the Department of Highways reported at the time (@h401).
Replacement costs scatter by #miss(tk("repl_sub").sigma) for subways and #miss(
  tk("repl_road").sigma,
) for roads around comparable projects.

*Forecasts drift upward.* Toronto's recent rail projects grew #(
  tk("overrun").cases.map(c => c.note.split(" ").at(0)).join(", ")
) beyond construction-price inflation between early estimate and later figure. The world sample of
258 projects shows the same, with rail up #BT.flyvbjerg.rail.at(0)% on average and roads up
#BT.flyvbjerg.roads.at(0)% @flyvbjerg-2013-policy-planning. For the subway replacement cost, this
and the replacement-cost test pull in opposite directions. The cost is priced at today's estimates
for the costliest current projects, so it sits above most comparables, at about #fmt(
  tk("repl_sub").bias,
  dec: 1,
) times on average (see the table above). Yet today's estimates tend to rise before a project is
finished. Since it is unclear which effect is larger, the replacement costs carry a wide range
(@bt-totals) and are not adjusted either way.

=== What the Tests Suggest About the Central Values <bt-findings>

#let RT = RMP.road_trip
#let rcase(k) = RT.cases.at(k)

The first two findings are applied to the figures in this report. The others are not, and show which
way the evidence leans.

- *Road trips are shorter than the 407's suggest, and are now set from Toronto's own counts.*
  Earlier versions of this report took the expressways' trips from the 407's, which average #fmt(
    BT.xcheck.trip_407,
    dec: 1,
  ) km @etr407-2024-results and would drive about #fmt(BT.xcheck.h401_window, dec: 1) km inside the
  401's 27 km. Two Toronto expressways have had their trips measured from counts of their ramps. The
  City's counts of almost every DVP ramp (#RMP.n_counted counted, #RMP.n_imputed imputed, 2005–2019)
  give #fmt(RMP.trip_km, dec: 1) km on its #RMP.length_km km (80% range #fmt(RMP.p10, dec: 1)–#fmt(
    RMP.p90,
    dec: 1,
  )) @toronto-traffic-volumes. MTO's loop counts on the 401 from Highway 427 to Morningside Avenue
  gave 9.7–9.9 km on its 35 km, eastbound on a 1992 weekday morning @hellinga-1998-401-od. The 407's
  trips would give #fmt(rcase("dvp").rule_407_km, dec: 1) and #fmt(
    rcase("h401_1992").rule_407_km,
    dec: 1,
  ) km, about a third too long on both roads.

  Trips averaging about #fmt(RT.mean_km, dec: 1) km on a long road fit both measured cases, and each
  case predicts the other within about #pct(calc.max(..RT
    .cases
    .values()
    .map(c => calc.abs(
      c.predicted_km / c.trip_km - 1,
    )))) (@bt-cases). Such trips drive #fmt(H.trip_km, dec: 1) km inside the 401's 27 km and #fmt(
    G.trip_km,
    dec: 1,
  ) km inside the Gardiner–DVP's 33 km, against #fmt(BT.xcheck.h401_window, dec: 1) and #fmt(
    BT.xcheck.gdvp_window,
    dec: 1,
  ) km from the 407's. The error used for road trips is at least ±10%, since there are only two
  cases and the 401's covers one morning in one direction. The DVP's measured range lies mostly
  above #fmt(RMP.trip_km, dec: 1) km because the only other count of its own traffic, from 1997, is
  higher than the City's 2015 figure used here.
- *The subway's electricity comes from the City's emissions inventory.* The City's 2023 inventory
  puts the electricity that moves TTC subway trains and streetcars at #fmt(
    d.subway_kwh.ttc_rail_t_2023 / 1000,
  ) kt CO#sub[2]e @toronto-sbei-2023, about #fmt(d.subway_kwh.traction_gwh_2023) GWh at Ontario's
  2023 grid average of #d.subway_kwh.grid_2023 g/kWh @taf-ontario-emissions-factors-2025. Taking out
  the streetcars, at the #fmt(d.subway_kwh.streetcar_kwh_km.at(1), dec: 1)–#fmt(
    d.subway_kwh.streetcar_kwh_km.at(2),
    dec: 1,
  ) kWh per car-km of US streetcar and light-rail systems @ntd-2024, and the Scarborough RT leaves
  about #fmt(d.subway_kwh.per_car_km, dec: 1) kWh per subway car-km (#fmt(
    d.subway_kwh.range.at(0),
    dec: 1,
  )–#fmt(d.subway_kwh.range.at(1), dec: 1)). US heavy-rail systems use #fmt(
    calc.min(..tk("kwh").cases.map(c => c.act)),
    dec: 1,
  )–#fmt(calc.max(..tk("kwh").cases.map(c => c.act)), dec: 1) kWh per car-km @ntd-2024, so Toronto's
  subway is at the efficient end. The TTC's own 2022 figure for all of its electricity, 12,500 t
  @ttc-ghg-inventory, is below the City's figure for subway and streetcar traction alone that year,
  so it must use a lower grid factor and is not used.
- *The subway's share of TTC operating cost may be slightly high.* The vehicle-km rule overstated
  the subway's share by about #fmt((BT.hints.subway_share_bias - 1) * 100)% on average in US
  agencies, which would put the TTC's share near #pct(BT.hints.subway_share_if_corrected) rather
  than 36%.
- *Line 1's train cost may be somewhat low.* The trains are priced from the Toronto Rocket contracts
  (@l1-cost) rather than the 2010 funding announcement, which gives about #fmt(
    BT.hints.fleet_bias,
    dec: 1,
  ) times the contract values. The contracts leave out the TTC's own project costs.
- *Car occupancy has fallen since 2016.* It was 1.08–1.09 on GTHA expressways in 2022, down from
  1.15–1.16 in 2016 @dmg-cordon-2022-trends. #if UY.road_basis == "counted" [The usage figures are
    pre-pandemic (@usage-year), so 1.15 is kept. At 2022's rate every road figure per trip would be
    about 6% higher.] else [This version, for #UY.year, uses 2022's rate of 1.085 (@usage-year).]
- *Subway trips are shorter than on US subways.* On single-line US subways the average trip is about
  #pct(BT.hints.trip_ratio_us) of the line's length @ntd-2024, which would give Line 1 about #fmt(
    BT.hints.trip_implied.l1,
  ) km and Line 2 about #fmt(BT.hints.trip_implied.l2) km. Toronto's cordon counts give #fmt(
    L1.trip_km,
    dec: 1,
  ) and #fmt(L.trip_km, dec: 1) km (@hourly), from two estimates that differ by up to a tenth. The
  TTC's count into St George suggests some longer trips on Line 2 than either finds. Trip length
  changes only the per-passenger-km and CO#sub[2]-per-km figures, not the cost per trip.
- *DVP maintenance makes little difference.* The City's 2015 tolling study put it at about \$#fmt(
    BT.hints.dvp_om_city_2024,
    dec: 1,
  ) M a year in 2026 dollars, against the rule's \$#fmt(BT.hints.dvp_om_rule_M, dec: 1) M
  @toronto-83671-road-pricing-2015. The City figure probably leaves out winter work, and either way
  the difference is under #ptrip((BT.hints.dvp_om_rule_M - BT.hints.dvp_om_city_2024) * 1e6 * G.k)
  per trip.

=== Uncertainty Ranges for the Totals <bt-totals>

Running every input's tested error through the model at once gives a likely range for every total.
This is done with a _Monte Carlo simulation_ of #fmt(BT.N) runs, in which each input is drawn
independently from a log-normal error centred on its estimate.

@fig-mc also shows each subway line's _net public cost_, the part of its total left for government
to pay once the fares its riders pay and its share of the TTC's other revenue (e.g., advertising,
rents) are taken off. The expressways charge no tolls, so their net public cost is their total.
Drivers' fuel taxes are not taken off, since they go into general revenue rather than back into the
expressways. The net public cost differs from the indirect cost (taxes) in @fig-trip-funding only in
parking. The indirect cost also includes what the TTC's commuter lots and the City's Green P spaces
cost beyond their fees.

#let mcrow(lab, c, x, lo, hi, W) = (
  barlabel[#cname(c)[#lab]],
  box(width: W, height: 13pt, {
    let a5 = xpos(x.p05, lo, hi, W)
    let b5 = xpos(x.p95, lo, hi, W)
    let a = xpos(x.p10, lo, hi, W)
    let b = xpos(x.p90, lo, hi, W)
    place(left + horizon, dx: a5, line(length: b5 - a5, stroke: 0.8pt + c.lighten(30%)))
    place(left + horizon, dx: a, rect(
      width: b - a,
      height: 8pt,
      fill: c.lighten(55%),
      stroke: 0.5pt + c,
      radius: 1.5pt,
    ))
    place(left + horizon, dx: xpos(x.central, lo, hi, W) - 2.6pt, circle(
      radius: 2.6pt,
      fill: c,
      stroke: 0.6pt + white,
    ))
  }),
  text(font: "Fira Sans", size: 7pt)[*#ptrip(x.central)* (#ptrip(x.p10)–#ptrip(x.p90))],
)
#figure(
  {
    let W = 215pt
    let lo = 30.0
    let hi = 10000.0
    charttitle([Total cost per trip with back-tested ranges], [2026 \$ per one-way trip, log scale ·
      dot = estimate · box = 80% range · line = 90% range])
    set align(left)
    set text(font: "Fira Sans", size: 7pt)
    // (the rows are rider-year amounts; the axis is marked in dollars a trip)
    let ticks = (0.1, 0.3, 1, 3, 10)
    let axis(top) = box(width: W, height: 9pt, {
      for t in ticks {
        place(left + bottom, dx: xpos(t * RY, lo, hi, W) - 16pt, box(width: 32pt, align(
          center,
          text(
            6.5pt,
            fill: luma(80),
            cad(t, dec: if t < 1 { 2 } else { 0 }),
          ),
        )))
      }
    })
    grid(
      columns: (112pt, W, 100pt),
      row-gutter: 4pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      [], axis(true), [],
      ..mcrow([Line 1, as built], l1c, MC.l1.hist, lo, hi, W),
      ..mcrow([Line 1, rebuild today], l1c, MC.l1.repl, lo, hi, W),
      ..mcrow([Line 1, net public, as built], l1c, MC.l1.net_hist, lo, hi, W),
      ..mcrow([Line 2, as built], ttc, MC.l2.hist, lo, hi, W),
      ..mcrow([Line 2, rebuild today], ttc, MC.l2.repl, lo, hi, W),
      ..mcrow([Line 2, net public, as built], ttc, MC.l2.net_hist, lo, hi, W),
      ..mcrow([401, as built], hwy, MC.h401.hist, lo, hi, W),
      ..mcrow([401, rebuild today], hwy, MC.h401.repl, lo, hi, W),
      ..mcrow([Gardiner–DVP, as built], gdc, MC.gdvp.hist, lo, hi, W),
      ..mcrow([Gardiner–DVP, rebuild today], gdc, MC.gdvp.repl, lo, hi, W),
      [], axis(false), [],
    )
  },
  caption: [Likely range of each corridor's total cost per trip. The roads' net public cost equals
    their total, so it is not shown separately. The ranges are lopsided upward because errors
    multiply. A rule that can miss by a factor of 3 adds more when it is too low than it removes
    when it is too high. This is also why the 401's median (#ptrip(MC.h401.hist.p50)) is above its
    estimate (#ptrip(MC.h401.hist.central)).

    Sources: the cost estimates in @fig-trip-funding and @fig-trip-funding-road and the back-tests in
    @fig-backtest.],
) <fig-mc>

*Counted figures are narrow and figures that need a trip length are wide.* The same input errors
give the uncertainty ranges in @fig-glance. The subways count boardings, so their trips are tight
(Line 1 #fmt(MC.usage.l1.trips_M.p10)–#fmt(MC.usage.l1.trips_M.p90) M), but their passenger-km need
a trip length. The roads are the other way around. Traffic counts times occupancy give their
passenger-km directly (401 #fmt(MC.usage.h401.pkm_B.p10, dec: 2)–#fmt(
  MC.usage.h401.pkm_B.p90,
  dec: 2,
) B), and their car CO#sub[2] needs only fuel use on top (#sig(MC.usage.h401.co2_t.p10)–#sig(
  MC.usage.h401.co2_t.p90,
) t). Their trips are passenger-km divided by the average trip, which no count or speed reading
gives, since a reading at a point says how many vehicles pass, not how far each one goes. Ramp
counts do give trip length, and with the two Toronto expressways measured that way (@bt-findings)
the 401's #fmt(H.car_trips_M) M trips range from #fmt(MC.usage.h401.trips_M.p10) to #fmt(
  MC.usage.h401.trips_M.p90,
) M. Anything per trip inherits that range.

*Line 2 costs more per trip than the 401, but the multiple is uncertain.* Line 2 costs more per trip
than the 401 in #fmt(MC.p_l2_gt_h401_hist * 100, dec: 1)% of runs. The 80% range of the ratio is
#fmt(MC.ratios.l2_h401_hist.p10) to #fmt(MC.ratios.l2_h401_hist.p90) times, around an estimate of
#fmt(MC.ratios.l2_h401_hist.central) times. Counting only public money, it is #fmt(
  MC.ratios.l2_h401_net.p10,
) to #fmt(MC.ratios.l2_h401_net.p90) times (#fmt(MC.ratios.l2_h401_net.central) times). The
Gardiner–DVP costs more per trip than the 401 in #fmt(MC.p_gdvp_gt_h401_hist * 100)% of runs. So
"the subway costs #fmt(MC.ratios.l2_h401_hist.central) times the 401" should be read as "roughly
#fmt(
  MC.ratios.l2_h401_hist.p10,
) to #fmt(calc.round(MC.ratios.l2_h401_hist.p90 / 5) * 5) times".

*The check has limits.* The tests compare the rules with similar cases, not with the item being
estimated, and most tests have only a handful of cases, one of them only one. Errors are assumed to
be independent, including where one rule is used for two corridors (such as car occupancy or the
subways' trip length), so the ranges for the subways together and the expressways together are
narrower than they should be. The simulation does not correct the central estimates for the biases
listed above (@bt-findings), and it cannot test the costs left out of every corridor (@excluded).

=== How the Uncertainty Ranges Are Built <whiskers>

The uncertainty ranges (whiskers) in @fig-glance, @fig-cost, and @fig-trip-time are built as follows.

/ Trips, distance, CO#sub[2], and costs: 80% ranges from simulations that give every input its
  back-tested error (@bt-totals). Trips per day take the range of the trips per year, as a share of
  their value.
/ Parking: A driver's parking space is drawn from what its cost is built from: where drivers park,
  what each type of space costs, the share of that cost drivers pay, and the share of spaces that
  are the City's (@parking), each with the error of its grade. The shares are drawn so that they
  stay between 0 and 100%.
/ Land: The measurement's own range (@glance-methods).
/ Travel times: Road times use the one travel-time test, 2016 Bluetooth times against Geotab's 2024
  Gardiner times @geotab-gardiner-follow-up, applied to both roads (@bt-cases). Subway times run
  from the schedule to the schedule plus the average unplanned delay per trip in the TTC's 2019
  delay log @toronto-ttc-subway-delay.
/ Peak trips per hour: Both directions are added. The range covers the highest point under the other
  hourly patterns (@hourly). For the subways, the TTS's subway trips by starting hour replace the
  cordon counts, and Line 2's counts at the Don and at Bathurst are also each taken alone. For the
  401, the flow model is run from either end alone. For the Gardiner–DVP, the 401’s pattern at
  Milton replaces its own.
/ Maximum capacity (tables): Both directions are added. For the subways it is two tracks, each at
  the line's capacity. Line 2's range runs from what its 2024 trains carry at Line 1's load per
  train to its published figure, and Line 1's scheduled figure has no range. For the roads it is
  twice what the busier direction passes at its peak, when it is queued, and the range covers that
  peak under the other hourly patterns above. The Gardiner's three-lane bottleneck at Spadina runs
  #pct(HR.gspa.peak_share_of_capacity) full at its peak (@road-capacity).

The subway CO#sub[2] figures are ranges because the City's inventory gives the electricity of
subways and streetcars together, so the streetcars' share has to be estimated (@bt-findings), and no
one reports energy use per line. Collision casualties and the health care they need are estimated in
@collisions.

=== Stress Tests <stress>

The stress tests move one assumption at a time across its plausible range, then push them all one
way together.

#let ptpm(lo, hi) = "−" + ptrip(calc.abs(lo)) + " / +" + ptrip(hi) // a range of a rider-year amount, per trip
#table(
  columns: (2fr, 1.2fr, 2.4fr),
  align: (left, center, left),
  table.header[Assumption][Central (range)][Effect on the cost per trip],
  [Subway share of TTC conventional operating cost],
  [36% (32–40%)],
  [±#ptrip(L1.sens.subway_share_ry) for Line 1; ±#ptrip(L.sens.subway_share_ry) for Line 2],

  [Each line's share of subway operating cost],
  [L1 56%, L2 37% (±4 points)],
  [±#ptrip(L1.sens.line_share_ry) for Line 1; ±#ptrip(L.sens.line_share_ry) for Line 2],

  [Subway renewal],
  [L1 \$#fmt(L1.annual_M.renewal) M, L2 \$#fmt(L.annual_M.renewal) M (−25% / +22%)],
  [#ptpm(L1.sens.renewal_lo, L1.sens.renewal_hi) for Line 1; #ptpm(
      L.sens.renewal_lo,
      L.sens.renewal_hi,
    ) for Line 2],

  [Subway replacement cost],
  [L1 #cad(D(44), dec: 1) B, L2 #cad(D(30), dec: 1) B (±⅓)],
  [±#ptrip(L1.sens.repl) for Line 1; ±#ptrip(L.sens.repl) for Line 2 (replacement basis)],

  [401 original construction],
  [\$#fmt(H.hist_cost_M / 1000, dec: 2) B (#fmt(S.h_orig_cost_M.at(0) / 1000, dec: 2)–#fmt(
      S.h_orig_cost_M.at(1) / 1000,
      dec: 2,
    )). The top adds later interchange rebuilds, at the \$#fmt(D(2.0), dec: 1) B once assumed],
  [#ptpm(S.h_orig_lo, S.h_orig_hi) for the 401],

  [401 replacement cost],
  [#cad(D(9), dec: 1) B (#fmt(D(5), dec: 1)–#fmt(D(15), dec: 1))],
  [#ptpm(S.h_repl_lo, S.h_repl_hi) for the 401 (replacement basis)],

  [401 rehabilitation and maintenance],
  [\$#fmt(H.annual_M.rehab + H.annual_M.om) M (#fmt(D(53))–#fmt(D(130)))],
  [#ptpm(S.h_rehab_om_lo, S.h_rehab_om_hi) for the 401],

  [401 average trip on the segment],
  [#fmt(H.trip_km, dec: 1) km (#fmt(S.trip_stress_km.h401.at(0), dec: 1)–#fmt(
      S.trip_stress_km.h401.at(1),
      dec: 1,
    )). The top is what the 407's trips would give (@bt-findings)],
  [Scales with distance, #ptrip(S.h_trip.at(0))–#ptrip(S.h_trip.at(1))],

  [Car occupancy and traffic volume],
  [#(H.occupancy) and #fmt(calc.round(400 * UY.road_vkm_factor))k/day],
  [About ±10% each for the 401, on both costs and taxes],

  [Gardiner–DVP renewal],
  [\$#fmt(G.annual_M.rehab) M (−40% / +20%)],
  [#ptpm(G.sens.renewal_lo, G.sens.renewal_hi) for the Gardiner–DVP. The low end is what renewal
    might settle to after the Gardiner rebuild],

  [Gardiner–DVP operations and maintenance],
  [\$#fmt(G.annual_M.om) M (−40% / +60%)],
  [#ptpm(G.sens.om_lo, G.sens.om_hi) for the Gardiner–DVP],

  [Gardiner–DVP replacement cost],
  [#cad(D(8), dec: 1) B (#fmt(D(5), dec: 1)–#fmt(D(12), dec: 1))],
  [#ptpm(G.sens.repl_lo, G.sens.repl_hi) for the Gardiner–DVP (replacement basis)],

  [Gardiner–DVP average trip],
  [#fmt(G.trip_km, dec: 1) km (#fmt(S.trip_stress_km.gdvp.at(0), dec: 1)–#fmt(
      S.trip_stress_km.gdvp.at(1),
      dec: 1,
    ))],
  [Scales with distance, #ptrip(G.sens.trip.at(0))–#ptrip(G.sens.trip.at(1))],
)

Even with every assumption pushed against them, the subway lines' total cost per trip stays above
about #ptrip(calc.min(L1.sens.range_hist.at(0), L.sens.range_hist.at(0))). The 401's stays below
about #ptrip(S.h_worst), and only with the replacement basis, #fmt(
  S.trip_stress_km.h401.at(1),
  dec: 1,
) km trips and low occupancy together. The Gardiner–DVP's range is #ptrip(
  G.sens.range_hist.at(0),
)–#ptrip(
  G.sens.range_hist.at(1),
) per trip on the historical basis, or #ptrip(G.sens.trip.at(0))–#ptrip(G.sens.trip.at(1)) if its
trip length varies. This is always well below the subways and above the 401's central #ptrip(
  H.ry.total_hist,
).

The back-tested ranges (@fig-mc) are wider than these for the subways and the 401, because they also
allow for the size of error the estimating rules showed on published cases. The Gardiner–DVP's is
narrower at the low end, since its renewal comes from the City's published capital plan, while the
stress test cuts it by 40%.

=== All Test Cases <bt-cases>

#{
  set text(size: 7.6pt)
  table(
    columns: (2.6fr, 2.2fr, 0.5fr),
    align: (left, left, right),
    inset: (x: 5pt, y: 2.6pt),
    table.header[Case][Published value / note][Ratio],
    ..BT
      .tests
      .map(t => (
        (table.cell(colspan: 3, fill: luma(242))[#g(t.grade) #hspace(2pt) *#t.title* — #t.method],)
          + t
            .cases
            .map(c => ([#c.label#if c.where == "other" [ °]], [#c.note], [#fmt(c.ratio, dec: 2)]))
            .flatten()
      ))
      .flatten(),
    // the table's key, inside its frame so that it reads as the table's
    table.cell(colspan: 3, stroke: (x: none, bottom: none), text(fill: luma(110))[° Outside Canada.
      Ratio is the rule's prediction divided by the published value. Data files are in
      `sources/backtest/` and the calculation in `data-analysis/backtest.py`.]),
  )
}

]

#show: standalone.with(6)
#body
