"""Each subway line's average trip, fitted to the riders the TTC counted crossing the Central Area cordon.

No average trip is published for either line. What is counted is how many riders cross three points on a weekday
(the GTHA Cordon Count, 2016; cordon.py): Line 1 entering downtown from the north on both branches, and Line 2 at the
Don River and at Bathurst St. How many trips cross a point depends on how far trips go: the longer they are, the more
of them pass any point in the middle of the line.

The same year on both sides. The counts are of one spring weekday in 2016, before the Line 1 extension to Vaughan
opened (December 2017), so they are matched with the TTC's 2016 station usage on the 2016 network
(sources/text/subway-ridership-2016.txt). The TTC's 2019 table is 11% higher at the same stations on both lines, and
19% higher on Line 1 with the extension's six stations. What is fitted to 2016 is then carried to today's line (the
2019 station usage, with the extension), as below.
    How far the two tables can be set side by side is not known, and the trip length rests on it. The TTC's annual
    subway passenger count rose 4.6% from 2016 to 2019, the extension's riders included (ANNUAL_PASSENGERS), not 11%.
    The 2019 table and the annual count agree with the TTC's 2024 line counts (the 2019 table × 2024's passengers ÷
    2019's gives 671,000 and 437,000 a weekday against the 669,000 and 438,000 published); the 2016 table is 6% lower
    than the same step back from 2019 gives. The rise is across the board (26-27 of each line's 31-32 stations), so
    it may be growth, a change in how the stations were counted, or both; nothing here tells them apart. Fewer trips
    against the same counted crossings mean longer trips: with 2016's line trips 6% higher (USAGE_LEVEL, what the
    annual count implies), the average trip is 6% shorter on Line 1 and 4% on Line 2 (trip_km_annual_level, one of
    the alternatives below). The 2016 table as published stays the central basis: it is the TTC's figure for the
    year of the count.

Estimate 1, a model of trips between stations. The trips between each pair of a line's stations come from a doubly
constrained gravity model (as trips.py's peak-hour check): T_ij = a_i b_j P_i P_j exp(-beta d_ij), with P each
station's weekday usage ÷ 2 (riders entering and leaving; a trip that changes lines counts on each), d the distance
along the line (OpenStreetMap station positions, scaled to the route length) and a, b set so each station's trips add
up. beta, how fast trips thin out with distance, is set so the model's trips on the 2016 stations cross the cordon as
often as was counted. Line 1: the north cordon. Line 2: the average of the Don and Bathurst (whose count is taken on
either side of Bathurst station, so the two are averaged). The same beta on today's stations gives today's average
trip (fit_km); on Line 1 the extension's riders travel farther, so it is longer than 2016's (fit_km_2016).
    Bathurst: the morning count into downtown there is set aside (cordon.py: 14 trains crossed in its busiest hour
    against 26 at the Don, and it is far below the TTC's own figure for the stretch), so a day's riders across
    Bathurst are twice its outbound direction. That is the high choice (7.7% above the count), and the 1998 count
    there has fewer riders in than out as well; the count as counted is one of the alternatives.

Estimate 2, the survey. The TTS 2016's subway trips station to station (sub_on × sub_off;
sources/hourly/tts2016-sub-on-by-sub-off*.csv, the whole day and by trip start time) do not rest on the gravity
model. The survey puts more riders across the cordon than were counted in the peaks and fewer off-peak, so each
period's trips are scaled to the period's count (tts_scaled). A trip is surveyed by when it starts and counted when
it crosses the cordon, about a quarter-hour later, so each period is compared with the count a quarter-hour on
(LAG_QUARTERS). On Line 1 the scaled survey then accounts for about 10% fewer trips than the 2016 station usage; the
rest cannot cross the cordon, and are taken to be as long as the survey's own trips that do not cross it (low: one
stop, 1 km). On Line 2 it accounts for as many trips as the station usage has (0.05% more), so there is no rest and
"one stop long" changes nothing there. This is a 2016 trip (survey_km_2016); it is lengthened for today's line by the
model's factor (survey_km: extension_factor, today's stations ÷ 2016's at the model's fitted trip). That factor
depends on the trip it is worked out at (carried(): 1.065 at the survey's shorter Line 1 trip against the model's
1.095), and nothing after 2017 checks it; the survey carried at its own trip is one of the alternatives.
    Routes: a trip runs along Lines 3-2-1-4 in that order. Between two Line 1 stations it stays on Line 1 unless
    riding Line 2 between two of Bloor-Yonge, St George and Spadina is shorter by more than the changes cost
    (CHANGE_KM each): Line 1 is a U, and from Eglinton to St Clair West nobody rides around through Union.

The trip used (trip_km) is the average of the two estimates. Its range (trip_km_range: low, central, high) is the
lowest and highest of the other defensible bases (trip_km_alternatives): either estimate alone; each Line 2 count
alone; the count at Bathurst as counted; the estimated evening a quarter lower or higher; the survey compared with
the count at the same clock time or half an hour on; the survey scaled to the day's count only; the uncounted trips
one stop long; the survey's own trips as reported, without scaling to the counts; 2016's line trips at the level the
TTC's annual passenger count implies; the survey carried to today's line at its own trip; and the trip at which the
model matches each of the TTC's busiest-hour figures (the check below), Line 2's into St George included. The range
is not symmetric: on Line 1 the TTC's busiest hour and the survey as reported both point to longer trips than the
cordon count does.
    Each end of the range is a single case, the most extreme of the list (trip_km_range_set_by names them), not a
    measured error: Line 1's top is the busiest-hour match alone (the next highest alternative is 0.4 km lower), and it
    moves from 7.4 to 8.0 km across the TTC's own 28,000-30,000. The alternatives change one thing at a time; two at
    once (the survey alone with 2016's trips at the annual count's level, say) fall outside the range.

Check (backtest.py, test trip_len): the TTC's own counts of the busiest hour, each against the model on the 2016
stations at the 2016 trip, spread over the day by the cordon's hourly shape: Line 1 southbound below Bloor-Yonge
(28,000-30,000 an hour) and Line 2 westbound into Bloor-Yonge (about 22,200) (ttc-2018-crowding,
ttc-2019-line1-capacity). For each, the trip length at which the model matches the count.
    Line 2 eastbound into St George (about 22,500) is not a test of the trip length (tests_trip: false). No hourly
    shape counted there can be used: the cordon's morning count at Bathurst has only 12,984 in its busiest hour on the
    same stretch (cordon.py). Spread by the Don's shape, from the other side of downtown, the model gives 25,200, 12%
    above the TTC's figure (Bathurst's own shape would put it far below).
    The count is also given as the share of the day's riders the model needs in the busiest hour to match it
    (needed_share: 9.9%). That it lies between Line 1's counted share (9.0%) and the Don's (11.1%) is a loose check:
    any trip from about 6.4 to 7.7 km would pass it, so it does not confirm the trip. The trip that matches the count
    by the Don's shape is in the alternatives, and sets Line 2's low end.

Line 1 - Line 2 transfers (linked_trips.py, the report's journeys): the survey's share of line trips that are one
half of a change between the lines, applied to the 2019 line trips (central). Low: cut by the survey's largest
overstatement at the cordon, the survey scaled to the 2016 station usage. High: a rider changing lines at Bloor-Yonge,
St George or Spadina is counted on both lines' platforms there (TTC 2019 station usage), so the transfers are at most
the smaller of each station's two platform counts.
    The share depends on what a change of trains is taken to cost (CHANGE_KM, an assumption), which decides how many
    Line 1 trips cut across on Line 2: from 20.3% of line trips with none cutting across to 25.2% at 0.5 km a change
    (transfers.by_change_km, share_no_cut, share_range). The low and high above span 20.2% to 24.7%, so they cover it
    but for the 0.5 km case, which the platform counts rule out.
"""
import csv
import functools
import json
import math
import re

from common import write_output
from cordon import (AM_INBOUND_SET_ASIDE, SUB, count_1998, day_total, direction_days, evening_part, in_out_counted,
                    quarter_hours, trains_in_hour)

LENGTH_KM = {"l1": 38.4, "l2": 26.2}  # route length (model.py checks it is the same)
LINE = {"l1": "1", "l2": "2"}

usage = {"1": [], "2": []}  # the 2019 weekday station usage, each line's stations in order
for r in csv.DictReader(open("sources/station-usage/ttc-subway-station-usage-2019.csv")):
    usage[r["line"]].append((r["station"], int(r["usage"])))


def usage_2016():
    """{line: {station: weekday usage}} from the TTC's 2016 table (the text of its PDF): two columns, Lines 1 and 3 on
    the left and Lines 2 and 4 on the right, each line headed by its number, name and customer-trips."""
    out, cur, heads = {}, [None, None], {}
    for raw in open("sources/text/subway-ridership-2016.txt", encoding="utf-8"):
        for m in re.finditer(r"(\S.*?)\s+(\d{1,3}(?:,\d{3})+)(?=\s{2,}|\s*$)", raw):
            col, name, n = int(m.start() > 50), m.group(1).strip(), int(m.group(2).replace(",", ""))
            h = re.match(r"(\d) [A-Z-]+$", name)
            if h:
                cur[col] = h.group(1)
                heads[cur[col]] = n
            elif cur[col]:
                name = re.sub(r"\s*\(.*$", "", name).replace("’", "'")
                out.setdefault(cur[col], {})[{"Downsview": "Sheppard West"}.get(name, name)] = n
    for ln in ("1", "2"):
        want = [s for s, _ in usage[ln] if s in out[ln]]
        assert len(out[ln]) == len(want) == {"1": 32, "2": 31}[ln], (ln, sorted(set(out[ln]) - set(want)))
        # the line's customer-trips, as the TTC prints them: half its stations' usage
        assert abs(sum(out[ln].values()) / 2 - heads[ln]) <= 5, (ln, sum(out[ln].values()) / 2, heads[ln])
    return out


USAGE_2016 = usage_2016()
# The TTC's annual subway passengers (model.py's TTC_PASSENGERS, which reads this script's output and so cannot be read
# here; linked_trips.py checks the two are the same figures). They rose 4.6% from 2016 to 2019, the Line 1 extension's
# riders included, where the station tables rose 11% at the same stations.
ANNUAL_PASSENGERS = {2016: 221_620_993, 2019: 231_710_270}
# For the range only: each line's 2016 trips if they stood to 2019's, at the same stations, as the annual count does
# (about 6% above the 2016 table). On Line 1 the annual count's rise includes the extension's new riders, so its
# stations of 2016 grew by less than 4.6% and this is the least the annual count implies there.
USAGE_LEVEL = {k: sum(u for s, u in usage[ln] if s in USAGE_2016[ln]) / sum(USAGE_2016[ln].values())
               / (ANNUAL_PASSENGERS[2019] / ANNUAL_PASSENGERS[2016]) for k, ln in LINE.items()}

OSM = json.load(open("sources/opendata/osm-ttc-subway.json"))["elements"]
NODES = [e for e in OSM if e["type"] == "node" and "name" in e.get("tags", {})]
# OSM's names where they differ (TMU = Dundas, Cedarvale = Eglinton West)
ALIAS = {"Dundas": ["TMU", "Dundas"], "Eglinton West": ["Cedarvale", "Eglinton West"],
         "Vaughan Metropolitan Centre": ["Vaughan Metropolitan Centre", "Vaughan Metro Centre"]}


def hav(a, b):
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dp, dl = p2 - p1, math.radians(b[1] - a[1])
    return 2 * 6371.0 * math.asin(math.sqrt(math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2))


def coord(name, near=None):
    names = ALIAS.get(name, [name])
    want = [n.replace("St ", "St. ") for n in names] + names
    cands = [e for e in NODES if e["tags"]["name"] in want]
    if near and len(cands) > 1:  # a station with two lines' platforms: the one nearest the line's previous station
        cands.sort(key=lambda e: hav((e["lat"], e["lon"]), near))
    return (cands[0]["lat"], cands[0]["lon"])


@functools.lru_cache(None)
def _positions(key):
    pts, prev = [], None
    for name, _ in usage[LINE[key]]:
        prev = coord(name, prev)
        pts.append(prev)
    x = [0.0]
    for a, b in zip(pts, pts[1:]):
        x.append(x[-1] + hav(a, b))
    return tuple(v * LENGTH_KM[key] / x[-1] for v in x)


def positions(key):
    """km along the line: straight lines between stations, scaled to the route length."""
    return list(_positions(key))


def stations(key, year, level=1.0):
    """(names, P, x) of a line's stations: today's (the 2019 usage, with the Line 1 extension) or 2016's (the 2016
    usage; Line 1 ends at Sheppard West, then Downsview). P: trips a weekday, usage ÷ 2; x: km along the line.
    level: the 2016 usage × this (for the range: USAGE_LEVEL)."""
    names, x = [s for s, _ in usage[LINE[key]]], positions(key)
    if year == 2019:
        return names, [u / 2 for _, u in usage[LINE[key]]], x
    u = USAGE_2016[LINE[key]]
    keep = [i for i, s in enumerate(names) if s in u]
    return [names[i] for i in keep], [u[names[i]] / 2 * level for i in keep], [x[i] for i in keep]


def solve(P, x, beta):
    """The doubly constrained model at one beta: (trips T_ij, mean trip in km)."""
    n = len(P)
    f = [[0.0 if i == j else math.exp(-beta * abs(x[i] - x[j])) for j in range(n)] for i in range(n)]
    a, b = [1.0] * n, [1.0] * n
    for _ in range(200):
        a = [1 / sum(b[j] * P[j] * f[i][j] for j in range(n)) for i in range(n)]
        b = [1 / sum(a[i] * P[i] * f[i][j] for i in range(n)) for j in range(n)]
    T = [[a[i] * b[j] * P[i] * P[j] * f[i][j] for j in range(n)] for i in range(n)]
    return T, sum(T[i][j] * abs(x[i] - x[j]) for i in range(n) for j in range(n)) / sum(map(sum, T))


def fit_beta(P, x, too_short, lo=-1.0, hi=2.0, steps=40):
    """The beta at which too_short(T, mean) turns false (beta < 0 favours long trips)."""
    for _ in range(steps):
        mid = (lo + hi) / 2
        lo, hi = (lo, mid) if too_short(*solve(P, x, mid)) else (mid, hi)
    return (lo + hi) / 2


def bisect(P, x, too_short, lo=-1.0, hi=2.0, steps=40):
    """(T, mean) at the beta at which too_short(T, mean) turns false."""
    return solve(P, x, fit_beta(P, x, too_short, lo, hi, steps))


def gravity(P, x, mean_km):
    """T_ij with beta set so the mean trip is mean_km."""
    return bisect(P, x, lambda T, m: m < mean_km)[0]


def carried(key, km_2016):
    """A 2016 average trip carried to today's stations at its own trip length: the model's average trip on today's
    stations at the beta that gives km_2016 on the 2016 stations."""
    _, P16, x16 = stations(key, 2016)
    _, P19, x19 = stations(key, 2019)
    return solve(P19, x19, fit_beta(P16, x16, lambda T, m: m < km_2016))[1]


def crossing(T, names, a, b, one_way=False):
    """Trips crossing the link between adjacent stations a and b: both ways, or from a's side to b's."""
    i, j = names.index(a), names.index(b)
    k, n = min(i, j), len(names)
    low = [p for p in range(n) if p <= k]
    high = [p for p in range(n) if p > k]
    src, dst = (low, high) if i < j else (high, low)
    one = sum(T[p][q] for p in src for q in dst)
    return one if one_way else one + sum(T[p][q] for p in dst for q in src)


def peak_share(key):
    """The inbound direction's busiest a.m. hour as a share of the day's riders, both directions, as counted."""
    d = list(SUB[key]["dirs"].values())[0]
    return max(d[6:9]) / day_total(key, as_counted=True)


# Screenlines: (cordon.py key, the links its count covers)
SCREENS = {
    "l1": {"north": ("l1", [("Summerhill", "Rosedale"), ("St Clair West", "Dupont")])},
    "l2": {"don": ("l2", [("Castle Frank", "Broadview")]),
           "bathurst_e": ("l2_west", [("Bathurst", "Spadina")]),
           "bathurst_w": ("l2_west", [("Christie", "Bathurst")])},
}
# The TTC's counted busiest hour: (line, one-way link, riders an hour, cordon whose hourly shape spreads it, label,
# whether it tests the trip length). Into St George the only hourly shape counted nearby is Bathurst's, whose morning
# is set aside (cordon.py), so the Don's stands in and the count is not a test.
PEAKS = {
    "l1_bloor_yonge_sb": ("l1", ("Bloor-Yonge", "Wellesley"), 29000, "l1",
                          "Line 1 southbound below Bloor-Yonge", True),
    "l2_into_yonge_wb": ("l2", ("Sherbourne", "Bloor-Yonge"), 22200, "l2", "Line 2 westbound into Bloor-Yonge", True),
    "l2_into_st_george_eb": ("l2", ("Spadina", "St George"), 22500, "l2", "Line 2 eastbound into St George", False),
}
EVENING_RANGE = 0.25  # the estimated riders after 8 p.m., this much lower or higher, in the range (ASSUMPTION)


# ---------------------------------------------------------------- the TTS 2016's subway trips, station to station
# DMG, TTS 2016, transit cross-tabulation, TTC subway boarding station (sub_on) × alighting station (sub_off), expanded
# weekday trips (sources/hourly/tts2016-sub-on-by-sub-off.csv). A trip runs along Lines 3-2-1-4 in that order (Line 3
# meets Line 2 at Kennedy, Line 4 meets Line 1 at Sheppard-Yonge); between Lines 1 and 2 it changes at whichever of
# Bloor-Yonge, St George and Spadina makes it shortest.
TTS_NAMES = {"Yonge Bloor": "Bloor-Yonge", "Queen'S Park": "Queen's Park", "Main": "Main Street",
             "Sheppard": "Sheppard-Yonge", "Downsview": "Sheppard West"}
TTS_L3 = {"Lawrence East", "Ellesmere", "Midland", "Scarborough Town Centre", "Mccowan"}
TTS_L4 = {"Bayview", "Bessarion", "Leslie", "Don Mills"}
CHAIN = {"l3": 0, "l2": 1, "l1": 2, "l4": 3}
INTERCHANGES = ("Bloor-Yonge", "St George", "Spadina")
# A change of lines costs a rider about 3 minutes of walking and waiting, 1.5 km at the subway's 30 km/h (ASSUMPTION).
# A trip between two Line 1 stations takes Line 2 across the top of the U where that is shorter by more than its
# changes cost. The share of line trips that are one half of a change depends on it: 20.3% with no trip cutting
# across (a very large penalty), 21.3% at 3 km, 22.4% at the 1.5 km used, 23.5% at 1 km and 25.2% at 0.5 km, which is
# more changes than the interchange platforms' counts allow (transfers(): by_change_km). CHANGE_KM_TRIED: the
# penalties reported beside the one used.
CHANGE_KM = 1.5
CHANGE_KM_TRIED = (0.5, 1.0, 1.5, 3.0)


TTS_FILE = "sources/hourly/tts2016-sub-on-by-sub-off{}.csv"
# The same table by trip start time (the survey's day runs 4:00-27:59): with each period, the cordon's hours it is
# compared with. 4:00-6:00 is left out (about 1% of the survey's subway trips; the cordon was not counted then).
TTS_PERIODS = {"0600-0859": range(6, 9), "0900-1459": range(9, 15), "1500-1859": range(15, 19),
               "1900-2759": list(range(19, 24)) + [0, 1]}
# A trip is surveyed by its start time and counted when it crosses the cordon. Between the two lie the walk or bus to
# the station, the wait and the ride as far as the cordon: about 20 minutes inbound and 10 outbound (ASSUMPTION), so
# each period is compared with the count one quarter-hour later. Range: none, and two quarter-hours.
LAG_QUARTERS = 1


@functools.lru_cache(None)
def tts_spans(period="", reroute=True, change_km=None):
    """[(weekday trips, [(line, km from, km to), ...], lines changed to), ...] on Lines 1 and 2 for every station pair
    of the TTS 2016 table (period: "" for the whole day, or a key of TTS_PERIODS). lines changed to: a tuple of "l1"
    and "l2", one for each change between the two lines. reroute: Line 1 trips may cut across on Line 2. change_km:
    what a change costs, CHANGE_KM unless given (for change_share)."""
    change_km = CHANGE_KM if change_km is None else change_km
    rows = list(csv.reader(open(TTS_FILE.format("-" + period if period else ""))))
    h = next(i for i, r in enumerate(rows) if r and r[0] == "" and len(r) > 10)
    cols = [c.replace(" Station", "") for c in rows[h][1:]]
    pos = {k: dict(zip([s for s, _ in usage[LINE[k]]], positions(k))) for k in ("l1", "l2")}
    p1, p2 = pos["l1"], pos["l2"]

    def lines(st):
        n = TTS_NAMES.get(st, st)
        ls = {k for k in ("l1", "l2") if n in pos[k]}
        ls |= {"l3"} if st in TTS_L3 or n == "Kennedy" else set()
        ls |= {"l4"} if st in TTS_L4 or n == "Sheppard-Yonge" else set()
        assert ls, st
        # where the trip meets Line 1 or 2: the station itself, or Kennedy / Sheppard-Yonge
        end = n if ls & {"l1", "l2"} else ("Kennedy" if "l3" in ls else "Sheppard-Yonge")
        return ls, end

    def on_line_1(a, b):
        """A trip between Line 1 stations a and b: (spans, lines changed to), on Line 1 or across on Line 2."""
        best = (abs(p1[a] - p1[b]), [("l1", p1[a], p1[b])], ())
        for x in INTERCHANGES if reroute else ():
            for y in INTERCHANGES:
                if x == y:
                    continue
                # boarding at x, or leaving at y, the rider is on Line 2's platform already: no change there
                to = (("l2",) if a != x else ()) + (("l1",) if b != y else ())
                d = abs(p1[a] - p1[x]) + abs(p2[x] - p2[y]) + abs(p1[y] - p1[b]) + change_km * len(to)
                if d < best[0] - 1e-9:
                    sp = [("l1", p1[a], p1[x]), ("l2", p2[x], p2[y]), ("l1", p1[y], p1[b])]
                    best = (d, [s for s in sp if s[1] != s[2]], to)
        return best[1], best[2]

    out = []
    for r in rows[h + 1:]:
        if len(r) < 2 or r[0] == "Subway not used":
            continue
        a = r[0].replace(" Station", "")
        for b, v in zip(cols, r[1:]):
            if b == "Subway not used" or a == b or not v.strip() or float(v) == 0:
                continue
            (la, ea), (lb, eb) = lines(a), lines(b)
            # the pair of lines needing the fewest changes; between two interchange stations (both lines at each end),
            # the line with the shorter ride
            def cost(t):
                k = {1: "l2", 2: "l1"}.get(t[0]) if t[0] == t[1] else None
                return abs(t[0] - t[1]), abs(pos[k][ea] - pos[k][eb]) if k and ea in pos[k] and eb in pos[k] else 0.0
            i, j = min(sorted((CHAIN[x], CHAIN[y]) for x in la for y in lb), key=cost)
            uses = {k for k, c in CHAIN.items() if min(i, j) <= c <= max(i, j)}
            if {"l1", "l2"} <= uses:
                e2, e1 = (ea, eb) if i <= 1 else (eb, ea)
                x = min(INTERCHANGES, key=lambda s: abs(p2[e2] - p2[s]) + abs(p1[e1] - p1[s]))
                sp = [(k, pos[k][e], pos[k][x]) for k, e in (("l2", e2), ("l1", e1)) if e != x]
                # boarding on Line 2's side, it changes to Line 1
                out.append((float(v), sp, ("l1",) if e2 == ea else ("l2",)))
            elif "l1" in uses and ea in p1 and eb in p1 and ea != eb:
                out.append((float(v), *on_line_1(ea, eb)))
            else:
                k = next((k for k in ("l1", "l2") if k in uses and ea in pos[k] and eb in pos[k]), None)
                out.append((float(v), [(k, pos[k][ea], pos[k][eb])] if k and ea != eb else [], ()))
    return out, pos


def cuts(pos):
    """{screenline: (its line, the km along it of the links its count covers)}."""
    return {s: (key, [(pos[key][a] + pos[key][b]) / 2 for a, b in links])
            for key, screens in SCREENS.items() for s, (_, links) in screens.items()}


def crossings(spans, key, cs):
    """Riders on a line's spans across the cuts cs (a span across two cuts counts twice, as the cordon counts it)."""
    return sum(v for v, sp, _ in spans for kk, a, b in sp for c in cs if kk == key and min(a, b) < c < max(a, b))


def tts_check():
    """The TTS's Line 1 - Line 2 transfers, each line's average trip and its riders across the cordon's links."""
    spans, pos = tts_spans()
    line_trips = {k: sum(v for v, sp, _ in spans for kk, *_ in sp if kk == k) for k in ("l1", "l2")}
    km = {k: sum(v * abs(b - a) for v, sp, _ in spans for kk, a, b in sp if kk == k) for k in ("l1", "l2")}
    changes_to = {k: sum(v * t.count(k) for v, _, t in spans) for k in ("l1", "l2")}
    changes = sum(changes_to.values())
    direct, _ = tts_spans(reroute=False)
    across = sum(v for (v, sp, _), (_, sp0, _) in zip(spans, direct) if sp != sp0)
    return {"journeys": sum(v for v, _, _ in spans), "line_trips": line_trips, "changes": changes,
            "changes_to": changes_to,
            "change_share": changes / sum(line_trips.values()),
            # as before the Line 1 trips were let cut across on Line 2: every one of them around the U
            "change_share_direct": sum(v for v, _, t in direct if t)
                                   / sum(v for v, sp, _ in direct for kk, *_ in sp if kk in ("l1", "l2")),
            "line_1_trips_across_on_line_2": across, "change_km": CHANGE_KM,
            "trip_km": {k: km[k] / line_trips[k] for k in km},
            "crossings": {s: crossings(spans, key, cs) for s, (key, cs) in cuts(pos).items()}}


def change_share(change_km):
    """The share of the survey's line trips that are one half of a change between the lines, at another penalty for
    changing (tts_check's change_share at CHANGE_KM)."""
    spans, _ = tts_spans(change_km=change_km)
    return sum(v * len(t) for v, _, t in spans) / sum(v for v, sp, _ in spans for kk, *_ in sp if kk in ("l1", "l2"))


def cordon_window(ck, hours, lag=0):
    """Riders crossing a cordon screenline in the given hours, each taken lag quarter-hours later, both directions."""
    q = quarter_hours(ck)
    return sum(q[(4 * h + i + lag) % 96] for h in hours for i in range(4))


def tts_scaled(lag=LAG_QUARTERS, by_period=True, rest_km=None, level=None):
    """Each line's average trip on the 2016 network, from the survey's trips scaled to the cordon counts.

    In each period the survey's trips on a line are scaled so that its riders across the line's counted links match the
    count lag quarter-hours later (Line 2: the ratio averaged over the Don and the two Bathurst links; in the morning
    the Don alone, Bathurst's morning count being set aside). by_period False: one ratio for the day instead, each
    link's survey riders against its day's count. The scaled survey then falls short of the line's trips in the 2016
    station usage (on Line 1; on Line 2 it matches them, 0.05% over, and the rest is nil); the shortfall are trips
    that do not cross the cordon. They are as long as the survey's own trips that do not cross it, or rest_km.
    level: {line: the 2016 station usage × this} (for the range: USAGE_LEVEL)."""
    acc = {k: {"trips": 0.0, "km": 0.0, "non_trips": 0.0, "non_km": 0.0} for k in SCREENS}
    weights = {}
    day_spans, pos = tts_spans()
    C = cuts(pos)
    for per, hours in TTS_PERIODS.items():
        spans, _ = tts_spans(per)
        for k, screens in SCREENS.items():
            ratios = []
            for s, (ck, _) in screens.items():
                if by_period and ck in AM_INBOUND_SET_ASIDE and per == "0600-0859":
                    continue
                if by_period:
                    ratios.append(cordon_window(ck, hours, lag) / crossings(spans, k, C[s][1]))
                else:
                    ratios.append(day_total(ck) / crossings(day_spans, k, C[s][1]))
            w = weights.setdefault(k, {})[per] = sum(ratios) / len(ratios)
            every = [c for s in screens for c in C[s][1]]
            for v, sp, _ in spans:
                for kk, a, b in sp:
                    if kk == k:
                        d, o = abs(b - a), acc[k]
                        o["trips"] += v * w
                        o["km"] += v * w * d
                        if not any(min(a, b) < c < max(a, b) for c in every):
                            o["non_trips"] += v * w
                            o["non_km"] += v * w * d
    out = {}
    for k, o in acc.items():
        trips = sum(USAGE_2016[LINE[k]].values()) / 2
        if level:
            trips *= level[k]
        rest = trips - o["trips"]
        non = o["non_km"] / o["non_trips"] if rest_km is None else rest_km
        out[k] = {"weights": weights[k], "scaled_trips": o["trips"], "usage_trips": trips, "rest": rest,
                  "scaled_km": o["km"] / o["trips"], "non_crossing_km": o["non_km"] / o["non_trips"],
                  "trip_km": (o["km"] + rest * non) / trips, "trip_km_low": (o["km"] + rest * 1.0) / trips,
                  "lag_minutes": 15 * lag if by_period else None}
    return out


def transfers(tts, counted):
    """Line 1 - Line 2 transfers a weekday in 2019: (low, central, high)."""
    line_trips = sum(sum(u for _, u in usage[ln]) / 2 for ln in ("1", "2"))
    plat = {ln: dict(usage[ln]) for ln in ("1", "2")}
    bound = {st: min(plat["1"][st], plat["2"][st]) for st in INTERCHANGES}
    central = tts["change_share"] * line_trips
    # The TTS puts more riders across the cordon than were counted, the survey scaled to the same line trips as the
    # count's year has (the 2016 station usage); it over-represents long trips into downtown, which often change
    # lines. Low: its transfers cut by its largest overstatement.
    scale = {k: sum(USAGE_2016[LINE[k]].values()) / 2 / tts["line_trips"][k] for k in ("l1", "l2")}
    over = {s: tts["crossings"][s] * scale["l1" if s == "north" else "l2"] / counted[s] for s in counted}
    # The share at other penalties for changing trains (CHANGE_KM_TRIED), and with no Line 1 trip cutting across on
    # Line 2 (share_no_cut). bound_share: the platforms' ceiling as a share of line trips, which the lowest penalty
    # tried exceeds.
    by_ck = [{"change_km": ck, "share": tts["change_share"] if ck == CHANGE_KM else change_share(ck)}
             for ck in CHANGE_KM_TRIED]
    for o in by_ck:
        o["weekday"] = o["share"] * line_trips
    return {"bound_by_station": bound, "bound": sum(bound.values()), "tts_share": tts["change_share"],
            "by_change_km": by_ck, "share_no_cut": tts["change_share_direct"],
            "share_range": [min(tts["change_share_direct"], *(o["share"] for o in by_ck)),
                            max(tts["change_share_direct"], *(o["share"] for o in by_ck))],
            "bound_share": sum(bound.values()) / line_trips,
            "tts_overstates_cordon": over,
            "weekday": [central / max(over.values()), central, sum(bound.values())],
            # the same, by the line changed to, in the survey's proportions
            "weekday_to": {k: [x * tts["changes_to"][k] / tts["changes"]
                               for x in (central / max(over.values()), central, sum(bound.values()))]
                           for k in ("l1", "l2")}}


def line_fit(key, screens=None, as_counted=False, evening=0.0, level=1.0):
    """(fit_km, fit_km_2016, by screen): the model fitted to 2016 at each of the line's screenlines and carried to
    today's stations. Line 2: the Don and Bathurst averaged (Bathurst: its two links averaged first). screens: only
    these; as_counted: Bathurst's day as counted; evening: the estimated evening this much higher; level: the 2016
    station usage × this."""
    n16, P16, x16 = stations(key, 2016, level)
    n19, P19, x19 = stations(key, 2019)
    by = {}
    for s, (ck, links) in SCREENS[key].items():
        if screens and s not in screens:
            continue
        counted = day_total(ck, as_counted) + evening * evening_part(ck)
        beta = fit_beta(P16, x16, lambda T, m: sum(crossing(T, n16, a, b) for a, b in links) < counted)
        by[s] = {"line": key, "counted": counted, "counted_as_published": day_total(ck, True), "beta": beta,
                 "trip_km": solve(P19, x19, beta)[1], "trip_km_2016": solve(P16, x16, beta)[1]}

    def mean(f):
        groups = [[by[s][f] for s in by if s.startswith(g)] for g in ("north", "don", "bathurst")]
        groups = [sum(g) / len(g) for g in groups if g]
        return sum(groups) / len(groups)
    return mean("trip_km"), mean("trip_km_2016"), by


def main():
    out = {"length_km": LENGTH_KM, "screens": {}, "peaks": {}}
    surveys = {"used": tts_scaled(), "lag0": tts_scaled(lag=0), "lag30": tts_scaled(lag=2),
               "day": tts_scaled(by_period=False), "annual": tts_scaled(level=USAGE_LEVEL)}
    out["tts_scaled"] = surveys["used"]
    out["tts"] = tts = tts_check()
    for key in SCREENS:
        fit, fit16, by = line_fit(key)
        out["screens"].update(by)
        ext = fit / fit16  # today's stations against 2016's, at the same fitted behaviour
        S = {v: o[key] for v, o in surveys.items()}
        surv16 = S["used"]["trip_km"]
        surv, trip16 = surv16 * ext, (fit16 + surv16) / 2
        # the two count-based estimates, averaged
        trip = (fit + surv) / 2
        # ---- the range: every other defensible basis, as today's trip
        alt = {"model of trips between stations": fit, "survey scaled to the counts": surv,
               "survey, same clock time as the count": S["lag0"]["trip_km"] * ext,
               "survey, count half an hour on": S["lag30"]["trip_km"] * ext,
               "survey scaled to the day's count only": S["day"]["trip_km"] * ext,
               "survey, uncounted trips one stop long": S["used"]["trip_km_low"] * ext,
               "survey as reported, not scaled to the counts": tts["trip_km"][key] * ext,
               "model, evening estimate lower": line_fit(key, evening=-EVENING_RANGE)[0],
               "model, evening estimate higher": line_fit(key, evening=EVENING_RANGE)[0]}
        if key == "l2":
            alt.update({"model, the Don's count alone": line_fit(key, ("don",))[0],
                        "model, Bathurst's count alone": line_fit(key, ("bathurst_e", "bathurst_w"))[0],
                        "model, Bathurst as counted": line_fit(key, as_counted=True)[0]})
        # 2016's line trips at the level the TTC's annual passenger count implies (USAGE_LEVEL): both estimates made
        # again and averaged, as the trip used is
        fit_a, fit16_a, _ = line_fit(key, level=USAGE_LEVEL[key])
        trip_annual = (fit_a + S["annual"]["trip_km"] * fit_a / fit16_a) / 2
        # the survey's trip carried to today's stations at its own length, not by the model's factor
        surv_own = carried(key, surv16)
        alt.update({"both estimates, 2016's line trips at the level of the TTC's annual passenger count": trip_annual,
                    "survey scaled to the counts, carried to today's line at its own trip length": surv_own,
                    "both estimates, the survey carried to today's line at its own trip length": (fit + surv_own) / 2})
        n19, P19, _ = stations(key, 2019)
        n16, P16, x16 = stations(key, 2016)
        out[key] = {"trip_km": trip, "fit_km": fit, "survey_km": surv, "stations": len(n19), "weekday_trips": sum(P19),
                    "trip_km_2016": trip16, "fit_km_2016": fit16, "survey_km_2016": surv16, "extension_factor": ext,
                    "stations_2016": len(n16), "weekday_trips_2016": sum(P16),
                    "usage_2019_vs_2016_same_stations":
                        sum(u for s, u in usage[LINE[key]] if s in n16) / 2 / sum(P16),
                    # for the range and the report's text: the trip with 2016's line trips at the annual count's level
                    # (and what a 1% higher level does to the trip, in %), and with the survey carried at its own trip
                    "usage_level_annual": USAGE_LEVEL[key], "trip_km_annual_level": trip_annual,
                    "trip_change_per_usage_change": (trip_annual / trip - 1) / (USAGE_LEVEL[key] - 1),
                    "survey_km_own_factor": surv_own, "extension_factor_survey": surv_own / surv16,
                    "trip_km_own_factor": (fit + surv_own) / 2}
        # ---- the TTC's counts of the busiest hour, on the 2016 stations at the 2016 trip
        T = gravity(P16, x16, trip16)
        for pk, (line, (a, b), count, ck, label, tests) in PEAKS.items():
            if line != key:
                continue
            share = peak_share(ck)
            def load(T):
                return crossing(T, n16, a, b) * share
            Ti, implied16 = bisect(P16, x16, lambda T, m: load(T) < count)
            # False where the model cannot reach the count at any trip length (it then stops at its longest trips)
            reached = abs(load(Ti) / count - 1) < 0.02
            out["peaks"][pk] = {"line": key, "label": label, "counted": count, "modelled": load(T),
                                # as today's trip, to set beside trip_km (the same ratio as on the 2016 stations)
                                "implied_trip_km": implied16 * trip / trip16, "implied_trip_km_2016": implied16,
                                # the same carried to today's stations at its own length (not in the range: Line 1's
                                # would lift the top from 7.7 to 7.9 km)
                                "implied_trip_km_own_factor": carried(key, implied16),
                                "reached": reached, "peak_share": share, "tests_trip": tests,
                                "day_load": crossing(T, n16, a, b), "needed_share": count / crossing(T, n16, a, b)}
            # in the range whether or not it tests the trip: into St George the match is by the Don's hourly shape
            alt[f"model matching the TTC's busiest hour, {label}" + ("" if tests else ", by the Don's hourly pattern")] = \
                out["peaks"][pk]["implied_trip_km"]
        # The range: the lowest and the highest of the alternatives. Each end is one case, the most extreme of a
        # short list, not a measured error (trip_km_range_set_by names the two); backtest.py reads it as a 90% range.
        out[key].update({"trip_km_range": [min(*alt.values(), trip), trip, max(*alt.values(), trip)],
                         "trip_km_range_set_by": [min(alt, key=alt.get), max(alt, key=alt.get)],
                         "trip_km_alternatives": alt})
    st_george = out["peaks"]["l2_into_st_george_eb"]
    st_george.update({"cordon_hour_at_bathurst": max(list(SUB["l2_west"]["dirs"].values())[0][6:10]),
                      "share_line_1": peak_share("l1"), "share_don": peak_share("l2")})
    out["bathurst"] = {"in_out": dict(zip(("inbound", "outbound"), direction_days("l2_west"))),
                       "day_as_counted": day_total("l2_west", True), "day_used": day_total("l2_west"),
                       # why the morning count into downtown is set aside, and what cuts against it (cordon.py):
                       # the trains counted inbound in the 8-9 a.m. hour, at Bathurst and at the Don; riders in ÷ out
                       # over the counted hours; the same in the 1998 count
                       "trains_8_9": {"bathurst": trains_in_hour("l2_west", 8), "don": trains_in_hour("l2", 8)},
                       "in_out_counted": {k: in_out_counted(ck) for k, ck in
                                          (("north", "l1"), ("don", "l2"), ("bathurst", "l2_west"))},
                       "count_1998": {"bathurst": count_1998("l2_west"), "north": count_1998("l1")}}
    out["usage_base"] = {"annual_passengers": {str(y): v for y, v in ANNUAL_PASSENGERS.items()},
                         "annual_growth": ANNUAL_PASSENGERS[2019] / ANNUAL_PASSENGERS[2016], "level": USAGE_LEVEL}
    out["transfers"] = tr = transfers(tts, {s: o["counted"] for s, o in out["screens"].items()})
    print(f"TTS 2016: {tts['changes']:,.0f} changes between Lines 1 and 2 on {tts['journeys']:,.0f} subway journeys "
          f"({tts['change_share']:.1%} of line trips; {tts['change_share_direct']:.1%} with every Line 1 trip kept on "
          f"Line 1); average line trip " + ", ".join(f"{k} {v:.2f} km" for k, v in tts["trip_km"].items())
          + "; cordon crossings vs counted " + ", ".join(f"{s} x{v:.2f}" for s, v in tr["tts_overstates_cordon"].items()))
    print(f"Line 1-2 transfers a weekday: {tr['weekday'][1]:,.0f} ({tr['weekday'][0]:,.0f}-{tr['weekday'][2]:,.0f}; "
          f"at most {tr['bound']:,.0f} from the platforms, {tr['bound_share']:.1%} of line trips); by what a change costs: "
          + ", ".join(f"{o['change_km']} km {o['share']:.1%}" for o in tr["by_change_km"])
          + f", no cutting across {tr['share_no_cut']:.1%}")
    for s, o in out["screens"].items():
        print(f"{s:11s} counted {o['counted']:9,.0f} a day -> mean trip {o['trip_km_2016']:.2f} km in 2016, "
              f"{o['trip_km']:.2f} on today's line")
    for key in ("l1", "l2"):
        o, t = out[key], out["tts_scaled"][key]
        print(f"{key}: average trip {o['trip_km']:.2f} km ({o['trip_km_range'][0]:.2f}-{o['trip_km_range'][2]:.2f}) "
              f"= mean of the fit {o['fit_km']:.2f} and the scaled survey {o['survey_km']:.2f}; in 2016 "
              f"{o['trip_km_2016']:.2f} = {o['fit_km_2016']:.2f}, {o['survey_km_2016']:.2f} (scaled survey "
              f"{t['scaled_trips']:,.0f} of {t['usage_trips']:,.0f} trips; period weights "
              + ", ".join(f"{p} {w:.2f}" for p, w in t["weights"].items()) + ")")
        for name, v in sorted(o["trip_km_alternatives"].items(), key=lambda kv: kv[1]):
            print(f"      {v:5.2f} km  {name}")
        print(f"      2016's line trips x{o['usage_level_annual']:.3f} (the annual count's level): {o['trip_km_annual_level']:.2f} km, "
              f"{o['trip_change_per_usage_change']:+.2f}% a 1% higher level; the survey carried at its own trip: x"
              f"{o['extension_factor_survey']:.3f} against the model's x{o['extension_factor']:.3f}")
    for pk, o in out["peaks"].items():
        print(f"{o['label']:38s} counted {o['counted']:,}, model {o['modelled']:,.0f}; "
              f"matched at {o['implied_trip_km']:.2f} km ({o['implied_trip_km_own_factor']:.2f} carried at its own trip); "
              f"share of the day needed {o['needed_share']:.1%}"
              + ("" if o["tests_trip"] else " (not a test of the trip)"))
    write_output("subway_trips", out, doc=__doc__,
                 reads=["sources/hourly/", "sources/station-usage/", "sources/text/", "sources/opendata/"])


if __name__ == "__main__":
    main()
