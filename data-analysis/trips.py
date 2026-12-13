"""Trips per hour on each corridor, by hour of an average weekday: every one-way trip counted once, whatever its length.

Writes data-analysis/output/trips.json, which the report reads (section "Trips and Traffic", @fig-hourly-total and
@fig-hourly, and the peak trips per hour of @fig-glance-pair and @fig-glance).

Subways: each line's trips a day, (in + out) ÷ 2 at its stations (the TTC's 2019 weekday station usage, scaled to the
usage year by its subway passengers ÷ 2019's, as model.py; transfers count at the platforms, so a trip that changes
lines counts on each), spread over the day by the two-way shape of the
2016 cordon count at the line's screenline, counted by the hour from 6 a.m. to 8 p.m. (hourly.py; Line 1: the
Central Area cordon north, both branches; Line 2: the cordon east at the Don. The cordon west at Bathurst is not used
for the shape: its morning count into downtown conflicts with the TTC's own count there, cordon.py). After
8 p.m. the hours to closing are hourly.py's estimate (8-9 p.m. from the 1998 count's fall at the same screenline,
later hours falling like the TTS 2016's subway trips by start hour). Each pair counts a trip on both of its
corridors once (linked_trips.py): the two lines' trips added × the share that are not the second half of a change
between them, and the two expressways' × the share that are not the second half of a drive between the DVP and the
401 (or the Gardiner and the 401 by way of Hwy 427).
    A check on the shape, the station model (subway_trips.py): trips between each pair of a line's 2016 stations by a
    doubly constrained gravity model on their usage and distance, at the line's 2016 average trip. Its daily load on
    Line 1 southbound from Bloor-Yonge to Wellesley, spread by the north cordon's shape, gives that stretch's busiest
    a.m. hour, compared with the TTC's counted peak hour there (model.py: 29,000).
Expressways: each corridor's weekday trips (model.py's trips a year ÷ 365 ÷ 0.90, an average day being 0.90 of a
weekday) spread over the day like its person-km, so a trip's length is taken as the same at every hour.
    401 (Hwy 427 - Kennedy Rd): the flow model's person-km by hour (flow401.py).
    Gardiner-DVP: the people passing the Gardiner east of Hwy 427 by hour (hourly.py: the City's 2001 counts at
    Islington; the DVP has the same shape).
Ranges (the peak's whiskers): subways, the TTS 2016's subway trips by start hour as the shape instead of the cordon's
(and Line 2, the count at Bathurst as counted, alone and averaged with the Don's); the 401, the flow model run from
either end alone; the Gardiner-DVP, the 401's shape at Milton.

The peak given here is the trips in the busiest clock hour (peak, and busiest_hour_trips). On the subways no 60
minutes starting on another quarter-hour are busier: at the north cordon and the Don the busiest 60 minutes of the
15-minute counts are a clock hour (hourly.py: busiest_60_minutes_both). The roads' shapes are hourly.
The charts draw each series as a smooth curve whose area over every hour is that hour's trips (the slope of a natural
cubic spline through the running total; report/toronto-transit-report.typ, hourstack). That curve's highest point
(curve_peak) is an instantaneous rate, up to 6% above the busiest hour, and is given only for the charts' axes.
"""
import csv
import json
import math

from common import cvs_series, read_output, write_output

M = read_output("model")
LJ = read_output("linked_trips")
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
from subway_trips import usage  # noqa: E402

ST = read_output("subway_trips")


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


# ---------------------------------------------------------------- the station model (a check on the busiest hour)
# subway_trips.py: Line 1 southbound, Bloor-Yonge -> Wellesley: the model's daily load on the 2016 stations at the
# line's 2016 trip × the north cordon's inbound share in its busiest a.m. hour, against the TTC's counted peak hour
# there. Each line's average trip is fitted to the cordon's daily count, so the model's hour here is a check on the
# trip length and the hourly shape together, not an independent count. It is not used to adjust the counted hours.
# For scale: a six-car Toronto Rocket at crush load holds 1,458 (wiki-toronto-rocket), × the 25.5 trains an hour
# Line 1 is scheduled for (model.py).
CRUSH_TRAIN = 1458
_PK = ST["peaks"]["l1_bloor_yonge_sb"]
CHECK = {"modelled": _PK["modelled"], "ttc": M["l1"]["peak_riders"],
         "crush_train": CRUSH_TRAIN, "crush_hour": CRUSH_TRAIN * 25.5,
         "cordon_north_in": max(x for x in HR["l1"]["dirs"]["southbound (inbound)"] if x is not None)}
CHECK["ratio"] = CHECK["modelled"] / CHECK["ttc"]

# ---------------------------------------------------------------- each line's trips by hour
# the usage year's subway passengers ÷ 2019's (model.py): the 2019 station usage scaled to the usage year
_series = M["usage_year"]["series"]
SUB_YEAR = _series[str(M["usage_year"]["year"])]["subway"] / _series["2019"]["subway"]


def subway(key, line, profs):
    trips = sum(u for _, u in usage[line]) / 2 * SUB_YEAR
    rate = {d: [trips * sum(p[d][h] for p in profs) / len(profs) for h in HOURS] for d in ("in", "out")}
    dirs = list(HR[key]["dirs"])  # (inbound, outbound) names
    counted = {name: [rate[d][h] if HR[key]["dirs"][name][h] is not None else None for h in HOURS]
               for name, d in zip(dirs, ("in", "out"))}
    est = {name: [rate[d][h] if HR[key]["dirs"][name][h] is None and open_share(h) > 0 else None for h in HOURS]
           for name, d in zip(dirs, ("in", "out"))}
    return {"day": trips, "dirs": counted, "estimated": est}


# the cordon's shape (central), and the other shapes for the ranges. Line 2: the Don's; the count at Bathurst as
# counted (its morning into downtown is set aside, cordon.py) only in the range, alone and averaged with the Don's.
SUB_PROFS = {"l1": ("1", {"cordon": [PROF["north"]], "tts": [TTS_PROF]}),
             "l2": ("2", {"cordon": [PROF["don"]], "tts": [TTS_PROF], "both": [PROF["don"], PROF["bathurst"]],
                          "bathurst": [PROF["bathurst"]]})}


# ================================================================ expressways
def weekday_trips(key):
    return M[key]["car_trips_M"] * 1e6 / 365 / WEEKDAY


# People per car by hour, 2016's (hourly.py's PPV[2016]). hourly.py now uses the usage year's count (2022's from 2022
# on); here the rates only weight one hour against another in the Gardiner-DVP's shape, where the year makes under
# 1% of difference to any hour, so 2016's are kept and the peak does not move.
def ppv(h):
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
    return {**C, "trips": people, "est": est, "peak": max(hourly), "curve_peak": smooth_peak(people, est),
            "busiest_hour": max(HOURS, key=lambda h: hourly[h]), "busiest_hour_trips": max(hourly), "day_check": area}


def together(*Cs, k=1.0):
    """The corridors' trips added hour by hour, × k (the share of their trips that are not the second half of a trip on
    both, so each such trip counts once)."""
    people = [series(C)[0] for C in Cs]
    est = [series(C)[1] for C in Cs]
    p = people[0]
    e = est[0]
    for q, r in zip(people[1:], est[1:]):
        p, e = plus(p, q), plus(e, r)
    p = [None if v is None else v * k for v in p]
    e = [None if v is None else v * k for v in e] if e else e
    hourly = [v if v is not None else (e[h] if e and e[h] is not None else 0.0) for h, v in enumerate(p)]
    return {"trips": p, "est": e, "peak": max(hourly), "curve_peak": smooth_peak(p, e),
            "busiest_hour": max(HOURS, key=lambda h: hourly[h])}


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
# Each pair together: a trip on both of its corridors once (linked_trips.py), the same share at every hour
PB = LJ["subways"]["share"][1]
EB = LJ["expressways"]["share"][1]
out["subways"] = together(SUB["l1"]["cordon"], SUB["l2"]["cordon"], k=PB)
alt = [together(a, b, k=PB)["peak"] for a in SUB["l1"].values() for b in SUB["l2"].values()]
out["subways"]["peak_range"] = [min(alt), max(alt)]
out["subways"]["day"] = (out["l1"]["day"] + out["l2"]["day"]) * PB
out["subways"]["people_per_boarding"] = PB
out["expressways"] = together(H401["blend"], GDVP["islington"], k=EB)
alt = [together(H, G, k=EB)["peak"] for H in H401.values() for G in GDVP.values()]
out["expressways"]["peak_range"] = [min(alt), max(alt)]
out["expressways"]["day"] = (out["h401"]["day"] + out["gdvp"]["day"]) * EB
out["expressways"]["people_per_trip"] = EB
out["subway_closed"] = CLOSED
out["peak_check"] = CHECK
write_output("trips", out, doc=__doc__,
             reads=["model", "linked_trips", "subway_trips", "hourly", "flow401", "sources/station-usage/", "sources/hourly/", "sources/opendata/"])

print(f"Line 1 Bloor-Yonge -> Wellesley, busiest a.m. hour: modelled {CHECK['modelled']:,.0f}, TTC {CHECK['ttc']:,.0f} "
      f"({CHECK['ratio']:.2f}×)")
for k in ("l1", "l2", "h401", "gdvp", "subways", "expressways"):
    o = out[k]
    extra = f" busiest hour {o['busiest_hour']} ({o['busiest_hour_trips']:,.0f}); area {o['day_check']:,.0f}" if "day_check" in o else ""
    print(f"{k:12s} day {o['day']:>10,.0f}  peak {o['peak']:>8,.0f} [{o['peak_range'][0]:,.0f}-{o['peak_range'][1]:,.0f}]{extra}")
