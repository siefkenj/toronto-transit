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
      - Fuel (before taxes)
      - Maintenance and tires
      - Parking fees at your destination

      Parking fees include Green P and private lots. The cost of buying and insuring a car is shown
      as a separate category, but left out of the totals---many people own a car for reasons other
      than their daily commute. Fuel taxes, and what the City makes on Green P parking beyond the
      cost of its spaces, go into general revenue rather than back into the expressways, so they are
      also shown separately and left out of the totals.
  / #text(fill: c-tax)[Indirect cost (taxes)]: Taxes you paid that the government contributes
    towards your trip.
    - Construction
    - Renewal
    - Operations
    - Other (policing, fire calls, public health care costs related to expressway/subway injuries, and
      other minor costs)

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

      Sources: the TTC's operating statistics, financial update, and capital plan
      @ttc-2024-conventional @ttc-2024-boardings @ttc-2024-yearend-254429
      @ttc-2024-budget-capital-plan and commuter parking strategy @ttc-255188-commuter-parking-2025;
      construction and train costs @ttc-1966-annual-report @cbc-line2-trains @munro-2026-07-hitachi;
      policing, fire, and injury costs @ttc-254416-special-constable-2024
      @toronto-tps-program-summary-2024 @toronto-242354-fire-budget-2024
      @pho-cost-of-injury-ontario-2024; Statistics Canada price indexes @statcan-18100005-cpi-annual
      @statcan-18100096-highway-prices @statcan-36100608-infrastructure, Statistics Canada Open
      Licence.
    ],
  ) <fig-trip-funding>

  #funding-table("subway")

  An average subway trip has an all-in cost of #ptrip(SUB.allin), which is calculated assuming a
  #fmt(sub-trip-km, dec: 1) km trip length and about #pct(LJ.subways.factor.at(1) - 1) of trips
  transferring between lines. While a subway fare is \$3.30, monthly passes, discounted
  fares, and free rides for children bring that down to #cad(FA.per_journey, dec: 2) for an average trip. After
  accounting for transfers, #ptrip(SUB.direct-parts.first().at(1)) is counted towards a subway
  journey. The average trip costs more than a trip on either line alone (#ptrip(
    fund("l1").allin,
  ) and #ptrip(fund("l2").allin)), since a trip that uses both lines is counted once and carries the
  costs of both (@journeys).

  Taxes pay for most of a subway trip, and fares a little under a third (@fig-trip-funding), with the
  TTC's non-fare revenue (advertising, station rents, and the like) contributing #pct(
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
    caption: [A breakdown of costs for one trip by expressway, per car occupant. Fuel, maintenance,
      and parking fees are combined with indirect costs and outside money to give the total cost of
      a trip. The full cost of owning a car, and the fuel taxes and Green P surplus that go to
      general revenue, are left out of the totals. A breakdown of how that money is spent is shown
      at the bottom of each graphic.

      Sources: the Ministry of Transportation's estimates and tenders @mto-estimates-2024-25
      @mto-central-region-2023 @mto-tenders-2025-q4 and the Ontario budget @ontario-budget-2025-ch3;
      the City of Toronto (Gardiner–DVP) @toronto-243004-gas-tax
      @toronto-news-gardiner-acceleration; car running costs and insurance @caa-driving-costs-2025
      @fsra-average-premium and fuel prices and taxes @ontario-fuel-prices @ontario-budget-2025-ch1b
      @cra-excise-rates; parking @tpa-2025-annual-report @toronto-2026-budget-tpa
      @vtpi-tca-parking-costs @altus-cost-guide @colliers-parking-2012; policing, fire, and injury
      costs @ttc-254416-special-constable-2024 @toronto-tps-program-summary-2024
      @toronto-242354-fire-budget-2024 @pho-cost-of-injury-ontario-2024; Statistics Canada price
      indexes @statcan-18100005-cpi-annual @statcan-18100096-highway-prices
      @statcan-36100608-infrastructure, Statistics Canada Open Licence.
    ],
  ) <fig-trip-funding-road>

  #funding-table("road")

  An average expressway trip has an all-in cost of #ptrip(EXP.allin) per car occupant. This assumes
  #H.occupancy people per car and a trip length of #fmt(exp-trip-km, dec: 1) km. The cost of buying
  and insuring a car would add another #cad(EXP.own / RY, dec: 2) a trip.

  // REVIEW on re-run: "about half" and "a little over a third" (EXP.direct and EXP.ext over EXP.allin; 48% and 38% as
  // of this writing).
  Drivers pay for about half of an expressway trip themselves, and outside money a little over a
  third (@fig-trip-funding-road), with taxes contributing #pct(EXP.tax / EXP.allin). Outside money
  includes the parking space at the destination, which employers, landlords, and shops pay for.
  Drivers also pay #ptrip(EXP.gen-rev) a trip in fuel taxes and in Green P fees beyond what the
  City's spaces cost, but that money goes into general revenue, not the expressways, so it does not
  reduce what taxes pay for them.

  The road budget is a small share of the all-in cost, but differs substantially between the two
  expressways, from #ptrip(FH.budget) per trip on the 401 to #ptrip(FG.budget) on the Gardiner–DVP.
  The difference is mainly the Gardiner–DVP's age and high rehabilitation costs.

  == Comparing Costs <by-corridor>

  // The totals (Lines 1 + 2 against 401 + Gardiner–DVP) and the four corridors one by one, as in @usage-agg.
  #toggle-section(
    "costs",
    [Show each corridor],
    [Show the totals],
    [
      #figure(
        glance-pay-chart(pair: true),
        caption: [Cost per trip on the subways (Lines 1 + 2) and the expressways (401 +
          Gardiner–DVP). Uncertainty ranges are shown with each estimate (@whiskers).

          Note: a single trip that uses both subway lines or both expressways is counted once
          (@journeys).

          Sources: the TTC's operating statistics, financial update, and capital plan
          @ttc-2024-conventional @ttc-2024-boardings @ttc-2024-yearend-254429
          @ttc-2024-budget-capital-plan and commuter parking strategy
          @ttc-255188-commuter-parking-2025; construction and train costs @ttc-1966-annual-report
          @cbc-line2-trains @munro-2026-07-hitachi; the Ministry of Transportation's estimates and
          tenders @mto-estimates-2024-25 @mto-central-region-2023 @mto-tenders-2025-q4 and the
          Ontario budget @ontario-budget-2025-ch3; the City of Toronto (Gardiner–DVP)
          @toronto-243004-gas-tax @toronto-news-gardiner-acceleration; car running costs and
          insurance @caa-driving-costs-2025 @fsra-average-premium and fuel prices and taxes
          @ontario-fuel-prices @ontario-budget-2025-ch1b @cra-excise-rates; parking
          @tpa-2025-annual-report @toronto-2026-budget-tpa @vtpi-tca-parking-costs @altus-cost-guide
          @colliers-parking-2012; policing, fire, and injury costs
          @ttc-254416-special-constable-2024 @toronto-tps-program-summary-2024
          @toronto-242354-fire-budget-2024 @pho-cost-of-injury-ontario-2024; Statistics Canada price
          indexes @statcan-18100005-cpi-annual @statcan-18100096-highway-prices
          @statcan-36100608-infrastructure, Statistics Canada Open Licence.],
      ) <fig-cost-pair>

      #glance-pay-chart(
        pair: true,
        table: true,
        columns: (2fr, 1.2fr, 1.4fr),
        header: (
          [Per trip, 2026 \$],
          text(fill: ttc)[Subways],
          text(fill: hwy)[Expressways],
        ),
      )

      // REVIEW on re-run: "somewhat less than" (EXP.allin over SUB.allin; 13% less as of this writing), and the
      // two ranges overlap (the subways' ±29% against the expressways' $4.48–$7.36).
      All in, a trip on the expressways costs somewhat less than one on the subways, though the
      difference is smaller than the uncertainty of either estimate. However, with the
      cost of owning a car included, a car journey costs significantly more than one by
      subway.

      A big difference between expressway and subway journeys is the portion directly paid by the
      rider. Taxes pay #ptrip(SUB.tax) of a subway trip (#pct(SUB.tax / SUB.allin)), about #fmt(
        SUB.tax / EXP.tax,
        dec: 1,
      ) times as much as for an expressway trip, while drivers + employers/landlords/shops pay for
      most of an expressway trip.
    ],
    [
      #figure(
        glance-pay-chart(),
        caption: [Cost per trip on each subway (Line 1, Line 2) and each expressway (401,
          Gardiner–DVP). Uncertainty ranges are shown with each estimate (@whiskers).

          Note: a single trip that uses both subway lines or both expressways contributes to each
          subway/expressway's totals (@journeys).

          Sources: the TTC's operating statistics, financial update, and capital plan
          @ttc-2024-conventional @ttc-2024-boardings @ttc-2024-yearend-254429
          @ttc-2024-budget-capital-plan and commuter parking strategy
          @ttc-255188-commuter-parking-2025; construction and train costs @ttc-1966-annual-report
          @cbc-line2-trains @munro-2026-07-hitachi; the Ministry of Transportation's estimates and
          tenders @mto-estimates-2024-25 @mto-central-region-2023 @mto-tenders-2025-q4 and the
          Ontario budget @ontario-budget-2025-ch3; the City of Toronto (Gardiner–DVP)
          @toronto-243004-gas-tax @toronto-news-gardiner-acceleration; car running costs and
          insurance @caa-driving-costs-2025 @fsra-average-premium and fuel prices and taxes
          @ontario-fuel-prices @ontario-budget-2025-ch1b @cra-excise-rates; parking
          @tpa-2025-annual-report @toronto-2026-budget-tpa @vtpi-tca-parking-costs @altus-cost-guide
          @colliers-parking-2012; policing, fire, and injury costs
          @ttc-254416-special-constable-2024 @toronto-tps-program-summary-2024
          @toronto-242354-fire-budget-2024 @pho-cost-of-injury-ontario-2024; Statistics Canada price
          indexes @statcan-18100005-cpi-annual @statcan-18100096-highway-prices
          @statcan-36100608-infrastructure, Statistics Canada Open Licence.],
      ) <fig-cost>

      #glance-pay-chart(
        table: true,
        columns: (1.9fr, 1fr, 1fr, 1fr, 1fr),
        header: (
          [Per trip, 2026 \$],
          text(fill: l1c)[Line 1],
          text(fill: ttc)[Line 2],
          text(fill: hwy)[Highway 401],
          text(fill: gdc)[Gardiner–DVP],
        ),
      )
    ],
    detail-title: [By Corridor],
  )

  See @totals for how these costs are calculated.

]

#show: standalone.with(3)
#body
