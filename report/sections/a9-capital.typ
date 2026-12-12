// Appendix I: What a Return on Capital Would Add.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= What a Return on Capital Would Add <capital>

#let CP(X) = X.capital
#let cf(X) = fmt(CP(X).capital_factor, dec: 1)
Every construction cost in this report, whether a subway tunnel, an expressway, or a parking garage,
is spread evenly over its life with no interest. This is how public accounts treat an asset that is
already paid for, and it treats the four corridors and the parking alike, but it leaves out what the
money could have earned elsewhere. Charging a real return of #pct(d.capital_rate) a year over the
same lives turns each even charge into a level loan payment. This multiplies the charge by about
#cf(L1) for a 100-year tunnel, #cf(H) for a 75-year road and 1.7 for a 40-year train or parking
garage. Renewal, which is paid for as it is done, and operations do not change.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[\$ per trip: no interest → #pct(d.capital_rate) return][#text(fill: l1c)[Line
    1]][#text(fill: ttc)[Line 2]][#text(fill: hwy)[401 (car occupant)]][#text(
    fill: gdc,
  )[Gardiner–DVP (car occupant)]],
  [Total cost, historical basis],
  ..(L1, L, H, G).map(X => [#ptrip(X.ry.total_hist) → #ptrip(CP(X).total_hist)]),
  [Total cost, replacement basis],
  ..(L1, L, H, G).map(X => [#ptrip(X.ry.total_repl) → #ptrip(CP(X).total_repl)]),
  [Parking at one end],
  ..(L1, L, H, G).map(X => [#ptrip(X.parking.ry) → #ptrip(X.parking.ry + CP(X).extra_parking)]),
  [All-in, historical basis (with a car's running costs)],
  ..(L1, L, H, G).map(X => [#ptrip(CP(X).allin_hist - CP(X).extra_hist - CP(X).extra_parking) →
    #ptrip(
      CP(X).allin_hist,
    )]),
)

A return on capital raises every figure but changes no ranking. On the historical basis, it adds the
most to the subways, #ptrip(CP(L1).extra_hist) and #ptrip(CP(L).extra_hist) per trip (#pct(
  CP(L1).extra_hist / L1.ry.total_hist,
) and #pct(CP(L).extra_hist / L.ry.total_hist)), against #pct(
  CP(H).extra_hist / H.ry.total_hist,
) on the 401 and #pct(CP(G).extra_hist / G.ry.total_hist) on the Gardiner–DVP. On the replacement basis,
it nearly doubles the totals of the subways and of the 401, because construction is then the largest
part of their cost. A subway line that would cost tens of billions to rebuild ties up far more
capital per rider than a road does.

For the subways, the return is charged on the trains and signalling as well as the tunnels. For
drivers, it is charged on the parking space but not on a car, since the cost of owning a car (@own-costs)
already includes depreciation. Green P's spaces are left as they are in the City's own accounts.

]

#show: standalone.with(9, appendix: true)
#body
