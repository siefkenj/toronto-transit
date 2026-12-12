// Section 1: The Corridors.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= The Corridors <intro>


#import "../graphics/corridor-map.typ": MAP, corridor-map, km
#figure(
  toggle(
    "density",
    [Show population density],
    [Hide population density],
    corridor-map(W: 320pt),
    corridor-map(W: 320pt, density: true),
  ),
  caption: [The four corridors#context if target() == "html" [; the button overlays population
      density] else [, without (top) and with (bottom) population density]. #cname(black, mode: "subway")[Subways]: TTC #text(fill: l1c)[Line 1] (#km(d.l1.length_km)) and #text(
      fill: ttc,
    )[Line 2] (#km(d.l2.length_km)). #cname(black, mode: "road")[Expressways]:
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
the centre of a Greater Toronto Area (GTA) of #cited(<statcan-census-2021>)[#fmt(GP.gta / 1e6, dec: 1)
  million]. The main subways, Toronto Transit Commission's (TTC) Line 1 and Line 2, and
expressways, Highway 401 and the Gardiner--Don Valley Parkway, are shown in @fig-map.

This report compares ridership and costs-per-trip of the TTC's Line 1 and Line 2 with ridership and
costs-per-trip of the busiest sections of the two expressways. The comparison includes direct costs
(fares, fuel, parking) and indirect costs (taxes, government-funded construction).

]

#show: standalone.with(1)
#body
