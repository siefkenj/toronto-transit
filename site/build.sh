#!/usr/bin/env bash
# Build the web page and the PDF into _site/ (or the directory given, relative to the
# repository's root). `npm run build` runs the model first, then this, then `vite build`,
# which adds main.js and style.css beside the page.
#
# The page is the report compiled with Typst's HTML export, which is experimental: prose
# and tables become HTML, and every chart an inline SVG (see "web page" in the report).
# Only the vendored fonts (report/fonts/) and Typst's own are used, so every machine renders the same. Typst runs
# with the repository as its root, because the report reads data-analysis/output/.
set -euo pipefail
cd "$(dirname "$0")/.."

out="${1:-_site}"
report="report/toronto-transit-report.typ"
pdf="toronto-transit-costs.pdf"
fonts=(--root . --ignore-system-fonts --font-path report/fonts)

rm -rf "$out"
mkdir -p "$out"
# Typst notes on every build of the page that its HTML export is experimental. That is expected and
# Typst has no switch for it, so that one block (up to the blank line after it) is filtered out;
# every other warning is shown in full. (The report keeps PDF-only layout out of the page, so it has none.)
color=never
[ -t 2 ] && color=always
page() { # page <output file> [typst args...]
    local file="$1"
    shift
    typst --color "$color" compile "${fonts[@]}" "$@" --features html --format html "$report" "$file" 2>&1 \
        | awk '/html export is under active development/ { skip = 1 } !skip { print } skip && /^[[:space:]]*$/ { skip = 0 }' >&2 \
        || true
    [ -s "$file" ] || { echo "error: $file did not build" >&2; exit 1; }
}
page "$out/index.html"
# One page per other year on the usage-year slider (the default year is index.html); main.ts swaps their text in.
# The years come from the model's output (data-analysis/model.py; run_all.py computes each).
years=$(python3 -c 'import json; s = json.load(open("data-analysis/output/model.json"))["usage_year"]["slider"]
print(" ".join(str(y) for y in s["years"] if y != s["default"]))')
for year in $years; do
    page "$out/year-$year.html" --input "year=$year"
done
typst compile "${fonts[@]}" "$report" "$out/$pdf"
cp site/favicon.svg "$out/"
echo "Built the page (and one per usage year: $years) and the PDF in $out/"
