"""Back-testing the estimates: run each B/C/D estimating method on cases where the answer is published,
then use the errors to put error bars on the totals.

Reads the model's output, the journeys factors (linked_trips.py) and the downloaded data in sources/backtest/; writes
data-analysis/output/backtest.json, which report/toronto-transit-report.typ reads for the "How good are the estimates?"
section and the ranges in the cost breakdown tables (mc.breakdown).
Run after model.py and linked_trips.py (data-analysis/run_all.py runs them in order).

Every test compares   ratio = (what our method predicts) / (the published value).
Error size is measured as the root-mean-square of ln(ratio) over a test's cases ("sigma"):
sigma 0.10 means a typical miss of about 10%; sigma 0.69 means a typical miss of a factor of 2.
"""
import json
import math
import random

from common import CPI_ANNUAL, DOLLAR_YEAR, F, TRIPS_PER_RIDER_YEAR, read_output, to_base, write_output

M = 1e6
d = read_output("model")
CPI = CPI_ANNUAL  # Statistics Canada's annual all-items CPI, Canada (common.py)
to24 = to_base  # factor from that year's dollars to the report's (2026)
from construction_prices import to2024 as _con2024
def cto(year):  # construction spending: Ontario's construction price index to 2024, then the CPI to the report's year
    return _con2024(year) * F

def sigma(ratios):
    return math.sqrt(sum(math.log(r) ** 2 for r in ratios) / len(ratios))

def bias(ratios):
    return math.exp(sum(math.log(r) for r in ratios) / len(ratios))

TESTS = []

def test(key, grade, title, method, cases, used_for, region_note=""):
    """cases: list of dicts with label, est, act, where ('toronto' | 'canada' | 'other'), note."""
    rs = [c["est"] / c["act"] for c in cases]
    for c, r in zip(cases, rs):
        c["ratio"] = r
    T = {"key": key, "grade": grade, "title": title, "method": method, "cases": cases, "used_for": used_for,
         "sigma": sigma(rs), "bias": bias(rs), "n": len(cases), "note": region_note}
    TESTS.append(T)
    return T

# ====================================================================== NTD (US National Transit Database, 2024)
# sources/backtest/ntd-*.json: data.transportation.gov datasets ekg5-frzt (metrics), wwdp-t4re (service), 8ehq-7his (energy)
ntd = json.load(open("sources/backtest/ntd-metrics-2023-2024.json"))
KEEP = {"HR", "MB", "LR", "SR", "TB", "RB", "CB"}  # modes comparable to TTC "conventional" (no commuter rail, paratransit, vanpool)
CITY = {"10003": "Boston", "20008": "New York", "30019": "Philadelphia", "30030": "Washington", "40022": "Atlanta",
        "40034": "Miami", "50066": "Chicago", "90154": "Los Angeles"}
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
for i, a in agencies.items():
    tot = {k: sum(v[k] for v in a.values()) for k in ("opex", "upt", "vrm", "fare")}
    share[i] = {k: a["HR"][k] / tot[k] for k in tot}

# T1 (C): subway share of agency operating cost. Our 36% for the TTC equals the subway's share of vehicle-km
# (81.4 of 232.2 M km = 35.0%, ttc-2024-conventional). Same rule applied to US agencies:
ttc_carkm_share = 81.363 / 232.205
test("mode_share", "C", "Subway share of operating cost",
     "Subway's share of the agency's vehicle-km (our 36% for the TTC; its car-km share is 35%)",
     [{"label": CITY[i], "est": s["vrm"], "act": s["opex"], "where": "other",
       "note": f"car-km rule {s['vrm']:.0%}, actual {s['opex']:.0%}"} for i, s in share.items()],
     "Subway operating cost (both lines)")

# T2 (B): fares split by boardings
test("fare_split", "B", "Splitting fare revenue by boardings",
     "Each mode gets fare revenue in proportion to its boardings (how we split TTC fares between lines)",
     [{"label": CITY[i], "est": s["upt"], "act": s["fare"], "where": "other",
       "note": f"boardings rule {s['upt']:.0%}, actual {s['fare']:.0%}"} for i, s in share.items()],
     "Fares paid by each line's riders", "US systems mostly charge more for rail; the TTC's flat fare makes this rule safer in Toronto")

# T3 (C): traction electricity per car-km (3.0 kWh/car-km in the subway CO2 estimate)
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
     [dict(c, est=KWH["per_car_km"]) for c in kwh_cases], "Cross-check of the subway CO2 (its range comes from the inventory)")
# The error used for the subway's energy: the inventory's figure (the A floor, for its unstated method and rounding)
# and the streetcars taken out of it (their range in model.py, read as an 80% range).
KWH_SIGMA = math.sqrt(0.10 ** 2 + (math.log(KWH["range"][1] / KWH["range"][0]) / (2 * 1.2816)) ** 2)

# T4 (C): average trip on a subway line, fitted to the cordon count (subway_trips.py). Each case is one of the TTC's
# counts of a line's busiest hour: the trip length at which the same model matches that count, against the fitted
# trip. The model misses the transfer flow into St George and matches that count only at an implausibly long trip
# (about 9 km), so that case is a large miss. Two more cases: on each line,
# the two count-based estimates whose average is the trip used (subway_trips.py), one against the other: the gravity
# model fitted to the cordon, and the TTS 2016's trips scaled to it period by period.
ST = read_output("subway_trips")
test("trip_len", "C", "Subway trip fitted to the cordon count",
     "The average of two estimates that put as many riders across the Central Area cordon as were counted in 2016: a "
     "model of trips between the line's stations (their usage and distances), and the TTS 2016's trips scaled to the "
     "counts",
     [{"label": o["label"], "est": ST[o["line"]]["trip_km"], "act": o["implied_trip_km"], "where": "toronto",
       "note": f"TTC count {o['counted']:,} an hour; the model gives {o['modelled']:,.0f} at the fitted trip"}
      for o in ST["peaks"].values()]
     + [{"label": f"Line {k[1]}, the model of trips between stations against the TTS 2016's trips scaled to the counts",
         "est": ST[k]["fit_km"], "act": ST[k]["survey_km"], "where": "toronto",
         "note": "the two count-based estimates whose average is used, one against the other"} for k in ("l1", "l2")],
     "Subway trip length (per passenger-km figures only)")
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
# rule used before, are kept for the report's comparison (xcheck).
RAMPS = read_output("ramps")
RT = RAMPS["road_trip"]
test("trip_len_road", "C", "Average trip on a stretch of expressway",
     f"The part inside the stretch of trips fitted to Toronto's measured trips ({RT['mean_km']:.1f} km on average; "
     f"predicted for each case from the other)",
     [{"label": c["label"], "est": c["predicted_km"], "act": c["trip_km"], "where": "toronto",
       "note": f"{c['window_km']:.0f} km road; the 407's trips would give {c['rule_407_km']:.1f} km"}
      for c in RT["cases"].values()],
     "Road trips and everything per rider-year")
# Two cases, one of them a single morning: the error used is at least TRIP_FLOOR.
TRIP_FLOOR = 0.10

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
# T5 (C): car occupancy 1.15. GTHA Cordon Count 2001-2022 (dmg-cordon-2022-trends), Table 10, expressways, 6:00-19:00
test("occupancy", "C", "Car occupancy on GTHA expressways", "1.15 people per car",
     [{"label": "GTHA expressways 2016, peak direction", "est": 1.15, "act": 1.15, "where": "toronto", "note": "measured 1.15"},
      {"label": "GTHA expressways 2016, counter-peak", "est": 1.15, "act": 1.16, "where": "toronto", "note": "measured 1.16"},
      {"label": "GTHA expressways 2022, peak direction", "est": 1.15, "act": 1.09, "where": "toronto", "note": "measured 1.09"},
      {"label": "GTHA expressways 2022, counter-peak", "est": 1.15, "act": 1.08, "where": "toronto", "note": "measured 1.08"}],
     "All road per-rider-year figures")

# T6 (C): truck share 8%
test("trucks", "C", "Truck share of traffic", "8% of vehicles are medium or heavy trucks",
     [{"label": "Toronto–Peel screenline 2022 (crosses 401, 427, 409, QEW)", "est": 0.08, "act": (28049 + 23111) / (315345 + 354947),
       "where": "toronto", "note": "13-hour count, both directions"},
      {"label": "Toronto–Peel screenline 2016", "est": 0.08, "act": (35113 + 28999) / (425339 + 378448), "where": "toronto",
       "note": "13-hour count, both directions"},
      {"label": "401 at its busiest point (MTO: up to 40,000 trucks/day)", "est": 0.08, "act": 40000 / 430000, "where": "toronto",
       "note": "≈430,000 vehicles/day there"},
      {"label": "US urban Interstates 2024 (FHWA VM-1)", "est": 0.08, "act": (21600 + 49968) / 582579, "where": "other",
       "note": "single-unit + combination trucks"}],
     "Road cost shared by cars; car trips")

# T7 (C): weekday-to-annual-average factor 0.90 (Gardiner-DVP traffic)
test("weekday", "C", "Weekday to annual-average traffic", "Average day = 0.90 × average weekday",
     [{"label": "407 ETR 2024", "est": 0.90, "act": 114.681e6 / (361270 * 366), "where": "toronto",
       "note": "114.7 M trips; 361,270 per workday"},
      {"label": "407 ETR 2023", "est": 0.90, "act": 110.844e6 / (350747 * 365), "where": "toronto",
       "note": "110.8 M trips; 350,747 per workday"}],
     "Gardiner–DVP traffic")

# T8 (C): fuel use 9 L/100 km (cars), 35 L/100 km (trucks): on-road fleet averages
L100 = lambda mpg: 235.215 / mpg
test("fuel", "C", "On-road fuel use", "Cars 9 L/100 km; trucks 35 L/100 km",
     [{"label": "US light-duty fleet 2024 (FHWA VM-1)", "est": 9.0, "act": L100(23.4), "where": "other", "note": f"{L100(23.4):.1f} L/100 km"},
      {"label": "US short-wheelbase cars & SUVs 2024", "est": 9.0, "act": L100(25.6), "where": "other", "note": f"{L100(25.6):.1f} L/100 km"},
      {"label": "Canadian light vehicles 2009 (NRCan vehicle survey)", "est": 9.0, "act": 10.65, "where": "canada", "note": "10.6–10.7 L/100 km"},
      {"label": "US combination trucks 2024", "est": 35.0, "act": L100(7.1), "where": "other", "note": f"{L100(7.1):.1f} L/100 km"},
      {"label": "US single-unit trucks 2024", "est": 35.0, "act": L100(8.1), "where": "other", "note": f"{L100(8.1):.1f} L/100 km"}],
     "Fuel taxes and CO2 (not the public cost)")

# T9 (C): road O&M = lane-km x MTO provincial average ($15.6k/lane-km) x 2 for urban roads
mto = 635e6 / 40662 * F  # 2024-25 $ -> report dollars
EUR05 = 2.16 * F  # 2005 EUR -> 2024 CAD (as in model.py), then to report dollars
gard_lane_km = 13.5 * 6 + 35 * 18 / 33  # through lanes + its share of ramps
dvp_lane_km = 15.0 * 6
test("om_rule", "C", "Road upkeep (O&M) per lane-km",
     f"Lane-km × MTO's provincewide average (${mto / 1e3:.1f}k) × 2 for urban roads (× 1 for inter-urban networks)",
     [{"label": "Gardiner (City of Toronto, 2011: $12 M/yr)", "est": gard_lane_km * mto * 2, "act": 12e6 * to24(2011),
       "where": "toronto", "note": "elevated structure"},
      {"label": "DVP (City of Toronto, 2015: ≈$0.4 M/yr)", "est": dvp_lane_km * mto * 2, "act": 0.4e6 * to24(2015),
       "where": "toronto", "note": "probably excludes winter work"},
      {"label": "German federal motorways (2005)", "est": mto, "act": 39383 / 4.5 * EUR05, "where": "other",
       "note": "federal spending only"},
      {"label": "Austrian motorways, ASFINAG (2006)", "est": mto, "act": 108406 / 4.5 * EUR05, "where": "other", "note": "routine maintenance and operation"},
      {"label": "Swiss national roads (2005)", "est": mto, "act": (78867 + 99053) / 4.5 * EUR05, "where": "other",
       "note": "includes management and finance"}],
     "401 O&M; the DVP part of Gardiner–DVP O&M")

# T10 (B): pricing a whole train fleet from one order. The model prices Line 1's 456 cars at the per-car cost of Line
# 2's current order (model.py); the test: the per-car cost of the 2010 Toronto Rocket funding announcement (78 cars)
# against the contracts for all 420 cars.
tr_announce = 236.7e6 / 78  # 2010, all-in announced cost per car (canada.ca H114/10)
tr_contract = (473e6 * CPI[2010] / CPI[2006] + 378e6) / 420  # 2006 base order 234 cars + 2010 option 186 cars (Bombardier / Metro Magazine)
test("fleet", "B", "Pricing a fleet from one order",
     "Per-car cost of the 2010 funding announcement (78 cars) × fleet size",
     [{"label": "Toronto Rocket: all 420 contracted cars", "est": tr_announce * 420, "act": tr_contract * 420, "where": "toronto",
       "note": "contract value excludes the TTC's own costs"}],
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
     cases, "Nothing now (the 401's 1960s widening was priced this way until its reported costs were found)")

# T12 (D): road replacement cost per lane-km vs. built or contracted projects (report dollars)
PPP = 1.22
road_ours = d["optimal"]["bench"]["road_per_lane_km"]["h401_repl"]
road_cmp = [
    ("Hwy 427 extension, Vaughan (2017 contract)", 616e6 * cto(2017) / (4.5 * 8 + 2.1 * 6 + 1.5 * 2 + 2.5 * 4), "toronto",
     "new lanes; contract includes 30 years of maintenance"),
    ("Hwy 401 widening, Mississauga–Milton (2018 contract)", 639.8e6 * cto(2018) / (18 * 5), "toronto", "per added lane-km"),
    ("US urban freeway, normal cost (FHWA)", d["optimal"]["bench"]["road_per_lane_km"]["fhwa_urban_normal"], "other", "added lane"),
    ("US urban freeway, high cost (FHWA)", d["optimal"]["bench"]["road_per_lane_km"]["fhwa_urban_high"], "other", "added lane"),
    ("Gardiner elevated rehabilitation (City, 2015 estimate)", 2.6e9 * cto(2015) / (7 * 6), "toronto", "≈7 km × 6 lanes"),
]
test("repl_road", "D", "Road rebuild cost per lane-km", f"${road_ours / M:.1f} M per lane-km all-in (our 401 replacement cost)",
     [{"label": n, "est": road_ours, "act": v, "where": w, "note": f"${v / M:.1f} M per lane-km. {nt}"} for n, v, w, nt in road_cmp],
     "401 and Gardiner–DVP replacement cost")

# T13 (C): subway replacement cost per km vs. Canadian projects (report dollars per km)
sub_ours = 1.15e9 * F  # model.py's $1.15 B/km (2024 $)
sub_cmp = [
    ("Toronto–York Spadina extension (built, 2017)", 3.2e9 * cto(2017) / 8.6, "toronto"),
    ("Sheppard subway (built, 2002)", 0.98e9 * cto(2002) / 5.5, "toronto"),
    ("Vancouver Broadway subway (2018 budget)", 2.83e9 * cto(2018) / 5.7, "canada"),
    ("Yonge North extension (2019 estimate)", 5.6e9 * cto(2019) / 8.0, "toronto"),
    ("Scarborough extension (2025 estimate)", 10.2e9 * cto(2025) / 7.8, "toronto"),
    ("Ontario Line (2026 estimate)", 34e9 * cto(2025) / 15.6, "toronto"),
]
test("repl_sub", "C", "Subway rebuild cost per km", f"${sub_ours / 1e9:.2f} B per km (our Line 1 and Line 2 replacement cost)",
     [{"label": n, "est": sub_ours, "act": v, "where": w, "note": f"${v / 1e9:.2f} B per km"} for n, v, w in sub_cmp],
     "Line 1 and Line 2 replacement cost")

# T14 (C/D, forecasting): how far early estimates of Toronto projects sat below the later figure (real terms)
grow = [
    ("Toronto–York Spadina: 2006 estimate → 2016 final", 2.09e9 * cto(2006), 3.2e9 * cto(2016)),
    ("Scarborough extension: 2019 → 2025 estimate", 5.5e9 * cto(2019), 10.2e9 * cto(2025)),
    ("Ontario Line: 2019 → 2026 estimate", 10.9e9 * cto(2019), 34e9 * cto(2025)),
]
test("overrun", "C", "Early estimates vs. later figures", "Use the project's early published estimate",
     [{"label": n, "est": a, "act": b, "where": "toronto", "note": f"+{b / a - 1:.0%} in real terms"} for n, a, b in grow],
     "Replacement costs built from current estimates",
     "World sample (Flyvbjerg et al., 258 projects): rail +44.7% (sd 38.4), roads +20.4% (sd 29.9), bridges and tunnels +33.8% (sd 62.4)")
FLYV = {"rail": (44.7, 38.4, 58), "bridges_tunnels": (33.8, 62.4, 33), "roads": (20.4, 29.9, 167)}

# T15 (A): published capital plans vs. what is spent. TTC 2023 capital budget, Table 9 (ttc-2024-budget-capital-plan)
test("budget", "A", "Published budgets vs. spending", "Take the published budget as the cost",
     [{"label": "TTC base capital 2023 (infrastructure)", "est": 871.1, "act": 783.2, "where": "toronto", "note": "90% spent"},
      {"label": "TTC base capital 2023 (vehicles)", "est": 490.9, "act": 419.6, "where": "toronto", "note": "85% spent"},
      {"label": "TTC base capital 2023 (total)", "est": 1362.0, "act": 1202.8, "where": "toronto", "note": "88% spent"}],
     "Gardiner–DVP renewal; Line 2 trains; Line 1 signalling",
     "Year-end projection at period 9; underspending is mostly delay, so it moves costs later more than it lowers them")

T = {t["key"]: t for t in TESTS}

# ---------------------------------------------------------------- pooled error by grade
# Pool = root-mean-square of the test sigmas (each test weighted equally, not each case).
POOL = {}
for gr in "ABCD":
    ss = [t["sigma"] for t in TESTS if t["grade"] == gr and t["key"] not in ("overrun",)]
    POOL[gr] = math.sqrt(sum(s * s for s in ss) / len(ss)) if ss else None
POOL["A"] = max(POOL["A"], 0.10)  # floor: CPI conversion and scope differences
_c = [t["sigma"] for t in TESTS if t["grade"] == "C" and t["key"] not in ("overrun", "om_rule")]
POOL_C_EX_OM = math.sqrt(sum(x * x for x in _c) / len(_c))

xcheck = {"trip_407": RT["trip_407"], "h401_window": RT["rule_407_km"]["h401"], "gdvp_window": RT["rule_407_km"]["gdvp"],
          "fitted_mean": RT["mean_km"]}

# ---------------------------------------------------------------- Monte Carlo on the totals
# Each uncertain input gets a log-normal error with the sigma of its own back-test where one exists,
# otherwise its grade's pooled sigma. Centred on our estimate (no bias correction). Inputs independent.
S = {
    "A": POOL["A"], "B": POOL["B"], "C": POOL["C"], "D": POOL["D"],
    "mode_share": T["mode_share"]["sigma"], "fleet": T["fleet"]["sigma"],
    "repl_sub": math.sqrt(T["repl_sub"]["sigma"] ** 2), "repl_road": T["repl_road"]["sigma"],
    "om_rule": T["om_rule"]["sigma"], "occupancy": T["occupancy"]["sigma"], "trucks": T["trucks"]["sigma"],
    "weekday": T["weekday"]["sigma"], "trip_len": T["trip_len"]["sigma"], "hist_road": T["hist_road"]["sigma"],
    "trip_len_road": max(T["trip_len_road"]["sigma"], TRIP_FLOOR), "road_time": T["road_time"]["sigma"], "kwh": T["kwh"]["sigma"], "kwh_city": KWH_SIGMA,
    "fuel": T["fuel"]["sigma"],
}
# what each line item uses (key into S)
USE = {
    "l1": {"amort_hist": "A", "amort_repl": "repl_sub", "trains": "B", "atc": "A", "other_sogr": "C", "opex": "mode_share", "boardings": None},
    "l2": {"amort_hist": "B", "amort_repl": "repl_sub", "trains": "A", "atc": "C", "other_sogr": "C", "opex": "mode_share", "boardings": None},
    "h401": {"amort_hist": "B", "amort_hist_ends": "D", "amort_repl": "repl_road", "rehab": "C", "om": "om_rule",
             "trip": "trip_len_road", "occ": "occupancy", "trucks": "trucks", "vkm": "A"},
    "gdvp": {"amort_hist": "B", "amort_repl": "repl_road", "rehab": "A", "om_gardiner": "B", "om_dvp": "om_rule",
             "trip": "trip_len_road", "occ": "occupancy", "trucks": "trucks", "vkm": "weekday"},
}
LINE_SHARE_SIGMA = 0.05  # route-km, boardings and car-km keys agree within about 5%
BOARD_SIGMA = 0.05  # weekday line counts are published; only the weekday-to-annual step is shared

def ln(rnd, s):
    return math.exp(rnd.gauss(0, s)) if s else 1.0

def pct(xs, p):
    xs = sorted(xs)
    k = (len(xs) - 1) * p
    f = math.floor(k)
    return xs[f] + (xs[min(f + 1, len(xs) - 1)] - xs[f]) * (k - f)

N = 20000
rnd = random.Random(2024)
# What subway riders and businesses pay the TTC, as a share of its central value, one draw for both lines (one TTC
# revenue): fares and the commuter lots' fees at the published figures' error (grade A: the TTC's revenue, in 2026
# dollars); advertising and rents at grade B (the TTC's, split between the lines by boardings, an estimate). Its own
# stream, so the draws below are those they were before. Used by the net public costs and the breakdowns below.
trnd = random.Random(2027)
ttc_f = {q: [ln(trnd, S[g]) for _ in range(N)] for q, g in (("fares", "A"), ("lots", "A"), ("ads", "B"))}
def nonpub(key, i):
    """What riders pay (fares, and Line 1's 1950s construction paid from them) and the TTC's own revenue, drawn."""
    X = d[key]
    if key not in ("l1", "l2"):
        return X["nonpublic_ry"]
    anc = X["pay_detail_ry"]["op_ancillary"]
    return (X["nonpublic_ry"] - anc) * ttc_f["fares"][i] + anc * ttc_f["ads"][i]
sims = {k: {"hist": [], "repl": [], "net_hist": [], "net_repl": []} for k in USE}
ratio_sims = {"l2_h401_hist": [], "l2_h401_repl": [], "l1_h401_hist": [], "gdvp_h401_hist": [], "l2_h401_net": [], "l1_h401_net": []}
dvp_om = 15.0 * 6 * mto * 2
tripf = {"h401": [], "gdvp": []}
# each draw's budget by part, $ per rider-year (the report's breakdown tables: construction, renewal, operations, other)
part_sims = {k: {"con": [], "ren": [], "ops": [], "oth": []} for k in USE}
for i in range(N):
    res = {}
    for key in ("l1", "l2"):
        L = d[key]
        u = USE[key]
        k = TRIPS_PER_RIDER_YEAR / (L["boardings_M"] * M)
        a = {x: L["annual_M"][x] * M for x in ("amort_hist", "amort_repl", "trains", "atc", "other_sogr", "opex")}
        f = {x: ln(rnd, S[u[x]]) for x in a}
        f["opex"] *= ln(rnd, LINE_SHARE_SIGMA)
        fb = ln(rnd, BOARD_SIGMA)
        common = sum(a[x] * f[x] for x in ("trains", "atc", "other_sogr", "opex"))
        # "other", per rider-year, each part at its grade (model.py grades_M): the Special Constables are in the TTC's
        # budget (B), health care and fire partly estimated (C), the Toronto Police's share estimated (D)
        o = L["other_ry"]
        sc = L["special_constables_M"] * M * TRIPS_PER_RIDER_YEAR / (L["boardings_M"] * M)
        oth = (sc * ln(rnd, S["B"]) + (o["health"] + o["fire"]) * ln(rnd, S["C"])
               + (o["police"] - sc) * ln(rnd, S["D"])) / fb
        hist = (common + a["amort_hist"] * f["amort_hist"]) * k / fb + oth
        repl = (common + a["amort_repl"] * f["amort_repl"]) * k / fb + oth
        res[key] = (hist, repl)
        for q, v in (("con", a["amort_hist"] * f["amort_hist"]), ("ren", sum(a[x] * f[x] for x in ("trains", "atc", "other_sogr"))),
                     ("ops", a["opex"] * f["opex"])):
            part_sims[key][q].append(v * k / fb)
        part_sims[key]["oth"].append(oth)
    for key in ("h401", "gdvp"):
        R = d[key]
        u = USE[key]
        a = {x: R["annual_M"][x] * M for x in ("amort_hist", "amort_repl", "rehab", "om")}
        f = {x: ln(rnd, S[u[x]]) for x in ("amort_hist", "amort_repl", "rehab")}
        if "amort_hist_ends" in u:  # the 401: the widening's reported sections (B) and its two estimated ends (D)
            ends = R["hist_items"][-1]["real_M"] * M / (R["hist_cost_M"] * M) * a["amort_hist"]
            f["amort_hist"] = ((a["amort_hist"] - ends) * f["amort_hist"] + ends * ln(rnd, S[u["amort_hist_ends"]])) / a["amort_hist"]
        if key == "gdvp":
            om = (a["om"] - dvp_om) * ln(rnd, S[u["om_gardiner"]]) + dvp_om * ln(rnd, S[u["om_dvp"]])
        else:
            om = a["om"] * ln(rnd, S[u["om"]])
        ts0 = R["truck_share"]
        ts = min(0.3, ts0 * ln(rnd, S[u["trucks"]]))
        seg_km = 27 if key == "h401" else 33
        trip = min(seg_km, R["trip_km"] * ln(rnd, S[u["trip"]]))
        tripf[key].append(trip / R["trip_km"])
        scale = (trip / R["trip_km"]) / (ln(rnd, S[u["occ"]]) * ln(rnd, S[u["vkm"]])) * (1 + 1.5 * ts0) / (1 + 1.5 * ts)
        k = R["k"]  # $/rider-year per $ of annual cost, at central inputs
        cur = a["rehab"] * f["rehab"] + om
        # "other", each part at its grade (model.py grades_M): health care and fire C, police and overhead D
        o = R["other_ry"]
        oth = ((o["health"] + o["fire"]) * ln(rnd, S["C"]) + (o["police"] + o["overhead"]) * ln(rnd, S["D"])) * scale
        res[key] = ((cur + a["amort_hist"] * f["amort_hist"]) * k * scale + oth,
                    (cur + a["amort_repl"] * f["amort_repl"]) * k * scale + oth)
        for q, v in (("con", a["amort_hist"] * f["amort_hist"]), ("ren", a["rehab"] * f["rehab"]), ("ops", om)):
            part_sims[key][q].append(v * k * scale)
        part_sims[key]["oth"].append(oth)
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

mc = {k: {b: summ(v[b]) for b in v} for k, v in sims.items()}
for key in ("l1", "l2", "h401", "gdvp"):
    mc[key]["hist"]["central"] = d[key]["ry"]["total_hist"]
    mc[key]["repl"]["central"] = d[key]["ry"]["total_repl"]
for key in ("l1", "l2", "h401", "gdvp"):
    mc[key]["net_hist"]["central"] = d[key]["net_public_ry"]["hist"]
    mc[key]["net_repl"]["central"] = d[key]["net_public_ry"]["repl"]
# Use and footprint (the "at a glance" tiles), from the same input errors. Own random stream, so the cost simulation
# above is unchanged. Subways: boardings are counted (BOARD_SIGMA); passenger-km add the trip length; CO2 takes the
# error of the subway's energy per car-km from the City's inventory (KWH_SIGMA).
# Roads: passenger-km are counted vehicle-km x occupancy; trips add the trip length; CO2 is car-km x fuel use
# (back-tested) x 2.31 kg/L. Per rider-year = per year / (trips / TRIPS_PER_RIDER_YEAR).
urnd = random.Random(2025)
GLANCE = ("trips_M", "pkm_B", "co2_t", "co2_kg_ry")
usage_sims = {k: {q: [] for q in GLANCE} for k in USE}
for _ in range(N):
    for key in ("l1", "l2"):
        L = d[key]
        trips = L["boardings_M"] * ln(urnd, BOARD_SIGMA)
        co2 = L["co2_t"] * ln(urnd, S["kwh_city"])
        for q, v in zip(GLANCE, (trips, trips * L["trip_km"] * ln(urnd, S["trip_len"]) / 1000, co2, co2 * 1e3 / (trips * M / TRIPS_PER_RIDER_YEAR))):
            usage_sims[key][q].append(v)
    for key in ("h401", "gdvp"):
        R = d[key]
        u = USE[key]
        ts0 = R["truck_share"]
        ts = min(0.3, ts0 * ln(urnd, S[u["trucks"]]))
        vkm = R["vkm_B"] * ln(urnd, S[u["vkm"]])
        pkm = vkm * (1 - ts) * R["occupancy"] * ln(urnd, S[u["occ"]])
        trip = min(27 if key == "h401" else 33, R["trip_km"] * ln(urnd, S[u["trip"]]))
        trips = pkm * 1000 / trip
        co2 = R["co2_cars_t"] * (vkm / R["vkm_B"]) * (1 - ts) / (1 - ts0) * ln(urnd, S["fuel"])
        for q, v in zip(GLANCE, (trips, pkm, co2, co2 * 1e3 / (trips * M / TRIPS_PER_RIDER_YEAR))):
            usage_sims[key][q].append(v)
# Each corridor's average trip (passenger-km / trips), draw by draw.
for key in ("l1", "l2", "h401", "gdvp"):
    usage_sims[key]["trip_km"] = [p * 1000 / t for p, t in zip(usage_sims[key]["pkm_B"], usage_sims[key]["trips_M"])]
# The two subways together and the two expressways together (the report's combined glance chart): each draw's sum, so
# the pair's range is narrower than the sum of its corridors' ranges. Also the average trip (passenger-km / trips).
for pair, keys in (("subways", ("l1", "l2")), ("expressways", ("h401", "gdvp"))):
    tot = {q: [sum(xs) for xs in zip(*(usage_sims[k][q] for k in keys))] for q in ("trips_M", "pkm_B", "co2_t")}
    usage_sims[pair] = {
        **tot,
        "co2_kg_ry": [c * 1e3 / (t * M / TRIPS_PER_RIDER_YEAR) for c, t in zip(tot["co2_t"], tot["trips_M"])],
        "trip_km": [p * 1000 / t for p, t in zip(tot["pkm_B"], tot["trips_M"])],
    }
mc["usage"] = {k: {q: summ(v) for q, v in qs.items()} for k, qs in usage_sims.items()}

# All-in cost per trip: the simulated total, plus the traveller's own vehicle and parking. Drivers' car costs
# (model.py: CAA's Ontario figures for four cars, Toronto fuel prices and the GTA's average insurance premium) are
# grade C; TTC commuter lots C. A driver's own costs scale with the trip length drawn in the cost simulation.
# A driver's parking space is drawn from the inputs model.py builds it from, each at its own error, rather than as one
# grade-D factor on the total (which allowed costs no mix of spaces can reach): where drivers park (PARK_MIX, an
# assumption: each type's share times a grade-D factor, then rescaled to add to one), what each type of space costs
# (VTPI's US figures grade C, the Altus Group's Toronto figure for downtown underground grade B), the share of each
# type's cost drivers pay (PARK_PAID) and the share of the spaces that are the City's (PARK_PUBLIC), both assumptions,
# drawn at grade D's error on their log-odds, so that a share stays between 0 and 1 (for a small share, about the same
# as grade D's error on the share itself). Green P's cost and fee per space are published and held fixed.
PK = d["parking"]
PARK_GRADE = {"suburban_surface": "C", "urban_surface": "C", "urban_structure": "C", "cbd_underground": "B"}
park_rnd = random.Random(2028)  # (its own stream)

def share_draw(rnd, p, s):
    """A share p (0-1) with error s on its log-odds."""
    if p <= 0 or p >= 1:
        return p
    return 1 / (1 + math.exp(-(math.log(p / (1 - p)) + rnd.gauss(0, s))))

def park_draw(key):
    """One draw of a road's destination parking, as factors on model.py's central values: the City's spaces (their
    cost and fees, both in proportion to their share), the private spaces' cost, and the fees drivers pay for them."""
    mix, sy, paid, pub0 = d[key]["parking"]["mix"], PK["space_year"], PK["paid"], PK["public"][key]
    w = {t: v * ln(park_rnd, S["D"]) for t, v in mix.items()}
    w = {t: v / sum(w.values()) for t, v in w.items()}
    c = {t: sy[t] * ln(park_rnd, S[PARK_GRADE[t]]) for t in mix}
    p = {t: share_draw(park_rnd, paid[t], S["D"]) for t in mix}
    pub = share_draw(park_rnd, pub0, S["D"])
    cost0, paid0 = sum(mix[t] * sy[t] for t in mix), sum(mix[t] * sy[t] * paid[t] for t in mix)
    return {"pub": pub / pub0, "priv": (1 - pub) * sum(w[t] * c[t] for t in mix) / ((1 - pub0) * cost0),
            "fees": (1 - pub) * sum(w[t] * c[t] * p[t] for t in mix) / ((1 - pub0) * paid0)}

PARK_CENTRAL = {"pub": 1.0, "priv": 1.0, "fees": 1.0}
allin = {}
# each draw's parking (subways: a factor on the commuter lots; roads: park_draw()'s factors) and factor on the car's
# costs (car: trip length x its grade), for the breakdowns below
own_f = {k: {"park": [], "car": []} for k in ("l1", "l2", "h401", "gdvp")}
for key in ("l1", "l2", "h401", "gdvp"):
    P = d[key]["parking"]["ry"]
    lo, hi = [], []
    for i, pub in enumerate(sims[key]["hist"]):
        if key in tripf:
            f = tripf[key][i]
            own = d[key]["private_ry"]
            R = d["trip_funding"][key]["ry"]
            pf = park_draw(key)
            park = R["park_from_pub"] * pf["pub"] + (R["park_fees_priv"] + R["park_free"]) * pf["priv"]
            g = ln(urnd, S["C"])
            own_f[key]["park"].append(pf)
            own_f[key]["car"].append(f * g)
            lo.append((pub + own["marginal"] * f * g + park) / TRIPS_PER_RIDER_YEAR)
            hi.append((pub + own["full"] * f * g + park) / TRIPS_PER_RIDER_YEAR)
        else:
            gp = ln(urnd, S["C"])
            own_f[key]["park"].append(gp)
            v = (pub + P * gp) / TRIPS_PER_RIDER_YEAR
            lo.append(v)
            hi.append(v)
    allin[key] = {"lo": summ(lo), "hi": summ(hi)}
mc["allin_trip"] = allin

# The breakdowns of the report's trip-funding charts and tables (trip-funding-charts.typ fund()), draw by draw, $ per
# rider-year. Drawn: the subway's fares, commuter lot fees, advertising and rents (ttc_f, as in the net public costs),
# the transfers' share of the fare with the fares (the same revenue); the budget by part (as simulated above); parking and the car's costs (as in the all-in
# cost above, so the all-in ranges are the same); the drivers' fuel taxes with the car's costs (the rates are
# published, the fuel a trip burns is not); and the roads' parking fees, from the same parking draw (park_draw()): the
# City's fees move with its share of the spaces, the private fees with the private spaces' cost and the shares drivers
# pay. Taxes are what is left of the public costs after the money that goes back into
# the corridor (model.py trip_funding); the drivers' fuel taxes and Green P's surplus go to general revenue ("gen"); the
# roads' "free" parking is what is left of the private spaces' cost after their fees. The pairs (Lines 1 + 2, the 401 + the
# Gardiner-DVP) are each draw's rider-year-weighted average, a road journey's parking counted once (fund-avg()); the
# journeys factor itself is held at its central value (its own range is in the report's @journeys table).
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
        fa, la, aa = (ttc_f[q][i] if i is not None else 1.0 for q in ("fares", "lots", "ads"))
        fares, lots, ads = R["fares"] * fa, R["park_fees_pub"] * la, R["ads_rents"] * aa
        b["p3"] += pub  # (the TTC's commuter lots, in "other" as in fund())
        b.update({
            "fare": fares, "lots": lots, "direct": fares + lots, "ext": ads,
            "tax": corridor + pub - fares - lots - ads, "budget": corridor + pub, "allin": corridor + pub,
            "transfers": (PJ - R["fares"]) * fa,
            "_fa": fa,  # (for the pair's transfers)
        })
        return b
    gc = own_f[key]["car"][i] if i is not None else 1.0
    pf = own_f[key]["park"][i] if i is not None else PARK_CENTRAL
    run = R["running"] * gc
    fuel_tax = R["fuel_taxes"] * gc
    pub = R["park_from_pub"] * pf["pub"]
    fees_pub = R["park_fees_pub"] * pf["pub"]
    priv = (R["park_fees_priv"] + R["park_free"]) * pf["priv"]  # the private spaces' cost
    fees_priv = min(priv, R["park_fees_priv"] * pf["fees"])  # (a share of it: never more, but kept safe)
    fuel_share = X["fuel_per_km"] / X["running_per_km"]
    # the public parking fees pay for the public spaces; their surplus, and the fuel taxes, go to general revenue
    # (model.py trip_funding: not spent on the corridor, so not counted against it)
    fee_park = min(fees_pub, pub)
    b.update({
        "tax": corridor + pub - fee_park,
        "budget": corridor, "fuel": run * fuel_share, "upkeep": run * (1 - fuel_share),
        "fees": fee_park + fees_priv, "direct": run + fee_park + fees_priv, "ext": priv - fees_priv,
        "car": run, "park": pub + priv, "allin": corridor + pub + run + priv,
        "own": (X["private_ry"]["full"] - X["private_ry"]["marginal"]) * gc,
        # the all-in with the rest of owning a car (the report's cost charts: the dashed extension's range)
        "allin_own": corridor + pub + run + priv + (X["private_ry"]["full"] - X["private_ry"]["marginal"]) * gc,
        "gen": fuel_tax + fees_pub - fee_park,
        # (for the pairs' averages)
        "_short": pub - fee_park, "_surplus": fees_pub - fee_park,
    })
    return b

def bsumm(xs, central):
    return {**summ(xs), "central": central}

mc["breakdown"] = {}
for key in ("l1", "l2", "h401", "gdvp"):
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
        # the transfers: what is left of a whole journey's fare after the subway's (fund-avg()), all of it the same
        # revenue's
        if q == "transfers":
            fares = sum(wk * d["trip_funding"][k]["ry"]["fares"] for wk, k in zip(w, keys)) / sum(w)
            return max(0.0, PJ - fares * fj) * bs[0]["_fa"]
        def v(b):
            x = b[q]
            if road and q in ("park", "ext", "fees"):
                x /= fj
            if road and q in ("tax", "allin", "allin_own", "direct", "gen"):
                x -= (1 - 1 / fj) * {"tax": b["_short"], "direct": b["fees"], "allin": b["park"], "allin_own": b["park"],
                                     "gen": b["_surplus"]}[q]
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

# what the tests suggest about specific central values (reported, not applied)
hints = {
    "subway_share_bias": T["mode_share"]["bias"],
    "subway_share_if_corrected": 0.36 / T["mode_share"]["bias"],
    "fleet_bias": T["fleet"]["bias"],
    "occupancy_2022": 1.085,
    "trip_implied": trip_implied, "trip_ratio_us": r_us,
    "dvp_om_city_2024": 0.4e6 * to24(2015) / M, "dvp_om_rule_M": dvp_om / M,
}

# 80% factors for the tiles that need no simulation. Road capacity: the HCM lane capacity at the top (with occupancy's
# error); traffic leaving a queue flows 6-10% below it (Hall & Agyemang-Duah), so the low end takes 10% off.
z80 = 1.2816
factors = {"road_time": math.exp(z80 * S["road_time"]), "occupancy": math.exp(z80 * S["occupancy"]), "queue_discharge": 0.90}
out = {"factors": factors, "tests": TESTS, "pool": POOL, "pool_c_ex_om": POOL_C_EX_OM, "sigma_used": S, "use": USE, "mc": mc, "N": N, "xcheck": xcheck, "hints": hints,
       "flyvbjerg": FLYV, "line_share_sigma": LINE_SHARE_SIGMA, "board_sigma": BOARD_SIGMA}
write_output("backtest", out, doc=__doc__, reads=["model", "subway_trips", "ramps", "sources/backtest/"])

# ---------------------------------------------------------------- console summary
for t in TESTS:
    print(f"{t['key']:11s} {t['grade']} n={t['n']} sigma={t['sigma']:.2f} (×{math.exp(t['sigma']):.2f}) bias×{t['bias']:.2f}  ",
          ", ".join(f"{c['ratio']:.2f}" for c in t["cases"]))
print("pool", {k: round(v, 2) for k, v in POOL.items()})
print("xcheck", {k: round(v, 1) for k, v in xcheck.items()})
print("trip implied", {k: round(v, 1) for k, v in trip_implied.items()}, round(r_us, 3))
for k in ("l1", "l2", "h401", "gdvp"):
    for b in ("hist", "repl", "net_hist"):
        s_ = mc[k][b]
        print(k, b, f"central {s_['central']:.0f}  p10 {s_['p10']:.0f}  p50 {s_['p50']:.0f}  p90 {s_['p90']:.0f}  p05 {s_['p05']:.0f} p95 {s_['p95']:.0f}")
print({k: {kk: round(vv, 1) for kk, vv in v.items()} for k, v in mc["ratios"].items()})
print("P(L2>401)", mc["p_l2_gt_h401_hist"], "P(GDVP>401)", mc["p_gdvp_gt_h401_hist"])
