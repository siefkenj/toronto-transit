// Appendix H: Collisions, Health Care, and Policing.
// The report (toronto-transit-report.typ) imports `body` and places it; compiled on its own, this file shows just
// this section, with the report's look and a reference list (references to other sections show as their labels).
#import "../preamble.typ": *

#let body = [

= Collisions, Health Care, and Policing <collisions>

#let sub-injured(X) = X.customer_injuries + X.track.major + X.track.minor
The health care that collision injuries need adds about #ct(CL.h401.per_trip.total.at(1)) to a trip
on the 401 and #ct(CL.gdvp.per_trip.total.at(1)) on the Gardiner–DVP, against under 1¢ on the
subways. Most of the expressways' share is paid by auto insurers and is already inside the insurance
premium that is counted with owning a car (@own-costs). The public part, hospitals, physicians, and
ambulances, is in each corridor's total under Other (@cost-categories): about #ct(
  CL.h401.per_trip.public.at(1),
) per 401 trip, #ct(CL.gdvp.per_trip.public.at(1)) per Gardiner–DVP trip and #ct(
  CL.l1.per_trip.public.at(1),
) per Line 1 trip.

For each person-km, the expressways injure only slightly more people than the subways, and the
subways' deaths are mostly people harming themselves. The difference in cost comes from the care
afterwards. A crash injury often needs months of physiotherapy, rehabilitation, or attendant care,
while most subway injuries are falls on stairs and escalators that are treated in one visit.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[People a year][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401]][#text(fill: gdc)[Gardiner–DVP]],
  [Killed],
  ..(CL.l1, CL.l2).map(X => [#fmt(X.killed)]),
  ..(CL.h401, CL.gdvp).map(X => [#fmt(X.killed, dec: 1)]),
  [Injured],
  ..(CL.l1, CL.l2).map(X => [#sig(sub-injured(X))]),
  ..(CL.h401, CL.gdvp).map(X => [#sig(
    X.injured,
  )]),
  [Admitted to hospital],
  ..(CL.l1, CL.l2).map(X => [#fmt(X.admitted + X.track.major)]),
  ..(CL.h401, CL.gdvp).map(X => [#fmt(X.admitted)]),

  [Killed or injured per billion person-km],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#sig(X.killed_injured_per_B_pkm)]),
)

The subway figures count riders injured in stations and on trains and people struck by trains or
fallen to the tracks, of whom #cited(<ho-2021-subway-trauma>)[about three in four were harming
  themselves].
The expressway figures count everyone hurt in a collision, trucks included, and are averages for
2015–2019. Injured means reported to the police on the expressways and to the TTC on the subways.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Health care, per trip][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  [Public: hospitals, physicians and ambulance],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.public.at(1))]),
  [#indent repaid by auto insurers],
  [–], [–], ..(CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.levy.at(1))]),
  [Auto insurers' accident benefits],
  [–], [–], ..(CL.h401, CL.gdvp).map(X => [#ct(X.per_trip.insurers.at(1))]),
  [Rider's own health plan or pocket],
  ..(CL.l1, CL.l2).map(X => [#ct(X.per_trip.private.at(1))]), [Not estimated], [Not estimated],
  [*Total*],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [*#ct(X.per_trip.total.at(1))* #text(
      fill: luma(110),
    )[(#ctr(X.per_trip.total))]]),
  [*Public, less what auto insurers repay*],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [*#ct(X.per_trip.net_public.at(1))*]),
  [Total per rider-year],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#cad(X.per_ry.total.at(1))]),
)

== Who Pays <collision-payers>

Ontario's health plan pays for hospital and physician care whatever the cause of an injury. For a
motor vehicle collision, it #cited(<ontario-health-insurance-act>)[cannot recover that cost from a
  driver insured in Ontario]. Auto insurers instead pay the province #cited(
  <ontario-insurance-act>,
  <ontario-reg-401-96>,
)[a fixed #cad(CL.levy / 1e6, dec: 1) M a year], unchanged since 2006. Spread over the
injuries the police record in Ontario, it covers about #pct(CL.levy_share.at(1)) of their public
cost at this report's central estimate, and #pct(CL.levy_share.at(2)) at the high end, which counts
the care an injury needs over a lifetime. The public cost of a corridor's injuries reduced by that
share is the part insurers do not repay. The totals count the whole public cost, since the levy
comes out of premiums, which are counted only with owning a car.

Accident benefits pay for the care the health plan does not, such as physiotherapy, rehabilitation,
attendant care, and assessments, #cited(<ontario-reg-34-10-sabs>)[up to \$65,000 for most injuries
  and \$1 M for a catastrophic one]. Across Ontario they come to about #cad10(CL.per_injured.insurers.at(1)) for
each injury the police record, against about #cad10(CL.per_injured.public.at(1)) of public care.
They are paid from insurance premiums, which this report counts with owning a car, so they are not
added again.

Accident benefits do not cover a subway injury, since #cited(<ontario-insurance-act>)[an automobile
  does not include rolling stock that runs on rails]. The health plan and hospitals pay nearly all of the care,
and the rider's own health plan or pocket pays for physiotherapy and similar care beyond it. The
TTC's own accident claims are #cited(<ttc-2019-financial-statements>)[paid from its operating
  budget], which
is already in the subways' totals.

These are health-care costs only. Property damage, lost work, and any value placed on a life are not
included, nor are the costs of insurers' own medical assessments, workplace insurance for people
injured while driving for work, or the share of crash care paid by workplace health plans.

== How the Figures Are Built <collision-methods>

/ 401 casualties: No count for the segment is published. The Ontario Road Safety Annual Report gives
  the people killed and injured on all provincial highways in Toronto each year @mto-orsar-2015
  @mto-orsar-2016 @mto-orsar-2017 @mto-orsar-2018 @mto-orsar-2019. Divided by
  #cited(<mto-traffic-volumes>)[the vehicle-km on those highways], this gives #fmt(
    CL.rates_per_100M_vkm.killed,
    dec: 2,
  ) killed and #fmt(CL.rates_per_100M_vkm.injured) injured per 100 M vehicle-km for 2015–2019, which
  is applied to the segment's vehicle-km.
/ Gardiner–DVP casualties: The people killed are counted from the City's data on collisions that
  kill or seriously injure someone @toronto-ksi, on the mainlines and on the DVP south of the 401.
  The Toronto Police's data on all collisions places expressway collisions at nearby intersections,
  so the people injured are estimated at the Toronto freeway rate. The rate of people killed or
  seriously injured supports this, at #fmt(CL.gdvp.ksi_per_100M_vkm, dec: 2) per 100 M vehicle-km
  against #fmt(CL.toronto_ph_ksi_per_100M_vkm, dec: 2) on Toronto's provincial highways. Over
  2015–2024 the Gardiner–DVP averaged #fmt(CL.gdvp.killed_2015_2024, dec: 1) people killed a year.
/ Severity: #cited(<mto-orsar-2019>)[Of the people injured in vehicles in Ontario in 2019],
  #pct(CL.severity.major) were admitted to hospital, #pct(CL.severity.minor) were treated in
  emergency and released and the rest did not go to hospital.
/ Subway casualties: The TTC reported about #fmt(CL.subway.injury_rate_per_M, dec: 1) subway
  customer injuries per million boardings in 2019, read from a chart in its CEO's Report
  @ttc-ceo-report-2020-03. Half are assumed to be treated in hospital (30–70% in the range), and the
  share of those admitted is #cited(<pho-cost-of-injury-ontario-2024>)[that of falls on stairs].
  People struck by trains or fallen to the tracks are the TTC's count for 2019,
  #cited(<ttc-ped-business-case-2025>)[#CL.subway.track_2019.killed killed,
    #CL.subway.track_2019.major seriously, and #CL.subway.track_2019.minor slightly injured], split
  between the lines by #cited(<toronto-ttc-subway-delay>)[the delay log's incidents of a train in
    contact with a person].
/ Public cost per road injury: The same method as for the subways, so that the two are counted
  alike. Each injury the police record is charged
  #cited(<pho-cost-of-injury-ontario-2024>)[the direct cost per motor vehicle case], by
  #cited(<mto-orsar-2019>)[how it was treated]: a hospital stay (with lasting disability as often
  as among all those admitted) or a visit to emergency.
  #cited(<toronto-252552-paramedic-budget-2025>)[The public share of ambulance trips] is added. The
  low end is the first-year public cost of each hospital-treated case. The high end is
  #cited(<hsprn-mva-public-cost-2016>)[the lifetime public cost of one year's motor vehicle injuries
    in Ontario] divided by the injuries the police recorded in 2019. It takes in injuries the police never record and care in later years, but also
  off-road and non-traffic crashes.
/ Accident benefits per road injury: #cited(<marshall-2017-auto-insurance-review>)[Ontario's accident
    benefits for medical, rehabilitation, and attendant care in 2013] divided by the same injuries.
  The low end is #cited(<ibc-hcdb-2026h1>)[what was invoiced per claimant in 2019], which leaves out attendant care
  and drugs. The high end divides by 2019's police count, which fell by a fifth while claims did
  not.
/ Deaths and subway injuries: #cited(<pho-cost-of-injury-ontario-2024>)[The direct health-care cost
    per case],
  that of falls on stairs for subway riders and of motor vehicle injuries for people struck by
  trains, with lasting disability as often as after a road crash. The rider's own share is assumed
  to be 15% (5–30%).
/ Per trip: Expressway costs are shared between cars and trucks by vehicle-km, and the cars' share
  is divided by car occupants' trips. Subway costs are divided by boardings.

== Policing and Fire Response <policing>

Policing adds about #ct(PO.h401.per_trip.police.at(1)) to a 401 trip, #ct(
  PO.gdvp.per_trip.police.at(1),
) to a Gardiner–DVP trip and #ct(PO.l1.per_trip.police.at(1)) to a Line 1 trip, at the central
figures below, which each corridor's total counts under Other (@cost-categories). On the subways
most of it is the TTC's own Special Constables, whose cost is taken out of the subways' operating
cost so that it is counted once, with policing, as on the other corridors. What the Toronto Police
adds in the subway is not published, and could be anywhere from nothing to about #ct(
  PO.l1.tps_per_trip.at(2),
) per trip on top.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[Policing and fire][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401 (car occupant)]][#text(fill: gdc)[Gardiner–DVP (car occupant)]],
  [Police, \$ M a year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => upto(X.police_M.at(1), X.police_M.at(2), x => fmt(
    x,
    dec: 1,
  ))),
  [Fire, \$ M a year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [#fmt(X.fire_M, dec: 1)]),
  [*Police and fire, per trip*],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [*#ct(X.per_trip.total.at(1))* #text(
      fill: luma(110),
    )[(up to #ct(X.per_trip.total.at(2)))]]),
  [Per rider-year],
  ..(PO.l1, PO.l2, PO.h401, PO.gdvp).map(X => [#cad(X.per_ry.total.at(1))]),
  [#indent of which Special Constables, per trip],
  ..(PO.l1, PO.l2).map(X => [#ct(X.special_constables_per_trip)]), [–], [–],
)

The Ontario Provincial Police (OPP) patrols the 401 and is paid by the Province through its policing
ministry, not from the highway budget this report counts. The Toronto Police patrols the
Gardiner–DVP and is paid by the City. The documents on the Province's takeover of the two roads in
fall 2027 do not say who will police them afterwards @toronto-288630-gardiner-dvp-transfer-2026.

The TTC's Special Constables #cited(<ttc-254416-special-constable-2024>)[cost \$27.4 M in 2024], and
#cited(<ttc-254417-special-constable-report-2024>)[#pct(PO.subway.special_constables_subway_share) of
  their calls were on the subway]. That share of their
cost is counted here and left out of the subways' operating cost. The TTC's community safety program
of station staff, guards, and outreach workers (#musd(31.7) in 2026 across all modes, paid for with
one-time money from the Province) is not policing and is not taken out @ttc-287330-safety-2026. The
Toronto Police also answers calls in the subway, investigates crimes there and, since November 2025,
has had #cited(<ttc-287330-safety-2026>, <tps-news-64697-2025-12-01>)[#PO.subway.tps_nco_line1
  neighbourhood officers on Line 1 between Union and Eglinton].

Fire and paramedic costs are small. Toronto Fire answers about #sig(PO.h401.fire_calls) collisions a
year on the 401 segment and #sig(PO.gdvp.fire_calls) on the Gardiner–DVP, against
#cited(<toronto-tfs-incidents>)[about #sig(PO.fire_calls.subway) fire and rescue calls in the
  subway]. Paramedics are already in the
health-care cost above, as the public share of ambulance trips.

/ Expressway policing: No police service publishes what it spends on one road. The 407 ETR pays
  #cited(<etr407-opp-2026>)[over \$8 M a year for an OPP detachment of over 30 officers that polices
    its 108 km], #cited(<etr407-results-2019>)[about \$#fmt(PO.per_1000_vkm_407, dec: 2) per 1,000
    vehicle-km]. This rate is
  applied to each expressway's vehicle-km. The 407 reports a collision rate 60% below that of the
  other 400-series highways, so if police time follows collisions rather than traffic, the 401 and
  the Gardiner–DVP need #fmt(PO.collision_factor, dec: 1) times as much, the upper end.
/ Subway policing: The subway's stations, trains, and tunnels saw #cited(<toronto-tps-mci>)[#fmt(
      PO.mci_subway_share.at("2019") * 100,
      dec: 1,
    )% of the major crimes reported in Toronto in 2019]. The same share of
  #cited(<toronto-tps-program-summary-2024>)[the Toronto Police's budget for response, patrol, and
    investigations] is
  #musd(PO.subway.tps_max_M). This is an upper bound, since some of that crime would happen
  elsewhere without the subway, and half of it is used as the central figure. It is shared between
  the lines by boardings and added to the Special Constables. The lower end is the
  #cited(<tps-news-64697-2025-12-01>)[#PO.subway.tps_nco_line1 officers dedicated to Line 1], at
  #cited(<toronto-tps-program-summary-2024>)[the Toronto Police's 2024 gross budget per approved
    position, #cad10(PO.subway.tps_per_position)], or #musd(PO.subway.tps_nco_line1_M). Line 2's lower end is
  zero.
/ Fire response: #cited(<toronto-tfs-incidents>)[Toronto Fire's calls to vehicle collisions whose
    location names the 401, the Gardiner, or the DVP, ramps included, and its subway fire and rescue
    calls, a year over 2023–2025]. The 401's calls cover the whole highway in Toronto and are cut to the
  segment by vehicle-km. Each call is charged Toronto Fire's average cost per emergency incident,
  #cited(<toronto-242354-fire-budget-2024>)[#cad10(PO.fire_per_incident)]. Most of that is the cost of keeping
  stations ready, so the cost the corridors add is lower.

]

#show: standalone.with(8, appendix: true)
#body
