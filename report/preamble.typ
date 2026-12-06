// What every part of the report shares: the analysis outputs (data.typ), the look (layout.typ), the shared
// definitions and the report's title and names (meta). The report (toronto-transit-report.typ) and each section
// (sections/*.typ) import all of it.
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

// The usage totals (@usage-agg), which the takeaways appendix also uses.
// each pair's trips, a trip on both of its corridors once (@journeys)
#let sub-trips = (L1.boardings_M + L.boardings_M) * LJ.subways.share.at(1)
#let exp-trips = (H.car_trips_M + G.car_trips_M) * LJ.expressways.share.at(1)
#let sub-pkm = (L1.pkm_M + L.pkm_M) / 1000
#let exp-pkm = H.car_pkm_B + G.car_pkm_B
#let sub-land = L1.land_km2 + L.land_km2
#let exp-land = H.land_km2 + G.land_km2
#let sub-co2 = L1.co2_t + L.co2_t
#let exp-co2 = H.co2_cars_t + G.co2_cars_t

// ---------- one section on its own ----------
// A section compiled by itself (sections/*.typ): the report's look, the section's own number (n; appendix: lettered),
// and the works it cites. References to the rest of the report have nothing to point to, so they show as their
// label, in grey.
#let bib-keys = yaml("references.yml").keys()
#let standalone(n, appendix: false, body) = {
  show: report-layout.with(meta)
  set heading(numbering: "A.1", supplement: [Appendix]) if appendix
  show ref: it => if it.element == none and str(it.target) not in bib-keys {
    text(fill: luma(130))[⟨#str(it.target)⟩]
  } else { it }
  counter(heading).update(n - 1)
  body
  heading(numbering: none)[References]
  set text(size: 9pt)
  bibliography("references.yml", style: "apa-numbered.csl", title: none)
}
