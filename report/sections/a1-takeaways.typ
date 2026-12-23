// Appendix A: Nine Things to Take Away.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Nine Things to Take Away <takeaways>

// REVIEW on re-run: over a weekday the expressways carry more trips (TR.expressways.day > TR.subways.day),
// and at the busiest hour the subways do (TR.subways.peak > TR.expressways.peak).
+ *Over a weekday the expressways carry more trips, while at the busiest hour the subways carry
  more.* On an average
  weekday about #fmt(TR.expressways.day / 1e6, dec: 2) M one-way trips use the 401 and the
  Gardiner–DVP and about #fmt(TR.subways.day / 1e6, dec: 2) M use Lines 1 and 2, each counted once
  though it uses both expressways or both lines. At the busiest hour the subways carry about #k1000(
    TR.subways.peak,
  ) trips and the expressways about #k1000(TR.expressways.peak) (@usage-hourly). The subways do it
  on about #fmt(calc.round(sub-land / exp-land * 10) * 10)% of the expressways' land and with about
  #fmt(
    sub-co2 / exp-co2 * 100,
  )% of their greenhouse gas emissions (@usage-agg).
// REVIEW on re-run: the expressways' all-in is somewhat below the subways' (EXP.allin < SUB.allin; $5.56 against $5.94
// as of this writing) and the two ranges overlap; with owning a car it is above.
+ *All in, a trip costs about the same on the expressways as on the subways.* An average
  expressway trip costs #ptrip(EXP.allin) per car occupant and an average subway trip #ptrip(
    SUB.allin,
  ), a difference smaller than the uncertainty of either estimate. With the cost of buying and
  insuring a car, an expressway trip costs #ptrip(EXP.allin + EXP.own) (@by-corridor).
// REVIEW on re-run: taxes pay more for a subway trip, drivers pay more than riders, and businesses pay more for an
// expressway trip (SUB.tax > EXP.tax, EXP.direct > SUB.direct, EXP.ext > SUB.ext).
+ *Who pays differs far more than the total.* Taxes pay #ptrip(SUB.tax) of a subway trip and
  #ptrip(EXP.tax) of an expressway trip. Drivers pay #ptrip(EXP.direct) themselves, against
  #ptrip(SUB.direct) for subway riders, and employers, landlords, and shops pay #ptrip(EXP.ext)
  through the parking they provide (@costs-road). The TTC's costs include the trains, electricity,
  and drivers, while expressway users buy and run their own cars.
#let share(X, k) = X.pay_ry.at(k) / X.ry.total_hist
+ *Line 1 and Line 2 cost almost the same per trip* (#if ptrip(L1.ry.total_hist) == ptrip(L.ry.total_hist) [#ptrip(L1.ry.total_hist)] else [#ptrip(L1.ry.total_hist) and #ptrip(L.ry.total_hist)]),
  *and riders pay about #span(share(L1, "riders") * 100, share(L, "riders") * 100)% of it in
  fares.* Line 1 is longer and older and includes the 2017 extension to Vaughan, but it carries
  #fmt((L1.boardings_M / L.boardings_M - 1) * 100)% more riders. The City of Toronto pays #span(
    share(L1, "city") * 100,
    share(L, "city") * 100,
  )%, Ontario #span(share(L1, "prov") * 100, share(L, "prov") * 100)% and Ottawa #span(
    share(L1, "fed") * 100,
    share(L, "fed") * 100,
  )%.
+ *Ontario pays almost all of the 401’s cost, and Ottawa pays none of it.* Drivers pay #ptrip(
    H.tax_ry.car_prov + H.tax_ry.car_fed,
  ) per trip in car-specific taxes, about #pct(
    (H.tax_ry.car_prov + H.tax_ry.car_fed) / H.ry.total_hist,
  ) of the road's historical-basis cost. Only the Ontario part (#ptrip(H.tax_ry.car_prov)) goes to
  the government that pays for the road, and it goes into general revenue rather than being
  earmarked. The federal excise tax (#ptrip(H.tax_ry.car_fed)) went to Ottawa, which suspended it
  from April 2026 to January 2027.
+ *The Gardiner–DVP costs the public about #fmt(calc.round(G.ry.total_hist / H.ry.total_hist)) times
  as much per trip as the 401* (#cad(G.per_trip_hist, dec: 2) a trip), mainly because the City is
  rebuilding the 60-year-old elevated Gardiner at about #cad(G.annual_M.rehab) M a year. The City's
  own #cited(<toronto-83671-road-pricing-2015>)[2015 study] found that a toll of about 10¢/km (about
  #fmt(G.toll_break_even_per_km_2024 * 100)¢ today) would have paid for both roads in full. That is about
  #ptrip(G.toll_break_even_ry) per trip, against #ptrip(G.tax_ry.car_prov + G.tax_ry.car_fed) in
  fuel taxes. Ontario refused to allow tolls and is now taking the roads over.
+ *Under optimal conditions, a subway trip could cost about half as much, but a trip by car would
  not* (@optimal). Building at best-practice costs and running at European rates would cut the cost
  of every corridor by about half or more, the Gardiner–DVP's by about three-quarters. For a driver
  the road is a small part of the trip's cost, and a car and parking would not get any cheaper.
  Tolls of 3–7¢/km would then pay for each road in full.
+ *Transparency runs in opposite directions.* The TTC publishes detailed finances, including fares,
  subsidies, and every capital funding source, but mostly for the agency as a whole, rarely by line.
  MTO publishes traffic figures for every section and provincewide budgets, but no cost for this stretch of
  the 401 beyond individual tender notices. The City is the most open of the three, having published
  the Gardiner–DVP's capital budget, rehabilitation contracts, and a full-cost tolling study
  (@transparency).
+ *The cost of the 401 itself is the least certain number, but it is a small part of a trip.* When
  each estimating method is tested against published values (@backtest), the likely range for the
  road's cost is #rngt(MC.h401.hist) a trip, against #rngt(MC.l2.hist) for Line 2, whose cost also
  covers its trains, electricity, and drivers. The weakest inputs are replacement costs, road
  maintenance, and parking.

]

#show: standalone.with(1, appendix: true)
#body
