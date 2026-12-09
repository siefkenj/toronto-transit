// Section 5: Methodology.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Methodology <method>

This section describes how the totals are built, what they include, and how dollars, years and usage
are made comparable across the four corridors. The inputs and their sources are listed in @data.

== How the Totals Are Built <totals>

Each corridor's _total annual cost_ is the sum of four parts, whoever pays for them.

#context {
  let parts = (
    [*construction, amortized*],
    [*renewal (repairs and replacements)*],
    [*day-to-day operations*],
    [*other*],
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

The total is divided by the corridor's annual trips to get a _cost per trip_, the figure used
throughout the report. Multiplied by #RY trips (#TPD trips a day for #WD workdays), it gives the
cost of a _rider-year_, one person commuting on the corridor for a year, which a few tables show for
scale. A rider-year adds no assumption beyond the cost per trip.

Part of the total is not public money, since subway riders pay fares and the TTC earns some revenue
of its own (e.g., advertising, rents). Subtracting both gives the _net public cost_. The
expressways charge no tolls, so their whole cost is public.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Step][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(fill: hwy)[401 (car
    occupants)]][#text(fill: gdc)[Gardiner–DVP (car occupants)]],
  [Total annual cost of the corridor],
  [#cad(L1.total_hist_M) M],
  [#cad(L.total_hist_M) M],
  [#cad(H.total_hist_M) M],
  [#cad(G.total_hist_M) M],

  [#indent car occupants' share (trucks pay the rest)],
  [—],
  [—],
  [× #pct(H.car_cost_share) = #cad(H.car_total_hist_M) M],
  [× #pct(G.car_cost_share) = #cad(G.car_total_hist_M) M],

  [÷ trips per year],
  [÷ #fmt(L1.boardings_M, dec: 1) M boardings],
  [÷ #fmt(L.boardings_M, dec: 1) M boardings],
  [÷ #fmt(H.car_trips_M) M person-trips],
  [÷ #fmt(G.car_trips_M) M person-trips],

  [\= *total cost per trip*],
  [*#cad(L1.per_trip_hist, dec: 2)*],
  [*#cad(L.per_trip_hist, dec: 2)*],
  [*#cad(H.per_trip_hist, dec: 2)*],
  [*#cad(G.per_trip_hist, dec: 2)*],

  [#indent minus fares and TTC revenue = *net public cost per trip*],
  [#cad(L1.net_public_trip.hist, dec: 2)],
  [#cad(L.net_public_trip.hist, dec: 2)],
  [#cad(H.net_public_trip.hist, dec: 2) (no tolls)],
  [#cad(G.net_public_trip.hist, dec: 2) (no tolls)],

  [× #RY trips = *total cost per rider-year*],
  [*#cad(L1.ry.total_hist)*],
  [*#cad(L.ry.total_hist)*],
  [*#cad(H.ry.total_hist)*],
  [*#cad(G.ry.total_hist)*],

  [Typical trip length (distance per rider-year)],
  [#fmt(L1.trip_km, dec: 1) km (#fmt(RY * L1.trip_km) km/yr)],
  [#fmt(L.trip_km, dec: 1) km (#fmt(RY * L.trip_km) km/yr)],
  [#fmt(H.trip_km, dec: 1) km (#fmt(H.ry_pkm) km/yr)],
  [#fmt(G.trip_km, dec: 1) km (#fmt(G.ry_pkm) km/yr)],
)

These figures use the _historical-cost basis_, what was actually spent to build each corridor,
brought to 2026 prices with a construction price index (@norm). Later tables also show a
_replacement-cost basis_, what it would cost to build each corridor today. On that basis the total
cost per trip rises to #ptrip(
  L1.ry.total_repl,
) for Line 1, #ptrip(
  L.ry.total_repl,
) for Line 2, #ptrip(H.ry.total_repl) for the 401 and #ptrip(G.ry.total_repl) for the Gardiner–DVP.

=== Fares per Trip <fare-allocation>

A subway trip in this report is one boarding, one rider entering the subway. The TTC, however, sells
journeys, and one fare covers a whole journey with free transfers between buses, streetcars, and the
subway. In 2024 riders made #fmt(FA.n_journeys_M) million journeys with #fmt(FA.n_boardings_M)
million boardings, about #fmt(FA.n_boardings_per_journey, dec: 1) boardings per journey, and paid
#cad(FA.revenue_M) million in fares (2026 dollars) @ttc-2024-conventional @ttc-2024-boardings
@ttc-2024-yearend-254429. That is #cad(FA.per_journey, dec: 2) per journey, well under the adult
fare, because monthly passes, senior, student, and Fair Pass fares, and free rides for children lower
the average. Spread over the boardings, it is #cad(FA.per_boarding, dec: 2) per boarding.

Every boarding, on any mode, gets the same share of fare revenue, #cad(FA.per_boarding, dec: 2) per
subway trip. This covers #pct(L1.fare_per_trip / L1.per_trip_hist) of Line 1's total cost per trip
and #pct(L.fare_per_trip / L.per_trip_hist) of Line 2's. No split is exact, because a flat fare does
not pay for any one leg of a journey. Splitting by boardings is one of the ways the TTC itself has
divided fare revenue between routes. With about two boardings per journey, it gives a one-seat
journey half a fare and a three-seat journey one and a half fares @munro-allocating-costs. The split
is tested against US agencies in @bt-rules.

Counting fares per journey instead changes little (table below). In that version, each journey the
TTC assigns to the subway in its "Passengers by Vehicle Mode" brings the subway the average fare,
spread over the subway's boardings. An upper bound credits every subway boarding with a whole
journey's fare. This overstates the subway's share, giving it #pct(FA.n_full_journey_revenue_share)
of all fare revenue for #pct(FA.subway_boarding_share) of the boardings and leaving buses and
streetcars #pct(1 - FA.n_full_journey_revenue_share) for the other #pct(
  1 - FA.subway_boarding_share,
).

#{
  let alt = (FA.per_boarding, FA.by_journey, FA.full_journey)
  let net(x, f) = x.net_public_trip.hist - (f - FA.per_boarding)
  table(
    columns: (2.2fr, 1fr, 1fr, 1.2fr),
    align: (left, right, right, right),
    table.header[2026 \$, #usage-adj usage][Per boarding (used)][Per journey][Upper bound: a whole
      journey's fare per trip],
    [Fare per subway trip], ..alt.map(f => [#cad(f, dec: 2)]),
    [Subway's share of all fare revenue],
    [#pct(FA.subway_boarding_share)],
    [#pct(FA.subway_journey_share)],
    [#pct(FA.n_full_journey_revenue_share)],
    [Fares' share of Line 1's total cost], ..alt.map(f => [#pct(f / L1.per_trip_hist)]),
    [Fares' share of Line 2's total cost], ..alt.map(f => [#pct(f / L.per_trip_hist)]),
    [Line 1 net public cost per trip], ..alt.map(f => [#cad(net(L1, f), dec: 2)]),
    [Line 2 net public cost per trip], ..alt.map(f => [#cad(net(L, f), dec: 2)]),
    [Line 2's net public cost ÷ the 401's],
    ..alt.map(f => [#fmt(
        net(L, f) / H.net_public_trip.hist,
        dec: 1,
      )×]),
  )
}

== Cost per Trip by Corridor <headline>

The table below gives each corridor's cost per trip in full, from its total cost to the all-in cost
with the car and parking, and a year of commuting at the end. Each total has its likely and
stress-test ranges (@by-corridor).

The table's _net public cost_ and the indirect cost in @fig-trip-funding and
@fig-trip-funding-road both subtract only money that goes back into the corridor: fares and the
TTC's own revenue, not drivers' fuel taxes, which go into general revenue. They differ only in
parking. The indirect cost also includes what the TTC's commuter lots and the City's Green P spaces
cost beyond their fees, which the net public cost leaves out.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[2026 CAD per one-way trip, historical basis][#text(fill: l1c)[Line 1]][#text(
    fill: ttc,
  )[Line 2]][#text(fill: hwy)[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  [*Total cost* (construction + renewal + operations)],
  [*#cad(L1.per_trip_hist, dec: 2)*],
  [*#cad(L.per_trip_hist, dec: 2)*],
  [*#cad(H.per_trip_hist, dec: 2)*],
  [*#cad(G.per_trip_hist, dec: 2)*],
  [#indent paid by the rider (fares / tolls)],
  [#ptrip(L1.nonpublic_ry - L1.pay_detail_ry.op_ancillary)],
  [#ptrip(L.nonpublic_ry - L.pay_detail_ry.op_ancillary)],
  [\$0 (no tolls)],
  [\$0 (tolls rejected, 2017)],
  [#indent paid from the TTC's own revenue (advertising, rents and the like)],
  [#ptrip(L1.pay_detail_ry.op_ancillary)],
  [#ptrip(L.pay_detail_ry.op_ancillary)],
  [—],
  [—],
  [#indent *net public cost* (governments: total − fares − TTC's own revenue)],
  [*#cad(L1.net_public_trip.hist, dec: 2)*],
  [*#cad(L.net_public_trip.hist, dec: 2)*],
  [*#cad(H.net_public_trip.hist, dec: 2)* (all Ontario)],
  [*#cad(G.net_public_trip.hist, dec: 2)* (#pct(G.pay_ry.prov / G.ry.total_hist) Ontario in
    2024)],
  [Likely range of the total (80%, back-tested, @backtest)],
  [#rngt(MC.l1.hist)],
  [#rngt(MC.l2.hist)],
  [#rngt(MC.h401.hist)],
  [#rngt(MC.gdvp.hist)],
  [Stress-test range of the total (key assumptions at the ends of their ranges, @stress)],
  [#ptrip(L1.sens.range_hist.at(0))–#ptrip(L1.sens.range_hist.at(1))],
  [#ptrip(L.sens.range_hist.at(0))–#ptrip(L.sens.range_hist.at(1))],
  [#ptrip(S.h_range_hist.at(0))–#ptrip(S.h_range_hist.at(1))],
  [#ptrip(G.sens.range_hist.at(0))–#ptrip(G.sens.range_hist.at(1))],
  ..if UY.year != 2024 {
    (
      [With 2024 ridership instead#if UY.default [ (still below pre-pandemic)]: total · net public
        (@usage-year)],
      [#cad(L1.y2024.per_trip_hist, dec: 2) · #cad(L1.y2024.net_public_trip.hist, dec: 2)],
      [#cad(L.y2024.per_trip_hist, dec: 2) · #cad(L.y2024.net_public_trip.hist, dec: 2)],
      [no 2024 counts],
      [no 2024 counts],
    )
  } else { () },
  [Car-specific taxes the rider pays into general revenue (not earmarked)],
  [—],
  [—],
  [#ptrip(H.tax_ry.car_prov + H.tax_ry.car_fed)],
  [#ptrip(G.tax_ry.car_prov + G.tax_ry.car_fed)],
  [*Rider's own vehicle costs* (marginal → full ownership)],
  [none],
  [none],
  [#ptrip(H.private_ry.marginal) → #ptrip(H.private_ry.full)],
  [#ptrip(G.private_ry.marginal) → #ptrip(G.private_ry.full)],
  [*Parking at one end* (TTC commuter lots / a space at the destination)],
  [#ptrip(L1.parking.ry)],
  [#ptrip(L.parking.ry)],
  [#ptrip(H.parking.ry)],
  [#ptrip(G.parking.ry)],
  [#indent paid by the driver · by employers, landlords and shops · by the City or TTC after fees
    (@park-pay)],
  [#ptrip(L1.parking.by_ry.driver) · — · #ptrip(L1.parking.by_ry.city)],
  [#ptrip(L.parking.by_ry.driver) · — · #ptrip(L.parking.by_ry.city)],
  [#ptrip(H.parking.driver_covers_ry) · #ptrip(H.parking.by_ry.bundled) · City gains #ptrip(
      H.parking.city_surplus_ry,
    )],
  [#ptrip(G.parking.driver_covers_ry) · #ptrip(G.parking.by_ry.bundled) · City gains #ptrip(
      G.parking.city_surplus_ry,
    )],
  [*All-in cost* (total + vehicle + parking)],
  [*#ptrip(L1.ry.total_hist + L1.parking.ry)*],
  [*#ptrip(L.ry.total_hist + L.parking.ry)*],
  [*#ptrip(H.ry.total_hist + H.private_ry.marginal + H.parking.ry) → #ptrip(
    H.ry.total_hist + H.private_ry.full + H.parking.ry,
  )*],
  [*#ptrip(G.ry.total_hist + G.private_ry.marginal + G.parking.ry) → #ptrip(
    G.ry.total_hist + G.private_ry.full + G.parking.ry,
  )*],
  [Same trip by Uber or Lyft (2024 average weekday fare, @ridehail)],
  [#cad(RH.l1.all.fare, dec: 2)],
  [#cad(RH.l2.all.fare, dec: 2)],
  [#cad(RH.h401.all.fare, dec: 2)],
  [#cad(RH.gdvp.all.fare, dec: 2)],
  table.cell(colspan: 5, fill: luma(240))[*A year of commuting* (a _rider-year_, #RY one-way
    trips)],
  [Total cost · all-in (running costs)],
  [#cad(L1.ry.total_hist) · #cad(L1.ry.total_hist + L1.parking.ry)],
  [#cad(L.ry.total_hist) · #cad(L.ry.total_hist + L.parking.ry)],
  [#cad(H.ry.total_hist) · #cad(H.ry.total_hist + H.private_ry.marginal + H.parking.ry)],
  [#cad(G.ry.total_hist) · #cad(G.ry.total_hist + G.private_ry.marginal + G.parking.ry)],
  // the table's key, inside its frame so that it reads as the table's
  table.cell(colspan: 5, stroke: (x: none, bottom: none), text(size: 7.5pt, fill: luma(110))[
    Values are shown to the cent or dollar so the arithmetic can be followed. The likely ranges
    are explained in @by-corridor.
  ]),
)

== Counting Whole Journeys <journeys>

Counting a ride that uses both subway lines, or both expressway corridors, as one journey raises
the per-trip costs, the subways' by about #pct(SUB.allin / SUB-each.allin - 1) and the
expressways' by about #pct(EXP.allin / EXP-each.allin - 1). The expressways' rise is smaller than
their trips' (#pct(LJ.expressways.factor.at(1) - 1)) because a journey parks once, however many
expressways it uses (@parking). The summary and every figure for the two subways or the two
expressways together count journeys, as here. Figures for one line or one expressway on its own
count a trip on each corridor a rider uses, since each corridor's cost is divided by its own use.
Per-year and per-passenger-km figures are the same either way.

// a pair's per-journey amount (key q), with its range from the low and high journeys factors
#let jrow(keys, q) = {
  let v(i) = fund-avg(keys, fi: i).at(q) / RY
  [#cad(v(1), dec: 2) #text(fill: luma(110))[(#cad(v(0), dec: 2)–#cad(v(2), dec: 2))]]
}
#table(
  columns: (1.6fr, 1fr, 1.3fr, 1fr, 1.3fr),
  align: (left, right, right, right, right),
  table.header[Per trip, 2026 \$][#text(fill: ttc)[Subways] \ each line][#text(
      fill: ttc,
    )[Subways]
    \
    journeys][#text(fill: hwy)[Expressways] \ each corridor][#text(fill: hwy)[Expressways] \
    journeys],
  [Trips a year],
  [#fmt(LJ.subways.trips_M) M],
  [#fmt(LJ.subways.journeys_M.at(1)) M],
  [#fmt(LJ.expressways.trips_M) M],
  [#fmt(LJ.expressways.journeys_M.at(1)) M],

  [Average trip],
  [#fmt(LJ.subways.trip_km, dec: 1) km],
  [#fmt(LJ.subways.journey_km.at(1), dec: 1) km],
  [#fmt(LJ.expressways.trip_km, dec: 1) km],
  [#fmt(LJ.expressways.journey_km.at(1), dec: 1) km],

  [All-in cost],
  [#cad(SUB-each.allin / RY, dec: 2)],
  jrow(("l1", "l2"), "allin"),
  [#cad(EXP-each.allin / RY, dec: 2)],
  jrow(("h401", "gdvp"), "allin"),

  [Your direct cost],
  [#cad(SUB-each.direct / RY, dec: 2)],
  jrow(("l1", "l2"), "direct"),
  [#cad(EXP-each.direct / RY, dec: 2)],
  jrow(("h401", "gdvp"), "direct"),

  [Paid from taxes],
  [#cad(SUB-each.tax / RY, dec: 2)],
  jrow(("l1", "l2"), "tax"),
  [#cad(EXP-each.tax / RY, dec: 2)],
  jrow(("h401", "gdvp"), "tax"),
)

Counted by journey, a subway trip costs about #pct(SUB.allin / EXP.allin) of an expressway trip
all in, against #pct(SUB-each.allin / EXP-each.allin) counted by corridor.

- *Subways* #g("C"). In the 2016 Transportation Tomorrow Survey's subway trips, counted from
  boarding to alighting station @dmg-tts-2016, #pct(ST.transfers.tts_share) of the trips on Lines
  1 and 2 are one half of a change between them. Applied to 2019's line trips, that is about #fmt(
    calc.round(LJ.subways.transfers.at(1) / 1000) * 1000,
  ) of the #fmt(
    calc.round(
      LJ.subways.weekday_trips / 1000,
    )
      * 1000,
  ) on a weekday. The survey puts more riders across the downtown cordon than were counted
  (@hourly), by up to #pct(calc.max(..ST.transfers.tts_overstates_cordon.values()) - 1), and the
  low end cuts its transfers by that much. A rider changing lines at Bloor–Yonge, St George, or
  Spadina is counted on both lines' platforms there @ttc-subway-ridership-2019, so the high end is
  the smaller of each station's two platform counts, about #fmt(
    calc.round(
      LJ.subways.transfers.at(2) / 1000,
    )
      * 1000,
  ) in all.
- *Expressways* #g("C"). Drivers between the DVP and the 401 use both corridors. The City counted
  both ramps from the northbound DVP onto the 401 in 2000, #fmt(
    calc.round(
      LJ.expressways.dvp_on_2016 / 100,
    )
      * 100,
  ) vehicles a weekday at 2016 levels @toronto-traffic-volumes (@hourly). The two ramps from the
  401 down the DVP were not counted, and each is taken to carry what the reverse movement does
  over a day (±15%). Drivers between the Gardiner and the 401 east of Highway 427 also use both,
  but no count shows how many of the Gardiner–427 ramps' #fmt(
    calc.round(
      LJ.expressways.gardiner_427 / 1000,
    )
      * 1000,
  ) vehicles a weekday go that way, so #pct(LJ.expressways.via_427_assumed.at(1)) (0–#pct(
    LJ.expressways.via_427_assumed.at(2),
  )) is assumed. At #fmt(
    LJ.expressways.people_per_vehicle,
    dec: 2,
  ) people per vehicle this is about #fmt(
    calc.round(LJ.expressways.transfers.at(1) / 1000) * 1000,
  ) of the #fmt(calc.round(LJ.expressways.weekday_trips / 1000) * 1000) corridor trips on a
  weekday.

The ranges in the table cover only these counts of journeys, not the other uncertainties of each
figure (@backtest).

== The Four Corridors <corridors>

#table(
  columns: (0.75fr, 1.4fr, 1.4fr, 1.6fr, 1.6fr),
  align: (left, left, left, left, left),
  table.header[][#text(fill: l1c)[Line 1 Yonge–University]][#text(fill: ttc)[Line 2
    Bloor–Danforth]][#text(fill: hwy)[Highway 401, Hwy 427 → Kennedy Rd]][#text(fill: gdc)[Gardiner
    Expressway + Don Valley Parkway]],
  [Length],
  [38.4 km, Vaughan–Union–Finch (U-shaped), 38 stations],
  [26.2 km, Kipling to Kennedy, 31 stations],
  [≈27 km. Lanes in both directions together: 8 through the 427 junction, 12 to Hwy 409, then 12–16
    on the collector–express section],
  [33 km: Gardiner 18.0 km (Hwy 427 to the Don; 6.8 km elevated; 6 lanes, 10 west of the Humber) +
    DVP 15.0 km (Gardiner to Hwy 401; mostly 6 lanes)],

  [Opened],
  [1954 (Union–Eglinton); extended 1963, 1973–74, 1978, 1996 and 2017 @wiki-line1],
  [1966 (Keele–Woodbine); extended 1968 and 1980 @wiki-line2],
  [1956 as the Toronto Bypass; widened 1963–72 @wiki-401],
  [Gardiner 1955–65; DVP 1961–66 @wiki-gardiner @wiki-dvp],

  [Use (#usage-adj\; @usage-year)],
  [669,000 weekday boardings (Nov 2024); ≈#fmt(L1.boardings_M) M a year at #UY.year ridership
    @ttc-2024-boardings],
  [438,000 weekday boardings (Nov 2024); ≈#fmt(L.boardings_M) M a year at #UY.year ridership
    @ttc-2024-boardings],
  [≈#fmt(calc.round(H.aadt.used / 1000) * 1000) vehicles/day on average (275,000–417,000 by section,
    2016 counts); ≈#fmt(H.vkm_B, dec: 1) B vehicle-km a year @mto-traffic-volumes],
  [Gardiner ≈140,000, DVP ≈#fmt(calc.round(G.weekday.dvp / 1000) * 1000) vehicles per weekday on
    average (2015 counts); ≈#fmt(
      G.vkm_B,
      dec: 2,
    ) B vehicle-km a year @toronto-about-gardiner @toronto-83671-road-pricing-2015],

  [Owner],
  [TTC (City of Toronto agency)],
  [TTC],
  [Ontario Ministry of Transportation (MTO)],
  [City of Toronto; transfer to Ontario agreed in the 2023 New Deal, due fall 2027
    @ctv-upload-fall-2027],
)

The 401 stretch matches Line 2’s length and east–west extent, with both running from Etobicoke near
Highway 427 to Kennedy Road in Scarborough, about 8 km apart. Line 1 runs north–south and crosses
the 401 at Yonge Street and Allen Road. No stretch of highway runs parallel to it, so it is compared
with the same 401 stretch on a per-trip basis. The Gardiner–DVP, an L-shaped pair of City-built
expressways that carries commuters into and out of downtown, is the closest expressway counterpart
to Line 1 and is treated as one corridor.

== Cost Categories <cost-categories>

/ Construction (amortized): Two bases are used, because they answer different questions.
  - _Historical cost_ is what was actually spent, brought to 2026 prices with Ontario's construction
    price index (@norm) and spread evenly over the asset's life (100 years for subway tunnels and
    structures, 75 years for freeway grading and structures). This is the accounting view.
  - _Replacement cost_ is what building the corridor today would cost, spread over the same life.
    This is the economic view of what the corridor is worth each year.

  Neither basis charges interest. Construction is spread evenly over its life, for the corridors and
  for parking alike, and @capital shows what a 3% return on the capital would add.
/ Renewal (repairs and replacements): Repaving, bridge rehabilitation, new trains, signals, and
  escalators. A steady annual average is used rather than 2024’s actual spending, which varies from
  year to year.
/ Operations (operations and maintenance): TTC operating costs for the subway lines (e.g., staff,
  power, vehicle maintenance, overhead). For the 401, MTO's snow and ice control, lighting, traffic
  management, patrol, and minor repairs.
/ Other: Costs each corridor causes outside its own operating budget, counted alike for all four:
  police and fire response (@policing) and the public health care of the people hurt on it
  (@collisions), at their central estimates. The subways' police include the TTC's Special
  Constables, which are taken out of its operating cost so that they are counted once. The roads
  also carry the overhead of the government that runs them, as the TTC's operating cost already
  holds the TTC's own. MTO's support programs (administration, infrastructure management, shared IT,
  and policy and planning) come to #pct(H.overhead_rate) of the programs they support
  @mto-estimates-2024-25 @ontario-budget-2025-ch3, and this share of each road's renewal and
  operations is added #g("D"). The City publishes no such figure for the Gardiner–DVP, so the same
  share is used. Together these come to #fmt(
    calc.min(..(L1, L, H, G).map(X => X.ry.other)) / RY * 100,
  )–#fmt(
    calc.max(..(L1, L, H, G).map(X => X.ry.other)) / RY * 100,
  )¢ a trip.
/ Parking at one end: The destination space is counted for drivers, and the TTC's commuter lots for
  subway riders (@parking). Every car trip needs a parking space at each end, a driveway, garage, or
  street space at home and a space at work, school, the shops, or a paid lot downtown at the
  destination. A subway trip needs none unless the rider drives to a commuter lot, which about 2% of
  TTC riders do. Parking is not part of the corridor and most of it is not paid for by the person
  parking, but it is still a real cost of making the trip by car. The home end is excluded because a
  household usually keeps its home parking whether or not it commutes by car.

Land under the corridors and under parking, the private costs of collisions (property damage,
insurers' accident benefits), emissions, noise, and travel time are excluded (@excluded).

== Which Year's Riders and Traffic <usage-year>

Costs are from 2024 in every version of this report, while usage is from a single chosen year.
#if not UY.default [*This version uses #UY.year’s usage*, the TTC's subway ridership in #UY.year and
  #road-basis. The default, used in the PDF, is 2019.]

By default all four corridors use pre-pandemic usage, so that they are compared like for like.
Expressway traffic volumes come from counts made in 2015–2019, since MTO publishes counts a few
years late and no 2024 count exists for these stretches. Car occupancy comes from the 2016 cordon
count @dmg-cordon-2022-trends. Subway ridership had not recovered by 2024, with the TTC counting
about #fmt(d.ridership_2019.subway_2024 / 1e6) million subway passengers in 2024 against #fmt(
  d.ridership_2019.subway_2019 / 1e6,
) million in 2019 @ttc-2024-conventional @ttc-2019-conventional#footnote[The TTC's _subway
  passengers_ count each journey once, under the one mode the TTC assigns it to, so they are fewer
  than the subway's boardings.]. The default subway figures therefore pair 2024’s costs with 2019’s
ridership, #pct(d.ridership_2019.subway_vs_2024 - 1) more than 2024’s. TTC service in 2024 was
already at #pct(
  d.ridership_2019.service_2024,
) of its pre-pandemic level, so carrying 2019’s riders would need little more service over the day.
The rush hours are the exception. Line 1's October 2024 schedule, #fmt(L1.trains_per_hour, dec: 0)
trains an hour, carries about #fmt(calc.round(L1.capacity_trains / 1000) * 1000) people an hour at
its busiest point @ttc-service-summary-2024-10-06, against the #fmt(
  L1.peak_riders_range.at(0),
)–#fmt(
  L1.peak_riders_range.at(1),
) it carried before the pandemic @ttc-2018-crowding. 2019's rush would need more trains or more
crowding than 2024's costs pay for.

The web page's year slider shows the same 2024 costs with other years' usage (table below), not each
year's own costs.

/ Subways: Boardings are 2024’s scaled by the ratio of that year's subway passengers to 2024’s
  @ttc-2016-conventional @ttc-2017-conventional @ttc-2018-conventional @ttc-2019-conventional
  @ttc-2020-conventional @ttc-2021-conventional @ttc-2022-conventional @ttc-2023-conventional
  @ttc-2024-conventional @ttc-2025-conventional, keeping 2024’s split between the lines. Fare
  revenue rises and falls with TTC passengers on all modes, so the fare per trip is unchanged.
/ Expressways: Years through 2019 use the pre-pandemic counts, since no count of these stretches
  exists after 2019. The 401’s own counts barely move, as a road at capacity can hardly grow
  (442,900 vehicles a day at Weston Rd in 2008 and 416,500 in 2016 @wiki-401). For 2022, the
  pre-pandemic volumes are scaled by the cordon count. Across the GTHA's strategic screenlines from
  2016 to 2022, expressway auto trips over 13 hours fell 9% in the morning-peak direction and 10% in
  the other, and expressway occupancy fell from 1.15–1.16 to 1.08–1.09 @dmg-cordon-2022-trends.
  Years 2023–2025 have no count and are held at 2022’s level #g("D").
/ 2020 and 2021: Left out. Subway ridership fell to a third of normal, and expressway traffic was
  not counted in a usable way. The 401’s published 2021 counts are higher than 2016’s at every point
  listed @wiki-401, which suggests they were estimated from earlier counts rather than counted.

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
        ttc + (table.cell(colspan: 3, text(fill: luma(110))[left out, not enough expressway data]),)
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
    ) rather than #cad(L1.per_trip_hist, dec: 2), and its net public cost #cad(
      L1.y2024.net_public_trip.hist,
      dec: 2,
    ) rather than #cad(L1.net_public_trip.hist, dec: 2). Line 2’s would be #cad(
      L.y2024.per_trip_hist,
      dec: 2,
    ) rather than #cad(L.per_trip_hist, dec: 2), and its net public cost #cad(
      L.y2024.net_public_trip.hist,
      dec: 2,
    ) rather than #cad(L.net_public_trip.hist, dec: 2).
]
#if UY.road_basis == "counted" [
  - *The expressways have no comparable 2024 figures.* Car occupancy on GTHA expressways had fallen
    to 1.08–1.09 by 2022 @dmg-cordon-2022-trends, and at that rate every expressway figure per
    person would be about 6% higher (@bt-findings).
]

== Normalization to 2026 Dollars <norm>

Every dollar figure is in 2026 Canadian dollars. Most inputs are 2024 budget or actual figures, the
latest full year of accounts, and are raised by the CPI's #fmt(
  (d.dollars.from_2024 - 1) * 100,
  dec: 1,
)% rise from 2024 to 2026 @statcan-18100005-cpi-annual @cpi-monthly-boc. The 2026 index is the
average of the #d.dollars.cpi_months months published so far.

Construction prices have risen faster than prices in general, so past construction spending is
brought to 2024 prices with Ontario's construction price index rather than the CPI, from the year
each section opened, and then raised by the CPI to 2026. The index joins Statistics Canada's highway
construction price index for Ontario, from 1956 to 1993 @statcan-18100096-highway-prices, to the
price of Ontario's investment in roads, bridges, tunnels, and railway lines from 1981
@statcan-36100608-infrastructure. The two agree within #pct(calc.max(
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
such as the Line 2 signalling contract (\$407.7 M in 2026) and Green P's 2025 accounts, are treated
as 2024 figures. This overstates them by 2–5%, which is immaterial at this level of precision.
Amounts quoted from sources in the text keep their own year's dollars and say so.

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

  [Car depreciation and maintenance],
  [—],
  [current],
  [—],
  [CAA's calculator gives current prices only @caa-driving-costs-2025],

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
  [#text(fill: hwy)[401:] Toronto Bypass (Islington–Markham Rd, 37 km), prorated to the 27 km here],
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

The \$200 M recorded for 1966 paid for the whole 10-mile Bloor–Danforth–University project
@ttc-1966-annual-report. The 2-mile University section (Union–St George) is allocated to Line 1 and
the other 8 miles to Line 2. The Gardiner's 10-lane, 4.5 km section west of the Humber was built by
the province as part of the QEW and transferred to Metro in 1997 @wiki-gardiner. Its original cost
is not published, but since it carries the corridor's heaviest traffic it is included as an estimate
at the DVP's cost per lane-km #g("D") and counted as provincial money.

== Transparency Grades <grades>

Every input carries a grade showing whether it comes straight from published data or is an estimate
made for this report.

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
  [Published for the whole TTC or MTO network and split to the line or segment with a simple, stated
    rule (e.g., share of boardings).],

  [#g("C")],
  [*#grade-names.C*],
  [Some published data, but a key share, rate or allocation is a judgment call or comes from
    comparable projects.],

  [#g("D")],
  [*#grade-names.D*],
  [Nothing published for this item. The estimate rests on outside comparables or engineering rules
    of thumb.],
)

A grade describes the figure, not how it was obtained. Several #g("A") figures for the subways, such
as the cost of each Line 1 section and of its signalling, are taken from Wikipedia's citations of
the original reports rather than from the reports themselves @wiki-line1.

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
  [Subways: TTC boardings (@l1-usage, @l2-usage). Expressways: vehicle-km × occupancy ÷ average trip
    length (@h401-usage, @gdvp-usage)],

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
  [Subways: half the stations' usage on a 2019 weekday, riders entering and leaving, transfers
    included (@hourly). Expressways: trips per year ÷ 365 ÷ 0.90, since an average day carries about
    90% of a weekday's traffic. A year holds about #fmt(L1.boardings_M * 1e6 / TR.l1.day) weekdays'
    worth of subway trips but #fmt(H.car_trips_M * 1e6 / TR.h401.day) of expressway trips, as
    transit use falls further at weekends],

  [Peak trips per hour (both directions)],
  ..("l1", "l2", "h401", "gdvp").map(k => [#fmt(calc.round(TR.at(k).peak / 100) * 100) #g("C")]),
  [The highest point of each corridor's trips per hour through an average weekday, each one-way trip
    on the corridor counted once (@fig-hourly). Weekday trips are spread over the day by counted and
    modelled hourly patterns (@hourly)],

  [Maximum capacity at the busiest point (people/hour, both directions)],
  ..(("l1", "A"), ("l2", "B"), ("h401", "C"), ("g427", "C")).map(((k, gr)) => [#fmt(
      calc.round(HR.at(k).capacity_both / 100) * 100,
    ) #g(gr)]),
  [*Subways*: both tracks, each at the line's capacity. Line 1: the scheduled #fmt(L1.capacity) an
    hour through Bloor–Yonge in the a.m. peak, 25.5 trains an hour (every 2 min 21 s) of #fmt(
      calc.round(L1.capacity / 25.5 / 100) * 100,
    ) each @ttc-2019-line1-capacity. Line 2: 25.5 trains an hour in the 2016 a.m. peak
    @ttc-service-summary-2016 × 1,000 passengers per T1 train @ttc-line2-modernization-2024. Its
    range runs down to its 2024 a.m.-peak trains (every #fmt(
      d.time.l2_intervals.am,
      dec: 2,
    ) min) × 6 cars × Line 1's #fmt(L.load_per_car) people per car, #fmt(
      calc.round(L.capacity_trains / 100) * 100,
    ) a direction. *Expressways*: twice what the busier direction passes in its peak hour, since it
    is queued then and each direction can pass as much (@road-capacity); the Gardiner–DVP's is the
    Gardiner's east of Highway 427. The Highway Capacity Manual's (HCM) lane capacity while traffic
    is not queued, about #fmt(H.veh_per_lane_hr) vehicles per lane per hour × #fmt(
      H.occupancy,
      dec: 2,
    ) people per car, would give #fmt(calc.round(H.capacity / 100) * 100) people an hour in one
    direction on the 401 (about 6.5 lanes) and #fmt(calc.round(G.capacity / 100) * 100) on the
    Gardiner and DVP (3 lanes). All figures are rounded to the nearest 100],

  [Distance travelled (passenger-km per year)],
  [#fmt(L1.pkm_M / 1000, dec: 2) B #g("C")],
  [#fmt(L.pkm_M / 1000, dec: 2) B #g("C")],
  [#fmt(H.car_pkm_B, dec: 2) B #g("B")],
  [#fmt(G.car_pkm_B, dec: 2) B #g("B")],
  [Subways: boardings × the average trip. Expressways: car-km × #fmt(H.occupancy, dec: 2) people per
    car, trucks left out (@h401-usage, @gdvp-usage)],

  [Average trip],
  ..((L1, "C"), (L, "C"), (H, "C"), (G, "C")).map(((X, gr)) => [#fmt(X.trip_km, dec: 1) km #g(gr)]),
  [Not published for any corridor. Subways: estimated from the 2016 cordon counts of riders crossing
    into downtown (@hourly). Expressways: fitted to the two Toronto expressways whose trips have
    been measured, the DVP and the 401 (@bt-findings). The ranges are in @fig-glance],

  [CO#sub[2]e per year (total)],
  [≈#sig(L1.co2_t) t (#co2r("l1")) #g("C")],
  [≈#sig(L.co2_t) t (#co2r("l2")) #g("C")],
  [≈#sig(H.co2_cars_t) t cars (#co2r("h401")) + ≈#sig(H.co2_trucks_t) t trucks #g("B")],
  [≈#sig(G.co2_cars_t) t cars (#co2r("gdvp")) + ≈#sig(G.co2_trucks_t) t trucks #g("B")],
  [Ranges are 80% intervals, simulated from the inputs' tested errors (@bt-totals), as in
    @fig-glance. Subways: the line's share of the TTC's 81.4 M subway car-km @ttc-2024-conventional
    × about #fmt(d.subway_kwh.per_car_km, dec: 1) kWh/car-km, from the City's 2023 emissions
    inventory (@bt-findings), + 25% for stations, at Ontario's 2024 grid average of #sig(
      d.grid_g_per_kwh,
    ) g/kWh @taf-ontario-emissions-factors-2025. Expressways: car-km × each road's fuel use at its
    speeds through the day (@road-fuel), plus truck-km × 35 L/100 km, at 2.31 kg/L for gasoline and
    2.68 kg/L for diesel, tailpipe only],

  [CO#sub[2]e per year per rider],
  [#fmt(L1.co2_kg_per_ry) kg #g("C")],
  [#fmt(L.co2_kg_per_ry) kg #g("C")],
  [#fmt(H.co2_kg_per_ry) kg #g("B")],
  [#fmt(G.co2_kg_per_ry) kg #g("B")],
  [CO#sub[2]e per year ÷ rider-years served, cars only on the expressways. Per passenger-km this is
    #sig(L1.co2_g_per_pkm) g (Line 1), #sig(L.co2_g_per_pkm) g (Line 2), #sig(H.co2_g_per_pkm) g
    (401) and #sig(G.co2_g_per_pkm) g (Gardiner–DVP). The subway figures move with the grid.
    Ontario's rose from 29 g/kWh in 2019 to 73 g/kWh in 2024 @taf-ontario-emissions-factors-2025],

  [Land usage (total)],
  [#fmt(L1.land_km2, dec: 2) km² #g("C")],
  [#fmt(L.land_km2, dec: 2) km² #g("C")],
  [#fmt(H.land_km2, dec: 1) km² #g("B")],
  [#fmt(G.land_km2, dec: 1) km² #g("B")],
  [Above-ground land, tunnels left out. The strip averages #fmt(L1.land_km2_per_km * 1000) m wide on
    Line 1, #fmt(L.land_km2_per_km * 1000) m on Line 2, #fmt(H.land_km2_per_km * 1000) m on the 401
    and #fmt(G.land_km2_per_km * 1000) m on the Gardiner–DVP. *Expressways* are measured on the
    City's parcel map @toronto-property-boundaries. Highways are not parcels, so a highway's land is
    the unparcelled land. Each 5 m cell of it goes to the nearest line of the City's street
    centreline file @toronto-centreline (the highway's own carriageways and ramps, or a crossing
    street, railway, river or trail), and the highway keeps the cells within 100 m of its lines.
    This gives the Gardiner #fmt(
      LD.roads.gardiner.central / 100,
      dec: 2,
    ) km² and the DVP #fmt(LD.roads.dvp.central / 100, dec: 2) km². Where the Gardiner is elevated
    over Lake Shore Blvd, the strip is split between the two roads by distance. The range uses a
    30–200 m cutoff and ±5% for the map. *Subways* are measured on the same parcel map and from
    OpenStreetMap @osm. They include yards (Line 1: #yard-names(LD.subways.l1.yards) #fmt(
      LD.subways.l1.yards_ha,
    ) ha; Line 2: #yard-names(LD.subways.l2.yards) #fmt(LD.subways.l2.yards_ha) ha), whose mapped
    outlines match the parcel map within about 5%, the track outside yards and tunnels, and the bus
    terminals at their stations. Track outside yards and tunnels runs #fmt(
      LD.subways.l1.open_route_km,
      dec: 1,
    ) km on Line 1 and #fmt(LD.subways.l2.open_route_km, dec: 1) km on Line 2. Where it runs on the
    TTC's own strip of land between other properties (#fmt(
      LD.subways.l1.own_parcel_route_km.central,
      dec: 1,
    ) and #fmt(LD.subways.l2.own_parcel_route_km.central, dec: 1) km), the whole strip counts. These
    strips are about #fmt(LD.strip_width_m.central) m wide at the median. Where it runs in a road
    median, mostly Line 1's in Allen Road (#fmt(LD.subways.l1.median_route_km, dec: 1) km), it keeps
    the unparcelled land closer to it than to the road, as for the expressways. Where it crosses
    someone else's land, such as a ravine park or station grounds (#fmt(
      LD.subways.l1.other_parcel_route_km.central,
      dec: 1,
    ) and #fmt(LD.subways.l2.other_parcel_route_km.central, dec: 1) km), it gets a strip as wide as
    the TTC's own, #fmt(LD.strip_width_m.central) m (#fmt(LD.strip_width_m.lo)–#fmt(
      LD.strip_width_m.hi,
    ) m). Bridges and viaducts (#fmt(LD.subways.l1.bridge_route_km, dec: 1) and #fmt(
      LD.subways.l2.bridge_route_km,
      dec: 1,
    ) km) get a #LD.bridge_width_m.at(0) m strip (#LD.bridge_width_m.at(1)–#LD.bridge_width_m.at(2)
    m), since the land under them can't be built on. Terminals use their mapped areas. A terminal
    mapped only as a point gets #pct(LD.terminal_share.central) of its station's parcel, the median
    share that mapped terminals take of theirs. The range uses stricter and looser rules for which
    parcels are the TTC's, the spread of the strips' widths and ±5% for the map. Tunnels are left
    out. Commuter lots and drivers' parking are also left out here and are counted in @parking],

  [Land usage per rider per km (cm² per passenger-km)],
  [#sig(L1.land_km2 * 10 / (L1.pkm_M / 1000)) cm² #g("C")],
  [#sig(L.land_km2 * 10 / (L.pkm_M / 1000)) cm² #g("C")],
  [#sig(H.land_km2 * 10 / H.car_pkm_B) cm² #g("C")],
  [#sig(G.land_km2 * 10 / G.car_pkm_B) cm² #g("C")],
  [Land ÷ passenger-km per year. Expressways: the whole road's land, which all its traffic uses,
    over its car occupants' passenger-km],
)

=== Fuel Use by Speed <road-fuel>

#let FS = d.fuel_speed
A car burns more fuel per km in stop-and-go traffic, and more again at high speed. The shape of this
curve is taken from the UK Department for Transport's fuel curve for petrol cars
@tag-data-book-2026[table A1.3.8]. It is fitted to real driving at each _average_ speed, so a low
average speed includes its stops and starts. Fuel use is lowest at about 80 km/h. It is about #fmt(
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
in both directions (MTO's hourly pattern at Milton and Whitby, @hourly). Speeds on the 401 are MTO's
GPS speeds by hour @mto-car-speeds-2016, and on the Gardiner and DVP the City's Bluetooth travel
times by 15 minutes @toronto-bluetooth-2016. The result is #fmt(H.car_L_per_100km, dec: 1) L/100 km
on the 401 and #fmt(
  G.car_L_per_100km,
  dec: 1,
) on the Gardiner–DVP. With no traffic, at 100 km/h all day, both would burn #fmt(
  FS.free_flow_L_per_100km,
  dec: 1,
), so congestion adds about #pct(
  H.car_L_per_100km / FS.free_flow_L_per_100km - 1,
) on the 401 and #pct(G.car_L_per_100km / FS.free_flow_L_per_100km - 1) on the Gardiner–DVP. Both
are below the fleet average because an expressway, even a congested one, is more efficient than the
mix of city and highway driving that the average covers. The same fuel use sets the expressways'
fuel taxes and the drivers' fuel costs (@own-costs). Trucks are left at 35 L/100 km.

== Trips per Hour <hourly>

@fig-hourly-total and @fig-hourly show how many trips each corridor carries in each hour of an
average weekday, and how long a typical trip takes. Each one-way trip on a corridor is counted once,
whatever its length, so a corridor's hours add up to its trips that day. On the expressways these
are drivers plus passengers (about 85% of the people in cars are drivers), and on the subways they
are riders. No agency publishes trips by hour, so each curve spreads a published daily total over an
hourly pattern, counted elsewhere or modelled from older counts. All of the data predates the
pandemic (1990–2019). Travel in 2020–2024 was still recovering and would distort the pattern, so the
curves are for a typical pre-pandemic weekday, not 2024.

- *Subways.* Each line's trips a day are half its stations' usage on a 2019 weekday (riders entering
  and leaving, transfers included), #fmt(calc.round(TR.l1.day / 100) * 100) on Line 1 and #fmt(
    calc.round(TR.l2.day / 100) * 100,
  ) on Line 2 @ttc-subway-ridership-2019 #g("A"). A trip that changes lines counts on each. The two
  lines together count it once: their trips added, × #fmt(LJ.subways.share.at(1), dec: 2), the share
  of the 2016 Transportation Tomorrow Survey's trips on Lines 1 and 2 that are not the second half
  of a change between them #g("B") @dmg-tts-2016 (@journeys). The share is about the same in every
  part of the day. They are spread over the day by the 2016 cordon counts of subway riders entering
  and leaving downtown, counted by the hour from 6 a.m. to 8 p.m. with both directions added
  @dmg-ccdrs #g("B"). Line 1 uses its count entering downtown (both branches), and Line 2 the
  average of its counts crossing the Don and at Bathurst. The hourly counts add up exactly to the
  cordon count's published totals for 6–9 a.m., 3–6 p.m., and 6 a.m.–7 p.m. @ontario-cordon-2016.
- *Subways after 8 p.m.* The 2016 count ends at 8 p.m., so the later hours, until the subway closes
  at about 1:30 a.m., are estimated #g("C"). From 8 to 9 p.m., each direction falls from the hour
  before as much as it did in 1998, the most recent count to go past 8 p.m. @dmg-ccdrs. Line 2 at
  the Don takes the fall at Bathurst, as 1998 has no subway count at the Don. After 9 p.m., the
  hours fall like the subway trips starting in each hour in the 2016 Transportation Tomorrow Survey
  (TTS), a survey of the region's households @dmg-tts-2016.
- *The average subway trip.* Neither line's average trip is published, so it is estimated from the
  cordon counts in two ways and the two are averaged #g("C"). First, a model of the trips between
  each line's stations is built from their usage and the distances between them
  @ttc-subway-ridership-2019 @osm. The longer the trips, the more of them cross the middle of the
  line, so the average trip is set where the model puts as many riders across the cordon as were
  counted on a weekday in 2016 @dmg-ccdrs. This gives #fmt(ST.l1.fit_km, dec: 1) km on Line 1 and
  #fmt(ST.l2.fit_km, dec: 1) km on Line 2, from its counts at the Don and at Bathurst. Second, the
  2016 Transportation Tomorrow Survey records each subway trip's boarding and alighting stations
  @dmg-tts-2016. Its trips put #pct(1 / ST.tts_scaled.l1.weights.at("0600-0859") - 1) more riders
  across the cordon north of downtown than were counted in the a.m. peak, and #pct(
    1 - 1 / ST.tts_scaled.l1.weights.at("0900-1459"),
  ) fewer at midday, so each period's trips are scaled to its count. The scaled survey still
  accounts for fewer trips than the station usage. The rest cannot cross the cordon and are taken to
  be as long as the survey's own trips that do not, which gives #fmt(ST.l1.survey_km, dec: 1) km on
  Line 1 and #fmt(ST.l2.survey_km, dec: 1) km on Line 2. The averages are #fmt(L1.trip_km, dec: 1)
  and #fmt(L.trip_km, dec: 1) km.
- *A check on the fit.* Spread over the day by the cordon counts, the model at these trip lengths
  puts about #k1000(ST.peaks.l1_bloor_yonge_sb.modelled) riders an hour on Line 1 south of
  Bloor–Yonge at the a.m. peak, against the TTC's counted #fmt(L1.peak_riders), and about #k1000(
    ST.peaks.l2_into_yonge_wb.modelled,
  ) on Line 2 westbound into Bloor–Yonge, against about #fmt(ST.peaks.l2_into_yonge_wb.counted)
  @ttc-2018-crowding @ttc-2019-line1-capacity. Eastbound into St George it puts only #k1000(
    ST.peaks.l2_into_st_george_eb.modelled,
  ) against #fmt(ST.peaks.l2_into_st_george_eb.counted), since it misses the riders heading there to
  change to Line 1.
- *The error range.* Unscaled, the survey's trips average #fmt(ST.tts.trip_km.l1, dec: 1) km on Line
  1 and #fmt(ST.tts.trip_km.l2, dec: 1) km on Line 2, since it over-represents commutes into
  downtown. The two estimates disagree in opposite directions on the two lines, the model's being
  the longer on Line 1 and the survey's on Line 2. That disagreement and the TTC's three counts give
  the trip length its error range (@backtest).
- *Expressways.* Each corridor's weekday trips are its trips a year (@h401-usage, @gdvp-usage) ÷ 365
  ÷ 0.90, since an average day carries about 90% of a weekday's traffic. The two expressways
  together count a trip on both once: their trips added, × #fmt(LJ.expressways.share.at(1), dec: 2),
  from the counts of the ramps between the DVP and the 401 (@journeys). They are spread over the day
  like the corridor's passenger-km, so a trip is taken to be the same length at every hour.
  Occupancy by hour, 1.13–1.18 people per car, is from the 2016 GTHA cordon counts on expressways
  @ontario-cordon-2016.
- *401.* A flow model follows each direction section by section between interchanges. Each section
  carries MTO's 2016 daily volume @mto-traffic-volumes #g("A"). The hours at the two ends come from
  MTO's modelled 2012 weekday counts at the nearest 401 stations with data, Milton to the west and
  Whitby to the east @mto-cvs-traffic-counts. In between, the traffic changes at each interchange by
  the City's counts of #FL.n_ramps ramps (1990–2004, scaled to 2016 by MTO's growth there)
  @toronto-traffic-volumes. The ramps that were not counted, such as those to Highways 427, 400, and
  404, carry the rest of MTO's change across the interchange in the highway's own hourly pattern
  there #g("C"). Each direction is run from both ends and the two runs are blended by distance.
- *Gardiner–DVP.* The City's 2001 counts of the Gardiner's main lanes at Islington Avenue, a week
  each way @toronto-traffic-volumes #g("C"). The DVP has no usable count before 2020, so it takes
  the Gardiner's pattern, with southbound as the inbound commute.

Each curve is drawn smooth, with its area over every hour equal to that hour's trips. Its highest
point is the peak trips per hour in @fig-glance-pair and @fig-glance, and its range is described in
@whiskers.

The maximum capacities in @fig-glance-pair and @fig-glance, and the peaks against capacity in
@road-capacity, use the people per hour passing each expressway's busiest points instead.

- *401, Weston Road to Highway 400*, the busiest stretch in Canada: #fmt(416500) vehicles a day in
  2016 by MTO's count @wiki-401, about #fmt(calc.round(HR.h401.daily_vehicles / 1000) * 1000) on a
  weekday, hour by hour from the flow model above #g("C").
- *Gardiner–DVP at three points*, from the City's 2015 tolling study
  @toronto-83671-road-pricing-2015 #g("A"), split half each way. The Gardiner east of Highway 427 is
  the corridor's busiest point, with #fmt(
    HR.g427.daily_vehicles,
  ) vehicles a weekday on #HR.g427.lanes lanes each way. The Gardiner west of Spadina, the elevated
  downtown section and the corridor's bottleneck, carries #fmt(
    HR.gspa.daily_vehicles,
  ) on #HR.gspa.lanes lanes each way, and the DVP north of Bloor #fmt(HR.dvp.daily_vehicles) on
  #HR.dvp.lanes lanes each way. All three take the Gardiner's 2001 pattern at Islington #g("C").

On the subways, the TTC counts the busiest stretches directly. Line 1’s, southbound below
Bloor–Yonge, carried "historical maximums of 28,000 to 30,000 passengers per hour" in the morning
rush, above its scheduled #fmt(L1.capacity) @ttc-2018-crowding @ttc-2019-line1-capacity. Line 2
carried about 22,200 an hour westbound into Yonge and 22,500 eastbound into St George in 2016,
"approaching capacity" with "no sections ... where demand exceeds scheduled capacity"
@ttc-2018-crowding[p. 7]. The TTC later put its morning rush at "more than 23,000 passengers per
hour" @ttc-line2-capacity.

=== Road Capacity and Queues <road-capacity>

An expressway's maximum capacity is its peak-hour throughput. Once traffic queues, the flow is
limited by the narrowest segment, so a congested road has no spare capacity at its peak, even where
it has more lanes. In @fig-glance an expressway's maximum capacity is therefore twice the peak-hour
throughput of its busier direction. For the subways it is the published capacity, which counts
standing riders at the TTC's loading standard. This is Line 1’s scheduled #fmt(L1.capacity) an hour
in each direction and Line 2’s #fmt(L.capacity), 25.5 trains an hour of 1,000 passengers each, with
both directions added (@glance-methods).

Per lane, the Highway Capacity Manual (HCM) gives the highest flow a freeway lane sustains for 15
minutes while traffic is not queued @hcm-7[ch. 12] @hcm-freeway-summary. This is 2,200 + 10 ×
(free-flow speed − 50) cars per lane per hour, with speed in mi/h, up to 2,400, and trucks count as
two cars. Assuming free-flow speeds 10 km/h over the limit, this is about #fmt(
  RC.h401.veh_lane,
) vehicles per lane on the 401 and #fmt(RC.g427.veh_lane) on the Gardiner and DVP, multiplied by the
lanes at each point.

HCM capacity is reached only while traffic is still moving fast. As a road fills, speed hardly drops
at first, and at capacity HCM speeds are still about #fmt(RC.h401.speed_at_capacity) km/h on the 401
and #fmt(RC.g427.speed_at_capacity) km/h on the Gardiner. That is about 80% of the free-flow speed
and above 80% of the limits (#fmt(RC.h401.eighty_pct_limit) and #fmt(
  RC.g427.eighty_pct_limit,
) km/h), so HCM capacity is also the most cars the road can carry while moving at 80% of its limit.
If more cars arrive, a queue forms at the narrowest point. Cars in a queue are closer together but
much slower, so fewer get through each hour. On the QEW, flow leaving a queue ran 6–10% below the
pre-breakdown maximum @hall-agyemang-duah-1991, and a point inside the queue passes even less. A
traffic count therefore never shows a road above its HCM capacity. A full road shows up as low speed
with flow below that capacity, and that flow is the most the road can pass at the time.

The shaded hours in @fig-hourly are the hours when a corridor's busiest point is _queued_, meaning
slower in at least one direction than 80% of its own free-flow speed (its median speed from 10 p.m.
to 5 a.m.). They are based on 2016 speeds on the stretch that contains each point
@toronto-bluetooth-2016 @mto-car-speeds-2016. The point's own free-flow speed is used rather than
the limit so that a stretch held below the limit at every hour by curves and ramps, such as the
Gardiner eastbound at Spadina (about 70–85 km/h even at night), does not read as queued all day.
Along the whole corridors:

- *Gardiner, Islington to Don Roadway* (#fmt(CR.gardiner_eb.km, dec: 1) km): a median of #fmt(
    CR.gardiner_eb.worst_min,
  ) min eastbound at #hm(CR.gardiner_eb.worst_bin) a.m. (#fmt(CR.gardiner_eb.worst_speed) km/h),
  against #fmt(CR.gardiner_eb.free_min) min with the road clear. Just east of the Humber, from Park
  Lawn to Jameson, the median falls to #fmt(calc.min(..CG.segments.B_B1.speed.map(b => b.p50)))
  km/h, and in the 8 a.m. hour that stretch is below 72 km/h in #pct(
    CG.segments.B_B1.slow_share.at(8),
  ) of 5-minute intervals. Westbound, the worst is #fmt(CR.gardiner_wb.worst_min) min at #hm(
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
  )–#(CG.mto.h401_wb.min_hour - 11) p.m., and below 80 km/h in every hour from 7 a.m. to 8 p.m. #g(
    "C",
  ). These come from MTO's GPS sample rather than Bluetooth. On the Gardiner and DVP, that sample
  agrees with the Bluetooth medians within about 10 km/h at the height of the rush hours but reads
  10–40 km/h lower at midday, so the 401’s midday shading is the least certain part of the chart.
  CAA's 2017 study of HERE probe data independently agrees on the peaks @caa-bottlenecks-2017. It
  ranks the 401 from Highway 427 to Yonge Street as Canada's worst bottleneck, with speeds below 50
  km/h in the p.m. peak. It also finds speeds below 50 km/h in both peaks on the DVP and the
  Gardiner (ranked second and fourth), which stay slow through the day.

The Gardiner east of Highway 427 peaks further below its HCM capacity than the 401, though both are
jammed, because it sits upstream of the corridor's bottleneck. Each point's peak spreads its daily
count over an hourly pattern (@hourly), so how close it comes to HCM capacity mostly reflects how
many vehicles each lane carries in a day. The 401 at Weston Road carries about #fmt(
  calc.round(HR.h401.day_veh_lane / 100) * 100,
) vehicles per lane each weekday and peaks at about #pct(HR.h401.peak_share_of_capacity) of HCM
capacity. The Gardiner east of Highway 427 carries only about #fmt(
  calc.round(HR.g427.day_veh_lane / 100) * 100,
) and peaks at about #pct(
  HR.g427.peak_share_of_capacity,
), even though it crawls in both rush hours. East of the Humber the road narrows from five lanes
each way to three. A queue on the wide section can pass only what the narrow section discharges,
plus the traffic that exits before it (Kipling, Islington, Park Lawn, Lake Shore). The wide section
fills with slow cars and passes well under its HCM capacity, yet it has no spare capacity because it
can pass no more than the bottleneck allows. At the bottleneck itself, west of Spadina, the Gardiner
carries about #fmt(
  calc.round(HR.gspa.day_veh_lane / 100) * 100,
) vehicles per lane, like the 401, and peaks at about #pct(HR.gspa.peak_share_of_capacity) of HCM
capacity. The DVP north of Bloor carries about #fmt(calc.round(HR.dvp.day_veh_lane / 100) * 100) per
lane and peaks at about #pct(HR.dvp.peak_share_of_capacity), yet it too is queued in both rush
hours, behind narrower points elsewhere on the parkway.

Two cautions apply. The 401’s hourly pattern starts from MTO stations outside Toronto that rarely
queue, and the Gardiner's is a single week's count from 2001, so the peaks show how large each
road's volume is against its HCM capacity more reliably than in which hours it is queued. A queued
road's real curve is flatter, with a lower peak and fuller shoulders, and the measured speed lines
show when each point is queued. Hourly averages also smooth over the worst 15 minutes.

== The Rider's Own Costs <own-costs>

#let CAR = d.car
#let IP = d.item_prices
The TTC's operating budget pays for the subway's vehicles, energy, and drivers, so the comparison
adds what drivers on the 401 and the Gardiner–DVP pay themselves. _Running costs_ (fuel before tax,
maintenance, and tires) are #cad(H.running_per_km, dec: 2) per vehicle-km on the 401, or #ptrip(
  H.private_ry.marginal,
) per 401 trip. _Full ownership_ adds depreciation and insurance, for #cad(
  H.running_per_km + CAR.ownership_per_km,
  dec: 2,
) per vehicle-km and #ptrip(H.private_ry.full) per 401 trip. The per-trip figures are per person at
#H.occupancy people per car. Toronto and GTA figures are used where they exist, and Ontario ones
otherwise.

#table(
  columns: (1.3fr, 1fr, 2.6fr, 0.4fr),
  align: (left, right, left, center),
  table.header[Item][2026 \$][Source][Grade],
  [Fuel, before tax],
  [#cad(H.fuel_per_km, dec: 3)/km (401)],
  [#fmt(H.car_L_per_100km, dec: 1) L/100 km on the 401 and #fmt(G.car_L_per_100km, dec: 1) on the
    Gardiner–DVP, at their speeds through the day (@road-fuel), at Toronto's 2026 average pump price
    before tax of #fmt(IP.nominal.fuel_pretax_2026 * 100, dec: 1)¢/L over the first
    #IP.nominal.fuel_2026_months months @ontario-fuel-prices, up #pct(IP.rise.fuel - 1) from #fmt(
      IP.nominal.fuel_pretax_2024 * 100,
      dec: 1,
    )¢ in 2024. The on-road fleet average over all driving is #fmt(
      d.fuel_speed.fleet_L_per_100km,
      dec: 1,
    ) L/100 km, back-tested in @bt-findings. Fuel taxes are counted separately (@h401-pay)],
  [#g("B")],

  [Maintenance and tires],
  [#cad(CAR.maintenance_per_km, dec: 3)/km],
  [CAA Driving Costs Calculator for Ontario, the average of the 2025 Corolla, Civic, RAV4 and CR-V
    (middle of each range) at CAA's #fmt(CAR.km_year) km a year. CAA works by province, so there is
    no GTA figure @caa-driving-costs-2025],
  [#g("C")],

  [Depreciation],
  [#cad(CAR.depreciation_year)/yr],
  [The same four cars and source. CAA gives the yearly loss of value at #fmt(CAR.km_year) km a year
    and does not state the period it is spread over @caa-driving-costs-2025],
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
expressway segment (#fmt(H.ry_pkm) km a year on the 401, #fmt(G.ry_pkm) km on the Gardiner–DVP), not
for the car's whole use. Depreciation and insurance are spread over CAA's #fmt(
  CAR.km_year,
) km a year, so a car driven only to commute on the 401 has #pct(
  H.ry_pkm / CAR.km_year,
) of its ownership cost charged to the commute (#pct(G.ry_pkm / CAR.km_year) on the Gardiner–DVP),
shared among its #H.occupancy occupants. This understates the cost for someone who owns a car mainly
for this trip, since insurance and depreciation do not shrink with distance. Driving on city streets
to and from the expressway is not counted, just as walking and feeder buses are not counted for the
subway.

== Parking at One End <parking>

#let PK = d.parking
A driver needs a parking space at the destination. Whoever pays for it, the space is priced the same
way as the corridors, at its construction cost spread evenly over its life with no interest, plus
operation and maintenance. Land is left out, as it is for the corridors themselves (@excluded). At
the Victoria Transport Policy Institute's (VTPI) annualized land values @vtpi-tca-parking-costs,
land would add about #ptrip(H.parking.land_ry) (401) and #ptrip(
  G.parking.land_ry,
) (Gardiner–DVP) per trip.

VTPI's parking calculator gives 2022 US costs by facility type @vtpi-tca-parking-costs. Its annual
construction figures are loan payments at 6% over 20 years, so the construction cost of a space is
worked back from them and spread over an assumed life instead, 20 years for a surface lot and 40 for
a structure or garage #g("D"). In 2026 Canadian dollars a space costs #cad10(
  PK.space_build.suburban_surface,
) to build in a suburban lot, #cad10(PK.space_build.urban_surface) in an urban lot and #cad10(
  PK.space_build.urban_structure,
) in an urban structure. Downtown underground uses Toronto's own figure, the middle of the \$64–100
k a space in Altus Group's cost guides @altus-cost-guide. With operation and maintenance, a space
costs #cad(PK.space_year.suburban_surface) a year in a suburban surface lot, #cad(
  PK.space_year.urban_surface,
) in an urban surface lot, #cad(PK.space_year.urban_structure) in an urban structure and #cad(
  PK.space_year.cbd_underground,
) downtown underground. These are lower than market prices, which also pay for land, financing, and
profit. Downtown monthly parking was around \$316 in 2012 @colliers-parking-2012, about \$5,200 a
year in 2026 dollars. @capital shows what a return on the capital would add.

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

The mix of destinations is assumed #g("D"), with the 401 serving mostly suburban workplaces and the
Gardiner–DVP feeding downtown. Most destination parking is free to the driver. Employers, landlords,
and shops pay for it and pass the cost on through wages, rents, and prices. VTPI estimates that US
drivers pay directly for only about 5% of non-residential parking @vtpi-tca-parking-costs. The
shares paid by drivers here are higher because they are shares of cost, and the downtown and
structured spaces that cost the most are also the ones most often paid for. Drivers are assumed to
pay #pct(PK.paid.cbd_underground) of a downtown underground space's cost, #pct(
  PK.paid.urban_structure,
) of a structure's, #pct(PK.paid.urban_surface) of an urban lot's and #pct(
  PK.paid.suburban_surface,
) of a suburban lot's #g("D"). Unlike the car costs, parking is not prorated by distance, since a
trip needs the whole space however much of it is spent on the expressway. A trip that uses both the
401 and the Gardiner–DVP is counted on each corridor, and so is its space. The averages over both
expressways count such a trip, and its space, once (@journeys).

Subway riders' parking at one end is the TTC's commuter lots. In 2024 the TTC had 12,043 spaces at
17 stations, used by about #fmt(6040) cars a weekday, and only about 2% of subway customers park
there. The lots cost #cad(L.parking.lots_cash_M, dec: 1) M to run, mostly Hydro One licence fees
@ttc-255188-commuter-parking-2025 #g("A"). The City-owned land under them (about #cad(
  L.parking.lots_land_M,
  dec: 1,
) M a year at 3% #g("D")) is left out, like all land. Parkers paid #cad(
  L.parking.lots_revenue_M,
  dec: 1,
) M and the TTC covered the rest. Spread over all subway boardings, that is #cad(
  L.parking.trip,
  dec: 2,
) a trip. The lots' costs and fees are also in the TTC's operating budget, so they are taken out of
its expenses and non-fare revenue before the subway's shares are taken, and counted only here.
Parking at the home end (driveways, garages, residential street parking) is excluded for
every mode (@excluded).

=== Who Pays for Parking <park-pay>

#let TP = PK.tpa
Studies of the full cost of driving count a parking space at what its construction, upkeep, and land
cost, whoever pays, with fees deciding only who pays it. The US social-cost accounts of #cite(
  <delucchi-social-cost-summary>,
  form: "prose",
) count public parking as a public-sector cost and private parking at its resource cost, and treat
parking fees and taxes as payments rather than costs. VTPI @vtpi-tca-parking-costs splits each
space's cost into the part drivers pay directly and the rest, which is bundled into rents, wages, and
prices or paid by governments. #cite(
  <shoup-2005>,
  form: "prose",
) defines the parking subsidy as the cost of a space minus what its user pays. This report follows
that split.

- *The driver* pays fees, which cover most of a downtown space and little of a suburban one.
- *Employers, landlords, and shops* pay for the "free" parking at workplaces, malls, and apartment
  buildings.
- *The City* runs Toronto's public parking through the Toronto Parking Authority (Green P), with
  about #fmt(TP.spaces / 1000) k spaces, around 40 k off-street and 21 k at street meters
  @toronto-2026-budget-tpa. In 2025 it took in #cad(TP.revenue / 1e6, dec: 1) M from parking, or
  #cad(TP.fee_per_space) per space. After all its costs, including #cad(
    TP.property_tax / 1e6,
    dec: 1,
  ) M of property tax paid to the City, it returned a #cad(TP.dividend / 1e6, dec: 1) M dividend
  @tpa-2025-annual-report #g("A"). On the City's books public parking makes money, #cad(
    -TP.net_cash_per_space,
  ) per space a year counting the dividend and the property tax. Leaving out property tax, which is
  a payment to the City and not a cost, a Green P space costs #cad(TP.resource_per_space) a year to
  run against #cad(TP.fee_per_space) in fees, so the City gains about #cad(
    -TP.net_resource_per_space,
  ) per space either way. Its books charge nothing for the City land under the lots or the road
  space under the meters. Land is left out here for every corridor. Counted at VTPI's urban rate
  (about #cad(TP.land_per_space) a space-year #g("D")), it would turn the City's gain into a cost of
  about #cad(TP.net_resource_with_land) per space.

#figure(
  {
    let W = 300pt
    charttitle([Who pays for parking at one end], [2026 \$ per one-way trip, cost without land; the
      City's part is after the fees it collects])
    let parts(X) = {
      let b = X.parking.by_ry
      let t = X.parking.ry
      // drivers' fees net of any City surplus (fees above the cost of City-run spaces)
      let drv = X.parking.at("driver_covers_ry", default: b.driver)
      (
        (v: drv / t, fill: c-rider, name: "Driver", val: ptrip(drv)),
        (
          v: b.bundled / t,
          fill: c-park,
          name: "Employers, landlords, shops",
          val: ptrip(b.bundled),
        ),
        (v: calc.max(b.city, 0) / t, fill: c-city, name: "City / TTC", val: ptrip(b.city)),
      ).filter(p => p.v > 0)
    }
    set align(left)
    v(14pt)
    grid(
      columns: (78pt, auto, 1fr),
      row-gutter: 18pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon, left + horizon),
      barlabel[#cname(hwy)[401]], bar(parts(H), W), endlabel[#ptrip(H.parking.ry)],
      barlabel[#cname(gdc)[Gardiner–DVP]], bar(parts(G), W), endlabel[#ptrip(G.parking.ry)],
      barlabel[#cname(ttc)[Subways]], bar(parts(L), W), endlabel[#ptrip(L.parking.ry)],
    )
  },
  caption: [Shares of the cost of one trip's parking at one end, without land, by who pays. For
    drivers this is a space at the destination, of which #pct(H.parking.public_share) (401) and
    #pct(G.parking.public_share) (Gardiner–DVP) are assumed to be City-run #g("D"). For subway
    riders it is the TTC's commuter lots, spread over all subway trips. Green P's fees more than
    cover its spaces, so the City has no share of the drivers' bars. Part of what drivers pay is a
    City surplus of #ptrip(H.parking.city_surplus_ry) (401) and #ptrip(G.parking.city_surplus_ry)
    (Gardiner–DVP) per trip, which is not shown. The TTC's lots lose #ptrip(
      L.parking.city_cash_ry,
    ) per trip.

    Sources: parking costs @vtpi-tca-parking-costs @altus-cost-guide @colliers-parking-2012; who pays
    @delucchi-social-cost-summary @shoup-2005; the Toronto Parking Authority (Green P)
    @tpa-2025-annual-report @toronto-2026-budget-tpa; the TTC's commuter lots
    @ttc-255188-commuter-parking-2025.],
) <fig-park-pay>

The fees the City collects more than cover its parking costs, and the City's share is small either
way. For a 401 commuter the City gains about #ptrip(H.parking.city_surplus_ry) per trip (#ptrip(
  -H.parking.city_cash_ry,
) on its own cash books), against #ptrip(H.parking.ry) for the space as a whole. Counting the City's
land would turn that into a cost of about #ptrip(
  H.parking.public_share * TP.net_resource_with_land / H.occupancy,
) a trip. Most destination parking is private and "free". Employers, landlords, and shops pay for it,
and so does everyone who pays their rents and prices, drivers or not. None of this enters the
corridors' net public cost. It appears only in the all-in cost.

]

#show: standalone.with(5)
#body
