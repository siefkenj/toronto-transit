# toronto-transit

**What a year of riding costs: TTC Lines 1 and 2 vs. Highway 401 and the Gardiner–DVP.**
Cost per trip and per rider-year in 2026 Canadian dollars (2024 costs, inflated by CPI) covers:
- construction (amortized), renewal and operations;
- who pays (riders, City, Ontario, Canada);
- how much of each number is actually published;
- back-tested error bars;
- what parking and drivers' own cars add.

Read it at **<https://siefkenj.github.io/toronto-transit/>**, or download the PDF from there.
The site is built by CI from this repository; the page is designed to read well on a phone.

## How it fits together

```
report/            the report: one Typst source builds both the PDF and the web page
data-analysis/     every calculation (Python, standard library only)
  output/          what the calculations produce: one JSON file per script, which the report reads
sources/           downloaded copies of every cited source, with plain text in sources/text/
site/              the web page: build script, Vite config, TypeScript and CSS
```

| Path | What it is |
| --- | --- |
| `report/toronto-transit-report.typ` | The report: its title page, then each section in order. |
| `report/sections/` | The report's text, one file per section (`01-corridors.typ` … `06-data.typ`) and appendix (`a1-takeaways.typ` … `a9-capital.typ`). Compile a file on its own to see and edit just that section, with its own number and the works it cites; references to other sections show as their label in grey. |
| `report/preamble.typ` | What every section shares: the imports, the definitions used by more than one section, the report's title, names and date, and `standalone()`, the wrapper a section uses when compiled on its own. |
| `report/disruptions-chart.typ` | A stand-alone chart of planned subway closures and slow zones, 2016–2026: the trips they affected, then how many there were and the hours of service they took. |
| `report/references.yml` | The bibliography (Hayagriva YAML), cited with `@key` and listed by `report/apa-numbered.csl`: APA 7th edition with the entries numbered. A source with a local copy in `sources/` has that file's name as its key. |
| `report/data.typ` | The analysis outputs the report reads, the short names its text uses for them (`L1`, `H`, `ptrip()` and so on) and number formatting. |
| `report/layout.typ` | The report's look in the PDF and on the web page: page setup and show rules (`report-layout`), the web page around the text with its year slider, the title page, and the pieces the text uses (transparency grades, callouts, benchmark panels). |
| `report/lib.typ` | Helpers shared by the report and its chart files: number formatting, colours, bar and stream-plot drawing, and toggle displays (`toggle()`: a chart with a more detailed second view, swapped by a button on the web page and stacked in the PDF). |
| `report/graphics/` | The report's charts, one file per group. The report imports each chart and adds its caption; compile a file on its own to see and edit just its charts. |
| `report/graphics/corridor-map.typ` | The map of the four corridors that opens the Introduction, on a backdrop of Lake Ontario, the other motorways and the city boundary. |
| `report/graphics/hourly-charts.typ` | The hour-by-hour figures (Trips and Traffic): trips per hour on each corridor through a weekday, and how long a trip takes. |
| `report/graphics/glance-charts.typ` | The use-and-footprint figure (Usage) and the cost-and-time figure (Commuter costs), and the tiles they are made of. |
| `report/graphics/gta-flows-chart.typ` | The stream chart of the GTA's public transportation money and people, from payer to corridor (Government funding). |
| `report/graphics/trip-funding-charts.typ` | The Commuter costs charts: who pays for a year of commuting and what it buys, by subway and expressway and by corridor. |
| `report/graphics/icons/` | The subway and road icons put in front of each corridor's name in charts and headings (`corridor-icon()` and `cname()` in `lib.typ`): Font Awesome Free, CC BY 4.0. |
| `report/fonts/` | Fira Sans (SIL Open Font License); Typst supplies Libertinus Serif. |
| `.devcontainer/` | The build environment (Python 3.12, Node.js 26, Typst 0.15.1), used locally and by CI; also typstyle and vim, set as git's editor and merge tool. |
| `data-analysis/run_all.py` | Runs every analysis script below in dependency order and writes `output/index.json`, then reruns the usage-dependent scripts (`model`, `backtest`, `gta_flows`) for each other year on the web page's year slider (about 75 s in all). |
| `data-analysis/land.py` | Surface land of each corridor, measured: the roads on the City's parcel map, the subways' open track on the same map and their yards and terminals from OpenStreetMap (takes about 45 s). |
| `data-analysis/subway_trips.py` | Each subway line's average trip from the 2016 cordon counts, the average of two estimates: a gravity model of trips between stations fitted to the counts, and the TTS 2016's station-to-station trips scaled to them by time of day. Also the Line 1–2 transfers (TTS, bounded by the platform counts) and the checks against the TTC's peak-hour counts (takes about 30 s). |
| `data-analysis/ramps.py` | The DVP's average trip, measured from the City's counts of its ramps, and the expressway corridors' average trips, fitted to it and to MTO's 1992 loop counts on the 401. |
| `data-analysis/subway_delays.py` | Average unplanned delay per subway trip, from the TTC's 2019 delay log. |
| `data-analysis/ridehail.py` | What each corridor's average trip costs by Uber or Lyft (City ride-hail trip data, 2024 fares). |
| `data-analysis/fetch_open_data.py` | Downloads the City of Toronto, MTO and OpenStreetMap data behind `land.py`, `ramps.py`, `subway_delays.py`, `ridehail.py`, `collisions.py`, `policing.py` and `map.py` and saves clipped extracts in `sources/opendata/` (and the City's raw 401-ramp and Gardiner counts for `flow401.py` and `hourly.py` in `sources/road-volumes/`) (not run by `run_all.py`; the full downloads go to `.cache/`, which git ignores). Statistics Canada's 2021 Geographic Attribute File, for `gta_flows.py` and `map.py`, must be downloaded in a browser into `.cache/open-data/` first. |
| `data-analysis/congestion.py` | Road speeds and travel times by hour of the day (2016 City of Toronto Bluetooth and MTO GPS data). |
| `data-analysis/model.py` | The cost model: every cost, payer, time and footprint figure in the report. Costs are 2024's; usage is one year's (`USAGE_YEAR`, default 2019): the TTC's ridership that year, and for the roads the pre-pandemic counts, scaled from 2022 by the GTHA cordon count. |
| `data-analysis/backtest.py` | Tests each estimating rule against published values and simulates the error bars. |
| `data-analysis/flow401.py` | The 401 hour by hour, section by section, in each direction: a flow model from MTO's section volumes, its hourly counts at Milton and Whitby, and the City's counts of the 401's ramps. |
| `data-analysis/hourly.py` | People per hour through each corridor's busiest points, by hour of the day, and each corridor's maximum capacity. |
| `data-analysis/cordon.py` | Library, no output: the 2016 cordon counts of subway riders by hour, with the hours after 8 p.m. estimated (used by `hourly.py`, `trips.py` and `subway_trips.py`). |
| `data-analysis/trips.py` | Trips per hour on each corridor through an average weekday (each one-way trip counted once), and the peaks the report shows. |
| `data-analysis/linked_trips.py` | Journeys instead of trips: a ride on both subway lines (Line 1–2 transfers, bounded by the interchange platform counts) or on both expressway corridors (DVP–401 ramp counts, Gardiner–427–401 assumed) counted once, and what that does to the per-trip figures. |
| `data-analysis/gta_flows.py` | Public transportation money in Ontario and the GTA by payer, mode and corridor, with a population stream beside it. |
| `data-analysis/collisions.py` | People killed and injured on each corridor a year, the health care their injuries need, and who pays for it: Ontario's health plan, auto insurers' accident benefits (already inside the insurance premium) or the rider (MTO road safety reports, the City's collision data, TTC injury counts and Ontario health-cost studies). |
| `data-analysis/policing.py` | Police and fire response on each corridor a year and per trip, and who pays: the OPP (Province) on the 401, the Toronto Police (City) on the Gardiner–DVP and in the subway, the TTC's Special Constables (already in its budget), scaled from the 407 ETR's OPP detachment, the subway's share of major crimes and Toronto Fire's calls. |
| `data-analysis/map.py` | The map's geometry: the corridors and an OpenStreetMap backdrop, projected to km and simplified, and an optional population-density grid from the 2021 Census's dissemination areas (for `report/graphics/corridor-map.typ`). |
| `data-analysis/disruptions.py` | Subway trips affected by planned closures and slow zones (for `report/disruptions-chart.typ`). |
| `data-analysis/common.py` | Paths and the output format the scripts share. |
| `data-analysis/sanitize_sources.py` | Strips scripts, HTML comments and third-party API keys from the files in `sources/` (see below). |

**Outputs.** Each script writes exactly one file, `data-analysis/output/<script name>.json`, through
`common.write_output`. Every output is a JSON object with the same shape: a `_meta` key saying which script wrote
it, what it is and what it read (other outputs and source folders), and then the script's results, which the
report reads directly (through `output("model")` in `report/lib.typ`). A script that needs another's
results reads them with `common.read_output`. `run_all.py` also writes `output/index.json`, a table of
contents: each output's `_meta`, its file and its top-level keys. With `USAGE_YEAR` set (as `run_all.py` does for the
slider's years), the usage-dependent scripts read and write `output/years/<year>/` instead.

## Building

You need [Typst](https://github.com/typst/typst) 0.15.1, Python 3.12 (standard library only) and Node.js 26 (22 or later works).
The dev container in `.devcontainer/` has all three (and `pdftotext`, for adding PDF sources); open the repository in
it with VS Code's Dev Containers extension or GitHub Codespaces, and its Tinymist preview uses the repository as root and
the vendored fonts, as the build does. CI builds in the same container.

```sh
npm ci
npm run dev       # dev server at http://localhost:5173; rebuilds when the report or the analysis changes
npm run build     # analysis + web page + PDF into _site/
npm run preview   # serve _site/
npm run pdf       # just the PDF, as report/toronto-transit-report.pdf
npm run data      # just the analysis (python3 data-analysis/run_all.py)
```

Typst is run from the repository root with `--root .`, because the report reads `data-analysis/output/`:
`typst compile --root . --ignore-system-fonts --font-path report/fonts report/toronto-transit-report.typ`.
One section on its own: the same command with `report/sections/<file>.typ`.

The web page uses Typst's experimental HTML export. Prose and tables become HTML, so they reflow on small
screens. Each chart is drawn by Typst as an inline SVG, so it looks the same as in the PDF. On a phone, a chart
scrolls sideways and opens full screen when tapped.

**The usage-year slider.** The page has one version per year on the slider in its top bar: `index.html` is the
default year (2019, like the PDF) and `year-<year>.html` the others, each the report compiled with
`--input year=<year>` (`build.sh` builds them all; the dev server builds each the first time the page asks for it).
Moving the slider swaps that year's text into the page and keeps the reader's place (`site/main.ts`); a link can
name a year with `?year=2022`. Years without enough data (2020 and 2021) are on the track but skipped. The slider's
years and what each uses are set in `data-analysis/model.py`.

## Adding a source

Saved web pages carry their publishers' API keys (Google Maps, analytics and so on) in `<script>` tags,
HTML comments and URLs, and GitHub's secret scanning flags them. `data-analysis/sanitize_sources.py` removes every
`<script>` element and HTML comment from the HTML files in `sources/`, and replaces anything shaped like a
credential (in any text file there) with `REDACTED`. The page's visible text is left as it was.

- `npm ci` (or `npm install`) turns on the pre-commit hook in `.githooks/`, which cleans and re-stages any
  file committed under `sources/`. To turn it on without npm: `git config core.hooksPath .githooks`.
- `npm run sanitize` cleans everything in `sources/` by hand.
- CI runs `python3 data-analysis/sanitize_sources.py --check` and fails if anything still needs cleaning.

## Licensing

- **The report** (`report/`, the PDF and web page built from it, and the data the analysis produces in
  `data-analysis/output/`) is licensed under
  [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). See `LICENSE`.
- **The code** (the Python in `data-analysis/`, `site/`, `.githooks/` and the build configuration) is under the MIT License. See `LICENSE-CODE`.
- **The citation style** (`report/apa-numbered.csl`) is adapted from the Citation Style Language project's APA style and
  stays under its licence, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
- **Fira Sans** (`report/fonts/`) is under the SIL Open Font License 1.1. See `report/fonts/OFL.txt`.
- **The subway and road icons** (`report/graphics/icons/`) are from [Font Awesome Free](https://fontawesome.com) 6.5.2 by Fonticons, Inc.,
  under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); the report credits them in its References.
- **Everything in `sources/`** was written by others and remains under its original copyright and licence.
  It is included only so that the report's figures can be checked, and is *not* covered by the licences above.
  See `sources/NOTICE.md`.
