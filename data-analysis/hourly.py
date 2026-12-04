"""People per hour through key points of each corridor, by hour of an average weekday, in each direction.

Writes data-analysis/output/hourly.json, which report/toronto-transit-report.typ reads (section "Through the day").
Data are in sources/hourly/ (text in sources/text/).

No agency publishes hourly flows at these points, so each series combines a published daily or period total
at the busiest point with an hourly shape measured somewhere similar. Grades say which part is which.

All inputs are from before 2020, so that pandemic-era travel (2020-2024) does not distort the pattern: the flows
describe a typical pre-pandemic weekday (2012-2016 data), not 2024.
"""
import csv
from collections import defaultdict

from common import cvs_series, read_output, write_output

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
# (cvs_series in common.py reads them.)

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

# ---------------------------------------------------------------- Gardiner Expressway and Don Valley Parkway
# Daily: weekday volumes from the City's 2015 tolling study (toronto-83671-road-pricing-2015, p. 1), split evenly by
# direction, at three points:
#   east of Highway 427: 228,000, the ten-lane section (five each way), the corridor's busiest point. It lies upstream
#     of the corridor's bottleneck, where the road narrows to three lanes each way east of the Humber.
#   west of Spadina Ave: 164,000 on three lanes each way, the elevated downtown section: the bottleneck.
#   DVP north of Bloor St / Bayview Ave: 110,000 on three lanes each way.
# Hourly shape: no pre-2020 hourly count of either road is published (the City's open-data counts of their main lanes
# start in 2022), so all three borrow the 401's at Milton (MTO CVS 2012), where eastbound is likewise the inbound
# commute into Toronto (ON0032) and westbound the outbound (ON0033). The inbound direction is eastbound on the
# Gardiner and southbound on the DVP. Trucks: the model's 5%, flat. Like the 401's, these are borrowed shapes: they say
# how large each road's volume is against its capacity, not in which hours it reaches capacity (the speeds do that).
def borrowed(day, inbound, outbound):
    out = {}
    for direction, site in ((inbound, "ON0032"), (outbound, "ON0033")):
        veh = [day / 2 * x for x in norm(cvs_series(site, "Tot_Veh"))]
        out[direction] = {"vehicles": veh, "people": people(veh, [0.05] * 24)}
    return out

GPOINTS = {
    "g427": {"label": "Gardiner east of Hwy 427", "day": 228_000, "lanes": 5,
             "flows": borrowed(228_000, "eastbound (inbound)", "westbound (outbound)")},
    "gspa": {"label": "Gardiner west of Spadina Ave", "day": 164_000, "lanes": 3,
             "flows": borrowed(164_000, "eastbound (inbound)", "westbound (outbound)")},
    "dvp": {"label": "DVP north of Bloor St", "day": 110_000, "lanes": 3,
            "flows": borrowed(110_000, "southbound (inbound)", "northbound (outbound)")},
}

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

# Outside the counted hours (ESTIMATE): from 7 p.m. until the subway closes at about 1:30 a.m., each direction's
# counted midday rate (its hourly average over 9-15 h and 18-19 h), scaled hour by hour by how the 401's traffic at
# Milton falls from its own midday average (MTO CVS 2012: ON0032 eastbound, the inbound commute, for the inbound
# direction; ON0033 westbound for the outbound). A borrowed shape: no evening count of the subway is published.
# Hour 1 is the rate while open (until 1:30). Closed 1:30-6 h: none.
SUBWAY_CLOSED = [1.5, 6]
MIDDAY_HOURS = [9, 10, 11, 12, 13, 14, 18]
EVENING_HOURS = [19, 20, 21, 22, 23, 0, 1]
def evening(p, site):
    shape = norm(cvs_series(site, "Tot_Veh"))
    ref = sum(shape[h] for h in MIDDAY_HOURS) / len(MIDDAY_HOURS)
    v = [None] * 24
    for h in EVENING_HOURS:
        v[h] = p["midday"] * shape[h] / ref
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

# ≈8 lanes each way on the 401 at Weston Rd; on the Gardiner-DVP, the lanes at each counted point
ROAD_CAP = {"h401": hcm(100, 8, 0.08, 1.16), **{k: hcm(90, P["lanes"], 0.05, 1.16) for k, P in GPOINTS.items()}}
CAP = {
    "l1": 2 * read_output("model")["l1"]["capacity"],  # two branches, each scheduled for 28,000 an hour (model.py)
    "l2": read_output("model")["l2"]["capacity"],  # 25.5 trains an hour × 1,000 a train in 2016 (model.py)
    **{k: ROAD_CAP[k]["people"] for k in ROAD_CAP},
}

out = {
    "hours": HOURS,
    "h401": {"label": "Highway 401, Weston Rd – Hwy 400", "dirs": {d: v["people"] for d, v in H401.items()},
             "vehicles": {d: v["vehicles"] for d, v in H401.items()}, "daily_vehicles": h401_weekday,
             "daily_people": sum(sum(v["people"]) for v in H401.values()), "capacity": CAP["h401"]},
    **{k: {"label": P["label"], "dirs": {d: v["people"] for d, v in P["flows"].items()},
           "vehicles": {d: v["vehicles"] for d, v in P["flows"].items()}, "daily_vehicles": P["day"], "lanes": P["lanes"],
           "daily_people": sum(sum(v["people"]) for v in P["flows"].values()), "capacity": CAP[k]}
       for k, P in GPOINTS.items()},
    "l1": {"label": "Line 1, both branches entering downtown", "dirs": {d: steps(p) for d, p in SUB["l1"].items()},
           "periods": SUB["l1"], "capacity": CAP["l1"],
           "estimated": {d: evening(p, site) for (d, p), site in zip(SUB["l1"].items(), ("ON0032", "ON0033"))}},
    "l2": {"label": "Line 2, crossing the Don River", "dirs": {d: steps(p) for d, p in SUB["l2"].items()},
           "periods": SUB["l2"], "capacity": CAP["l2"],
           "estimated": {d: evening(p, site) for (d, p), site in zip(SUB["l2"].items(), ("ON0032", "ON0033"))}},
    "subway_closed": SUBWAY_CLOSED,
    "subway_scale": SUBWAY_2016_TO_2024,
    "road_capacity": ROAD_CAP,
}
out["subway_scaled"] = False
out["h401"]["lanes"] = 8
for k in ("h401", *GPOINTS):
    out[k]["peak"] = max(max(v) for v in out[k]["dirs"].values())
    out[k]["peak_veh_lane"] = max(max(v) for v in out[k]["vehicles"].values()) / out[k]["lanes"]
    out[k]["peak_share_of_capacity"] = out[k]["peak_veh_lane"] / ROAD_CAP[k]["veh_lane"]
    out[k]["day_veh_lane"] = out[k]["daily_vehicles"] / 2 / out[k]["lanes"]
    out[k]["sixteen_h_people"] = sum(sum(v[6:19]) for v in out[k]["dirs"].values())
for k in ("l1", "l2"):
    out[k]["peak"] = max(max(x for x in v if x is not None) for v in out[k]["dirs"].values())
    out[k]["sixteen_h_people"] = sum(p["day_total"] for p in out[k]["periods"].values())

# ---------------------------------------------------------------- ranges for the peak hour (the "at a glance" tile)
# Roads: the peak comes from a counted daily volume and an hourly shape borrowed from the MTO stations at Milton
# (ON0032 EB, ON0033 WB) and Whitby (ON0034 EB, ON0034W WB). Range: the peak with each station's shape alone, in the
# same direction pairing (the 401's central shape averages the two; the Gardiner-DVP's uses Milton's).
STATIONS = {"in": ("ON0032", "ON0034"), "out": ("ON0033", "ON0034W")}
def peak_people(day, truck_share, site_in, site_out):
    best = 0.0
    for site in (site_in, site_out):
        veh = [day / 2 * x for x in norm(cvs_series(site, "Tot_Veh"))]
        best = max(best, max(people(veh, [truck_share] * 24)))
    return best
def peak_people_both(day, truck_share, site_in, site_out):
    """The busiest hour with both directions added."""
    flows = [people([day / 2 * x for x in norm(cvs_series(s, "Tot_Veh"))], [truck_share] * 24) for s in (site_in, site_out)]
    return max(a + b for a, b in zip(*flows))
for k, day, ts in (("h401", h401_weekday, 0.08), *((k, P["day"], 0.05) for k, P in GPOINTS.items())):
    alt = [peak_people(day, ts, a, b) for a, b in zip(STATIONS["in"], STATIONS["out"])]
    out[k]["peak_range"] = [min(alt + [out[k]["peak"]]), max(alt + [out[k]["peak"]])]
    # Both directions (the "at a glance" tiles): the busiest hour of the two added, with the same alternative shapes.
    # Capacity, both directions: twice what the busier direction passes at its peak, when it is queued (each
    # direction can pass as much), with its range.
    both = max(sum(v[h] for v in out[k]["dirs"].values()) for h in HOURS)
    alt = [peak_people_both(day, ts, a, b) for a, b in zip(STATIONS["in"], STATIONS["out"])]
    out[k]["peak_both"] = both
    out[k]["peak_both_range"] = [min(alt + [both]), max(alt + [both])]
    out[k]["capacity_both"] = 2 * out[k]["peak"]
    out[k]["capacity_both_range"] = [2 * x for x in out[k]["peak_range"]]
# The expressways together (the 401 at Weston Rd and the Gardiner east of Hwy 427): both roads, both directions, added
# hour by hour, and the busiest such hour (not each road's own peak, which may fall in another hour). Range: each
# station pairing's shape applied to both roads.
def both_roads(h401_flows, g427_flows):
    return max(sum(f[h] for f in h401_flows + g427_flows) for h in HOURS)
central = both_roads(list(out["h401"]["dirs"].values()), list(out["g427"]["dirs"].values()))
alt = []
for a, b in zip(STATIONS["in"], STATIONS["out"]):
    flows = lambda day, ts: [people([day / 2 * x for x in norm(cvs_series(s, "Tot_Veh"))], [ts] * 24) for s in (a, b)]
    alt.append(both_roads(flows(h401_weekday, 0.08), flows(GPOINTS["g427"]["day"], 0.05)))
out["expressways_peak_both"] = central
out["expressways_peak_both_range"] = [min(alt + [central]), max(alt + [central])]
# Subways: the cordon counts give only period totals, at points that are not the lines' busiest stretches, so the
# chart's "peak" is the busiest period's hourly average there (6-9 a.m. or 3-6 p.m.). The tile shows instead the
# TTC's counted peak-hour riders on each line's busiest stretch, with their ranges (model.py: Line 1 28,000-30,000
# south of Bloor-Yonge; Line 2 about 22,200-23,000 into Yonge and St George, 2016).
_M = read_output("model")
for k in ("l1", "l2"):
    out[k]["peak_range"] = [out[k]["peak"], out[k]["peak"]]
    out[k]["peak_published"] = _M[k]["peak_riders"]
    out[k]["peak_published_range"] = _M[k]["peak_riders_range"]
    out[k]["capacity_one_track"] = _M[k]["capacity"]
    out[k]["cordon_peak_share"] = out[k]["peak"] / out[k]["capacity"]
# Capacity ranges: roads from the HCM capacity down to the flow out of a queue (in the report); Line 1's is the TTC's
# scheduled figure; Line 2's runs from its a.m.-peak trains × Line 1's people per train (model.py) to its published
# figure.
out["l1"]["capacity_range"] = [_M["l1"]["capacity"], _M["l1"]["capacity"]]
out["l2"]["capacity_range"] = sorted([_M["l2"]["capacity_trains"], _M["l2"]["capacity"]])
# Both directions (the "at a glance" tiles). The TTC publishes the busy direction's peak-hour load only (the a.m.
# rush); the other direction at that hour is ESTIMATED from the cordon count's a.m. period at each line's point: the
# outbound riders per inbound rider (Line 1 ≈0.44, Line 2 ≈0.23). Capacity: both tracks, each the line's capacity.
for k in ("l1", "l2"):
    inbound, outbound = SUB[k].values()
    r = outbound["am"] / inbound["am"]
    out[k]["counter_ratio_am"] = r
    out[k]["peak_both"] = out[k]["peak_published"] * (1 + r)
    out[k]["peak_both_range"] = [x * (1 + r) for x in out[k]["peak_published_range"]]
    out[k]["capacity_both"] = 2 * out[k]["capacity_one_track"]
    out[k]["capacity_both_range"] = [2 * x for x in out[k]["capacity_range"]]
# Usable spare capacity (the "at a glance" tiles): room a traveller can count on whichever direction they choose, so
# the room left in the busier direction at the peak (room in the other direction alone does not count). Given as
# capacity_usable = peak throughput (both directions) + that room. Subways: the busy direction's capacity less its
# published peak load (none when above it: Line 1 runs over its scheduled capacity); range from the capacity's.
# Roads: the busy direction is queued at the peak (@road-capacity), so none.
for k in ("l1", "l2"):
    o = out[k]
    room = lambda cap: max(0.0, cap - o["peak_published"])
    o["capacity_usable"] = o["peak_both"] + room(o["capacity_one_track"])
    o["capacity_usable_range"] = sorted(o["peak_both"] + room(c) for c in o["capacity_range"])
for k in ("h401", *GPOINTS):
    out[k]["capacity_usable"] = out[k]["peak_both"]
    out[k]["capacity_usable_range"] = out[k]["peak_both_range"]
out["expressways_capacity_usable"] = out["expressways_peak_both"]
out["expressways_capacity_usable_range"] = out["expressways_peak_both_range"]
write_output("hourly", out, doc=__doc__, reads=["sources/hourly/"])

for k in ("l1", "l2", "h401", *GPOINTS):
    o = out[k]
    print(k, o["label"], "peak/h", round(o["peak"]), "6-19h people", round(o["sixteen_h_people"]), "cap/dir", round(o["capacity"]))
