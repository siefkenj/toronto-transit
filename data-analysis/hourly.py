"""People per hour through key points of each corridor, by hour of an average weekday, in each direction.

Writes data-analysis/output/hourly.json. The report reads it for each corridor's maximum capacity and for the roads'
peaks against their HCM capacity (section "Road Capacity and Queues"); trips.py reads its subway cordon counts for
the subways' trips by hour. Data are in sources/hourly/ and sources/road-volumes/ (text in sources/text/).

No agency publishes hourly flows at these points, so each series combines a published daily or period total
at the point with an hourly shape measured there or nearby. Grades say which part is which.

All inputs are from before 2020, so that pandemic-era travel (2020-2024) does not distort the pattern: the flows
describe a typical pre-pandemic weekday (1998-2016 data), not 2024. One thing is the usage year's (model.py): the
people in each car, so that a road's capacity in people is set beside trips counted at the same occupancy.
"""
import csv
import datetime
from collections import defaultdict

from common import cvs_series, read_output, write_output

HOURS = list(range(24))

def norm(xs):
    s = sum(xs)
    return [x / s for x in xs]

def avg(*series):
    return [sum(v) / len(v) for v in zip(*series)]

# ---------------------------------------------------------------- expressway occupancy by hour
# GTHA Cordon Count (dmg-cordon-2022-trends, Table 10), expressways, persons per vehicle, peak and counter-peak
# directions averaged. 2016: 6-10 h 1.13; 10-15 h 1.175; 15-19 h 1.165; outside 6-19 h no counts, 1.17 assumed.
# 2022: 6-10 h 1.07; 10-15 h 1.085; 15-19 h 1.09; outside 6-19 h the 13-hour average, 1.085.
# The count of the usage year's occupancy is used (model.py: 2016's while the roads' own counts are used, to 2019;
# 2022's after), so people per hour here and trips per year in the model rest on the same people per car.
PPV = {2016: (1.13, 1.175, 1.165, 1.17), 2022: (1.07, 1.085, 1.09, 1.085)}
PPV_DAY = {2016: 1.155, 2022: 1.085}  # 6-19 h
PPV_YEAR = 2016 if read_output("model")["usage_year"]["road_basis"] == "counted" else 2022
def ppv(h):
    am, mid, pm, other = PPV[PPV_YEAR]
    if 6 <= h < 10:
        return am
    if 10 <= h < 15:
        return mid
    if 15 <= h < 19:
        return pm
    return other

def people(veh, truck_share):
    """Cars carry ppv(h) people, trucks one."""
    return [v * ((1 - t) * ppv(h) + t) for h, v, t in zip(HOURS, veh, truck_share)]

# ---------------------------------------------------------------- Highway 401, Weston Road - Highway 400
# Daily: AADT 416,500 in 2016 (wiki-401, MTO volume table; 2021: 424,600), the busiest point on the corridor.
# Average day = 0.90 x average weekday (the model's factor, back-tested against the 407 ETR at ±4%).
# Hour by hour: the 401 flow model's section from Weston Rd to Hwy 400 (flow401.py: MTO's 2016 volumes section by
# section, the MTO Commercial Vehicle Survey's 2012 weekday hourly counts at Milton and Whitby at its ends, and the
# City's ramp counts between them). Range: the model run from either end alone.
# Trucks: the MTO stations' hourly pattern (cvs_series in common.py reads them), rescaled so the day averages MTO's
# own truck share for this section (10% in 2016; flow401.py reads it from MTO's volume table).
FLOW = read_output("flow401")
H401_TRUCKS = FLOW["point"]["truck"]
h401_weekday = 416_500 / 0.90
assert abs(FLOW["point"]["weekday"] - h401_weekday) < 1, "flow401's point is not hourly.py's"
H401_SITES = {"eastbound": ("ON0032", "ON0034"), "westbound": ("ON0033", "ON0034W")}
FLOW_DIR = {"eastbound": "EB", "westbound": "WB"}


def h401_flows(variant):
    out = {}
    for direction, sites in H401_SITES.items():
        truck_ratio = avg(*([t / v for t, v in zip(cvs_series(s, "Tot_Tru"), cvs_series(s, "Tot_Veh"))] for s in sites))
        veh = FLOW["point"]["vehicles"][variant][FLOW_DIR[direction]]
        day_share = sum(v * r for v, r in zip(veh, truck_ratio)) / sum(veh)
        ts = [r * H401_TRUCKS / day_share for r in truck_ratio]
        out[direction] = {"vehicles": veh, "people": people(veh, ts)}
    return out


H401 = h401_flows("blend")

# ---------------------------------------------------------------- Gardiner Expressway and Don Valley Parkway
# Daily: weekday volumes from the City's 2015 tolling study (toronto-83671-road-pricing-2015, p. 1), split evenly by
# direction, at three points:
#   east of Highway 427: 228,000, the ten-lane section (five each way), the corridor's busiest point. It lies upstream
#     of the corridor's bottleneck, where the road narrows to three lanes each way east of the Humber.
#   west of Spadina Ave: 164,000 on three lanes each way, the elevated downtown section: the bottleneck.
#   DVP north of Bloor St / Bayview Ave: 110,000 on three lanes each way.
# Hourly shape: the City's April 2001 counts of the Gardiner's main lanes at Islington Ave, express and collectors
# (sources/road-volumes/toronto-svc-gardiner-mainline-2001-15min.csv), the weekdays averaged: eastbound is the
# inbound commute, westbound the outbound. Weekdays counted: eastbound express 5 and collectors 2; westbound
# collectors 5, but express only 1 (its count ran Saturday to Monday), so the westbound shape leans on one Monday. The DVP has no usable count (the City's 1997 main-lane counts hold only
# overnight hours), so it takes the Gardiner's, inbound = southbound. Trucks: the model's 5%, flat.
# Range: the 401's shape at Milton (MTO CVS 2012: ON0032 eastbound, the inbound commute, and ON0033 westbound).
def weekday_hours(ids):
    """Weekday vehicles by hour, the counts' average weekdays added (each count one carriageway)."""
    tot = [0.0] * 24
    for cid in ids:
        byday = defaultdict(lambda: [0] * 24)
        n = defaultdict(int)
        for r in GARDINER_2001:
            if r["count_id"] == cid:
                t = datetime.datetime.fromisoformat(r["time_start"])
                byday[t.date()][t.hour] += int(r["volume_15min"] or 0)
                n[t.date()] += 1
        days = [d for d in byday if d.weekday() < 5 and n[d] >= 96]
        for h in HOURS:
            tot[h] += sum(byday[d][h] for d in days) / len(days)
    return tot


GARDINER_2001 = list(csv.DictReader(open("sources/road-volumes/toronto-svc-gardiner-mainline-2001-15min.csv")))
ISLINGTON = {"inbound": norm(weekday_hours(["346025", "350924"])), "outbound": norm(weekday_hours(["350894", "350742"]))}
MILTON = {"inbound": norm(cvs_series("ON0032")), "outbound": norm(cvs_series("ON0033"))}


def borrowed(day, inbound, outbound, shape=ISLINGTON):
    out = {}
    for direction, side in ((inbound, "inbound"), (outbound, "outbound")):
        veh = [day / 2 * x for x in shape[side]]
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

# ---------------------------------------------------------------- subways: Central Area cordon counts, by hour
# cordon.py: the TTC's 2016 counts of subway riders crossing the Central Area cordon by hour, 6-20 h, and the hours
# after 8 p.m. estimated from the 1998 count and the TTS 2016.
from cordon import SUB, SUBWAY_2016_TO_2024, SUBWAY_CLOSED, TTS, busiest_60_minutes  # noqa: E402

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
ROAD_CAP = {"h401": hcm(100, 8, H401_TRUCKS, PPV_DAY[PPV_YEAR]),
            **{k: hcm(90, P["lanes"], 0.05, PPV_DAY[PPV_YEAR]) for k, P in GPOINTS.items()}}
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
    "l1": {"label": "Line 1, both branches entering downtown", **SUB["l1"], "capacity": CAP["l1"]},
    "l2": {"label": "Line 2, crossing the Don River", **SUB["l2"], "capacity": CAP["l2"]},
    "l2_west": {"label": "Line 2, crossing Bathurst St", **SUB["l2_west"]},
    "tts_subway_trips": TTS,
    "subway_closed": SUBWAY_CLOSED,
    "subway_scale": SUBWAY_2016_TO_2024,
    "road_capacity": ROAD_CAP,
    "ppv_year": PPV_YEAR,
}
# The busiest clock hour and the busiest 60 minutes starting on any quarter-hour, riders both directions (cordon.py):
# trips.py's peak is the busiest clock hour, and at the north cordon and the Don no 60 minutes are busier.
for k in ("l1", "l2", "l2_west"):
    out[k]["busiest_hour_both"], out[k]["busiest_60_minutes_both"] = busiest_60_minutes(k)
out["subway_scaled"] = False
out["h401"]["lanes"] = 8
for k in ("h401", *GPOINTS):
    out[k]["peak"] = max(max(v) for v in out[k]["dirs"].values())
    out[k]["peak_veh_lane"] = max(max(v) for v in out[k]["vehicles"].values()) / out[k]["lanes"]
    out[k]["peak_share_of_capacity"] = out[k]["peak_veh_lane"] / ROAD_CAP[k]["veh_lane"]
    out[k]["day_veh_lane"] = out[k]["daily_vehicles"] / 2 / out[k]["lanes"]
for k in ("l1", "l2"):
    out[k]["peak"] = max(max(x for x in v if x is not None) for v in out[k]["dirs"].values())

# ---------------------------------------------------------------- maximum capacity, both directions (the tables of 2.1)
# Roads: twice what the busier direction passes at its peak, when it is queued (each direction can pass as much;
# @road-capacity). Range: the peak under the other hourly shapes (the 401: the flow model from either end alone; the
# Gardiner and the DVP: the 401's shape at Milton).
def busier_peak(flows):
    return max(max(v["people"]) for v in flows.values())
ALT = {"h401": [h401_flows(v) for v in ("upstream", "downstream")],
       **{k: [borrowed(P["day"], *P["flows"].keys(), shape=MILTON)] for k, P in GPOINTS.items()}}
for k in ("h401", *GPOINTS):
    alt = [busier_peak(f) for f in ALT[k]] + [out[k]["peak"]]
    out[k]["peak_range"] = [min(alt), max(alt)]
    out[k]["capacity_both"] = 2 * out[k]["peak"]
    out[k]["capacity_both_range"] = [2 * x for x in out[k]["peak_range"]]
# Subways: both tracks, each at the line's capacity: its published figure (Line 1's the TTC's scheduled capacity at
# 25.5 trains an hour). Each line's range runs down to what the a.m.-peak trains of its 2024 schedule carry at the
# same people per train (model.py's capacity_trains): about 21 trains an hour on Line 1 and 23 on Line 2. The figure
# used is the top of its range: the range only runs down from it.
# capacity_range is one track. It is not on the footing of Line 1's "capacity" above (56,000: the two branches that
# enter downtown side by side, one direction, beside the count at the north cordon); the report reads capacity_both
# and capacity_both_range, which are both two tracks.
_M = read_output("model")
for k in ("l1", "l2"):
    out[k]["capacity_range"] = sorted([_M[k]["capacity_trains"], _M[k]["capacity"]])
for k in ("l1", "l2"):
    out[k]["capacity_both"] = 2 * _M[k]["capacity"]
    out[k]["capacity_both_range"] = [2 * x for x in out[k]["capacity_range"]]
write_output("hourly", out, doc=__doc__, reads=["flow401", "model", "sources/hourly/", "sources/road-volumes/"])

for k in ("l1", "l2", "h401", *GPOINTS):
    o = out[k]
    print(k, o["label"], "peak/h one way", round(o["peak"]), "capacity both ways", round(o["capacity_both"]))
