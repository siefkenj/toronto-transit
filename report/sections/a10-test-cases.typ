// Appendix J: All Back-Test Cases.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= All Back-Test Cases <bt-cases>

Every case behind the back-tests in @bt-rules.

#{
  set text(size: 7.6pt)
  table(
    columns: (2.6fr, 2.2fr, 0.5fr),
    align: (left, left, right),
    inset: (x: 5pt, y: 2.6pt),
    table.header[Case][Published value / note][Ratio],
    ..BT
      .tests
      .map(t => (
        (
          table.cell(colspan: 3, fill: luma(242))[#g(t.grade) #hspace(2pt) *#t.title*#if not t.pooled [#super[†]] — #t.method],
        )
          + t
            .cases
            .map(c => (
              [#c.label#if c.where == "other" [ °]#if not c.used [#super[‡]]],
              [#c.note],
              [#fmt(c.ratio, dec: 2)],
            ))
            .flatten()
      ))
      .flatten(),
    // the table's key, inside its frame so that it reads as the table's
    table.cell(colspan: 3, stroke: (x: none, bottom: none), text(fill: luma(110))[† A comparison of early
      estimates with later ones, not a test of a rule. It is left out of its grade's pooled miss.

      ‡ Shown, but not used in the test's typical miss.

      ° Outside Canada.
      Ratio is the rule's prediction divided by the published value. Data files are in
      `sources/backtest/` and `sources/road-volumes/`, and the calculation in
      `data-analysis/backtest.py`.]),
  )
}

]

#show: standalone.with(10, appendix: true)
#body
