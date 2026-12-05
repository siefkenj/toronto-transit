"""Trips per hour on each corridor, by hour of an average weekday: every one-way trip counted once, whatever its length.

Writes data-analysis/output/trips.json, which the report reads (section "Trips and Traffic", @fig-hourly-total and
@fig-hourly, and the peak trips per hour of @fig-glance-pair and @fig-glance).

Subways: each line's trips a day, (in + out) ÷ 2 at its stations (the TTC's 2019 weekday station usage; transfers
count at the platforms, so a trip that changes lines counts on each), spread over the day by the two-way shape of the
2016 cordon count at the line's screenlines, counted by the hour from 6 a.m. to 8 p.m. (hourly.py; Line 1: the
Central Area cordon north, both branches; Line 2: the cordon east at the Don and west at Bathurst, averaged). After
8 p.m. the hours to closing are hourly.py's estimate (8-9 p.m. from the 1998 count's fall at the same screenline,
later hours falling like the TTS 2016's subway trips by start hour).
    A check on the shape, the station model: trips between each pair of a line's stations by a doubly constrained
    gravity model on their usage and distance (OpenStreetMap station positions), its distance decay set so the mean
    trip is the line's average trip (model.py). Its daily load on Line 1 southbound from Bloor-Yonge to Wellesley,
    spread by the north cordon's shape, gives that stretch's busiest a.m. hour, compared with the TTC's counted peak
    hour there (model.py: 29,000).
Expressways: each corridor's weekday trips (model.py's trips a year ÷ 365 ÷ 0.90, an average day being 0.90 of a
weekday) spread over the day like its person-km, so a trip's length is taken as the same at every hour.
    401 (Hwy 427 - Kennedy Rd): the flow model's person-km by hour (flow401.py).
    Gardiner-DVP: the people passing the Gardiner east of Hwy 427 by hour (hourly.py: the City's 2001 counts at
    Islington; the DVP has the same shape).
Ranges (the peak's whiskers): subways, the TTS 2016's subway trips by start hour as the shape instead of the cordon's
(and Line 2, each of its screenlines alone); the 401, the flow model run from either end alone; the Gardiner-DVP, the
401's shape at Milton.

The charts draw each series as a smooth curve whose area over every hour is that hour's trips (the slope of a natural
cubic spline through the running total; report/toronto-transit-report.typ, hourstack). The peaks given here are that
curve's highest point, as the charts show it, with the busiest clock hour alongside.
"""
import csv
import json
import math

from common import cvs_series, read_output, write_output

M = read_output("model")
HR = read_output("hourly")
FLOW = read_output("flow401")
HOURS = range(24)
WEEKDAY = 0.90  # an average day ÷ an average weekday (model.py, backtest.py T7)
CLOSED = HR["subway_closed"]  # [1.5, 6]: the subway closes at 1:30 a.m.


def open_share(h):
    """The part of hour h the subway runs."""
    a, b = CLOSED
    return 1 - max(0.0, min(h + 1, b) - max(h, a))


def norm(xs):
    s = sum(xs)
    return [x / s for x in xs]


# ================================================================ subways
usage = {"1": [], "2": []}
for r in csv.DictReader(open("sources/station-usage/ttc-subway-station-usage-2019.csv")):
    usage[r["line"]].append((r["station"], int(r["usage"])))


# ---------------------------------------------------------------- the cordon's two-way shape at each screenline
# hourly.py's counted hours (6-20 h) and evening estimates, per direction (in, out), as a rate per hour while open;
# shares of the day weight each hour by the part of it the subway runs (hour 1: until 1:30).
def rates(dirs, est):
    return [[d[h] if d[h] is not None else (e[h] or 0.0) for h in HOURS] for d, e in zip(dirs, est)]


def profile(r_in, r_out):
    day = sum((a + b) * open_share(h) for h, (a, b) in enumerate(zip(r_in, r_out)))
    return {"in": [v / day for v in r_in], "out": [v / day for v in r_out]}


def screen(key):
    D = HR[key]
    return profile(*rates(D["dirs"].values(), D["estimated"].values()))


# The other shape (for the ranges): the TTS's subway trips by start hour, split evenly between the directions.
TTS_PROF = profile(*[[v / 2 for v in HR["tts_subway_trips"]]] * 2)
PROF = {"north": screen("l1"), "don": screen("l2"), "bathurst": screen("l2_west")}


# ---------------------------------------------------------------- the station model (the peak-hour factor)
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


def positions(line, key):
    """km along the line: straight lines between stations, scaled to the route length (model.py)."""
    pts, prev = [], None
    for name, _ in usage[line]:
        prev = coord(name, prev)
        pts.append(prev)
    x = [0.0]
    for a, b in zip(pts, pts[1:]):
        x.append(x[-1] + hav(a, b))
    return [v * M[key]["length_km"] / x[-1] for v in x]


def gravity(P, x, mean_km):
    """T_ij = a_i b_j P_i P_j exp(-beta |x_i - x_j|), beta set so the mean trip is mean_km (beta < 0 favours long
    trips, where popularity alone gives trips shorter than the line's average)."""
    n = len(P)

    def solve(beta):
        f = [[0.0 if i == j else math.exp(-beta * abs(x[i] - x[j])) for j in range(n)] for i in range(n)]
        a, b = [1.0] * n, [1.0] * n
        for _ in range(200):
            a = [1 / sum(b[j] * P[j] * f[i][j] for j in range(n)) for i in range(n)]
            b = [1 / sum(a[i] * P[i] * f[i][j] for i in range(n)) for j in range(n)]
        T = [[a[i] * b[j] * P[i] * P[j] * f[i][j] for j in range(n)] for i in range(n)]
        return T, sum(T[i][j] * abs(x[i] - x[j]) for i in range(n) for j in range(n)) / sum(map(sum, T))

    lo, hi = -1.0, 2.0
    for _ in range(60):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if solve(mid)[1] > mean_km else (lo, mid)
    return solve((lo + hi) / 2)[0]


# Line 1 southbound, Bloor-Yonge -> Wellesley: its daily load (trips from north of Bloor-Yonge to south of it) × the
# north cordon's inbound share in its busiest a.m. hour, against the TTC's counted peak hour there.
names1 = [s for s, _ in usage["1"]]
T1 = gravity([u / 2 for _, u in usage["1"]], positions("1", "l1"), M["l1"]["trip_km"])
k = names1.index("Bloor-Yonge")
n = len(names1)
two_way = (sum(T1[i][j] for i in range(k + 1) for j in range(k + 1, n))
           + sum(T1[i][j] for i in range(k + 1, n) for j in range(k + 1)))
# The model's hour would need every train at crush load: a six-car Toronto Rocket holds 1,458 (wiki-toronto-rocket),
# × the 25.5 trains an hour Line 1 is scheduled for (model.py). The cordon's own busiest hour entering downtown on
# both branches (hourly.py) is in line with the TTC's count, so the model's load on the stretch is taken to be high
# and is not used to adjust the counted hours.
CRUSH_TRAIN = 1458
CHECK = {"modelled": two_way * max(PROF["north"]["in"][6:9]), "ttc": M["l1"]["peak_riders"],
         "crush_train": CRUSH_TRAIN, "crush_hour": CRUSH_TRAIN * 25.5,
         "cordon_north_in": max(x for x in HR["l1"]["dirs"]["southbound (inbound)"] if x is not None)}
CHECK["ratio"] = CHECK["modelled"] / CHECK["ttc"]

# ---------------------------------------------------------------- each line's trips by hour
def subway(key, line, profs):
    trips = sum(u for _, u in usage[line]) / 2
    rate = {d: [trips * sum(p[d][h] for p in profs) / len(profs) for h in HOURS] for d in ("in", "out")}
    dirs = list(HR[key]["dirs"])  # (inbound, outbound) names
    counted = {name: [rate[d][h] if HR[key]["dirs"][name][h] is not None else None for h in HOURS]
               for name, d in zip(dirs, ("in", "out"))}
    est = {name: [rate[d][h] if HR[key]["dirs"][name][h] is None and open_share(h) > 0 else None for h in HOURS]
           for name, d in zip(dirs, ("in", "out"))}
    return {"day": trips, "dirs": counted, "estimated": est}


# the cordon's shape (central), and the other shapes for the ranges
SUB_PROFS = {"l1": ("1", {"cordon": [PROF["north"]], "tts": [TTS_PROF]}),
             "l2": ("2", {"cordon": [PROF["don"], PROF["bathurst"]], "tts": [TTS_PROF], "don": [PROF["don"]],
                          "bathurst": [PROF["bathurst"]]})}


# ================================================================ expressways
def weekday_trips(key):
    return M[key]["car_trips_M"] * 1e6 / 365 / WEEKDAY


def ppv(h):  # hourly.py
    return 1.13 if 6 <= h < 10 else 1.175 if 10 <= h < 15 else 1.165 if 15 <= h < 19 else 1.17


def road(key, shape, dir_people):
    """Trips by hour, split between the directions as the corridor's point is at that hour."""
    trips = weekday_trips(key)
    tot = [trips * s for s in norm(shape)]
    both = [sum(v[h] for v in dir_people.values()) for h in HOURS]
    return {"day": trips, "dirs": {d: [t * v[h] / b for h, (t, b) in enumerate(zip(tot, both))]
                                   for d, v in dir_people.items()}, "estimated": None}


def h401(variant):
    return road("h401", FLOW["person_km"][variant], HR["h401"]["dirs"])


def gdvp(shape):
    people = {d: [v * (0.95 * ppv(h) + 0.05) for h, v in enumerate(veh)] for d, veh in zip(HR["g427"]["dirs"], shape)}
    return road("gdvp", [sum(v[h] for v in people.values()) for h in HOURS], people)


ISLINGTON = list(HR["g427"]["vehicles"].values())
MILTON = [norm(cvs_series("ON0032")), norm(cvs_series("ON0033"))]


# ================================================================ the charts' curve
def end(h):
    return CLOSED[0] if h < CLOSED[0] < h + 1 else h + 1


def smooth_peak(vals, est=None):
    """The highest point of the chart's smooth curve (hourstack's draw-smooth, sampled as it draws): vals, est: 24 hourly
    values or None. A day without gaps is one repeating day; otherwise the run from the first hour after the gap."""
    c = [(vals[h], 0) if vals[h] is not None else (est[h], 1) if est and est[h] is not None else None for h in HOURS]
    full = all(v is not None for v in c)
    iv = []
    if full:
        for t in range(-24, 48):
            v, e = c[t % 24]
            iv.append([float(t), float(t + 1), v, e])
    else:
        h0 = next(h for h in HOURS if c[h] is not None and c[(h + 23) % 24] is None)
        h, t = h0, float(h0)
        while c[h % 24] is not None and len(iv) < 24:
            hh = h % 24
            b = t + (end(hh) - hh)
            v, e = c[hh]
            if iv and iv[-1][3] == e and abs(iv[-1][2] - v) <= 1e-9 * max(1, abs(v)) and iv[-1][1] != 24:
                iv[-1][1] = b
            else:
                iv.append([t, b, v, e])
            t = b
            h += 1
    n = len(iv)
    xs = [iv[0][0]] + [v[1] for v in iv]
    ys = [0.0]
    for a, b, v, _ in iv:
        ys.append(ys[-1] + v * (b - a))
    hs = [xs[i + 1] - xs[i] for i in range(n)]
    Mm = [0.0] * (n + 1)
    if n > 1:
        a = [hs[i - 1] for i in range(1, n)]
        bb = [2 * (hs[i - 1] + hs[i]) for i in range(1, n)]
        cc = [hs[i] for i in range(1, n)]
        d = [6 * ((ys[i + 1] - ys[i]) / hs[i] - (ys[i] - ys[i - 1]) / hs[i - 1]) for i in range(1, n)]
        m = n - 1
        for i in range(1, m):
            w = a[i] / bb[i - 1]
            bb[i] -= w * cc[i - 1]
            d[i] -= w * d[i - 1]
        sol = [0.0] * m
        sol[m - 1] = d[m - 1] / bb[m - 1]
        for i in range(m - 2, -1, -1):
            sol[i] = (d[i] - cc[i] * sol[i + 1]) / bb[i]
        Mm[1:n] = sol

    def f(i, t):
        x0, x1, hi = xs[i], xs[i + 1], hs[i]
        return (-Mm[i] * (x1 - t) ** 2 / (2 * hi) + Mm[i + 1] * (t - x0) ** 2 / (2 * hi)
                + (ys[i + 1] - ys[i]) / hi - (Mm[i + 1] - Mm[i]) * hi / 6)

    best = 0.0
    for i, (a, b, _, _) in enumerate(iv):
        if full and (a < 0 or a >= 24):
            continue
        k = max(2, int((b - a) * 12))
        best = max(best, max(f(i, a + (b - a) * j / k) for j in range(k + 1)))
    return best


def series(C):
    """Both directions added: counted hours, and estimated ones (None where the other holds the hour)."""
    add = lambda dd: [None if any(v[h] is None for v in dd.values()) else sum(v[h] for v in dd.values()) for h in HOURS]
    return add(C["dirs"]), add(C["estimated"]) if C["estimated"] else None


def plus(a, b):
    return [None if x is None or y is None else x + y for x, y in zip(a, b)] if a and b else None


def summary(C):
    people, est = series(C)
    hourly = [p if p is not None else (e if est and e is not None else 0.0) for p, e in zip(people, est or [None] * 24)]
    area = sum(v * (end(h) - h if est else 1) for h, v in enumerate(hourly))
    return {**C, "trips": people, "est": est, "peak": smooth_peak(people, est),
            "busiest_hour": max(HOURS, key=lambda h: hourly[h]), "busiest_hour_trips": max(hourly), "day_check": area}


def together(*Cs):
    people = [series(C)[0] for C in Cs]
    est = [series(C)[1] for C in Cs]
    p = people[0]
    e = est[0]
    for q, r in zip(people[1:], est[1:]):
        p, e = plus(p, q), plus(e, r)
    return {"trips": p, "est": e, "peak": smooth_peak(p, e)}


# ================================================================ central values and ranges
SUB = {k: {v: subway(k, line, profs) for v, profs in shapes.items()} for k, (line, shapes) in SUB_PROFS.items()}
H401 = {v: h401(v) for v in ("blend", "upstream", "downstream")}
GDVP = {"islington": gdvp(ISLINGTON), "milton": gdvp(MILTON)}

out = {k: summary(SUB[k]["cordon"]) for k in ("l1", "l2")}
out["h401"] = summary(H401["blend"])
out["gdvp"] = summary(GDVP["islington"])
for k in ("l1", "l2"):
    alt = [summary(C)["peak"] for C in SUB[k].values()]
    out[k]["peak_range"] = [min(alt), max(alt)]
alt = [summary(H401[v])["peak"] for v in H401]
out["h401"]["peak_range"] = [min(alt), max(alt)]
alt = [summary(G)["peak"] for G in GDVP.values()]
out["gdvp"]["peak_range"] = [min(alt), max(alt)]
out["subways"] = together(SUB["l1"]["cordon"], SUB["l2"]["cordon"])
alt = [together(a, b)["peak"] for a in SUB["l1"].values() for b in SUB["l2"].values()]
out["subways"]["peak_range"] = [min(alt), max(alt)]
out["subways"]["day"] = out["l1"]["day"] + out["l2"]["day"]
out["expressways"] = together(H401["blend"], GDVP["islington"])
alt = [together(H, G)["peak"] for H in H401.values() for G in GDVP.values()]
out["expressways"]["peak_range"] = [min(alt), max(alt)]
out["expressways"]["day"] = out["h401"]["day"] + out["gdvp"]["day"]
out["subway_closed"] = CLOSED
out["peak_check"] = CHECK
write_output("trips", out, doc=__doc__,
             reads=["model", "hourly", "flow401", "sources/station-usage/", "sources/hourly/", "sources/opendata/"])

print(f"Line 1 Bloor-Yonge -> Wellesley, busiest a.m. hour: modelled {CHECK['modelled']:,.0f}, TTC {CHECK['ttc']:,.0f} "
      f"({CHECK['ratio']:.2f}×)")
for k in ("l1", "l2", "h401", "gdvp", "subways", "expressways"):
    o = out[k]
    extra = f" busiest hour {o['busiest_hour']} ({o['busiest_hour_trips']:,.0f}); area {o['day_check']:,.0f}" if "day_check" in o else ""
    print(f"{k:12s} day {o['day']:>10,.0f}  peak {o['peak']:>8,.0f} [{o['peak_range'][0]:,.0f}-{o['peak_range'][1]:,.0f}]{extra}")
