// Appendix G: Costs Excluded from All Four Corridors.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Costs Excluded from All Four Corridors <excluded>

The costs below are left out of the totals for all four corridors, either because they are not
quantified in this report or because they are not caused by the commute.

#table(
  columns: (1.4fr, 2.2fr, 2.2fr),
  align: (left, left, left),
  table.header[Cost][#text(fill: l1c)[Line 1] and #text(fill: ttc)[Line 2]][#text(fill: hwy)[401]
    and #text(fill: gdc)[Gardiner–DVP]],
  [Land (opportunity cost)],
  [Mostly under city streets, with #fmt(L1.land_km2, dec: 2) km² (Line 1) and #fmt(
      L.land_km2,
      dec: 2,
    ) km² (Line 2) above ground (@glance-methods). The main holdings are the yards (Wilson,
    Davisville, Greenwood, Keele), Line 1’s open sections in the Allen Road median, and Line 2’s
    open sections near Warden and Kipling and its viaducts over the Don and Humber valleys. The City
    land under the TTC's commuter lots, about #cad(
      L.parking.lots_land_M,
      dec: 1,
    ) M a year or #ptrip(L.parking.land_ry) per trip, is also left out],
  [A strip #fmt(H.land_km2_per_km * 1000) m wide on average with its interchanges, #fmt(
      H.land_km2,
      dec: 1,
    ) km² in total (@glance-methods). At Toronto land values of \$0.5–2 B per km², that is #cad(
      H.land_km2 * 0.5e9 / 1e9,
      dec: 1,
    )–#cad(H.land_km2 * 2e9 / 1e9, dec: 1) B, or #cad(H.land_km2 * 0.5e9 * 0.03 / 1e6)–#cad(
      H.land_km2 * 2e9 * 0.03 / 1e6,
    ) M a year at a 3% real return. This could exceed every other 401 cost combined, and it appears
    in no budget. The Gardiner–DVP's #fmt(G.land_ha / 100, dec: 1) km² include waterfront and ravine
    land of similar or higher value. The land under destination parking is also left out, about
    #ptrip(H.parking.land_ry) (401) and #ptrip(G.parking.land_ry) (Gardiner–DVP) per trip at VTPI's
    land values. Counting its land would also turn the City's gain on Green P parking (@park-pay)
    into a cost of about #ptrip(
      H.parking.public_share * d.parking.tpa.net_resource_with_land / H.occupancy,
    ) per 401 trip],

  [Parking at the home end],
  [Only for riders who own a car anyway; not caused by the subway trip],
  [The driveway, garage or street space where a car is kept overnight, roughly \$1,000–\$3,500 a
    year per car at the rates in @parking. Most households keep it whether or not they commute by
    car],

  [Collisions, beyond public health care],
  [About #fmt(CL.l1.killed + CL.l2.killed) people killed a year, mostly harming themselves, and some
    #sig(
      (CL.l1, CL.l2).map(X => X.customer_injuries + X.track.major + X.track.minor).sum(),
    ) people injured. Their public health care is in the totals (Other); the rider's own health plan
    or pocket pays a little more (@collisions)],
  [About #fmt(CL.h401.killed) (401) and #fmt(CL.gdvp.killed, dec: 1) (Gardiner–DVP) people killed
    and #sig(CL.h401.injured + CL.gdvp.injured) reported injured a year. Their public health care is in the
    totals (Other), but the accident benefits auto insurers pay, about #fmt(
      CL.h401.per_trip.insurers.at(1) * 100,
      dec: 1,
    )¢ (401) and #fmt(
      CL.gdvp.per_trip.insurers.at(1) * 100,
      dec: 1,
    )¢ (Gardiner–DVP) per trip, are inside the insurance premium, counted with owning a car (@collisions).
    Property damage and lost work are not costed],

  [Emissions, noise, air quality],
  [About #sig(L1.co2_t) t (Line 1) and #sig(L.co2_t) t (Line 2) CO#sub[2]e a year (@fig-glance), not
    given a dollar value],
  [About #sig(H.co2_cars_t + H.co2_trucks_t) t (401) and #sig(
      G.co2_cars_t + G.co2_trucks_t,
    ) t (Gardiner–DVP) CO#sub[2]e a year including trucks, not given a dollar value. The federal
    fuel charge priced part of this until April 2025],

  [Travel time], [Not costed], [Not costed (congestion is severe)],
)

]

#show: standalone.with(7, appendix: true)
#body
