// Section 3: Commuter Costs.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

  = Commuter Costs <costs>

  A trip on the subway or expressway has direct costs (e.g., fares, fuel, parking) and indirect
  costs (e.g., taxes). This report considers the following costs.

  / #text(fill: c-direct)[Direct cost]: What you directly pay to transit.
    / #cname(ttc)[Subway]:
      - Your fare
      - Commuter lot fee (if you use one)

      Your fare is the subway's share of the average fare for a whole journey (@costs-subway).

    / #cname(hwy)[Expressway]:
      - Fuel (including fuel tax)
      - Maintenance and tires
      - Parking fees at your destination

      Parking fees include Green P and private lots. The cost of buying and insuring a car is shown
      as a separate category, but left out of the totals---many people own a car for reasons other
      than their daily commute.
  / #text(fill: c-tax)[Indirect cost (taxes)]: Taxes you paid that the government contributes
    towards your trip.
    - Construction
    - Renewal
    - Operations
    - Other (policing, fire calls, public health care costs related expressway/subway injuries, and
      other minor costs.)

    Construction costs are based on inflation-adjusted figures from when infrastructure was built,
    and will usually under-estimate what it would cost to rebuild.
  / #text(fill: c-ext)[Outside money]: What businesses provide.
    / #cname(ttc)[Subway]:
      - Advertising
      - Rents from station tenants
    / #cname(hwy)[Expressway]: "free" parking provided by employers or businesses.

  @fig-trip-funding and @fig-trip-funding-road show the cost breakdown of each type of trip,
  categorizing each source of money along with how it is spent. When considering both subways or
  both expressways together, trip costs are split based on how much of the journey was spent on each
  corridor (estimated, since good data on trip transfers is limited).

  == Subway Costs <costs-subway>

  #figure(
    toggle(
      "lines",
      [Show each line],
      [Show the average],
      funding-panels(
        [One Trip by Subway: Cost Breakdown],
        [2026 \$ CAD (assuming #pct(SUB.weights.l1) Line 1 and #pct(SUB.weights.l2) Line 2 usage)],
        front: true,
        per-trip: true,
        narrow: true,
        only: "subway",
      ),
      funding-panels(
        [One Trip on Line 1 or Line 2: Cost Breakdown],
        [2026 \$ CAD],
        by-corridor: true,
        front: true,
        per-trip: true,
        narrow: true,
        only: "subway",
      ),
    ),
    caption: [A breakdown of costs for one trip by subway. A portion of the average fare (prorated
      based on transfers) as well as money spent on park-and-ride lots (#ptrip(
        SUB.direct - SUB.direct-parts.first().at(1),
      ) per trip) is combined with indirect costs and outside money to give the total cost of a
      trip. A breakdown of how that money is spent is shown at the bottom of each graphic.

      Sources: the TTC's operating statistics, financial update and capital plan
      @ttc-2024-conventional @ttc-2024-boardings @ttc-2024-yearend-254429
      @ttc-2024-budget-capital-plan and commuter parking strategy @ttc-255188-commuter-parking-2025;
      construction and train costs @ttc-1966-annual-report @cbc-line2-trains @munro-2026-07-hitachi;
      policing, fire and injury costs @ttc-254416-special-constable-2024
      @toronto-tps-program-summary-2024 @toronto-242354-fire-budget-2024
      @pho-cost-of-injury-ontario-2024; Statistics Canada price indexes @statcan-18100005-cpi-annual
      @statcan-18100096-highway-prices @statcan-36100608-infrastructure, Statistics Canada Open
      Licence.
    ],
  ) <fig-trip-funding>

  An average subway trip has an all-in cost of #ptrip(SUB.allin), which is calculated assuming a
  #fmt(sub-trip-km, dec: 1) km trip length and about #pct(LJ.subways.factor.at(1) - 1) of trips
  transferring between lines. While a subway fare is \$3.30, commuter passes, weekly maximums, and
  senior discounts bring that down to #cad(FA.per_journey, dec: 2) for an average trip. After
  accounting for transfers, #ptrip(SUB.direct-parts.first().at(1)) is counted towards a subway
  journey.

  Taxes pay for most of a subway trip, and fares a little over a third (@fig-trip-funding), with the
  TTC's non-fare revenue (advertising, station rents and the like) contribute #pct(
    SUB.ext / SUB.allin,
  ).

  Operations take a little over half of the subway's budget and renewal most of the rest.
  Construction is a small share because the lines were mostly built decades ago, at far lower
  construction costs than today's (@totals).


  == Expressway Costs <costs-road>

  #figure(
    toggle(
      "roads",
      [Show each expressway],
      [Show the average],
      funding-panels(
        [One Trip by Expressway: Cost Breakdown],
        [2026 \$ CAD (per car occupant, assuming #pct(EXP.weights.h401) 401 and #pct(
            EXP.weights.gdvp,
          ) Gardiner–DVP usage)],
        front: true,
        per-trip: true,
        narrow: true,
        only: "road",
      ),
      funding-panels(
        [One Trip by Expressway, Corridor by Corridor: Cost Breakdown],
        [2026 \$ CAD (per car occupant)],
        by-corridor: true,
        front: true,
        per-trip: true,
        narrow: true,
        only: "road",
      ),
    ),
    caption: [A breakdown of costs for one trip by expressway, per car occupant. Fuel, maintenance
      and parking fees are combined with indirect costs and outside money to give the total cost of
      a trip. The full cost of car ownership is is left out of the totals. A breakdown of how that
      money is spent is shown at the bottom of each graphic.

      Sources: the Ministry of Transportation's estimates and tenders @mto-estimates-2024-25
      @mto-central-region-2023 @mto-tenders-2025-q4 and the Ontario budget @ontario-budget-2025-ch3;
      the City of Toronto (Gardiner–DVP) @toronto-243004-gas-tax
      @toronto-news-gardiner-acceleration; car running costs and insurance @caa-driving-costs-2025
      @fsra-average-premium and fuel prices and taxes @ontario-fuel-prices @ontario-budget-2025-ch1b
      @cra-excise-rates; parking @tpa-2025-annual-report @toronto-2026-budget-tpa
      @vtpi-tca-parking-costs @altus-cost-guide @colliers-parking-2012; policing, fire and injury
      costs @ttc-254416-special-constable-2024 @toronto-tps-program-summary-2024
      @toronto-242354-fire-budget-2024 @pho-cost-of-injury-ontario-2024; Statistics Canada price
      indexes @statcan-18100005-cpi-annual @statcan-18100096-highway-prices
      @statcan-36100608-infrastructure, Statistics Canada Open Licence.
    ],
  ) <fig-trip-funding-road>

  An average expressway trip has an all-in cost of #ptrip(EXP.allin) per car occupant. This assumes
  #H.occupancy people per car and an average trip length of #fmt(exp-trip-km, dec: 1) km. The cost
  of buying and insuring a car, left out of the totals, would add another #cad(EXP.own / RY, dec: 2)
  a trip.

  Drivers pay for a little over half of an expressway trip themselves, and outside money a little
  over a third (@fig-trip-funding-road), with taxes contributing #pct(EXP.tax / EXP.allin). Outside
  money includes the parking space at the destination, which employers, landlords and shops pay for.

  Parking takes about #pct(EXP.park / EXP.allin) of the money spent on a trip and running the car
  about #pct(EXP.car / EXP.allin). The road itself is a small share.

  - *On the 401, what drivers pay governments nearly covers what they spend.* The road costs #ptrip(
      TFH.corridor,
    ) per trip. Fuel taxes (#ptrip(TFH.fuel_taxes)) and Green P fees above the cost of its spaces
    (#ptrip(TFH.park_fees_pub - TFH.park_from_pub)) leave #ptrip(FH.tax) to be paid from taxes. This
    depends on two things. Fuel taxes go into general revenue, and only the Ontario part (#ptrip(
      H.tax_ry.car_prov,
    )) reaches the government that pays for the road (@h401-pay). Leaving out the federal excise
    would raise the amount paid from taxes to #ptrip(FH.tax + H.tax_ry.car_fed). Green P's books
    also charge nothing for the City land under its spaces (@park-pay), and counting that land would
    raise it to #ptrip(
      FH.tax + H.parking.public_share * d.parking.tpa.land_per_space / H.occupancy,
    ).
  - *On the Gardiner–DVP, taxes still pay #ptrip(FG.tax) per trip* because its rehabilitation costs
    far more than drivers pay back.

  The trucks' share of the roads, land and the home parking space are left out. See @own-costs for
  details.

  == By Corridor <headline>

  Counting the car and parking, a trip on the expressways costs as much as one on the subway or
  more, but most of the driving cost is paid privately by drivers, employers, landlords and shops.
  The table below gives each corridor's cost per trip, with a year of commuting at the end.
  @fig-glance2 adds how uncertain each figure is and how long a trip takes, and @fig-payers splits
  each corridor's cost by the government that pays it.

  The table's _net public cost_ is calculated differently from the indirect cost in
  @fig-trip-funding and @fig-trip-funding-road. It counts only fares and the TTC's own revenue as
  offsets, so the roads' whole cost appears as public, while the figures above reduce the indirect
  cost by every payment to a public body, earmarked or not.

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
    [#indent paid from the TTC's own revenue (ads, parking, rents)],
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
  )

  #text(size: 9pt, fill: luma(80))[Values are shown to the cent or dollar so the arithmetic can be
    followed. The _likely ranges_ come from testing the estimating methods against published values
    (@backtest). There is an 80% chance the true value lies in the range if the estimates miss as
    often and by as much as they did in those tests. The 401’s range is the widest because its
    renewal and upkeep are priced by rules that test poorly (@bt-findings).]

  #figure(
    glance-cost-chart(),
    caption: [Cost and travel time of the four corridors. #gl-cost-caption

      Sources: the TTC's operating statistics, financial update and capital plan
      @ttc-2024-conventional @ttc-2024-boardings @ttc-2024-yearend-254429
      @ttc-2024-budget-capital-plan and commuter parking strategy @ttc-255188-commuter-parking-2025;
      construction and train costs @ttc-1966-annual-report @cbc-line2-trains @munro-2026-07-hitachi;
      the Ministry of Transportation's estimates and tenders @mto-estimates-2024-25
      @mto-central-region-2023 @mto-tenders-2025-q4 and the Ontario budget @ontario-budget-2025-ch3;
      the City of Toronto (Gardiner–DVP) @toronto-243004-gas-tax
      @toronto-news-gardiner-acceleration; car running costs and insurance @caa-driving-costs-2025
      @fsra-average-premium and fuel prices and taxes @ontario-fuel-prices @ontario-budget-2025-ch1b
      @cra-excise-rates; parking @tpa-2025-annual-report @toronto-2026-budget-tpa
      @vtpi-tca-parking-costs @altus-cost-guide @colliers-parking-2012; policing, fire and injury
      costs @ttc-254416-special-constable-2024 @toronto-tps-program-summary-2024
      @toronto-242354-fire-budget-2024 @pho-cost-of-injury-ontario-2024; travel times from TTC
      schedules and 2016 speed data @ttc-service-summary-2024-10-06 @mto-car-speeds-2016
      @toronto-bluetooth-2016; Statistics Canada price indexes @statcan-18100005-cpi-annual
      @statcan-18100096-highway-prices @statcan-36100608-infrastructure, Statistics Canada Open
      Licence.],
  ) <fig-glance2>

  #figure(
    {
      let W = 290pt
      charttitle([Who pays for one trip], [Bar length = share of each corridor's cost · amounts in
        2026 \$ per one-way trip])
      let t = L.ry.total_hist
      let ht = H.ry.total_hist
      set align(left)
      v(8pt)
      grid(
        columns: (78pt, auto, 1fr),
        row-gutter: 16pt,
        column-gutter: 6pt,
        align: (right + horizon, left + horizon, left + horizon),
        barlabel[#cname(l1c)[Line 1]],
        bar(
          (
            (
              v: L1.pay_ry.riders / L1.ry.total_hist,
              fill: c-rider,
              name: "Riders (fares)",
              val: ptrip(L1.pay_ry.riders),
            ),
            (
              v: L1.pay_ry.city / L1.ry.total_hist,
              fill: c-city,
              name: "City of Toronto (+ York Region)",
              val: ptrip(L1.pay_ry.city),
            ),
            (
              v: L1.pay_ry.prov / L1.ry.total_hist,
              fill: c-ont,
              name: "Ontario",
              val: ptrip(L1.pay_ry.prov),
            ),
            // (too narrow to label: named in the end label)
            (v: L1.pay_ry.fed / L1.ry.total_hist, fill: c-can),
            (
              v: L1.pay_detail_ry.op_ancillary / L1.ry.total_hist,
              fill: c-rider.lighten(45%),
              name: "TTC revenue " + ptrip(L1.pay_detail_ry.op_ancillary) + " · other public",
              val: ptrip(L1.pay_ry.other - L1.pay_detail_ry.op_ancillary),
              tc: c-rider.darken(50%),
            ),
            (
              v: (L1.pay_ry.other - L1.pay_detail_ry.op_ancillary) / L1.ry.total_hist,
              fill: c-other,
            ),
          ),
          W,
        ),
        endlabel[#ptrip(L1.ry.total_hist) \ #text(6.8pt, weight: "regular", fill: luma(60))[Canada
            #ptrip(
              L1.pay_ry.fed,
            )]],

        barlabel[#cname(ttc)[Line 2]],
        bar(
          (
            (
              v: L.pay_ry.riders / t,
              fill: c-rider,
              name: "Riders (fares)",
              val: ptrip(L.pay_ry.riders),
            ),
            (
              v: L.pay_ry.city / t,
              fill: c-city,
              name: "City of Toronto",
              val: ptrip(L.pay_ry.city),
            ),
            (v: L.pay_ry.prov / t, fill: c-ont, name: "Ontario", val: ptrip(L.pay_ry.prov)),
            (v: L.pay_ry.fed / t, fill: c-can, name: "Canada", val: ptrip(L.pay_ry.fed)),
            (
              v: L.pay_detail_ry.op_ancillary / t,
              fill: c-rider.lighten(45%),
              name: "TTC revenue " + ptrip(L.pay_detail_ry.op_ancillary) + " · other public",
              val: ptrip(L.pay_ry.other - L.pay_detail_ry.op_ancillary),
              tc: c-rider.darken(50%),
            ),
            (v: (L.pay_ry.other - L.pay_detail_ry.op_ancillary) / t, fill: c-other),
          ),
          W,
        ),
        endlabel[#ptrip(t)],

        barlabel[#cname(hwy)[401 (car occupant)]],
        bar(
          (
            (
              v: H.tax_ry.car_prov / ht,
              fill: c-ont2,
              name: "Ontario (gas tax)",
              val: ptrip(H.tax_ry.car_prov),
              tc: c-ont.darken(45%),
            ),
            (
              v: (ht - H.tax_ry.car_prov) / ht,
              fill: c-ont,
              name: "Ontario (other general revenue)",
              val: ptrip(ht - H.tax_ry.car_prov),
            ),
          ),
          W,
        ),
        endlabel[#ptrip(ht)],

        barlabel[#cname(gdc)[Gardiner–DVP]],
        bar(
          (
            (
              v: G.tax_ry.car_prov / G.ry.total_hist,
              fill: c-ont2,
              name: "Ont. (gas tax)",
              val: ptrip(G.tax_ry.car_prov),
              tc: c-ont.darken(45%),
            ),
            (
              v: (G.pay_ry.prov - G.tax_ry.car_prov) / G.ry.total_hist,
              fill: c-ont,
              name: "Ontario (2024 New Deal transfer; most of original construction)",
              val: ptrip(G.pay_ry.prov - G.tax_ry.car_prov),
            ),
            (
              v: G.pay_ry.city / G.ry.total_hist,
              fill: c-city,
              name: "City",
              val: ptrip(G.pay_ry.city),
            ),
          ),
          W,
        ),
        endlabel[#ptrip(G.ry.total_hist)],

        [],
        bar(
          (
            (
              v: H.tax_ry.car_fed / ht,
              fill: c-can.lighten(60%),
              dashed: true,
              name: "Federal excise drivers also pay",
              val: ptrip(H.tax_ry.car_fed),
              tc: c-can.darken(45%),
            ),
          ),
          W,
        ),
        text(font: "Fira Sans", size: 7.5pt, fill: luma(70))[← 401 drivers' federal excise; Ottawa
          spends \$0 on either road],
      )
    },
    caption: [Who pays for a trip on each corridor, as shares of its cost (historical basis). Bars
      are the same length because they show shares, with each total in dollars at the right.

      Line 1’s rider share includes #ptrip(L1.pay_detail_ry.hist_riders) of 1950s construction paid
      from TTC fares. "TTC revenue" is the TTC's own non-fare income (advertising, rents), which
      like fares is not public money. "Other public" is TTC reserves and minor capital sources. For
      the roads, "Ontario (gas tax)" is the part of Ontario's spending matched by these drivers' own
      Ontario gas tax. The Gardiner–DVP was City-owned in 2024, but Ontario's New Deal transfer
      (\$204.4 M) covered almost all of that year's costs ahead of the 2027 upload
      @toronto-288630-gardiner-dvp-transfer-2026. #fare-note

      Sources: the TTC's financial update and capital plan @ttc-2024-yearend-254429
      @ttc-2024-budget-capital-plan and historical funding @ttc-1966-annual-report @cbc-line2-trains
      @toronto-ccbf; the Ontario budget and the Ministry of Transportation's estimates
      @ontario-budget-2025-ch1b @ontario-budget-2025-ch3 @mto-estimates-2024-25; federal and Ontario
      fuel taxes @cra-excise-rates @cra-fuel-charge-rates; the City of Toronto (Gardiner–DVP)
      @toronto-288630-gardiner-dvp-transfer-2026 @toronto-247388-upload-reallocation.],
  ) <fig-payers>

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
    low end cuts its transfers by that much. A rider changing lines at Bloor–Yonge, St George or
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

]

#show: standalone.with(3)
#body
