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
| `report/toronto-transit-report.typ` | The report. |
| `report/disruptions-chart.typ` | A stand-alone chart of planned subway closures and slow zones, 2016–2026: the trips they affected, then how many there were and the hours of service they took. |
| `report/fonts/` | Fira Sans (SIL Open Font License); Typst supplies Libertinus Serif. |
| `.devcontainer/` | The build environment (Python 3.12, Node.js 26, Typst 0.15.1), used locally and by CI; also typstyle and vim, set as git's editor and merge tool. |
| `data-analysis/run_all.py` | Runs every analysis script below in dependency order and writes `output/index.json`. |
| `data-analysis/land.py` | Surface land of each corridor, measured: the roads on the City's parcel map, the subways from OpenStreetMap (takes about 30 s). |
| `data-analysis/ramps.py` | The DVP's average trip, measured from the City's counts of its ramps (a test of the roads' trip lengths). |
| `data-analysis/subway_delays.py` | Average unplanned delay per subway trip, from the TTC's 2019 delay log. |
| `data-analysis/ridehail.py` | What each corridor's average trip costs by Uber or Lyft (City ride-hail trip data, 2024 fares). |
| `data-analysis/fetch_open_data.py` | Downloads the City of Toronto and OpenStreetMap data behind `land.py`, `ramps.py`, `subway_delays.py` and `ridehail.py` and saves clipped extracts in `sources/opendata/` (not run by `run_all.py`; the full downloads go to `.cache/`, which git ignores). |
| `data-analysis/congestion.py` | Road speeds and travel times by hour of the day (2016 City of Toronto Bluetooth and MTO GPS data). |
| `data-analysis/model.py` | The cost model: every cost, payer, time and footprint figure in the report. |
| `data-analysis/backtest.py` | Tests each estimating rule against published values and simulates the error bars. |
| `data-analysis/hourly.py` | People per hour through key points of each corridor, by hour of the day. |
| `data-analysis/gta_flows.py` | Public transportation money in Ontario and the GTA by payer, mode and corridor, with a population stream beside it. |
| `data-analysis/disruptions.py` | Subway trips affected by planned closures and slow zones (for `report/disruptions-chart.typ`). |
| `data-analysis/common.py` | Paths and the output format the scripts share. |
| `data-analysis/sanitize_sources.py` | Strips scripts, HTML comments and third-party API keys from the files in `sources/` (see below). |

**Outputs.** Each script writes exactly one file, `data-analysis/output/<script name>.json`, through
`common.write_output`. Every output is a JSON object with the same shape: a `_meta` key saying which script wrote
it, what it is and what it read (other outputs and source folders), and then the script's results, which the
report reads directly (for example `json("../data-analysis/output/model.json")`). A script that needs another's
results reads them with `common.read_output`. `run_all.py` also writes `output/index.json`, a table of
contents: each output's `_meta`, its file and its top-level keys.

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

The web page uses Typst's experimental HTML export. Prose and tables become HTML, so they reflow on small
screens. Each chart is drawn by Typst as an inline SVG, so it looks the same as in the PDF. On a phone, a chart
scrolls sideways and opens full screen when tapped.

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
  [Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/). See `LICENSE`.
- **The code** (the Python in `data-analysis/`, `site/`, `.githooks/` and the build configuration) is under the MIT License. See `LICENSE-CODE`.
- **Fira Sans** (`report/fonts/`) is under the SIL Open Font License 1.1. See `report/fonts/OFL.txt`.
- **Everything in `sources/`** was written by others and remains under its original copyright and licence.
  It is included only so that the report's figures can be checked, and is *not* covered by the licences above.
  See `sources/NOTICE.md`.
