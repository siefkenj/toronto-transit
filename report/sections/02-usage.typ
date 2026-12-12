// Section 2: Usage.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Usage <usage>

Transit usage is benchmarked against #UY.year#if UY.year == 2024 [, the same year as the costs], using the TTC's subway
ridership in that year and #road-basis#if UY.road_basis != "counted" [#footnote[A _cordon count_
    tallies the vehicles and the people in them, on roads, subways, and commuter rail, crossing
    imaginary lines drawn along municipal boundaries and features such as rivers and highways. The
    counts are taken every few years over 12–13 hours of a working weekday @dmg-cordon-2022-trends.]]
(@usage-year), and a _rider-year_ is defined as #RY
one-way trips (commuting twice a day for #WD workdays).

== Subways vs. Expressways <usage-agg>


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
        (401 + Gardiner–DVP). Uncertainty ranges are shown with each estimate (@whiskers). Peak trips
        per hour are at the busiest time of an average weekday, both directions added
        (@fig-hourly-total).

        Note: a single trip that uses both subway lines or both expressways is counted only once
        (@journeys).

        Sources: TTC boardings, schedules, and capacity reports @ttc-2024-boardings
        @ttc-2024-conventional @ttc-service-summary-2024-10-06 @ttc-2019-line1-capacity
        @ttc-line2-modernization-2024; the Data Management Group, University of Toronto (cordon counts
        and the Transportation Tomorrow Survey) @dmg-ccdrs @dmg-tts-2016; Ontario and City of Toronto
        traffic counts @ontario-cordon-2016 @mto-traffic-volumes @toronto-traffic-volumes
        @toronto-83671-road-pricing-2015; road capacity from the Highway Capacity Manual @hcm-7; car
        fuel use by speed @tag-data-book-2026 and Ontario's electricity emissions factors
        @taf-ontario-emissions-factors-2025; land from the City of Toronto's property boundaries and
        centreline @toronto-property-boundaries @toronto-centreline and © #cite(<osm>, form: "prose").
        Open Government Licences – Ontario and Toronto, Open Database License.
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

    While the subway has about #cited(
      <ttc-2019-line1-capacity>,
      <ttc-service-summary-2016>,
      <ttc-line2-modernization-2024>,
      <hcm-7>,
    )[#fmt(
        (HR.l1.capacity_both + HR.l2.capacity_both) / (HR.h401.capacity_both + HR.g427.capacity_both),
        dec: 1,
      ) times the maximum capacity of the expressways], it carries about half of its riders during rush
    hour, while the expressways stay busy all day and so carry more trips overall (@fig-hourly-total).
    There is #cited(<globalnews-401-bottleneck-2025>)[little room to increase the maximum capacity of
      the expressways], with #cited(<hcm-7>)[ramps and merging slowdowns] due to changing numbers of lanes
    limiting capacity (@road-capacity). Subway capacity can be increased by #cited(
      <wiki-line1>,
      <ttc-line2-atc-contract>,
      <ttc-2024-budget-capital-plan>,
    )[advanced signalling and additional trains] to serve higher frequencies. Plans are in the works to
    increase Line 2's capacity from about #fmt(L.capacity) to
    #cited(<ttc-line2-modernization-2024>)[about 33,000 people an hour] in each direction, once
    #cited(<cbc-line2-trains>)[new trains arrive in 2030] and its
    #cited(<ttc-line2-atc-contract>)[new signalling is finished in 2037].

    The subway uses far less land and emits far less. In all, it uses #cited(
      <toronto-property-boundaries>,
      <toronto-centreline>,
      <osm>,
    )[around #fmt(calc.round(sub-land / exp-land * 10) * 10)% of the expressways' land] and produces
    #cited(
      <ttc-ghg-inventory>,
      <taf-ontario-emissions-factors-2025>,
      <mto-cvs-traffic-counts>,
      <tag-data-book-2026>,
    )[around #fmt(sub-co2 / exp-co2 * 100)% of their greenhouse gas emissions]. Since an
    expressway trip is longer, the gap per passenger-km is smaller, at around #fmt(
      calc.round(
        (sub-land / sub-pkm)
          / ((H.car_cost_share * H.land_km2 + G.car_cost_share * G.land_km2) / exp-pkm)
          * 10,
      )
        * 10,
    )% of the land and #fmt((sub-co2 / sub-pkm) / (exp-co2 / exp-pkm) * 100)% of the emissions.

    Peak trips per hour count the trips under way anywhere on a corridor, while maximum capacity
    is the most people who can pass its busiest point, so the first can be larger than the second
    (@hourly).

    See @glance-methods for details about how these figures are calculated.
  ],
  [
    #figure(
      glance-use-chart(),
      caption: [Usage and environmental footprint of each subway (Line 1, Line 2) and each
        expressway (401, Gardiner–DVP). Uncertainty ranges are shown with each estimate (@whiskers). Peak trips per hour are at the busiest time of
        an average weekday, both directions added (@fig-hourly).

        Note: a single trip that uses both subway lines or both expressways contributes to each
        subway/expressway's totals (@journeys).

        Sources: TTC boardings, schedules, and capacity reports @ttc-2024-boardings
        @ttc-2024-conventional @ttc-service-summary-2024-10-06 @ttc-2019-line1-capacity
        @ttc-line2-modernization-2024; the Data Management Group, University of Toronto (cordon counts
        and the Transportation Tomorrow Survey) @dmg-ccdrs @dmg-tts-2016; Ontario and City of Toronto
        traffic counts @ontario-cordon-2016 @mto-traffic-volumes @toronto-traffic-volumes
        @toronto-83671-road-pricing-2015; road capacity from the Highway Capacity Manual @hcm-7; car
        fuel use by speed @tag-data-book-2026 and Ontario's electricity emissions factors
        @taf-ontario-emissions-factors-2025; land from the City of Toronto's property boundaries and
        centreline @toronto-property-boundaries @toronto-centreline and © #cite(<osm>, form: "prose").
        Open Government Licences – Ontario and Toronto, Open Database License.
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
        included in average trip durations for subway trips and expressway times are based on
        average speed data.

        Subway counts are only available from 6 a.m. to 8 p.m., so later hours are estimated. See
        @hourly for details.

        Sources: TTC (station usage and schedules) @ttc-subway-ridership-2019
        @ttc-service-summary-2024-10-06; the Data Management Group, University of Toronto (subway cordon
        counts by hour and the Transportation Tomorrow Survey) @dmg-ccdrs @dmg-tts-2016; Ontario (cordon
        count totals, highway volumes, the 401’s hourly pattern, and speeds) @ontario-cordon-2016
        @mto-traffic-volumes @mto-cvs-traffic-counts @mto-car-speeds-2016 and the City of Toronto (traffic
        counts, Gardiner–DVP volumes, and speeds) @toronto-traffic-volumes @toronto-83671-road-pricing-2015
        @toronto-bluetooth-2016, Open Government Licences – Ontario and Toronto.],
    ) <fig-hourly-total>
  ],
  [
    #figure(
      hourly-corridor-chart(),
      caption: [Trips per hour on each subway and expressway along with the average time a trip
        takes. A trip that changes subway lines or expressways contributes to each total. Waiting
        times are included in average trip durations for subway trips and expressway times are
        based on average speed data.

        Subway counts are only available from 6 a.m. to 8 p.m., so later hours are estimated. See
        @hourly for details.

        Sources: TTC (station usage and schedules) @ttc-subway-ridership-2019
        @ttc-service-summary-2024-10-06; the Data Management Group, University of Toronto (subway cordon
        counts by hour and the Transportation Tomorrow Survey) @dmg-ccdrs @dmg-tts-2016; Ontario (cordon
        count totals, highway volumes, the 401’s hourly pattern, and speeds) @ontario-cordon-2016
        @mto-traffic-volumes @mto-cvs-traffic-counts @mto-car-speeds-2016 and the City of Toronto (traffic
        counts, Gardiner–DVP volumes, and speeds) @toronto-traffic-volumes @toronto-83671-road-pricing-2015
        @toronto-bluetooth-2016, Open Government Licences – Ontario and Toronto.],
    ) <fig-hourly>
  ],
  detail-title: [By Corridor],
)

// hours congested on either expressway, as shaded in the hourly charts
#let slow-hours = range(24).filter(h => CG.slow_hours.h401.at(h) or CG.slow_hours.g427.at(h)).len()
// each mode's share of its day in the six counted rush hours (6-9 a.m., 3-6 p.m.)
#let rush-share(k) = (6, 7, 8, 15, 16, 17).map(h => TR.at(k).trips.at(h)).sum() / TR.at(k).day
// REVIEW on re-run: the expressways carry more trips than the subways (TR.expressways.day > TR.subways.day;
// 1.45 times as many as of this writing, so not "slightly" more).
On an average weekday, the expressways carry more trips than the subways, about #fmt(TR.expressways.day / 1e6, dec: 1)
million against #fmt(TR.subways.day / 1e6, dec: 1) million. The subways' trips are concentrated in the rush hours,
with about #pct(rush-share("subways")) of the day's trips in the six hours from 6 to 9 a.m. and 3 to
6 p.m., against about #pct(rush-share("expressways")) on the expressways. At their busiest, the
subways carry about #k1000(TR.subways.peak) trips an hour and the expressways about #k1000(
  TR.expressways.peak,
), while the expressways carry more from mid-morning to mid-afternoon and from the end of the
evening rush until the next morning's. The expressways are congested for #slow-hours of a weekday's 24 hours (#pct(slow-hours / 24)).

@fig-trip-time compares how long a typical trip takes on each corridor, at rush hour and off-peak.

#figure(
  glance-time-chart(),
  caption: [Time per trip on each subway and expressway, at rush hour and off-peak. Subway times
    include the average wait for a train (dashed), and expressway times are based on average speed
    data. Uncertainty ranges are shown with each estimate (@whiskers). See @travel-time for details.

    Sources: TTC schedules @ttc-service-summary-2024-10-06; Ontario's and the City of Toronto's 2016
    speed data @mto-car-speeds-2016 @toronto-bluetooth-2016, Open Government Licences – Ontario and
    Toronto.],
) <fig-trip-time>

]

#show: standalone.with(2)
#body
