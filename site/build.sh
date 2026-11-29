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
# The HTML export warns about layout it leaves to the stylesheet (spacing, alignment, page setup);
# those warnings are expected, so they are filtered out. Anything else is shown.
typst compile "${fonts[@]}" --features html --format html "$report" "$out/index.html" 2>&1 \
    | grep -v -e 'html export is under active development' -e 'its behaviour may change at any time' \
        -e 'do not rely on this feature' -e 'see https://github.com/typst/typst/issues/5512' \
        -e 'was ignored during HTML export' -e 'set rule was ignored' -e '┌─' -e '│' -e '^$' \
    || true
[ -s "$out/index.html" ] || { echo "error: the page did not build" >&2; exit 1; }
typst compile "${fonts[@]}" "$report" "$out/$pdf"
cp site/favicon.svg "$out/"
echo "Built the page and the PDF in $out/"
