// Appendix B: For Comparison: The Same Trip by Uber or Lyft.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= For Comparison: The Same Trip by Uber or Lyft <ridehail>

A trip of each corridor's average length can also be made by ride-hail (Uber or Lyft), which needs
no car or parking space of the rider's own. The City of Toronto #cited(<toronto-ptc-trips>)[publishes
  the average fare and distance of Uber and Lyft trips in the city by pick-up ward, drop-off ward,
  and hour], including City fees and HST but
not tips or promotions. Of the #fmt(
  RH.weekday_trips / 1e6,
) M weekday trips in 2024, those in groups averaging within #RH.half_width_km km of each corridor's
average trip length cost the following, with the fare adjusted to that exact length.

#table(
  columns: (1.6fr, 1fr, 1fr, 1fr, 1fr),
  align: (left, right, right, right, right),
  table.header[2026 \$ per trip (2024 fares), weekday, before tip][#text(fill: l1c)[Line 1, #fmt(
      L1.trip_km,
      dec: 1,
    ) km]][#text(fill: ttc)[Line 2, #fmt(L.trip_km, dec: 1) km]][#text(fill: hwy)[401, #fmt(
      H.trip_km,
      dec: 1,
    ) km]][#text(fill: gdc)[Gardiner–DVP, #fmt(G.trip_km, dec: 1) km]],
  ..(
    ("am", [a.m. peak (6–9)]),
    ("midday", [midday (9–3)]),
    ("pm", [p.m. peak (3–7)]),
    ("all", [*all day*]),
  )
    .map(((k, lab)) => (
      lab,
      ..("l1", "l2", "h401", "gdvp").map(c => [#cad(RH.at(c).at(k).fare, dec: 2)]),
    ))
    .flatten(),
)

A ride-hail trip costs about #fmt(RH.l2.all.fare / L.per_trip_hist, dec: 1) times the full cost of a
Line 2 trip (#cad(L.per_trip_hist, dec: 2), of which the rider pays #cad(L.fare_per_trip, dec: 2)).
It costs about #fmt(
  RH.h401.all.fare / ((H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY),
  dec: 1,
) times the all-in cost of driving the same 401 trip in one's own car, including full ownership
(#cad(
  (H.ry.total_hist + H.private_ry.full + H.parking.ry) / RY,
  dec: 2,
)). The fare pays for a driver's time and a car's empty trips between riders, while neither the
subway nor the private-car figures put a value on the traveller's own time. For the subways, the
comparison is a door-to-door road trip of the same length, not the same route.

]

#show: standalone.with(2, appendix: true)
#body
