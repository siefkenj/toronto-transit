// Appendix D: Travel Time: Rush Hour vs. Off-Peak.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Travel Time: Rush Hour vs. Off-Peak <travel-time>

#let pername = (
  am: [A.M. peak \ #text(6.5pt, fill: luma(100))[≈6–9 a.m.]],
  midday: [Midday \ #text(6.5pt, fill: luma(100))[≈9 a.m.–3 p.m.]],
  pm: [P.M. peak \ #text(6.5pt, fill: luma(100))[≈3–7 p.m.]],
  late: [Late evening \ #text(6.5pt, fill: luma(100))[≈10 p.m.–1:30 a.m.]],
)
#figure(
  {
    charttitle([How long one typical trip takes, by time of day], [minutes per one-way trip on a
      weekday · subways: #fmt(L1.trip_km, dec: 1) km (Line 1) and #fmt(L.trip_km, dec: 1) km (Line
      2) of riding + waiting · driving: #fmt(H.trip_km, dec: 1) km (401) and #fmt(G.trip_km, dec: 1)
      km (Gardiner–DVP)])
    let sc = 11pt
    set align(left)
    let subrow(X, c, nm, tcol) = {
      let a = X.typical
      (
        barlabel[#cname(c)[#nm]],
        [#bar(
            (
              (v: a.ride, fill: c, val: "ride " + fmt(a.ride, dec: 1), tc: tcol),
              (v: a.wait, fill: c.lighten(70%), dashed: true),
            ),
            sc,
            h: 13pt,
          )#h(3pt)#endlabel[#fmt(tt(a), dec: 1) min] #text(
            font: "Fira Sans",
            size: 7pt,
            fill: luma(90),
          )[(incl. #fmt(a.wait, dec: 1) min wait)]],
      )
    }
    grid(
      columns: (70pt, 34pt, 1fr),
      row-gutter: 3pt,
      column-gutter: 5pt,
      align: (right + horizon, right + horizon, left + horizon),
      ..TM
        .periods
        .map(per => {
          let b = TM.h401.at(per).typical
          (
            grid.cell(rowspan: 4, text(
              font: "Fira Sans",
              size: 8pt,
              weight: "semibold",
              pername.at(per),
            )),
            ..subrow(TM.l1.at(per), l1c, "Line 1", black),
            ..subrow(TM.l2.at(per), ttc, "Line 2", white),
            barlabel[#cname(hwy)[401]],
            [#bar(((v: b.ride, fill: hwy, val: "drive " + fmt(b.ride, dec: 1)),), sc, h: 13pt)#h(
                3pt,
              )#endlabel[#fmt(tt(b), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.h401_speeds.at(per)) km/h)]],
            barlabel[#cname(gdc)[G–DVP]],
            [#bar(
                (
                  (
                    v: TM.gdvp.at(per).typical.ride,
                    fill: gdc,
                    val: "drive " + fmt(TM.gdvp.at(per).typical.ride, dec: 1),
                  ),
                ),
                sc,
                h: 13pt,
              )#h(3pt)#endlabel[#fmt(tt(TM.gdvp.at(per).typical), dec: 1) min] #text(
                font: "Fira Sans",
                size: 7pt,
                fill: luma(90),
              )[(≈#fmt(TM.gdvp_speeds.at(per)) km/h)]],
          )
        })
        .flatten(),
    )
  },
  caption: [Time spent on each corridor for a typical weekday trip, by time of day. Waiting time is
    included for subway trips. Walking, feeder buses, ramps, and parking are not included. Trips
    differ in length (#fmt(L1.trip_km, dec: 1), #fmt(L.trip_km, dec: 1), #fmt(H.trip_km, dec: 1), and
    #fmt(G.trip_km, dec: 1) km), so the tables below also give full-length and same-distance
    comparisons.

    Sources: TTC schedules @ttc-service-summary-2024-10-06; MTO and City of Toronto 2016 speed data
    @mto-car-speeds-2016 @toronto-bluetooth-2016.],
) <fig-time>

#let ivs(iv) = {
  let sec = int(calc.round((iv - calc.floor(iv)) * 60))
  str(int(calc.floor(iv))) + "′" + (if sec < 10 { "0" } else { "" }) + str(sec) + "″"
}
#table(
  columns: (0.95fr, 1.3fr, 1.3fr, 1.3fr, 0.3fr, 1.35fr, 0.3fr),
  align: (left, left, left, left, center, left, center),
  table.header(
    [Weekday period],
    [#text(fill: l1c)[Line 1] #g("A") \ #text(size: 7pt)[train interval; #fmt(L1.trip_km, dec: 1) km
        trip; Vaughan → Finch]],
    [#text(fill: ttc)[Line 2] #g("A") \ #text(size: 7pt)[train interval; #fmt(L.trip_km, dec: 1) km
        trip; Kipling → Kennedy]],
    [#text(fill: hwy)[401] \ #text(size: 7pt)[speed; #fmt(H.trip_km, dec: 1) km trip; 427 → Kennedy
        Rd]],
    [],
    [#text(fill: gdc)[Gardiner–DVP] \ #text(size: 7pt)[speed; #fmt(G.trip_km, dec: 1) km trip; 427 →
        Gardiner → DVP → 401]],
    [],
  ),
  ..TM
    .periods
    .map(per => (
      pername.at(per),
      [every #ivs(TM.l1_intervals.at(per)) \ #fmt(tt(TM.l1.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l1.at(per).end)) min],
      [every #ivs(TM.l2_intervals.at(per)) \ #fmt(tt(TM.l2.at(per).typical), dec: 1) min · full line
        #fmt(tt(TM.l2.at(per).end)) min],
      [≈#fmt(TM.h401_speeds.at(per)) km/h \ #fmt(tt(TM.h401.at(per).typical), dec: 1) min · full
        stretch #fmt(tt(TM.h401.at(per).end)) min],
      g("B"),
      [≈#fmt(TM.gdvp_speeds.at(per)) km/h \ #fmt(tt(TM.gdvp.at(per).typical), dec: 1) min · full 33
        km #fmt(tt(TM.gdvp.at(per).end)) min],
      g("A"),
    ))
    .flatten(),
)

#table(
  columns: (1.8fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.85fr),
  align: (left, right, right, right, right, right, right),
  table.header[Hours on the corridor per rider-year (#RY trips)][#text(fill: l1c)[L1, #fmt(
      L1.trip_km,
      dec: 1,
    ) km]][#text(fill: l1c)[L1, #fmt(H.trip_km, dec: 1) km]][#text(fill: ttc)[L2, #fmt(
      L.trip_km,
      dec: 1,
    ) km]][#text(
    fill: ttc,
  )[L2, #fmt(H.trip_km, dec: 1) km]][#text(fill: hwy)[401, #fmt(H.trip_km, dec: 1) km]][#text(
    fill: gdc,
  )[G–DVP, #fmt(G.trip_km, dec: 1) km]],
  [Rush-hour commuter (#WD a.m. + #WD p.m. peak trips)],
  [#fmt(TM.hours_ry.l1_rush) h],
  [#fmt(TM.hours_ry.l1_rush_401km) h],
  [#fmt(TM.hours_ry.l2_rush) h],
  [#fmt(TM.hours_ry.l2_rush_401km) h],
  [#fmt(TM.hours_ry.h401_rush) h],
  [#fmt(TM.hours_ry.gdvp_rush) h],

  [Off-peak rider (#RY midday trips)],
  [#fmt(TM.hours_ry.l1_off) h],
  [#fmt(TM.hours_ry.l1_off_401km) h],
  [#fmt(TM.hours_ry.l2_off) h],
  [#fmt(TM.hours_ry.l2_off_401km) h],
  [#fmt(TM.hours_ry.h401_off) h],
  [#fmt(TM.hours_ry.gdvp_off) h],
)

*What this shows.*
- *Even at rush hour, a typical expressway trip is usually faster than a typical subway trip,* but
  by much less than off-peak, and not in every period. Expressway times are for a commuter
  travelling in the peak direction, one way in the a.m. peak and back in the p.m. peak. A typical
  401 trip takes #fmt(
    tt(TM.h401.am.typical),
  ) minutes in the a.m. peak and #fmt(tt(TM.h401.pm.typical)) minutes in the p.m. peak, against
  about #{
    let (a, b) = (fmt(tt(TM.l2.am.typical)), fmt(tt(TM.l2.pm.typical)))
    if a == b { a } else { a + "–" + b }
  } minutes on Line 2, whose trips are shorter. The p.m. peak is the slowest period on both
  expressways, at #fmt(
    TM.h401_speeds.pm,
  ) km/h on the 401 and #fmt(TM.gdvp_speeds.pm) km/h on the Gardiner–DVP. Averaged over both
  directions, the 401’s p.m. peak speed is #fmt(TM.h401_speeds_both.pm) km/h.
- *Off-peak, the expressways are much faster.* At midday, trains run every 4 to 4½ minutes, while
  the 401 moves at about #fmt(TM.h401_speeds.midday) km/h and the Gardiner–DVP at about #fmt(
    TM.gdvp_speeds.midday,
  ) km/h.
- *The worst half hour is much slower than these period averages,* with median speeds of 29 km/h on
  the Gardiner eastbound at 8:30 a.m. and 28 km/h on the DVP northbound at 4:30 p.m.
  (@road-capacity). During the 2024–25 Gardiner rebuild, the Gardiner's peak speed fell to about
  #fmt(
    TM.gdvp_construction_speeds.am,
  ) km/h, close to the subway lines' scheduled speed.
#let ratio12(per) = (
  (H.trip_km / TM.l2_speeds.at(per) * 60 + TM.l2_intervals.at(per) / 2)
    / (H.trip_km / TM.h401_speeds.at(per) * 60)
)
- *Over the same distance, driving is faster in every period, on average.* Both lines' scheduled
  speeds of about 29–30 km/h are below the expressways' average speed in their slowest period,
  though not below their worst half hours. For a #fmt(H.trip_km, dec: 1) km trip, Line 2 takes about
  #fmt(
    ratio12("pm"),
    dec: 1,
  ) times as long as the 401 in the p.m. peak and #fmt(ratio12("am"), dec: 1) times as long in the
  a.m. peak, rising to #fmt(ratio12("midday"), dec: 1) times at midday and #fmt(
    ratio12("late"),
    dec: 1,
  ) times late in the evening. Line 1’s ratios are similar, and a little higher late in the evening,
  when its trains run only every 6 minutes.
- *Travel time is not costed.* Neither travel time nor its value is included in the cost figures
  elsewhere in this report.

*Where these numbers come from.* #if UY.default [Like the usage figures, the road speeds are
  pre-pandemic (2016) measurements.] else [The road speeds are pre-pandemic (2016) measurements, the
  same for every usage year.]
- *Lines 1 and 2* #g("A"): The TTC's scheduled weekday speeds and train intervals for
  October–November 2024 @ttc-service-summary-2024-10-06, with round trips of 76.78 km (Line 1) and
  52.46 km (Line 2). Waiting time is half the interval between trains. Real trips are slower when
  there are delays, but the TTC does not publish actual average speeds by line.
- *401* #g("B"): MTO's 2016 average weekday car speeds by hour, from the GPS traces of a
  traveller-information app @mto-car-speeds-2016, for Highway 427 to Kennedy Road with express and
  collector lanes combined (@road-capacity). The 401 has no single inbound direction, so its peak
  direction is taken as the slower of its two commutes, westbound in the a.m. peak and eastbound // REVIEW on re-run: the slower 401 commute is westbound then eastbound (TM.h401_commute == "wb_eb").
  back in the p.m., matching the Gardiner–DVP's inbound-then-outbound commuter. Midday and late
  evening speeds cover both directions. The periods are 6–9 a.m., 9 a.m.–3 p.m., 3–7 p.m., and 10
  p.m.–1:30 a.m., and each period's speed is its distance over its average time. On the Gardiner and
  DVP, this source reads lower than the City's Bluetooth medians at midday, so the 401’s midday
  speed may be an underestimate. For comparison, MTO's GPS data obtained by Global News put the
  eastbound a.m.-peak trip from Highway 427 to Highway 404, the most congested part, at 56 km/h in
  2016 and 47 km/h in 2024, with MTO modelling projecting 26 km/h by 2051
  @globalnews-401-bottleneck-2025.
- *Gardiner–DVP* #g("A"): The City's 2016 median weekday Bluetooth travel times
  @toronto-bluetooth-2016, for Islington Avenue to Don Roadway on the Gardiner and Don Roadway to
  York Mills Road on the DVP. Trips are inbound in the a.m. peak (Gardiner eastbound, DVP
  southbound), outbound in the p.m. peak and in both directions otherwise. The two roads are
  combined by length (18 and 15 km). For comparison, Geotab's 2024 data for Highway 427 to Cherry
  Street (16.5 km) gave 23 minutes in the a.m. peak, 25 in the p.m. peak, and 11 at midday before the
  rebuild began, and 33, 35, and 18–21 minutes during it @geotab-gardiner-follow-up.

]

#show: standalone.with(4, appendix: true)
#body
