"""People per hour through the busiest point of each corridor, by hour of an average weekday, in each direction.

Writes hourly.json, which line2-vs-401-cost-per-rider.typ reads (section "Through the day"). Run after model.py.
Data are in sources/hourly/ (text in sources/text/).

No agency publishes hourly flows at these points, so each series combines a published daily or period total
at the busiest point with an hourly shape measured somewhere similar. Grades say which part is which.

All inputs are from before 2020, so that pandemic-era travel (2020-2024) does not distort the pattern: the flows
describe a typical pre-pandemic weekday (2012-2016 data), not 2024.
"""
import csv
import json
from collections import defaultdict

HOURS = list(range(24))

def norm(xs):
    s = sum(xs)
    return [x / s for x in xs]

def avg(*series):
    return [sum(v) / len(v) for v in zip(*series)]

# ---------------------------------------------------------------- expressway occupancy by hour
# GTHA Cordon Count 2016 (dmg-cordon-2022-trends, Table 10, 2016 rows), expressways, persons per vehicle,
# peak and counter-peak directions averaged: 6-10 h 1.13; 10-15 h 1.175; 15-19 h 1.165.
# Outside 6-19 h no counts: 1.17 assumed.
def ppv(h):
    if 6 <= h < 10:
        return 1.13
    if 10 <= h < 15:
        return 1.175
    if 15 <= h < 19:
        return 1.165
    return 1.17

def people(veh, truck_share):
    """Cars carry ppv(h) people, trucks one."""
    return [v * ((1 - t) * ppv(h) + t) for h, v, t in zip(HOURS, veh, truck_share)]

# ---------------------------------------------------------------- Highway 401, Weston Road - Highway 400
# Daily: AADT 416,500 in 2016 (wiki-401, MTO volume table; 2021: 424,600), the busiest point on the corridor.
# Average day = 0.90 x average weekday (the model's factor, back-tested against the 407 ETR at ±4%).
# Hourly shape: MTO Commercial Vehicle Survey, modelled 2012 weekday hourly counts (mto-cvs-hourly-401.json; field
# descriptions in mto-cvs-field-descriptions.txt) at the two 401 stations nearest Toronto that have data: east of James Snow
# Parkway, Milton (ON0032 EB, ON0033 WB) and east of Thickson Road, Whitby (ON0034 EB, ON0034W WB). The Toronto
# stations (ON0115/0116 at Hwy 400, ON0139/0140 at Kennedy) carry no counts.
cvs = {f["attributes"]["Site_ID"]: f["attributes"] for f in json.load(open("sources/hourly/mto-cvs-hourly-401.json"))["features"]}

def cvs_series(site, prefix):
    a = cvs[site]
    return [a[k] for k in a if k.startswith(prefix)][:24]  # first 24 fields: weekday hours 00-01 ... 23-24

h401_weekday = 416_500 / 0.90
H401 = {}
for direction, sites in (("eastbound", ("ON0032", "ON0034")), ("westbound", ("ON0033", "ON0034W"))):
    shape = avg(*(norm(cvs_series(s, "Tot_Veh")) for s in sites))
    truck_ratio = avg(*([t / v for t, v in zip(cvs_series(s, "Tot_Tru"), cvs_series(s, "Tot_Veh"))] for s in sites))
    veh = [h401_weekday / 2 * x for x in shape]
    # trucks: the stations' hourly pattern, rescaled so the day averages the model's 8% for this stretch
    day_share = sum(v * r for v, r in zip(veh, truck_ratio)) / sum(veh)
    ts = [r * 0.08 / day_share for r in truck_ratio]
    H401[direction] = {"vehicles": veh, "people": people(veh, ts)}

# ---------------------------------------------------------------- Gardiner Expressway, east of Highway 427
# Daily: 228,000 vehicles per weekday east of Highway 427 (toronto-83671-road-pricing-2015, p. 1), the busiest point
# of the Gardiner-DVP: the ten-lane section (five each way). (Downtown at Spadina Ave: 164,000; the DVP north of
# Bloor: 110,000.) Split evenly by direction.
# Hourly shape: no pre-2020 hourly count of the Gardiner is published (the City's open-data counts of its main lanes
# start in 2022), so it borrows the 401's at Milton (MTO CVS 2012), where eastbound is likewise the inbound commute
# into Toronto (ON0032) and westbound the outbound (ON0033). Trucks: the model's 5%, flat.
gard_weekday = 228_000
GARD = {}
for direction, site in (("eastbound (inbound)", "ON0032"), ("westbound (outbound)", "ON0033")):
    veh = [gard_weekday / 2 * x for x in norm(cvs_series(site, "Tot_Veh"))]
    GARD[direction] = {"vehicles": veh, "people": people(veh, [0.05] * 24)}
# For the text only (pandemic-era, not plotted): the City's own count of the Gardiner's downtown westbound lanes near
# Spadina, 9-11 Aug 2022 (toronto-svc-2022-gardiner-dvp-15min.csv), which shows the flat afternoon of a queue.
wb22 = [0.0] * 24
wb_days = set()
for r in csv.DictReader(open("sources/hourly/toronto-svc-2022-gardiner-dvp-15min.csv")):
    if r["count_id"] in ("2871362", "2871364", "2871366"):
        wb22[int(r["time_start"][11:13])] += float(r["volume_15min"])
        wb_days.add(r["time_start"][:10])
wb22 = [v / len(wb_days) for v in wb22]

# ---------------------------------------------------------------- subways: Central Area cordon counts, 2016
# GTHA Cordon Count Program, Toronto 2016 (sources/hourly/cc2016_toronto_{am,pm,13}.csv):
# subway passengers crossing each screenline, counted by the TTC, for 6-9 h, 15-18 h and 6-19 h.
# Line 2: Central Area Cordon East (the Don River: Broadview - Castle Frank), one station from its busiest stretch.
# Line 1: Central Area Cordon North, both branches together (Yonge and University). Its single busiest stretch,
# southbound below Bloor-Yonge, also carries riders who transfer there and is not counted on the cordon.
# Left at 2016 levels (pre-pandemic), like the road flows.
SUBWAY_2016_TO_2024 = 1.0
def cordon(screen):
    out = {}
    for per in ("am", "pm", "13"):
        rows = list(csv.reader(open(f"sources/hourly/cc2016_toronto_{per}.csv", encoding="latin-1")))
        col = [i for i, x in enumerate(rows[0]) if "SUBWAY" in x.upper()][0]
        for r in rows[1:]:
            if r[1] in (screen + "I", screen + "O"):
                out[(r[1][-1], per)] = float(r[col])
    return out

def periods(c, d):
    am, pm, day = c[(d, "am")], c[(d, "pm")], c[(d, "13")]
    s = SUBWAY_2016_TO_2024
    # hourly averages over each counted period; 9-15 h and 18-19 h are what the 13-hour count leaves (7 hours)
    return {"am": am / 3 * s, "pm": pm / 3 * s, "midday": (day - am - pm) / 7 * s, "am_total": am * s,
            "pm_total": pm * s, "day_total": day * s}

def steps(p):
    """Hourly values from period averages, 6-19 h only (none counted outside)."""
    v = [None] * 24
    for h in range(6, 19):
        v[h] = p["am"] if h < 9 else p["pm"] if 15 <= h < 18 else p["midday"]
    return v

c2, c1 = cordon("1035"), cordon("1058")
SUB = {
    "l2": {"westbound (inbound)": periods(c2, "I"), "eastbound (outbound)": periods(c2, "O")},
    "l1": {"southbound (inbound)": periods(c1, "I"), "northbound (outbound)": periods(c1, "O")},
}

# ---------------------------------------------------------------- capacity, people per hour per direction
# Roads: the Highway Capacity Manual's capacity of a basic freeway segment (HCM 7th ed., TRB 2022, ch. 12): the
# highest flow a lane sustains for 15 minutes, c = 2,200 + 10 x (FFS - 50) passenger cars/h/lane (FFS in mi/h,
# at most 2,400), reached at a density of 45 cars per mile per lane. Below c, speed stays near the free-flow speed
# (FFS); at c it has fallen to c / 45. A truck counts as 2 cars on level ground (f_HV = 1 / (1 + P_T)).
# FFS = posted limit + 10 km/h (ASSUMPTION; HCM estimates FFS from ramp density and lane geometry).
# The user's criterion, the most cars a road carries while moving at >= 80% of the speed limit, gives the same
# number here: the speed at capacity (c / 45) is above 80% of the limit on both roads, so the curve never drops that
# low until the flow breaks down into a queue. After breakdown, the queue discharges 6-10% below c (Hall and
# Agyemang-Duah 1991, QEW detector data), and a point inside the queue passes even less.
MPH = 1.609344
def hcm(limit_kmh, lanes, truck_share, occupancy=1.085):
    ffs = (limit_kmh + 10) / MPH
    c_pc = min(2400.0, 2200 + 10 * (ffs - 50))
    speed_cap = c_pc / 45 * MPH
    veh = c_pc / (1 + truck_share) * lanes  # vehicles per hour, one direction
    return {"limit": limit_kmh, "ffs_kmh": limit_kmh + 10, "c_pc_lane": c_pc, "speed_at_capacity": speed_cap,
            "eighty_pct_limit": 0.8 * limit_kmh, "criterion_met": speed_cap >= 0.8 * limit_kmh, "lanes": lanes,
            "veh_lane": c_pc / (1 + truck_share), "veh": veh, "people": veh * ((1 - truck_share) * occupancy + truck_share)}

ROAD_CAP = {"h401": hcm(100, 8, 0.08, 1.16), "gdvp": hcm(90, 5, 0.05, 1.16)}  # ≈8 lanes each way at Weston Rd; 5 east of Hwy 427
CAP = {
    "l1": 2 * 28_000,  # two branches, each scheduled for 28,000 an hour (wiki-line1)
    "l2": 26_000,  # wiki-line2; ≈33,000 with automatic train control
    "h401": ROAD_CAP["h401"]["people"],
    "gdvp": ROAD_CAP["gdvp"]["people"],
}

out = {
    "hours": HOURS,
    "h401": {"label": "Highway 401, Weston Rd – Hwy 400", "dirs": {d: v["people"] for d, v in H401.items()},
             "vehicles": {d: v["vehicles"] for d, v in H401.items()}, "daily_vehicles": h401_weekday,
             "daily_people": sum(sum(v["people"]) for v in H401.values()), "capacity": CAP["h401"]},
    "gdvp": {"label": "Gardiner Expressway east of Hwy 427", "dirs": {d: v["people"] for d, v in GARD.items()},
             "vehicles": {d: v["vehicles"] for d, v in GARD.items()}, "daily_vehicles": gard_weekday,
             "daily_people": sum(sum(v["people"]) for v in GARD.values()), "capacity": CAP["gdvp"]},
    "l1": {"label": "Line 1, both branches entering downtown", "dirs": {d: steps(p) for d, p in SUB["l1"].items()},
           "periods": SUB["l1"], "capacity": CAP["l1"]},
    "l2": {"label": "Line 2, crossing the Don River", "dirs": {d: steps(p) for d, p in SUB["l2"].items()},
           "periods": SUB["l2"], "capacity": CAP["l2"]},
    "subway_scale": SUBWAY_2016_TO_2024,
    "road_capacity": ROAD_CAP,
    "gardiner_2022_wb_day": sum(wb22), "gardiner_2022_plateau_veh_lane": sum(wb22[14:19]) / 5 / 3,
    "gardiner_2022_days": sorted(wb_days),
}
out["subway_scaled"] = False
for k in ("h401", "gdvp"):
    out[k]["peak"] = max(max(v) for v in out[k]["dirs"].values())
    out[k]["sixteen_h_people"] = sum(sum(v[6:19]) for v in out[k]["dirs"].values())
for k in ("l1", "l2"):
    out[k]["peak"] = max(max(x for x in v if x is not None) for v in out[k]["dirs"].values())
    out[k]["sixteen_h_people"] = sum(p["day_total"] for p in out[k]["periods"].values())
json.dump(out, open("hourly.json", "w"), indent=1)

for k in ("l1", "l2", "h401", "gdvp"):
    o = out[k]
    print(k, o["label"], "peak/h", round(o["peak"]), "6-19h people", round(o["sixteen_h_people"]), "cap/dir", round(o["capacity"]))
