// Appendix F: How Much of Each Total Is Published.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= How Much of Each Total Is Published <transparency>

How much of each corridor's total cost rests on published data differs widely between the corridors
(@fig-grades).

#figure(
  {
    let W = 300pt
    charttitle([How much of each corridor's total cost rests on published data], [Share of the
      corridor's total annual cost (historical basis), not per trip])
    let g1 = d.grades_M.l1
    let gl = d.grades_M.l2
    let gh = d.grades_M.h401
    let gg = d.grades_M.gdvp
    let tg2 = gg.A + gg.B + gg.C + gg.D
    let t1 = g1.A + g1.B + g1.C + g1.D
    let tl = gl.A + gl.B + gl.C + gl.D
    let th = gh.A + gh.B + gh.C + gh.D
    let parts(gr, t) = ("A", "B", "C", "D")
      .filter(k => gr.at(k) > 0)
      .map(k => (
        v: gr.at(k) / t,
        fill: grade-colors.at(k),
        name: if gr.at(k) / t > 0.2 { k + ": " + grade-names.at(k) } else { k },
        val: pct(gr.at(k) / t),
      ))
    set align(left)
    v(4pt)
    grid(
      columns: (78pt, auto),
      row-gutter: 10pt,
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      barlabel[#cname(l1c)[Line 1]], bar(parts(g1, t1), W),
      barlabel[#cname(ttc)[Line 2]], bar(parts(gl, tl), W),
      barlabel[#cname(hwy)[401]], bar(parts(gh, th), W),
      barlabel[#cname(gdc)[Gardiner–DVP]], bar(parts(gg, tg2), W),
    )
    v(2pt)
    align(center, text(font: "Fira Sans", size: 7.5pt)[#g("A") #grade-names.A #h(6pt) #g("B")
      #grade-names.B #h(6pt) #g("C") #grade-names.C #h(6pt) #g("D") #grade-names.D])
  },
  caption: [Share of each corridor's annual cost (historical basis) by the transparency grade of its
    least transparent input. For the subways, only original construction, Line 2’s new trains, and
    Line 1’s signalling are published line by line, and Line 1’s trains are priced at the
    cost per car of Line 2's order. No cost component is published for the 401 segment. For the
    Gardiner–DVP, the City's published capital plan covers the largest cost. See @grades for the
    grades.

    Sources: the cost estimates in @fig-trip-funding and @fig-trip-funding-road, with each input's
    grade in @data.],
) <fig-grades>

#table(
  columns: (1.15fr, 0.32fr, 0.32fr, 0.36fr, 0.42fr, 3fr),
  align: (left, center, center, center, center, left),
  table.header[Item][#text(fill: l1c)[L1]][#text(fill: ttc)[L2]][#text(fill: hwy)[401]][#text(
    fill: gdc,
  )[G–D]][Why],
  [Usage counts],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [#g("A")],
  [Weekday boardings by line (TTC) and traffic by segment (MTO, whose figures for the 401 are
    carried forward from counts in 2008–2010, and City counts). This row grades what is published. This report's rounded average for the whole 401 stretch,
    built from those counts, is #g("B") (@road-usage)],

  [Trip length / occupancy],
  [#g("D")],
  [#g("D")],
  [#g("D")],
  [#g("D")],
  [No published dataset gives passenger-km by line or origin–destination data by road segment. The City's ramp
    counts give the DVP's average trip, and a 1998 study of MTO's 1992 loop counts the 401's
    (@bt-findings), but not the Gardiner's or the whole corridor's],

  [Original construction cost],
  [#g("A")],
  [#g("B")],
  [#g("B")],
  [#g("B")],
  [Subway sections and both City expressways are on record (the 1966 subway project is split by
    length). The 401’s 1960s widening is known only section by section, from the Department of
    Highways' figures as newspapers reported them (@road-cost)],

  [Replacement cost],
  [#g("C")],
  [#g("C")],
  [#g("D")],
  [#g("D")],
  [Budgets are published for comparable subway projects. MTO publishes no unit costs and has not
    released a cost for Highway 413, which is estimated elsewhere at
    #cited(<eunomia-freight-escape-2023>)[\$6–10 B or more]. No rebuild estimate exists for the Gardiner–DVP as a whole],

  [Renewal],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [#g("A")],
  [The City's capital plan lists the Gardiner–DVP total (\$1,888 M over 10 years). The TTC's plan is
    by portfolio, not line, though Line 1’s signalling and Line 2’s new trains are itemized. MTO has
    only individual tenders],

  [Operations],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [#g("C")],
  [The TTC reports only systemwide costs and MTO only a provincewide total. The City's expressway
    maintenance figures are dated (2011) and scattered],

  [User payments],
  [#g("B")],
  [#g("B")],
  [#g("C")],
  [#g("C")],
  [Fare revenue is published systemwide, while road users' fuel taxes have to be inferred. Neither
    road is tolled],

  [Funding sources],
  [#g("A")],
  [#g("A")],
  [#g("B")],
  [#g("A")],
  [TTC tables list every capital funding source by year, and the City and Province published the
    Gardiner–DVP transfer amounts. The 401’s funder is clear, but its revenue sources cannot be
    traced],
)

The City is the most open about its expressways and the TTC about its agency-wide finances, while
MTO is the least open. The TTC publishes more financial detail than MTO, but only for the agency as
a whole, so a cost for one subway line has to be allocated, as this report does. MTO's spending is
visible only as provincewide program totals and individual tender notices, and no segment-level 401
cost can be checked against an official figure. The 401’s low cost per rider is real, but it is the
least verifiable result in this report.

]

#show: standalone.with(6, appendix: true)
#body
