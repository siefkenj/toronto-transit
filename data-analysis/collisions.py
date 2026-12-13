"""People killed and injured on each corridor, the health care their injuries need, and who pays for it.

Casualties a year, for the usage year (model.py): rates per vehicle-km and per boarding from before the pandemic at
the usage year's traffic and ridership, and, where a corridor has its own count of people, that count unscaled:
  - 401: MTO's Ontario Road Safety Annual Report (ORSAR) gives collisions, people killed and people injured on the
    provincial highways inside Toronto each year (Table 4.1, "Toronto: Provincial Highway"). Divided by the
    vehicle-km on those highways (MTO AADT x section length, sources/opendata/mto-aadt-toronto-2015-2019.csv) this
    is a rate for 2015-2019, which is applied to the 401 segment's vehicle-km. No count for the segment itself is
    published.
  - Gardiner-DVP: people killed and seriously injured are counted from the City's KSI data (killed or seriously
    injured, one row per person; sources/opendata/ksi-gardiner-dvp.csv): collisions whose first street is the
    Gardiner or the DVP mainline, the DVP south of the 401. They are the road's own count for the usage year's
    period, a year, and are not scaled by traffic (as the subways' people struck by trains are not): the average of
    2022-2025 for a usage year from 2020 on (and the report's default year), of 2015-2019 for an earlier one
    (GDVP_PERIODS). The counts rose while traffic fell: 1.4 killed and 6.2 seriously injured a year in 2015-2019,
    2.25 and 11.5 in 2022-2025, and 2015-2019 has the fewest seriously injured of any five years in the file
    (2006-2025). The Toronto Police's all-collision data puts expressway collisions at nearby intersections and
    cannot be counted reliably, so people injured (of any severity) use the Toronto freeway rate above, which is
    2015-2019's: there is no later count. The KSI data was the check on this, for 2015-2019 only: the
    Gardiner-DVP's people killed or seriously injured per vehicle-km then (0.56 per 100 M) against the Toronto
    freeways' people killed plus their people injured x the share of injured vehicle occupants the police record
    as admitted to hospital across Ontario (2.1%; 0.64 per 100 M; no count of the seriously injured on Toronto's
    provincial highways is published). Two things weaken it. The Gardiner-DVP's rate of seriously injured in
    2022-2025 is about twice that of 2015-2019, so the injured from the 2015-2019 rate may be too few for a usage
    year since. And the check takes Ontario's average severity, where the public cost below scales hospital stays
    to 0.40 of it (with that scaling the freeways' figure is 0.32, not close): see SEVERITY.
  - Subways: customer injuries are the TTC's subway injury rate per million boardings (2019, read from the chart in
    the CEO's Report of March 2020) times each line's boardings. People struck by trains or fallen to the tracks are
    the TTC's counts (Platform Edge Door business case, Table 5, 2017-2022): the usage year's own count where there
    is one, otherwise the six years' average. They are not scaled by ridership: the counts rose while ridership fell
    (43 people in 2019; 65, 50 and 59 in 2020-2022), as the business case itself notes. They are split between the
    lines by the delay log's "Priority One - train in contact with person" incidents in 2019. About three in four
    people hit by a train were harming themselves (Ho et al. 2021).
What each side counts: the roads, everyone the police report hurt in a collision, drivers and passengers of cars and
trucks alike (people working included; ORSAR does not say how many crashes were deliberate). The subways, customers
hurt in stations and on trains and everyone struck by a train or fallen to the tracks (self-harm included), but not
TTC staff hurt at work.
Severity of the police-reported injured (ORSAR 2019 Table 2.1, drivers and passengers): admitted to hospital,
treated in emergency and released, or not taken to hospital.

Health care per person (report dollars). Road injuries, public (hospitals, OHIP physicians, ambulance and other
public programs), per police-reported injured person. Hospitals treat far more people after crashes than the police
record as going to hospital: in 2019 Public Health Ontario (PHO) counted 4,483 hospital stays and 67,329 emergency
visits for motor vehicle injuries (drivers, passengers and motorcyclists, ICD-10 V20-V29 and V40-V79), where the
police recorded 1,027 and 21,202 of the 41,010 such people injured. So the cost is built from PHO's totals:
  - Central: PHO's cost of the emergency visits for each police-reported injured person, plus its cost of hospital
    stays and lasting disability scaled by how severe crashes on Toronto's provincial highways are next to Ontario's
    (SEVERITY: the people killed for each person injured there, 2015-2019, over Ontario's in 2019, about 0.4;
    ASSUMPTION that hospital stays follow deaths, grade D). It is a judgement inside the range, not a measurement:
    three quarters of it is the emergency visits, charged at Ontario's whole 1.64 visits for each police-reported
    injured person with no scaling (PHO's visits take in off-road crashes, crashes never reported and repeat
    visits), so it lies nearer the high than the low.
  - SEVERITY rests on 43 people killed in five years (single years give 0.29 to 0.60), and compares everyone
    killed or injured on Toronto's provincial highways with people in vehicles across Ontario. The one local count
    of admissions does not bear the assumption out: on the Gardiner-DVP the police recorded 7 people killed and 31
    seriously injured (admitted) in 2015-2019, 23 killed for every 100 admitted, against 42 across Ontario (2019),
    so hospital stays there fall less than deaths do, and 0.4 may be too low for them (small counts).
  - High: PHO's whole cost for each police-reported injured person, as if Toronto's freeway crashes were as severe
    as Ontario's on average.
  - Low: only the hospital visits the police record, at PHO's cost per case.
  - An alternative, between the low and the central and not used in any total (public_both_scaled): both parts,
    emergency visits and stays, scaled by SEVERITY alike.
  - PHO's direct costs already take in ambulance trips, so none is added. Its cases include off-road and
    non-traffic crashes, which the police reports do not.
  - Cross-check, cost per treated case: the lifetime public cost of a motor vehicle injury treated in hospital
    (HSPRN 2016: $5,495 a case in 2013 dollars, 69,724 cases in 2013/14) against PHO's whole cost for each
    emergency visit, in report dollars (public_basis: hsprn_per_case, pho_per_visit; about 4% apart). The two
    totals are not a check on each other, though they are nearly equal in report dollars ($383 M of 2013 against
    PHO's 2019 total): HSPRN's cases include pedestrians and cyclists hit by vehicles and riders of off-road
    vehicles, which PHO's "motor vehicle" leaves out, and they are six years apart. Nor is HSPRN's total over the
    injuries police reported in 2013 (public_hsprn_2013, ambulance trips added, as HSPRN's costs have none) a check
    on the central figure, which it happens to be near: it has no scaling for severity, so it compares with the
    high, and is lower than it because the police reported 59,570 people injured in 2013 and 47,027 in 2019 while
    hospitals treated about as many.
  - Auto insurers: the accident benefits paid for medical, rehabilitation and attendant care (GISA 2013, in the
    Marshall review) divided by the injuries police reported in 2013, of every kind of road user (59,570). Low: the
    accident benefits invoiced per claimant (IBC HCDB, which excludes attendant care and drugs). High: the 2013
    total over 2019's lower police counts (47,027; claims did not fall with them), scaled by HCDB's 2013-2019 rise.
    The central is so on a different footing from the public cost's, which is 2019's cost over the 41,010 people
    injured in vehicles in 2019: on 2019's counts the accident benefits are the high.
  - Ontario's health plan cannot recover its costs from a driver insured in Ontario (Health Insurance Act
    s. 30(5)). Instead, auto insurers pay a fixed $142,327,944 a year toward them (Insurance Act s. 14.1; O. Reg.
    401/96, unchanged since 2006), spread here over the public cost of Ontario's motor vehicle injuries (PHO's
    total, 2019; at the low end, the police-recorded hospital visits only), so each corridor gets the share that its
    injuries' public cost is of Ontario's. PHO's total is for people in vehicles and on motorcycles: the care of
    pedestrians and cyclists hit by vehicles is not in it, so against the whole public cost of collisions the share
    is somewhat lower. It sets the levy, the same number of dollars each year, against 2019's cost in report
    dollars.
Subway injuries (Public Health Ontario 2024, cost per case in 2019): falls on stairs for customers, PHO's whole cost
of such falls (stays, emergency visits, lasting disability) for each emergency visit; motor vehicle injuries for
people struck by trains (hospital stay, emergency visit, and lasting disability at the motor vehicle rate per
admitted case). Hospital records do not show which injuries happened in the subway, so there is no total to check
the TTC's reports against as there is for the roads: half of the reported injuries are assumed treated in hospital
(low 30%; high, all of them, which also stands in for injuries never reported to the TTC). Accident benefits do not
apply to a subway ("automobile" excludes rolling stock that runs on rails, Insurance Act s. 1), so the private share
is only the rider's own health plan and pocket (assumed). The TTC's own claims costs are in its operating budget
already.
Death: the direct health cost of a motor vehicle death (ambulance, emergency care, coroner; PHO 2024).
"""
import csv
from collections import Counter, defaultdict

from common import TRIPS_PER_RIDER_YEAR, USAGE_YEAR, read_output, to_base, write_output
from subway_delays import read_rows

YEARS = range(2015, 2020)

# ---------------------------------------------------------------- road casualties
# ORSAR Table 4.1, Toronto, "Provincial Highway" row: (collisions, people killed, people injured).
ORSAR_TORONTO_PH = {2015: (7753, 10, 2161), 2016: (7070, 12, 1930), 2017: (7764, 6, 2007),
                    2018: (8404, 7, 2186), 2019: (8609, 8, 1944)}
# ORSAR 2019 Table 2.1, drivers + passengers by severity of injury (none excluded).
OCCUPANTS = {"minimal": 12964 + 5591, "minor": 14482 + 5934, "major": 589 + 248}
# The same table with motorcycle drivers and passengers, the people PHO's "motor vehicle" injuries are (below):
# killed, and injured by severity.
ON_VEHICLE_2019 = {"killed": 270 + 97 + 57 + 3, "minimal": 12964 + 5591 + 207 + 19,
                   "minor": 14482 + 5934 + 736 + 50, "major": 589 + 248 + 176 + 14}
ON_VEHICLE_INJURED_2019 = sum(v for k, v in ON_VEHICLE_2019.items() if k != "killed")
# ORSAR 2019, people injured in Ontario (historical table): 2013 and 2019.
ON_INJURED = {2013: 59570, 2019: 47027}
# MTO AADT rows inside Toronto: the 401 from Kingston Rd to Renforth Dr, whose last section (to the city limit) is
# counted at half; the 400, 404, 409 and 427.
RENFORTH = 47672
AADT_CSV = "sources/opendata/mto-aadt-toronto-2015-2019.csv"
# The 401 segment's sections, Dixon Rd ... Kennedy Rd, each running west from it, and its length (as model.py's
# H401_SECTIONS and ROADS["h401"]; main() checks them against model.py's output).
H401_SECTIONS = ("47667", "47663", "47661", "47660", "47656", "47654", "47652", "47650", "47647", "47643", "47642",
                 "47640", "47635", "47633", "47631", "47629")
H401_KM = 27
# The Gardiner-DVP's vehicle-km before the pandemic (as model.py's ROADS["gdvp"]: the Gardiner's weekday average over
# 18 km and the DVP's, measured in ramps.py, over 15 km; an average day is 0.9 of a weekday). main() checks it.
GARDINER_WEEKDAY, GARDINER_KM, DVP_KM, DAY_PER_WEEKDAY = 140e3, 18.0, 15.0, 0.9
# The Gardiner-DVP's own counts of people killed and seriously injured (KSI data): the years averaged for a usage
# year before the pandemic and for one since. 2020 and 2021 are left out of the later period, as they are of the
# usage years (model.py); the file runs to 2026, which is not yet complete.
GDVP_PERIODS = {"earlier": range(2015, 2020), "recent": range(2022, 2026)}


def gdvp_period(year=None):
    """Which of GDVP_PERIODS a usage year takes its counts from: "recent" from 2020 on and for the report's default
    year (year=None with no USAGE_YEAR), "earlier" before."""
    year = int(USAGE_YEAR) if year is None and USAGE_YEAR else year
    return "earlier" if year is not None and year < 2020 else "recent"


def _aadt_rows():
    for r in csv.DictReader(open(AADT_CSV, encoding="utf-8")):
        yield int(r["Year"]), r["Hwy No"], r["LHRS"], float(r["Length"]), float(r["AADT"].replace(",", ""))


def toronto_ph_vkm(only=None):
    """Vehicle-km a year on the provincial highways inside Toronto, by year (only: one highway's, e.g. "401")."""
    vkm = defaultdict(float)
    for year, hwy, lhrs, km, aadt in _aadt_rows():
        if only and hwy != only:
            continue
        v = km * aadt * 365
        vkm[year] += v / 2 if hwy == "401" and int(lhrs) == RENFORTH else v
    return vkm


def h401_segment_vkm(year=2019):
    """The 401 segment's vehicle-km in a year of MTO's figures: its sections' length-weighted AADT over its 27 km
    (as model.py), from the same file as toronto_ph_vkm(), so that the two can be divided."""
    rows = [(km, aadt) for y, hwy, lhrs, km, aadt in _aadt_rows() if y == year and hwy == "401" and lhrs in H401_SECTIONS]
    assert len(rows) == len(H401_SECTIONS), (year, len(rows))
    return sum(km * aadt for km, aadt in rows) / sum(km for km, _ in rows) * H401_KM * 365


def gdvp_vkm_prepandemic():
    dvp_weekday = read_output("ramps")["two_way_avg_volume"]
    return (GARDINER_WEEKDAY * GARDINER_KM + dvp_weekday * DVP_KM) * DAY_PER_WEEKDAY * 365


def gdvp_ksi():
    """People killed and seriously injured a year on the Gardiner and DVP mainlines (DVP south of the 401)."""
    out = defaultdict(Counter)
    for r in csv.DictReader(open("sources/opendata/ksi-gardiner-dvp.csv", encoding="utf-8")):
        s1 = r["stname1"].upper()
        if "RAMP" in s1:
            continue
        if "GARDINER" in s1 or " FGX" in f" {s1}":
            road = "gardiner"
        elif "DON VALLEY P" in s1 or " DVP" in f" {s1}":
            if float(r["latitude"]) >= 43.760:
                continue
            road = "dvp"
        else:
            continue
        y = int(r["accdate"][:4])
        out[y]["killed"] += r["injury"] == "Fatal"
        out[y]["serious"] += r["injury"] == "Major"
    return out


# ---------------------------------------------------------------- health care per person (source-year dollars)
HSPRN_PV_2013 = 383_099_805  # lifetime public cost of the MVAs of 2013/14 (2013 $)
# the same per case treated in hospital (emergency or admitted), and the cases of 2013/14 (pedestrians and cyclists
# hit by vehicles and riders of off-road vehicles among them)
HSPRN_PER_CASE_2013, HSPRN_CASES = 5_495, 69_724
GISA_CARE_2013 = 1_406_773_177  # accident benefits: medical, rehabilitation, attendant care (2013, Marshall App. V)
HCDB = {2013: 635_713_946, 2019: 347_535_097 + 394_874_077}  # accident benefits invoiced (IBC HCDB)
HCDB_PER_CLAIMANT_2019 = (347_535_097 + 394_874_077) / (34_143 + 39_064)
LEVY = 142_327_944  # O. Reg. 401/96 s. 2(1), nominal, a year since 2006
# Ambulance: ~$1,600 a transport in Toronto (2025 budget notes: $360 M for emergency care and dispatch, ~225,000
# transports), all of it public (provincial grants and other revenue pay $241.9 M of the $372.3 M gross budget and
# City taxes the rest); assumed: 40% of hospital-treated injuries arrive by ambulance. Used only where the cost
# source leaves ambulances out (HSPRN): PHO's direct costs include them.
AMBULANCE = 1_600 * to_base(2025) * 0.40
# PHO 2024, direct cost in 2019 $ and cases, 2019: (deaths, hospital stays, emergency visits, lasting disability).
# A person treated in emergency and then admitted is a case of each, with the cost of each.
PHO_COST = {"motor vehicle": (3_480_121, 142_901_852, 233_024_247, 48_782_970),
            "falls on stairs": (2_071_709, 111_266_682, 125_479_611, 31_918_897)}
PHO_CASES = {"motor vehicle": (392, 4_483, 67_329, 1_017), "falls on stairs": (228, 4_504, 55_766, 1_103)}
PHO = {k: tuple(c / n for c, n in zip(PHO_COST[k], PHO_CASES[k])) for k in PHO_COST}  # cost per case
MV_DISABLED_PER_ADMITTED = 1_017 / 4_483  # PHO 2019: motor vehicle cases with lasting disability per hospitalized case
STAIRS_ADMITTED = 4_504 / 55_766  # of the emergency visits for stair falls, the share admitted (PHO 2019)

# ---------------------------------------------------------------- subway casualties
SUBWAY_INJURY_RATE = (1.0, 1.14, 1.25)  # customer injuries per million boardings, 2019 (low, central, high)
# assumed: share of reported customer injuries treated in hospital (high: all, standing in for unreported injuries)
TO_HOSPITAL = (0.3, 0.5, 1.0)
# PED business case Table 5: (killed, major injury, minor injury) by year
TRACK = {2017: (19, 3, 14), 2018: (16, 2, 10), 2019: (12, 5, 26), 2020: (11, 6, 48), 2021: (9, 5, 36), 2022: (8, 4, 47)}
TRACK_2019 = dict(zip(("killed", "major", "minor"), TRACK[2019]))
# Health care of the people struck, low and high next to the central: the years' costs run from 0.67 to 1.32 of the
# six years' average, and the cost per case is a road crash's, not a train's.
TRACK_COST_RANGE = (0.6, 1.0, 1.5)
SELF_HARM = 39 / 51  # Ho et al. 2021: people hit by a train, St. Michael's Hospital 2010-2018
SUBWAY_PRIVATE = (0.05, 0.15, 0.30)  # assumed: rider's own plan and pocket, share of the total health cost


def track_casualties(year=None):
    """People struck by trains or fallen to the tracks in a usage year: the TTC's count for it, or the average of
    2017-2022 where it has none (and for the report's default year, year=None)."""
    year = int(USAGE_YEAR) if year is None and USAGE_YEAR else year
    counts = TRACK.get(year) or tuple(sum(c[i] for c in TRACK.values()) / len(TRACK) for i in range(3))
    return dict(zip(("killed", "major", "minor"), counts))


def rates():
    """Everything that does not depend on how much each corridor is used: casualty rates, counts and costs per case.
    model.py calls this (and road() and subway() below) to put the public health-care cost in each corridor's total;
    main() uses the same functions for the report's tables. Money in report dollars."""
    vkm = toronto_ph_vkm()
    vkm_5 = sum(vkm[y] for y in YEARS)
    rate = {k: sum(ORSAR_TORONTO_PH[y][i] for y in YEARS) / vkm_5 for i, k in enumerate(("collisions", "killed", "injured"))}
    rate_2019 = {k: ORSAR_TORONTO_PH[2019][i] / vkm[2019] for i, k in enumerate(("collisions", "killed", "injured"))}
    n_occ = sum(OCCUPANTS.values())
    sev = {k: v / n_occ for k, v in OCCUPANTS.items()}
    hosp_share = sev["minor"] + sev["major"]

    ksi = gdvp_ksi()
    g_vkm = gdvp_vkm_prepandemic()
    # its people killed and seriously injured a year in each period, and the totals they average
    g_counts = {p: {k: sum(ksi[y][k] for y in ys) for k in ("killed", "serious")} for p, ys in GDVP_PERIODS.items()}
    g_year = {p: {k: v / len(GDVP_PERIODS[p]) for k, v in c.items()} for p, c in g_counts.items()}
    assert list(GDVP_PERIODS["earlier"]) == list(YEARS)
    g_killed, g_serious = g_year["earlier"]["killed"], g_year["earlier"]["serious"]
    g_killed_10 = sum(ksi[y]["killed"] for y in range(2015, 2025)) / 10
    # the five years in a row with the fewest seriously injured, of the file's complete years: (first year, count)
    last = GDVP_PERIODS["recent"][-1]
    g_fewest = min(((y, sum(ksi[z]["serious"] for z in range(y, y + 5))) for y in range(min(ksi), last - 3)),
                   key=lambda t: t[1])

    # Health care per police-reported injured person and per death, report dollars: (low, central, high).
    f13, f19 = to_base(2013), to_base(2019)
    mv_ = PHO["motor vehicle"]
    _, c_stay, c_ed, c_dis = PHO_COST["motor vehicle"]
    # how severe Toronto's freeway crashes are next to Ontario's: people killed for each person injured
    severity = ((sum(ORSAR_TORONTO_PH[y][1] for y in YEARS) / sum(ORSAR_TORONTO_PH[y][2] for y in YEARS))
                / (ON_VEHICLE_2019["killed"] / ON_VEHICLE_INJURED_2019))
    # the same from one year's deaths and injuries at a time: how far 43 deaths in five years leave it open
    on_rate = ON_VEHICLE_2019["killed"] / ON_VEHICLE_INJURED_2019
    severity_years = [ORSAR_TORONTO_PH[y][1] / ORSAR_TORONTO_PH[y][2] / on_rate for y in YEARS]
    visits, stays = c_ed / ON_VEHICLE_INJURED_2019, (c_stay + c_dis) / ON_VEHICLE_INJURED_2019
    pub = ((sev["major"] * (mv_[1] + mv_[2] + MV_DISABLED_PER_ADMITTED * mv_[3]) + sev["minor"] * mv_[2]) * f19,
           (visits + severity * stays) * f19,
           (visits + stays) * f19)
    # an alternative to the central, in no total: emergency visits scaled by severity as the stays are
    pub_both_scaled = (visits + stays) * severity * f19
    hsprn_2013 = HSPRN_PV_2013 / ON_INJURED[2013] * f13 + hosp_share * AMBULANCE
    ins = (HCDB_PER_CLAIMANT_2019 * f19,
           GISA_CARE_2013 / ON_INJURED[2013] * f13,
           GISA_CARE_2013 * HCDB[2019] / HCDB[2013] / ON_INJURED[2019] * f19)
    death = mv_[0] * f19
    # The insurers' fixed levy against the public cost of Ontario's motor vehicle injuries and deaths: PHO's total
    # (central and high alike), or only the hospital visits the police record (low); at most all of it. Each
    # corridor's public cost is repaid in that share.
    on_public = (pub[0] * ON_INJURED[2019], sum(PHO_COST["motor vehicle"]) * f19, sum(PHO_COST["motor vehicle"]) * f19)
    levy_share = [min(1.0, LEVY / x) for x in on_public]

    # Subways: people struck by trains split by the delay log's 2019 Priority One incidents.
    rows = read_rows("sources/opendata/ttc-subway-delay-2019.xlsx")
    head = {v: k for k, v in rows[0].items()}
    p1 = Counter(r.get(head["Line"]) for r in rows[1:] if r.get(head["Code"]) == "MUPR1")
    track_share = {"l1": p1["YU"] / (p1["YU"] + p1["BD"]), "l2": p1["BD"] / (p1["YU"] + p1["BD"])}
    mv, st = [x * f19 for x in mv_], [x * f19 for x in PHO["falls on stairs"]]
    # a customer's fall treated in hospital: PHO's whole cost of falls on stairs for each emergency visit
    stairs_visit = sum(PHO_COST["falls on stairs"][1:]) / PHO_CASES["falls on stairs"][2] * f19
    return {"vkm": vkm, "rate": rate, "rate_2019": rate_2019, "sev": sev, "hosp_share": hosp_share,
            "g_killed": g_killed, "g_serious": g_serious, "g_killed_10": g_killed_10, "g_vkm": g_vkm,
            "g_killed_rate": g_killed / g_vkm, "g_counts": g_counts, "g_year": g_year, "g_period": gdvp_period(),
            "g_fewest": g_fewest, "g_first_year": min(ksi), "visits_share": visits / (visits + severity * stays),
            "pub": pub, "pub_both_scaled": pub_both_scaled, "severity": severity, "severity_years": severity_years,
            "hsprn_per_case": HSPRN_PER_CASE_2013 * f13,
            "pho_per_visit": sum(PHO_COST["motor vehicle"][1:]) / PHO_CASES["motor vehicle"][2] * f19,
            "stays_per_injured": PHO_CASES["motor vehicle"][1] / ON_VEHICLE_INJURED_2019,
            "visits_per_injured": PHO_CASES["motor vehicle"][2] / ON_VEHICLE_INJURED_2019,
            "hsprn_2013": hsprn_2013, "hsprn_M": HSPRN_PV_2013 * f13 / 1e6,
            "pho_M": sum(PHO_COST["motor vehicle"][1:]) * f19 / 1e6, "ins": ins, "death": death,
            "levy_share": levy_share, "p1": p1, "track_share": track_share, "track": track_casualties(),
            "mv": mv, "st": st, "stairs_visit": stairs_visit}


def road(key, X, R):
    """A road's casualties and their health care a year. X: its use (vkm_B, car_vkm_B, car_trips_M, car_pkm_B)."""
    rate, sev = R["rate"], R["sev"]
    v = X["vkm_B"] * 1e9
    # people killed: the 401, the Toronto freeways' rate for 2015-2019 at the usage year's traffic; the Gardiner-DVP,
    # its own count a year for the usage year's period, not scaled by traffic (GDVP_PERIODS)
    killed = rate["killed"] * v if key == "h401" else R["g_year"][R["g_period"]]["killed"]
    injured = rate["injured"] * v
    car = X["car_vkm_B"] / X["vkm_B"]  # cars' share of the vehicle-km (trucks' casualties are left out per trip)
    trips = X["car_trips_M"] * 1e6
    public = [injured * p + killed * R["death"] for p in R["pub"]]
    insurers = [injured * i for i in R["ins"]]
    levy = [p * x for p, x in zip(public, R["levy_share"])]
    per_trip = {
        "public": [p * car / trips for p in public],
        "levy": [x * car / trips for x in levy],
        "net_public": [(p - l) * car / trips for p, l in zip(public, levy)],
        "insurers": [i * car / trips for i in insurers],
        "total": [(p + i) * car / trips for p, i in zip(public, insurers)],
    }
    return {"killed": killed, "injured": injured,
            # as the police record them (the low end's hospital visits)
            "admitted": injured * sev["major"], "emergency": injured * sev["minor"],
            # hospital stays as the central cost counts them: PHO's stays for each police-reported injured person,
            # scaled by Toronto's freeway severity
            "hospital_stays": injured * R["stays_per_injured"] * R["severity"],
            "collisions": rate["collisions"] * v,
            "public_M": [p / 1e6 for p in public], "levy_M": [x / 1e6 for x in levy],
            "insurers_M": [i / 1e6 for i in insurers], "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()},
            "per_M_pkm": [(p + i) * car / (X["car_pkm_B"] * 1e9) * 1e6 for p, i in zip(public, insurers)],
            "killed_injured_per_B_pkm": (killed + injured) * car / X["car_pkm_B"]}


def subway(key, X, R):
    """A line's casualties and their health care a year. X: its use (boardings_M, pkm_M)."""
    mv = R["mv"]
    b = X["boardings_M"]
    cust = [r * b for r in SUBWAY_INJURY_RATE]
    public_c = [cust[i] * TO_HOSPITAL[i] * R["stairs_visit"] for i in range(3)]
    t = {k: v * R["track_share"][key] for k, v in R["track"].items()}
    # admitted: a hospital stay after an emergency visit, and lasting disability at the motor vehicle rate per
    # admitted case (as the roads)
    t_cost = (t["killed"] * mv[0] + t["major"] * (mv[1] + mv[2] + MV_DISABLED_PER_ADMITTED * mv[3])
              + t["minor"] * mv[2])
    public_t = [t_cost * f for f in TRACK_COST_RANGE]
    public = [c + tr for c, tr in zip(public_c, public_t)]
    private = [p * s / (1 - s) for p, s in zip(public, SUBWAY_PRIVATE)]
    trips = b * 1e6
    per_trip = {"public": [p / trips for p in public], "levy": [0, 0, 0], "net_public": [p / trips for p in public],
                "insurers": [0, 0, 0], "private": [p / trips for p in private],
                "total": [(p + q) / trips for p, q in zip(public, private)],
                "no_self_harm": [(c + tr * (1 - SELF_HARM)) * (1 + q / p) / trips
                                 for c, tr, p, q in zip(public_c, public_t, public, private)]}
    return {"customer_injuries": cust[1], "customer_injuries_range": [cust[0], cust[2]],
            "admitted": cust[1] * TO_HOSPITAL[1] * STAIRS_ADMITTED, "track": t,
            "killed": t["killed"], "public_M": [p / 1e6 for p in public],
            "private_M": [q / 1e6 for q in private], "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()},
            "per_M_pkm": [(p + q) / (X["pkm_M"] * 1e6) * 1e6 for p, q in zip(public, private)],
            "killed_injured_per_B_pkm": (cust[1] + sum(t.values())) / (X["pkm_M"] / 1e3)}


def main():
    m = read_output("model")
    R = rates()
    # the roads' traffic before the pandemic, as model.py has it (its usage year's is that x road_vkm_factor)
    factor = m["usage_year"]["road_vkm_factor"]
    g_vkm_model = m["gdvp"]["vkm_B"] * 1e9 / factor
    assert abs(R["g_vkm"] / g_vkm_model - 1) < 0.01, \
        f"collisions.py's Gardiner-DVP vehicle-km ({R['g_vkm']:.4g}) no longer match model.py's ({g_vkm_model:.4g})"
    assert abs(h401_segment_vkm(2019) / (m["h401"]["aadt"]["aadt_2019"] * H401_KM * 365) - 1) < 0.01, \
        "collisions.py's 401 sections no longer match model.py's"
    # the Gardiner-DVP's traffic in its later period of counts: model.py's factor for each of those years
    series = m["usage_year"]["series"]
    recent = GDVP_PERIODS["recent"]
    g_vkm_recent = R["g_vkm"] * sum(series[str(y)]["road_vkm_factor"] for y in recent) / len(recent)
    gc, gy = R["g_counts"], R["g_year"]
    out = {"per_injured": {"public": list(R["pub"]), "insurers": list(R["ins"]), "public_hsprn_2013": R["hsprn_2013"],
                           # an alternative to the central public cost, in no total: both parts scaled by severity
                           "public_both_scaled": R["pub_both_scaled"]},
           "per_death": R["death"], "levy": LEVY, "levy_share": R["levy_share"], "severity": R["sev"],
           "hospital_share": R["hosp_share"],
           # how the public cost per injured person is built (PHO's "motor vehicle" injuries against the police's)
           "public_basis": {"pho_stays": PHO_CASES["motor vehicle"][1], "pho_visits": PHO_CASES["motor vehicle"][2],
                            "police_injured": ON_VEHICLE_INJURED_2019, "police_stays": ON_VEHICLE_2019["major"],
                            "police_visits": ON_VEHICLE_2019["minor"] + ON_VEHICLE_2019["major"],
                            "freeway_severity": R["severity"],
                            # the central cost's emergency visits: how many for each police-reported injured
                            # person, and their share of the central cost per injured person
                            "visits_per_injured": R["visits_per_injured"], "visits_share_of_central": R["visits_share"],
                            # what the severity rests on: the people killed on Toronto's provincial highways in
                            # its years, and the least and most it would be from one of those years alone
                            "freeway_killed": sum(ORSAR_TORONTO_PH[y][1] for y in YEARS), "freeway_years": len(YEARS),
                            "freeway_severity_years": [min(R["severity_years"]), max(R["severity_years"])],
                            # people killed for every 100 the police record as admitted to hospital: Ontario
                            # (people in vehicles, 2019) and the Gardiner-DVP's own counts. Were hospital stays to
                            # follow deaths, as the severity scaling assumes, the two would be alike.
                            "killed_per_100_admitted": {
                                "ontario": ON_VEHICLE_2019["killed"] / ON_VEHICLE_2019["major"] * 100,
                                "gdvp_2015_2019": gc["earlier"]["killed"] / gc["earlier"]["serious"] * 100,
                                "gdvp_2022_2025": gc["recent"]["killed"] / gc["recent"]["serious"] * 100},
                            # the check that holds, cost per treated case (the two totals below cover different
                            # people and years, and are no check on each other)
                            "hsprn_per_case": R["hsprn_per_case"], "pho_per_visit": R["pho_per_visit"],
                            "killed_per_1000_injured": {
                                "toronto_freeways": sum(ORSAR_TORONTO_PH[y][1] for y in YEARS)
                                / sum(ORSAR_TORONTO_PH[y][2] for y in YEARS) * 1000,
                                "ontario": ON_VEHICLE_2019["killed"] / ON_VEHICLE_INJURED_2019 * 1000},
                            "pho_M": R["pho_M"], "hsprn_M": R["hsprn_M"]},
           "rates_per_100M_vkm": {k: v * 1e8 for k, v in R["rate"].items()},
           "rates_2019_per_100M_vkm": {k: v * 1e8 for k, v in R["rate_2019"].items()},
           "toronto_ph_vkm_B": {y: v / 1e9 for y, v in sorted(R["vkm"].items())},
           "on_injured": ON_INJURED}
    out["h401"] = road("h401", m["h401"], R)
    out["gdvp"] = road("gdvp", m["gdvp"], R)
    # The Gardiner-DVP's own counts a year. serious: the usage year's period's, as killed is (road()). Then both
    # periods (serious_ksi: 2015-2019's, its earlier name), their totals, and their rates at each period's traffic.
    out["gdvp"].update({"serious": gy[R["g_period"]]["serious"], "counts_period": R["g_period"],
                        "killed_2015_2019": gy["earlier"]["killed"], "serious_2015_2019": gy["earlier"]["serious"],
                        "killed_2022_2025": gy["recent"]["killed"], "serious_2022_2025": gy["recent"]["serious"],
                        "counted": {p: {**c, "first": ys[0], "last": ys[-1]}
                                    for (p, c), ys in zip(gc.items(), GDVP_PERIODS.values())},
                        "serious_ksi": R["g_serious"],
                        # the five years in a row with the fewest seriously injured since the file's first year
                        "serious_fewest_five_years": {"first": R["g_fewest"][0], "last": R["g_fewest"][0] + 4,
                                                      "serious": R["g_fewest"][1], "since": R["g_first_year"]},
                        "killed_2015_2024": R["g_killed_10"],
                        "killed_per_100M_vkm": R["g_killed_rate"] * 1e8,
                        "ksi_per_100M_vkm": (R["g_killed"] + R["g_serious"]) / R["g_vkm"] * 1e8,
                        "ksi_2022_2025_per_100M_vkm":
                            (gy["recent"]["killed"] + gy["recent"]["serious"]) / g_vkm_recent * 1e8,
                        "serious_per_100M_vkm": {"2015_2019": gy["earlier"]["serious"] / R["g_vkm"] * 1e8,
                                                 "2022_2025": gy["recent"]["serious"] / g_vkm_recent * 1e8},
                        # how many times 2015-2019's rate of seriously injured the later period's is
                        "serious_rate_rise":
                            (gy["recent"]["serious"] / g_vkm_recent) / (gy["earlier"]["serious"] / R["g_vkm"])})
    # The Toronto freeways' people killed or seriously injured per vehicle-km, 2015-2019, for comparison with the
    # Gardiner-DVP's: no count of their seriously injured is published, so it is their people killed plus their
    # people injured x the share of injured vehicle occupants the police record as admitted across Ontario
    # (severity.major). _scaled: the same with that share scaled by the severity the public cost uses.
    out["toronto_ph_ksi_per_100M_vkm"] = (R["rate"]["killed"] + R["rate"]["injured"] * R["sev"]["major"]) * 1e8
    out["toronto_ph_ksi_scaled_per_100M_vkm"] = (R["rate"]["killed"]
                                                 + R["rate"]["injured"] * R["sev"]["major"] * R["severity"]) * 1e8
    for key in ("l1", "l2"):
        out[key] = subway(key, m[key], R)
    out["subway"] = {"injury_rate_per_M": SUBWAY_INJURY_RATE[1], "to_hospital": TO_HOSPITAL[1],
                     "to_hospital_range": [TO_HOSPITAL[0], TO_HOSPITAL[2]],
                     "track": R["track"], "track_2019": TRACK_2019,
                     "track_by_year": {y: sum(c) for y, c in TRACK.items()},
                     "self_harm_share": SELF_HARM, "priority_one_2019": dict(R["p1"]),
                     "private_share": SUBWAY_PRIVATE[1]}

    for key in ("l1", "l2", "h401", "gdvp"):
        o = out[key]
        pt = o["per_trip"]
        print(f"{key:5s} killed {o['killed']:4.1f}  injured {o.get('injured', o.get('customer_injuries')):6.0f}  "
              f"per trip: total {pt['total'][1] * 100:4.1f}¢ ({pt['total'][0] * 100:.1f}-{pt['total'][2] * 100:.1f}), "
              f"public {pt['public'][1] * 100:.1f}¢ ({pt['public'][0] * 100:.1f}-{pt['public'][2] * 100:.1f}), "
              f"not repaid {pt['net_public'][1] * 100:.1f}¢, insurers {pt['insurers'][1] * 100:.1f}¢")
    print(f"per injured: public {[round(x) for x in R['pub']]} (HSPRN over 2013's injuries {R['hsprn_2013']:.0f}; "
          f"freeway severity {R['severity']:.2f}), insurers {[round(x) for x in R['ins']]}; "
          f"levy share " + ", ".join(f"{x:.0%}" for x in R['levy_share']))
    print(f"  public if both parts are scaled by severity {R['pub_both_scaled']:.0f}; severity from one year alone "
          f"{min(R['severity_years']):.2f}-{max(R['severity_years']):.2f}")
    print(f"cost per treated case: HSPRN ${R['hsprn_per_case']:.0f}, PHO ${R['pho_per_visit']:.0f} per emergency visit "
          f"(the totals, PHO ${R['pho_M']:.0f} M and HSPRN ${R['hsprn_M']:.0f} M, cover different people and years)")
    g = out["gdvp"]
    print(f"Gardiner-DVP's own counts a year: killed {g['killed_2015_2019']:.2f} (2015-2019), "
          f"{g['killed_2022_2025']:.2f} (2022-2025); seriously injured {g['serious_2015_2019']:.1f}, "
          f"{g['serious_2022_2025']:.1f}; used: {g['counts_period']}")
    print(f"Gardiner-DVP KSI per 100M vkm {g['ksi_per_100M_vkm']:.2f} (2015-2019), "
          f"{g['ksi_2022_2025_per_100M_vkm']:.2f} (2022-2025; seriously injured x{g['serious_rate_rise']:.2f}) vs "
          f"Toronto freeways {out['toronto_ph_ksi_per_100M_vkm']:.2f} at Ontario's severity, "
          f"{out['toronto_ph_ksi_scaled_per_100M_vkm']:.2f} scaled; killed per 100 admitted "
          + ", ".join(f"{k} {v:.0f}" for k, v in out["public_basis"]["killed_per_100_admitted"].items()))
    write_output("collisions", out, doc=__doc__, reads=["model", "ramps", "sources/opendata/", "sources/"])


if __name__ == "__main__":
    main()
