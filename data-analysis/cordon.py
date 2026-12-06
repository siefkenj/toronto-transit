"""The subway cordon counts by hour (2016, with the hours after 8 p.m. estimated), shared by hourly.py, trips.py and
subway_trips.py. A library: it writes no output and reads only sources/hourly/.
"""
import csv
from collections import defaultdict

HOURS = list(range(24))

# ---------------------------------------------------------------- subways: Central Area cordon counts, by hour
# GTHA Cordon Count Program, Toronto, from DMG's Cordon Count Data Retrieval System (CCDRS): subway passengers
# crossing each screenline by 15 minutes, counted by the TTC (sources/hourly/ccdrs-{2016,1998}-subway-15min.csv).
# Line 2: Central Area Cordon East (1035, the Don River: Broadview - Castle Frank), one station from its busiest
# stretch; also the cordon west (1014, Bathurst), which trips.py averages with it.
# Line 1: Central Area Cordon North (1058), both branches together (Yonge and University). Its single busiest stretch,
# southbound below Bloor-Yonge, also carries riders who transfer there and is not counted on the cordon.
# 2016: counted 6-20 h. Its 15-minute counts add up exactly to the published 6-9 h, 15-18 h and 6-19 h totals
# (sources/hourly/cc2016_toronto_{am,pm,13}.csv), checked below. Left at 2016 levels (pre-pandemic), like the roads.
SUBWAY_2016_TO_2024 = 1.0
SCREENS = {"l1": "1058", "l2": "1035", "l2_west": "1014"}
def ccdrs(year):
    """{screenline + I/O: {15-minute end time (hhmm): subway passengers}}; a screenline's directions with no subway
    (the Don's north and south crossings) add nothing."""
    rows = list(csv.reader(open(f"sources/hourly/ccdrs-{year}-subway-15min.csv")))
    hdr = [x.lower() for x in rows[1]]
    s, e, p = hdr.index("sline"), hdr.index("endtime"), hdr.index("subway_oc1")
    out = defaultdict(lambda: defaultdict(float))
    for r in rows[2:]:
        if r:
            out[r[s]][int(r[e])] += float(r[p])
    return out

def by_hour(q):
    """Hourly totals (h:00-h+1:00) for the hours whose four quarter-hours were all counted with subway riders."""
    v = [None] * 24
    for h in HOURS:
        ends = [h * 100 + m for m in (15, 30, 45, 100)]
        if all(q.get(t, 0) > 0 for t in ends):
            v[h] = sum(q[t] for t in ends)
    return v

C16, C98 = ccdrs(2016), ccdrs(1998)
for per, (a, b) in (("am", (6, 9)), ("pm", (15, 18)), ("13", (6, 19))):
    pub = list(csv.reader(open(f"sources/hourly/cc2016_toronto_{per}.csv", encoding="latin-1")))
    col = [i for i, x in enumerate(pub[0]) if "SUBWAY" in x.upper()][0]
    for r in pub[1:]:
        if r[1] in C16:
            got = sum(v for t, v in C16[r[1]].items() if a * 100 < t <= b * 100)
            assert abs(got - float(r[col])) < 1, (r[1], per, got, r[col])

# After 8 p.m. (ESTIMATE), until the subway closes at about 1:30 a.m.:
# 8-9 p.m.: the 2016 count for 7-8 p.m. × the 1998 count's ratio of 8-9 p.m. to 7-8 p.m. at the same screenline and
#   direction (1998 is the last count with subway riders after 8 p.m.; they were counted until 9 p.m.). 1998 has no
#   count at the Don (1035), so Line 2 there takes Bathurst's (1014) ratio, the same line.
# 9 p.m. on: the 8-9 p.m. rate × the TTS 2016's subway trips (trips with at least one subway or RT link, expanded) that
#   start in each hour ÷ those starting 8-9 p.m. (DMG, TTS 2016, transit cross-tabulation, start time × links on the
#   TTC subway/RT; sources/hourly/tts2016-start-time-by-n-subway.csv). A survey of trip starts in both directions,
#   so the same fall for each direction.
# Hour 1 is the rate while open (until 1:30). Closed 1:30-6 h: none.
SUBWAY_CLOSED = [1.5, 6]
EVENING_HOURS = [20, 21, 22, 23, 0, 1]
def tts_subway():
    """Subway trips by start hour (0-23), the survey's 4:00-27:59 day folded onto the clock."""
    v = [0.0] * 24
    for r in csv.reader(open("sources/hourly/tts2016-start-time-by-n-subway.csv")):
        if len(r) == 6 and r[0].isdigit():
            v[int(r[0]) // 100 % 24] += sum(float(x) for x in r[2:])
    return v
TTS = tts_subway()

def evening(counted, screen98, d):
    q = by_hour(C98[screen98 + d])
    ratio = q[20] / q[19]
    v = [None] * 24
    v[20] = counted[19] * ratio
    for h in EVENING_HOURS[1:]:
        v[h] = v[20] * TTS[h] / TTS[20]
    return v, ratio

DIRS = {"l1": ("southbound (inbound)", "northbound (outbound)"), "l2": ("westbound (inbound)", "eastbound (outbound)"),
        "l2_west": ("eastbound (inbound)", "westbound (outbound)")}
SCREEN98 = {"l1": "1058", "l2": "1014", "l2_west": "1014"}
def screenline(key):
    out = {"screenline": SCREENS[key], "dirs": {}, "estimated": {}, "ratio_1998": {}}
    for name, d in zip(DIRS[key], "IO"):
        counted = [None if x is None else x * SUBWAY_2016_TO_2024 for x in by_hour(C16[SCREENS[key] + d])]
        out["dirs"][name] = counted
        out["estimated"][name], out["ratio_1998"][name] = evening(counted, SCREEN98[key], d)
    return out

SUB = {k: screenline(k) for k in SCREENS}
