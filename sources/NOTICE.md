# Third-party materials: not covered by this repository's licenses

Everything in this `sources/` folder was written and published by someone else: government
reports and budgets, agency data, news articles, Wikipedia pages, research papers, blog posts
and datasets. It is kept here only so that every figure in the report can be checked against the
document it came from, as it read when the report was written.

**These files are not licensed under CC BY 4.0 or MIT.** Each remains under its original
copyright and licence, as set by its author or publisher (for example: Wikipedia text under
CC BY-SA 4.0; U.S. federal data such as the National Transit Database and FHWA statistics in the
public domain; Statistics Canada data under the Statistics Canada Open Licence; City of Toronto and Ontario documents under their own terms of use; news articles,
papers and reports under their publishers' copyright). Nothing in this repository grants any
right to them beyond what their own licences and applicable law (such as fair dealing for research
and criticism) allow. Where to find each original is listed in the report's References.

The City of Toronto and Ontario open datasets in `congestion/`, `hourly/` and `funding/` (the municipal Financial
Information Returns) are used under the Open Government Licence – Toronto and the Open Government Licence – Ontario. `congestion/caa-bottlenecks-2017.pdf` is
recompressed (images at lower resolution) to keep the repository small; the text is unchanged.

`opendata/` holds clipped extracts of City of Toronto open datasets (Property Boundaries, Toronto Centreline,
Neighbourhoods,
Traffic Volumes – Midblock Vehicle Speed, Volume and Classification Counts, TTC Subway Delay Data 2019, Private
Transportation Companies trip data 2024, summarized, and the Toronto Police Service's Motor Vehicle Collisions involving
Killed or Seriously Injured Persons, the Gardiner and DVP records only, and Toronto Fire Services' Basic Incident
Details, the expressway collision and subway calls of 2023–2025 only), used under the Open Government Licence –
Toronto, of the Ontario Ministry of Transportation's Traffic Volumes (AADT of the provincial highways in Toronto,
2015–2019), used under the Open Government Licence – Ontario, of the Toronto Police Service's Major Crime Indicators
(counts by premises and location type, 2019 and 2024), used under the terms of its Public Safety Data Portal, of Statistics Canada's
2021 Geographic Attribute File (the 2021 Census populations of Ontario, Toronto and the GTA's regions, and of Toronto's
dissemination areas), used under the Statistics Canada Open Licence, and of OpenStreetMap data (TTC track, yards, stations and bus terminals, and for the report's map Lake Ontario's
shore, the motorways and the City of Toronto's boundary; © OpenStreetMap contributors,
available under the Open Database License, <https://www.openstreetmap.org/copyright>).
`data-analysis/fetch_open_data.py` makes them from the full downloads.

`funding/fir2015-2024-transport.csv` holds the transportation rows of the municipal Financial Information Returns
for 2015–2024 (schedules 40, 51, 12 and 10, every municipality), extracted from the Province's FIR open data "by
schedule and year" files (<https://efis.fma.csc.gov.on.ca/fir/index.php/en/open-data/>). The other three CSVs in
`funding/` are compiled for this repository from published documents too large to keep here, each row citing its
document and page or table: `metrolinx-provincial-funding-2005-2025.csv` (the Province's operating and capital
contributions to Metrolinx and, before 2009, GO Transit, from their audited financial statements and Ontario's Public
Accounts), `ontario-highway-spending-2005-2025.csv` (provincial highway capital from the Ontario budgets'
infrastructure expenditure tables, and highway operations and maintenance from the Public Accounts) and
`ontario-federal-infrastructure-transfers-2005-2025.csv` (federal infrastructure-program transfers to Ontario, from
the Public Accounts' revenue schedule).

`fuel-speed/` holds table A1.3.8 (fuel consumption parameters) of the UK Department for Transport's TAG Data Book (May
2026 v2.03, tag-data-book-v2-03.xlsm from gov.uk), used under the Open Government Licence v3.0: that one sheet, saved as
CSV with its spreadsheet row numbers in the first column and its columns lettered as in the workbook.

`disruptions/` holds TTC Board reports on subway closures (2014–2025), TTC station ridership tables and operating
statistics, a TTC CEO's Report, and copies of the TTC's Reduced Speed Zones page as archived by the Internet Archive's
Wayback Machine (2024–2026), with scripts removed. `disruptions/closures.csv` is compiled from those reports for this
repository. `disruptions/blogto-articles.jsonl` holds the text (headline, date and paragraphs only) of blogTO articles
announcing subway closures, 2015–2026, under blogTO's copyright.

`cars/aaa-your-driving-costs-2025.pdf` and `cars/aaa-your-driving-costs-fact-sheet-2025.pdf` are the American Automobile
Association's 2025 _Your Driving Costs_ brochure and fact sheet, from newsroom.aaa.com, under AAA's copyright.
`backtest/ntd-metrics-rail-bus-extra-2024.json` holds further rows of the U.S. National Transit Database's 2024 metrics
(public domain); the `.txt` beside it gives the address it came from.

The `text/` subfolder holds plain-text extractions of the same documents, made only to search
them; they carry the same terms as the originals.

If you hold rights in any of these files and would like it removed, please open an issue at
<https://github.com/siefkenj/toronto-transit/issues> and it will be taken down.

The Ontario statutes and regulations (`ontario-*.doc`) are copies of the consolidated texts on e-Laws
(<https://www.ontario.ca/laws>), as they read in December 2026. `ho-2021-subway-trauma.xml` is the article's
PubMed Central XML (CC BY-NC-ND 4.0, as published by the Canadian Journal of Surgery).

`hourly/dmg-cordon-2001-appendix.pdf` is the 2001 GTA Cordon Count's technical appendix (McCormick Rankin
Corporation for the Ministry of Transportation, Ontario and its partners, 2003), as published by the Data Management
Group, University of Toronto. `hourly/dmg-2001-central-area-cordon-persons-30min.csv` holds the values read from its
chart of the Central Area boundary's persons by half-hour (p. 40) for this repository. `road-volumes/toronto-svc-*.csv`
are extracts of the City of Toronto's Traffic Volumes raw counts (Open Government Licence – Toronto), made by
`data-analysis/fetch_open_data.py svc`.

`hourly/ccdrs-*-subway-15min.csv` (the Toronto cordon counts of 1998 and 2016 by 15 minutes) and
`hourly/tts2016-start-time-by-n-subway.csv` and `hourly/tts2016-sub-on-by-sub-off*.csv` (cross-tabulations of the
2016 Transportation Tomorrow Survey; the latter for the whole day and by trip start time) were
retrieved from the Data Management Group's data retrieval system (<https://drs.dmg.utoronto.ca>, free registration).
Their copyright belongs to the Data Management Group, University of Toronto, and its funding agencies, whose terms
of use ask that data derived from them be credited to the Data Management Group. `hourly/ccdrs_manual.pdf` and `hourly/corcnt2022.pdf` are that system's user
manual and the list of what each cordon count covered. `text/dmg-tts-2022-data-guide.txt` is the text of the 2022 TTS
data guide (variable definitions and codes, with tabulations back to 1986), kept without the 8 MB PDF.

`text/globe-1963-05-24-401.txt` and `text/globe-1967-11-17-401.txt` are not copies of the articles. They hold only the
sentences the report relies on, quoted for research and criticism under fair dealing (Copyright Act, s. 29), each with
its headline, newspaper, date and page. The articles are © The Globe and Mail and were read in ProQuest Historical
Newspapers: The Globe and Mail.

`construction-prices/` holds extracts of two Statistics Canada tables, used under the Statistics Canada Open Licence:
Ontario's rows of table 18-10-0096-01 (highway construction price indexes, total of all types of construction,
contract work and materials, 1956–1993), and Ontario's investment in transportation engineering infrastructure, in
current and constant dollars, from table 36-10-0608-01 (Infrastructure Economic Accounts, 1981–2025). Only those
rows are kept; the full tables are on Statistics Canada's site. Source: Statistics Canada.
