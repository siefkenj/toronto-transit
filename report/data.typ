// The analysis outputs the report reads (data-analysis/output/, written by data-analysis/run_all.py), the short names
// the report's text uses for them, and number formatting. The report imports all of it (#import "data.typ": *).
#import "lib.typ": *

#let d = output("model")
// The usage year (2024 costs carry one year's riders and traffic; see "Which year's riders and traffic").
#let UY = d.usage_year
#let usage-adj = if UY.default [pre-pandemic] else [#UY.year]
#let road-basis = (
  counted: [the roads' pre-pandemic counts (2015–2019)],
  scaled: [road traffic scaled to the 2022 cordon count],
  held: [road traffic held at the 2022 cordon count's level, as no later count exists],
).at(UY.road_basis)
#let L1 = d.l1
#let L = d.l2
#let H = d.h401
#let G = d.gdvp
#let S = d.sens
#let RY = d.rider_year_trips // one-way trips in a rider-year: TPD a day for WD workdays
#let ptrip(x) = cad(x / RY, dec: 2) // an amount per rider-year, in $ per one-way trip
#let WD = d.workdays
#let TPD = d.trips_per_day
#let BT = output("backtest")
#let MC = BT.mc
#let LD = d.land
// An assumption stated in 2024 dollars, in the report's (2026) dollars.
#let D(x) = x * d.dollars.from_2024
#let RH = output("ridehail")
#let yard-names(y) = y.keys().map(n => n.trim("TTC ", at: start)).join(" and ")
#let RMP = output("ramps")
#let CP = output("construction_prices") // Ontario construction price index (@norm)
#let ST = output("subway_trips") // each line's average trip, estimated from the cordon counts (@hourly)
#let LJ = output("linked_trips") // journeys across both lines or both expressways counted once (@journeys)
#let CL = output("collisions") // collision casualties and their health care (@collisions)
#let PO = output("policing") // police and fire response (@policing)
#let tk(k) = BT.tests.find(t => t.key == k)

#let TM = d.time
#let tt(t) = t.ride + t.wait
#let FA = d.fares
#let rngt(x) = cad(x.p10 / RY, dec: 2) + "–" + cad(x.p90 / RY, dec: 2)
#let GF = output("gta_flows")
#let GM = GF.M
#let GP = GF.pop
#let bn(x) = "$" + fmt(x / 1e9, dec: 1) + " B"
#let mn(x) = "$" + fmt(x / 1e6) + " M"
#let mp(x) = fmt(x / 1e6, dec: 2) + " M"
#import "graphics/trip-funding-charts.typ": (
  EXP, EXP-each, SUB, SUB-each, TF, c-direct, c-ext, c-tax, fsh, fund, fund-avg, funding-panels,
)
#let FH = fund("h401")
#let TFH = TF.h401.ry
#let FG = fund("gdvp")
#let HR = output("hourly")
#let TR = output("trips") // trips per hour on each corridor (@hourly)
#let FL = output("flow401") // the 401 hour by hour through its ramps (@hourly)
#let CG = output("congestion")
#let RC = HR.road_capacity
#let CR = CG.routes
#let hm(bin) = {
  let m = bin * CG.bin_minutes
  str(calc.floor(m / 60)) + ":" + if calc.rem(m, 60) < 10 { "0" } else { "" } + str(calc.rem(m, 60))
}
// each pair's average trip, a trip on both lines or both expressways counted once (@journeys)
#let sub-trip-km = LJ.subways.journey_km.at(1)
#let exp-trip-km = LJ.expressways.journey_km.at(1)

// ---------- number formatting used across sections ----------
#let k1000(x) = fmt(calc.round(x / 1000) * 1000)
#let span(a, b) = {
  let (x, y) = (calc.round(calc.min(a, b)), calc.round(calc.max(a, b)))
  if x == y { fmt(x) } else { fmt(x) + " to " + fmt(y) }
}
#let pctchg(a, b) = "−" + fmt((1 - b / a) * 100) + "%"
#let ct(x) = fmt(x * 100, dec: 1) + "¢"
#let ctr(x) = ct(x.at(0)) + "–" + ct(x.at(2))
#let upto(c, h, f) = [#f(c) #text(fill: luma(110))[(up to #f(h))]]
#let musd(x) = "$" + fmt(x, dec: 1) + " M"
