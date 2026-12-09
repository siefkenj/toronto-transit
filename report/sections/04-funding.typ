// Section 4: Government Funding.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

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
  caption: [Public money for transportation by payer, place, mode, and corridor (top), and Ontario's
    population down to the people who use the corridors (bottom). Percentages are shares of the
    GTA's total. Corridor users are each pair's one-way trips on an average weekday ÷ 2, as each
    person makes a trip there and back. A trip that uses both subway lines, or both expressways, is
    counted once. The rest of Ontario's money leaves out its municipalities' own spending, which the
    diagram does not follow. See @gta-data for details.

    Sources: Municipal spending from Ontario's Financial Information Returns @fir2024, Open
    Government Licence – Ontario. Provincial and federal spending from the Ontario budget
    @ontario-budget-2025-ch3, the Ministry of Transportation's estimates @mto-estimates-2024-25, and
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
  Eglinton and Finch West LRTs, and GO Expansion. Running and renewing Lines 1 and 2 takes #pct(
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

]

#show: standalone.with(4)
#body
