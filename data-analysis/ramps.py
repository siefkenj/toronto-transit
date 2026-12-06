"""The average trip on the Don Valley Parkway, measured from the City's counts of its ramps.

A road's average trip = its vehicle-km ÷ the vehicles that enter it. Entries are every on-ramp plus the traffic
already on the road where it starts (northbound: from the Gardiner, Lake Shore and the Don Roadway; southbound: from
the 401 and Hwy 404). Neither end is counted, so each end's volume comes from one mainline volume (north of Bloor)
by conservation: add the off-ramps and subtract the on-ramps between the end and that point. Vehicle-km come from
the same volume profile, ramp by ramp along the road.

The City counted almost every DVP ramp, on and off, in its 2008 and 2011 programs (sources/opendata/
svc-counts-expressways.csv; ramp names, positions and IDs from the Toronto Centreline). Each ramp's volume is the
mean of its weekday counts from 2005–2019. Three ramps have no count and are imputed (IMPUTED). A Monte Carlo
varies each count (year-to-year and day-to-day, COUNT_SIGMA), the imputations and the mainline volume.

It also sets the average trip on the report's two expressway corridors (road_trip). Trips on a long road are taken to
have exponentially distributed lengths and to start anywhere along it, and a stretch W km long sees the part of each
trip inside it (window_mean). The mean of those lengths is fitted to Toronto's two measured cases: the DVP (above) and
the 401 eastbound from Hwy 427 to Morningside Ave (35 km), 9.7–9.9 km from MTO's COMPASS loop counts of its ramps and
lanes, 5–11 a.m. on June 8, 1992 (hellinga-1998-401-od). The 407 ETR's 2024 trips (23.2 km on a 108 km road) were
used before; they predict both Toronto cases about a third too long. Each case predicted from the other's fit
(leave-one-out) is the test of the rule (backtest.py).
"""
import csv
import gzip
import json
import math
import random

from common import to_m, write_output

DVP_KM = 15.0  # model.py
# (name, direction, on/off, centreline IDs). Positions come from the centreline geometry.
RAMPS = [
    ("Eastern Av E → DVP N", "N", "on", [12353415]),
    ("Queen St E → DVP N", "N", "on", [60014518, 30033762]),
    ("Dundas St E → DVP N", "N", "on", [60021690]),
    ("DVP N → Bayview/Bloor", "N", "off", [6837746]),
    ("Bayview/Bloor → DVP N", "N", "on", [6837747]),
    ("DVP N → Don Mills Rd S", "N", "off", [1003]),
    ("DVP N → Don Mills Rd N", "N", "off", [6853473]),
    ("Don Mills Rd N → DVP N", "N", "on", [30066158, 30066159]),
    ("DVP N → Eglinton W", "N", "off", [444403]),
    ("DVP N → Eglinton E", "N", "off", [60029870, 60029792]),
    ("Eglinton E → DVP N", "N", "on", [60029920, 444302]),
    ("Eglinton W → DVP N", "N", "on", [444264, 60030334, 60030360, 60030402]),
    ("Wynford Dr → DVP N", "N", "on", [443610, 443948, 30029635, 30029636]),
    ("DVP N → Lawrence E", "N", "off", [442871]),
    ("DVP N → Lawrence W", "N", "off", [442364]),
    ("Lawrence E → DVP N", "N", "on", [442573]),
    ("Lawrence W → DVP N", "N", "on", [442292]),
    ("DVP N → York Mills", "N", "off", [440428]),
    ("York Mills E → DVP N", "N", "on", [440059]),
    ("York Mills W → DVP N", "N", "on", [440058]),
    ("DVP S → York Mills", "S", "off", [60031704, 60031687]),
    ("York Mills → DVP S", "S", "on", [60022202]),
    ("DVP S → Lawrence W", "S", "off", [442447]),
    ("DVP S → Lawrence E", "S", "off", [442754]),
    ("Lawrence W → DVP S", "S", "on", [442391]),
    ("Lawrence E → DVP S", "S", "on", [442915]),
    ("DVP S → Wynford Dr", "S", "off", [443987]),
    ("DVP S → Eglinton", "S", "off", [444412]),
    ("Eglinton W → DVP S", "S", "on", [444361]),
    ("Eglinton E → DVP S", "S", "on", [60001565, 444638]),
    ("DVP S → Don Mills Rd N", "S", "off", [6853472]),
    ("DVP S → Don Mills Rd S", "S", "off", [6853470]),
    ("Don Mills Rd N → DVP S", "S", "on", [6853471]),
    ("Don Mills Rd S → DVP S", "S", "on", [30096580, 30096581]),
    ("DVP S → Bayview/Bloor", "S", "off", [6837743, 6837744, 6837745]),
    ("Bayview/Bloor → DVP S", "S", "on", [6837741, 30073956]),
    ("DVP S → Richmond St / Eastern Av", "S", "off", [12341145, 12341146, 12341148, 12387683, 30003488, 30003489]),
]
# Ramps with no count (weekday vehicles: central, low, high). The Bayview/Bloor ramp counted under the name
# "Bayview Bloor Dvp Ramp" (no direction) is taken as the southbound exit; the northbound exit there gets the same
# volume. Lawrence E southbound exit: as the northbound exit to Lawrence E. Richmond/Eastern: half the Eastern
# Av on-ramp's 2022 count (it affects only the last kilometre's vehicle-km).
IMPUTED = {"DVP N → Bayview/Bloor": (8000, 4000, 12000), "DVP S → Lawrence E": (5500, 2500, 8500),
           "DVP S → Richmond St / Eastern Av": (14000, 7000, 21000)}
# Mainline weekday volume, one direction, between Bloor and Don Mills Rd. Central: the City's ≈110,000 vehicles a
# weekday north of Bloor (toronto-83671-road-pricing-2015), halved. Range: model.py's corridor average (105,000)
# to the City's own 1997 count there (70,421 southbound, 68,729 northbound).
MAINLINE = (55000, 52500, 70000)
MAINLINE_AT = "Bayview/Bloor → DVP N"  # the reference lies just north of this ramp
COUNT_SIGMA = 0.10
YEARS = ("2005", "2019")


def main():
    counts = {}
    with open("sources/opendata/svc-counts-expressways.csv", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            v = r["avg_weekday_daily_vol"]
            if v and YEARS[0] <= r["count_date_start"][:4] <= YEARS[1]:
                counts.setdefault(int(r["centreline_id"]), []).append((r["count_date_start"][:10], float(v)))
    d = json.load(gzip.open("sources/opendata/centreline-near-expressways.geojson.gz", "rt", encoding="utf-8"))
    geom = {}
    main = []
    for f in d["features"]:
        p = f["properties"]
        pts = [to_m(*q) for l in f["geometry"]["coordinates"] for q in l]
        geom[int(p["CENTRELINE_ID"])] = pts
        if p["LINEAR_NAME_FULL"] == "Don Valley Parkway N":
            main += [l for l in f["geometry"]["coordinates"]]
    # the northbound mainline, piece by piece from its south end (it heads north throughout)
    pieces = sorted(([to_m(*q) for q in l] for l in main), key=lambda l: min(y for _, y in l))
    line = []
    for l in pieces:
        if line and math.dist(line[-1], l[-1]) < math.dist(line[-1], l[0]):
            l = l[::-1]
        line += l
    chain = [0.0]
    for a, b in zip(line, line[1:]):
        chain.append(chain[-1] + math.dist(a, b) / 1000)
    scale = DVP_KM / chain[-1]

    def position(ids):
        pts = [p for i in ids for p in geom[i]]
        cx, cy = sum(x for x, _ in pts) / len(pts), sum(y for _, y in pts) / len(pts)
        best = min(range(len(line) - 1), key=lambda k: math.dist((cx, cy), line[k]))
        return chain[best] * scale

    ramps = []
    for name, dr, kind, ids in RAMPS:
        obs = sorted(c for i in ids for c in counts.get(i, []))
        if obs:
            vol, lo, hi = sum(v for _, v in obs) / len(obs), None, None
        else:
            vol, lo, hi = IMPUTED[name]
        ramps.append({"name": name, "dir": dr, "kind": kind, "km": position(ids), "vol": vol, "lo": lo, "hi": hi,
                      "n_counts": len(obs), "years": sorted({y[:4] for y, _ in obs})})
    ref_km = next(r["km"] for r in ramps if r["name"] == MAINLINE_AT) + 0.2

    def measure(vol_of, mainline):
        vkm = entries = 0.0
        prof = {}
        for dr in ("N", "S"):
            rs = sorted((r for r in ramps if r["dir"] == dr), key=lambda r: r["km"] if dr == "N" else -r["km"])
            # distance travelled from the start of this direction
            at = (lambda km: km) if dr == "N" else (lambda km: DVP_KM - km)
            ref = at(ref_km)
            v0 = mainline - sum(vol_of(r) * (1 if r["kind"] == "on" else -1) for r in rs if at(r["km"]) < ref)
            v, x, p = v0, 0.0, [(0.0, v0)]
            for r in rs:
                vkm += v * (at(r["km"]) - x)
                x = at(r["km"])
                v += vol_of(r) if r["kind"] == "on" else -vol_of(r)
                p.append((x, v))
            vkm += v * (DVP_KM - x)
            entries += v0 + sum(vol_of(r) for r in rs if r["kind"] == "on")
            prof[dr] = p
        return vkm / entries, vkm, entries, prof

    trip, vkm, entries, prof = measure(lambda r: r["vol"], MAINLINE[0])
    rnd = random.Random(7)
    sims = []
    for _ in range(4000):
        f = {r["name"]: (rnd.uniform(r["lo"], r["hi"]) if r["lo"] is not None else r["vol"] * math.exp(rnd.gauss(0, COUNT_SIGMA)))
             for r in ramps}
        sims.append(measure(lambda r: f[r["name"]], rnd.uniform(MAINLINE[1], MAINLINE[2]))[0])
    sims.sort()
    q = lambda p: sims[int(p * (len(sims) - 1))]
    out = {"trip_km": trip, "p10": q(0.10), "p50": q(0.50), "p90": q(0.90), "vkm_weekday": vkm, "entries_weekday": entries,
           "two_way_avg_volume": vkm / DVP_KM, "length_km": DVP_KM, "mainline": MAINLINE, "ramps": ramps,
           "n_counted": sum(1 for r in ramps if r["n_counts"]), "n_imputed": sum(1 for r in ramps if not r["n_counts"]),
           "profile": prof, "count_sigma": COUNT_SIGMA, "road_trip": road_trips(trip)}
    print(f"DVP average trip {trip:.1f} km (80%: {q(0.1):.1f}–{q(0.9):.1f}); {entries:,.0f} entries and "
          f"{vkm / DVP_KM:,.0f} average two-way volume a weekday; {out['n_counted']} ramps counted, {out['n_imputed']} imputed")
    rt = out["road_trip"]
    print(f"road trips: fitted mean {rt['mean_km']:.1f} km (407: {rt['trip_407']:.1f}); "
          + "; ".join(f"{k} {c['trip_km']:.1f} km measured, {c['predicted_km']:.1f} from the other case, "
                      f"{c['rule_407_km']:.1f} by the 407 rule" for k, c in rt["cases"].items())
          + "; corridors " + ", ".join(f"{k} {v:.1f} km" for k, v in rt["trip_km"].items()))
    write_output("ramps", out, doc=__doc__, reads=["sources/opendata/"])


# ---------------------------------------------------------------- the corridors' average trips
# The 401's measured case (hellinga-1998-401-od): eastbound, Hwy 427 to Morningside Ave, 5-11 a.m., June 8, 1992; the
# two O-D estimates from the same counts give 9.9 and 9.7 km (vehicle-km / entries is fixed by the counts).
H401_1992 = {"window_km": 35.0, "trip_km": 9.8, "range": (9.7, 9.9)}
ETR407_TRIP = 2657.871e6 / 114.681e6  # 407 ETR 2024: vehicle-km / trips (etr407-2024-results)
CORRIDOR_KM = {"h401": 27.0, "gdvp": 33.0}  # model.py
_RND = random.Random(1)
_ROAD = 400.0
_DRAWS = [(_RND.uniform(0, _ROAD), _RND.expovariate(1.0)) for _ in range(200000)]


def window_mean(mean_km, window):
    """Average distance driven inside a window W km long (centred on a long road) by the trips that use it, when trip
    lengths are exponential with the given mean and trips start anywhere. The same draws every call, so it rises
    smoothly with mean_km."""
    a0 = (_ROAD - window) / 2
    a1 = a0 + window
    tot = cnt = 0
    for s, e1 in _DRAWS:
        ov = min(s + e1 * mean_km, a1) - max(s, a0)
        if ov > 0:
            tot += ov
            cnt += 1
    return tot / cnt


def fit_mean(trip_km, window):
    lo, hi = 1.0, 80.0
    for _ in range(40):
        m = (lo + hi) / 2
        lo, hi = (m, hi) if window_mean(m, window) < trip_km else (lo, m)
    return (lo + hi) / 2


def road_trips(dvp_trip):
    cases = {"dvp": {"label": "Don Valley Parkway, Gardiner to Hwy 401 (City ramp counts, 2005–2019)",
                     "window_km": DVP_KM, "trip_km": dvp_trip},
             "h401_1992": {"label": "401 eastbound, Hwy 427 to Morningside Ave (MTO loop counts, a.m. 1992)",
                           "window_km": H401_1992["window_km"], "trip_km": H401_1992["trip_km"]}}
    for c in cases.values():
        c["fitted_mean_km"] = fit_mean(c["trip_km"], c["window_km"])
        c["rule_407_km"] = window_mean(ETR407_TRIP, c["window_km"])
    for k, c in cases.items():  # leave-one-out: predicted from the other case's fit
        other = next(o for kk, o in cases.items() if kk != k)
        c["predicted_km"] = window_mean(other["fitted_mean_km"], c["window_km"])
    mean = math.exp(sum(math.log(c["fitted_mean_km"]) for c in cases.values()) / len(cases))
    return {"mean_km": mean, "cases": cases, "trip_407": ETR407_TRIP,
            "trip_km": {k: window_mean(mean, w) for k, w in CORRIDOR_KM.items()},
            "rule_407_km": {k: window_mean(ETR407_TRIP, w) for k, w in CORRIDOR_KM.items()}}


if __name__ == "__main__":
    main()
