# toronto-transit

**What a year of riding costs: TTC Lines 1 and 2 vs. Highway 401 and the Gardiner–DVP.**
Cost per trip and per rider-year in 2024 Canadian dollars covers:
- construction (amortized), renewal and operations;
- who pays (riders, City, Ontario, Canada);
- how much of each number is actually published;
- back-tested error bars;
- what parking and drivers' own cars add.

Read it at **<https://siefkenj.github.io/toronto-transit/>**, or download the PDF from there.
The site is built by CI from this repository; the page is designed to read well on a phone.

## How it fits together

| Path | What it is |
| --- | --- |
| `line2-vs-401-cost-per-rider.typ` | The report. One Typst source builds both the PDF and the web page. |
| `model.py` | Every calculation. Writes `numbers.json`, which the report reads. |
| `backtest.py` | Tests each estimating rule against published values and simulates the error bars. Writes `backtest.json`. |
| `hourly.py` | People per hour through each corridor's busiest point, by hour of the day. Writes `hourly.json`. |
| `congestion.py` | Road speeds and travel times by hour of the day (2016 City of Toronto Bluetooth and MTO GPS data). Writes `congestion.json`. |
| `sources/` | Downloaded copies of every cited source, with plain text in `sources/text/` (see the licensing note below). |
| `sanitize_sources.py` | Strips scripts, HTML comments and third-party API keys from the files in `sources/` (see below). |
| `site/` | The web page: build script, Vite config, TypeScript and CSS. |
| `fonts/` | Fira Sans (SIL Open Font License); Typst supplies Libertinus Serif. |

## Building

You need [Typst](https://github.com/typst/typst) 0.15.1, Python 3 (standard library only) and Node.js 22 or later.

```sh
npm ci
npm run dev       # dev server at http://localhost:5173; rebuilds when the report or the model changes
npm run build     # model + web page + PDF into _site/
npm run preview   # serve _site/
npm run pdf       # just the PDF, beside the source
```

To rerun the model alone: `npm run data` (or `python3 model.py && python3 backtest.py && python3 hourly.py && python3 congestion.py`).

The web page uses Typst's experimental HTML export. Prose and tables become HTML, so they reflow on small
screens. Each chart is drawn by Typst as an inline SVG, so it looks the same as in the PDF. On a phone, a chart
scrolls sideways and opens full screen when tapped.

## Adding a source

Saved web pages carry their publishers' API keys (Google Maps, analytics and so on) in `<script>` tags,
HTML comments and URLs, and GitHub's secret scanning flags them. `sanitize_sources.py` removes every
`<script>` element and HTML comment from the HTML files in `sources/`, and replaces anything shaped like a
credential (in any text file there) with `REDACTED`. The page's visible text is left as it was.

- `npm ci` (or `npm install`) turns on the pre-commit hook in `.githooks/`, which cleans and re-stages any
  file committed under `sources/`. To turn it on without npm: `git config core.hooksPath .githooks`.
- `npm run sanitize` cleans everything in `sources/` by hand.
- CI runs `python3 sanitize_sources.py --check` and fails if anything still needs cleaning.

## Licensing

- **The report** (`line2-vs-401-cost-per-rider.typ`, the PDF and web page built from it, and the data the
  model produces, `numbers.json`, `backtest.json`, `hourly.json` and `congestion.json`) is licensed under
  [Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/). See `LICENSE`.
- **The code** (`model.py`, `backtest.py`, `hourly.py`, `congestion.py`, `sanitize_sources.py`, `site/`, `.githooks/`, and the build configuration) is under the MIT License. See `LICENSE-CODE`.
- **Fira Sans** (`fonts/`) is under the SIL Open Font License 1.1. See `fonts/OFL.txt`.
- **Everything in `sources/`** was written by others and remains under its original copyright and licence.
  It is included only so that the report's figures can be checked, and is *not* covered by the licences above.
  See `sources/NOTICE.md`.
