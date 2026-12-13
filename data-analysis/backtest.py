"""Back-testing the estimates: run each B/C/D estimating method on cases where the answer is published,
then use the errors to put error bars on the totals.

Reads the model's output, the journeys factors (linked_trips.py) and the downloaded data in sources/backtest/; writes
data-analysis/output/backtest.json, which report/toronto-transit-report.typ reads for the "How good are the estimates?"
section and the ranges in the cost breakdown tables (mc.breakdown).
Run after model.py and linked_trips.py (data-analysis/run_all.py runs them in order).

Every test compares   ratio = (what our method predicts) / (the published value).
Error size is measured as the root-mean-square of ln(ratio) over a test's cases ("sigma"):
sigma 0.10 means a typical miss of about 10%; sigma 0.69 means a typical miss of a factor of 2.
It is taken about zero, not about the cases' average, so a rule that is always off the same way counts as off: the
ranges include the rules' average bias.
"""
import csv
import datetime
import json
import math
import random
import re

from common import CPI_ANNUAL, DOLLAR_YEAR, F, TRIPS_PER_RIDER_YEAR, read_output, to_base, write_output

M = 1e6
d = read_output("model")
CPI = CPI_ANNUAL  # Statistics Canada's annual all-items CPI, Canada (common.py)
to24 = to_base  # factor from that year's dollars to the report's (2026)
from construction_prices import to2024 as _con2024
def cto(year):  # construction spending: Ontario's construction price index to 2024, then the CPI to the report's year
    return _con2024(year) * F

# A normal's 90th percentile: the ends of an 80% range. Every hand-set (low, high) pair in this script (the stress
# test's ends, an input's own low and high figures) is read the same way, as an 80% range, the range the report prints.
Z80 = 1.2816
UY = d["usage_year"]

def sigma(ratios):
    return math.sqrt(sum(math.log(r) ** 2 for r in ratios) / len(ratios))

def bias(ratios):
    return math.exp(sum(math.log(r) for r in ratios) / len(ratios))

TESTS = []

def test(key, grade, title, method, cases, used_for, region_note="", pooled=True):
    """cases: list of dicts with label, est, act, where ('toronto' | 'canada' | 'other'), note, and optionally
    used=False for a case that is shown but left out of the test's sigma (its note says why).
    pooled=False: left out of its grade's pooled error. Only the forecasting comparison (early estimates against
    later ones) is, as it always was; every other test and comparison counts in its grade's pool."""
    for c in cases:
        c["ratio"] = c["est"] / c["act"]
        c.setdefault("used", True)
    rs = [c["ratio"] for c in cases if c["used"]]
    T = {"key": key, "grade": grade, "title": title, "method": method, "cases": cases, "used_for": used_for,
         "sigma": sigma(rs), "bias": bias(rs), "n": len(rs), "n_all": len(cases), "pooled": pooled, "note": region_note}
    TESTS.append(T)
    return T

# ====================================================================== NTD (US National Transit Database, 2024)
# sources/backtest/ntd-*.json: data.transportation.gov datasets ekg5-frzt (metrics), wwdp-t4re (service), 8ehq-7his (energy).
# ntd-metrics-rail-bus-extra-2024.json (its .txt has the URL) adds the four other US agencies that run both a subway
# and buses, so that every such agency is in: Baltimore, San Juan, Cleveland and Honolulu.
ntd = (json.load(open("sources/backtest/ntd-metrics-2023-2024.json"))
       + json.load(open("sources/backtest/ntd-metrics-rail-bus-extra-2024.json")))
KEEP = {"HR", "MB", "LR", "SR", "TB", "RB", "CB"}  # modes comparable to TTC "conventional" (no commuter rail, paratransit, vanpool)
CITY = {"10003": "Boston", "20008": "New York", "30019": "Philadelphia", "30030": "Washington", "40022": "Atlanta",
        "40034": "Miami", "50066": "Chicago", "90154": "Los Angeles", "30034": "Baltimore", "40094": "San Juan",
        "50015": "Cleveland", "90002": "Honolulu"}
agencies = {}
for r in ntd:
    if r["report_year"] != "2024" or r["mode"] not in KEEP or r["ntd_id"] not in CITY:
        continue
    a = agencies.setdefault(r["ntd_id"], {})
    m = a.setdefault(r["mode"], {"opex": 0.0, "upt": 0.0, "vrm": 0.0, "fare": 0.0})
    for k, f in (("opex", "total_operating_expenses"), ("upt", "unlinked_passenger_trips"),
                 ("vrm", "vehicle_revenue_miles"), ("fare", "fare_revenues_earned")):
        m[k] += float(r.get(f) or 0)
share = {}
for i in CITY:
    a = agencies[i]
    tot = {k: sum(v[k] for v in a.values()) for k in ("opex", "upt", "vrm", "fare")}
    share[i] = {k: a["HR"][k] / tot[k] for k in tot}

# T1 (C): subway share of agency operating cost. Our 36% for the TTC is close to the subway's share of vehicle-km
# (81.4 of 232.2 M km = 35.0%, ttc-2024-conventional). Same rule applied to every US agency with a subway and buses,
# all twelve; none is set aside. The rule's largest misses are where the subway is small in its agency (Los Angeles
# 5% of the vehicle-km, Honolulu 11%), but Baltimore and Cleveland (14%) fit well and San Juan (61%) does not, so
# size does not sort the agencies cleanly enough to leave any out. Which way the rule leans depends on which
# agencies are asked: MODE_SHARE_LEAN gives its average over all twelve and over those whose subway runs a share of
# the vehicle-km near the TTC's (SIMILAR_BAND), for the report's note. Neither is applied.
ttc_carkm_share = 81.363 / 232.205
test("mode_share", "C", "Subway share of operating cost",
     "Subway's share of the agency's vehicle-km (our 36% for the TTC; its car-km share is 35%)",
     [{"label": CITY[i], "est": s["vrm"], "act": s["opex"], "where": "other",
       "note": f"car-km rule {s['vrm']:.0%}, actual {s['opex']:.0%}"} for i, s in share.items()],
     "Subway operating cost (both lines)")
SIMILAR_BAND = (0.20, 0.50)  # the TTC's subway runs 35% of its vehicle-km
_similar = [s["vrm"] / s["opex"] for s in share.values() if SIMILAR_BAND[0] <= s["vrm"] <= SIMILAR_BAND[1]]
MODE_SHARE_LEAN = {"n_all": len(share), "bias_all": bias([s["vrm"] / s["opex"] for s in share.values()]),
                   "n_similar": len(_similar), "bias_similar": bias(_similar), "similar_band": list(SIMILAR_BAND),
                   "ttc_carkm_share": ttc_carkm_share}

# T2 (B): fares split by boardings
test("fare_split", "B", "Splitting fare revenue by boardings",
     "Each mode gets fare revenue in proportion to its boardings (how we split TTC fares between lines)",
     [{"label": CITY[i], "est": s["upt"], "act": s["fare"], "where": "other",
       "note": f"boardings rule {s['upt']:.0%}, actual {s['fare']:.0%}"} for i, s in share.items()],
     "Fares paid by each line's riders", "US systems mostly charge more for rail; the TTC's flat fare makes this rule safer in Toronto")

# T3 (C, a comparison): traction electricity per car-km. The subway's figure is not a rule applied to
# Toronto but Toronto's own measurement (the City's emissions inventory), so US subways do not test it; they show
# where it sits among other systems (heavier cars, older equipment, more air conditioning). Its error in the simulation
# is the inventory's (KWH_SIGMA, below). The comparison still counts in grade C's pooled error, as it always has.
svc = {(r["_5_digit_ntd_id"], r["report_year"]): r for r in json.load(open("sources/backtest/ntd-service-HR-all.json"))}
eng = json.load(open("sources/backtest/ntd-energy-HR-all.json"))
HR_CITY = {"10003": "Boston (MBTA)", "20008": "New York (MTA subway)", "20075": "Philadelphia–NJ (PATCO)", "20098": "New York–NJ (PATH)",
           "30019": "Philadelphia (SEPTA)", "30030": "Washington (Metro)", "30034": "Baltimore", "40022": "Atlanta (MARTA)",
           "40034": "Miami", "50066": "Chicago (CTA)", "90003": "San Francisco (BART)", "90154": "Los Angeles"}
kwh_cases = []
for e in eng:
    if e["report_year"] != "2024":
        continue
    s = svc.get((e["ntd_id"], "2024"))
    kwh = float(e.get("electric_propulsion_kwh") or 0)
    if not s or kwh <= 0:
        continue
    car_km = float(s["actual_vehicles_passenger_car_miles"]) * 1.609344
    if car_km < 5e6:  # skip very small systems
        continue
    kwh_cases.append({"label": HR_CITY.get(e["ntd_id"], e["agency"][:30]), "est": 3.0,
                      "act": kwh / car_km, "where": "other", "note": f"{kwh / car_km:.2f} kWh/car-km"})
KWH = d["subway_kwh"]
test("kwh", "C", "Subway traction energy per car-km",
     f"{KWH['per_car_km']:.1f} kWh per car-km, from the City's 2023 emissions inventory (the subway CO2 estimate)",
     [dict(c, est=KWH["per_car_km"]) for c in kwh_cases],
     "Grade C's pooled miss only: a comparison with US subways. The subway CO2's range comes from the inventory")
# The error used for the subway's energy: the inventory's figure (the A floor, for its unstated method and rounding)
# and the streetcars taken out of it (their range in model.py, read as an 80% range).
KWH_SIGMA = math.sqrt(0.10 ** 2 + (math.log(KWH["range"][1] / KWH["range"][0]) / (2 * Z80)) ** 2)

# T4 (C): average trip on a subway line (subway_trips.py). No trip length is published for either line, so this is
# not a test against a published answer: it shows how far the estimates that could be made from the counts disagree.
# Cases: the TTC's counts of a line's busiest hour that test the trip (subway_trips.py flags them: tests_trip), each as
# the trip at which the model matches that count, against the trip used; and on each line the two count-based estimates
# whose average is the trip used, one against the other. The count into St George is not a case: the only hourly count
# nearby, at Bathurst, conflicts with it and is set aside. The simulation draws each line's trip from subway_trips.py's own range (low, central, high) where
# it gives one (SUB_TRIP_S, below), otherwise from this test's sigma. It still counts in grade C's pooled error.
ST = read_output("subway_trips")
test("trip_len", "C", "Subway trip: how far the estimates disagree",
     "The average of two estimates that put as many riders across the counting line around downtown as were counted "
     "in 2016: a model of trips between the line's stations (their usage and distances), and the TTS 2016's trips "
     "scaled to the counts. No trip length is published, so each case sets the trip used against another estimate; "
     "the estimates rest on the TTC's 2016 station table, which is 11% below its 2019 table while annual subway "
     "passengers rose 4.6%",
     [{"label": o["label"] + ": the trip that matches the TTC's count of its busiest hour", "est": ST[o["line"]]["trip_km"],
       "act": o["implied_trip_km"], "where": "toronto",
       "note": f"TTC count {o['counted']:,} an hour; the model gives {o['modelled']:,.0f} at the trip used"}
      for o in ST["peaks"].values() if o.get("tests_trip", True)]
     + [{"label": f"Line {k[1]}, the model of trips between stations against the TTS 2016's trips scaled to the counts",
         "est": ST[k]["fit_km"], "act": ST[k]["survey_km"], "where": "toronto",
         "note": "the two count-based estimates whose average is used, one against the other"} for k in ("l1", "l2")],
     "Grade C's pooled miss only: a comparison of estimates. Each line's trip takes its own range (see the text)")
# What single-line US subways would imply instead: their average trip as a share of line length (NTD 2024), for the
# report's comparison. Route length = directional route miles / 2.
SINGLE = {"90002": "Honolulu", "40094": "San Juan", "40034": "Miami", "30034": "Baltimore", "20075": "PATCO (Philadelphia–NJ)",
          "20099": "Staten Island", "50015": "Cleveland"}
pts = []
for (i, y), s_ in svc.items():
    if y == "2024" and i in SINGLE:
        L = float(s_["directional_route_miles"]) / 2 * 1.609344
        t = float(s_["average_passenger_trip_length_aptl_"]) * 1.609344
        pts.append((SINGLE[i], L, t))
r_us = math.exp(sum(math.log(t / L) for _, L, t in pts) / len(pts))
trip_implied = {k: r_us * d[k]["length_km"] for k in ("l1", "l2")}

# T4r (C): average trip on a stretch of expressway. The rule (ramps.py, road_trip): trips on a long road have
# exponential lengths and start anywhere, and a stretch W km long sees the part of each trip inside it; the mean
# length is fitted to Toronto's two measured cases, the DVP (City ramp counts) and the 401 eastbound in the 1992 a.m.
# (MTO loop counts). Each case is predicted from the other case's fit (leave-one-out). The 407 ETR's trips, which the
# rule used before, are kept for the report's comparison (xcheck). With one fitted number and two cases this sets the
# two cases against each other; it is not a test on a third case, and the simulation does not take its miss as the
# error of a trip on the report's corridors (below). It still counts in grade C's pooled error.
RAMPS = read_output("ramps")
RT = RAMPS["road_trip"]
test("trip_len_road", "C", "Average trip on a stretch of expressway",
     f"The part inside the stretch of trips fitted to Toronto's measured trips ({RT['mean_km']:.1f} km on average; "
     f"predicted for each case from the other)",
     [{"label": c["label"], "est": c["predicted_km"], "act": c["trip_km"], "where": "toronto",
       "note": f"{c['window_km']:.0f} km road; the 407's trips would give {c['rule_407_km']:.1f} km"}
      for c in RT["cases"].values()],
     "Grade C's pooled miss only: two cases set against each other. Road trips take the stress test's range (see the text)")
# The error used for the roads' trips (TRIP_S: sigma below and above the estimate, per road). What the data give:
# the two cases miss each other by the test's sigma, and the DVP's own trip has a range from its counts (ramps.py:
# p10-p90, mostly above the estimate). Neither case is one of the report's corridors today (the 401's is 1992 morning
# traffic one way; the Gardiner has none), and nothing measures that gap, so the range is not allowed to be narrower
# than the report's own stress test, read as an 80% range: 25% shorter, to what the 407 ETR's trips would give
# (model.py TRIP_STRESS, d.sens.trip_stress_km). On both roads the stress test's ends are the wider and set the range.
_loo = TESTS[-1]["sigma"]
_dvp_lo = max(0.0, math.log(RAMPS["trip_km"] / RAMPS["p10"])) / Z80
_dvp_hi = max(0.0, math.log(RAMPS["p90"] / RAMPS["trip_km"])) / Z80
TRIP_DATA_S = (math.hypot(_loo, _dvp_lo), math.hypot(_loo, _dvp_hi))
TRIP_S = {}
for _k in ("h401", "gdvp"):
    _lo, _hi = d["sens"]["trip_stress_km"][_k]
    TRIP_S[_k] = (max(TRIP_DATA_S[0], math.log(d[_k]["trip_km"] / _lo) / Z80),
                  max(TRIP_DATA_S[1], math.log(_hi / d[_k]["trip_km"]) / Z80))

# T4t (B): road travel times. Our 2016 speeds (City Bluetooth, inbound in the a.m., outbound in the p.m.) against
# Geotab's Jan-Mar 2024 times for the Gardiner, Hwy 427 to Cherry St (16.5 km), before the 2024 construction.
GT = {"am": 23.0, "pm": 25.0, "midday": 11.0}
gseg = d["time"]["gdvp_seg_speeds"]["Gardiner"]
test("road_time", "B", "Road travel times",
     "City Bluetooth medians for 2016, by period (a.m. 6–9 inbound, p.m. 3–7 outbound, midday both ways)",
     [{"label": f"Gardiner, Hwy 427 → Cherry St, {per}", "est": 16.5 / gseg[per] * 60, "act": t, "where": "toronto",
       "note": f"Geotab 2024: {t:.0f} min"} for per, t in GT.items()],
     "Road travel times (time tiles)")

# ====================================================================== roads
# T5 (C): car occupancy. The model uses the last count's rate for the usage year: 2016's (1.15) to 2019, 2022's
# (1.085) since (model.py ROAD_USAGE). Testing either rate against the count it came from would be circular, so the
# test is out of sample: each of 2016's rates on expressways, by period and direction, held until the next count (2022)
# and set against it. GTHA Cordon Count 2001-2022 (dmg-cordon-2022-trends), Table 10, expressways. Six years with the
# pandemic in them is a harder case than the two or three years the model holds a count for.
PPV = [("a.m. (6–10), peak direction", 1.12, 1.07), ("midday (10–15), peak direction", 1.17, 1.09),
       ("p.m. (15–19), peak direction", 1.17, 1.10), ("a.m. (6–10), counter-peak", 1.14, 1.07),
       ("midday (10–15), counter-peak", 1.18, 1.08), ("p.m. (15–19), counter-peak", 1.16, 1.08)]
OCC = d["h401"]["occupancy"]
test("occupancy", "C", "People per car on GTHA expressways",
     f"The last count's people per car, held until the next count (the model's {f'{OCC:.3f}'.rstrip('0')} for {UY['year']} is the "
     f"{2016 if UY['year'] < 2022 else 2022} count's)",
     [{"label": f"GTHA expressways, {lab}: 2016's count held to 2022", "est": a, "act": b, "where": "toronto",
       "note": f"counted {a:.2f} in 2016, {b:.2f} in 2022"} for lab, a, b in PPV],
     "All road per-rider-year figures")

# ---------------------------------------------------------------------- MTO's traffic file
# sources/road-volumes/mto-traffic-volumes-1988-2024.csv: a figure per section and year, with how it was made ("Count
# Code"; metadata in mto-traffic-volume-metadata-2021-07.pdf): 4 = a real count that year, 8 = a permanent counter;
# 1 = "trended, no real count", 2 = a trended figure revised later, 3 = corridor trending, 6 = a count rejected and
# trended instead. Read once here for three things: the test of trended figures (T16), MTO's truck share on the
# report's 401 sections (T6) and MTO's own figure for the usage year on them (the roads' traffic since 2016, below).
MTO_CSV = "sources/road-volumes/mto-traffic-volumes-1988-2024.csv"
GTA_FWY = {"400": "Hwy 400", "401": "Hwy 401", "403": "Hwy 403", "404": "Hwy 404", "409": "Hwy 409", "410": "Hwy 410",
           "427": "Hwy 427", "1": "QEW"}
REAL, TRENDED = ("4", "8"), ("1", "2", "3", "6")
# the report's 401 corridor, Dixon Rd ... Kennedy Rd (as model.py H401_SECTIONS; checked against its average below)
H401_SECTIONS = ("47667", "47663", "47661", "47660", "47656", "47654", "47652", "47650", "47647", "47643", "47642",
                 "47640", "47635", "47633", "47631", "47629")
def _num(x):
    try:
        return float(x.replace(",", ""))
    except ValueError:
        return None
mto = {}  # (highway, section) -> {year: {aadt, code, name, km, truck}}
for r in csv.DictReader(open(MTO_CSV, encoding="latin-1")):
    hw = r["Hwy No"].strip()
    if r["Hwy. Type"].strip() != "FWY" or r["Region"].strip() != "CENTRAL" or hw not in GTA_FWY or _num(r["AADT"]) is None:
        continue
    mto.setdefault((hw, r["LHRS"], r["Offset"]), {})[int(r["Year"])] = {
        "aadt": _num(r["AADT"]), "code": r["Count Code"].strip(), "name": r["Description"].strip(),
        "km": _num(r["Length"]), "truck": _num(r["Truck %"])}
h401_secs = {k[1]: s for k, s in mto.items() if k[0] == "401" and k[1] in H401_SECTIONS}
assert len(h401_secs) == len(H401_SECTIONS)
def h401_avg(year, f="aadt"):
    """The 16 sections' figure for a year, weighted by length (truck share: by vehicle-km)."""
    w = [(s[year]["km"] * (s[year]["aadt"] if f == "truck" else 1), s[year][f]) for s in h401_secs.values()]
    return sum(a * b for a, b in w) / sum(a for a, _ in w)
assert abs(h401_avg(2016) / d["h401"].get("aadt", {}).get("used", h401_avg(2016)) - 1) < 1e-3, "the 401's sections no longer match model.py's"
H401_NEVER_COUNTED = sum(1 for s in h401_secs.values() if not any(v["code"] in REAL for v in s.values()))

# T6 (C): truck share 8%. MTO's own figure for the corridor's sections is 8% or 10% on each section, a value carried
# in its tables and not counted that year, so, like MTO's summer-day values in the weekday test below, it is not a
# measurement: it is shown but not used in the miss.
test("trucks", "C", "Truck share of traffic", "8% of vehicles are medium or heavy trucks",
     [{"label": "401, Hwy 427 to Kennedy Rd: MTO's own estimate for its sections, 2016", "est": 0.08,
       "act": h401_avg(2016, "truck") / 100, "where": "toronto", "used": False,
       "note": f"{h401_avg(2016, 'truck'):.1f}% (8% or 10% on each section). Not used: not counted that year"},
      {"label": "Toronto–Peel screenline 2022 (all roads crossing it: 401, 427, 409, QEW and arterials)", "est": 0.08,
       "act": (28049 + 23111) / (315345 + 354947), "where": "toronto", "note": "13-hour count, both directions"},
      {"label": "Toronto–Peel screenline 2016", "est": 0.08, "act": (35113 + 28999) / (425339 + 378448), "where": "toronto",
       "note": "13-hour count, both directions"},
      {"label": "401 at its busiest point (MTO: up to 40,000 trucks/day)", "est": 0.08, "act": 40000 / 430000, "where": "toronto",
       "note": "≈430,000 vehicles/day there"},
      {"label": "US urban Interstates 2024 (FHWA VM-1)", "est": 0.08, "act": (21600 + 49968) / 582579, "where": "other",
       "note": "single-unit + combination trucks"}],
     "Road cost shared by cars; car trips")

# T7 (C): weekday-to-annual-average factor 0.90 (the Gardiner-DVP's traffic, and both roads' weekday trips). Cases: the
# 407 ETR (its 2023 figures give the same 0.87 and are not a second case), and the Gardiner's own week of counts, 20-26
# April 2001, at Islington Ave: the two counts that cover all seven days, the whole week's average day against its
# weekdays' (sources/road-volumes/toronto-svc-gardiner-mainline-2001-15min.csv). One week has no holidays or summer in
# it. MTO's file also has a summer weekday and a summer day for the 401's sections, but they are pattern-table values,
# not measurements (the 16 sections give summer day / summer weekday of 1.03 in 2016 and 1.00 in 2024), so they are
# not used.
_gw = {}
for r in csv.DictReader(open("sources/road-volumes/toronto-svc-gardiner-mainline-2001-15min.csv")):
    c = _gw.setdefault(r["count_id"], {"name": r["location_name"], "dir": r["direction"], "days": {}})
    day = c["days"].setdefault(r["time_start"][:10], [0, 0.0])
    day[0] += 1
    day[1] += float(r["volume_15min"])
gardiner_week = []
for cid, c in sorted(_gw.items()):
    full = {dd: v for dd, (n_, v) in c["days"].items() if n_ == 96}
    wd = [v for dd, v in full.items() if datetime.date.fromisoformat(dd).weekday() < 5]
    if len(full) == 7 and len(wd) == 5:
        gardiner_week.append({"count": cid, "name": c["name"], "dir": c["dir"], "weekday": sum(wd) / 5,
                              "week": sum(full.values()) / 7})
test("weekday", "C", "Weekday to annual-average traffic", "Average day = 0.90 × average weekday",
     [{"label": "407 ETR 2024", "est": 0.90, "act": 114.681e6 / (361270 * 366), "where": "toronto",
       "note": "114.7 M trips; 361,270 per workday. 2023 gives the same"}]
     + [{"label": f"Gardiner at Islington Ave, {'eastbound' if g_['dir'] == 'EB' else 'westbound'}"
                  f"{' collectors' if 'Collectors' in g_['name'] else ''}, one week of April 2001", "est": 0.90,
         "act": g_["week"] / g_["weekday"], "where": "toronto",
         "note": f"{g_['weekday']:,.0f} a weekday; {g_['week']:,.0f} a day over the whole week"} for g_ in gardiner_week],
     "Gardiner–DVP traffic; both roads' weekday trips")

# T8 (C): fuel use 9 L/100 km (cars), 35 L/100 km (trucks): on-road fleet averages
L100 = lambda mpg: 235.215 / mpg
test("fuel", "C", "On-road fuel use", "Cars 9 L/100 km; trucks 35 L/100 km",
     [{"label": "US light-duty fleet 2024 (FHWA VM-1)", "est": 9.0, "act": L100(23.4), "where": "other", "note": f"{L100(23.4):.1f} L/100 km"},
      {"label": "US short-wheelbase cars & SUVs 2024", "est": 9.0, "act": L100(25.6), "where": "other", "note": f"{L100(25.6):.1f} L/100 km"},
      {"label": "Canadian light vehicles 2009 (NRCan vehicle survey)", "est": 9.0, "act": 10.65, "where": "canada", "note": "10.6–10.7 L/100 km"},
      {"label": "US combination trucks 2024", "est": 35.0, "act": L100(7.1), "where": "other", "note": f"{L100(7.1):.1f} L/100 km"},
      {"label": "US single-unit trucks 2024", "est": 35.0, "act": L100(8.1), "where": "other", "note": f"{L100(8.1):.1f} L/100 km"}],
     "Fuel taxes, CO2 and the fuel a driver buys")

# T9 (C): road O&M = lane-km x MTO provincial average ($15.6k/lane-km) x 2 for urban roads
mto_om = 635e6 / 40662 * F  # 2024-25 $ -> report dollars
EUR05 = 2.16 * F  # 2005 EUR -> 2024 CAD (as in model.py), then to report dollars
# The City's $12 M is for the whole Gardiner, as model.py takes it: 13.5 km of 6 lanes, the 4.5 km of 10 lanes west of
# the Humber, and its share of the corridor's ramps
gard_lane_km = 13.5 * 6 + 4.5 * 10 + 35 * 18 / 33
dvp_lane_km = 15.0 * 6
test("om_rule", "C", "Road upkeep (O&M) per lane-km",
     f"Lane-km × MTO's provincewide average (${mto_om / 1e3:.1f}k) × 2 for urban roads (× 1 for inter-urban networks)",
     [{"label": "Gardiner (City of Toronto, 2011: $12 M/yr)", "est": gard_lane_km * mto_om * 2, "act": 12e6 * to24(2011),
       "where": "toronto", "note": "partly elevated; the whole road, Hwy 427 to the DVP"},
      {"label": "DVP (City of Toronto, 2015: ≈$0.4 M/yr)", "est": dvp_lane_km * mto_om * 2, "act": 0.4e6 * to24(2015),
       "where": "toronto", "note": "probably excludes winter work"},
      {"label": "German federal motorways (2005)", "est": mto_om, "act": 39383 / 4.5 * EUR05, "where": "other",
       "note": "federal spending only"},
      {"label": "Austrian motorways, ASFINAG (2006)", "est": mto_om, "act": 108406 / 4.5 * EUR05, "where": "other", "note": "routine maintenance and operation"},
      {"label": "Swiss national roads (2005)", "est": mto_om, "act": (78867 + 99053) / 4.5 * EUR05, "where": "other",
       "note": "includes management and finance"}],
     "401 O&M; the DVP part of Gardiner–DVP O&M")

# T10 (B): pricing a train fleet from another order. The model prices Line 1's 456 Toronto Rocket cars at the per-car
# cost of Line 2's current order, the whole project's cost (model.py). The test applies that rule to the fleet it is
# used on, where its cost is known: Line 2's price per car against what the Toronto Rocket cars cost, in today's
# dollars. (1) The 2010 funding announcement for 78 of them, also a whole project's cost (canada.ca H114/10,
# sources/text/NOTES-web-verified.txt). (2) Per metre of train: the Line 2 procurement at about C$300,000 against
# about C$200,000 (2023 $) for the Toronto Rocket orders, from a reader's tally of Canadian orders in the comments of
# levy-rolling-stock-2024 (a weak source, kept because it compares contract with contract). The Bombardier contract
# values the test used before ($473 M and $378 M) are in no saved source and left the TTC's own costs out, so they are
# not used. Trains have become dearer in real terms, so the rule is "too high" as a guess at what Line 1's fleet cost,
# though it may be right about what replacing it would cost today, which no order yet shows.
l2_per_car = d["trains_per_car_M"] * M  # report dollars
tr_announce = 236.7e6 / 78 * to24(2010)
test("fleet", "B", "Pricing a fleet from another order",
     f"Line 2's current order, ${l2_per_car / M:.1f} M a car ({DOLLAR_YEAR} $), applied to Line 1's Toronto Rocket cars",
     [{"label": "Toronto Rocket, 2010 funding announcement (78 cars, whole project)", "est": l2_per_car, "act": tr_announce,
       "where": "toronto", "note": f"${tr_announce / M:.1f} M a car in {DOLLAR_YEAR} $"},
      {"label": "Toronto Rocket orders, per metre of train (a reader's tally of Canadian orders, 2023 $)", "est": 300e3,
       "act": 200e3, "where": "toronto", "note": "≈$300,000 against ≈$200,000 a metre; from a comment under a blog post"}],
     "Line 1's trains (Line 2's current order, per car)")

# T11 (D): 1950s-60s Toronto expressway construction costs, leave-one-out
hist = [("Gardiner, Humber–Don (1965, mostly elevated)", 103e6 * cto(1965), 13.5 * 6),
        ("Don Valley Parkway (1966)", 40e6 * cto(1966), 15.0 * 6),
        ("401 Toronto Bypass (1956)", 17e6 * cto(1956), 37 * 4)]
cases = []
for j, (lab, cost, lk) in enumerate(hist):
    others = [c / l for k, (_, c, l) in enumerate(hist) if k != j]
    pred = math.exp(sum(math.log(x) for x in others) / len(others)) * lk
    cases.append({"label": lab, "est": pred, "act": cost, "where": "toronto",
                  "note": f"actual ${cost / lk / M:.1f} M per lane-km ({DOLLAR_YEAR} $)"})
test("hist_road", "D", "Old road cost from other roads",
     "Predict each road's cost from the other two roads' average cost per lane-km (leave-one-out)",
     cases, "The Gardiner west of the Humber, priced at the DVP's cost per lane-km (the 401's 1960s widening was priced "
            "this way until its reported costs were found)")
GARDINER_VS_BYPASS = hist[0][1] / hist[0][2] / (hist[2][1] / hist[2][2])  # cost per lane-km, Gardiner / 1956 bypass

# T12 (D): road replacement cost per lane-km vs. built or contracted projects (report dollars)
PPP = 1.22
road_ours = d["optimal"]["bench"]["road_per_lane_km"]["h401_repl"]
road_cmp = [
    ("Hwy 427 extension, Vaughan (2017 contract)", 616e6 * cto(2017) / (4.5 * 8 + 2.1 * 6 + 1.5 * 2 + 2.5 * 4), "toronto",
     "new lanes; contract includes 30 years of maintenance", True),
    ("Hwy 401 widening, Mississauga–Milton (2018 contract)", 639.8e6 * cto(2018) / (18 * 5), "toronto", "per added lane-km", True),
    ("US urban freeway, normal cost (FHWA)", d["optimal"]["bench"]["road_per_lane_km"]["fhwa_urban_normal"], "other", "added lane", True),
    ("US urban freeway, high cost (FHWA)", d["optimal"]["bench"]["road_per_lane_km"]["fhwa_urban_high"], "other", "added lane", True),
    # The City's $2.6 B (2015) is its plan to rehabilitate the whole F.G. Gardiner, Hwy 427 to the DVP, with the
    # rebuilt east end (toronto-83671-road-pricing-2015; toronto-about-gardiner), so it is spread over the whole
    # road's lane-km (as gard_lane_km above), not the 7 km of elevated deck alone. A rehabilitation is less than a
    # rebuild, so this case is a floor for an elevated road, not a like-for-like answer: shown, but not used in the miss.
    ("Gardiner rehabilitation, whole road (City, 2015 estimate)", 2.6e9 * cto(2015) / gard_lane_km, "toronto",
     "a rehabilitation of 18 km, 7 km of it elevated. Not used: a rehabilitation costs less than a rebuild", False),
]
test("repl_road", "D", "Road rebuild cost per lane-km", f"${road_ours / M:.1f} M per lane-km all-in (our 401 replacement cost)",
     [{"label": n, "est": road_ours, "act": v, "where": w, "used": u_, "note": f"${v / M:.1f} M per lane-km. {nt}"}
      for n, v, w, nt, u_ in road_cmp],
     "401 and Gardiner–DVP replacement cost")

# T13 (C): subway replacement cost per km vs. Canadian projects (report dollars per km).
# The Ontario Line is left out of this test and the next. Its current figure ($34 B, 2026) is the cost "to build and
# operate": it includes financing and 30 years of operation and maintenance, while the 2019 figure ($10.9 B) "did not
# include the cost of financing the line, or long-term operation and maintenance costs" (wiki-ontario-line). The
# saved sources give no current construction-only figure for the whole line (only three of its contracts' values), so
# neither a like-for-like cost per km nor a like-for-like growth can be made from them.
sub_ours = 1.15e9 * F  # model.py's $1.15 B/km (2024 $)
sub_cmp = [
    ("Toronto–York Spadina extension (built, 2017)", 3.2e9 * cto(2017) / 8.6, "toronto"),
    ("Sheppard subway (built, 2002)", 0.98e9 * cto(2002) / 5.5, "toronto"),
    ("Vancouver Broadway subway (2018 budget)", 2.83e9 * cto(2018) / 5.7, "canada"),
    ("Yonge North extension (2021 estimate, 8 km)", 5.6e9 * cto(2021) / 8.0, "toronto"),
    ("Scarborough extension (2025 estimate)", 10.2e9 * cto(2025) / 7.8, "toronto"),
]
test("repl_sub", "C", "Subway rebuild cost per km", f"${sub_ours / 1e9:.2f} B per km (our Line 1 and Line 2 replacement cost)",
     [{"label": n, "est": sub_ours, "act": v, "where": w, "note": f"${v / 1e9:.2f} B per km"} for n, v, w in sub_cmp],
     "Line 1 and Line 2 replacement cost")

# T14 (C/D, forecasting, not pooled): how far early estimates of Toronto projects sat below the later figure for the
# same scope (real terms). Yonge North: the fully underground 7.4 km line, $5.6 B when first priced (2017), $9.3 B by
# 2021, before it was cut back (wiki-yonge-north).
grow = [
    ("Toronto–York Spadina: 2006 estimate → 2016 final", 2.09e9 * cto(2006), 3.2e9 * cto(2016)),
    ("Scarborough extension: 2019 → 2025 estimate", 5.5e9 * cto(2019), 10.2e9 * cto(2025)),
    ("Yonge North, as first designed: 2017 → 2021 estimate", 5.6e9 * cto(2017), 9.3e9 * cto(2021)),
]
test("overrun", "C", "Early estimates vs. later figures", "Use the project's early published estimate",
     [{"label": n, "est": a, "act": b, "where": "toronto", "note": f"+{b / a - 1:.0%} in real terms"} for n, a, b in grow],
     "Nothing: a comparison. Replacement costs built from current estimates may rise",
     "World sample (Flyvbjerg et al., 258 projects): rail +44.7% (sd 38.4), roads +20.4% (sd 29.9), bridges and tunnels +33.8% (sd 62.4)",
     pooled=False)
FLYV = {"rail": (44.7, 38.4, 58), "bridges_tunnels": (33.8, 62.4, 33), "roads": (20.4, 29.9, 167)}

# T15 (A): published capital plans vs. what is spent. TTC capital budgets: 2023, Table 9 (ttc-2024-budget-capital-plan:
# the year-end projection at period 9), infrastructure and vehicles (their total is not a third case); 2024, the
# year-end result (ttc-2024-yearend-254429: $1.271 B spent, 94.8% of the base capital budget).
test("budget", "A", "Published budgets vs. spending", "Take the published budget as the cost",
     [{"label": "TTC base capital 2023 (infrastructure)", "est": 871.1, "act": 783.2, "where": "toronto", "note": "90% spent"},
      {"label": "TTC base capital 2023 (vehicles)", "est": 490.9, "act": 419.6, "where": "toronto", "note": "85% spent"},
      {"label": "TTC base capital 2024 (all)", "est": 1271.0 / 0.948, "act": 1271.0, "where": "toronto", "note": "95% spent"}],
     "Line 2 trains; Line 1 signalling; other published costs",
     "Underspending is mostly delay, so it moves costs later more than it lowers them")

# T16 (A): MTO's carried-forward ("trended") traffic figures against its next real count. The model's 401 traffic is
# MTO's 2016 figure on 16 sections, none of them counted that year: the last real counts there are six to eight years
# older, and five sections have no real count in the file (1988-2024) at all. Cases: every freeway section of Hwy 400,
# 401, 403, 404, 409, 410, 427 and the QEW in MTO's Central Region with at least 100,000 vehicles a day (the corridor's
# sections carry 275,000-417,000) where a real count followed a figure that was five to nine years on from the last
# real count: the figure for the year before the count, against the count (one year's growth, about 1%, is left in).
# Counts taken in 2020-2022 are left out: the pandemic's drop is not a trending error, and the roads' traffic since
# 2016 has its own range (below). By age of the figure, the miss does not grow (MTO_TREND["by_age"]).
MIN_AADT = 100e3
trend_all = []
for (hw, lhrs, off), s in mto.items():
    reals = sorted(y for y, v in s.items() if v["code"] in REAL)
    for y0, y1 in zip(reals, reals[1:]):
        if y1 - 1 > y0 and y1 - 1 in s and s[y1 - 1]["code"] in TRENDED and s[y1]["aadt"] >= MIN_AADT:
            trend_all.append({"hw": hw, "lhrs": lhrs, "name": s[y1]["name"], "y0": y0, "y1": y1, "age": y1 - 1 - y0,
                              "est": s[y1 - 1]["aadt"], "act": s[y1]["aadt"], "pandemic": 2020 <= y1 <= 2022})
trend_all.sort(key=lambda c: (c["hw"] != "401", c["hw"], c["lhrs"], c["y1"]))
def _trend_sigma(lo, hi, pandemic=False):
    rs = [c["est"] / c["act"] for c in trend_all if lo <= c["age"] <= hi and (pandemic or not c["pandemic"])]
    return {"age": [lo, hi], "n": len(rs), "sigma": sigma(rs), "bias": bias(rs)}
AGE = (5, 9)
test("mto_trend", "A", "MTO's carried-forward traffic figures",
     "MTO's figure for a section, carried forward five to nine years from its last real count, against the next real "
     "count (busy freeway sections around Toronto)",
     [{"label": f"{GTA_FWY[c['hw']]}, {re.sub(r'(?<=[0-9])Th', 'th', c['name'].split(' IC')[0].title())}: {c['y1'] - 1} figure, {c['y1']} count",
       "est": c["est"], "act": c["act"], "where": "toronto",
       "note": f"{c['act']:,.0f} counted; last counted {c['y0']}"}
      for c in trend_all if AGE[0] <= c["age"] <= AGE[1] and not c["pandemic"]],
     "The 401's traffic (MTO's 2016 figures, not counted that year)")
MTO_TREND = {"by_age": [_trend_sigma(1, 2), _trend_sigma(3, 4), _trend_sigma(*AGE)],
             "with_2020_22": _trend_sigma(*AGE, pandemic=True), "min_aadt": MIN_AADT,
             "h401_sections": len(H401_SECTIONS), "h401_never_counted": H401_NEVER_COUNTED}

# T17 (A): the Gardiner-DVP's yearly cost, from the City's ten-year capital plan and its upkeep figures, against what
# the Province has paid, or agreed to pay, the City for the two roads' "operation and capital" since it took on their
# cost (toronto-288630-gardiner-dvp-transfer-2026: $204.4 M for 2024 and $154.3 M for 2025; up to $353.08 M for
# 2026-2027; toronto-news-gardiner-dvp-transfer: and $73 M to speed up the Gardiner's repairs). Each period in its own
# years' dollars. The payments may not cover every dollar the City spends. The first case counts the $73 M with what
# was paid for 2024 and 2025; without it the model's figure is above the payments, not just below them
# (GDVP_PAID_EX_ACCEL, for the report's text). 2026-27's figure is a ceiling ("up to"), not a payment: what is paid can
# only be less, so that case's ratio is the least the model can be above it, and its miss the least it can be. It is
# kept in the test, since leaving it out would only make the rule look better than is known.
G_YEAR = (d["gdvp"]["annual_M"]["rehab"] + d["gdvp"]["annual_M"]["om"]) * M  # renewal + upkeep a year, report dollars
test("gdvp_plan", "A", "Gardiner–DVP yearly cost vs. provincial funding",
     "A tenth of the City's ten-year capital plan for the two roads, plus their upkeep, each year",
     [{"label": "2024 and 2025 (paid, with the $73 M to speed up repairs)", "est": G_YEAR / to24(2024) + G_YEAR / to24(2025),
       "act": (204.4 + 154.3 + 73.0) * M, "where": "toronto",
       "note": "$431.7 M paid over the two years, $73 M of it to speed up the Gardiner's repairs"},
      {"label": "2026 and 2027 (a ceiling: the most the Province has agreed to pay)", "est": 2 * G_YEAR, "act": 353.08 * M,
       "where": "toronto", "note": "up to $353.1 M over the two years; not yet paid, so the ratio is at least this"}],
     "Gardiner–DVP renewal (with a wider low side: see the text)")
T_PLAN = TESTS[-1]
GDVP_PAID_EX_ACCEL = (G_YEAR / to24(2024) + G_YEAR / to24(2025)) / ((204.4 + 154.3) * M)  # model / paid, without the $73 M
# The error used for the Gardiner-DVP's renewal (PLAN_S: sigma below and above): the test's, but never narrower than
# the report's own stress test of it read as an 80% range (model.py: renewal could settle about 40% lower after the
# Gardiner rebuild, or run 20% higher), side by side.
_g = d["gdvp"]
PLAN_S = (max(T_PLAN["sigma"], -math.log(1 + _g["sens"]["renewal_lo"] / _g["ry"]["rehab"]) / Z80),
          max(T_PLAN["sigma"], math.log(1 + _g["sens"]["renewal_hi"] / _g["ry"]["rehab"]) / Z80))

T = {t["key"]: t for t in TESTS}

# ---------------------------------------------------------------- pooled error by grade
# An input with no test of its own takes its grade's pooled error: the root-mean-square of the sigmas of the grade's
# tests, each test weighted equally (not each case), as in the committed version of this script. Every test counts,
# the comparisons too (US subways' energy, the subway trip estimates, the two measured road trips); only the
# forecasting comparison (pooled=False: early estimates against later ones) is left out, as it always was. A large
# miss counts for more than a small one, so one poor rule can set a grade's error: grade C's is mostly road upkeep
# per lane-km (pool_c_ex_om: the grade without it, for the report's note).
# Few tests stand behind some grades (pool_tests): D has two, both of road building costs.
POOL, POOL_TESTS = {}, {}
for gr in "ABCD":
    ts = [t for t in TESTS if t["grade"] == gr and t["pooled"]]
    ss = [t["sigma"] for t in ts]
    POOL[gr] = math.sqrt(sum(s * s for s in ss) / len(ss)) if ss else None
    POOL_TESTS[gr] = {"tests": len(ts), "cases": sum(t["n"] for t in ts), "keys": [t["key"] for t in ts]}
POOL["A"] = max(POOL["A"], 0.10)  # floor: CPI conversion and scope differences
_c = [t["sigma"] for t in TESTS if t["grade"] == "C" and t["pooled"] and t["key"] != "om_rule"]
POOL_C_EX_OM = math.sqrt(sum(x * x for x in _c) / len(_c))  # (grade C without its largest test; not used)

xcheck = {"trip_407": RT["trip_407"], "h401_window": RT["rule_407_km"]["h401"], "gdvp_window": RT["rule_407_km"]["gdvp"],
          "fitted_mean": RT["mean_km"]}

# ---------------------------------------------------------------- the errors each input is drawn with
# Each uncertain input gets a log-normal error with the sigma of its own back-test where one exists, otherwise its
# grade's pooled sigma. Centred on our estimate (no bias correction). A few inputs have a range that is wider on one
# side than the other (a pair of sigmas: below, above); they are drawn from a two-sided log-normal with its median at
# the estimate (tp()).
S = {
    "A": POOL["A"], "B": POOL["B"], "C": POOL["C"], "D": POOL["D"],
    "mode_share": T["mode_share"]["sigma"], "fleet": T["fleet"]["sigma"], "fare_split": T["fare_split"]["sigma"],
    "repl_sub": T["repl_sub"]["sigma"], "repl_road": T["repl_road"]["sigma"],
    "om_rule": T["om_rule"]["sigma"], "occupancy": T["occupancy"]["sigma"], "trucks": T["trucks"]["sigma"],
    "weekday": T["weekday"]["sigma"], "trip_len": T["trip_len"]["sigma"], "hist_road": T["hist_road"]["sigma"],
    "trip_len_road": max(TRIP_S["h401"][1], TRIP_S["gdvp"][1]),  # (the larger upper side; the pairs are in ranges.trip_road)
    "road_time": T["road_time"]["sigma"], "kwh": T["kwh"]["sigma"], "kwh_city": KWH_SIGMA,
    "fuel": T["fuel"]["sigma"], "mto_trend": T["mto_trend"]["sigma"], "gdvp_plan": T["gdvp_plan"]["sigma"],
}
# what each line item uses (key into S, or into RANGES for a two-sided one)
USE = {
    "l1": {"amort_hist": "A", "amort_repl": "repl_sub", "trains": "A x fleet", "atc": "A",
           "other_sogr": "ranges.subway_renewal x ranges.line_share", "opex": "mode_share x ranges.line_share", "boardings": None,
           "fares": "A x fare_split"},
    "l2": {"amort_hist": "B", "amort_repl": "repl_sub", "trains": "A", "atc": "C",
           "other_sogr": "ranges.subway_renewal x ranges.line_share", "opex": "mode_share x ranges.line_share", "boardings": None,
           "fares": "A x fare_split"},
    "h401": {"amort_hist": "ranges.h401_construction", "amort_repl": "repl_road", "rehab": "ranges.h401_rehab", "om": "om_rule",
             "trip": "ranges.trip_road", "occ": "occupancy", "trucks": "trucks", "vkm": "mto_trend x ranges.since_2016"},
    "gdvp": {"amort_hist": "B", "amort_hist_ends": "hist_road", "amort_repl": "repl_road", "rehab": "ranges.gdvp_plan",
             "om_gardiner": "ranges.gardiner_upkeep", "om_dvp": "om_rule", "trip": "ranges.trip_road", "occ": "occupancy", "trucks": "trucks",
             "vkm": "ranges.gdvp_volume x weekday x ranges.since_2016"},
}
# The lines' shares of the subway's operating cost (model.py opex_share) have no test: no line's cost is published.
# The keys that could split it give shares that differ from those used by up to this much (route length, with Line
# 4's 5.5 km in the total; boardings), and that spread is the error used. An assumption, not a tested error.
_route = sum(d[k]["length_km"] for k in ("l1", "l2")) + 5.5
LINE_KEYS = {k: {"used": d[k]["opex_share"], "route_km": d[k]["length_km"] / _route, "boardings": d[k]["share_of_subway"]}
             for k in ("l1", "l2")}
LINE_SHARE_SIGMA = max(abs(math.log(v[q] / v["used"])) for v in LINE_KEYS.values() for q in ("route_km", "boardings"))
BOARD_SIGMA = 0.05  # ASSUMPTION: weekday line counts are published; the weekday-to-annual step is not tested

# The roads' traffic since 2016 (SINCE_S). The model takes 2016's traffic times the usage year's factor (model.py
# ROAD_USAGE: 1 to 2019; 0.905 from 2022, from GTA-wide counts of traffic crossing lines around the region in 2022,
# held since). MTO's own figure for the usage year on the 401's 16 sections points the other way (2024: 5% above 2016;
# carried forward, not counted). The truth is taken to lie between the two: the upper side of the range reaches MTO's
# figure at its 90th percentile; the lower side is small (ASSUMPTION: 2%, about the difference between the count's two
# directions, as nothing suggests traffic has fallen since 2022). One draw for both roads.
_y = max(y for y in next(iter(h401_secs.values())) if y <= UY["year"])
MTO_VS_2016 = h401_avg(_y) / h401_avg(2016)
SINCE_S = (0.02 if UY["road_vkm_factor"] != 1 else 0.0, max(0.0, math.log(MTO_VS_2016 / UY["road_vkm_factor"])) / Z80)

# The Gardiner's and the DVP's weekday traffic (GDVP_VOL_S). The Gardiner's is the City's "approximately 140,000" for
# the whole road (toronto-about-gardiner). The City's own counts at two points are both higher (toronto-83671-road-
# pricing-2015: 228,000 east of Hwy 427, on the 4.5 km of ten lanes; 164,000 west of Spadina Ave, on the 13.5 km of six
# lanes, though its east end carries less): weighted by length they give 180,000, taken as the 90th percentile. Below:
# the variation of a City count (ramps.py COUNT_SIGMA). The DVP's is measured from its ramps around a main-line volume
# whose range is ramps.py's (MAINLINE: central, low, high), read as an 80% range.
GARDINER_POINTS = (4.5 * 228e3 + 13.5 * 164e3) / 18.0
_gw_ = d["gdvp"]["weekday"]
_ml = RAMPS["mainline"]
GDVP_VOL_S = {"gardiner": (RAMPS["count_sigma"], math.log(GARDINER_POINTS / _gw_["gardiner"]) / Z80),
              "dvp": (math.log(_ml[0] / _ml[1]) / Z80, math.log(_ml[2] / _ml[0]) / Z80)}
GARDINER_VKM_SHARE = _gw_["gardiner"] * 18.0 / (_gw_["gardiner"] * 18.0 + _gw_["dvp"] * 15.0)

# A car's maintenance (MAINT_S). model.py takes AAA's US figure for a car's first five years (car.maintenance_per_km).
# Below: the lowest of the figures that Ontario households' own spending on maintenance, repairs, tires and parts
# gives in Statistics Canada's three household spending surveys (car_maintenance.py: the 2019 survey's), as the 10th
# percentile. CAA's Ontario figure for the same cars when new (car.maintenance_caa_per_km), the low end before, is
# routine maintenance alone and lies below every one of those figures, so it is no longer in the range. Above: cars
# older than five years cost more to keep running, and AAA's dearest category (medium sedan, 11.91 US cents a mile)
# is 9% above the two used; ASSUMPTION: 20% above at the 90th percentile.
CAR = d["car"]
MAINT_LOW = read_output("car_maintenance")["survey"]["with_parts_per_km_range"][0]  # report dollars per km, as CAR's
assert CAR["maintenance_caa_per_km"] < MAINT_LOW < CAR["maintenance_per_km"]
MAINT_TOP = 1.20
MAINT_S = (math.log(CAR["maintenance_per_km"] / MAINT_LOW) / Z80, math.log(MAINT_TOP) / Z80)

# Each subway line's average trip (SUB_TRIP_S): subway_trips.py's own range (low, central, high: the lowest and the
# highest of the other ways the trip could be estimated from the same counts), read as an 80% range. Without one, the
# trip comparison's sigma.
def _sub_trip(k):
    r = ST[k].get("trip_km_range")
    if not r:
        return (S["trip_len"], S["trip_len"])
    return (math.log(r[1] / r[0]) / Z80, math.log(r[2] / r[1]) / Z80)
SUB_TRIP_S = {k: _sub_trip(k) for k in ("l1", "l2")}

# The report's stress test (model.py sens) moves a few inputs across what it calls their plausible range. Where that
# range, read as an 80% range, is wider than the input's tested or pooled error, the simulation uses it, side by side
# (as for the roads' trips and the Gardiner-DVP's renewal above), so that no simulated 80% range is narrower than the
# stress test of the same input: the subway's renewal other than trains and signalling (model.py: -25% / +22%), the
# split of the subway's costs between the lines (each line's share 4 points lower or higher), the 401's
# rehabilitation (its rehabilitation and upkeep together: $53-130 M), the 401's construction (from its two ends at
# half their estimate to the $2.0 B once assumed for the widening) and the Gardiner's upkeep (-40% / +60%). The
# other stressed inputs (the subway's share of operating cost, each road's rebuild cost) are far wider from their
# tests. STRESS_CHECK, after the simulation, sets every stressed input's simulated 80% range beside its stress range.
def stress_s(base, lo_frac, hi_frac):
    """(sigma below, above): base, or the stress test's fractions of the central value as an 80% range if wider."""
    return (max(base, -math.log(lo_frac) / Z80), max(base, math.log(hi_frac) / Z80))
def frac(key, lo, hi, of):
    """The stress test's low and high for a corridor's input, as fractions of its central value: d[key].sens[lo],
    [hi] ($ per rider-year below and above) over the central d[key].ry[of] (of: one part, or several added)."""
    s_ = d[key]["sens"] if key != "h401" else d["sens"]
    c = sum(d[key]["ry"][q] for q in ((of,) if isinstance(of, str) else of))
    return (1 + s_[lo] / c, 1 + s_[hi] / c)
SOGR_S = {k: stress_s(S["C"], *frac(k, "renewal_lo", "renewal_hi", "renewal")) for k in ("l1", "l2")}
# (the stress test moves each line's share 4 points either way: sens.line_share_ry, of its operating cost)
LINE_STRESS = {k: (1 - d[k]["sens"]["line_share_ry"] / d[k]["ry"]["opex"], 1 + d[k]["sens"]["line_share_ry"] / d[k]["ry"]["opex"])
               for k in ("l1", "l2")}
LINE_S = {k: stress_s(LINE_SHARE_SIGMA, *LINE_STRESS[k]) for k in ("l1", "l2")}
REHAB401_S = stress_s(S["C"], *frac("h401", "h_rehab_om_lo", "h_rehab_om_hi", ("rehab", "om")))
# The 401's construction: the reported sections (B) and the two estimated ends (D), weighted by their shares of the
# cost, as one error (the ends are the last item), or the stress test's range where that is wider. One two-sided
# factor, so that its 80% range is the stress test's where the stress test is the wider.
_ends401 = d["h401"]["hist_items"][-1]["real_M"] / d["h401"]["hist_cost_M"]
HIST401_S = stress_s(math.hypot((1 - _ends401) * S["B"], _ends401 * S["D"]), *frac("h401", "h_orig_lo", "h_orig_hi", "amort_hist"))
# The Gardiner's upkeep (the City's figure, grade B). The stress test moves the two roads' upkeep together (-40% /
# +60%); the DVP's part is drawn with the upkeep rule's own error, so the stress range of the whole is put on the
# Gardiner's part: what its upkeep would have to be for the two roads' to reach the stress test's ends with the
# DVP's at its estimate.
_dvp_share = 15.0 * 6 * mto_om * 2 / (_g["annual_M"]["om"] * M)
OM_GARDINER_S = stress_s(S["B"], *((x - _dvp_share) / (1 - _dvp_share) for x in frac("gdvp", "om_lo", "om_hi", "om")))

RANGES = {"subway_renewal": SOGR_S, "line_share": LINE_S, "h401_rehab": REHAB401_S, "h401_construction": HIST401_S,
          "gardiner_upkeep": OM_GARDINER_S, "trip_road": TRIP_S, "trip_road_data": TRIP_DATA_S, "gdvp_plan": PLAN_S, "since_2016": SINCE_S,
          "mto_vs_2016": MTO_VS_2016, "gdvp_volume": GDVP_VOL_S, "gardiner_points": GARDINER_POINTS,
          "maintenance": MAINT_S, "maintenance_low_per_km": MAINT_LOW, "maintenance_top": MAINT_TOP, "subway_trip": SUB_TRIP_S}

# "Other" (police and fire, the health care of casualties, the roads' overhead). Police, fire and health care are
# drawn from their own (low, central, high) ranges in policing.json and collisions.json (police_M, fire_range_M,
# public_M; the subway's police includes the TTC's Special Constables), read as 80% ranges like the stress test's and
# applied as shares of model.py's central values, so they hold for every usage year. The roads' overhead has no range:
# it takes grade D's pooled error (model.py grades_M). run_all.py runs collisions.py and policing.py before this
# script.
COL, POL = read_output("collisions"), read_output("policing")
def range_s(r):
    """(sigma below, sigma above) from a (low, central, high) range read as an 80% range."""
    lo, c, hi = r
    return (math.log(c / lo) / Z80 if 0 < lo < c else 0.0, math.log(hi / c) / Z80 if hi > c > 0 else 0.0)
def other_s(key, part):
    r = {"health": COL.get(key, {}).get("public_M"), "police": POL.get(key, {}).get("police_M"),
         "fire": POL.get(key, {}).get("fire_range_M")}.get(part)
    if r:
        return range_s(r)
    g_ = {"health": "C", "fire": "C", "police": "D", "overhead": "D"}[part]
    return (S[g_], S[g_])
OTHER_S = {k: {p: other_s(k, p) for p in ("health", "fire", "police", "overhead")} for k in USE}
RANGES["other"] = OTHER_S

# ---------------------------------------------------------------- the simulation
# N runs. In each run every uncertain input is drawn once and all four corridors are worked out from the same draws,
# so a rule that two corridors share moves both together when they are compared or added: the TTC's subway share, its
# fare revenue and renewal spending, Line 2's order (which prices both fleets) and the "other" rates for both lines;
# car occupancy, the traffic since 2016, the "other" rates, fuel use and a car's costs for both roads. What is each
# corridor's own is drawn for it alone: a line's construction cost, a road's count, its truck share, and two rules the
# roads share in name only. A road's trip length: the rule's gap from each corridor's trips today is that corridor's
# own (TRIP_S, above). MTO's upkeep rate: its test misses the Gardiner and the DVP in opposite directions, so its
# error is a road's own, not one mistake in the rate.
N = 20000
rnd = random.Random(2024)

def ln(rnd, s):
    return math.exp(rnd.gauss(0, s)) if s else 1.0

def tp(z, s):
    """A two-sided log-normal factor: z a standard normal draw, s = (sigma below, sigma above); median 1."""
    return math.exp(z * (s[1] if z > 0 else s[0]))

def pct(xs, p):
    xs = sorted(xs)
    k = (len(xs) - 1) * p
    f = math.floor(k)
    return xs[f] + (xs[min(f + 1, len(xs) - 1)] - xs[f]) * (k - f)

SHARED = ("mode_share", "repl_sub", "sogr", "board", "l2_trains", "fleet", "sub_health", "sub_fire", "sub_police", "kwh", "lots",
          "fare_total", "fare_split", "lots_fee", "ads",
          "occ", "since", "road_health", "road_fire", "road_police", "road_overhead", "fuel", "maint", "own")

# A driver's parking space is drawn from the inputs model.py builds it from, each at its own error, rather than as one
# grade-D factor on the total (which allowed costs no mix of spaces can reach): where drivers park (PARK_MIX, an
# assumption: each type's share times a grade-D factor, then rescaled to add to one), what each type of space costs
# (VTPI's US figures grade C, the Altus Group's Toronto figure for downtown underground grade B), the share of each
# type's cost drivers pay (PARK_PAID) and the share of the spaces that are the City's (PARK_PUBLIC), both assumptions,
# drawn at grade D's error on their log-odds, so that a share stays between 0 and 1 (for a small share, about the same
# as grade D's error on the share itself). Green P's cost and fee per space are published and held fixed. What a type
# of space costs and the share of it drivers pay are one draw for both roads; where each road's drivers park and the
# City's share of their spaces are each road's own.
PK = d["parking"]
PARK_GRADE = {"suburban_surface": "C", "urban_surface": "C", "urban_structure": "C", "cbd_underground": "B"}

def share_draw(rnd, p, s):
    """A share p (0-1) with error s on its log-odds."""
    if p <= 0 or p >= 1:
        return p
    return 1 / (1 + math.exp(-(math.log(p / (1 - p)) + rnd.gauss(0, s))))

def park_draw(key, c, p):
    """One draw of a road's destination parking, as factors on model.py's central values: the City's spaces (their
    cost and fees, both in proportion to their share), the private spaces' cost, and the fees drivers pay for them.
    c, p: the run's cost of each type of space and the share of it drivers pay."""
    mix, sy, paid, pub0 = d[key]["parking"]["mix"], PK["space_year"], PK["paid"], PK["public"][key]
    w = {t: v * ln(rnd, S["D"]) for t, v in mix.items()}
    w = {t: v / sum(w.values()) for t, v in w.items()}
    pub = share_draw(rnd, pub0, S["D"])
    cost0, paid0 = sum(mix[t] * sy[t] for t in mix), sum(mix[t] * sy[t] * paid[t] for t in mix)
    return {"pub": pub / pub0, "priv": (1 - pub) * sum(w[t] * c[t] for t in mix) / ((1 - pub0) * cost0),
            "fees": (1 - pub) * sum(w[t] * c[t] * p[t] for t in mix) / ((1 - pub0) * paid0)}

PARK_CENTRAL = {"pub": 1.0, "priv": 1.0, "fees": 1.0}
CAR_CENTRAL = {"fuel": 1.0, "maint": 1.0, "own": 1.0}
SEG_KM = {"h401": 27, "gdvp": 33}
KEYS = ("l1", "l2", "h401", "gdvp")
dvp_om = 15.0 * 6 * mto_om * 2
GLANCE = ("trips_M", "pkm_B", "co2_t", "co2_kg_ry")

sims = {k: {"hist": [], "repl": [], "net_hist": [], "net_repl": []} for k in KEYS}
ratio_sims = {"l2_h401_hist": [], "l2_h401_repl": [], "l1_h401_hist": [], "gdvp_h401_hist": [], "l2_h401_net": [], "l1_h401_net": []}
tripf = {"h401": [], "gdvp": []}
# each run's factor on every input the stress test moves (for STRESS_CHECK, below): (corridor, input) -> factors
stress_f = {}
def keep(key, name, f):
    stress_f.setdefault((key, name), []).append(f)
    return f
# each run's budget by part, $ per rider-year (the report's breakdown tables: construction, renewal, operations, other)
part_sims = {k: {"con": [], "ren": [], "ops": [], "oth": []} for k in KEYS}
usage_sims = {k: {q: [] for q in GLANCE} for k in KEYS}
# each run's parking (subways: a factor on the commuter lots; roads: park_draw()'s factors) and factors on a car's
# costs per rider-year (fuel, maintenance, the rest of owning it), for the all-in costs and the breakdowns below
own_f = {k: {"park": [], "car": []} for k in KEYS}
# What subway riders and businesses pay the TTC, as shares of the central values, one draw for both lines (one TTC
# revenue): the TTC's fare revenue and the commuter lots' fees at the published figures' error (grade A), the lines'
# share of the fares at the fare-split test's error, advertising and rents at grade B.
ttc_f = {q: [] for q in ("fares", "lots", "ads", "fare_total", "fare_split")}

def nonpub(key, i):
    """What riders pay (fares, and Line 1's 1950s construction paid from them) and the TTC's own revenue, drawn."""
    X = d[key]
    if key not in ("l1", "l2"):
        return X["nonpublic_ry"]
    anc = X["pay_detail_ry"]["op_ancillary"]
    return (X["nonpublic_ry"] - anc) * ttc_f["fares"][i] + anc * ttc_f["ads"][i]

for i in range(N):
    z = {q: rnd.gauss(0, 1) for q in SHARED}
    g = lambda q, s: math.exp(z[q] * s)
    res = {}
    ttc_f["fare_total"].append(g("fare_total", S["A"]))
    ttc_f["fare_split"].append(g("fare_split", S["fare_split"]))
    ttc_f["fares"].append(ttc_f["fare_total"][i] * ttc_f["fare_split"][i])
    ttc_f["lots"].append(g("lots_fee", S["A"]))
    ttc_f["ads"].append(g("ads", S["B"]))
    # ---- the subway lines
    fb = g("board", BOARD_SIGMA)
    f_l2_trains = g("l2_trains", S["A"])
    gp = g("lots", S["C"])  # the TTC's commuter lots' cost (grade C)
    for key in ("l1", "l2"):
        L = d[key]
        u = USE[key]
        k = TRIPS_PER_RIDER_YEAR / (L["boardings_M"] * M)
        a = {x: L["annual_M"][x] * M for x in ("amort_hist", "amort_repl", "trains", "atc", "other_sogr", "opex")}
        # the line's share of the subway's costs (operations and renewal alike)
        f_line = keep(key, "line_share", tp(rnd.gauss(0, 1), LINE_S[key]))
        f = {"amort_hist": ln(rnd, S[u["amort_hist"]]), "amort_repl": g("repl_sub", S["repl_sub"]),
             # Line 2's order at its published cost; Line 1's fleet is priced from it, with the fleet test's error
             "trains": f_l2_trains * (g("fleet", S["fleet"]) if key == "l1" else 1.0),
             "atc": ln(rnd, S[u["atc"]]), "other_sogr": tp(z["sogr"], SOGR_S[key]) * f_line,
             "opex": keep(key, "subway_share", g("mode_share", S["mode_share"])) * f_line}
        common = sum(a[x] * f[x] for x in ("trains", "atc", "other_sogr", "opex"))
        keep(key, "renewal", sum(a[x] * f[x] for x in ("trains", "atc", "other_sogr")) / sum(a[x] for x in ("trains", "atc", "other_sogr")))
        o = L["other_ry"]
        os_ = OTHER_S[key]
        oth = (o["police"] * tp(z["sub_police"], os_["police"]) + o["health"] * tp(z["sub_health"], os_["health"])
               + o["fire"] * tp(z["sub_fire"], os_["fire"])) / fb
        hist = (common + a["amort_hist"] * f["amort_hist"]) * k / fb + oth
        repl = (common + a["amort_repl"] * f["amort_repl"]) * k / fb + oth
        res[key] = (hist, repl)
        for q, v in (("con", a["amort_hist"] * f["amort_hist"]), ("ren", sum(a[x] * f[x] for x in ("trains", "atc", "other_sogr"))),
                     ("ops", a["opex"] * f["opex"])):
            part_sims[key][q].append(v * k / fb)
        part_sims[key]["oth"].append(oth)
        own_f[key]["park"].append(gp)
        # use and footprint: boardings are counted; passenger-km add the trip length; CO2 takes the error of the
        # subway's energy per car-km from the City's inventory (one figure for both lines)
        trips = L["boardings_M"] * fb
        co2 = L["co2_t"] * g("kwh", S["kwh_city"])
        for q, v in zip(GLANCE, (trips, trips * L["trip_km"] * tp(rnd.gauss(0, 1), SUB_TRIP_S[key]) / 1000, co2,
                                 co2 * 1e3 / (trips * M / TRIPS_PER_RIDER_YEAR))):
            usage_sims[key][q].append(v)
    # ---- the expressways
    occ_f, since_f = g("occ", S["occupancy"]), tp(z["since"], SINCE_S)
    fuel_f, maint_f, own_car_f = g("fuel", S["fuel"]), tp(z["maint"], MAINT_S), g("own", S["C"])
    park_cost = {t: PK["space_year"][t] * ln(rnd, S[PARK_GRADE[t]]) for t in PARK_GRADE}
    park_paid = {t: share_draw(rnd, PK["paid"][t], S["D"]) for t in PARK_GRADE}
    for key in ("h401", "gdvp"):
        R = d[key]
        u = USE[key]
        a = {x: R["annual_M"][x] * M for x in ("amort_hist", "amort_repl", "rehab", "om")}
        f_repl = keep(key, "rebuild", ln(rnd, S[u["amort_repl"]]))
        om_f = ln(rnd, S["om_rule"])  # MTO's upkeep rate on this road (the 401; the DVP)
        if key == "gdvp":
            # construction: the reported costs (B), and the part estimated from another road's cost per lane-km (the
            # Gardiner west of the Humber, at the old-road test's error). It is the last item.
            ends = R["hist_items"][-1]["real_M"] / R["hist_cost_M"]
            f_hist = (1 - ends) * ln(rnd, S[u["amort_hist"]]) + ends * ln(rnd, S[u["amort_hist_ends"]])
            f_rehab = keep(key, "renewal", tp(rnd.gauss(0, 1), PLAN_S))
            om = (a["om"] - dvp_om) * tp(rnd.gauss(0, 1), OM_GARDINER_S) + dvp_om * om_f
            keep(key, "upkeep", om / a["om"])
            vol = GARDINER_VKM_SHARE * tp(rnd.gauss(0, 1), GDVP_VOL_S["gardiner"]) \
                + (1 - GARDINER_VKM_SHARE) * tp(rnd.gauss(0, 1), GDVP_VOL_S["dvp"])
            vkm_f = vol * ln(rnd, S["weekday"]) * since_f
        else:
            f_hist = keep(key, "construction", tp(rnd.gauss(0, 1), HIST401_S))
            f_rehab = tp(rnd.gauss(0, 1), REHAB401_S)
            om = a["om"] * om_f
            keep(key, "rehabilitation and upkeep", (a["rehab"] * f_rehab + om) / (a["rehab"] + a["om"]))
            vkm_f = ln(rnd, S["mto_trend"]) * since_f
        ts0 = R["truck_share"]
        ts = min(0.3, ts0 * ln(rnd, S[u["trucks"]]))
        trip_f = keep(key, "trip", min(SEG_KM[key] / R["trip_km"], tp(rnd.gauss(0, 1), TRIP_S[key])))
        tripf[key].append(trip_f)
        scale = trip_f / (occ_f * vkm_f) * (1 + 1.5 * ts0) / (1 + 1.5 * ts)
        k = R["k"]  # $/rider-year per $ of annual cost, at central inputs
        cur = a["rehab"] * f_rehab + om
        o = R["other_ry"]
        os_ = OTHER_S[key]
        oth = (o["health"] * tp(z["road_health"], os_["health"]) + o["fire"] * tp(z["road_fire"], os_["fire"])
               + o["police"] * tp(z["road_police"], os_["police"]) + o["overhead"] * tp(z["road_overhead"], os_["overhead"])) * scale
        res[key] = ((cur + a["amort_hist"] * f_hist) * k * scale + oth, (cur + a["amort_repl"] * f_repl) * k * scale + oth)
        for q, v in (("con", a["amort_hist"] * f_hist), ("ren", a["rehab"] * f_rehab), ("ops", om)):
            part_sims[key][q].append(v * k * scale)
        part_sims[key]["oth"].append(oth)
        # a driver's own costs per rider-year: the km a person drives (the trip, shared by the car's occupants) times
        # fuel (the fuel-use test; the pump price is published), maintenance (its own range) and the rest of owning a
        # car (CAA's depreciation and the GTA's average insurance premium: grade C)
        per = trip_f / occ_f
        own_f[key]["car"].append({"fuel": per * fuel_f, "maint": per * maint_f, "own": per * own_car_f})
        own_f[key]["park"].append(park_draw(key, park_cost, park_paid))
        # use and footprint: passenger-km are vehicle-km x occupancy; trips add the trip length; CO2 is car-km x
        # fuel use (back-tested) x 2.31 kg/L
        vkm = R["vkm_B"] * vkm_f
        pkm = vkm * (1 - ts) * R["occupancy"] * occ_f
        trips = pkm * 1000 / (R["trip_km"] * trip_f)
        co2 = R["co2_cars_t"] * vkm_f * (1 - ts) / (1 - ts0) * fuel_f
        for q, v in zip(GLANCE, (trips, pkm, co2, co2 * 1e3 / (trips * M / TRIPS_PER_RIDER_YEAR))):
            usage_sims[key][q].append(v)
    for key in res:
        sims[key]["hist"].append(res[key][0])
        sims[key]["repl"].append(res[key][1])
        np_ = nonpub(key, i)
        sims[key]["net_hist"].append(res[key][0] - np_)
        sims[key]["net_repl"].append(res[key][1] - np_)
    ratio_sims["l2_h401_net"].append((res["l2"][0] - nonpub("l2", i)) / res["h401"][0])
    ratio_sims["l1_h401_net"].append((res["l1"][0] - nonpub("l1", i)) / res["h401"][0])
    ratio_sims["l2_h401_hist"].append(res["l2"][0] / res["h401"][0])
    ratio_sims["l2_h401_repl"].append(res["l2"][1] / res["h401"][1])
    ratio_sims["l1_h401_hist"].append(res["l1"][0] / res["h401"][0])
    ratio_sims["gdvp_h401_hist"].append(res["gdvp"][0] / res["h401"][0])

def summ(xs):
    return {"p05": pct(xs, 0.05), "p10": pct(xs, 0.10), "p50": pct(xs, 0.50), "p90": pct(xs, 0.90), "p95": pct(xs, 0.95)}

# ---------------------------------------------------------------- the stress test against the simulation
# Every input the report's stress test moves (model.py sens; the report's @stress table), as factors on its central
# value: the stress test's low and high, and the 80% range (10th to 90th percentile) of the factor the simulation
# drew for it. The report says no input's simulated range is narrower than its stress test, so the script stops here,
# before writing its output, if one is (beyond STRESS_TOL: where the stress test sets an input's range the two ends
# are equal, and N runs give a percentile to within about 1%).
STRESS_TOL = 0.02
_repl = lambda key: (d["sens"]["h_repl_lo"], d["sens"]["h_repl_hi"]) if key == "h401" else (d[key]["sens"]["repl_lo"], d[key]["sens"]["repl_hi"])
STRESS = {
    **{(k, "subway_share"): (1 - d[k]["sens"]["subway_share_ry"] / d[k]["ry"]["opex"], 1 + d[k]["sens"]["subway_share_ry"] / d[k]["ry"]["opex"])
       for k in ("l1", "l2")},
    **{(k, "line_share"): LINE_STRESS[k] for k in ("l1", "l2")},
    **{(k, "renewal"): frac(k, "renewal_lo", "renewal_hi", "renewal") for k in ("l1", "l2")},
    ("h401", "construction"): frac("h401", "h_orig_lo", "h_orig_hi", "amort_hist"),
    ("h401", "rehabilitation and upkeep"): frac("h401", "h_rehab_om_lo", "h_rehab_om_hi", ("rehab", "om")),
    ("gdvp", "renewal"): frac("gdvp", "renewal_lo", "renewal_hi", "rehab"),
    ("gdvp", "upkeep"): frac("gdvp", "om_lo", "om_hi", "om"),
    **{(k, "rebuild"): tuple(1 + x / d[k]["ry"]["amort_repl"] for x in _repl(k)) for k in ("h401", "gdvp")},
    **{(k, "trip"): tuple(x / d[k]["trip_km"] for x in d["sens"]["trip_stress_km"][k]) for k in ("h401", "gdvp")},
}
assert set(STRESS) == set(stress_f), set(STRESS) ^ set(stress_f)
STRESS_CHECK = []
for (key, name), (lo, hi) in STRESS.items():
    p10, p90 = pct(stress_f[(key, name)], 0.10), pct(stress_f[(key, name)], 0.90)
    STRESS_CHECK.append({"corridor": key, "input": name, "stress": [lo, hi], "simulated": [p10, p90],
                         "ok": p10 <= lo * (1 + STRESS_TOL) and p90 >= hi * (1 - STRESS_TOL)})
print("stress test vs simulated 80% range (factors on the central value):")
for c in STRESS_CHECK:
    print(f"  {c['corridor']:5s} {c['input']:26s} stress {c['stress'][0]:.2f}-{c['stress'][1]:.2f}   simulated "
          f"{c['simulated'][0]:.2f}-{c['simulated'][1]:.2f}   {'ok' if c['ok'] else 'NARROWER THAN THE STRESS TEST'}")
assert all(c["ok"] for c in STRESS_CHECK), "a simulated 80% range is narrower than its stress test (see the table above)"

mc = {k: {b: summ(v[b]) for b in v} for k, v in sims.items()}
for key in KEYS:
    mc[key]["hist"]["central"] = d[key]["ry"]["total_hist"]
    mc[key]["repl"]["central"] = d[key]["ry"]["total_repl"]
    mc[key]["net_hist"]["central"] = d[key]["net_public_ry"]["hist"]
    mc[key]["net_repl"]["central"] = d[key]["net_public_ry"]["repl"]
# Use and footprint (the "at a glance" tiles), from the same runs. Each corridor's average trip (passenger-km / trips).
for key in KEYS:
    usage_sims[key]["trip_km"] = [p * 1000 / t for p, t in zip(usage_sims[key]["pkm_B"], usage_sims[key]["trips_M"])]
# The two subways together and the two expressways together (the report's combined glance chart): each run's sum. Also
# the average trip (passenger-km / trips).
for pair, keys in (("subways", ("l1", "l2")), ("expressways", ("h401", "gdvp"))):
    tot = {q: [sum(xs) for xs in zip(*(usage_sims[k][q] for k in keys))] for q in ("trips_M", "pkm_B", "co2_t")}
    usage_sims[pair] = {
        **tot,
        "co2_kg_ry": [c * 1e3 / (t * M / TRIPS_PER_RIDER_YEAR) for c, t in zip(tot["co2_t"], tot["trips_M"])],
        "trip_km": [p * 1000 / t for p, t in zip(tot["pkm_B"], tot["trips_M"])],
    }
mc["usage"] = {k: {q: summ(v) for q, v in qs.items()} for k, qs in usage_sims.items()}

# All-in cost per trip: the simulated total, plus the traveller's own vehicle and parking (own_f, drawn above): a
# driver's fuel and maintenance ("lo"), and with the rest of owning a car ("hi"); the subway's commuter lots.
def car_parts(key, i):
    """A driver's own costs per rider-year in run i (None: central): fuel, maintenance, the rest of owning a car."""
    X = d[key]
    cf = own_f[key]["car"][i] if i is not None else CAR_CENTRAL
    fuel_share = X["fuel_per_km"] / X["running_per_km"]
    run0 = X["private_ry"]["marginal"]
    return {"fuel": run0 * fuel_share * cf["fuel"], "upkeep": run0 * (1 - fuel_share) * cf["maint"],
            "own": (X["private_ry"]["full"] - run0) * cf["own"]}

allin = {}
for key in KEYS:
    lo, hi = [], []
    for i, pub in enumerate(sims[key]["hist"]):
        if key in tripf:
            c = car_parts(key, i)
            R = d["trip_funding"][key]["ry"]
            pf = own_f[key]["park"][i]
            park = R["park_from_pub"] * pf["pub"] + (R["park_fees_priv"] + R["park_free"]) * pf["priv"]
            lo.append((pub + c["fuel"] + c["upkeep"] + park) / TRIPS_PER_RIDER_YEAR)
            hi.append((pub + c["fuel"] + c["upkeep"] + c["own"] + park) / TRIPS_PER_RIDER_YEAR)
        else:
            v = (pub + d[key]["parking"]["ry"] * own_f[key]["park"][i]) / TRIPS_PER_RIDER_YEAR
            lo.append(v)
            hi.append(v)
    allin[key] = {"lo": summ(lo), "hi": summ(hi)}
mc["allin_trip"] = allin

# The breakdowns of the report's trip-funding charts and tables (trip-funding-charts.typ fund()), run by run, $ per
# rider-year. Drawn: the subway's fares, commuter lot fees, advertising and rents (ttc_f, as in the net public costs);
# the transfers' share of the fare, which is what the subway's share leaves of a whole journey's fare (so it falls
# when the subway's share rises, and both move with the TTC's revenue); the budget by part (as simulated above);
# parking and a car's costs (as in the all-in cost above, so the all-in ranges are the same); and the roads' parking
# fees, from the same parking draw (park_draw()): the City's fees move with its share of the spaces, the private fees
# with the private spaces' cost and the shares drivers pay. Taxes are what is left of the public costs after the money
# that goes back into the corridor (model.py trip_funding); the roads' "free" parking is what is left of the private
# spaces' cost after their fees. The pairs (Lines 1 + 2, the 401 + the Gardiner-DVP) are each run's rider-year-weighted
# average, a road journey's parking counted once (fund-avg()); the journeys factor itself is held at its central value
# (its own range is in the report's @journeys table).
LJ = read_output("linked_trips")
PJ = d["fares"]["per_journey"] * TRIPS_PER_RIDER_YEAR  # a whole journey's average fare, per rider-year
def breakdown(key, i):
    R = d["trip_funding"][key]["ry"]
    X = d[key]
    p = {q: (part_sims[key][q][i] if i is not None else X["ry"][c])
         for q, c in (("con", "amort_hist"), ("ren", "renewal" if key in ("l1", "l2") else "rehab"),
                      ("ops", "opex" if key in ("l1", "l2") else "om"), ("oth", "other"))}
    corridor = p["con"] + p["ren"] + p["ops"] + p["oth"]
    b = {"p0": p["con"], "p1": p["ren"], "p2": p["ops"], "p3": p["oth"]}
    if key in ("l1", "l2"):
        pub = R["park_from_pub"] * (own_f[key]["park"][i] if i is not None else 1.0)
        ft, fs, la, aa = (ttc_f[q][i] if i is not None else 1.0 for q in ("fare_total", "fare_split", "lots", "ads"))
        fares, lots, ads = R["fares"] * ft * fs, R["park_fees_pub"] * la, R["ads_rents"] * aa
        b["p3"] += pub  # (the TTC's commuter lots, in "other" as in fund())
        b.update({
            "fare": fares, "lots": lots, "direct": fares + lots, "ext": ads,
            "tax": corridor + pub - fares - lots - ads, "budget": corridor + pub, "allin": corridor + pub,
            "transfers": max(0.0, PJ * ft - fares),
            "_ft": ft, "_fs": fs,  # (for the pair's transfers)
        })
        return b
    c = car_parts(key, i)
    pf = own_f[key]["park"][i] if i is not None else PARK_CENTRAL
    run = c["fuel"] + c["upkeep"]
    pub = R["park_from_pub"] * pf["pub"]
    fees_pub = R["park_fees_pub"] * pf["pub"]
    priv = (R["park_fees_priv"] + R["park_free"]) * pf["priv"]  # the private spaces' cost
    fees_priv = min(priv, R["park_fees_priv"] * pf["fees"])  # (a share of it: never more, but kept safe)
    # the public parking fees pay for the public spaces; their surplus is not spent on the corridor, so not counted
    # against it (model.py trip_funding)
    fee_park = min(fees_pub, pub)
    b.update({
        "tax": corridor + pub - fee_park,
        "budget": corridor, "fuel": c["fuel"], "upkeep": c["upkeep"],
        "fees": fee_park + fees_priv, "direct": run + fee_park + fees_priv, "ext": priv - fees_priv,
        "car": run, "park": pub + priv, "allin": corridor + pub + run + priv,
        "own": c["own"],
        # the all-in with the rest of owning a car (the report's cost charts: the dashed extension's range)
        "allin_own": corridor + pub + run + priv + c["own"],
        # (for the pairs' averages)
        "_short": pub - fee_park,
    })
    return b

def bsumm(xs, central):
    return {**summ(xs), "central": central}

mc["breakdown"] = {}
for key in KEYS:
    draws = [breakdown(key, i) for i in range(N)]
    c = breakdown(key, None)
    mc["breakdown"][key] = {q: bsumm([b[q] for b in draws], c[q]) for q in c if not q.startswith("_")}
for pair, keys in (("subways", ("l1", "l2")), ("expressways", ("h401", "gdvp"))):
    w = [d[k]["rider_years_k"] for k in keys]
    road = pair == "expressways"
    fj = LJ[pair]["factor"][1]
    # a road journey parks once: its parking (the spaces, their fees, "free" parking) is 1/fj of each corridor's, as
    # in fund(park-k: 1/fj)
    def avg(bs, q):
        # the transfers: what is left of a whole journey's fare after the subway's (fund-avg())
        if q == "transfers":
            fares = sum(wk * d["trip_funding"][k]["ry"]["fares"] for wk, k in zip(w, keys)) / sum(w)
            return max(0.0, PJ - fares * fj * bs[0]["_fs"]) * bs[0]["_ft"]
        def v(b):
            x = b[q]
            if road and q in ("park", "ext", "fees"):
                x /= fj
            if road and q in ("tax", "allin", "allin_own", "direct"):
                x -= (1 - 1 / fj) * {"tax": b["_short"], "direct": b["fees"], "allin": b["park"], "allin_own": b["park"]}[q]
            return x
        return sum(wk * v(bk) for wk, bk in zip(w, bs)) / sum(w) * fj
    c = [breakdown(k, None) for k in keys]
    qs = [q for q in c[0] if not q.startswith("_")]
    draws = [[breakdown(k, i) for k in keys] for i in range(N)]
    mc["breakdown"][pair] = {q: bsumm([avg(bs, q) for bs in draws], avg(c, q)) for q in qs}
mc["ratios"] = {k: summ(v) for k, v in ratio_sims.items()}
mc["ratios"]["l2_h401_net"]["central"] = d["l2"]["net_public_ry"]["hist"] / d["h401"]["ry"]["total_hist"]
mc["ratios"]["l1_h401_net"]["central"] = d["l1"]["net_public_ry"]["hist"] / d["h401"]["ry"]["total_hist"]
mc["ratios"]["l2_h401_hist"]["central"] = d["l2"]["ry"]["total_hist"] / d["h401"]["ry"]["total_hist"]
mc["ratios"]["l2_h401_repl"]["central"] = d["l2"]["ry"]["total_repl"] / d["h401"]["ry"]["total_repl"]
mc["ratios"]["l1_h401_hist"]["central"] = d["l1"]["ry"]["total_hist"] / d["h401"]["ry"]["total_hist"]
mc["ratios"]["gdvp_h401_hist"]["central"] = d["gdvp"]["ry"]["total_hist"] / d["h401"]["ry"]["total_hist"]
mc["p_l2_gt_h401_hist"] = sum(1 for r in ratio_sims["l2_h401_hist"] if r > 1) / N
mc["p_gdvp_gt_h401_hist"] = sum(1 for r in ratio_sims["gdvp_h401_hist"] if r > 1) / N
# the runs that go the other way, as counts (so the report need not round 99.6% to "100%")
mc["n_l2_le_h401_hist"] = sum(1 for r in ratio_sims["l2_h401_hist"] if r <= 1)
mc["n_gdvp_le_h401_hist"] = sum(1 for r in ratio_sims["gdvp_h401_hist"] if r <= 1)
# where each estimate sits in its own simulated range (the share of runs below it)
mc["central_percentile"] = {k: sum(1 for x in sims[k]["hist"] if x < d[k]["ry"]["total_hist"]) / N for k in KEYS}

# what the tests suggest about specific central values (reported, not applied)
hints = {
    # which way the vehicle-km rule leans: over all twelve agencies, and over those with a subway of the TTC's weight
    "mode_share": MODE_SHARE_LEAN,
    "fleet_bias": T["fleet"]["bias"],
    # the Gardiner-DVP's yearly cost over what the Province paid for 2024 and 2025 without the $73 M for faster repairs
    "gdvp_paid_ex_accel": GDVP_PAID_EX_ACCEL,
    "occupancy_2022": 1.085,
    "trip_implied": trip_implied, "trip_ratio_us": r_us,
    "dvp_om_city_2024": 0.4e6 * to24(2015) / M, "dvp_om_rule_M": dvp_om / M,
    "gardiner_vs_bypass_per_lane_km": GARDINER_VS_BYPASS,
}

# 80% factors for the tiles that need no simulation. Road capacity: the HCM lane capacity at the top (with occupancy's
# error); traffic leaving a queue flows 6-10% below it (Hall & Agyemang-Duah), so the low end takes 10% off.
factors = {"road_time": math.exp(Z80 * S["road_time"]), "occupancy": math.exp(Z80 * S["occupancy"]), "queue_discharge": 0.90}
out = {"factors": factors, "tests": TESTS, "pool": POOL, "pool_tests": POOL_TESTS,
       "pool_c_ex_om": POOL_C_EX_OM, "sigma_used": S, "use": USE, "ranges": RANGES, "stress_check": STRESS_CHECK, "mto_trend": MTO_TREND,
       "gardiner_week": gardiner_week, "line_keys": LINE_KEYS, "mc": mc, "N": N, "xcheck": xcheck, "hints": hints,
       "flyvbjerg": FLYV, "line_share_sigma": LINE_SHARE_SIGMA, "board_sigma": BOARD_SIGMA}
write_output("backtest", out, doc=__doc__, reads=["model", "subway_trips", "ramps", "linked_trips", "collisions", "policing", "sources/backtest/",
                                                  "sources/road-volumes/"])

# ---------------------------------------------------------------- console summary
for t in TESTS:
    print(f"{t['key']:13s} {t['grade']}{' ' if t['pooled'] else '†'} n={t['n']:2d} sigma={t['sigma']:.2f} (×{math.exp(t['sigma']):.2f}) bias×{t['bias']:.2f}  ",
          ", ".join(f"{c['ratio']:.2f}" + ("" if c["used"] else "*") for c in t["cases"][:14]) + (" ..." if len(t["cases"]) > 14 else ""))
print("pool (rms)", {k: round(v, 3) for k, v in POOL.items()}, " C without upkeep", round(POOL_C_EX_OM, 3),
      " tests/cases", {k: (v["tests"], v["cases"]) for k, v in POOL_TESTS.items()})
print("mode share: bias, all", MODE_SHARE_LEAN["n_all"], round(MODE_SHARE_LEAN["bias_all"], 3), "| subway",
      SIMILAR_BAND, "of vehicle-km:", MODE_SHARE_LEAN["n_similar"], round(MODE_SHARE_LEAN["bias_similar"], 3),
      "| line share", round(LINE_SHARE_SIGMA, 3), {k: tuple(round(x, 3) for x in v) for k, v in LINE_S.items()})
print("MTO trend by age", [(b["age"], b["n"], round(b["sigma"], 3)) for b in MTO_TREND["by_age"]],
      "with 2020-22", round(MTO_TREND["with_2020_22"]["sigma"], 3), "| never counted", H401_NEVER_COUNTED, "of 16")
print("two-sided", {k: (tuple(round(x, 3) for x in v) if isinstance(v, tuple) else v) for k, v in RANGES.items()
                    if k in ("gdvp_plan", "since_2016", "maintenance", "trip_road_data")},
      {k: tuple(round(x, 3) for x in v) for k, v in TRIP_S.items()}, {k: tuple(round(x, 3) for x in v) for k, v in GDVP_VOL_S.items()},
      {k: tuple(round(x, 3) for x in v) for k, v in SUB_TRIP_S.items()})
print("xcheck", {k: round(v, 1) for k, v in xcheck.items()})
print("trip implied", {k: round(v, 1) for k, v in trip_implied.items()}, round(r_us, 3))
RY = TRIPS_PER_RIDER_YEAR
for k in KEYS:
    for b in ("hist", "repl", "net_hist"):
        s_ = mc[k][b]
        print(f"{k:5s} {b:8s} central {s_['central'] / RY:6.2f}  p10 {s_['p10'] / RY:6.2f}  p50 {s_['p50'] / RY:6.2f}  p90 {s_['p90'] / RY:6.2f}"
              f"  p05 {s_['p05'] / RY:6.2f} p95 {s_['p95'] / RY:6.2f}")
    a_ = mc["allin_trip"][k]
    print(f"{k:5s} all-in   lo {a_['lo']['p10']:.2f}-{a_['lo']['p90']:.2f}  hi {a_['hi']['p10']:.2f}-{a_['hi']['p90']:.2f}")
print({k: {kk: round(vv, 1) for kk, vv in v.items()} for k, v in mc["ratios"].items()})
print("P(L2>401)", mc["p_l2_gt_h401_hist"], "P(GDVP>401)", mc["p_gdvp_gt_h401_hist"], "| estimate's percentile",
      {k: round(v, 2) for k, v in mc["central_percentile"].items()})
