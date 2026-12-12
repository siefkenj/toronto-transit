# Report Writing Style

Drawn from the author's own edits to the Introduction, Usage (2.1–2.2) and the opening of Commuter Costs
(3) in `toronto-transit-report.typ`. Follow these for all report prose, captions and table labels.

## Voice and tone

- **Plain, neutral, report voice.** State what the report does or finds: "This report compares …",
  "Transit usage is benchmarked against …", "a _rider-year_ is defined as …". No storytelling or scene
  setting (the 1950s history, "a U-shaped line that brings riders from …" and the section-by-section
  roadmap were all cut).
- **Passive voice is fine** for methods: "An average fare of \$1.33 per subway trip is used", "later
  hours are estimated", "expressway times are based on average collected speed data".
- **"You/your" only when defining what a rider pays** ("Your fare and commuter lot fee", "What you
  directly pay"). Elsewhere, write about the subway, the expressway, riders, drivers.
- **Generic singular** for the modes in comparisons: "the subway has about 1.8 times the maximum
  capacity of the expressways", "maximum capacity of the expressway".

## Sentences and paragraphs

- **Lead with the comparison or finding**, then the reason, often in one sentence joined by
  "while …, it …", "with …", "resulting in …": "While the subway has about 1.8 times the maximum
  capacity of the expressways, it is near capacity for less of the day, resulting in the expressways
  carrying more people overall."
- **Few colons, semicolons, and parentheticals.** Prefer commas and a second sentence. Parentheses are
  kept for abbreviations, short examples ("(e.g., fares, fuel, parking)"), and cross-references.
- **Oxford comma** before the "and" or "or" ending a list of three or more: "employers, landlords, and
  shops", "the 401, the Gardiner, or the DVP". Tables are left as they are.
- **Short paragraphs**, one idea each; end a section with a pointer rather than a recap: "See
  @glance-methods for details about how these figures are calculated."
- **Don't repeat what a figure or table already shows.** Prose gives the takeaway in round numbers;
  exact values live in the figures and tables.
- **Drop exact locations and fine qualifications from main text and captions** when they only add
  words (e.g. "the 401 at Weston Rd and the Gardiner east of Hwy 427" became "each corridor's busiest
  point"). Put such detail in the methods sections.
- **Em dash (`---`) for an aside** that explains a choice: "left out of the totals---many people own
  a car for reasons other than their daily commute."

## Numbers

- **Round in prose, in words**: "about 1.8 times", "around 10% of the land", "around 2% of the
  emissions", "almost twice". Write "times", not "×"; write percentages, not "1/16 of".
- **No "≈" in running text**; use "about" or "around". "≈ " (with a space) is acceptable in captions
  stating assumptions ("Trip lengths are assumed to be ≈ … km for the subway").
- Don't stack several computed figures into one sentence; one or two per sentence at most.

## Terms

- **Defined terms in italics on first use** (`_rider-year_`), not bold.
- **Abbreviation in parentheses after the full name** on first use: "Greater Toronto Area (GTA)",
  "Toronto Transit Commission's (TTC)".
- **Consistent names**: Line 1, Line 2, Highway 401 / the 401, Gardiner–DVP; "subways" and
  "expressways" (not "roads"/"highways" when the four corridors are meant); "throughput",
  "maximum capacity", "direct cost", "indirect cost (taxes)", "outside money".
- "e.g.," and "etc." are fine inside parentheses.

## Headings

- **Title Case**: "Subways vs. Expressways", "Throughput and Traffic", "Commuter Costs",
  "Subway and Expressway".
- Short, noun-phrase headings.

## Captions

1. First sentence names what is shown, as a noun phrase: "Usage and environmental footprint of the
   subways (Lines 1 + 2) and the expressways (401 + Gardiner–DVP)." / "People per hour at the
   corridors' busiest points along with the average time a trip takes."
2. Then plain sentences on what is included or assumed ("Waiting times are included for subway
   trips …", "The subway counts are only available from 6 a.m. to 7 p.m., so later hours are
   estimated.").
3. Then "See @section for details."
4. Sources last, in their own paragraph.

Matching figures (totals vs. per corridor) get matching captions, word for word where the data allow.

## Citations and cross-references

- **In body text, cite on the words the source backs** with `#cited(<key>, …)[words]`, several keys in
  one call if needed: "the subway has about #cited(<ttc-2019-line1-capacity>, <hcm-7>)[1.8 times the
  maximum capacity of the expressways], it carries …". On the web page the words are the link; in the
  PDF the citation follows them, so end the words where a citation reads naturally (the end of a
  clause or a noun phrase), and link the number or the claim, not a whole sentence.
- **Spell the citation out with `@key`** where the source itself must be named: a figure's "Sources:"
  paragraph (licences and attribution), and text that names the source ("the TTC reports …").
- Cross-references to report sections in parentheses at the end of the clause: "(@usage-year)",
  "(@road-capacity)", "(@fig-hourly-total)".

## Tables

- Only what the neighbouring chart shows; one row per chart item.
- **No in-between text.** Never put small or grey text between a table and the body text: the reader cannot tell
  whether it belongs to the table or the prose. A note about the table goes inside it, as its last row (full width,
  small grey text, no rules around it); anything else is ordinary body text.
- **Footnotes use a symbol marker** (†, then ‡), superscript, after the item it qualifies ("Fare†"). The footnote
  starts with the same marker, on its own line, first in the table's key, before the key to the uncertainty.
- **Uncertainty** after the number in a smaller font (0.85em): ±% in grey, red from ±30%. Where it is ±30% or more
  and lopsided (its two sides more than 10 percentage points apart), give the range itself instead (`unc-pct` in
  `lib.typ`). The key explains it in one sentence and points to @whiskers.
- Where each amount has its uncertainty in its own column, head it "(uncertainty)", and right-align the amounts in
  tabular figures so the decimal points line up.
- **Tables beside a coloured chart colour their rows like its bars** (the @fig-trip-funding tables): each row filled
  in its bar's colour with white bold text, the ranges on it white, or light pink where wide. Streams left out of the
  totals get a light fill with dark text. Rows touch, with only the header ruled; groups ("Who pays", "Where it
  goes", "Not in the totals") get a light grey heading row and a small gap before them.
- Keep a short table on one page.
- On the web page, Typst's export drops table fills, so a coloured table is built as HTML with the same colours.
