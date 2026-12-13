"""The subway cordon counts by hour (2016, with the hours after 8 p.m. estimated), shared by hourly.py, trips.py and
subway_trips.py. A library: it writes no output and reads only sources/hourly/.
"""
import csv
from collections import defaultdict

HOURS = list(range(24))

# ---------------------------------------------------------------- subways: Central Area cordon counts, by hour
# GTHA Cordon Count Program, Toronto, from DMG's Cordon Count Data Retrieval System (CCDRS): subway passengers
# crossing each screenline by 15 minutes, counted by the TTC (sources/hourly/ccdrs-{2016,1998}-subway-15min.csv).
# Line 2: Central Area Cordon East (1035, the Don River: Broadview - Castle Frank), two stations east of its busiest
# link (Sherbourne to Bloor-Yonge); also the cordon west (1014, Bathurst), whose morning count into downtown is set
# aside (below).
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

# ---------------------------------------------------------------- the morning count into downtown at Bathurst
# The count at Bathurst (1014) has 12,984 riders eastbound in its busiest morning hour. The TTC's own figure for the
# same stretch in the same year is about 22,500 an hour eastbound into St George, two stations east, on a section it
# calls "approaching capacity" (ttc-2018-crowding, p.7); Bathurst and Spadina stations cannot add 9,500 riders in an
# hour.
# The reason the count is set aside is in the count itself: its trains. The file counts the trains crossing as well
# as their riders (subway1), and in that hour 14 trains crossed eastbound at Bathurst, against 26 westbound at the Don
# (the schedule has about 25 an hour): about half the service ran, and the trains that came carried about 930 riders
# each, close to full. The quarter-hours swing with the trains: 1,950 riders on 2 trains, 5,866 on 6, 1,658 on 2 (the
# Don's run 4,229, 4,375, 4,917, 5,160, 4,958). The count is of one spring weekday, and that morning's service into
# downtown was not a typical morning's (trains_in_hour, below).
# What this does not settle (so the count as counted stays in the ranges: subway_trips.py, trips.py):
#   - Over the counted hours (6-20 h) Bathurst has 5% fewer riders into downtown than out, where the north cordon has
#     15% more and the Don 23% more. A disrupted morning explains part of that, but the 1998 count at Bathurst, on a
#     morning of regular service (its trains column has 120-132 an hour from 7 to 10 a.m., which reads as cars: 20-22
#     six-car trains), has the same pattern: 9% fewer riders in than out over 7-21 h (the north cordon: 10% more), and
#     13,627 in its busiest morning hour in against 15,280 in its busiest evening hour out (count_1998, below). Part
#     of the shortfall may be a lasting feature of the count there, not of that morning.
#   - The TTC's 22,500 is its published figure for the morning rush hour, not a count that can be opened; its figure
#     at the other end of the line (22,200 into Yonge) is in line with the Don's 19,536 two stations out.
# So the morning count into downtown at Bathurst is not used in the central figures (ASSUMPTION for what replaces it):
#   - a day's riders across Bathurst are twice its outbound direction (day_total), as many riders leaving as entering.
#     This is the high choice: it adds 15,800 riders to the 206,800 counted, 11,500 of them through the estimated
#     evening (more riders leave downtown after 8 p.m. than enter it) and 4,300 through the counted hours;
#   - Line 2's trips are spread over the day by the Don's count alone (trips.py), and the survey is scaled to the Don
#     alone in the morning (subway_trips.py).
AM_INBOUND_SET_ASIDE = ("l2_west",)


def open_share(h):
    """The part of hour h the subway runs."""
    a, b = SUBWAY_CLOSED
    return 1 - max(0.0, min(h + 1, b) - max(h, a))


def direction_days(key):
    """Riders a day in each direction (inbound, outbound): the counted hours and the estimated evening."""
    D = SUB[key]
    return [sum((d[h] if d[h] is not None else (e[h] or 0.0)) * open_share(h) for h in HOURS)
            for d, e in zip(D["dirs"].values(), D["estimated"].values())]


def day_total(key, as_counted=False):
    """Riders crossing a screenline in a day, both directions. Where the morning count into downtown is set aside
    (Bathurst), twice the outbound direction, unless as_counted."""
    i, o = direction_days(key)
    return 2 * o if key in AM_INBOUND_SET_ASIDE and not as_counted else i + o


def evening_part(key):
    """The estimated part (after 8 p.m.) of day_total(key)."""
    est = [sum((e[h] or 0.0) * open_share(h) for h in HOURS) for e in SUB[key]["estimated"].values()]
    return 2 * est[1] if key in AM_INBOUND_SET_ASIDE else sum(est)


def quarter_hours(key):
    """Riders crossing a screenline in each quarter-hour of the day, both directions (96 values, from midnight): the
    15-minute counts from 6 a.m. to 8 p.m., and each estimated evening hour spread evenly over its open quarters."""
    D, q = SUB[key], [0.0] * 96
    for (name, d), e, io in zip(D["dirs"].items(), D["estimated"].values(), "IO"):
        counted = C16[SCREENS[key] + io]
        for h in HOURS:
            for i, m in enumerate((15, 30, 45, 100)):
                start = h + i / 4
                if d[h] is not None:
                    q[4 * h + i] += counted[h * 100 + m] * SUBWAY_2016_TO_2024
                elif e[h] is not None and not SUBWAY_CLOSED[0] <= start < SUBWAY_CLOSED[1]:
                    q[4 * h + i] += e[h] / 4
    return q


def busiest_60_minutes(key):
    """(the busiest clock hour, the busiest 60 minutes starting on any quarter-hour): riders, both directions."""
    q = quarter_hours(key)
    return max(sum(q[4 * h:4 * h + 4]) for h in HOURS), max(sum(q[i:i + 4]) for i in range(93))


def trains_in_hour(key, h, io="I"):
    """Trains counted crossing a screenline in clock hour h of the 2016 count (the file's subway1 column), inbound
    unless io is "O"."""
    rows = list(csv.reader(open("sources/hourly/ccdrs-2016-subway-15min.csv")))
    hdr = [x.lower() for x in rows[1]]
    s, e, n = hdr.index("sline"), hdr.index("endtime"), hdr.index("subway1")
    ends = {h * 100 + m for m in (15, 30, 45, 100)}
    return sum(float(r[n]) for r in rows[2:] if r and r[s] == SCREENS[key] + io and int(r[e]) in ends)


def in_out_counted(key):
    """Riders into downtown ÷ riders out of it over the hours counted in 2016 (6-20 h)."""
    i, o = ([x for x in d if x is not None] for d in SUB[key]["dirs"].values())
    return sum(i) / sum(o)


def count_1998(key):
    """The same screenline in the 1998 count (7-21 h; none at the Don): riders in ÷ out over the hours counted in both
    directions, and the busiest hour in before noon and out after it."""
    i, o = (by_hour(C98[SCREENS[key] + d]) for d in "IO")
    both = [h for h in HOURS if i[h] is not None and o[h] is not None]
    return {"in_out": sum(i[h] for h in both) / sum(o[h] for h in both), "hours": [both[0], both[-1] + 1],
            "am_peak_in": max(i[h] for h in both if h < 12), "pm_peak_out": max(o[h] for h in both if h >= 12)}
