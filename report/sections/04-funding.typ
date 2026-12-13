// Section 4: Government Funding.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

  = Government Funding <gta-flows>

  Figures in this section are computed using the median funding levels from the last ten years (2015
  to 2024), except those for the four corridors, which are 2024 operating costs and a steady yearly
  average for renewal (@cost-categories), less 2024 fares and the TTC's other revenue. Since several major transit projects have been ongoing in the GTA, the government has
  been spending more money on transit than on road projects (#bn(GM.gta_transit) for transit to #bn(
    GM.gta_roads,
  )). Comparing just subways to expressways gives a larger gap, with the government spending about #fmt(
    (GM.corridors.l1 + GM.corridors.l2) / (GM.corridors.h401 + GM.corridors.gdvp),
    dec: 1,
  ) times as much on Lines 1 and 2 (#mn(GM.corridors.l1 + GM.corridors.l2)) as on the 401 and the
  Gardiner–DVP (#mn(GM.corridors.h401 + GM.corridors.gdvp)).

  @fig-gta-flows shows a breakdown of government spending on transportation in the GTA with Federal
  (Ottawa) and Provincial (Ontario) and Municipal (GTA governments) funding. Its Rest of Ontario bar
  holds provincial and federal money only. Municipalities there spend about #bn(GM.mun_rest) more of
  their own, which the figure leaves out. With that money counted, public spending comes to about
  #cad10(GF.per_person.rest_with_municipal) a resident in the rest of Ontario, against about
  #cad10(GF.per_person.gta) in the GTA.

  #let gta-fig = [#figure(
    gta-flows-chart(),
    caption: [
      Breakdown of government spending on transportation in the GTA with Federal (Ottawa) and
      Provincial (Ontario) and Municipal (GTA governments) funding. Splits are given for
      Subway/Expressway/Other road funding. Funding levels are the median of the last ten years
      (2015 to 2024), except for the four corridors, which use 2024 operating costs and a yearly
      average for renewal. The Rest of Ontario bar leaves out what its own municipalities spend.

      Sources: Municipal spending from Ontario's Financial Information Returns @fir-2015-2024, Open
      Government Licence – Ontario. Provincial and federal spending from the Ontario budgets
      @ontario-budgets, the Public Accounts of Ontario @ontario-public-accounts, and Metrolinx's
      financial statements @metrolinx-annual-reports @metrolinx-fs-2024-25. Population from
      Statistics Canada's 2021 Census @statcan-census-2021 @statcan-2021-gaf, Statistics Canada Open
      Licence.],
  ) <fig-gta-flows>]
  #gta-fig

  #gta-flows-table()

  See @gta-data for details about how these figures are calculated.

]

#show: standalone.with(4)
#body
