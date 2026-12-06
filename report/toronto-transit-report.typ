// TTC Lines 1 and 2 vs. Highway 401 (Hwy 427 – Kennedy Rd) and the Gardiner–DVP:
// annual cost per trip and per rider, who pays, how transparent each number is, and how good our estimates are.
// All dollar figures are 2026 Canadian dollars (2024 costs, inflated by CPI; past construction by Ontario's
// construction price index) unless marked otherwise.
// Every computed number comes from the analysis outputs in data-analysis/output/ (see data-analysis/run_all.py),
// read by relative path. The compiler's root must contain the repository (the build uses --root .).
//
//
//

#import "lib.typ": *
#import "data.typ": * // the analysis outputs and number formatting
#import "layout.typ": * // the PDF's and web page's look, and the pieces the text uses
#import "graphics/hourly-charts.typ": hourly-corridor-chart, hourly-total-chart
#import "graphics/trip-funding-charts.typ": (
  EXP, EXP-each, SUB, SUB-each, TF, c-direct, c-ext, c-tax, fsh, fund, fund-avg, funding-panels,
)


// ---------- shared definitions (used by several sections) ----------
#import "graphics/glance-charts.typ": co2r, glance-cost-chart, glance-pair-chart, glance-use-chart
// the captions of @fig-glance (use) and @fig-glance2 (cost and time), which share their first sentence
// Subway fares, as the charts that show them count them (@fare-allocation).
#let fare-note = [Subway fares are the TTC's average revenue per boarding, #cad(
    FA.per_boarding,
    dec: 2,
  ): one fare covers a whole journey (#fmt(FA.n_boardings_per_journey, dec: 1) boardings on
  average), and passes and discounts lower it (@fare-allocation).]
#let gl-whiskers = [Uncertainty ranges are shown with each estimate (@whiskers).]
#let gl-cost-caption = [#gl-whiskers Road figures are for car occupants (2024 costs in 2026 \$ at
  #usage-adj usage, and pre-pandemic road speeds; @usage-year). Methods: costs in @totals, fares in
  @fare-allocation, travel time in @travel-time.]
#import "graphics/gta-flows-chart.typ": gta-flows-chart

// ---------- the report's title, names and date: written once here, used by the PDF and the web page ----------
#let doc-title = "Toronto's Subway and Expressway Costs per Trip"
// The subtitle, in pieces: each corridor's name in its colour (none = plain text between them).
#let doc-subtitle-parts = (
  ("TTC Line 1", l1c),
  (" and ", none),
  ("Line 2", ttc),
  (" vs. ", none),
  ("Highway 401", hwy),
  (" and the ", none),
  ("Gardiner–DVP", gdc),
)
#let doc-subtitle-text = doc-subtitle-parts.map(p => p.at(0)).join()
#let doc-subtitle = (
  doc-subtitle-parts.map(((s, c)) => if c == none { s } else { cname(c, s) }).join()
)
#let doc-full-title = doc-title + ": " + doc-subtitle-text // the PDF's metadata and the browser tab
#let doc-short-title = "Subways vs. Expressways" // the PDF's page header and the web page's top bar
// The abstract: the report's main finding, from the averaged subway and expressway rider-years of @fig-trip-funding
// and @fig-trip-funding-road (trip-funding-charts.typ, SUB and EXP; historical basis, car ownership left out),
// counted by journey: a ride on both subway lines or both expressways counts once (@journeys, central factors).
#let doc-abstract = [This report compares the direct costs (fares, etc.) and indirect costs (taxes,
  government-funded construction, etc.) of commuting via Toronto's Line 1 and Line 2 subway or via
  the Toronto segments of Highway 401 and the Gardiner--Don Valley Parkway expressways. The
  expressway and subway are of similar length (#fmt(H.route_km + G.route_km) km of expressway and
  #fmt(
    L1.route_km + L.route_km,
  ) km of subway), though the average expressway trip is longer (#fmt(exp-trip-km, dec: 1) km,
  against #fmt(sub-trip-km, dec: 1) km on the subway). When excluding the cost of car ownership
  (purchase, financing, and insurance), commuting by expressway has a similar all-in cost compared
  with commuting by subway: #cad(
    EXP.allin / RY,
    dec: 2,
  ) per trip compared with the subway's #cad(
    SUB.allin / RY,
    dec: 2,
  ). However, the expressway substantially shifts the cost burden towards the individual (#cad(
    EXP.direct / RY,
    dec: 2,
  ) per trip for expressway, #cad(
    SUB.direct / RY,
    dec: 2,
  ) for subway) as opposed to the contribution from the government (#cad(
    EXP.tax / RY,
    dec: 2,
  ) per trip for expressway, #cad(SUB.tax / RY, dec: 2) for subway). Trips on the expressway are
  also subsidized by employers and businesses that offer free parking (#cad(
    EXP.park-ext / RY,
    dec: 2,
  ) of every expressway trip). If the cost of buying and insuring a car is included, the all-in
  price per trip on the expressway is #cad((EXP.allin + EXP.own) / RY, dec: 2), #fmt(
    (EXP.allin + EXP.own) / SUB.allin,
    dec: 1,
  ) times that of the subway.]
// The web page's description for search engines and link previews (plain text).
#let doc-description = (
  "Cost per trip of "
    + doc-subtitle-text
    + ", in "
    + str(d.dollars.year)
    + " Canadian dollars: who pays, how transparent each number is, and how good the estimates are."
)
#let doc-status = "Draft estimate"
#let doc-date = datetime(year: 2026, month: 12, day: 2)
#let doc-author = "Prepared with Claude"
#let meta = (
  title: doc-title,
  subtitle: doc-subtitle,
  full-title: doc-full-title,
  short-title: doc-short-title,
  abstract: doc-abstract,
  description: doc-description,
  status: doc-status,
  date: doc-date,
  author: doc-author,
  dollar-year: d.dollars.year,
  usage-year: UY,
)
#show: report-layout.with(meta)
#title-page(meta)


= The Corridors <intro>


#import "graphics/corridor-map.typ": MAP, corridor-map, km
#figure(
  toggle(
    "density",
    [Show population density],
    [Hide population density],
    corridor-map(W: 320pt),
    corridor-map(W: 320pt, density: true),
  ),
  caption: [The four corridors#context if target() == "html" [; the button overlays population
      density] else [, without (top) and with (bottom) population density]. #corridor-icon(
      black,
      mode: "subway",
    )#hspace(0.25em)Subways: TTC #text(fill: l1c)[Line 1] (#km(d.l1.length_km)) and #text(
      fill: ttc,
    )[Line 2] (#km(d.l2.length_km)). #corridor-icon(black, mode: "road")#hspace(0.25em)Expressways:
    #text(fill: hwy)[Highway 401] (#km(
      d.h401.route_km,
    )) from Highway 427 to Kennedy Road and the #text(fill: gdc)[Gardiner–Don Valley Parkway] (#km(
      d.gdvp.route_km,
    )) from Highway 427 along the lakeshore, then up the Don Valley to Highway 401.

    Sources: Base map and subway lines © #cite(<osm>, form: "prose"), Open Database License.
    Expressways and the city's outline from the City of Toronto's open data @toronto-centreline
    @toronto-neighbourhoods, Open Government Licence – Toronto. Population density from the 2021
    Census, by dissemination area @statcan-2021-gaf, Statistics Canada Open Licence.],
) <fig-map>

Toronto is Canada's largest city, home to #fmt(GP.toronto / 1e6, dec: 1) million people in 2021, at
the centre of a Greater Toronto Area (GTA) of #fmt(GP.gta / 1e6, dec: 1) million
@statcan-census-2021. The main subways, Toronto Transit Commission's (TTC) Line 1 and Line 2, and
expressways, Highway 401 and the Gardiner--Don Valley Parkway, are shown in @fig-map.

This report compares ridership and costs-per-rider of the TTC's Line 1 and Line 2 with ridership and
costs-per-rider of the busiest sections of the two expressways. The comparison includes direct costs
(fares, tolls, parking) and indirect costs (taxes, government-funded construction).

= Usage <usage>

#if UY.default [Transit usage is benchmarked against a typical pre-pandemic year
  (@usage-year)] else [Transit usage is benchmarked against #UY.year, using the TTC's subway
  ridership in that year and #road-basis (@usage-year)], and a _rider-year_ is defined as #RY
one-way trips (commuting twice a day for #WD workdays).

== Subways vs. Expressways <usage-agg>

// each pair's trips, a trip on both of its corridors once (@journeys)
#let sub-trips = (L1.boardings_M + L.boardings_M) * LJ.subways.share.at(1)
#let exp-trips = (H.car_trips_M + G.car_trips_M) * LJ.expressways.share.at(1)
#let sub-pkm = (L1.pkm_M + L.pkm_M) / 1000
#let exp-pkm = H.car_pkm_B + G.car_pkm_B
#let sub-land = L1.land_km2 + L.land_km2
#let exp-land = H.land_km2 + G.land_km2
#let sub-co2 = L1.co2_t + L.co2_t
#let exp-co2 = H.co2_cars_t + G.co2_cars_t

// The totals (Lines 1 + 2 against 401 + Gardiner–DVP) and the four corridors one by one: on the web page a button
// swaps one for the other; in the PDF the corridors follow the totals.
#toggle-section(
  "corridors",
  [Show each corridor],
  [Show the totals],
  [
    #figure(
      glance-pair-chart(),
      caption: [Usage and environmental footprint of the subways (Lines 1 + 2) and the expressways
        (401 + Gardiner–DVP). A trip that uses both subway lines, or both expressways, counts once
        (@journeys). #gl-whiskers

        Note: a single trip that uses both subway lines or both expressways, is counted only once
        (@journeys).
      ],
    ) <fig-glance-pair>

    // the chart's panels as a table, with their ranges (glance-charts.typ, glance-table)
    #glance-pair-chart(
      table: true,
      columns: (2fr, 1.2fr, 1.4fr),
      header: (
        [],
        [#text(fill: ttc)[Subways] \ Lines 1 + 2],
        [#text(fill: hwy)[Expressways] \ 401 + Gardiner–DVP],
      ),
    )

    While the subway has about #fmt(
      (HR.l1.capacity_both + HR.l2.capacity_both) / (HR.h401.capacity_both + HR.g427.capacity_both),
      dec: 1,
    ) times the maximum capacity of the expressways @ttc-2019-line1-capacity
    @ttc-service-summary-2016 @ttc-line2-modernization-2024 @hcm-7, it carries most of its riders
    during rush hour, while the expressways stay busy all day and so carries more trips overall
    (@fig-hourly-total). There is little room to increase the maximum capacity of the expressways
    @globalnews-401-bottleneck-2025, with ramps and merging slowdowns due to changing numbers of
    lanes limiting capacity @hcm-7 (@road-capacity). Subway capacity can be increased by advanced
    signalling and additional trains to serve higher frequencies @wiki-line1 @ttc-line2-atc-contract
    @ttc-2024-budget-capital-plan. Plans are in the works to increase Line 2's capacity from about
    #fmt(L.capacity) to about 33,000 people an hour in each direction @ttc-line2-modernization-2024,
    once its new signalling is finished in 2037 @ttc-line2-atc-contract and when trains arrive in
    2030 @cbc-line2-trains.

    The subway uses far less land and emits far less. In all, it uses around #fmt(
      calc.round(sub-land / exp-land * 10) * 10,
    )% of the expressways' land @toronto-property-boundaries @toronto-centreline @osm and produces
    around #fmt(sub-co2 / exp-co2 * 100)% of their greenhouse gas emissions @ttc-ghg-inventory
    @taf-ontario-emissions-factors-2025 @mto-cvs-traffic-counts @tag-data-book-2026. Since an
    expressway trip is longer, the gap per passenger-km is smaller, at around #fmt(
      calc.round(
        (sub-land / sub-pkm)
          / ((H.car_cost_share * H.land_km2 + G.car_cost_share * G.land_km2) / exp-pkm)
          * 10,
      )
        * 10,
    )% of the land and #fmt((sub-co2 / sub-pkm) / (exp-co2 / exp-pkm) * 100)% of the emissions.

    See @glance-methods for details about how these figures are calculated.
  ],
  [
    #figure(
      glance-use-chart(),
      caption: [Usage and environmental footprint of each subway (Line 1, Line 2) and each
        expressway (401, Gardiner–DVP). #gl-whiskers Peak trips per hour are at the busiest time of
        an average weekday, both directions added (@fig-hourly).

        Note: a single trip that uses both subway lines or both expressways, contributes to each
        subway/expressway's totals (@journeys).
      ],
    ) <fig-glance>

    // the chart's panels as a table, as the totals' above
    #glance-use-chart(
      table: true,
      columns: (1.9fr, 1fr, 1fr, 1fr, 1fr),
      header: (
        [],
        text(fill: l1c)[Line 1],
        text(fill: ttc)[Line 2],
        text(fill: hwy)[Highway 401],
        text(fill: gdc)[Gardiner–DVP],
      ),
    )
  ],
  detail-title: [By Corridor],
)

== Trips and Traffic <usage-hourly>

// The sources of both hourly figures (the totals and the corridors one by one)
#let hourly-sources = [Sources: TTC (station usage and schedules) @ttc-subway-ridership-2019
  @ttc-service-summary-2024-10-06; the Data Management Group, University of Toronto (subway cordon
  counts by hour and the Transportation Tomorrow Survey) @dmg-ccdrs @dmg-tts-2016; Ontario (cordon
  count totals, highway volumes, the 401’s hourly pattern and speeds) @ontario-cordon-2016
  @mto-traffic-volumes @mto-cvs-traffic-counts @mto-car-speeds-2016 and the City of Toronto (traffic
  counts, Gardiner–DVP volumes and speeds) @toronto-traffic-volumes @toronto-83671-road-pricing-2015
  @toronto-bluetooth-2016, Open Government Licences – Ontario and Toronto.]

// The totals (Lines 1 + 2 against 401 + Gardiner–DVP) and the corridors one by one, as in @usage-agg.
#toggle-section(
  "hourly",
  [Show each corridor],
  [Show the totals],
  [
    #figure(
      hourly-total-chart(),
      caption: [Trips per hour on the subways and the expressways along with the average time a trip
        takes. A trip on both subway lines, or both expressways, is counted once. Waiting times are
        included for subway trips and expressway times are based on average speed data.

        Trips average ≈ #fmt(sub-trip-km, dec: 1) km on the subway, estimated from the riders
        counted crossing the downtown cordon, and are assumed to be ≈ #fmt(exp-trip-km, dec: 1) km
        on the expressways. The subway counts are only available from 6 a.m. to 8 p.m., so later
        hours are estimated. See @hourly for details.

        #hourly-sources],
    ) <fig-hourly-total>
  ],
  [
    #figure(
      hourly-corridor-chart(),
      caption: [Trips per hour on each subway and expressway along with the average time a trip
        takes. A trip that changes lines counts on each line it rides. Waiting times are included
        for subway trips and expressway times are based on average collected speed data.

        Trips average ≈ #fmt(L1.trip_km, dec: 1) km on Line 1 and ≈ #fmt(L.trip_km, dec: 1) km on
        Line 2, estimated from the riders counted crossing the downtown cordon, and are assumed to
        be ≈ #fmt(H.trip_km, dec: 1) km on the 401 and ≈ #fmt(G.trip_km, dec: 1) km on the
        Gardiner–DVP. The subway counts are only available from 6 a.m. to 8 p.m., so later hours are
        estimated. See @hourly for details.

        #hourly-sources],
    ) <fig-hourly>
  ],
  detail-title: [By Corridor],
)

// each mode's share of its day in the six counted rush hours (6-9 a.m., 3-6 p.m.), and the day in millions
#let rush-share(k) = (6, 7, 8, 15, 16, 17).map(h => TR.at(k).trips.at(h)).sum() / TR.at(k).day
#let day-M(k) = fmt(TR.at(k).day / 1e6, dec: 1)
On an average weekday the #if TR.expressways.day > TR.subways.day [expressways carry #if (
    TR.expressways.day < 1.15 * TR.subways.day
  ) [slightly ]more trips than the subways, about #day-M("expressways") million against #day-M(
    "subways",
  ) million] else [subways carry more trips than the expressways, about #day-M("subways") million
  against #day-M("expressways") million]. The subways' trips are concentrated in the rush hours,
with about #pct(rush-share("subways")) of the day's trips in the six hours from 6 to 9 a.m. and 3 to
6 p.m., against about #pct(rush-share("expressways")) on the expressways. At their busiest the
subways carry about #k1000(TR.subways.peak) trips an hour and the expressways about #k1000(
  TR.expressways.peak,
), while the expressways carry more from mid-morning to mid-afternoon and from the end of the
evening rush until the next morning's.

= Commuter Costs <costs>

A trip on the subway or expressway has direct costs (e.g., fares, fuel, parking) and indirect costs
(e.g., taxes). This report considers the following costs.

/ Direct cost: _What you directly pay to transit._
  / Subway: Your fare and commuter lot fee (if you use one). An average fare of #cad(
      FA.per_boarding,
      dec: 2,
    ) per subway trip is used, which discounts for transfers and monthly passes.

  / Expressway: Your car's running costs, fuel + fuel tax, and parking fees at your destination.

    The cost of buying and insuring a car is also shown as a separate category, but left out of the
    totals---many people own a car for reasons other than their daily commute.
/ Indirect cost (taxes): What you paid the government that the government contributes back towards
  your trip in the form of infrastructure costs, subsidies, etc.
/ Outside money: What businesses provide. This is advertising revenue for the subway and provided
  "free" parking that employers and businesses provide.

@fig-trip-funding and @fig-trip-funding-road follow one trip from what you pay in full (top),
through who pays (second row, with the money spent on your trip boxed), to the corridor's budget and
what it buys (bottom). Each figure averages its two corridors, weighted by rider-years, so the
subway is #pct(SUB.weights.l1) Line 1 and the expressway is #pct(EXP.weights.h401) the 401.
#context if (
  target() == "html"
) [The button in each] else [The second chart of each] shows the two corridors separately. All the
charts are drawn on the same scale.

The averages count a trip that uses both subway lines, or both expressways, once, as the summary
does. Each corridor on its own counts a trip on each. Counting journeys raises the subway's average
by about #pct(SUB.allin / SUB-each.allin - 1) and the expressway's by about #pct(
  EXP.allin / EXP-each.allin - 1,
) (@journeys).

Money paid to a public body is a direct cost, but it also reduces what taxes have to cover. Fares go
into the TTC's budget along with advertising money and taxes. Fuel taxes and any Green P revenue
above the cost of its spaces go to governments (Ontario, Ottawa and the City), so they count towards
what governments together spend on the road, though not all of it goes to the one that pays for it.

== Subway <costs-subway>

Taxes pay most of a subway trip, and fares a little over a third (@fig-trip-funding). The direct
cost is #pct(fsh("l1", "direct")) of a Line 1 trip and #pct(fsh("l2", "direct")) of a Line 2 one,
taxes pay #pct(fsh("l1", "tax")) and #pct(fsh("l2", "tax")), and advertising pays the rest.
Operations take a little over half of the subway's budget and renewal most of the rest. Construction
is a small share because the lines were mostly built decades ago, at far lower cost than today's
(@totals).

Fares are counted at #cad(FA.per_boarding, dec: 2) a subway trip, well under the adult fare, because
one fare often covers a bus and the subway, and passes and discounts lower what most riders pay.
Counting fares per journey instead would add #cad(FA.by_journey - FA.per_boarding, dec: 2) a trip
(@fare-allocation).

#figure(
  toggle(
    "lines",
    [Show each line],
    [Show the average],
    funding-panels(front: true, per-trip: true, narrow: true, only: "subway"),
    funding-panels(by-corridor: true, front: true, per-trip: true, narrow: true, only: "subway"),
  ),
  caption: [One commuting trip by subway, from what you pay in full (top), through who pays (second
    row, with the money spent on your trip boxed) and the subway's budget, to what that buys
    (bottom). The panel averages Line 1 and Line 2, weighted by rider-years, and #context if (
      target() == "html"
    ) [the button shows] else [the second chart shows] each line on its own on the same scale. The
    average counts a trip on both lines once, so it is higher than either line (@journeys).

    The top bar is what a rider pays for a whole journey: its average fare (#cad(
      FA.per_journey,
      dec: 2,
    )) and commuter lot fees. The subway's share of it is your direct cost, and the rest (dashed,
    not counted in the totals) pays for the journey's other rides. Other is the TTC's commuter lots,
    policing, fire calls and the public health care of riders' injuries (@cost-categories).
    #fare-note],
) <fig-trip-funding>

== Expressway <costs-road>

Drivers pay most of an expressway trip themselves, and outside money pays much of the rest
(@fig-trip-funding-road). The direct cost is #pct(fsh("h401", "direct")) of a 401 trip (#ptrip(
  FH.direct,
)) and #pct(fsh("gdvp", "direct")) of a Gardiner–DVP one (#ptrip(FG.direct)). Employers, landlords
and shops pay #ptrip(FH.ext) and #ptrip(FG.ext) a trip for the parking space at the destination,
which makes parking the largest single item of the trip. The road itself is a small part of the
cost. Buying and insuring the car, left out of the totals, would add another #cad(
  EXP.own / RY,
  dec: 2,
) a trip.

- *On the 401, what drivers pay governments nearly covers what they spend.* The road costs #ptrip(
    TFH.corridor,
  ) per trip. Fuel taxes (#ptrip(TFH.fuel_taxes)) and Green P fees above the cost of its spaces
  (#ptrip(TFH.park_fees_pub - TFH.park_from_pub)) leave #ptrip(FH.tax) to be paid from taxes. This
  depends on two things. Fuel taxes go into general revenue, and only the Ontario part (#ptrip(
    H.tax_ry.car_prov,
  )) reaches the government that pays for the road (@h401-pay). Leaving out the federal excise would
  raise the amount paid from taxes to #ptrip(FH.tax + H.tax_ry.car_fed). Green P's books also charge
  nothing for the City land under its spaces (@park-pay), and counting that land would raise it to
  #ptrip(
    FH.tax + H.parking.public_share * d.parking.tpa.land_per_space / H.occupancy,
  ).
- *On the Gardiner–DVP, taxes still pay #ptrip(FG.tax) per trip* because its rehabilitation costs
  far more than drivers pay back.

#figure(
  toggle(
    "roads",
    [Show each expressway],
    [Show the average],
    funding-panels(front: true, per-trip: true, narrow: true, only: "road"),
    funding-panels(by-corridor: true, front: true, per-trip: true, narrow: true, only: "road"),
  ),
  caption: [One commuting trip by expressway for one car occupant, drawn as in @fig-trip-funding and
    on the same scale. The panel averages the 401 and the Gardiner–DVP, weighted by rider-years, and
    #context if target() == "html" [the button shows] else [the second chart shows] each on its own.
    The average counts a trip on both expressways once, which raises it by about #pct(
      EXP.allin / EXP-each.allin - 1,
    ) (@journeys).

    The top bar is your parking fees, fuel and maintenance. The dashed part, not counted in the
    totals, is the rest of owning the car, its purchase cost (depreciation) and insurance. On the
    401 this comes to #cad(
      H.running_per_km + d.car.ownership_per_km,
      dec: 2,
    ) per vehicle-km in all, against #cad(
      H.running_per_km,
      dec: 2,
    ) for running costs alone, shared among the car's occupants. Fuel taxes and the part of Green P
    fees above the cost of its spaces count towards the road's budget because they go to
    governments, though not always the one that pays for the road. Other is the road authority's
    overhead, policing, fire calls and the public health care of collision injuries
    (@cost-categories). The trucks' share of the roads, land and the home parking space are left
    out. See @own-costs for details.],
) <fig-trip-funding-road>

== By Corridor <headline>

Counting the car and parking, a trip on the expressways costs as much as one on the subway or more,
but most of the driving cost is paid privately by drivers, employers, landlords and shops. The table
below gives each corridor's cost per trip, with a year of commuting at the end. @fig-glance2 adds
how uncertain each figure is and how long a trip takes, and @fig-payers splits each corridor's cost
by the government that pays it.

The table's _net public cost_ is calculated differently from the indirect cost in @fig-trip-funding
and @fig-trip-funding-road. It counts only fares and the TTC's own revenue as offsets, so the roads'
whole cost appears as public, while the figures above reduce the indirect cost by every payment to a
public body, earmarked or not.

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
  [*#cad(G.net_public_trip.hist, dec: 2)* (#pct(G.pay_ry.prov / G.ry.total_hist) Ontario in 2024)],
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
  often and by as much as they did in those tests. The 401’s range is the widest because its renewal
  and upkeep are priced by rules that test poorly (@bt-findings).]

#figure(
  glance-cost-chart(),
  caption: [Cost and travel time of the four corridors. #gl-cost-caption],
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
          (v: (L1.pay_ry.other - L1.pay_detail_ry.op_ancillary) / L1.ry.total_hist, fill: c-other),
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
          (v: L.pay_ry.city / t, fill: c-city, name: "City of Toronto", val: ptrip(L.pay_ry.city)),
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
  caption: [Who pays for a trip on each corridor, as shares of its cost (historical basis). Bars are
    the same length because they show shares, with each total in dollars at the right.

    Line 1’s rider share includes #ptrip(L1.pay_detail_ry.hist_riders) of 1950s construction paid
    from TTC fares. "TTC revenue" is the TTC's own non-fare income (advertising, parking, rents),
    which like fares is not public money. "Other public" is TTC reserves and minor capital sources.
    For the roads, "Ontario (gas tax)" is the part of Ontario's spending matched by these drivers'
    own Ontario gas tax. The Gardiner–DVP was City-owned in 2024, but Ontario's New Deal transfer
    (\$204.4 M) covered almost all of that year's costs ahead of the 2027 upload
    @toronto-288630-gardiner-dvp-transfer-2026. #fare-note],
) <fig-payers>

== Counting Whole Journeys <journeys>

Counting a ride that uses both subway lines, or both expressway corridors, as one journey raises the
per-trip costs, the subways' by about #pct(SUB.allin / SUB-each.allin - 1) and the expressways' by
about #pct(EXP.allin / EXP-each.allin - 1). The expressways' rise is smaller than their trips'
(#pct(LJ.expressways.factor.at(1) - 1)) because a journey parks once, however many expressways it
uses (@parking). The summary and every figure for the two subways or the two expressways together
count journeys, as here. Figures for one line or one expressway on its own count a trip on each
corridor a rider uses, since each corridor's cost is divided by its own use. Per-year and
per-passenger-km figures are the same either way.

// a pair's per-journey amount (key q), with its range from the low and high journeys factors
#let jrow(keys, q) = {
  let v(i) = fund-avg(keys, fi: i).at(q) / RY
  [#cad(v(1), dec: 2) #text(fill: luma(110))[(#cad(v(0), dec: 2)–#cad(v(2), dec: 2))]]
}
#table(
  columns: (1.6fr, 1fr, 1.3fr, 1fr, 1.3fr),
  align: (left, right, right, right, right),
  table.header[Per trip, 2026 \$][#text(fill: ttc)[Subways] \ each line][#text(fill: ttc)[Subways] \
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

Counted by journey, a subway trip costs about #pct(SUB.allin / EXP.allin) of an expressway trip all
in, against #pct(SUB-each.allin / EXP-each.allin) counted by corridor.

- *Subways* #g("C"). In the 2016 Transportation Tomorrow Survey's subway trips, counted from
  boarding to alighting station @dmg-tts-2016, #pct(ST.transfers.tts_share) of the trips on Lines 1
  and 2 are one half of a change between them. Applied to 2019's line trips, that is about #fmt(
    calc.round(LJ.subways.transfers.at(1) / 1000) * 1000,
  ) of the #fmt(
    calc.round(
      LJ.subways.weekday_trips / 1000,
    )
      * 1000,
  ) on a weekday. The survey puts more riders across the downtown cordon than were counted
  (@hourly), by up to #pct(calc.max(..ST.transfers.tts_overstates_cordon.values()) - 1), and the low
  end cuts its transfers by that much. A rider changing lines at Bloor–Yonge, St George or Spadina
  is counted on both lines' platforms there @ttc-subway-ridership-2019, so the high end is the
  smaller of each station's two platform counts, about #fmt(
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
  ) vehicles a weekday at 2016 levels @toronto-traffic-volumes (@hourly). The two ramps from the 401
  down the DVP were not counted, and each is taken to carry what the reverse movement does over a
  day (±15%). Drivers between the Gardiner and the 401 east of Highway 427 also use both, but no
  count shows how many of the Gardiner–427 ramps' #fmt(
    calc.round(
      LJ.expressways.gardiner_427 / 1000,
    )
      * 1000,
  ) vehicles a weekday go that way, so #pct(LJ.expressways.via_427_assumed.at(1)) (0–#pct(
    LJ.expressways.via_427_assumed.at(2),
  )) is assumed. At #fmt(
    LJ.expressways.people_per_vehicle,
    dec: 2,
  ) people per vehicle this is about #fmt(calc.round(LJ.expressways.transfers.at(1) / 1000) * 1000)
  of the #fmt(calc.round(LJ.expressways.weekday_trips / 1000) * 1000) corridor trips on a weekday.

The ranges in the table cover only these counts of journeys, not the other uncertainties of each
figure (@backtest).

= Government Funding <gta-flows>

@fig-gta-flows places the four corridors among all government spending on transportation. It follows
one year of public money from the government that provides it to where it is spent, the mode and the
corridor. Fares and other user fees are left out. Unlike the rest of this report, it counts money
spent in the year, operating spending plus capital investment, rather than amortized construction
cost. A second stream follows Ontario's population to the GTA and to the people who use the subways
and the expressways on an average weekday.

#let gta-fig = [#figure(
  placement: auto,
  gta-flows-chart(),
  caption: [Public money for transportation by payer, place, mode and corridor (top), and Ontario's
    population down to the people who use the corridors (bottom). Percentages are shares of the
    GTA's total. Corridor users are each pair's one-way trips on an average weekday ÷ 2, as each
    person makes a trip there and back. A trip that uses both subway lines, or both expressways, is
    counted once. The rest of Ontario's money leaves out its municipalities' own spending, which the
    diagram does not follow. See @gta-data for details.

    Sources: Municipal spending from Ontario's Financial Information Returns @fir2024, Open
    Government Licence – Ontario. Provincial and federal spending from the Ontario budget
    @ontario-budget-2025-ch3, the Ministry of Transportation's estimates @mto-estimates-2024-25 and
    Metrolinx's financial statements @metrolinx-fs-2024-25. Population from Statistics Canada's 2021
    Census @statcan-census-2021 @statcan-2021-gaf, Statistics Canada Open Licence.],
) <fig-gta-flows>]
#gta-fig

- *Per trip, the subways receive about #fmt(calc.round(
    ((GM.corridors.l1 + GM.corridors.l2) / (GP.users.l1 + GP.users.l2))
      / ((GM.corridors.h401 + GM.corridors.gdvp) / (GP.users.h401 + GP.users.gdvp)),
  )) times as much public money as the expressways,*
  #ptrip((GM.corridors.l1 + GM.corridors.l2) / (GP.users.l1 + GP.users.l2)) against #ptrip(
    (GM.corridors.h401 + GM.corridors.gdvp) / (GP.users.h401 + GP.users.gdvp),
  ) per trip. By corridor, it was about #ptrip(GM.corridors.h401 / GP.users.h401) on the 401 and
  #ptrip(GM.corridors.gdvp / GP.users.gdvp) on the Gardiner–DVP, against #ptrip(
    GM.corridors.l1 / GP.users.l1,
  ) on Line 1 and #ptrip(GM.corridors.l2 / GP.users.l2) on Line 2: 2024 spending over the trips of
  #usage-adj usage, each line's trips counted on it. These are the same order of magnitude as the
  net public costs per trip (@headline). They differ because they count 2024 spending rather than
  amortized cost, use 2024 fares and, for the expressways, include the trucks' share of the cost.
- *Transit gets #pct(GM.gta_transit / GM.gta) of the GTA's public transportation money,* but most of
  that is Metrolinx building new lines. Metrolinx spends #bn(GF.parts.metrolinx_gta) in the GTA,
  mainly capital for the Ontario Line, the Scarborough and Yonge North subway extensions, the
  Eglinton and Finch West LRTs and GO Expansion. Running and renewing Lines 1 and 2 takes #pct(
    (GM.corridors.l1 + GM.corridors.l2) / GM.gta_transit,
  ) of the transit money.
- *The GTA's municipalities pay #pct(GM.mun_gta / GM.gta) of this money* from their own revenue,
  mostly property tax. This includes #bn(GF.parts.muni.toronto_transit.own) of the City of Toronto's
  own money for the TTC and #bn(
    GF.parts.muni.toronto_roads.own + GF.parts.muni.gta_other_roads.own,
  ) for municipal roads across the GTA. The Province pays #pct(GM.ont_gta / GM.gta) and the federal
  government #pct(GM.can_gta / GM.gta).
- *The GTA has #pct(GP.gta / GP.ontario) of Ontario's people and receives #pct(
    (GM.ont_gta + GM.can_gta) / (GM.ontario + GM.canada),
  ) of the provincial and federal transportation money.* Counting municipalities' own money, public
  transportation spending comes to #cad(GF.per_person.gta) per resident a year in the GTA and #cad(
    GF.per_person.rest_with_municipal,
  ) in the rest of Ontario, or #cad(GF.per_person.rest) there without its municipalities' money.

= Methodology <method>

This section describes how the totals are built, what they include and how dollars, years and usage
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
of its own (e.g., advertising, parking, rents). Subtracting both gives the _net public cost_. The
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
journeys, and one fare covers a whole journey with free transfers between buses, streetcars and the
subway. In 2024 riders made #fmt(FA.n_journeys_M) million journeys with #fmt(FA.n_boardings_M)
million boardings, about #fmt(FA.n_boardings_per_journey, dec: 1) boardings per journey, and paid
#cad(FA.revenue_M) million in fares (2026 dollars) @ttc-2024-conventional @ttc-2024-boardings
@ttc-2024-yearend-254429. That is #cad(FA.per_journey, dec: 2) per journey, well under the adult
fare, because monthly passes, senior, student and Fair Pass fares and free rides for children lower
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
/ Renewal (repairs and replacements): Repaving, bridge rehabilitation, new trains, signals and
  escalators. A steady annual average is used rather than 2024’s actual spending, which varies from
  year to year.
/ Operations (operations and maintenance): TTC operating costs for the subway lines (e.g., staff,
  power, vehicle maintenance, overhead). For the 401, MTO's snow and ice control, lighting, traffic
  management, patrol and minor repairs.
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
  subway riders (@parking). Every car trip needs a parking space at each end, a driveway, garage or
  street space at home and a space at work, school, the shops or a paid lot downtown at the
  destination. A subway trip needs none unless the rider drives to a commuter lot, which about 2% of
  TTC riders do. Parking is not part of the corridor and most of it is not paid for by the person
  parking, but it is still a real cost of making the trip by car. The home end is excluded because a
  household usually keeps its home parking whether or not it commutes by car.

Land under the corridors and under parking, the private costs of collisions (property damage,
insurers' accident benefits), emissions, noise and travel time are excluded (@excluded).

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
price of Ontario's investment in roads, bridges, tunnels and railway lines from 1981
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

== Ridership, Capacity, Land and Emissions <glance-methods>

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
  cordon count's published totals for 6–9 a.m., 3–6 p.m. and 6 a.m.–7 p.m. @ontario-cordon-2016.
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
  @toronto-traffic-volumes. The ramps that were not counted, such as those to Highways 427, 400 and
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
The TTC's operating budget pays for the subway's vehicles, energy and drivers, so the comparison
adds what drivers on the 401 and the Gardiner–DVP pay themselves. _Running costs_ (fuel before tax,
maintenance and tires) are #cad(H.running_per_km, dec: 2) per vehicle-km on the 401, or #ptrip(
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

Car costs are pro-rated by distance, so each trip is charged only for the kilometres driven on the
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
) downtown underground. These are lower than market prices, which also pay for land, financing and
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
Gardiner–DVP feeding downtown. Most destination parking is free to the driver. Employers, landlords
and shops pay for it and pass the cost on through wages, rents and prices. VTPI estimates that US
drivers pay directly for only about 5% of non-residential parking @vtpi-tca-parking-costs. The
shares paid by drivers here are higher because they are shares of cost, and the downtown and
structured spaces that cost the most are also the ones most often paid for. Drivers are assumed to
pay #pct(PK.paid.cbd_underground) of a downtown underground space's cost, #pct(
  PK.paid.urban_structure,
) of a structure's, #pct(PK.paid.urban_surface) of an urban lot's and #pct(
  PK.paid.suburban_surface,
) of a suburban lot's #g("D"). Unlike the car costs, parking is not pro-rated by distance, since a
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
) a trip. Parking at the home end (driveways, garages, residential street parking) is excluded for
every mode (@excluded).

=== Who Pays for Parking <park-pay>

#let TP = PK.tpa
Studies of the full cost of driving count a parking space at what its construction, upkeep and land
cost, whoever pays, with fees deciding only who pays it. The US social-cost accounts of #cite(
  <delucchi-social-cost-summary>,
  form: "prose",
) count public parking as a public-sector cost and private parking at its resource cost, and treat
parking fees and taxes as payments rather than costs. VTPI @vtpi-tca-parking-costs splits each
space's cost into the part drivers pay directly and the rest, which is bundled into rents, wages and
prices or paid by governments. #cite(
  <shoup-2005>,
  form: "prose",
) defines the parking subsidy as the cost of a space minus what its user pays. This report follows
that split.

- *The driver* pays fees, which cover most of a downtown space and little of a suburban one.
- *Employers, landlords and shops* pay for the "free" parking at workplaces, malls and apartment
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
    ) per trip.],
) <fig-park-pay>

The fees the City collects more than cover its parking costs, and the City's share is small either
way. For a 401 commuter the City gains about #ptrip(H.parking.city_surplus_ry) per trip (#ptrip(
  -H.parking.city_cash_ry,
) on its own cash books), against #ptrip(H.parking.ry) for the space as a whole. Counting the City's
land would turn that into a cost of about #ptrip(
  H.parking.public_share * TP.net_resource_with_land / H.occupancy,
) a trip. Most destination parking is private and "free". Employers, landlords and shops pay for it,
and so does everyone who pays their rents and prices, drivers or not. None of this enters the
corridors' net public cost. It appears only in the all-in cost.

= Data and Errors <data>

This section lists every input, corridor by corridor, with its basis and transparency grade
(@grades), followed by how far off the results may be (@backtest).

== #corridor-icon(l1c) Line 1 Yonge–University <line1>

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
  across every bus, streetcar and subway leg of a trip (@fare-allocation). An adult paying full fare
  pays more than this per trip.
- *The operating subsidy* of #cad(L1.annual_M.opex - L1.annual_M.fares) M is split in proportion to
  the TTC's 2024 actual non-fare funding. The City pays #pct(L1.op_share.city), the provincial gas
  tax #pct(L1.op_share.prov_pgt), the provincial "New Deal" #pct(L1.op_share.prov_new_deal), and TTC
  advertising, parking and reserves #pct(L1.op_share.other) @ttc-2024-yearend-254429.
- *Renewal* is split by the TTC's 2024–2033 capital funding table, with the City paying 64.8%,
  Canada 21.2%, Ontario 11.6% and others 2.4% @ttc-2024-budget-capital-plan. The trains are split as
  the 2010 Toronto Rocket order was (Canada #fmt(92.3 / 236.7 * 100)%, Ontario #fmt(
    83.7 / 236.7 * 100,
  )%, City #fmt(60.7 / 236.7 * 100)%) @canada-toronto-rocket-2010. Metrolinx (provincial) paid \$424
  M of the \$562 M signalling cost @wiki-line1.
- *Original construction* is split by who paid for each section. Overall, riders paid #fmt(
    L1.hist_payers_share.riders,
  )%, municipalities #fmt(L1.hist_payers_share.city)%, Ontario #fmt(L1.hist_payers_share.prov)% and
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

== #corridor-icon(ttc) Line 2 Bloor–Danforth <line2>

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

Fares, the operating subsidy and renewal are split as for Line 1 (@l1-pay), except for the new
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

== #corridor-icon(hwy) Highway 401, Highway 427 to Kennedy Road <h401>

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
    tolls.],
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
    earmarked for roads.],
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

== #corridor-icon(gdc) Gardiner Expressway + Don Valley Parkway <gdvp>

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
  - *Transparency:* the City published the capital plan, the rehabilitation contracts and the
    tolling study, so this corridor's costs are better documented than the 401’s. It is not yet
    known whether MTO will keep reporting them at that level after the upload.
]

== GTA Transportation Money <gta-data>

The municipal figures in @fig-gta-flows come from the Financial Information Returns that
municipalities file with the Province (schedules 40, 51, 12 and 10) @fir2024. They are operating
spending (expenses less amortization) plus new capital assets, for roads and transit, less user fees
and grants from other municipalities, and split by the grants received from Ontario and Canada. The
GTA is the City of Toronto and the regions of Durham, Halton, Peel and York with their lower-tier
municipalities. Toronto puts all of its Canada Community-Building Fund money into the TTC.
Elsewhere, half is assumed to go to roads (#g("D")).
- *Metrolinx* #g("A"): #bn(GF.parts.metrolinx_total) in 2026 \$ (\$9.0 B as reported) from the
  Province in operating subsidy and capital contributions, from its 2024–25 audited statements
  @metrolinx-fs-2024-25. The share spent in the GTA, #pct(GF.parts.mx_gta_share), is our estimate
  (#g("D")), since the Hamilton LRT and the outer ends of GO lines are outside it.
- *Provincial highways* #g("A"): #bn(GF.parts.highways_total) in 2024–25 (in 2026 \$), made up of
  #bn(D(3387e6)) in capital @ontario-budget-2025-ch3 and #bn(D(635e6)) in operations and maintenance
  @mto-estimates-2024-25. The GTA's share, #pct(GF.parts.hwy_gta_share), is our estimate (#g("D")).
  MTO's Central Region, which takes in the GTA and more, has 14% of provincial highway lane-km
  @auditor-general-2022-highways, but the GTA has much of the expansion and the costliest
  maintenance, and no public source splits MTO's spending by region.
- *Federal money passing through the Province* #g("D"): Ontario received #bn(
    GF.parts.fed_infra_to_ontario,
  ) in 2026 \$ (\$1.2 B as reported) from federal infrastructure programs in 2024–25, across all
  sectors @ontario-budget-2025-ch3. Transit is taken as 70% of this, its share of Ontario's
  Investing in Canada allocation. After what reached municipalities, #bn(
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
Austrian and Swiss motorway accounts, and a world sample of cost overruns on 258 projects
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
    beyond ÷8 or ×8 are drawn at the edge. See @bt-cases for the cases.],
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
    road upkeep per lane-km. Without it, #g("C") rules miss by #miss(BT.pool_c_ex_om).],
) <fig-grade-bars>

=== What the Tests Show

#let bias-text(b) = if b > 1.05 { "too high by a factor of " + fmt(b, dec: 2) } else if (
  b < 0.95
) { "too low by a factor of " + fmt(1 / b, dec: 2) } else { "no clear bias" }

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
      [#bias-text(t.bias)],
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
    estimate (#ptrip(MC.h401.hist.central)).],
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

The uncertainty ranges (whiskers) in @fig-glance and @fig-glance2 are built as follows.

/ Trips, distance, CO#sub[2] and costs: 80% ranges from simulations that give every input its
  back-tested error (@bt-totals). Trips per day take the range of the trips per year, as a share of
  their value.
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
  )
}
#text(size: 8pt, fill: luma(80))[° Outside Canada. Ratio is the rule's prediction divided by the
  published value. Data files are in `sources/backtest/` and the calculation in
  `data-analysis/backtest.py`.]

// ---------- appendices ----------
#counter(heading).update(0)
#set heading(numbering: "A.1", supplement: [Appendix])

= Nine Things to Take Away <takeaways>

#let sub-lo = calc.min(L1.ry.total_hist, L.ry.total_hist)
#let sub-hi = calc.max(L1.ry.total_hist, L.ry.total_hist)
// "a to b", or just "a" when both round the same
#let more-trips = if TR.expressways.day > TR.subways.day [the expressways carry more
  trips] else [the subways carry more trips]
#let busier = if TR.subways.peak > TR.expressways.peak [subways] else [expressways]
+ *Over a weekday #more-trips, while at the busiest hour the #busier carry more.* On an average
  weekday about #fmt(TR.expressways.day / 1e6, dec: 2) M one-way trips use the 401 and the
  Gardiner–DVP and about #fmt(TR.subways.day / 1e6, dec: 2) M use Lines 1 and 2, each counted once
  though it uses both expressways or both lines. At the busiest hour the subways carry about #k1000(
    TR.subways.peak,
  ) trips and the expressways about #k1000(TR.expressways.peak) (@usage-hourly). The subways do it
  on about #fmt(calc.round(sub-land / exp-land * 10) * 10)% of the expressways' land and with about
  #fmt(
    sub-co2 / exp-co2 * 100,
  )% of their greenhouse gas emissions (@usage-agg).
+ *Per trip, a subway line costs about #span(
    L1.ry.total_hist / H.ry.total_hist,
    L.ry.total_hist / H.ry.total_hist,
  ) times as much as the 401* (#cad(L1.per_trip_hist, dec: 2) and #cad(
    L.per_trip_hist,
    dec: 2,
  ) against #cad(H.per_trip_hist, dec: 2)), and about #span(
    L1.net_public_ry.hist / H.ry.total_hist,
    L.net_public_ry.hist / H.ry.total_hist,
  ) times as much in public money once fares are taken off. The TTC's costs include the trains,
  electricity and drivers, while 401 users buy and run their own cars. Once car costs and a parking
  space at the destination are added, a 401 trip costs #ptrip(
    H.ry.total_hist + H.private_ry.marginal + H.parking.ry,
  )–#ptrip(H.ry.total_hist + H.private_ry.full + H.parking.ry), more than the subways' #ptrip(
    sub-lo + L.parking.ry,
  )–#ptrip(sub-hi + L.parking.ry) (@headline). Parking alone costs #cad(H.parking.trip, dec: 2) a
  trip, #pct(H.parking.trip / L.per_trip_hist) of the full cost of a Line 2 trip, and is mostly paid
  by employers, landlords and shops rather than the driver.
+ *Line 1 and Line 2 cost almost the same per trip* (#ptrip(L1.ry.total_hist) and #ptrip(
    L.ry.total_hist,
  )). Line 1 is longer and older and includes the 2017 extension to Vaughan (\$3.2 B then, about
  #bn(L1.segments.last().real_M * 1e6) today), but it carries #fmt(
    (L1.boardings_M / L.boardings_M - 1) * 100,
  )% more riders.
#let share(X, k) = X.pay_ry.at(k) / X.ry.total_hist
+ *Subway riders pay about #span(share(L1, "riders") * 100, share(L, "riders") * 100)% of their
  line's cost in fares.* The City of Toronto pays #span(
    share(L1, "city") * 100,
    share(L, "city") * 100,
  )%, Ontario #span(share(L1, "prov") * 100, share(L, "prov") * 100)% and Ottawa #span(
    share(L1, "fed") * 100,
    share(L, "fed") * 100,
  )% (@fig-payers).
+ *Ontario pays almost all of the 401’s cost, and Ottawa pays none of it.* Drivers pay #ptrip(
    H.tax_ry.car_prov + H.tax_ry.car_fed,
  ) per trip in car-specific taxes, about #pct(
    (H.tax_ry.car_prov + H.tax_ry.car_fed) / H.ry.total_hist,
  ) of the road's historical-basis cost. Only the Ontario part (#ptrip(H.tax_ry.car_prov)) goes to
  the government that pays for the road, and it goes into general revenue rather than being
  earmarked. The federal excise tax (#ptrip(H.tax_ry.car_fed)) went to Ottawa, which suspended it
  from April 2026 to January 2027.
+ *The Gardiner–DVP costs the public about #fmt(calc.round(G.ry.total_hist / H.ry.total_hist)) times
  as much per trip as the 401* (#cad(G.per_trip_hist, dec: 2) a trip), mainly because the City is
  rebuilding the 60-year-old elevated Gardiner at about #cad(G.annual_M.rehab) M a year. The City's
  own 2015 study found that a toll of about 10¢/km (about #fmt(
    G.toll_break_even_per_km_2024 * 100,
  )¢ today) would have paid for both roads in full @toronto-83671-road-pricing-2015. That is about
  #ptrip(G.toll_break_even_ry) per trip, against #ptrip(G.tax_ry.car_prov + G.tax_ry.car_fed) in
  fuel taxes. Ontario refused to allow tolls and is now taking the roads over.
+ *Under optimal conditions, a subway trip could cost about half as much, but a trip by car would
  not* (@optimal). Building at best-practice costs and running at European rates would cut the cost
  of every corridor by about half or more, the Gardiner–DVP's by about three-quarters. For a driver
  the road is a small part of the trip's cost, and the car and parking would not get any cheaper.
  Tolls of 3–7¢/km would then pay for each road in full.
+ *Transparency runs in opposite directions.* The TTC publishes detailed finances, including fares,
  subsidies and every capital funding source, but mostly for the agency as a whole, rarely by line.
  MTO publishes excellent traffic counts and provincewide budgets, but no cost for this stretch of
  the 401 beyond individual tender notices. The City is the most open of the three, having published
  the Gardiner–DVP's capital budget, rehabilitation contracts and a full-cost tolling study
  (@transparency).
+ *The 401 numbers are much less certain than the others, but the ranking is not.* When each
  estimating method is tested against published values (@backtest), the likely range for a 401 trip
  is #rngt(
    MC.h401.hist,
  ) against #rngt(MC.l2.hist) for Line 2. Line 2 costs more per trip than the 401 in #fmt(
    MC.p_l2_gt_h401_hist * 100,
    dec: 1,
  )% of simulations, by a factor of #fmt(
    MC.ratios.l2_h401_hist.p10,
  ) to #fmt(MC.ratios.l2_h401_hist.p90). The weakest inputs are replacement costs and road
  maintenance.

= For Comparison: The Same Trip by Uber or Lyft <ridehail>

A trip of each corridor's average length can also be made by ride-hail (Uber or Lyft), which needs
no car or parking space of the rider's own. The City of Toronto publishes the fare of every Uber and
Lyft trip in the city by ward and hour, including City fees and HST but not tips or promotions
@toronto-ptc-trips. Of the #fmt(
  RH.weekday_trips / 1e6,
) M weekday trips in 2024, those within #RH.half_width_km km of each corridor's average trip length
cost the following.

#table(
  columns: (1.6fr, 1fr, 1fr, 1fr, 1fr),
  align: (left, right, right, right, right),
  table.header[2026 \$ per trip (2024 fares), weekday, before tip][#text(fill: l1c)[Line 1, #fmt(
      L1.trip_km,
      dec: 1,
    ) km]][#text(fill: ttc)[Line 2, #fmt(L.trip_km, dec: 1) km]][#text(fill: hwy)[401, #fmt(
      H.trip_km,
      dec: 1,
    ) km]][#text(fill: gdc)[Gardiner–DVP, #fmt(G.trip_km, dec: 1) km]],
  ..(
    ("am", [a.m. peak (6–9)]),
    ("midday", [midday (9–3)]),
    ("pm", [p.m. peak (3–7)]),
    ("all", [*all day*]),
  )
    .map(((k, lab)) => (
      lab,
      ..("l1", "l2", "h401", "gdvp").map(c => [#cad(RH.at(c).at(k).fare, dec: 2)]),
    ))
    .flatten(),
)

A ride-hail trip costs about #fmt(RH.l2.all.fare / L.per_trip_hist, dec: 1) times the full cost of a
Line 2 trip (#cad(L.per_trip_hist, dec: 2), of which the rider pays #cad(L.fare_per_trip, dec: 2)).
It costs about #fmt(
  RH.h401.all.fare / ((H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY),
  dec: 1,
) times the all-in cost of driving the same 401 trip in one's own car, including full ownership
(#cad(
  (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
  dec: 2,
)). The fare pays for a driver's time and the car's empty trips between riders, while neither the
subway nor the private-car figures put a value on the traveller's own time. For the subways, the
comparison is a door-to-door road trip of the same length, not the same route.

= Cost per 1,000 Passenger-km <per-pkm>

Costs per 1,000 passenger-km remove the difference in average trip length between the corridors.

#table(
  columns: (2fr, 0.85fr, 0.85fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[\$ per 1,000 passenger-km][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 car occupant]][#text(fill: gdc)[Gardiner–DVP car occupant]],
  [Total cost, historical basis],
  [#cad(L1.per_pkm_hist * 1000)],
  [#cad(L.per_pkm_hist * 1000)],
  [#cad(H.per_pkm_hist * 1000)],
  [#cad(G.per_pkm_hist * 1000)],

  [Total cost, replacement basis],
  [#cad(L1.per_pkm_repl * 1000)],
  [#cad(L.per_pkm_repl * 1000)],
  [#cad(H.per_pkm_repl * 1000)],
  [#cad(G.per_pkm_repl * 1000)],

  [Paid by the user (fares or car-specific taxes)],
  [#cad(L1.fare_per_pkm * 1000)],
  [#cad(L.fare_per_pkm * 1000)],
  [#cad(H.tax_per_pkm * 1000)],
  [#cad(G.tax_per_pkm * 1000)],

  [\+ the rider's own car (running costs → full ownership)],
  [—],
  [—],
  [+#cad(H.private_ry.marginal / H.ry_pkm * 1000) → +#cad(H.private_ry.full / H.ry_pkm * 1000)],
  [+#cad(G.private_ry.marginal / G.ry_pkm * 1000) → +#cad(G.private_ry.full / G.ry_pkm * 1000)],

  [\+ parking at one end],
  [+#cad(L1.parking.trip / L1.trip_km * 1000)],
  [+#cad(L.parking.trip / L.trip_km * 1000)],
  [+#cad(H.parking.ry / H.ry_pkm * 1000)],
  [+#cad(G.parking.ry / G.ry_pkm * 1000)],

  [*All-in cost, historical basis*],
  [*#cad((L1.per_pkm_hist + L1.parking.trip / L1.trip_km) * 1000)*],
  [*#cad((L.per_pkm_hist + L.parking.trip / L.trip_km) * 1000)*],
  [*#cad((H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / H.ry_pkm * 1000)–#cad(
    (H.ry.total_hist + H.private_ry.full + H.parking.ry) / H.ry_pkm * 1000,
  )*],
  [*#cad((G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / G.ry_pkm * 1000)–#cad(
    (G.ry.total_hist + G.private_ry.full + G.parking.ry) / G.ry_pkm * 1000,
  )*],
)

On the corridor's cost alone, the subways cost far more per kilometre than the expressways. Once
drivers' own car costs and a parking space at the destination are added, the 401 costs less per
kilometre than either line with running costs only (#cad(
  (H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / H.ry_pkm * 1000,
) per 1,000 km, against #cad((L1.per_pkm_hist + L1.parking.trip / L1.trip_km) * 1000) and #cad(
  (L.per_pkm_hist + L.parking.trip / L.trip_km) * 1000,
)), and more than either with full car ownership. The Gardiner–DVP costs more than either line in
both cases. The parking figure is the least certain of these (#g("D")).

The bigger difference is who pays. Transit costs are pooled through taxes, while driving costs are
mostly paid privately. #{
  let (a, b, na, nb) = if L.trip_km > L1.trip_km { (L, L1, "Line 2", "Line 1") } else {
    (L1, L, "Line 1", "Line 2")
  }
  [#na's longer average trip makes it cheaper per passenger-km than #nb (#cad(a.per_pkm_hist * 1000)
    against #cad(b.per_pkm_hist * 1000) per 1,000 km), although the two cost about the same per
    trip.]
} Both lines have spare capacity off-peak, so their cost per passenger-km falls with every rider
they add, while the 401 is at capacity for much of the day.

= Travel Time: Rush Hour vs. Off-Peak <travel-time>

#let pername = (
  am: [A.M. peak \ #text(6.5pt, fill: luma(100))[≈6–9 a.m.]],
  midday: [Midday \ #text(6.5pt, fill: luma(100))[≈9 a.m.–3 p.m.]],
  pm: [P.M. peak \ #text(6.5pt, fill: luma(100))[≈3–7 p.m.]],
  late: [Late evening \ #text(6.5pt, fill: luma(100))[≈10 p.m.–1:30 a.m.]],
)
#figure(
  {
    charttitle([How long one typical trip takes, by time of day], [minutes per one-way trip on a
      weekday · subways: #fmt(L1.trip_km, dec: 1) km (Line 1) and #fmt(L.trip_km, dec: 1) km (Line
      2) of riding + waiting · driving: #fmt(H.trip_km, dec: 1) km (401) and #fmt(G.trip_km, dec: 1)
      km (Gardiner–DVP)])
    let sc = 11pt
    set align(left)
    let subrow(X, c, nm, tcol) = {
      let a = X.typical
      (
        barlabel[#cname(c)[#nm]],
        [#bar(
            (
              (v: a.ride, fill: c, val: "ride " + fmt(a.ride, dec: 1), tc: tcol),
              (v: a.wait, fill: c.lighten(70%), dashed: true),
            ),
            sc,
            h: 13pt,
          )#h(3pt)#endlabel[#fmt(tt(a), dec: 1) min] #text(
            font: "Fira Sans",
            size: 7pt,
            fill: luma(90),
          )[(incl. #fmt(a.wait, dec: 1) min wait)]],
      )
    }
    grid(
      columns: (70pt, 34pt, 1fr),
      row-gutter: 3pt,
      column-gutter: 5pt,
      align: (right + horizon, right + horizon, left + horizon),
      ..TM
        .periods
        .map(per => {
          let b = TM.h401.at(per).typical
          (
            grid.cell(rowspan: 4, text(
              font: "Fira Sans",
              size: 8pt,
              weight: "semibold",
              pername.at(per),
            )),
            ..subrow(TM.l1.at(per), l1c, "Line 1", black),
            ..subrow(TM.l2.at(per), ttc, "Line 2", white),
            barlabel[#cname(hwy)[401]],
            [#bar(((v: b.ride, fill: hwy, val: "drive " + fmt(b.ride, dec: 1)),), sc, h: 13pt)#h(
                3pt,
              )#endlabel[#fmt(tt(b), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.h401_speeds.at(per)) km/h)]],
            barlabel[#cname(gdc)[G–DVP]],
            [#bar(
                (
                  (
                    v: TM.gdvp.at(per).typical.ride,
                    fill: gdc,
                    val: "drive " + fmt(TM.gdvp.at(per).typical.ride, dec: 1),
                  ),
                ),
                sc,
                h: 13pt,
              )#h(3pt)#endlabel[#fmt(tt(TM.gdvp.at(per).typical), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.gdvp_speeds.at(per)) km/h)]],
          )
        })
        .flatten(),
    )
  },
  caption: [Time spent on each corridor for a typical weekday trip, by time of day. Waiting time is
    included for subway trips. Walking, feeder buses, ramps and parking are not included. Trips
    differ in length (#fmt(L1.trip_km, dec: 1), #fmt(L.trip_km, dec: 1), #fmt(H.trip_km, dec: 1) and
    #fmt(G.trip_km, dec: 1) km), so the tables below also give full-length and same-distance
    comparisons.

    Sources: TTC schedules @ttc-service-summary-2024-10-06; MTO and City of Toronto 2016 speed data
    @mto-car-speeds-2016 @toronto-bluetooth-2016.],
) <fig-time>

#let ivs(iv) = {
  let sec = int(calc.round((iv - calc.floor(iv)) * 60))
  str(int(calc.floor(iv))) + "′" + (if sec < 10 { "0" } else { "" }) + str(sec) + "″"
}
#table(
  columns: (0.95fr, 1.3fr, 1.3fr, 1.3fr, 0.3fr, 1.35fr, 0.3fr),
  align: (left, left, left, left, center, left, center),
  table.header(
    [Weekday period],
    [#text(fill: l1c)[Line 1] #g("A") \ #text(size: 7pt)[train interval; #fmt(L1.trip_km, dec: 1) km
        trip; Vaughan → Finch]],
    [#text(fill: ttc)[Line 2] #g("A") \ #text(size: 7pt)[train interval; #fmt(L.trip_km, dec: 1) km
        trip; Kipling → Kennedy]],
    [#text(fill: hwy)[401] \ #text(size: 7pt)[speed; #fmt(H.trip_km, dec: 1) km trip; 427 → Kennedy
        Rd]],
    [],
    [#text(fill: gdc)[Gardiner–DVP] \ #text(size: 7pt)[speed; #fmt(G.trip_km, dec: 1) km trip; 427 →
        Gardiner → DVP → 401]],
    [],
  ),
  ..TM
    .periods
    .map(per => (
      pername.at(per),
      [every #ivs(TM.l1_intervals.at(per)) \ #fmt(tt(TM.l1.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l1.at(per).end)) min],
      [every #ivs(TM.l2_intervals.at(per)) \ #fmt(tt(TM.l2.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l2.at(per).end)) min],
      [≈#fmt(TM.h401_speeds.at(per)) km/h \ #fmt(tt(TM.h401.at(per).typical), dec: 1) min · full
        stretch #fmt(tt(TM.h401.at(per).end)) min],
      g("B"),
      [≈#fmt(TM.gdvp_speeds.at(per)) km/h \ #fmt(tt(TM.gdvp.at(per).typical), dec: 1) min · full 33
        km #fmt(tt(TM.gdvp.at(per).end)) min],
      g("A"),
    ))
    .flatten(),
)

#table(
  columns: (1.8fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.85fr),
  align: (left, right, right, right, right, right, right),
  table.header[Hours on the corridor per rider-year (#RY trips)][#text(fill: l1c)[L1, #fmt(
      L1.trip_km,
      dec: 1,
    ) km]][#text(fill: l1c)[L1, #fmt(H.trip_km, dec: 1) km]][#text(fill: ttc)[L2, #fmt(
      L.trip_km,
      dec: 1,
    ) km]][#text(
    fill: ttc,
  )[L2, #fmt(H.trip_km, dec: 1) km]][#text(fill: hwy)[401, #fmt(H.trip_km, dec: 1) km]][#text(
    fill: gdc,
  )[G–DVP, #fmt(G.trip_km, dec: 1) km]],
  [Rush-hour commuter (#WD a.m. + #WD p.m. peak trips)],
  [#fmt(TM.hours_ry.l1_rush) h],
  [#fmt(TM.hours_ry.l1_rush_401km) h],
  [#fmt(TM.hours_ry.l2_rush) h],
  [#fmt(TM.hours_ry.l2_rush_401km) h],
  [#fmt(TM.hours_ry.h401_rush) h],
  [#fmt(TM.hours_ry.gdvp_rush) h],

  [Off-peak rider (#RY midday trips)],
  [#fmt(TM.hours_ry.l1_off) h],
  [#fmt(TM.hours_ry.l1_off_401km) h],
  [#fmt(TM.hours_ry.l2_off) h],
  [#fmt(TM.hours_ry.l2_off_401km) h],
  [#fmt(TM.hours_ry.h401_off) h],
  [#fmt(TM.hours_ry.gdvp_off) h],
)

*What this shows.*
- *Even at rush hour, a typical expressway trip is usually faster than a typical subway trip,* but
  by much less than off-peak, and not in every period. Expressway times are for a commuter
  travelling in the peak direction, one way in the a.m. peak and back in the p.m. peak. A typical
  401 trip takes #fmt(
    tt(TM.h401.am.typical),
  ) minutes in the a.m. peak and #fmt(tt(TM.h401.pm.typical)) minutes in the p.m. peak, against
  about #{
    let (a, b) = (fmt(tt(TM.l2.am.typical)), fmt(tt(TM.l2.pm.typical)))
    if a == b { a } else { a + "–" + b }
  } minutes on Line 2, whose trips are shorter. The p.m. peak is the slowest period on both
  expressways, at #fmt(
    TM.h401_speeds.pm,
  ) km/h on the 401 and #fmt(TM.gdvp_speeds.pm) km/h on the Gardiner–DVP. Averaged over both
  directions, the 401’s p.m. peak speed is #fmt(TM.h401_speeds_both.pm) km/h.
- *Off-peak, the expressways are much faster.* At midday, trains run every 4 to 4½ minutes, while
  the 401 moves at about #fmt(TM.h401_speeds.midday) km/h and the Gardiner–DVP at about #fmt(
    TM.gdvp_speeds.midday,
  ) km/h.
- *The worst half hour is much slower than these period averages,* with median speeds of 29 km/h on
  the Gardiner eastbound at 8:30 a.m. and 28 km/h on the DVP northbound at 4:30 p.m.
  (@road-capacity). During the 2024–25 Gardiner rebuild, the Gardiner's peak speed fell to about
  #fmt(
    TM.gdvp_construction_speeds.am,
  ) km/h, close to the subway lines' scheduled speed.
#let ratio12(per) = (
  (H.trip_km / TM.l2_speeds.at(per) * 60 + TM.l2_intervals.at(per) / 2)
    / (H.trip_km / TM.h401_speeds.at(per) * 60)
)
- *Over the same distance, driving is faster in every period, on average.* Both lines' scheduled
  speeds of about 29–30 km/h are below the expressways' average speed in their slowest period,
  though not below their worst half hours. For a #fmt(H.trip_km, dec: 1) km trip, Line 2 takes about
  #fmt(
    ratio12("pm"),
    dec: 1,
  ) times as long as the 401 in the p.m. peak and #fmt(ratio12("am"), dec: 1) times as long in the
  a.m. peak, rising to #fmt(ratio12("midday"), dec: 1) times at midday and #fmt(
    ratio12("late"),
    dec: 1,
  ) times late in the evening. Line 1’s ratios are similar, and a little higher late in the evening,
  when its trains run only every 6 minutes.
- *Travel time is not costed.* Neither travel time nor its value is included in the cost figures
  elsewhere in this report.

*Where these numbers come from.* #if UY.default [Like the usage figures, the road speeds are
  pre-pandemic (2016) measurements.] else [The road speeds are pre-pandemic (2016) measurements, the
  same for every usage year.]
- *Lines 1 and 2* #g("A"): The TTC's scheduled weekday speeds and train intervals for
  October–November 2024 @ttc-service-summary-2024-10-06, with round trips of 76.78 km (Line 1) and
  52.46 km (Line 2). Waiting time is half the interval between trains. Real trips are slower when
  there are delays, but the TTC does not publish actual average speeds by line.
- *401* #g("B"): MTO's 2016 average weekday car speeds by hour, from the GPS traces of a
  traveller-information app @mto-car-speeds-2016, for Highway 427 to Kennedy Road with express and
  collector lanes combined (@road-capacity). The 401 has no single inbound direction, so its peak
  direction is taken as the slower of its two commutes, #if TM.h401_commute == "wb_eb" [westbound in
    the a.m. peak and eastbound back in the p.m.] else [eastbound in the a.m. peak and westbound
    back in the p.m.], matching the Gardiner–DVP's inbound-then-outbound commuter. Midday and late
  evening speeds cover both directions. The periods are 6–9 a.m., 9 a.m.–3 p.m., 3–7 p.m. and 10
  p.m.–1:30 a.m., and each period's speed is its distance over its average time. On the Gardiner and
  DVP, this source reads lower than the City's Bluetooth medians at midday, so the 401’s midday
  speed may be an underestimate. For comparison, MTO's GPS data obtained by Global News put the
  eastbound a.m.-peak trip from Highway 427 to Highway 404, the most congested part, at 56 km/h in
  2016 and 47 km/h in 2024, with MTO modelling projecting 26 km/h by 2051
  @globalnews-401-bottleneck-2025.
- *Gardiner–DVP* #g("A"): The City's 2016 median weekday Bluetooth travel times
  @toronto-bluetooth-2016, for Islington Avenue to Don Roadway on the Gardiner and Don Roadway to
  York Mills Road on the DVP. Trips are inbound in the a.m. peak (Gardiner eastbound, DVP
  southbound), outbound in the p.m. peak and in both directions otherwise. The two roads are
  combined by length (18 and 15 km). For comparison, Geotab's 2024 data for Highway 427 to Cherry
  Street (16.5 km) gave 23 minutes in the a.m. peak, 25 in the p.m. peak and 11 at midday before the
  rebuild began, and 33, 35 and 18–21 minutes during it @geotab-gardiner-follow-up.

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
price of a car, its insurance or a parking space, so a 401 trip would cost only about #pct(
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
    expressways, the car's running cost and parking at one end are added at today's cost for one car
    occupant, as in @fig-trip-funding-road. Car ownership is left out, as in the rest of the
    report.],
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
    [Typical cost of mostly tunnelled metros in the cheapest countries, not the single cheapest
      project, in 2023 international dollars @uoft-transit-costs-canada-2025. Seoul's Shinbundang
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
    [About US\$100,000 per metre (2017 PPP) for European and Chinese metro trains
      @levy-rolling-stock-2024, against about #cad(O.bench.train_per_m.toronto / 1e3) k per metre
      for Toronto's Line 2 order. Line 2’s 55 trains would cost #cad(O.l2.trains_M) M, not #cad(
        L.trains_cost_M,
      ) M. Line 1’s trains were bought for less than the benchmark, about #cad(
        L1.trains_cost_M * 1e3 / (76 * 138),
      ) k per metre at their contract values, so their cost is unchanged],
    [#g("C")],

    [Subway operations],
    [#cad(O.best.opex_per_car_km, dec: 2) per car-km],
    [London \$6.2, Berlin \$6–7, Paris about \$6 per car-km (2024 PPP US\$)
      @levy-subway-operating-costs-2026, against about #cad(O.bench.opex_per_car_km.line2, dec: 2)
      on Line 2. Same service as today],
    [#g("C")],

    [Subway ridership],
    [+#fmt((O.ridership_gain - 1) * 100)%],
    [*Pure assumption,* added to #UY.year’s ridership (@usage-year). Both lines have spare capacity
      off-peak (@fig-hourly)],
    [#g("D")],

    [Road construction],
    [#cad(O.best.road_construction_per_lane_km / 1e6, dec: 1) M per lane-km],
    [FHWA "normal cost" for adding a lane in a major urbanized area (US\$15.4 M per lane-mile, 2014)
      @sustainablehighways-cost-per-mile, which assumes the land is already owned, as it is for both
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
    [German federal motorways' "investive maintenance" (€83,826 per km, 2005) per lane, times 1.5
      for urban roads @eu-road-infrastructure-costs-2008. Renewal is assumed to stay on schedule,
      with no catch-up like the Gardiner rebuild],
    [#g("C")],

    [Road operations],
    [#cad(O.best.road_om_per_lane_km / 1e3) k per lane-km per year],
    [German federal motorways' routine maintenance and operation (€39,383 per km, 2005) per lane,
      times 1.5 for urban roads @eu-road-infrastructure-costs-2008],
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
Low-cost metro builders have in-house engineering staff, standardized shallow stations,
design-bid-build contracts with itemized prices and fast approvals @transitcosts-final-report
@uoft-transit-costs-canada-2025. The low road upkeep assumes maintenance is never deferred, and
congestion pricing needs provincial permission that was refused in 2017. Some levers are within
reach. Line 1 already has automatic train control, Line 2 is getting it, and the 407 shows that
priced roads flow freely.

= How Much of Each Total Is Published <transparency>

How much of each corridor's total cost rests on published data differs widely between the corridors
(@fig-grades).

#figure(
  {
    let W = 300pt
    charttitle([How much of each corridor's total cost rests on published data], [Share of the
      corridor's total annual cost (historical basis), not per trip])
    let g1 = d.grades_M.l1
    let gl = d.grades_M.l2
    let gh = d.grades_M.h401
    let gg = d.grades_M.gdvp
    let tg2 = gg.A + gg.B + gg.C + gg.D
    let t1 = g1.A + g1.B + g1.C + g1.D
    let tl = gl.A + gl.B + gl.C + gl.D
    let th = gh.A + gh.B + gh.C + gh.D
    let parts(gr, t) = ("A", "B", "C", "D")
      .filter(k => gr.at(k) > 0)
      .map(k => (
        v: gr.at(k) / t,
        fill: grade-colors.at(k),
        name: if gr.at(k) / t > 0.2 { k + ": " + grade-names.at(k) } else { k },
        val: pct(gr.at(k) / t),
      ))
    set align(left)
    v(4pt)
    grid(
      columns: (78pt, auto),
      row-gutter: 10pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#cname(l1c)[Line 1]], bar(parts(g1, t1), W),
      barlabel[#cname(ttc)[Line 2]], bar(parts(gl, tl), W),
      barlabel[#cname(hwy)[401]], bar(parts(gh, th), W),
      barlabel[#cname(gdc)[Gardiner–DVP]], bar(parts(gg, tg2), W),
    )
    v(2pt)
    align(center, text(font: "Fira Sans", size: 7.5pt)[#g("A") #grade-names.A #h(6pt) #g("B")
      #grade-names.B #h(6pt) #g("C") #grade-names.C #h(6pt) #g("D") #grade-names.D])
  },
  caption: [Share of each corridor's annual cost (historical basis) by the transparency grade of its
    least transparent input. For the subways, only original construction, Line 2’s new trains and
    Line 1’s signalling are published line by line, and Line 1’s trains are priced from the
    contracts for 420 of its 456 cars. No cost component is published for the 401 segment. For the
    Gardiner–DVP, the City's published capital plan covers the largest cost. See @grades for the
    grades.],
) <fig-grades>

#table(
  columns: (1.15fr, 0.32fr, 0.32fr, 0.36fr, 0.42fr, 3fr),
  align: (left, center, center, center, center, left),
  table.header[Item][#text(fill: l1c)[L1]][#text(fill: ttc)[L2]][#text(fill: hwy)[401]][#text(
    fill: gdc,
  )[G–D]][Why],
  [Usage counts],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [Weekday boardings by line (TTC) and traffic by segment (MTO, 2–5 years late, and City counts).
    This row grades what is published. This report's rounded average for the whole 401 stretch,
    built from those counts, is #g("B") (@h401-usage)],

  [Trip length / occupancy],
  [#g("D")],
  [#g("D")],
  [#g("D")],
  [#g("D")],
  [No one publishes passenger-km by line or origin–destination data by road segment. The City's ramp
    counts give the DVP's average trip, and a 1998 study of MTO's 1992 loop counts the 401's
    (@bt-findings), but not the Gardiner's or the whole corridor's],

  [Original construction cost],
  [#g("A")],
  [#g("B")],
  [#g("B")],
  [#g("B")],
  [Subway sections and both City expressways are on record (the 1966 subway project is split by
    length). The 401’s 1960s widening is known only section by section, from the Department of
    Highways' figures as newspapers reported them (@h401)],

  [Replacement cost],
  [#g("C")],
  [#g("C")],
  [#g("D")],
  [#g("D")],
  [Comparable subway projects publish budgets. MTO publishes no unit costs and has not released a
    cost for Highway 413, which outside estimates put at \$6–10 B or more
    @eunomia-freight-escape-2023. No rebuild estimate exists for the Gardiner–DVP as a whole],

  [Renewal],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [#g("A")],
  [The City's capital plan lists the Gardiner–DVP total (\$1,888 M over 10 years). The TTC's plan is
    by portfolio, not line, though Line 1’s signalling and Line 2’s new trains are itemized. MTO has
    only individual tenders],

  [Operations],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [The TTC reports only systemwide costs and MTO only a provincewide total. The City's expressway
    maintenance figures are dated (2011) and scattered],

  [User payments],
  [#g("B")],
  [#g("B")],
  [#g("C")],
  [#g("C")],
  [Fare revenue is published systemwide, while road users' fuel taxes have to be inferred. Neither
    road is tolled],

  [Funding sources],
  [#g("A")],
  [#g("A")],
  [#g("B")],
  [#g("A")],
  [TTC tables list every capital funding source by year, and the City and Province published the
    Gardiner–DVP transfer amounts. The 401’s funder is clear, but its revenue sources cannot be
    traced],
)

The City is the most open about its expressways and the TTC about its agency-wide finances, while
MTO is the least open. The TTC publishes more financial detail than MTO, but only for the agency as
a whole, so a cost for one subway line has to be allocated, as this report does. MTO's spending is
visible only as provincewide program totals and individual tender notices, and no segment-level 401
cost can be checked against an official figure. The 401’s low cost per rider is real, but it is the
least verifiable result in this report.

= Costs Excluded from All Four Corridors <excluded>

The costs below are left out of the totals for all four corridors, either because they are not
quantified in this report or because they are not caused by the commute.

#table(
  columns: (1.4fr, 2.2fr, 2.2fr),
  align: (left, left, left),
  table.header[Cost][#text(fill: l1c)[Line 1] and #text(fill: ttc)[Line 2]][#text(fill: hwy)[401]
    and #text(fill: gdc)[Gardiner–DVP]],
  [Land (opportunity cost)],
  [Mostly under city streets, with #fmt(L1.land_km2, dec: 2) km² (Line 1) and #fmt(
      L.land_km2,
      dec: 2,
    ) km² (Line 2) above ground (@glance-methods). The main holdings are the yards (Wilson,
    Davisville, Greenwood, Keele), Line 1’s open sections in the Allen Road median, and Line 2’s open
    sections near Warden and Kipling and its viaducts over the Don and Humber valleys. The City land under the TTC's commuter lots, about
    #cad(
      L.parking.lots_land_M,
      dec: 1,
    ) M a year or #ptrip(L.parking.land_ry) per trip, is also left out],
  [A strip #fmt(H.land_km2_per_km * 1000) m wide on average with its interchanges, #fmt(
      H.land_km2,
      dec: 1,
    ) km² in total (@glance-methods). At Toronto land values of \$0.5–2 B per km², that is #cad(
      H.land_km2 * 0.5e9 / 1e9,
      dec: 1,
    )–#cad(H.land_km2 * 2e9 / 1e9, dec: 1) B, or #cad(H.land_km2 * 0.5e9 * 0.03 / 1e6)–#cad(
      H.land_km2 * 2e9 * 0.03 / 1e6,
    ) M a year at a 3% real return. This could exceed every other 401 cost combined, and it appears
    in no budget. The Gardiner–DVP's #fmt(G.land_ha / 100, dec: 1) km² include waterfront and ravine
    land of similar or higher value. The land under destination parking is also left out, about
    #ptrip(H.parking.land_ry) (401) and #ptrip(G.parking.land_ry) (Gardiner–DVP) per trip at VTPI's
    land values],

  [Parking at the home end],
  [Only for riders who own a car anyway; not caused by the subway trip],
  [The driveway, garage or street space where the car is kept overnight, roughly \$1,000–\$3,500 a
    year per car at the rates in @parking. Most households keep it whether or not they commute by
    car],

  [Collisions, beyond public health care],
  [About #fmt(CL.l1.killed + CL.l2.killed) people killed a year, mostly harming themselves, and some
    #sig(
      (CL.l1, CL.l2).map(X => X.customer_injuries + X.track.major + X.track.minor).sum(),
    ) people injured. Their public health care is in the totals (Other); the rider's own health plan
    or pocket pays a little more (@collisions)],
  [About #fmt(CL.h401.killed) (401) and #fmt(CL.gdvp.killed, dec: 1) (Gardiner–DVP) people killed
    and #sig(CL.h401.injured + CL.gdvp.injured) injured a year. Their public health care is in the
    totals (Other), but the accident benefits auto insurers pay, about #fmt(
      CL.gdvp.per_trip.insurers.at(1) * 100,
    )–#fmt(
      CL.h401.per_trip.insurers.at(1) * 100,
    )¢ per trip, are inside the insurance premium, counted with owning the car (@collisions).
    Property damage and lost work are not costed],

  [Emissions, noise, air quality],
  [About #sig(L1.co2_t) t (Line 1) and #sig(L.co2_t) t (Line 2) CO#sub[2]e a year (@fig-glance), not
    given a dollar value],
  [About #sig(H.co2_cars_t + H.co2_trucks_t) t (401) and #sig(
      G.co2_cars_t + G.co2_trucks_t,
    ) t (Gardiner–DVP) CO#sub[2]e a year including trucks, not given a dollar value. The federal
    fuel charge priced part of this until April 2025],

  [Travel time], [Not costed], [Not costed (congestion is severe)],
)

= Collisions, Health Care and Policing <collisions>

#let sub-injured(X) = X.customer_injuries + X.track.major + X.track.minor
The health care that collision injuries need adds about #ct(CL.h401.per_trip.total.at(1)) to a trip
on the 401 and #ct(CL.gdvp.per_trip.total.at(1)) on the Gardiner–DVP, against under 1¢ on the
subways. Most of the expressways' share is paid by auto insurers and is already inside the insurance
premium that is counted with owning the car (@own-costs). The public part, hospitals, physicians and
ambulances, is in each corridor's total under Other (@cost-categories): about #ct(
  CL.h401.per_trip.public.at(1),
) per 401 trip, #ct(CL.gdvp.per_trip.public.at(1)) per Gardiner–DVP trip and #ct(
  CL.l1.per_trip.public.at(1),
) per Line 1 trip.

For each person-km, the expressways injure only slightly more people than the subways, and the
subways' deaths are mostly people harming themselves. The difference in cost comes from the care
afterwards. A crash injury often needs months of physiotherapy, rehabilitation or attendant care,
while most subway injuries are falls on stairs and escalators that are treated in one visit.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[People a year][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401]][#text(fill: gdc)[Gardiner–DVP]],
  [Killed],
  ..(CL.l1, CL.l2).map(X => [#fmt(X.killed)]),
  ..(CL.h401, CL.gdvp).map(X => [#fmt(X.killed, dec: 1)]),
  [Injured],
  ..(CL.l1, CL.l2).map(X => [#sig(sub-injured(X))]),
  ..(CL.h401, CL.gdvp).map(X => [#sig(
    X.injured,
  )]),
  [Admitted to hospital],
  ..(CL.l1, CL.l2).map(X => [#fmt(X.admitted + X.track.major)]),
  ..(CL.h401, CL.gdvp).map(X => [#fmt(X.admitted)]),

  [Killed or injured per billion person-km],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#sig(X.killed_injured_per_B_pkm)]),
)

The subway figures count riders injured in stations and on trains and people struck by trains or
fallen to the tracks, of whom about three in four were harming themselves @ho-2021-subway-trauma.
The expressway figures count everyone hurt in a collision, trucks included, and are averages for
2015–2019. Injured means reported to the police on the expressways and to the TTC on the subways.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Health care, per trip][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  [Public: hospitals, physicians and ambulance],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.public.at(1))]),
  [#indent repaid by auto insurers],
  [–], [–], ..(CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.levy.at(1))]),
  [Auto insurers' accident benefits],
  [–], [–], ..(CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.insurers.at(1))]),
  [Rider's own health plan or pocket],
  ..(CL.l1, CL.l2).map(X => [#ct(X.per_trip.private.at(1))]), [Not estimated], [Not estimated],
  [*Total*],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [*#ct(X.per_trip.total.at(1))* #text(
      fill: luma(110),
    )[(#ctr(X.per_trip.total))]]),
  [*Public, less what auto insurers repay*],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [*#ct(X.per_trip.net_public.at(1))*]),
  [Total per rider-year],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#cad(X.per_ry.total.at(1))]),
)

== Who Pays <collision-payers>

Ontario's health plan pays for hospital and physician care whatever the cause of an injury. For a
motor vehicle collision, it cannot recover that cost from a driver insured in Ontario
@ontario-health-insurance-act. Auto insurers instead pay the province a fixed #cad(
  CL.levy / 1e6,
  dec: 1,
) M a year @ontario-insurance-act @ontario-reg-401-96, unchanged since 2006. Spread over the
injuries the police record in Ontario, it covers about #pct(CL.levy_share.at(1)) of their public
cost at this report's central estimate, and #pct(CL.levy_share.at(2)) at the high end, which counts
the care an injury needs over a lifetime. The public cost of a corridor's injuries reduced by that
share is the part insurers do not repay. The totals count the whole public cost, since the levy
comes out of premiums, which are counted only with owning the car.

Accident benefits pay for the care the health plan does not, such as physiotherapy, rehabilitation,
attendant care and assessments, up to \$65,000 for most injuries and \$1 M for a catastrophic one
@ontario-reg-34-10-sabs. Across Ontario they come to about #cad10(CL.per_injured.insurers.at(1)) for
each injury the police record, against about #cad10(CL.per_injured.public.at(1)) of public care.
They are paid from insurance premiums, which this report counts with owning the car, so they are not
added again.

Accident benefits do not cover a subway injury, since an automobile does not include rolling stock
that runs on rails @ontario-insurance-act. The health plan and hospitals pay nearly all of the care,
and the rider's own health plan or pocket pays for physiotherapy and similar care beyond it. The
TTC's own accident claims are paid from its operating budget @ttc-2019-financial-statements, which
is already in the subways' totals.

These are health-care costs only. Property damage, lost work and any value placed on a life are not
included, nor are the costs of insurers' own medical assessments, workplace insurance for people
injured while driving for work, or the share of crash care paid by workplace health plans.

== How the Figures Are Built <collision-methods>

/ 401 casualties: No count for the segment is published. The Ontario Road Safety Annual Report gives
  the people killed and injured on all provincial highways in Toronto each year @mto-orsar-2015
  @mto-orsar-2016 @mto-orsar-2017 @mto-orsar-2018 @mto-orsar-2019. Divided by the vehicle-km on
  those highways @mto-traffic-volumes, this gives #fmt(
    CL.rates_per_100M_vkm.killed,
    dec: 2,
  ) killed and #fmt(CL.rates_per_100M_vkm.injured) injured per 100 M vehicle-km for 2015–2019, which
  is applied to the segment's vehicle-km.
/ Gardiner–DVP casualties: The people killed are counted from the City's data on collisions that
  kill or seriously injure someone @toronto-ksi, on the mainlines and on the DVP south of the 401.
  The Toronto Police's data on all collisions places expressway collisions at nearby intersections,
  so the people injured are estimated at the Toronto freeway rate. The rate of people killed or
  seriously injured supports this, at #fmt(CL.gdvp.ksi_per_100M_vkm, dec: 2) per 100 M vehicle-km
  against #fmt(CL.toronto_ph_ksi_per_100M_vkm, dec: 2) on Toronto's provincial highways. Over
  2015–2024 the Gardiner–DVP averaged #fmt(CL.gdvp.killed_2015_2024, dec: 1) people killed a year.
/ Severity: Of the people injured in vehicles in Ontario in 2019, #pct(CL.severity.major) were
  admitted to hospital, #pct(CL.severity.minor) were treated in emergency and released and the rest
  did not go to hospital @mto-orsar-2019.
/ Subway casualties: The TTC reported about #fmt(CL.subway.injury_rate_per_M, dec: 1) subway
  customer injuries per million boardings in 2019, read from a chart in its CEO's Report
  @ttc-ceo-report-2020-03. Half are assumed to be treated in hospital (30–70% in the range), and the
  share of those admitted is that of falls on stairs @pho-cost-of-injury-ontario-2024. People struck
  by trains or fallen to the tracks are the TTC's count for 2019, #CL.subway.track_2019.killed
  killed, #CL.subway.track_2019.major seriously and #CL.subway.track_2019.minor slightly injured
  @ttc-ped-business-case-2025, split between the lines by the delay log's incidents of a train in
  contact with a person @toronto-ttc-subway-delay.
/ Public cost per road injury: The same method as for the subways, so that the two are counted
  alike. Each injury the police record is charged the direct cost per motor vehicle case
  @pho-cost-of-injury-ontario-2024, by how it was treated @mto-orsar-2019: a hospital stay (with
  lasting disability as often as among all those admitted) or a visit to emergency. The public share
  of ambulance trips is added @toronto-252552-paramedic-budget-2025. The low end is the first-year
  public cost of each hospital-treated case. The high end is the lifetime public cost of one year's
  motor vehicle injuries in Ontario @hsprn-mva-public-cost-2016 divided by the injuries the police
  recorded in 2019. It takes in injuries the police never record and care in later years, but also
  off-road and non-traffic crashes.
/ Accident benefits per road injury: Ontario's accident benefits for medical, rehabilitation and
  attendant care in 2013 @marshall-2017-auto-insurance-review divided by the same injuries. The low
  end is what was invoiced per claimant in 2019 @ibc-hcdb-2026h1, which leaves out attendant care
  and drugs. The high end divides by 2019's police count, which fell by a fifth while claims did
  not.
/ Deaths and subway injuries: The direct health-care cost per case @pho-cost-of-injury-ontario-2024,
  that of falls on stairs for subway riders and of motor vehicle injuries for people struck by
  trains, with lasting disability as often as after a road crash. The rider's own share is assumed
  to be 15% (5–30%).
/ Per trip: Expressway costs are shared between cars and trucks by vehicle-km, and the cars' share
  is divided by car occupants' trips. Subway costs are divided by boardings.

== Policing and Fire Response <policing>

Policing adds about #ct(PO.h401.per_trip.police.at(1)) to a 401 trip, #ct(
  PO.gdvp.per_trip.police.at(1),
) to a Gardiner–DVP trip and #ct(PO.l1.per_trip.police.at(1)) to a Line 1 trip, at the central
figures below, which each corridor's total counts under Other (@cost-categories). On the subways
most of it is the TTC's own Special Constables, whose cost is taken out of the subways' operating
cost so that it is counted once, with policing, as on the other corridors. What the Toronto Police
adds in the subway is not published, and could be anywhere from nothing to about #ct(
  PO.l1.tps_per_trip.at(2),
) per trip on top.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Policing and fire][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  [Police, \$ M a year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => upto(X.police_M.at(1), X.police_M.at(2), x => fmt(
    x,
    dec: 1,
  ))),
  [Fire, \$ M a year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [#fmt(X.fire_M, dec: 1)]),
  [*Police and fire, per trip*],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [*#ct(X.per_trip.total.at(1))* #text(
      fill: luma(110),
    )[(up to #ct(X.per_trip.total.at(2)))]]),
  [Per rider-year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [#cad(X.per_ry.total.at(1))]),
  [#indent of which Special Constables, per trip],
  ..(PO.l1, PO.l2).map(X => [#ct(X.special_constables_per_trip)]), [–], [–],
)

The Ontario Provincial Police (OPP) patrols the 401 and is paid by the Province through its policing
ministry, not from the highway budget this report counts. The Toronto Police patrols the
Gardiner–DVP and is paid by the City. The documents on the Province's takeover of the two roads in
fall 2027 do not say who will police them afterwards @toronto-288630-gardiner-dvp-transfer-2026.

The TTC's Special Constables cost \$27.4 M in 2024 @ttc-254416-special-constable-2024, and #pct(
  PO.subway.special_constables_subway_share,
) of their calls were on the subway @ttc-254417-special-constable-report-2024. That share of their
cost is counted here and left out of the subways' operating cost. The TTC's community safety program
of station staff, guards and outreach workers (#musd(31.7) in 2026 across all modes, paid for with
one-time money from the Province) is not policing and is not taken out @ttc-287330-safety-2026. The
Toronto Police also answers calls in the subway, investigates crimes there and, since November 2025,
has had #PO.subway.tps_nco_line1 neighbourhood officers on Line 1 between Union and Eglinton
@ttc-287330-safety-2026 @tps-news-64697-2025-12-01.

Fire and paramedic costs are small. Toronto Fire answers about #sig(PO.h401.fire_calls) collisions a
year on the 401 segment and #sig(PO.gdvp.fire_calls) on the Gardiner–DVP, against about #sig(
  PO.fire_calls.subway,
) fire and rescue calls in the subway @toronto-tfs-incidents. Paramedics are already in the
health-care cost above, as the public share of ambulance trips.

/ Expressway policing: No police service publishes what it spends on one road. The 407 ETR pays over
  \$8 M a year for an OPP detachment of over 30 officers that polices its 108 km @etr407-opp-2026,
  about \$#fmt(PO.per_1000_vkm_407, dec: 2) per 1,000 vehicle-km @etr407-results-2019. This rate is
  applied to each expressway's vehicle-km. The 407 reports a collision rate 60% below that of the
  other 400-series highways, so if police time follows collisions rather than traffic, the 401 and
  the Gardiner–DVP need #fmt(PO.collision_factor, dec: 1) times as much, the upper end.
/ Subway policing: The subway's stations, trains and tunnels saw #fmt(
    PO.mci_subway_share.at("2019") * 100,
    dec: 1,
  )% of the major crimes reported in Toronto in 2019 @toronto-tps-mci. The same share of the Toronto
  Police's budget for response, patrol and investigations @toronto-tps-program-summary-2024 is
  #musd(PO.subway.tps_max_M). This is an upper bound, since some of that crime would happen
  elsewhere without the subway, and half of it is used as the central figure. It is shared between
  the lines by boardings and added to the Special Constables. The lower end is the
  #PO.subway.tps_nco_line1 officers dedicated to Line 1 @tps-news-64697-2025-12-01, at the Toronto
  Police's 2024 gross budget per approved position, #cad10(PO.subway.tps_per_position)
  @toronto-tps-program-summary-2024, or #musd(PO.subway.tps_nco_line1_M). Line 2's lower end is
  zero.
/ Fire response: Toronto Fire's calls to vehicle collisions whose location names the 401, the
  Gardiner or the DVP, ramps included, and its subway fire and rescue calls, a year over 2023–2025
  @toronto-tfs-incidents. The 401's calls cover the whole highway in Toronto and are cut to the
  segment by vehicle-km. Each call is charged Toronto Fire's average cost per emergency incident,
  #cad10(PO.fire_per_incident) @toronto-242354-fire-budget-2024. Most of that is the cost of keeping
  stations ready, so the cost the corridors add is lower.

= What a Return on Capital Would Add <capital>

#let CP(X) = X.capital
#let cf(X) = fmt(CP(X).capital_factor, dec: 1)
Every construction cost in this report, whether a subway tunnel, an expressway or a parking garage,
is spread evenly over its life with no interest. This is how public accounts treat an asset that is
already paid for, and it treats the four corridors and the parking alike, but it leaves out what the
money could have earned elsewhere. Charging a real return of #pct(d.capital_rate) a year over the
same lives turns each even charge into a level loan payment. This multiplies the charge by about
#cf(L1) for a 100-year tunnel, #cf(H) for a 75-year road and 1.7 for a 40-year train or parking
garage. Renewal, which is paid for as it is done, and operations do not change.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[\$ per trip: no interest → #pct(d.capital_rate) return][#text(fill: l1c)[Line
    1]][#text(fill: ttc)[Line 2]][#text(fill: hwy)[401 (car occupant)]][#text(
    fill: gdc,
  )[Gardiner–DVP (car occupant)]],
  [Total cost, historical basis],
  ..(L1, L, H, G).map(X => [#ptrip(X.ry.total_hist) → #ptrip(CP(X).total_hist)]),
  [Total cost, replacement basis],
  ..(L1, L, H, G).map(X => [#ptrip(X.ry.total_repl) → #ptrip(CP(X).total_repl)]),
  [Parking at one end],
  ..(L1, L, H, G).map(X => [#ptrip(X.parking.ry) → #ptrip(X.parking.ry + CP(X).extra_parking)]),
  [All-in, historical basis (with the car's running costs)],
  ..(L1, L, H, G).map(X => [#ptrip(CP(X).allin_hist - CP(X).extra_hist - CP(X).extra_parking) →
    #ptrip(
      CP(X).allin_hist,
    )]),
)

A return on capital raises every figure but changes no ranking. On the historical basis, it adds the
most dollars to the subways (#ptrip(CP(L1).extra_hist) and #ptrip(CP(L).extra_hist) per trip) and
the largest share to the 401 (#pct(CP(H).extra_hist / H.ry.total_hist)). On the replacement basis,
it nearly doubles the totals of the subways and of the 401, because construction is then the largest
part of their cost. A subway line that would cost tens of billions to rebuild ties up far more
capital per rider than a road does.

For the subways, the return is charged on the trains and signalling as well as the tunnels. For
drivers, it is charged on the parking space but not on the car, whose ownership cost (@own-costs)
already includes depreciation. Green P's spaces are left as they are in the City's own accounts.

#heading(numbering: none)[References] <references>

This report is licensed under #link("https://creativecommons.org/licenses/by/4.0/")[CC BY 4.0]\; its
source, model and data are at #link(REPO)[github.com/siefkenj/toronto-transit]. The works cited
below belong to their authors and publishers and keep their own licences (`sources/NOTICE.md`). The
subway and road icons are from Font Awesome Free 6.5.2 by Fonticons, Inc. (#link(
  "https://fontawesome.com",
)[fontawesome.com]), used under #link("https://creativecommons.org/licenses/by/4.0/")[CC BY 4.0] and
recoloured. Local copies of the sources are in `sources/` (plain text in `sources/text/`), each
named by its citation key in `report/references.yml`. The calculations are in `data-analysis/`:
`model.py` (the cost model), `backtest.py` (back-tests and error bars), `flow401.py` (the 401 hour
by hour), `hourly.py` (people through the busiest points), `trips.py` (trips per hour),
`congestion.py` (the 2016 speed data), `land.py` (above-ground land, measured), `ramps.py` (the
DVP's average trip, from ramp counts), `subway_delays.py` (delay per subway trip), `ridehail.py`
(Uber and Lyft fares), `gta_flows.py` (the funding and population streams), `collisions.py`
(collision casualties and their health care), `policing.py` (police and fire response) and `map.py`
(the map); `fetch_open_data.py` downloads the open data the land, ramp, delay, ride-hail, collision,
policing, map and hourly scripts use. Each writes one file in `data-analysis/output/`, named after
it, which this document reads; `run_all.py` runs them in order.

#{
  set text(size: 9pt)
  bibliography("references.yml", style: "apa-numbered.csl", title: none)
}
