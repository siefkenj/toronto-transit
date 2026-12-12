// Appendix C: Cost per 1,000 Passenger-km.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Cost per 1,000 Passenger-km <per-pkm>

Costs per 1,000 passenger-km remove the difference in average trip length between the corridors.

#table(
  columns: (2fr, 0.85fr, 0.85fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[\$ per 1,000 passenger-km][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 car occupant]][#text(fill: gdc)[Gardiner–DVP car occupant]],
  [Total cost, historical basis],
  [#cad(L1.per_pkm_hist * 1000)],
  [#cad(L.per_pkm_hist * 1000)],
  [#cad(H.per_pkm_hist * 1000)],
  [#cad(G.per_pkm_hist * 1000)],

  [Total cost, replacement basis],
  [#cad(L1.per_pkm_repl * 1000)],
  [#cad(L.per_pkm_repl * 1000)],
  [#cad(H.per_pkm_repl * 1000)],
  [#cad(G.per_pkm_repl * 1000)],

  [Paid by the user (fares or car-specific taxes)],
  [#cad(L1.fare_per_pkm * 1000)],
  [#cad(L.fare_per_pkm * 1000)],
  [#cad(H.tax_per_pkm * 1000)],
  [#cad(G.tax_per_pkm * 1000)],

  [\+ the rider's own car (running costs → full ownership)],
  [—],
  [—],
  [+#cad(H.private_ry.marginal / H.ry_pkm * 1000) → +#cad(H.private_ry.full / H.ry_pkm * 1000)],
  [+#cad(G.private_ry.marginal / G.ry_pkm * 1000) → +#cad(G.private_ry.full / G.ry_pkm * 1000)],

  [\+ parking at one end],
  [+#cad(L1.parking.trip / L1.trip_km * 1000)],
  [+#cad(L.parking.trip / L.trip_km * 1000)],
  [+#cad(H.parking.ry / H.ry_pkm * 1000)],
  [+#cad(G.parking.ry / G.ry_pkm * 1000)],

  [*All-in cost, historical basis*],
  [*#cad((L1.per_pkm_hist + L1.parking.trip / L1.trip_km) * 1000)*],
  [*#cad((L.per_pkm_hist + L.parking.trip / L.trip_km) * 1000)*],
  [*#cad((H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / H.ry_pkm * 1000)–#cad(
    (H.ry.total_hist + H.private_ry.full + H.parking.ry) / H.ry_pkm * 1000,
  )*],
  [*#cad((G.ry.total_hist + G.private_ry.marginal + G.parking.ry) / G.ry_pkm * 1000)–#cad(
    (G.ry.total_hist + G.private_ry.full + G.parking.ry) / G.ry_pkm * 1000,
  )*],
)

On the corridor's cost alone, the subways cost far more per kilometre than the expressways. Once
drivers' own car costs and a parking space at the destination are added, the 401 costs less per
kilometre than either line with running costs only (#cad(
  (H.ry.total_hist + H.private_ry.marginal + H.parking.ry) / H.ry_pkm * 1000,
) per 1,000 km, against #cad((L1.per_pkm_hist + L1.parking.trip / L1.trip_km) * 1000) and #cad(
  (L.per_pkm_hist + L.parking.trip / L.trip_km) * 1000,
)), and more than either with the full cost of owning a car. // REVIEW on re-run: the Gardiner–DVP's range against each line's (below Line 1's with running costs only, as of this writing).
The Gardiner–DVP costs more than Line 2 in both cases, and more than Line 1 once the full cost of
owning a car is counted. The parking figure is the least certain of these (#g("D")).

The bigger difference is who pays. Transit costs are pooled through taxes, while driving costs are
mostly paid privately. Line 2's longer average trip makes it cheaper per passenger-km than Line 1 // REVIEW on re-run: Line 2's average trip is longer than Line 1's (L.trip_km > L1.trip_km), it costs less per passenger-km (L.per_pkm_hist < L1.per_pkm_hist), and the two cost about the same per trip.
(#cad(L.per_pkm_hist * 1000) against #cad(L1.per_pkm_hist * 1000) per 1,000 km), although the two
cost about the same per trip. Both lines have spare capacity off-peak, so their cost per passenger-km falls with every rider
they add, while the 401 is at capacity for much of the day.

]

#show: standalone.with(3, appendix: true)
#body
