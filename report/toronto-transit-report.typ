// TTC Lines 1 and 2 vs. Highway 401 (Hwy 427 – Kennedy Rd) and the Gardiner–DVP:
// annual cost per trip and per rider, who pays, how transparent each number is, and how good our estimates are.
// All dollar figures are 2026 Canadian dollars (2024 costs, inflated by CPI; past construction by Ontario's
// construction price index) unless marked otherwise.
// Every computed number comes from the analysis outputs in data-analysis/output/ (see data-analysis/run_all.py),
// read by relative path. The compiler's root must contain the repository (the build uses --root .).
//
//
//
// The text is in sections/ (one file per section, each also compilable on its own); the shared definitions and
// the title, names and date are in preamble.typ.
#import "preamble.typ": *

#import "sections/01-corridors.typ": body as corridors
#import "sections/02-usage.typ": body as usage
#import "sections/03-costs.typ": body as costs
#import "sections/04-funding.typ": body as funding
#import "sections/05-methodology.typ": body as methodology
#import "sections/06-data.typ": body as data
#import "sections/a1-takeaways.typ": body as takeaways
#import "sections/a2-ridehail.typ": body as ridehail
#import "sections/a3-per-pkm.typ": body as per_pkm
#import "sections/a4-travel-time.typ": body as travel_time
#import "sections/a5-optimal.typ": body as optimal
#import "sections/a6-transparency.typ": body as transparency
#import "sections/a7-excluded.typ": body as excluded
#import "sections/a8-collisions.typ": body as collisions
#import "sections/a9-capital.typ": body as capital
#import "sections/a10-test-cases.typ": body as test_cases

#show: report-layout.with(meta)
#title-page(meta)

#corridors
#usage
#costs
#funding
#methodology
#data

// ---------- appendices ----------
#counter(heading).update(0)
#set heading(numbering: "A.1", supplement: [Appendix])

#takeaways
#ridehail
#per_pkm
#travel_time
#optimal
#transparency
#excluded
#collisions
#capital
#test_cases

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
