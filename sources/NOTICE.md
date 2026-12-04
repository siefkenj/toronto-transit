# Third-party materials: not covered by this repository's licenses

Everything in this `sources/` folder was written and published by someone else: government
reports and budgets, agency data, news articles, Wikipedia pages, research papers, blog posts
and datasets. It is kept here only so that every figure in the report can be checked against the
document it came from, as it read when the report was written.

**These files are not licensed under CC BY 4.0 or MIT.** Each remains under its original
copyright and licence, as set by its author or publisher (for example: Wikipedia text under
CC BY-SA 4.0; U.S. federal data such as the National Transit Database and FHWA statistics in the
public domain; Statistics Canada data under the Statistics Canada Open Licence, here via the BC Data
Catalogue; City of Toronto and Ontario documents under their own terms of use; news articles,
papers and reports under their publishers' copyright). Nothing in this repository grants any
right to them beyond what their own licences and applicable law (such as fair dealing for research
and criticism) allow. Where to find each original is listed in the report's References.

The City of Toronto and Ontario open datasets in `congestion/`, `hourly/` and `funding/` (the municipal Financial
Information Returns) are used under the Open Government Licence – Toronto and the Open Government Licence – Ontario. `congestion/caa-bottlenecks-2017.pdf` is
recompressed (images at lower resolution) to keep the repository small; the text is unchanged.

`opendata/` holds clipped extracts of City of Toronto open datasets (Property Boundaries, Toronto Centreline,
Neighbourhoods and Neighbourhood Profiles (2021 population),
Traffic Volumes – Midblock Vehicle Speed, Volume and Classification Counts, TTC Subway Delay Data 2019, and Private
Transportation Companies trip data 2024, summarized), used under the Open Government Licence –
Toronto, and of OpenStreetMap data (TTC track, yards, stations and bus terminals, and for the report's map Lake Ontario's
shore, the motorways and the City of Toronto's boundary; © OpenStreetMap contributors,
available under the Open Database License, <https://www.openstreetmap.org/copyright>).
`data-analysis/fetch_open_data.py` makes them from the full downloads.

`fuel-speed/` holds table A1.3.8 (fuel consumption parameters) of the UK Department for Transport's TAG Data Book (May
2026 v2.03, tag-data-book-v2-03.xlsm from gov.uk), used under the Open Government Licence v3.0: that one sheet, saved as
CSV with its spreadsheet row numbers in the first column and its columns lettered as in the workbook.

`disruptions/` holds TTC Board reports on subway closures (2014–2025), TTC station ridership tables and operating
statistics, a TTC CEO's Report, and copies of the TTC's Reduced Speed Zones page as archived by the Internet Archive's
Wayback Machine (2024–2026), with scripts removed. `disruptions/closures.csv` is compiled from those reports for this
repository. `disruptions/blogto-articles.jsonl` holds the text (headline, date and paragraphs only) of blogTO articles
announcing subway closures, 2015–2026, under blogTO's copyright.

The `text/` subfolder holds plain-text extractions of the same documents, made only to search
them; they carry the same terms as the originals.

If you hold rights in any of these files and would like it removed, please open an issue at
<https://github.com/siefkenj/toronto-transit/issues> and it will be taken down.
