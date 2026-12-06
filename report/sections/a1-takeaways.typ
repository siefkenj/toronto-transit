// Appendix A: Nine Things to Take Away.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Nine Things to Take Away <takeaways>

#let sub-lo = calc.min(L1.ry.total_hist, L.ry.total_hist)
#let sub-hi = calc.max(L1.ry.total_hist, L.ry.total_hist)
// "a to b", or just "a" when both round the same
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
+ *Per trip, a subway line costs about #span(
    L1.ry.total_hist / H.ry.total_hist,
    L.ry.total_hist / H.ry.total_hist,
  ) times as much as the 401* (#cad(L1.per_trip_hist, dec: 2) and #cad(
    L.per_trip_hist,
    dec: 2,
  ) against #cad(H.per_trip_hist, dec: 2)), and about #span(
    L1.net_public_ry.hist / H.ry.total_hist,
    L.net_public_ry.hist / H.ry.total_hist,
  ) times as much in public money once fares are taken off. The TTC's costs include the trains,
  electricity and drivers, while 401 users buy and run their own cars. Once car costs and a parking
  space at the destination are added, a 401 trip costs #ptrip(
    H.ry.total_hist + H.private_ry.marginal + H.parking.ry,
  )–#ptrip(H.ry.total_hist + H.private_ry.full + H.parking.ry), more than the subways' #ptrip(
    sub-lo + L.parking.ry,
  )–#ptrip(sub-hi + L.parking.ry) (@headline). Parking alone costs #cad(H.parking.trip, dec: 2) a
  trip, #pct(H.parking.trip / L.per_trip_hist) of the full cost of a Line 2 trip, and is mostly paid
  by employers, landlords and shops rather than the driver.
+ *Line 1 and Line 2 cost almost the same per trip* (#ptrip(L1.ry.total_hist) and #ptrip(
    L.ry.total_hist,
  )). Line 1 is longer and older and includes the 2017 extension to Vaughan (\$3.2 B then, about
  #bn(L1.segments.last().real_M * 1e6) today), but it carries #fmt(
    (L1.boardings_M / L.boardings_M - 1) * 100,
  )% more riders.
#let share(X, k) = X.pay_ry.at(k) / X.ry.total_hist
+ *Subway riders pay about #span(share(L1, "riders") * 100, share(L, "riders") * 100)% of their
  line's cost in fares.* The City of Toronto pays #span(
    share(L1, "city") * 100,
    share(L, "city") * 100,
  )%, Ontario #span(share(L1, "prov") * 100, share(L, "prov") * 100)% and Ottawa #span(
    share(L1, "fed") * 100,
    share(L, "fed") * 100,
  )% (@fig-payers).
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
  own 2015 study found that a toll of about 10¢/km (about #fmt(
    G.toll_break_even_per_km_2024 * 100,
  )¢ today) would have paid for both roads in full @toronto-83671-road-pricing-2015. That is about
  #ptrip(G.toll_break_even_ry) per trip, against #ptrip(G.tax_ry.car_prov + G.tax_ry.car_fed) in
  fuel taxes. Ontario refused to allow tolls and is now taking the roads over.
+ *Under optimal conditions, a subway trip could cost about half as much, but a trip by car would
  not* (@optimal). Building at best-practice costs and running at European rates would cut the cost
  of every corridor by about half or more, the Gardiner–DVP's by about three-quarters. For a driver
  the road is a small part of the trip's cost, and the car and parking would not get any cheaper.
  Tolls of 3–7¢/km would then pay for each road in full.
+ *Transparency runs in opposite directions.* The TTC publishes detailed finances, including fares,
  subsidies and every capital funding source, but mostly for the agency as a whole, rarely by line.
  MTO publishes excellent traffic counts and provincewide budgets, but no cost for this stretch of
  the 401 beyond individual tender notices. The City is the most open of the three, having published
  the Gardiner–DVP's capital budget, rehabilitation contracts and a full-cost tolling study
  (@transparency).
+ *The 401 numbers are much less certain than the others, but the ranking is not.* When each
  estimating method is tested against published values (@backtest), the likely range for a 401 trip
  is #rngt(
    MC.h401.hist,
  ) against #rngt(MC.l2.hist) for Line 2. Line 2 costs more per trip than the 401 in #fmt(
    MC.p_l2_gt_h401_hist * 100,
    dec: 1,
  )% of simulations, by a factor of #fmt(
    MC.ratios.l2_h401_hist.p10,
  ) to #fmt(MC.ratios.l2_h401_hist.p90). The weakest inputs are replacement costs and road
  maintenance.

]

#show: standalone.with(1, appendix: true)
#body
