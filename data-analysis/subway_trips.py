"""Each subway line's average trip, fitted to the riders the TTC counted crossing the Central Area cordon.

No average trip is published for either line. What is counted is how many riders cross three points on a weekday
(the GTHA Cordon Count, 2016; cordon.py): Line 1 entering downtown from the north on both branches, and Line 2 at the
Don River and at Bathurst St. How many trips cross a point depends on how far trips go: the longer they are, the more
of them pass any point in the middle of the line.

The trips between each pair of a line's stations come from a doubly constrained gravity model (as trips.py's peak-hour
check): T_ij = a_i b_j P_i P_j exp(-beta d_ij), with P each station's 2019 weekday usage ÷ 2 (riders entering and
leaving; a trip that changes lines counts on each), d the distance along the line (OpenStreetMap station positions,
scaled to the route length) and a, b set so each station's trips add up. beta is set so the model's trips crossing the
cordon equal the count, which fixes the average trip (the fit). Line 1: the north cordon. Line 2: the average of
the Don and Bathurst (whose count is taken on either side of Bathurst station, so the two are averaged).

Check (backtest.py, test trip_len): the TTC's own counts of the busiest hour at three points, each against the model
at the fitted trip, spread over the day by the cordon's hourly shape (as trips.py does): Line 1 southbound below
Bloor-Yonge (28,000-30,000 an hour), Line 2 westbound into Bloor-Yonge (about 22,200) and eastbound into St George
(about 22,500) (ttc-2018-crowding, ttc-2019-line1-capacity). For each, the trip length at which the model matches the
count. The model misses the transfer flow into St George: it matches that count only at an implausibly long
trip (about 9 km).

The TTS 2016's subway trips station to station (sub_on × sub_off; sources/hourly/tts2016-sub-on-by-sub-off*.csv, the
whole day and by trip start time) give two more things. (1) A second estimate of the trip length that does not rest on
the gravity model. The survey puts more riders across the cordon than were counted in the peaks and fewer off-peak, so
each period's trips are scaled to the period's count (tts_scaled). The scaled survey then accounts for fewer trips than
the station usage; the rest cannot cross the cordon, and are taken to be as long as the survey's own trips that do not
cross it (low: one stop, 1 km). The trip used is the average of this and the gravity fit; the two disagree in opposite
directions on the two lines, and backtest.py takes the trip's error from their spread and the TTC's peak counts.
(2) Line 1 - Line 2 transfers (linked_trips.py, the report's journeys): the survey's
share of line trips that are one half of a change between the lines, applied to the 2019 line trips (central). Low:
cut by the survey's largest overstatement at the cordon. High: a rider changing lines at Bloor-Yonge, St George or
Spadina is counted on both lines' platforms there (TTC 2019 station usage), so the transfers are at most the smaller
of each station's two platform counts.

The cordon was counted on one spring weekday in 2016 and the station usage is 2019's average weekday; the TTC's
subway ridership was about the same in both years.
"""
import csv
import json
import math

from common import write_output
from cordon import SUB, SUBWAY_CLOSED

LENGTH_KM = {"l1": 38.4, "l2": 26.2}  # route length (model.py checks it is the same)
LINE = {"l1": "1", "l2": "2"}

usage = {"1": [], "2": []}
for r in csv.DictReader(open("sources/station-usage/ttc-subway-station-usage-2019.csv")):
    usage[r["line"]].append((r["station"], int(r["usage"])))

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


def positions(key):
    """km along the line: straight lines between stations, scaled to the route length."""
    pts, prev = [], None
    for name, _ in usage[LINE[key]]:
        prev = coord(name, prev)
        pts.append(prev)
    x = [0.0]
    for a, b in zip(pts, pts[1:]):
        x.append(x[-1] + hav(a, b))
    return [v * LENGTH_KM[key] / x[-1] for v in x]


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


def bisect(P, x, too_short, lo=-1.0, hi=2.0, steps=40):
    """The beta at which too_short(T, mean) turns false (beta < 0 favours long trips); its (T, mean)."""
    for _ in range(steps):
        mid = (lo + hi) / 2
        lo, hi = (lo, mid) if too_short(*solve(P, x, mid)) else (mid, hi)
    return solve(P, x, (lo + hi) / 2)


def gravity(P, x, mean_km):
    """T_ij with beta set so the mean trip is mean_km."""
    return bisect(P, x, lambda T, m: m < mean_km)[0]


def crossing(T, names, a, b, one_way=False):
    """Trips crossing the link between adjacent stations a and b: both ways, or from a's side to b's."""
    i, j = names.index(a), names.index(b)
    k, n = min(i, j), len(names)
    low = [p for p in range(n) if p <= k]
    high = [p for p in range(n) if p > k]
    src, dst = (low, high) if i < j else (high, low)
    one = sum(T[p][q] for p in src for q in dst)
    return one if one_way else one + sum(T[p][q] for p in dst for q in src)


def open_share(h):
    a, b = SUBWAY_CLOSED
    return 1 - max(0.0, min(h + 1, b) - max(h, a))


def day_and_peak(key):
    """A screenline's riders a day, both directions (counted hours and the estimated evening), and the inbound
    direction's busiest a.m. hour as a share of that day."""
    D = SUB[key]
    rates = [[d[h] if d[h] is not None else (e[h] or 0.0) for h in range(24)]
             for d, e in zip(D["dirs"].values(), D["estimated"].values())]
    day = sum((a + b) * open_share(h) for h, (a, b) in enumerate(zip(*rates)))
    return day, max(rates[0][6:9]) / day


# Screenlines: (cordon.py key, the links its count covers)
SCREENS = {
    "l1": {"north": ("l1", [("Summerhill", "Rosedale"), ("St Clair West", "Dupont")])},
    "l2": {"don": ("l2", [("Castle Frank", "Broadview")]),
           "bathurst_e": ("l2_west", [("Bathurst", "Spadina")]),
           "bathurst_w": ("l2_west", [("Christie", "Bathurst")])},
}
# The TTC's counted busiest hour: (line, one-way link, riders an hour, cordon whose hourly shape spreads it)
PEAKS = {
    "l1_bloor_yonge_sb": ("l1", ("Bloor-Yonge", "Wellesley"), 29000, "l1",
                          "Line 1 southbound below Bloor-Yonge"),
    "l2_into_yonge_wb": ("l2", ("Sherbourne", "Bloor-Yonge"), 22200, "l2", "Line 2 westbound into Bloor-Yonge"),
    "l2_into_st_george_eb": ("l2", ("Spadina", "St George"), 22500, "l2_west", "Line 2 eastbound into St George"),
}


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


TTS_FILE = "sources/hourly/tts2016-sub-on-by-sub-off{}.csv"
# The same table by trip start time (the survey's day runs 4:00-27:59): with each period, the cordon's hours it is
# compared with. 4:00-6:00 is left out (about 1% of the survey's subway trips; the cordon was not counted then).
TTS_PERIODS = {"0600-0859": range(6, 9), "0900-1459": range(9, 15), "1500-1859": range(15, 19),
               "1900-2759": list(range(19, 24)) + [0, 1]}


def tts_spans(period=""):
    """[(weekday trips, [(line, km from, km to), ...], changes lines), ...] on Lines 1 and 2 for every station pair of
    the TTS 2016 table (period: "" for the whole day, or a key of TTS_PERIODS). changes lines: False, or the line the
    trip changes to ("l1" or "l2")."""
    rows = list(csv.reader(open(TTS_FILE.format("-" + period if period else ""))))
    h = next(i for i, r in enumerate(rows) if r and r[0] == "" and len(r) > 10)
    cols = [c.replace(" Station", "") for c in rows[h][1:]]
    pos = {k: dict(zip([s for s, _ in usage[LINE[k]]], positions(k))) for k in ("l1", "l2")}

    def lines(st):
        n = TTS_NAMES.get(st, st)
        ls = {k for k in ("l1", "l2") if n in pos[k]}
        ls |= {"l3"} if st in TTS_L3 or n == "Kennedy" else set()
        ls |= {"l4"} if st in TTS_L4 or n == "Sheppard-Yonge" else set()
        assert ls, st
        # where the trip meets Line 1 or 2: the station itself, or Kennedy / Sheppard-Yonge
        end = n if ls & {"l1", "l2"} else ("Kennedy" if "l3" in ls else "Sheppard-Yonge")
        return ls, end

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
                x = min(INTERCHANGES, key=lambda s: abs(pos["l2"][e2] - pos["l2"][s]) + abs(pos["l1"][e1] - pos["l1"][s]))
                sp = [(k, pos[k][e], pos[k][x]) for k, e in (("l2", e2), ("l1", e1)) if e != x]
                # boarding on Line 2's side, it changes to Line 1
                out.append((float(v), sp, "l1" if e2 == ea else "l2"))
            else:
                k = next((k for k in ("l1", "l2") if k in uses and ea in pos[k] and eb in pos[k]), None)
                out.append((float(v), [(k, pos[k][ea], pos[k][eb])] if k and ea != eb else [], False))
    return out, pos


def tts_check():
    """The TTS's Line 1 - Line 2 transfers, each line's average trip and its riders across the cordon's links."""
    spans, pos = tts_spans()
    line_trips = {k: sum(v for v, sp, _ in spans for kk, *_ in sp if kk == k) for k in ("l1", "l2")}
    km = {k: sum(v * abs(b - a) for v, sp, _ in spans for kk, a, b in sp if kk == k) for k in ("l1", "l2")}
    changes = sum(v for v, _, t in spans if t)
    changes_to = {k: sum(v for v, _, t in spans if t == k) for k in ("l1", "l2")}
    cross = {}
    for s, (ck, links) in [(s, x) for screens in SCREENS.values() for s, x in screens.items()]:
        k = "l1" if ck == "l1" else "l2"
        cuts = [(pos[k][a] + pos[k][b]) / 2 for a, b in links]
        cross[s] = sum(v for v, sp, _ in spans for kk, a, b in sp for c in cuts if kk == k and min(a, b) < c < max(a, b))
    return {"journeys": sum(v for v, _, _ in spans), "line_trips": line_trips, "changes": changes,
            "changes_to": changes_to,
            "change_share": changes / sum(line_trips.values()),
            "trip_km": {k: km[k] / line_trips[k] for k in km}, "crossings": cross}


def cordon_hours(ck, hours):
    """Riders crossing a cordon screenline in the given hours, both directions (the hour after 1 a.m. half open)."""
    D = SUB[ck]
    return sum((d[h] if d[h] is not None else (e[h] or 0.0)) * open_share(h)
               for d, e in zip(D["dirs"].values(), D["estimated"].values()) for h in hours)


def tts_scaled():
    """Each line's average trip from the survey's trips scaled to the cordon counts, period by period.

    In each period the survey's trips on a line are scaled so that its riders across the line's counted links match the
    count (Line 2: the ratio averaged over the Don and the two Bathurst links). The scaled survey then falls short of
    the line's trips in the station usage; the shortfall are trips that do not cross the cordon. Central: they are as
    long as the survey's own trips that do not cross it. Low: one stop (1 km)."""
    links = {"l1": [("l1", SCREENS["l1"]["north"][1])],
             "l2": [(SCREENS["l2"][s][0], SCREENS["l2"][s][1]) for s in ("don", "bathurst_e", "bathurst_w")]}
    acc = {k: {"trips": 0.0, "km": 0.0, "non_trips": 0.0, "non_km": 0.0} for k in links}
    weights = {}
    for per, hours in TTS_PERIODS.items():
        spans, pos = tts_spans(per)
        for k, scr in links.items():
            cuts = [[(pos[k][a] + pos[k][b]) / 2 for a, b in lk] for _, lk in scr]
            ratios = [cordon_hours(ck, hours) / sum(v for v, sp, _ in spans for kk, a, b in sp for c in cs
                                                     if kk == k and min(a, b) < c < max(a, b))
                      for (ck, _), cs in zip(scr, cuts)]
            w = weights.setdefault(k, {})[per] = sum(ratios) / len(ratios)
            every = [c for cs in cuts for c in cs]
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
        trips = sum(u for _, u in usage[LINE[k]]) / 2
        rest = trips - o["trips"]
        non = o["non_km"] / o["non_trips"]
        out[k] = {"weights": weights[k], "scaled_trips": o["trips"], "usage_trips": trips, "rest": rest,
                  "scaled_km": o["km"] / o["trips"], "non_crossing_km": non,
                  "trip_km": (o["km"] + rest * non) / trips, "trip_km_low": (o["km"] + rest * 1.0) / trips}
    return out


def transfers(tts, counted):
    """Line 1 - Line 2 transfers a weekday in 2019: (low, central, high)."""
    line_trips = sum(sum(u for _, u in usage[ln]) / 2 for ln in ("1", "2"))
    plat = {ln: dict(usage[ln]) for ln in ("1", "2")}
    bound = {st: min(plat["1"][st], plat["2"][st]) for st in INTERCHANGES}
    central = tts["change_share"] * line_trips
    # The TTS puts more riders across the cordon than were counted (scaled to the same line trips); it over-represents
    # long trips into downtown, which often change lines. Low: its transfers cut by its largest overstatement.
    scale = {k: sum(u for _, u in usage[LINE[k]]) / 2 / tts["line_trips"][k] for k in ("l1", "l2")}
    over = {s: tts["crossings"][s] * scale["l1" if s == "north" else "l2"] / counted[s] for s in counted}
    return {"bound_by_station": bound, "bound": sum(bound.values()), "tts_share": tts["change_share"],
            "tts_overstates_cordon": over,
            "weekday": [central / max(over.values()), central, sum(bound.values())],
            # the same, by the line changed to, in the survey's proportions
            "weekday_to": {k: [x * tts["changes_to"][k] / tts["changes"]
                               for x in (central / max(over.values()), central, sum(bound.values()))]
                           for k in ("l1", "l2")}}


def main():
    out = {"length_km": LENGTH_KM, "screens": {}, "peaks": {}}
    for key, screens in SCREENS.items():
        names = [s for s, _ in usage[LINE[key]]]
        P = [u / 2 for _, u in usage[LINE[key]]]
        x = positions(key)
        for s, (ck, links) in screens.items():
            counted = day_and_peak(ck)[0]
            T, mean = bisect(P, x, lambda T, m: sum(crossing(T, names, a, b) for a, b in links) < counted)
            out["screens"][s] = {"line": key, "counted": counted, "trip_km": mean}
        if key == "l1":
            fit = out["screens"]["north"]["trip_km"]
        else:
            sc = out["screens"]
            fit = (sc["don"]["trip_km"] + (sc["bathurst_e"]["trip_km"] + sc["bathurst_w"]["trip_km"]) / 2) / 2
        if "tts_scaled" not in out:
            out["tts_scaled"] = tts_scaled()
        surv = out["tts_scaled"][key]["trip_km"]
        # the two count-based estimates, averaged
        trip = (fit + surv) / 2
        out[key] = {"trip_km": trip, "fit_km": fit, "survey_km": surv, "stations": len(names), "weekday_trips": sum(P)}
        T = gravity(P, x, trip)
        for pk, (line, (a, b), count, ck, label) in PEAKS.items():
            if line != key:
                continue
            share = day_and_peak(ck)[1]
            model = crossing(T, names, a, b) * share
            def load(T):
                return crossing(T, names, a, b) * share
            Ti, implied = bisect(P, x, lambda T, m: load(T) < count)
            # False where the model cannot reach the count at any trip length (it then stops at its longest trips)
            reached = abs(load(Ti) / count - 1) < 0.02
            out["peaks"][pk] = {"line": key, "label": label, "counted": count, "modelled": model,
                                "implied_trip_km": implied, "reached": reached, "peak_share": share}
    out["tts"] = tts = tts_check()
    out["transfers"] = tr = transfers(tts, {s: o["counted"] for s, o in out["screens"].items()})
    print(f"TTS 2016: {tts['changes']:,.0f} of {tts['journeys']:,.0f} subway journeys change between Lines 1 and 2 "
          f"({tts['change_share']:.1%} of line trips); average line trip "
          + ", ".join(f"{k} {v:.2f} km" for k, v in tts["trip_km"].items())
          + "; cordon crossings vs counted " + ", ".join(f"{s} x{v:.2f}" for s, v in tr["tts_overstates_cordon"].items()))
    print(f"Line 1-2 transfers a weekday: {tr['weekday'][1]:,.0f} ({tr['weekday'][0]:,.0f}-{tr['weekday'][2]:,.0f}; "
          f"at most {tr['bound']:,.0f} from the platforms)")
    for s, o in out["screens"].items():
        print(f"{s:11s} counted {o['counted']:9,.0f} a day -> mean trip {o['trip_km']:.2f} km")
    for key in ("l1", "l2"):
        o, t = out[key], out["tts_scaled"][key]
        print(f"{key}: average trip {o['trip_km']:.2f} km = mean of the fit {o['fit_km']:.2f} and the scaled survey "
              f"{o['survey_km']:.2f} (low {t['trip_km_low']:.2f}; scaled survey {t['scaled_trips']:,.0f} of "
              f"{t['usage_trips']:,.0f} trips; period weights " + ", ".join(f"{p} {w:.2f}" for p, w in t["weights"].items()) + ")")
    for pk, o in out["peaks"].items():
        print(f"{o['label']:38s} counted {o['counted']:,}, model {o['modelled']:,.0f}; "
              f"matched at {o['implied_trip_km']:.2f} km")
    write_output("subway_trips", out, doc=__doc__, reads=["sources/hourly/", "sources/station-usage/", "sources/opendata/"])


if __name__ == "__main__":
    main()
