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

// REVIEW on re-run: "more" assumes the expressways' count per person-km is the higher one.
For each person-km, the expressways' count of people reported killed or injured is about #pct(
  2 * CL.h401.killed_injured_per_B_pkm / (CL.l1.killed_injured_per_B_pkm + CL.l2.killed_injured_per_B_pkm) - 1,
) more than the subways', and the subways' deaths are mostly people harming themselves. The two
counts are not the same measure. The expressways' is of the people the police report and the
subways' is of those the TTC reports, and hospitals treat more people after crashes than the police
record (@collision-methods). The difference in cost comes from the care
afterwards. A crash injury often needs months of physiotherapy, rehabilitation, or attendant care,
while most subway injuries are falls on stairs and escalators that are treated in one visit.

#table(
  columns: (2fr, 1fr, 1fr, 1.1fr, 1.1fr),
  align: (left, right, right, right, right),
  table.header[People a year, at #usage-adj usage][#text(fill: l1c)[Line 1]][#text(fill: ttc)[Line 2]][#text(
    fill: hwy,
  )[401]][#text(fill: gdc)[Gardiner–DVP]],
  [Killed],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#fmt(X.killed, dec: 1)]),
  [Injured#super[†]],
  ..(CL.l1, CL.l2).map(X => [#sig(sub-injured(X))]),
  ..(CL.h401, CL.gdvp).map(X => [#sig(
    X.injured,
  )]),
  [Admitted to hospital#super[‡]],
  ..(CL.l1, CL.l2).map(X => [#fmt(X.admitted + X.track.major)]),
  ..(CL.h401, CL.gdvp).map(X => [#fmt(X.hospital_stays)]),

  [Killed or injured per billion person-km#super[†]],
  ..(CL.l1, CL.l2, CL.h401, CL.gdvp).map(X => [#sig(X.killed_injured_per_B_pkm)]),

  // the table's notes, inside its frame so that they read as the table's
  table.cell(colspan: 5, stroke: (x: none, bottom: none), text(size: 7.5pt, fill: luma(110))[
    #super[†]The people the police report injured on the expressways, and the people the TTC reports
    injured on the subways. These are not the same measure, and hospitals treat more people after
    crashes than the police report. \
    #super[‡]Estimates, not counts. On the expressways, Ontario's hospital stays for each person the
    police report injured, scaled down for these roads' less severe crashes. On the subways, the
    share of reported injuries assumed to end in a hospital stay, and the people seriously injured
    by trains (@collision-methods).
  ]),
)

The subway figures count riders injured in stations and on trains and people struck by trains or
fallen to the tracks, of whom #cited(<ho-2021-subway-trauma>)[about three in four were harming
  themselves].
They leave out TTC staff hurt at work. The expressway figures count everyone hurt in a collision,
people in trucks and people driving for work included, and the collision reports do not say how many
crashes were deliberate. The 401's figures and the Gardiner–DVP's injured are the rates of
2015–2019 for each vehicle-km, applied to #usage-adj
traffic (@usage-year). No later count of them is published. The Gardiner–DVP's people killed are
its own count, the yearly average of 2022–2025, and are not scaled with traffic, as the subways'
people struck by trains are not. That count was #fmt(CL.gdvp.killed_2015_2019, dec: 1) a year in
2015–2019. The police also recorded #fmt(CL.gdvp.serious_2022_2025, dec: 1) people seriously injured
a year on the Gardiner–DVP in 2022–2025, against #fmt(CL.gdvp.serious_2015_2019, dec: 1) in
2015–2019, so its injured, which rest on the earlier years, may be too few.
Injured means reported to the police on the expressways and to the TTC on the
subways. Hospitals admit more people after crashes than the police record, so the expressways'
admissions are estimated from hospital records (@collision-methods).

// Low, central, and high estimates as the report's other tables give a range (glance-table): ± after the amount, or the
// range itself where it is wide and lopsided.
#let cors = (CL.l1, CL.l2, CL.h401, CL.gdvp)
#let ranged(xs, f) = (v: xs.at(1), lo: xs.at(0), hi: xs.at(2), lab: f(xs.at(1)))
#let plain(x, f) = (v: x, lab: f(x))
#let none-here = (v: 0, lab: "—")
#glance-table(
  (
    arguments(
      [Public: hospitals, physicians and ambulance],
      [],
      cors.map(X => ranged(X.per_trip.public, ct)),
      f: ct,
    ),
    arguments(
      [#indent repaid by auto insurers#super[‡]],
      [],
      (none-here, none-here, ..(CL.h401, CL.gdvp).map(X => plain(X.per_trip.levy.at(1), ct))),
      f: ct,
    ),
    arguments(
      [Auto insurers' accident benefits#super[†]],
      [],
      (none-here, none-here, ..(CL.h401, CL.gdvp).map(X => ranged(X.per_trip.insurers, ct))),
      f: ct,
    ),
    arguments(
      [Rider's own health plan or pocket],
      [],
      (..(CL.l1, CL.l2).map(X => ranged(X.per_trip.private, ct)), none-here, none-here),
      f: ct,
      foot: [#super[\*]Not estimated for the expressways.],
    ),
    arguments(
      [Total#super[†]],
      [],
      cors.map(X => ranged(X.per_trip.total, ct)),
      f: ct,
      row-ink: black,
      row-bold: true,
    ),
    arguments(
      [Public, less what auto insurers repay],
      [],
      cors.map(X => ranged(X.per_trip.net_public, ct)),
      f: ct,
      row-ink: black,
      row-bold: true,
    ),
    arguments([Total per rider-year], [], cors.map(X => ranged(X.per_ry.total, cad)), f: cad),
  ),
  (
    [Health care, per trip],
    text(fill: l1c)[Line 1],
    text(fill: ttc)[Line 2],
    [#text(fill: hwy)[401] \ car occupant],
    [#text(fill: gdc)[Gardiner–DVP] \ car occupant],
  ),
  key: [#super[†]The public cost is 2019's, shared over the people the police reported injured in
    vehicles in 2019. Accident benefits are 2013's, shared over everyone the police reported injured
    in 2013, when they reported #pct(CL.on_injured.at("2013") / CL.on_injured.at("2019") - 1) more
    people injured than in 2019. The Total adds the two as they are, so its parts are not on the
    same footing (@collision-payers). \
    #super[‡]The insurers' fixed yearly payment as a share of the public cost of injuries to people
    in vehicles. Pedestrians and cyclists hit by vehicles are not in that cost
    (@collision-payers). \
    #unc-key Here each range runs from the figure's low estimate to its high one
    (@collision-methods).],
)

== Who Pays <collision-payers>

Ontario's health plan pays for hospital and physician care whatever the cause of an injury. For a
motor vehicle collision, it #cited(<ontario-health-insurance-act>)[cannot recover that cost from a
  driver insured in Ontario]. Auto insurers instead pay the province #cited(
  <ontario-insurance-act>,
  <ontario-reg-401-96>,
)[a fixed #cad(CL.levy / 1e6, dec: 1) M a year], unchanged since 2006. It covers about
#pct(CL.levy_share.at(1)) of #cited(<pho-cost-of-injury-ontario-2024>)[the public cost of Ontario's
  motor vehicle injuries], taking 2019's injuries at today's prices. That cost is of people hurt in
vehicles and on motorcycles. It leaves out pedestrians and cyclists hit by vehicles, so the payment
covers a somewhat smaller share of the whole public cost of collisions. The public cost of a corridor's injuries reduced by that
share is the part insurers do not repay. The totals count the whole public cost, since the levy
comes out of premiums, which are counted only with owning a car.

Accident benefits pay for the care the health plan does not, such as physiotherapy, rehabilitation,
attendant care, and assessments, #cited(<ontario-reg-34-10-sabs>)[up to \$65,000 for most injuries
  and \$1 M for a catastrophic one]. Across Ontario they come to about #cad10(CL.per_injured.insurers.at(1)) for
each injury the police record, against about #cad10(CL.per_injured.public.at(2)) of public care.
The two figures are not on the same footing. The accident benefits are 2013's, shared over the
#fmt(CL.on_injured.at("2013")) people the police reported injured that year, pedestrians and
cyclists included. The public care is 2019's, shared over the #fmt(CL.public_basis.police_injured)
people reported injured in vehicles that year. Brought to 2019 by the rise in what insurers were
invoiced, and shared over the #fmt(CL.on_injured.at("2019")) people reported injured in 2019, the
accident benefits come to about #cad10(CL.per_injured.insurers.at(2)), the high end of their range.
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
// The years are collisions.py's GDVP_PERIODS.
// REVIEW on re-run: "the fewest ... of any five years in a row" holds while CL.gdvp.serious_fewest_five_years is
// 2015–2019; "may be too few" assumes CL.gdvp.serious_rate_rise is above 1.
/ Gardiner–DVP casualties: The people killed and seriously injured are counted from the City's data on collisions that
  kill or seriously injure someone @toronto-ksi, on the mainlines and on the DVP south of the 401.
  The count is the road's own yearly average for 2022–2025, #fmt(CL.gdvp.killed_2022_2025, dec: 1)
  killed and #fmt(CL.gdvp.serious_2022_2025, dec: 1) seriously injured. It is not scaled with
  traffic, like the subways' count of people struck by trains. In 2015–2019 the averages were
  #fmt(CL.gdvp.killed_2015_2019, dec: 1) and #fmt(CL.gdvp.serious_2015_2019, dec: 1), the fewest
  seriously injured of any five years in a row since #CL.gdvp.serious_fewest_five_years.since.
  The Toronto Police's data on all collisions places expressway collisions at nearby intersections,
  so the people injured are estimated at the Toronto freeway rate, which is that of 2015–2019. No
  later count is published. The rate was checked against the City's data for 2015–2019 only. The
  Gardiner–DVP then had #fmt(CL.gdvp.ksi_per_100M_vkm, dec: 2) people killed or seriously injured
  per 100 M vehicle-km. No count of the seriously injured on Toronto's provincial highways is
  published. Their figure is #fmt(CL.toronto_ph_ksi_per_100M_vkm, dec: 2) if the people injured
  there were admitted to hospital as often as across Ontario (see Severity), and
  #fmt(CL.toronto_ph_ksi_scaled_per_100M_vkm, dec: 2) if admissions are scaled down as the public
  cost below scales them. The check holds only on the first. Since then the Gardiner–DVP's seriously
  injured have run at about #fmt(CL.gdvp.serious_rate_rise, dec: 1) times the 2015–2019 rate for
  each vehicle-km, so its injured may be too few. Over
  2015–2024 the Gardiner–DVP averaged #fmt(CL.gdvp.killed_2015_2024, dec: 1) people killed a year.
/ Severity: #cited(<mto-orsar-2019>)[Of the people the police reported injured in vehicles in
    Ontario in 2019],
  #pct(CL.severity.major) were admitted to hospital, #pct(CL.severity.minor) were treated in
  emergency and released and the rest did not go to hospital.
/ Subway casualties: The TTC reported about #fmt(CL.subway.injury_rate_per_M, dec: 1) subway
  customer injuries per million boardings in 2019, read from a chart in its CEO's Report
  @ttc-ceo-report-2020-03. Half are assumed to be treated in hospital, and the
  share of those admitted is #cited(<pho-cost-of-injury-ontario-2024>)[that of falls on stairs].
  The range runs from 30% to all of them, the top standing in for injuries never reported to the
  TTC. People struck by trains or fallen to the tracks are the TTC's yearly average for 2017–2022,
  #cited(<ttc-ped-business-case-2025>)[about #fmt(CL.subway.track.killed) killed,
    #fmt(CL.subway.track.major) seriously, and #fmt(CL.subway.track.minor) slightly injured], split
  between the lines by #cited(<toronto-ttc-subway-delay>)[the delay log's incidents of a train in
    contact with a person]. They are not scaled with ridership, since
  #cited(<ttc-ped-business-case-2025>)[the count rose from #CL.subway.track_by_year.at("2019")
    people in 2019 to #CL.subway.track_by_year.at("2020") in 2020 and
    #CL.subway.track_by_year.at("2022") in 2022] while ridership fell.
/ Public cost per road injury: Hospitals treat more people after crashes than the police record as
  going to hospital. In 2019 Ontario's hospitals had
  #cited(<pho-cost-of-injury-ontario-2024>)[#fmt(CL.public_basis.pho_stays) stays and
    #fmt(CL.public_basis.pho_visits) emergency visits by people hurt in motor vehicles], where
  #cited(<mto-orsar-2019>)[the police recorded #fmt(CL.public_basis.police_stays) and
    #fmt(CL.public_basis.police_visits)]. The cost is therefore built from the hospitals' totals,
  shared over the #fmt(CL.public_basis.police_injured) people the police reported injured that year.
  Each injury is charged the cost of the emergency visits, plus the cost of hospital stays and
  lasting disability scaled down to #pct(CL.public_basis.freeway_severity). The scaling is there
  because crashes on Toronto's provincial highways kill about
  #fmt(CL.public_basis.killed_per_1000_injured.toronto_freeways) of every 1,000 people they injure,
  against #fmt(CL.public_basis.killed_per_1000_injured.ontario) across Ontario, and hospital stays
  are assumed to follow (#g("D")). These costs already include ambulance trips. The high end leaves
  the scaling out, and the low end counts only the hospital visits the police record.
// REVIEW on re-run: "nearer the high end" assumes the central figure is closer to the high than to the low.
/ How firm that cost is: The central figure, about #cad10(CL.per_injured.public.at(1)) for each
  person the police report injured, is a judgement inside a wide range and not a measurement. The
  low end, about #cad10(CL.per_injured.public.at(0)), takes the police's own record of who went to
  hospital. The high end, about #cad10(CL.per_injured.public.at(2)), takes crashes on Toronto's
  provincial highways to be as severe as Ontario's on average. About
  #pct(CL.public_basis.visits_share_of_central) of the central figure is emergency visits, charged
  in full at Ontario's #fmt(CL.public_basis.visits_per_injured, dec: 1) visits for each person the
  police report injured. Those visits take in crashes off the road, crashes never reported to the
  police, and repeat visits, so the central figure lies nearer the high end. Scaling the emergency
  visits down like the hospital stays would give about #cad10(CL.per_injured.public_both_scaled).
  The scaling rests on the #CL.public_basis.freeway_killed people killed on Toronto's provincial
  highways in 2015–2019, and any one of those years alone would put it between
  #pct(CL.public_basis.freeway_severity_years.at(0)) and
  #pct(CL.public_basis.freeway_severity_years.at(1)). The one local count of hospital admissions
  suggests that stays fall less than deaths. On the Gardiner–DVP the police recorded
  #fmt(CL.public_basis.killed_per_100_admitted.gdvp_2015_2019) people killed for every 100 it
  recorded as admitted to hospital in 2015–2019, against #fmt(CL.public_basis.killed_per_100_admitted.ontario) across
  Ontario in 2019, so the scaling may be too low for hospital stays. The cost of each case can be checked.
  #cited(<hsprn-mva-public-cost-2016>)[A separate estimate of the lifetime public cost of a motor
    vehicle injury treated in hospital in Ontario] comes to about
  #cad10(CL.public_basis.hsprn_per_case), against about #cad10(CL.public_basis.pho_per_visit) for
  each emergency visit here.
/ Accident benefits per road injury: #cited(<marshall-2017-auto-insurance-review>)[Ontario's accident
    benefits for medical, rehabilitation, and attendant care in 2013] divided by the injuries the
  police recorded that year, #fmt(CL.on_injured.at("2013")) people, pedestrians and cyclists
  included.
  The low end is #cited(<ibc-hcdb-2026h1>)[what was invoiced per claimant in 2019], which leaves out attendant care
  and drugs. The high end divides by 2019's police count, which fell by a fifth while claims did
  not. The public cost above is 2019's over 2019's count, so the accident benefits on the same
  footing are the high end.
/ Deaths and subway injuries: #cited(<pho-cost-of-injury-ontario-2024>)[The health-care cost
    per case],
  that of falls on stairs for subway riders and of motor vehicle injuries for people struck by
  trains, with lasting disability as often as after a road crash. Hospital records do not show which
  injuries happened in the subway, so the TTC's reports cannot be checked against them as the
  police's are. The rider's own share is assumed to be 15% (5–30%).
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

#let pcors = (PO.l1, PO.l2, PO.h401, PO.gdvp)
#let m1(x) = fmt(x, dec: 1)
#glance-table(
  (
    arguments([Police, \$ M a year], [], pcors.map(X => ranged(X.police_M, m1)), f: m1),
    arguments([Fire, \$ M a year], [], pcors.map(X => ranged(X.fire_range_M, m1)), f: m1),
    arguments(
      [Police and fire, per trip],
      [],
      pcors.map(X => ranged(X.per_trip.total, ct)),
      f: ct,
      row-ink: black,
      row-bold: true,
    ),
    arguments([Per rider-year], [], pcors.map(X => ranged(X.per_ry.total, cad)), f: cad),
    arguments(
      [#indent of which Special Constables, per trip],
      [],
      (..(PO.l1, PO.l2).map(X => plain(X.special_constables_per_trip, ct)), none-here, none-here),
      f: ct,
    ),
  ),
  (
    [Policing and fire],
    text(fill: l1c)[Line 1],
    text(fill: ttc)[Line 2],
    [#text(fill: hwy)[401] \ car occupant],
    [#text(fill: gdc)[Gardiner–DVP] \ car occupant],
  ),
  key: [#unc-key Here each range runs from the figure's low estimate to its high one (below).],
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
health-care cost above, which includes ambulance trips.

/ Expressway policing: No police service publishes what it spends on one road. The 407 ETR pays
  #cited(<etr407-opp-2026>)[over \$8 M a year for an OPP detachment of over 30 officers that polices
    its 108 km], #cited(<etr407-2024-results>)[about \$#fmt(PO.per_1000_vkm_407, dec: 2) per 1,000
    vehicle-km at its 2024 traffic]. This rate is
  applied to each expressway's vehicle-km. The 407's figure is a minimum, so the rate may be higher. The 407 reports a collision rate 60% below that of the
  other 400-series highways, so if police time follows collisions rather than traffic, the 401 and
  the Gardiner–DVP need #fmt(PO.collision_factor, dec: 1) times as much, the upper end. The lower
  end applies the 407's cost for each km of route instead, about #cad(calc.round(PO.per_km_407 / 1e3) * 1e3).
  A km of the 401 carries about #fmt(PO.vkm_per_km_M.h401 / PO.vkm_per_km_M.etr407) times the
  traffic of a km of the 407, and a detachment's size may follow the length it patrols rather than
  the traffic on it.
/ Subway policing: The subway's stations, trains, and tunnels saw #cited(<toronto-tps-mci>)[#fmt(
      PO.mci_subway_share_used * 100,
      dec: 1,
    )% of the major crimes reported in Toronto in #PO.mci_year]. The same share of
  #cited(<toronto-tps-program-summary-2024>)[the Toronto Police's budget for response, patrol, and
    investigations] is
  #musd(PO.subway.tps_max_M). This is an upper bound, since some of that crime would happen
  elsewhere without the subway, and half of it is used as the central figure. It is shared between
  the lines like the Special Constables, by operating cost, and added to them. The lower end is the
  #cited(<tps-news-64697-2025-12-01>)[#PO.subway.tps_nco_line1 officers dedicated to Line 1], at
  #cited(<toronto-tps-program-summary-2024>)[the Toronto Police's 2024 gross budget per approved
    position, #cad10(PO.subway.tps_per_position)], or #musd(PO.subway.tps_nco_line1_M). Line 2's lower end is
  zero.
/ Fire response: #cited(<toronto-tfs-incidents>)[Toronto Fire's calls to vehicle collisions whose
    location names the 401, the Gardiner, or the DVP, ramps included, and its subway fire and rescue
    calls, a year over 2023–2025]. The 401's calls cover the whole highway in Toronto and are cut to the
  segment by vehicle-km. About #pct(PO.fire_calls.street_share) of the expressway calls were sent
  out as street collisions, at the crossings where ramps meet the streets, so the lower end counts
  only the calls sent out as highway collisions. Each call is charged Toronto Fire's average cost per emergency incident,
  #cited(<toronto-242354-fire-budget-2024>)[#cad10(PO.fire_per_incident)]. Most of that is the cost of keeping
  stations ready, so the cost the corridors add is lower.

]

#show: standalone.with(8, appendix: true)
#body
