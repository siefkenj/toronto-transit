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

== Subways: #cname(l1c)[Line 1] and #cname(ttc)[Line 2] <subways-data>

=== Usage <sub-usage>

#table(
  columns: (1.6fr, 0.9fr, 0.9fr, 2.8fr),
  align: (left, right, right, left),
  table.header[Input][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][Basis],
  [Weekday boardings (Nov 2024)],
  [669,000 #g("A")],
  [438,000 #g("A")],
  [TTC 2024 boardings by line @ttc-2024-boardings],

  [Annual boardings],
  [#fmt(L1.boardings_M, dec: 1) M #g("B")],
  [#fmt(L.boardings_M, dec: 1) M #g("B")],
  [2024 subway boardings (331.8 M) scaled to #UY.year ridership (× #fmt(
      UY.subway_vs_2024,
      dec: 2,
    )\; @usage-year) × each line's share of weekday subway boardings (#pct(L1.share_of_subway) and
    #pct(L.share_of_subway))],

  [Average trip length],
  [#fmt(L1.trip_km, dec: 1) km #g("C")],
  [#fmt(L.trip_km, dec: 1) km #g("C")],
  [Not published. Estimated from the 2016 cordon counts in two ways, averaged (@hourly)],

  [Passenger-km],
  [≈#fmt(L1.pkm_M) M #g("C")],
  [≈#fmt(L.pkm_M) M #g("C")],
  [Boardings × trip length],
)

=== Annual Cost <sub-cost>

#table(
  columns: (1.7fr, 0.75fr, 0.6fr, 0.75fr, 0.6fr, 3fr),
  align: (left, right, right, right, right, left),
  table.header[Component][#text(fill: l1c)[Line 1] \ \$M / yr][\$ / trip][#text(fill: ttc)[Line 2] \
    \$M / yr][\$ / trip][Basis],
  [Construction, historical],
  [#fmt(L1.annual_M.amort_hist) #g("A")],
  [#ptrip(L1.ry.amort_hist)],
  [#fmt(L.annual_M.amort_hist) #g("B")],
  [#ptrip(L.ry.amort_hist)],
  [#cad(L1.hist_cost_M) M and #cad(L.hist_cost_M) M (2026 \$) over 100 years (@norm). Line 1’s 2017
    extension to Vaughan is #cited(<wiki-tysse>)[#cad(L1.segments.last().real_M) M of its total]. Line
    2’s 1966 section is #cited(<ttc-1966-annual-report>)[80% of the \$200 M Bloor–Danforth–University
      project]],

  [Renewal: trains],
  [#fmt(L1.annual_M.trains) #g("B")],
  [],
  [#fmt(L.annual_M.trains) #g("A")],
  [],
  [Line 2: #cited(<cbc-line2-trains>)[≈\$2.27 B for 55 new trains (\$758 M each from Ottawa, Ontario
      and the City) over a 40-year life]. Line 1: its 456 Toronto Rocket cars at the same cost per car
    (#cad(d.trains_per_car_M, dec: 1) M in 2026 \$), ≈#cad(L1.trains_cost_M) M, so both lines' trains
    are priced alike. #cited(
      <metro-magazine-bombardier-2006>,
      <metro-magazine-bombardier-2010>,
    )[The original Bombardier contracts] came to less than half as much a car in today's dollars, but
    left out the TTC's own project costs],

  [Renewal: signalling (ATC)],
  [#fmt(L1.annual_M.atc) #g("A")],
  [],
  [#fmt(L.annual_M.atc) #g("C")],
  [],
  [Line 1: #cited(<wiki-line1>)[\$562.3 M installed 2017–22 (≈#cad(L1.atc_cost_M) M in 2026 \$)].
    Line 2: the #cited(<ttc-line2-atc-contract>, <munro-2026-07-hitachi>)[Hitachi contract of \$407.7
      M, awarded in 2026, with the whole project assumed at ≈\$0.8 B]. Both over 25 years],

  [Renewal: track, power, structures, stations, escalators],
  [#fmt(L1.annual_M.other_sogr) #g("C")],
  [],
  [#fmt(L.annual_M.other_sogr) #g("C")],
  [],
  [Not reported by line. #cited(<ttc-2024-yearend-254429>)[The TTC's 2024 actual capital spending
      on subway items (#cad(d.subway_sogr.total_M) M in 2026 \$)] × each line's share (#pct(L1.opex_share) and #pct(L.opex_share)). New trains,
    resignalling, capacity projects, and Easier Access (#cad(
      d.subway_sogr.excluded_M.at("Easier Access"),
    ) M, a program that ends when the last stations are accessible) are left out. One year stands
    in for the long-run average],

  [#indent renewal subtotal],
  [#fmt(L1.annual_M.renewal)],
  [#ptrip(L1.ry.renewal)],
  [#fmt(L.annual_M.renewal)],
  [#ptrip(L.ry.renewal)],
  [],

  [Operations],
  [#fmt(L1.annual_M.opex) #g("C")],
  [#ptrip(L1.ry.opex)],
  [#fmt(L.annual_M.opex) #g("C")],
  [#ptrip(L.ry.opex)],
  [#cited(<ttc-2024-yearend-254429>)[2024 actual TTC conventional spending \$2,336 M] × subway
    share 36% (our estimate) × each line's share (56% and 37%, by route-km and boardings) × #fmt(
      d.dollars.from_2024,
      dec: 3,
    ) to 2026 \$, less the Special Constables' work on the line (#cad(
      L1.special_constables_M,
      dec: 1,
    ) M and #cad(L.special_constables_M, dec: 1) M), which is counted under Other],

  [Other: police, fire and health care],
  [#fmt(L1.annual_M.other, dec: 1) #g("C")],
  [#ptrip(L1.ry.other)],
  [#fmt(L.annual_M.other, dec: 1) #g("C")],
  [#ptrip(L.ry.other)],
  [The TTC's Special Constables on the line and half the upper bound for the Toronto Police's work
    in the subway (@policing), Toronto Fire's calls (#cad(L1.other_M.fire, dec: 2) M and #cad(
      L.other_M.fire,
      dec: 2,
    ) M), and public health care for riders injured or struck by trains (#cad(
      L1.other_M.health,
      dec: 1,
    ) M and #cad(L.other_M.health, dec: 1) M\; @collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#ptrip(L1.ry.total_hist)]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#ptrip(L.ry.total_hist)]],
  [Stress-test ranges #cad(L1.sens.range_M_hist.at(0))–#cad(L1.sens.range_M_hist.at(1)) M and #cad(
      L.sens.range_M_hist.at(0),
    )–#cad(L.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(L1.annual_M.amort_repl) #g("C")],
  [#ptrip(L1.ry.amort_repl)],
  [#fmt(L.annual_M.amort_repl) #g("C")],
  [#ptrip(L.ry.amort_repl)],
  [≈#cad(D(44), dec: 1) B and ≈#cad(D(30), dec: 1) B, at ≈#cad(D(1.15), dec: 2) B/km, over 100
    years. For comparison, the Yonge North extension (≈8 km) was #cited(<wiki-yonge-north>)[estimated
      at \$5.6 B in 2021], and the Scarborough Subway Extension's estimate
    #cited(<wiki-scarborough-ext>)[rose from \$5.5 B (2020) to \$10.2 B (2025) for 7.8 km], #cad(
      d.optimal.bench.subway_per_km.sse / 1e9,
      dec: 2,
    ) B/km in 2026 \$],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(L1.total_repl_M)]],
  [#tot[#ptrip(L1.ry.total_repl)]],
  [#tot[#fmt(L.total_repl_M)]],
  [#tot[#ptrip(L.ry.total_repl)]],
  [],
)

On a historical basis, Line 1 costs *#cad(L1.per_trip_hist, dec: 2) per boarding* and *#cad(
  L1.per_pkm_hist,
  dec: 2,
) per passenger-km*, and Line 2 *#cad(L.per_trip_hist, dec: 2)* and *#cad(L.per_pkm_hist, dec: 2)*.

=== Who Pays, and From Which Pool of Money <sub-pay>

- *Fares* are the systemwide average fare, which is spread across every bus, streetcar, and subway
  leg of a trip (@fare-allocation). An adult paying full fare pays more than this per trip.
- *The operating subsidy* (#cad(L1.annual_M.opex - L1.annual_M.fares) M and #cad(
    L.annual_M.opex - L.annual_M.fares,
  ) M) is split using #cited(<ttc-2024-yearend-254429>)[the TTC's 2024 actual non-fare funding]. The
  TTC's own
  non-fare revenue (advertising, station concessions, and cost recoveries, less the commuter lots',
  which are counted separately) is allocated by boardings, as fares are. Of the rest, the City pays
  #pct(L1.op_share.city), the provincial gas tax #pct(L1.op_share.prov_pgt), the provincial "New
  Deal" #pct(L1.op_share.prov_new_deal) and TTC reserves #pct(L1.op_share.reserve).
- *Renewal* is split by #cited(<ttc-2024-budget-capital-plan>)[the TTC's 2024–2033 capital funding
    table], with the City paying 64.8%, Canada 21.2%, Ontario 11.6%, and others 2.4%. Line 1’s trains
  are split #cited(<canada-toronto-rocket-2010>)[as the 2010 Toronto Rocket order was (Canada #fmt(
      92.3 / 236.7 * 100,
    )%, Ontario #fmt(83.7 / 236.7 * 100)%, City #fmt(60.7 / 236.7 * 100)%)], and Line 2’s
  #cited(<cbc-line2-trains>)[equally between the three governments]. Metrolinx (provincial) paid
  #cited(<wiki-line1>)[\$424 M of Line 1’s \$562 M signalling cost].
- *Original construction* is split by who paid for each section. On Line 1, riders paid #fmt(
    L1.hist_payers_share.riders,
  )%, municipalities #fmt(L1.hist_payers_share.city)%, Ontario #fmt(L1.hist_payers_share.prov)%, and
  Canada #fmt(L1.hist_payers_share.fed)%.

#table(
  columns: (1.7fr, 0.75fr, 0.6fr, 0.75fr, 0.6fr, 3fr),
  align: (left, right, right, right, right, left),
  table.header[Payer and pool][#text(fill: l1c)[Line 1] \ \$M / yr][\$ / trip][#text(
    fill: ttc,
  )[Line 2] \ \$M / yr][\$ / trip][Where the money comes from],
  table.cell(colspan: 6, fill: c-rider.lighten(85%))[*Riders: #ptrip(L1.pay_ry.riders) and #ptrip(
    L.pay_ry.riders,
  ) per trip*],
  [Fares],
  [#fmt(L1.annual_M.fares) #g("B")],
  [#ptrip(L1.annual_M.fares / L1.boardings_M * RY)],
  [#fmt(L.annual_M.fares) #g("B")],
  [#ptrip(L.annual_M.fares / L.boardings_M * RY)],
  [PRESTO, passes and cash. #cited(<ttc-2024-yearend-254429>)[\$1,019 M systemwide in 2024], ×
    #fmt(UY.all_vs_2024, dec: 2) for #UY.year ridership, allocated by each line's share of all TTC
    boardings (#pct(L1.share_of_all_boardings) and #pct(L.share_of_all_boardings))],
  [Original construction (1954 Yonge line)],
  [#fmt(L1.pay_detail_M.hist_riders, dec: 1) #g("B")],
  [#ptrip(L1.pay_detail_ry.hist_riders)],
  [—],
  [—],
  [The first subway (\$67 M) was paid for from TTC revenue (past riders' fares) after
    #cited(<canadian-encyclopedia-toronto-subway>)[a promised 20% federal share fell through]],
  table.cell(colspan: 6, fill: c-city.lighten(85%))[*City of Toronto (and York Region, for Line 1):
    #ptrip(L1.pay_ry.city) and #ptrip(L.pay_ry.city) per trip*],
  [Operating subsidy],
  [#fmt(L1.pay_detail_M.op_city) #g("B")],
  [#ptrip(L1.pay_detail_ry.op_city)],
  [#fmt(L.pay_detail_M.op_city) #g("B")],
  [#ptrip(L.pay_detail_ry.op_city)],
  [Property tax and general revenue. Net City funding to TTC Conventional was
    #cited(<ttc-2024-yearend-254429>)[\$1,073 M in 2024, including the \$91.6 M provincial gas-tax
      pass-through]],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_city) #g("B")],
  [#ptrip(L1.pay_detail_ry.cap_city)],
  [#fmt(L.pay_detail_M.cap_city) #g("B")],
  [#ptrip(L.pay_detail_ry.cap_city)],
  [#cited(<ttc-2024-budget-capital-plan>)[City Building Fund (a dedicated property-tax levy, 42% of
      the 10-year plan), development charges and debt], plus 26% of Line 1’s trains, ≈25% of its signalling, and
    one-third of Line 2’s trains],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_city) #g("C")],
  [#ptrip(L1.pay_detail_ry.hist_city)],
  [#fmt(L.pay_detail_M.hist_city) #g("C")],
  [#ptrip(L.pay_detail_ry.hist_city)],
  [Line 1: Metro Toronto for the 1963–96 sections, and Toronto and York Region for
    #cited(<wiki-tysse>)[half of the Vaughan extension], with shares before 2006 our estimates. Line
    2: #cited(<ttc-1966-annual-report>)[Metro Toronto property tax and debentures, including the land
      and right-of-way costs]],
  [Policing and fire (Other)],
  [#fmt(L1.other_pay_M.city, dec: 1) #g("C")],
  [#ptrip(L1.other_pay_ry.city)],
  [#fmt(L.other_pay_M.city, dec: 1) #g("C")],
  [#ptrip(L.other_pay_ry.city)],
  [The Toronto Police's work in the subway and Toronto Fire's calls, and the City's share of the
    Special Constables through its operating subsidy (@policing)],
  table.cell(colspan: 6, fill: c-ont.lighten(85%))[*Province of Ontario: #ptrip(L1.pay_ry.prov) and
    #ptrip(L.pay_ry.prov) per trip*],
  [Operating: gas-tax transfer],
  [#fmt(L1.pay_detail_M.op_pgt) #g("B")],
  [#ptrip(L1.pay_detail_ry.op_pgt)],
  [#fmt(L.pay_detail_M.op_pgt) #g("B")],
  [#ptrip(L.pay_detail_ry.op_pgt)],
  [Dedicated Gas Tax Funds for Public Transportation, 2¢/L of provincial gasoline tax allocated by
    ridership (70%) and population (30%). Toronto received #cited(<toronto-243004-gas-tax>)[\$185.5 M
      in 2022–23, of which \$91.6 M went to operations]],
  [Operating: "New Deal"],
  [#fmt(L1.pay_detail_M.op_new_deal) #g("A")],
  [#ptrip(L1.pay_detail_ry.op_new_deal)],
  [#fmt(L.pay_detail_M.op_new_deal) #g("A")],
  [#ptrip(L.pay_detail_ry.op_new_deal)],
  [2023 Ontario–Toronto New Deal, from the Ontario Consolidated Revenue Fund (CRF).
    #cited(<ttc-2024-yearend-254429>)[\$108.0 M in 2024 against a budget of \$175.3 M]],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_prov) #g("A")],
  [#ptrip(L1.pay_detail_ry.cap_prov)],
  [#fmt(L.pay_detail_M.cap_prov) #g("B")],
  [#ptrip(L.pay_detail_ry.cap_prov)],
  [#cited(<ttc-2024-budget-capital-plan>)[The capital portion of the gas tax (≈\$94 M/yr) and
      matching for the federal Public Transit Infrastructure Fund (PTIF)], plus Metrolinx's \$424 M for Line 1’s
    signalling, 35% of its trains, and one-third of Line 2’s trains (via the New Deal)],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_prov) #g("C")],
  [#ptrip(L1.pay_detail_ry.hist_prov)],
  [#fmt(L.pay_detail_M.hist_prov) #g("D")],
  [#ptrip(L.pay_detail_ry.hist_prov)],
  [Line 1: #cited(<wiki-yonge-ext-1974>, <wiki-spadina-line>, <wiki-tysse>)[≈45–75% of the 1974–96
      extensions (our estimates from contemporary reports) and \$870 M for the Vaughan extension
      through the Move Ontario Trust]. Line 2: #cited(<transittoronto-5104>)[a \$60 M loan (1962),
      contributions to right-of-way costs from April 1964 and a \$10 M grant for the extensions
      (1965)], overall ≈#fmt(L.hist_payers_share.prov)% (our estimate)],
  [Health care and policing (Other)],
  [#fmt(L1.other_pay_M.prov, dec: 1) #g("C")],
  [#ptrip(L1.other_pay_ry.prov)],
  [#fmt(L.other_pay_M.prov, dec: 1) #g("C")],
  [#ptrip(L.other_pay_ry.prov)],
  [Hospital, physician and ambulance care of riders hurt (@collisions), and Ontario's share of the
    Special Constables through its operating funding],
  table.cell(colspan: 6, fill: c-can.lighten(85%))[*Government of Canada: #ptrip(L1.pay_ry.fed) and
    #ptrip(L.pay_ry.fed) per trip*],
  [Renewal],
  [#fmt(L1.pay_detail_M.cap_fed) #g("B")],
  [#ptrip(L1.pay_detail_ry.cap_fed)],
  [#fmt(L.pay_detail_M.cap_fed) #g("B")],
  [#ptrip(L.pay_detail_ry.cap_fed)],
  [#cited(<toronto-ccbf>)[Canada Community-Building Fund (\$181.7 M/yr to the TTC) and PTIF], 39%
    of Line 1’s
    trains, and one-third of Line 2’s from the Canada Public Transit Fund. There was no federal
    operating funding in 2024],
  [Original construction],
  [#fmt(L1.pay_detail_M.hist_fed) #g("A")],
  [#ptrip(L1.pay_detail_ry.hist_fed)],
  [0 #g("B")],
  [\$0],
  [#cited(<wiki-tysse>)[\$697 M for Line 1’s Vaughan extension (2017)]. None found for earlier sections or for
    Line 2],
  table.cell(colspan: 6, fill: c-other.lighten(75%))[*Other*],
  [TTC non-fare revenue and reserves],
  [#fmt(L1.pay_M.other) #g("B")],
  [#ptrip(L1.pay_ry.other)],
  [#fmt(L.pay_M.other) #g("B")],
  [#ptrip(L.pay_ry.other)],
  [Advertising, parking, third-party recoveries and reserve draws (and their share of the Special
    Constables)],
  [#tot[Total (historical basis)]],
  [#tot[#fmt(L1.total_hist_M)]],
  [#tot[#ptrip(L1.ry.total_hist)]],
  [#tot[#fmt(L.total_hist_M)]],
  [#tot[#ptrip(L.ry.total_hist)]],
  [],
)

On a replacement-cost basis, the construction share grows by #ptrip(
  L1.ry.amort_repl - L1.ry.amort_hist,
) per trip on Line 1 and #ptrip(L.ry.amort_repl - L.ry.amort_hist) on Line 2. Who would pay for a
hypothetical rebuild is unknown, so that amount is left unallocated.

== Expressways: #cname(hwy)[Highway 401] and the #cname(gdc)[Gardiner–DVP] <roads-data>

=== Usage <road-usage>

#table(
  columns: (1.3fr, 0.9fr, 1.4fr, 2.8fr),
  align: (left, right, right, left),
  table.header[Input][#text(fill: hwy)[401]][#text(fill: gdc)[Gardiner–DVP]][Basis],
  [Traffic],
  [≈#fmt(calc.round(H.aadt.used * UY.road_vkm_factor / 1000) * 1000) a day #g("A")],
  [≈140,000 (Gardiner) #g("A") and ≈#fmt(calc.round(G.weekday.dvp / 1000) * 1000) (DVP) #g("B") a
    weekday],
  [401: MTO's 2016 figure for each of the 16 sections from Hwy 427 to Kennedy Rd, averaged by
    length, ≈#fmt(calc.round(H.aadt.used / 1000) * 1000) a day. None of the 16 was counted that
    year. MTO last counted these sections in #H.aadt.last_counted.at(0)–#H.aadt.last_counted.at(1)
    and has carried each figure forward along its trend since (@bt-findings). The sections #cited(<mto-traffic-volumes>)[range from
      275,000 at Dixon Rd to 416,500 at Weston Rd–Hwy 400].#if UY.road_basis != "counted" [
      For #UY.year: × #fmt(UY.road_vkm_factor, dec: 3), the cordon count's 2016–2022 change in
      expressway auto trips (@usage-year).]
    Gardiner: the City's weekday average for the whole road @toronto-about-gardiner. DVP: the
    average along its 15 km, from #cited(<toronto-83671-road-pricing-2015>)[the 2015 count of 110,000
      north of Bloor] and the City's #cited(<toronto-traffic-volumes>)[counts of its ramps]
    (@bt-findings)],

  [Truck share],
  [#pct(H.truck_share) #g("C")],
  [#pct(G.truck_share) #g("C")],
  [401: #cited(<tac-sureshan-401>, <dmg-cordon-2022-trends>)[published figures range from ≈5% to
      ≈10%, depending on what counts as a truck]. Gardiner–DVP: our estimate, lower than the 401’s
    (plausible range 3–8%)],

  [Vehicle-km per year],
  [#fmt(H.vkm_B, dec: 2) B #g("B")],
  [#fmt(G.vkm_B, dec: 2) B #g("C")],
  [401: traffic × 27 km × 365. Gardiner–DVP: weekday traffic × length × 0.9 (our factor for lighter
    weekends) × 365#if UY.road_basis != "counted" [, × #fmt(UY.road_vkm_factor, dec: 3) as for the
      401]],

  [Car occupancy],
  [#H.occupancy #g("C")],
  [#G.occupancy #g("C")],
  [#if UY.road_basis == "counted" [Typical GTA weekday figure (2016)] else [GTHA expressways in 2022
      (1.08–1.09)]. Not published for these segments @dmg-cordon-2022-trends],

  [Average trip length],
  [#fmt(H.trip_km, dec: 1) km #g("C")],
  [#fmt(G.trip_km, dec: 1) km #g("C")],
  [Not published. Fitted to the two Toronto expressways whose trips have been measured: the 401
    from Highway 427 to Morningside Avenue (#fmt(RMP.road_trip.cases.h401_1992.trip_km, dec: 1) km
    on its 35 km, #cited(<hellinga-1998-401-od>)[on a 1992 weekday morning]) and the DVP (#fmt(
      RMP.trip_km,
      dec: 1,
    ) km, from the City's #cited(<toronto-traffic-volumes>)[counts of its ramps]) (@bt-findings)],

  [Car-occupant passenger-km per year],
  [#fmt(H.car_pkm_B, dec: 2) B #g("C")],
  [#fmt(G.car_pkm_B, dec: 2) B #g("C")],
  [Car-km × occupancy],

  [Car occupants' share of road costs],
  [#pct(H.car_cost_share) #g("C")],
  [#pct(G.car_cost_share) #g("C")],
  [Allocated by passenger-car equivalents (a truck counts as 2.5 cars). This understates trucks'
    share, since they cause most pavement wear],
)

=== Annual Cost <road-cost>

#table(
  columns: (1.7fr, 0.75fr, 0.6fr, 0.75fr, 0.6fr, 3fr),
  align: (left, right, right, right, right, left),
  table.header[Component (all traffic)][#text(fill: hwy)[401] \ \$M / yr][\$ / trip][#text(
    fill: gdc,
  )[G–DVP] \ \$M / yr][\$ / trip][Basis],
  [Construction, historical],
  [#fmt(H.annual_M.amort_hist) #g("B")],
  [#ptrip(H.ry.amort_hist)],
  [#fmt(G.annual_M.amort_hist, dec: 1) #g("B")],
  [#ptrip(G.ry.amort_hist)],
  [401: the bypass (#cad(H.bypass_M) M) plus the 1960s collector–express widening (#cad(
      H.hist_cost_M - H.bypass_M,
    ) M), from the Department of Highways' figures
    #cited(<globe-1967-11-17-401>, <globe-1963-05-24-401>)[as reported at the time]. Later interchange
    rebuilds are counted in renewal. Gardiner–DVP: #cited(<wiki-gardiner>, <wiki-dvp>)[the Gardiner
      (#cad(G.hist_items.at(0).real_M) M), the DVP (#cad(G.hist_items.at(1).real_M) M)], and the
    section west of the Humber, built by the province as the QEW (≈#cad(
      G.hist_items.at(2).real_M,
    ) M, estimated). Both over 75 years (@norm)],

  [Renewal (pavement, bridges, barriers, lighting)],
  [#fmt(H.annual_M.rehab) #g("C")],
  [#ptrip(H.ry.rehab)],
  [#fmt(G.annual_M.rehab) #g("A")],
  [#ptrip(G.ry.rehab)],
  [401: ≈\$35 M per km per direction on a 25–30-year cycle, inferred from tenders such as MTO's
    #cited(<mto-tenders-2025-q4>, <mto-central-region-2023>)[\$250–500 M contract for ≈9 km of
      eastbound lanes from Victoria Park to Neilson]. Gardiner–DVP: ≈\$189 M a year, from the
    #cited(<toronto-243004-gas-tax>, <toronto-news-gardiner-acceleration>)[\$1,888 M for the two
      roads in the City's 2024–2033 capital plan, most of it rebuilding the elevated Gardiner in
      stages to 2030]. Renewal should fall once that is done],

  [Operations],
  [#fmt(H.annual_M.om) #g("C")],
  [#ptrip(H.ry.om)],
  [#fmt(G.annual_M.om, dec: 1) #g("C")],
  [#ptrip(G.ry.om)],
  [401: MTO's 2024–25 highway operations and maintenance estimate of
    #cited(<mto-estimates-2024-25>)[≈\$635 M for ≈40,700 lane-km (#cad(
        H.om_per_lane_km_k,
        dec: 1,
      ) k per lane-km)], doubled for an urban freeway, × ≈#H.lane_km lane-km. Gardiner–DVP: Gardiner maintenance of \$12 M a year (2011) in
    2026 \$, plus the DVP at the 401’s rate],

  [Other: overhead, police, fire and health care],
  [#fmt(H.annual_M.other, dec: 1) #g("D")],
  [#ptrip(H.ry.other)],
  [#fmt(G.annual_M.other, dec: 1) #g("D")],
  [#ptrip(G.ry.other)],
  [The road authority's overhead, #pct(H.overhead_rate) of renewal and operations (#cad(
      H.other_M.overhead,
      dec: 1,
    ) M and #cad(G.other_M.overhead, dec: 1) M\; @cost-categories), police patrols scaled from the
    407 ETR's (#cad(H.other_M.police, dec: 1) M and #cad(G.other_M.police, dec: 1) M\; @policing),
    Toronto Fire's calls (#cad(H.other_M.fire, dec: 1) M and #cad(G.other_M.fire, dec: 1) M), and
    public health care for the people hurt (#cad(H.other_M.health, dec: 1) M and #cad(
      G.other_M.health,
      dec: 1,
    ) M\; @collisions)],

  [#tot[Total, historical basis]],
  [#tot[#fmt(H.total_hist_M)]],
  [#tot[#ptrip(H.ry.total_hist)]],
  [#tot[#fmt(G.total_hist_M)]],
  [#tot[#ptrip(G.ry.total_hist)]],
  [Stress-test ranges #cad(S.h_range_M_hist.at(0))–#cad(S.h_range_M_hist.at(1)) M and #cad(
      G.sens.range_M_hist.at(0),
    )–#cad(G.sens.range_M_hist.at(1)) M],

  [Construction, replacement (instead of historical)],
  [#fmt(H.annual_M.amort_repl) #g("D")],
  [#ptrip(H.ry.amort_repl)],
  [#fmt(G.annual_M.amort_repl) #g("D")],
  [#ptrip(G.ry.amort_repl)],
  [401: ≈#cad(D(9), dec: 1) B (range #cad(D(5), dec: 1)–#cad(D(15), dec: 1) B) for ≈400 lane-km of
    urban freeway with ≈20 interchanges and 100 structures (≈#cad(
      H.repl_cost_M / H.lane_km,
      dec: 1,
    ) M per lane-km). Gardiner–DVP: ≈#cad(D(8), dec: 1) B (range #cad(D(5), dec: 1)–#cad(
      D(12),
      dec: 1,
    ) B) for 6.8 km of elevated expressway, the Don Valley structures and ≈20 interchanges, which
    partly overlaps renewal. Both over 75 years, excluding land],

  [#tot[Total, replacement basis]],
  [#tot[#fmt(H.total_repl_M)]],
  [#tot[#ptrip(H.ry.total_repl)]],
  [#tot[#fmt(G.total_repl_M)]],
  [#tot[#ptrip(G.ry.total_repl)]],
  [],
)

On a historical basis, the 401 costs *#cad(H.per_trip_hist, dec: 2) per car-occupant trip* and
*#cad(H.per_pkm_hist, dec: 3) per passenger-km*, and the Gardiner–DVP *#cad(
  G.per_trip_hist,
  dec: 2,
)* and *#cad(G.per_pkm_hist, dec: 3)*, about #fmt(G.per_pkm_hist / H.per_pkm_hist) times the 401’s
per passenger-km. Per-trip amounts cover car occupants only, taking #pct(H.car_cost_share) and #pct(
  G.car_cost_share,
) of each cost. On the 401, trucks bear the remaining #cad(H.total_hist_M - H.car_total_hist_M) M a
year and pay #cad(H.tax_M.trk_prov + H.tax_M.trk_fed) M in diesel taxes.

Ramps and interchanges, about #fmt(H.ramp_lane_km) of the 401’s ≈#H.lane_km lane-km and #fmt(
  G.ramp_lane_km,
) of the Gardiner–DVP's #fmt(G.lane_km) (our estimates #g("D")), are included in the costs and in
the land. The City roads that feed them, and the time and fuel spent on ramps, are not.

As a cross-check, the 401’s construction and renewal come to about #cad(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e3 / H.lane_km,
) k per lane-km a year, about #fmt(
  (H.annual_M.amort_hist + H.annual_M.rehab) * 1e6 / H.lane_km / D(32e3),
) times #cited(<mto-estimates-2024-25>)[MTO's provincewide average], which is plausible for the busiest and
most structure-heavy stretch of highway in the province.

=== Who Pays, and From Which Pool of Money <road-pay>

Fuel use is estimated at #fmt(H.car_L_per_100km, dec: 1) L/100 km of gasoline for cars on the 401
and #fmt(G.car_L_per_100km, dec: 1) on the Gardiner–DVP, at their speeds through the day
(@road-fuel), and 35 L/100 km of diesel for trucks. Taxes are divided by car occupancy to get a
per-person figure. Neither fuel tax is earmarked for roads. Both go into general revenue, and about
#ptrip(H.transit_2c_ry) of the Ontario tax on a 401 trip sets the size of the transit gas-tax fund.

#table(
  columns: (1.7fr, 0.75fr, 0.6fr, 0.75fr, 0.6fr, 3fr),
  align: (left, right, right, right, right, left),
  table.header[Payer and pool (cars)][#text(fill: hwy)[401] \ \$M / yr][\$ / trip][#text(
    fill: gdc,
  )[G–DVP] \ \$M / yr][\$ / trip][Where the money goes or comes from],
  table.cell(colspan: 6, fill: hwy.lighten(88%))[*Paid by users: car-specific taxes, which go to
    general revenue*],
  [Ontario gasoline tax, 9¢/L],
  [#fmt(H.tax_M.car_prov, dec: 1) #g("C")],
  [#ptrip(H.tax_ry.car_prov)],
  [#fmt(G.tax_M.car_prov, dec: 1) #g("C")],
  [#ptrip(G.tax_ry.car_prov)],
  [Into the Ontario CRF. The rate was cut from 14.7¢ in July 2022, and
    #cited(<ontario-budget-2025-ch1b>)[the cut was made permanent in 2025]],
  [Federal gasoline excise, 10¢/L],
  [#fmt(H.tax_M.car_fed, dec: 1) #g("C")],
  [#ptrip(H.tax_ry.car_fed)],
  [#fmt(G.tax_M.car_fed, dec: 1) #g("C")],
  [#ptrip(G.tax_ry.car_fed)],
  [Into the federal Consolidated Revenue Fund. #cited(
      <cra-excise-rates>,
      <finance-canada-excise-2026>,
    )[Suspended from April 2026 to January 2027]],
  [Tolls and licence-plate renewal],
  [0 #g("A")],
  [\$0],
  [0 #g("A")],
  [\$0],
  [No tolls. Ontario #cited(<wiki-gardiner>)[rejected the City's 2016 request to toll the Gardiner
      and the DVP]. Plate-renewal fees were abolished for passenger vehicles in 2022],
  [#tot[Subtotal, car-specific taxes]],
  [#tot[#fmt(H.tax_M.car_prov + H.tax_M.car_fed, dec: 1)]],
  [#tot[#ptrip(H.tax_ry.car_prov + H.tax_ry.car_fed)]],
  [#tot[#fmt(G.tax_M.car_prov + G.tax_M.car_fed, dec: 1)]],
  [#tot[#ptrip(G.tax_ry.car_prov + G.tax_ry.car_fed)]],
  [],
  table.cell(colspan: 6, fill: luma(240))[*Government funding*],
  [Province of Ontario],
  [#fmt(H.pay_M.prov) #g("B")],
  [#ptrip(H.pay_ry.prov)],
  [#fmt(G.pay_M.prov) #g("A")],
  [#ptrip(G.pay_ry.prov)],
  [401: all of construction, renewal and operations, and under Other MTO's overhead, the OPP's
    patrols and public health care, #cited(<ontario-budget-2025-ch3>)[from the Ontario CRF].
    Gardiner–DVP: under the 2023 New Deal, Ontario paid the City
    #cited(<toronto-288630-gardiner-dvp-transfer-2026>)[\$204.4 M in 2024 for the roads' operating
      and capital costs]. It is also counted for half of their
    original construction (our estimate #g("D")), all of the section west of the Humber, and its
    share of Other],
  [City of Toronto],
  [#fmt(H.pay_M.city, dec: 1) #g("C")],
  [#ptrip(H.pay_ry.city)],
  [#fmt(G.pay_M.city, dec: 1) #g("B")],
  [#ptrip(G.pay_ry.city)],
  [401: only Toronto Fire's calls to collisions (@policing). Gardiner–DVP: property tax for what the
    provincial transfer did not cover, half of original construction (our estimate #g("D")), Toronto
    Police patrols, and Toronto Fire's calls],
  [Government of Canada],
  [0 #g("B")],
  [\$0],
  [0 #g("B")],
  [\$0],
  [None found. The 401 is not part of the Trans-Canada Highway, so the 1950s–60s federal
    cost-sharing for that route never applied],
  table.cell(colspan: 6, fill: luma(245))[*Taxes not counted as road-user charges*],
  [Federal fuel charge (carbon), 2024 average 16.8¢/L],
  [#fmt(H.tax_M.car_carbon, dec: 1) #g("B")],
  [#ptrip(H.tax_ry.car_carbon)],
  [#fmt(G.tax_M.car_carbon, dec: 1) #g("B")],
  [#ptrip(G.tax_ry.car_carbon)],
  [About 90% was returned to households as the Canada Carbon Rebate.
    #cited(<cra-fuel-charge-rates>)[Set to zero from April 1, 2025]],
  [HST on fuel (13%)],
  [#fmt(H.tax_M.car_hst, dec: 1) #g("C")],
  [#ptrip(H.tax_ry.car_hst)],
  [#fmt(G.tax_M.car_hst, dec: 1) #g("C")],
  [#ptrip(G.tax_ry.car_hst)],
  [A general sales tax (5% federal GST, 8% Ontario), not car-specific. Businesses recover it],
)

The Province is due to #cited(<toronto-288630-gardiner-dvp-transfer-2026>)[take over the Gardiner
  and the DVP from the City in fall 2027], after which it will pay for them from its general
revenue, like the 401.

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
municipalities, and split by the grants received from Ontario and Canada. The provincial gas tax is
added to those grants where a municipality's return does not already count it among them. York
Region's provincial grants for #cited(<metrolinx-fs-2024-25>)[the bus rapidways it built on
  Metrolinx's behalf] are left out, since that money is counted with Metrolinx (#g("C")). The figure
counts municipalities' own money for the GTA only. The rest of Ontario's municipalities spend
another #bn(GM.mun_rest) a year of their own. The GTA is the City of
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
  (#g("D")). MTO's Central Region, which takes in the GTA and more, has
  #cited(<auditor-general-2022-highways>)[14% of provincial highway lane-km], but the GTA has much of the expansion and the costliest
  maintenance, and no public source splits MTO's spending by region.
- *Federal money passing through the Province* #g("D"): Ontario received
  #cited(<ontario-public-accounts>)[#bn(GF.parts.fed_infra_to_ontario) a year in 2026 \$ from
    federal infrastructure programs, across all sectors]. Transit is taken as 70% of this, its share of Ontario's Investing in
  Canada allocation. After what reached municipalities, #mn(
    GF.parts.fed_via_ontario_to_metrolinx,
  ) is counted as Canada's share of Metrolinx's capital.
- *The corridors*: 2024 operations and the steady yearly renewal of this report's model (@subways-data, @roads-data), less 2024 fares and the TTC's own revenue.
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
systemwide cost by vehicle-km, holding the last count of people per car, pricing a road per
lane-km). Each rule
is tested by running it on cases where the answer is published and comparing the two. The cases come
from Toronto and the rest of Canada where possible. Where neither has a published answer, the cases
come from 2024 data from #cited(<ntd-2024>)[US transit agencies] and #cited(<fhwa-vm1-2024>)[US
  highways], German, Austrian, and Swiss motorway accounts, and #cited(
  <flyvbjerg-2013-policy-planning>,
)[a world sample of cost overruns on 258 projects].

#block(breakable: false, callout([How to Read the Tests], color: luma(70))[
  Each test case gives a ratio of the rule's prediction to the published value. A ratio of 1 is a
  perfect hit, 2 means the rule would have doubled the true value and 0.5 means it would have halved
  it. A test's _typical miss_ sums up how far its cases land from a perfect hit, with a doubling and
  a halving counted as equally wrong. It works like a percentage error, so ±25% means the rule
  usually lands within about a quarter of the true value.
  It is measured from a perfect hit, not from the cases' average, so a rule that is always off the
  same way counts as off, and the ranges built from it include the rules' average bias. The tests
  are then pooled by grade. Each grade's typical miss combines its tests' typical misses, with each
  test counted equally and a large miss counted for more than a small one (the root-mean-square).
  Inputs with a test of their own use that test's miss, and the others use their grade's. The
  exceptions are listed in @bt-totals.
])

#let lnr(r) = calc.ln(r)
#let xpos(r, lo, hi, W) = (
  (calc.ln(calc.max(lo, calc.min(hi, r))) - calc.ln(lo)) / (calc.ln(hi) - calc.ln(lo)) * W
)
#let miss(s) = if s < 0.405 { "±" + fmt((calc.exp(s) - 1) * 100) + "%" } else {
  "×/÷ " + fmt(calc.exp(s), dec: 1)
}
#let where-fill = (toronto: rgb("#202020"), canada: rgb("#6b6b6b"), other: white)
// a case that is shown but not used in its test's typical miss: smaller, with a grey outline
#let dot(c) = circle(
  radius: if c.used { 2.3pt } else { 1.5pt },
  fill: where-fill.at(c.where),
  stroke: 0.7pt + if c.used { rgb("#202020") } else { luma(140) },
)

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
          [#g(gr) #h(2pt) #t.title#if not t.pooled [ #super[†]]],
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
      )) other countries (mostly US) #h(8pt) † forecasting test, not pooled #h(8pt) small dot = shown,
      not used
    ]
  },
  caption: [Back-tests of every estimating rule that could be tested (#BT.tests.map(t => t.n).sum()
    cases). Dots left of "right" are underestimates and dots to the right are overestimates. Points
    beyond ÷8 or ×8 are drawn at the edge. See @bt-cases for the cases.

    Sources: each case's published outcome (@bt-cases), including the US National Transit Database
    @ntd-2024, US highway statistics @fhwa-vm1-2024, MTO's traffic figures @mto-traffic-volumes, and
    the TTC's capital spending @ttc-2024-yearend-254429.],
) <fig-backtest>

Pooled by grade, the typical miss is #miss(BT.pool.A) for #g("A") inputs, #miss(BT.pool.B) for
#g("B"), #miss(BT.pool.C) for #g("C"), and #miss(BT.pool.D) for #g("D"). #g("A") items have a floor
of ±10%. Few tests stand behind some grades. #g("D") rests on #BT.pool_tests.D.tests tests with
#BT.pool_tests.D.cases cases between them, both of road building costs. #g("A") rests on
#BT.pool_tests.A.tests tests and #g("B") on #BT.pool_tests.B.tests.

The pooled #g("C") value is pulled up by one very poor rule, road upkeep per lane-km. Without it,
#g("C") rules are off by #miss(BT.pool_c_ex_om). It is kept in the pool. The inputs that take
#g("C")'s pooled miss are dollar amounts (e.g., subway renewal, the 401's rehabilitation, what a
car and a parking space cost), and the tests of dollar amounts are the ones with large misses.

Every test in @fig-backtest counts toward its grade's pooled miss except the forecasting test marked
†, as in earlier versions of this report. That includes three comparisons whose own miss the
simulation does not use for the input they are about: US subways' energy use, the subway trip
estimates, and the two measured road trips (@bt-findings).

=== What the Tests Show

// Each test's bias, as found. REVIEW on re-run: each test's BT.tests bias is still on the stated side (above 1.05 =
// too high, below 0.95 = too low, otherwise no clear bias). Road times (1.058) and occupancy (1.069) were close to
// the 1.05 line, and the subway's share of operating cost (0.925, all twelve agencies) and MTO's carried-forward
// traffic figures (0.974) to the 0.95 line, as of this writing.
#let too-high(k) = [too high by a factor of #fmt(tk(k).bias, dec: 2)]
#let too-low(k) = [too low by a factor of #fmt(1 / tk(k).bias, dec: 2)]
#let bias-text = (
  mode_share: too-low("mode_share"),
  fare_split: too-low("fare_split"),
  kwh: too-low("kwh"),
  trip_len: [no clear bias],
  trip_len_road: [no clear bias],
  road_time: too-high("road_time"),
  occupancy: too-high("occupancy"),
  trucks: too-low("trucks"),
  weekday: [no clear bias],
  fuel: [no clear bias],
  om_rule: too-low("om_rule"),
  fleet: too-high("fleet"),
  hist_road: [no clear bias],
  repl_road: too-high("repl_road"),
  repl_sub: too-high("repl_sub"),
  overrun: too-low("overrun"),
  budget: too-high("budget"),
  mto_trend: [no clear bias],
  gdvp_plan: too-high("gdvp_plan"),
)

#table(
  columns: (0.35fr, 1.5fr, 2.3fr, 0.75fr, 1.35fr, 1.5fr),
  align: (center, left, left, center, left, left),
  table.header[Grade][Test][Rule tested][Typical miss][The rule was…][Used for],
  ..BT
    .tests
    .map(t => (
      g(t.grade),
      [#t.title#if not t.pooled [ #super[†]] (#t.n)],
      [#t.method],
      [*#miss(t.sigma)*],
      bias-text.at(t.key),
      [#t.used_for],
    ))
    .flatten(),
  table.cell(colspan: 6, stroke: (x: none, bottom: none), text(size: 0.85em, fill: luma(110))[†
    A comparison of early estimates with later ones, not a test of a rule. It is left out of its
    grade's pooled miss.]),
)

*Rules that test well.* The weekday-to-average-day traffic factor (#miss(tk("weekday").sigma)),
people per car (#miss(tk("occupancy").sigma)), and fuel use (#miss(tk("fuel").sigma)) are close to
measured values in Toronto and the US. People per car is tested by holding 2016's count until the
next one, in 2022, which is how the model uses a count. MTO's traffic figures for sections it did
not count that year are also close (#miss(tk("mto_trend").sigma), @bt-findings).

*Splitting operating cost by vehicle-km is a rough rule.* Splitting an agency's
operating cost between subway and bus by vehicle-km, the rule behind the 36% subway share, is off by
#miss(tk("mode_share").sigma) across all #tk("mode_share").n US agencies with a subway and buses.
The largest misses are Los Angeles and Honolulu, where a small subway costs far more than its share
of vehicle-km, but no agency is set aside. The simulation uses
this figure, which is wider than the ±4 points used in the stress test (@stress). The split of
the subway's cost between the two lines has no test, since no line's cost is published. The shares
used differ from the lines' shares of route length and of boardings by up to #pct(
  BT.line_share_sigma,
). The split's error is that spread or the stress test's 4 points either way, whichever is wider,
which is an assumption. Splitting fares by
boardings is off by #miss(
  tk("fare_split").sigma,
), mainly where rail fares are higher than bus fares, which is not the case with the TTC's flat
fare.

*Road travel times are a weak check.* They are tested only on the Gardiner, against Geotab's 2024
times @geotab-gardiner-follow-up, so the error mixes measurement error with eight years of change.
The Gardiner was faster in 2024 at midday and slower in the p.m. peak. The 401's times come from a
different source, MTO's GPS sample, so the borrowed test is an even weaker check for them.

*Rules that test badly sit mostly in the road estimates.* Pricing road operations and maintenance
per lane-km from MTO's provincewide average is off by #miss(tk("om_rule").sigma). The City's own
figures are about #fmt(1 / tk("om_rule").cases.at(0).ratio) times the rule's value for the partly
elevated Gardiner but only about #pct(1 / tk("om_rule").cases.at(1).ratio) of it for the DVP.
Inferring a road's unpublished construction cost from other 1950s–60s Toronto expressways is off by
#miss(
  tk("hist_road").sigma,
). The elevated Gardiner cost about #fmt(BT.hints.gardiner_vs_bypass_per_lane_km) times as much per
lane-km as the 1956 bypass. The 401's widening is therefore taken from the costs the Department of
Highways reported at the time (@road-cost). One item is still priced this way, the Gardiner west of
the Humber, and it carries this miss.
Replacement costs scatter by #miss(tk("repl_sub").sigma) for subways and #miss(
  tk("repl_road").sigma,
) for roads around comparable projects.

Two cases are shown in @fig-backtest but not counted in their tests' misses. The City's plan to
rehabilitate the Gardiner is not counted in the road rebuild test, since a rehabilitation costs less
than a rebuild. MTO's truck share for the 401's sections is not counted in the truck test, since it
was not counted that year.

*Forecasts drift upward.* Toronto's recent rail projects grew #(
  tk("overrun").cases.map(c => c.note.split(" ").at(0)).join(", ")
) beyond construction-price inflation between early estimate and later figure for the same work.
The Ontario Line is left out of this comparison and of the subway rebuild test. Its 2019 figure was
for construction alone, while its 2026 figure also covers financing and 30 years of operation, and
the sources used here give no current figure for construction alone. The world sample of
258 projects shows the same, with #cited(<flyvbjerg-2013-policy-planning>)[rail up
  #BT.flyvbjerg.rail.at(0)% on average and roads up #BT.flyvbjerg.roads.at(0)%]. For the subway replacement cost, this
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

The first two findings are applied to the figures in this report. The others are not. They show
which way the evidence leans, and several set the range an input is given (@bt-totals).

- *Road trips are shorter than the 407's suggest, and are now set from Toronto's own counts.*
  Earlier versions of this report took the expressways' trips from the 407's, which
  #cited(<etr407-2024-results>)[average #fmt(BT.xcheck.trip_407, dec: 1) km] and would drive about #fmt(BT.xcheck.h401_window, dec: 1) km inside the
  401's 27 km. Two Toronto expressways have had their trips measured from counts of their ramps. The
  City's counts of almost every DVP ramp (#RMP.n_counted counted, #RMP.n_imputed imputed, 2005–2019)
  give #fmt(RMP.trip_km, dec: 1) km on its #RMP.length_km km (80% range #fmt(RMP.p10, dec: 1)–#fmt(
    RMP.p90,
    dec: 1,
  )) @toronto-traffic-volumes. MTO's loop counts on the 401 from Highway 427 to Morningside Avenue
  gave #cited(<hellinga-1998-401-od>)[9.7–9.9 km on its 35 km], eastbound on a 1992 weekday morning.
  The 407's
  trips would give #fmt(rcase("dvp").rule_407_km, dec: 1) and #fmt(
    rcase("h401_1992").rule_407_km,
    dec: 1,
  ) km, a third to two-fifths too long.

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
  ) km from the 407's. The DVP's measured range lies mostly
  above #fmt(RMP.trip_km, dec: 1) km because the only other count of its own traffic, from 1997, is
  higher than the City's 2015 figure used here.

  The two cases cannot give the error of a trip on this report's corridors. They miss each other by
  about #pct(tk("trip_len_road").sigma), and the DVP's own counts add up to #pct(
    BT.ranges.trip_road_data.at(1),
  ) more. But the 401's case is one morning in one direction in 1992, and the Gardiner has none.
  Nothing measures that gap, so the range used for road trips is the stress test's (@stress), from
  25% shorter to what the 407's trips would give, read as an 80% range. The two
  cases' miss still counts toward #g("C")'s pooled miss.
- *The 401's traffic figures were not counted in 2016, but such figures have held up.* Between real
  counts, MTO carries each section's traffic forward @mto-traffic-volumes. On busy freeway sections
  around Toronto, a figure carried forward five to nine years was off from the next real count by a
  typical #miss(tk("mto_trend").sigma) (#tk("mto_trend").n cases, @bt-cases). That is no worse than
  a figure carried forward a year or two (#miss(BT.mto_trend.by_age.at(0).sigma)). This is the error
  used for the 401's traffic. Counts taken in 2020–2022 are left out, since the pandemic's drop is
  not an error of carrying forward. With them the miss is #miss(BT.mto_trend.with_2020_22.sigma).
  Of the corridor's #BT.mto_trend.h401_sections sections, #BT.mto_trend.h401_never_counted have no
  real count in MTO's file, which starts in 1988.
#if UY.road_basis != "counted" [
  - *Traffic since 2016 may be higher than assumed.* This version, for #UY.year, takes 2016's
    traffic times #fmt(UY.road_vkm_factor, dec: 3), from counts of traffic crossing lines around the
    region in 2022 (@usage-year). MTO's own carried-forward figure for the 401's sections is
    #fmt((BT.ranges.mto_vs_2016 - 1) * 100)% above 2016. The truth is taken to lie between the two,
    so the range for both expressways' traffic runs from about the figure used up to MTO's.
]
- *The Gardiner may carry more traffic than assumed.* The City's figure for the whole road, about
  140,000 vehicles a weekday @toronto-about-gardiner, is below both of its own counts at single
  points, 164,000 west of Spadina Avenue and 228,000 east of Highway 427
  @toronto-83671-road-pricing-2015. Weighted by the length of road each stands for, the two give
  about #fmt(calc.round(BT.ranges.gardiner_points / 1000) * 1000). The range for the Gardiner's
  traffic reaches that figure at its top.
// REVIEW on re-run: the first case's ratio is still below 1 and BT.hints.gdvp_paid_ex_accel and the second case's
// ratio above 1 (0.972, 1.170 and 1.232 as of this writing).
- *The Gardiner–DVP's yearly cost is close to, or above, what the Province has paid for it.* A tenth
  of the City's ten-year capital plan plus yearly upkeep is #fmt(
    (1 - tk("gdvp_plan").cases.at(0).ratio) * 100,
  )% below what the Province paid the City for the two roads in 2024 and 2025, counting the \$73 M it
  paid to speed up the Gardiner's repairs. Without that payment it is #fmt(
    (BT.hints.gdvp_paid_ex_accel - 1) * 100,
  )% above. It is also #fmt(
    (tk("gdvp_plan").cases.at(1).ratio - 1) * 100,
  )% above the most the Province has agreed to pay for 2026 and 2027
  @toronto-288630-gardiner-dvp-transfer-2026 @toronto-news-gardiner-dvp-transfer. That figure is a
  ceiling, not yet a payment, so the gap for those years can only be larger. Renewal may settle
  lower once the Gardiner's rebuild is done,
  so the low side of its range is the stress test's (@stress).
- *The subway's electricity comes from the City's emissions inventory.* The City's 2023 inventory
  gives the emissions of the electricity that moves TTC subway trains and streetcars as #fmt(
    d.subway_kwh.ttc_rail_t_2023 / 1000,
  ) kt CO#sub[2]e @toronto-sbei-2023, about #fmt(d.subway_kwh.traction_gwh_2023) GWh at
  #cited(<taf-ontario-emissions-factors-2025>)[Ontario's 2023 grid average of
    #d.subway_kwh.grid_2023 g/kWh]. Taking out the streetcars, at the #cited(<ntd-2024>)[#fmt(
      d.subway_kwh.streetcar_kwh_km.at(1),
      dec: 1,
    )–#fmt(d.subway_kwh.streetcar_kwh_km.at(2), dec: 1) kWh per car-km of US streetcar and
    light-rail systems], and the Scarborough RT leaves
  about #fmt(d.subway_kwh.per_car_km, dec: 1) kWh per subway car-km (#fmt(
    d.subway_kwh.range.at(0),
    dec: 1,
  )–#fmt(d.subway_kwh.range.at(1), dec: 1)). US heavy-rail systems use #cited(<ntd-2024>)[#fmt(
      calc.min(..tk("kwh").cases.map(c => c.act)),
      dec: 1,
    )–#fmt(calc.max(..tk("kwh").cases.map(c => c.act)), dec: 1) kWh per car-km], so Toronto's
  subway is at the efficient end. Those systems do not test a Toronto measurement, so the
  subway's electricity keeps the inventory's range. The comparison still counts toward #g("C")'s
  pooled miss. The TTC's own 2022 figure for all of its electricity, 12,500 t
  @ttc-ghg-inventory, is below the City's figure for subway and streetcar traction alone that year,
  so it must use a lower grid factor and is not used.
// REVIEW on re-run: BT.hints.mode_share.bias_all is still below 1 and bias_similar above 1 (0.925 and 1.098 as of
// this writing).
- *The tests do not show which way the subway's share of TTC operating cost leans.* Across all
  #BT.hints.mode_share.n_all US agencies, the vehicle-km rule understated the subway's share by
  about #fmt((1 - BT.hints.mode_share.bias_all) * 100)% on average. Among the
  #BT.hints.mode_share.n_similar whose subway runs between a fifth and a half of the agency's
  vehicle-km, as the TTC's does at #pct(BT.hints.mode_share.ttc_carkm_share), it overstated the
  share by about #fmt((BT.hints.mode_share.bias_similar - 1) * 100)%. The two point opposite ways,
  so the 36% is not adjusted.
- *Line 1's trains are priced at today's cost, well above what they cost.* The trains are priced at
  the cost per car of Line 2's order, which is the whole project's cost (@sub-cost). That is about
  #fmt(
    BT.hints.fleet_bias,
    dec: 1,
  ) times what the Toronto Rocket cars cost in today's dollars, going by the 2010 funding
  announcement for 78 of them @canada-toronto-rocket-2010. A reader's tally of Canadian orders per
  metre of train points the same way, but it is a comment under a blog post
  @levy-rolling-stock-2024 and a weak source. Trains have become dearer, so the figure may be right for
  replacing the fleet today, which no order yet shows. The range for Line 1's trains allows for the
  difference.
- *Car occupancy has fallen since 2016.* It was #cited(<dmg-cordon-2022-trends>)[1.08–1.09 on GTHA
    expressways in 2022, down from 1.15–1.16 in 2016]. #if UY.road_basis == "counted" [The usage figures are
    pre-pandemic (@usage-year), so 1.15 is kept. At 2022's rate every road figure per trip would be
    about 6% higher.] else [This version, for #UY.year, uses 2022's rate of 1.085 (@usage-year).]
  Holding 2016's count until 2022 would have missed by about #pct(tk("occupancy").sigma), over six
  years with the pandemic in them, and that is the error used for people per car.
- *Subway trips are shorter than on US subways.* On single-line US subways the average trip is
  #cited(<ntd-2024>)[about #pct(BT.hints.trip_ratio_us) of the line's length], which would give Line 1 about #fmt(
    BT.hints.trip_implied.l1,
  ) km and Line 2 about #fmt(BT.hints.trip_implied.l2) km. Toronto's counts of riders crossing a
  line around downtown give #fmt(
    L1.trip_km,
    dec: 1,
  ) and #fmt(L.trip_km, dec: 1) km (@hourly), from two estimates that differ by up to a tenth. No
  trip length is published for either line, so the trip test in @fig-backtest shows how far the
  estimates disagree, not how far they are from a known answer. It still counts toward
  #g("C")'s pooled miss. Trip length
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
This is done with a simulation of #fmt(BT.N) runs. In each run every input is drawn at random around
its estimate, as likely to be too high by a given ratio as too low by it, and all four corridors are
worked out from the same
draws. An input that two corridors share is drawn once for both. For the subway lines these are the
TTC's subway share, fare revenue, renewal spending, and Line 2's train order, which prices both
fleets. For the expressways they are people per car, the
traffic since 2016, fuel use, and what a car costs. An input that is one corridor's own, such as a
line's construction cost or a road's traffic figure, is drawn for it alone. Each road's trip length
and upkeep rate are also drawn for it alone. How far the trip-length rule is from a corridor's
trips today is that corridor's own, and the upkeep rule missed the Gardiner and the DVP in opposite
directions.

Some inputs do not use a tested miss that is the same on both sides.

- *Inputs in the stress tests.* Where a stress test (@stress) gives an input a wider range than its
  test or grade does, the simulation uses the stress test's range on that side, read as an 80%
  range, the range this report's charts and tables show. The stress-tested inputs are the subway's
  share of operating cost, the split between the lines, subway renewal, the 401's construction, the
  401's rehabilitation and upkeep, the Gardiner–DVP's renewal and upkeep, each road's rebuild cost,
  and each road's trip length. The analysis checks on every run that none of them has a simulated
  80% range narrower than its stress test.
- *Inputs with a range of their own.* The traffic since 2016, the Gardiner's and the DVP's weekday
  traffic, each subway line's trip length, a car's maintenance, and police, fire, and health care
  costs each have a low and a high figure (@bt-findings, @whiskers), which are often not the same
  distance from the estimate. These are read as 80% ranges too.
- *The subway's electricity* takes the range of the City's inventory (@bt-findings).
- *Fares.* The TTC's fare revenue is published. Each line's share of it is drawn with the miss of the
  fare-split test.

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
    their total, so it is not shown separately. Most ranges are lopsided upward because errors
    multiply. A rule that can miss by a factor of 3 adds more when it is too low than it removes
    when it is too high. This is also why the 401's median (#ptrip(MC.h401.hist.p50)) is above its
    estimate (#ptrip(MC.h401.hist.central)). The Gardiner–DVP's range leans the other way, since its
    renewal may settle lower and its traffic may be higher than assumed (@bt-findings).

    Sources: the cost estimates in @fig-trip-funding and @fig-trip-funding-road and the back-tests in
    @fig-backtest.],
) <fig-mc>

*Counted figures are narrow and figures that need a trip length are wide.* The same input errors
give the uncertainty ranges in @fig-glance. The subways count boardings, so their trips are tight
(Line 1 #fmt(MC.usage.l1.trips_M.p10)–#fmt(MC.usage.l1.trips_M.p90) M), but their passenger-km need
a trip length. The roads are the other way around. Traffic figures times people per car give their
passenger-km directly (401 #fmt(MC.usage.h401.pkm_B.p10, dec: 2)–#fmt(
  MC.usage.h401.pkm_B.p90,
  dec: 2,
) B), and their car CO#sub[2] needs only fuel use on top (#sig(MC.usage.h401.co2_t.p10)–#sig(
  MC.usage.h401.co2_t.p90,
) t). Their trips are passenger-km divided by the average trip, which no count or speed reading
gives, since a reading at a point shows how many vehicles pass, not how far each one goes. Ramp
counts do give trip length, and with the two Toronto expressways measured that way (@bt-findings)
the 401's #fmt(H.car_trips_M) M trips range from #fmt(MC.usage.h401.trips_M.p10) to #fmt(
  MC.usage.h401.trips_M.p90,
) M. Anything per trip inherits that range.

*Line 2's corridor costs more per trip than the 401's, but the multiple is uncertain.* Counting
only the corridors' own costs, without drivers' cars and parking, Line 2 costs more per trip than
the 401 in #if MC.n_l2_le_h401_hist == 0 [every one] else [all but #MC.n_l2_le_h401_hist] of the
#fmt(BT.N) runs. The 80% range of the ratio is
#fmt(MC.ratios.l2_h401_hist.p10) to #fmt(MC.ratios.l2_h401_hist.p90) times, around an estimate of
#fmt(MC.ratios.l2_h401_hist.central) times. Counting only public money, it is #fmt(
  MC.ratios.l2_h401_net.p10,
) to #fmt(MC.ratios.l2_h401_net.p90) times (#fmt(MC.ratios.l2_h401_net.central) times). The
Gardiner–DVP costs more per trip than the 401 in #if MC.n_gdvp_le_h401_hist == 0 [every run] else [all but #MC.n_gdvp_le_h401_hist of the runs]. So
"the subway costs #fmt(MC.ratios.l2_h401_hist.central) times the 401" should be read as "roughly
#fmt(
  MC.ratios.l2_h401_hist.p10,
) to #fmt(MC.ratios.l2_h401_hist.p90) times".

*The check has limits.* The tests compare the rules with similar cases, not with the item being
estimated, and most tests have only a handful of cases. Inputs that corridors share are drawn
together, but the errors of different inputs are assumed to be independent of each other. Some
ranges rest on an assumption, not a test: the split of the subway's costs between the lines, the
step from weekday to yearly boardings (±5%), the low side of the traffic since 2016 (2%), the
top of a car's maintenance (@whiskers), and the reading of every low and high figure set by hand,
the stress tests' among them, as an 80% range. The simulation does not correct the central estimates for
the biases listed above (@bt-findings), so an estimate is not always the middle of its range. It
also cannot test the costs left out of every corridor (@excluded).

=== How the Uncertainty Ranges Are Built <whiskers>

#let SD = output("subway_delays")

The uncertainty ranges (whiskers) in @fig-glance, @fig-cost, and @fig-trip-time are built as follows.

/ Trips, distance, CO#sub[2], and costs: 80% ranges from simulations that give every input its
  back-tested error (@bt-totals). Trips per day take the range of the trips per year, as a share of
  their value.
/ Parking: A driver's parking space is drawn from what its cost is built from: where drivers park,
  what each type of space costs, the share of that cost drivers pay, and the share of spaces that
  are the City's (@parking), each with the error of its grade. The shares are drawn so that they
  stay between 0 and 100%.
/ A car's costs: Fuel takes the miss of the fuel-use test, since the pump price is published.
  Maintenance runs from the lowest figure that Ontario households' spending gives in Statistics
  Canada's last three surveys (@own-costs), at the bottom, to 20% above the figure used at the
  top, since cars older than five years cost more to keep running. The top is an assumption. Depreciation and insurance take the miss of their grade.
  All three scale with the trip's length and the people per car.
/ Land: The measurement's own range (@glance-methods).
/ Travel times: Road times use the one travel-time test, 2016 Bluetooth times against Geotab's 2024
  Gardiner times @geotab-gardiner-follow-up, applied to both roads (@bt-cases). Subway times run
  from the schedule to the schedule plus the average unplanned delay per trip in the TTC's 2019
  delay log @toronto-ttc-subway-delay. Most of that delay comes from a few very long gaps between
  trains. The 20 longest of the year make up #pct(SD.l1.share_from_20_longest) of Line 1's figure
  and #pct(SD.l2.share_from_20_longest) of Line 2's, and riders facing such a gap take a shuttle bus
  or another route. With every gap capped at #SD.gap_cap_min minutes, the delay is #fmt(
    SD.l1.extra_wait_min_per_trip_capped_30,
    dec: 2,
  ) minutes a trip on Line 1 and #fmt(SD.l2.extra_wait_min_per_trip_capped_30, dec: 2) on Line 2,
  against the #fmt(SD.l1.extra_wait_min_per_trip, dec: 2) and #fmt(
    SD.l2.extra_wait_min_per_trip,
    dec: 2,
  ) used.
/ Peak trips per hour: Both directions are added, for the busiest clock hour. The range covers the
  busiest hour under the other hourly patterns (@hourly). For the subways, the TTS's subway trips by
  starting hour replace the counts of riders crossing a line around downtown, and Line 2's count at
  Bathurst is taken alone and averaged with the Don's. For the
  401, the flow model is run from either end alone. For the Gardiner–DVP, the 401’s pattern at
  Milton replaces its own.
/ Maximum capacity (tables): Both directions are added. For the subways it is two tracks, each at
  the line's capacity. Each line's range runs from what its 2024 trains carry to its published
  figure. For the roads it is
  twice what the busier direction passes at its peak, when it is queued, and the range covers that
  peak under the other hourly patterns above. The Gardiner's three-lane bottleneck at Spadina runs
  #pct(HR.gspa.peak_share_of_capacity) full at its peak (@road-capacity).

The subway CO#sub[2] figures are ranges because the City's inventory gives the electricity of
subways and streetcars together, so the streetcars' share has to be estimated (@bt-findings), and no
published source gives energy use per line. Collision casualties and the health care they need are estimated in
@collisions.

=== Stress Tests <stress>

The stress tests move one assumption at a time across its plausible range, then push them all one
way together. The main ones are below.

#let ptpm(lo, hi) = "−" + ptrip(calc.abs(lo)) + " / +" + ptrip(hi) // a range of a rider-year amount, per trip
#table(
  columns: (2fr, 1.2fr, 2.4fr),
  align: (left, center, left),
  table.header[Assumption][Central (range)][Effect on the cost per trip],
  [Subway share of TTC conventional operating cost],
  [36% (32–40%)],
  [±#ptrip(L1.sens.subway_share_ry) for Line 1; ±#ptrip(L.sens.subway_share_ry) for Line 2],

  [Subway renewal],
  [L1 \$#fmt(L1.annual_M.renewal) M, L2 \$#fmt(L.annual_M.renewal) M (−25% / +22%)],
  [#ptpm(L1.sens.renewal_lo, L1.sens.renewal_hi) for Line 1; #ptpm(
      L.sens.renewal_lo,
      L.sens.renewal_hi,
    ) for Line 2],

  [401 rehabilitation and maintenance],
  [\$#fmt(H.annual_M.rehab + H.annual_M.om) M (#fmt(D(53))–#fmt(D(130)))],
  [#ptpm(S.h_rehab_om_lo, S.h_rehab_om_hi) for the 401],

  [401 average trip on the segment],
  [#fmt(H.trip_km, dec: 1) km (#fmt(S.trip_stress_km.h401.at(0), dec: 1)–#fmt(
      S.trip_stress_km.h401.at(1),
      dec: 1,
    )). The top is what the 407's trips would give (@bt-findings)],
  [Scales with distance, #ptrip(S.h_trip.at(0))–#ptrip(S.h_trip.at(1))],

  [Gardiner–DVP renewal],
  [\$#fmt(G.annual_M.rehab) M (−40% / +20%)],
  [#ptpm(G.sens.renewal_lo, G.sens.renewal_hi) for the Gardiner–DVP. The low end is what renewal
    might settle to after the Gardiner rebuild],


)

Even with every assumption pushed against them, the subway lines' total cost per trip stays above
about #ptrip(calc.min(L1.sens.range_hist.at(0), L.sens.range_hist.at(0))), and the 401's stays below
about #ptrip(S.h_worst).

The back-tested ranges (@fig-mc) also allow for the size of error the estimating rules showed on
published cases, which the stress tests do not. The simulation gives no input an 80% range narrower
than its stress test (@bt-totals), while the stress tests push every assumption one way at once.

]

#show: standalone.with(6)
#body
