"""Speeds and travel times on the Gardiner Expressway and the Don Valley Parkway by time of day, 2016 weekdays.

Writes congestion.json, which line2-vs-401-cost-per-rider.typ reads (section "Through the day"). Data:
sources/congestion/toronto-bluetooth-travel-time-2016.zip, the City of Toronto's Bluetooth travel times
(open.toronto.ca, "Travel Times - Bluetooth", Open Government Licence - Toronto): the median travel time of the
vehicles detected on each segment in each 5-minute interval, for every day of 2016. Segment lengths and the
"normal" (speed-limit) times are in sources/congestion/routes/ (bluetooth_routes_wgs84.dbf).

2016 is the last full year in the dataset (2017 stops in March) and is well before the pandemic.
"""
import csv
import datetime
import io
import json
import statistics
import zipfile

# Segment chain, west to east along the Gardiner, then south to north up the DVP. Reader locations (from the
# route shapefile): A Islington Ave, B Park Lawn Rd, B1 Jameson Ave, C Strachan Ave, D Spadina Ave / York St,
# E Don Roadway, F Gerrard St, G Bloor St (Prince Edward Viaduct), H Don Mills Rd, I Eglinton Ave, J Lawrence Ave,
# K York Mills Rd.
NODES = ["A", "B", "B1", "C", "D", "E", "F", "G", "H", "I", "J", "K"]
NAMES = {"A": "Islington", "B": "Park Lawn", "B1": "Jameson", "C": "Strachan", "D": "Spadina", "E": "Don Roadway",
         "F": "Gerrard", "G": "Bloor", "H": "Don Mills", "I": "Eglinton", "J": "Lawrence", "K": "York Mills"}
GARDINER = NODES[:6]  # A ... E
DVP = NODES[5:]  # E ... K
LIMIT = {"Gardiner": 90, "DVP": 90}  # km/h, both roads

def read_dbf(path):
    raw = open(path, "rb").read()
    n, hl, rl = int.from_bytes(raw[4:8], "little"), int.from_bytes(raw[8:10], "little"), int.from_bytes(raw[10:12], "little")
    fields = []
    for i in range(32, hl - 1, 32):
        fields.append((raw[i:i + 11].split(b"\0")[0].decode(), raw[i + 16]))
    rows = []
    for r in range(n):
        rec, o, row = raw[hl + r * rl + 1:hl + (r + 1) * rl], 0, {}
        for name, ln in fields:
            row[name] = rec[o:o + ln].decode("latin-1").strip()
            o += ln
        rows.append(row)
    return rows

LENGTH = {r["resultId"]: float(r["length_m"]) for r in read_dbf("sources/congestion/routes/bluetooth_routes_wgs84.dbf")}

def chain(nodes):
    return [f"{a}_{b}" for a, b in zip(nodes, nodes[1:])]

ROUTES = {
    # inbound = toward downtown in the morning
    "gardiner_eb": chain(GARDINER), "gardiner_wb": chain(GARDINER[::-1]),
    "dvp_sb": chain(DVP[::-1]), "dvp_nb": chain(DVP),
}
SEGS = {s for r in ROUTES.values() for s in r}

# Statutory holidays in Ontario, 2016 (weekdays only matter), and the Christmas-New Year week, left out.
HOLIDAYS = {"2016-01-01", "2016-02-15", "2016-03-25", "2016-05-23", "2016-07-01", "2016-08-01", "2016-09-05",
            "2016-10-10", "2016-12-26", "2016-12-27", "2016-12-28", "2016-12-29", "2016-12-30"}

# times[seg][date][slot] = median travel time (s) in that 5-minute interval; slot = minutes after midnight // 5
times = {s: {} for s in SEGS}
with zipfile.ZipFile("sources/congestion/toronto-bluetooth-travel-time-2016.zip") as z:
    with z.open("travel-time-2016.csv") as f:
        for r in csv.DictReader(io.TextIOWrapper(f, "utf-8")):
            s = r["resultId"]
            if s not in SEGS:
                continue
            stamp = r["updated"]  # end of the interval, local time, e.g. 2016-01-01T00:05:00-05
            day, hh, mm = stamp[:10], int(stamp[11:13]), int(stamp[14:16])
            if not day.startswith("2016") or day in HOLIDAYS or datetime.date.fromisoformat(day).weekday() >= 5:
                continue
            slot = (hh * 60 + mm - 5) % 1440 // 5  # the interval's start
            times[s].setdefault(day, {})[slot] = float(r["timeInSeconds"])

SLOTS = range(288)
QSLOT = 3  # 15-minute bins (three 5-minute intervals) for the output

def pctl(xs, p):
    xs = sorted(xs)
    if not xs:
        return None
    k = (len(xs) - 1) * p
    lo = int(k)
    return xs[lo] + (xs[min(lo + 1, len(xs) - 1)] - xs[lo]) * (k - lo)

def seg_speed(s):
    """Per 15-minute bin: median, 25th and 75th percentile across weekdays of the segment speed (km/h)."""
    out = []
    for b in range(0, 288, QSLOT):
        v = [LENGTH[s] / 1000 / (t / 3600) for d in times[s].values() for sl in range(b, b + QSLOT) if (t := d.get(sl))]
        out.append({"p25": pctl(v, 0.25), "p50": pctl(v, 0.5), "p75": pctl(v, 0.75), "n": len(v)})
    return out

def route_time(route):
    """Per 15-minute bin of departure: travel time (min) along the whole route, the sum of each segment's 5-minute
    median at the same moment (an "instantaneous" travel time), on days with every segment reported. Median and
    85th percentile across weekdays."""
    days = set.intersection(*(set(times[s]) for s in route))
    out = []
    for b in range(0, 288, QSLOT):
        v = []
        for d in days:
            for sl in range(b, b + QSLOT):
                ts = [times[s][d].get(sl) for s in route]
                if all(ts):
                    v.append(sum(ts) / 60)
        out.append({"p50": pctl(v, 0.5), "p85": pctl(v, 0.85), "p15": pctl(v, 0.15), "n": len(v)})
    km = sum(LENGTH[s] for s in route) / 1000
    return {"km": km, "limit_min": km / 90 * 60, "by_bin": out, "days": len(days)}

segments = {}
for name, route in ROUTES.items():
    for s in route:
        a, b = s.split("_")
        segments[s] = {"from": NAMES[a], "to": NAMES[b], "km": LENGTH[s] / 1000, "road": "Gardiner" if a in GARDINER and b in GARDINER else "DVP",
                       "speed": seg_speed(s)}

routes = {k: route_time(r) for k, r in ROUTES.items()}
for k, R in routes.items():
    R["segments"] = ROUTES[k]
    R["from"], R["to"] = NAMES[ROUTES[k][0].split("_")[0]], NAMES[ROUTES[k][-1].split("_")[1]]
    best = min(b["p50"] for b in R["by_bin"] if b["p50"])
    R["free_min"] = best
    worst = max(range(96), key=lambda i: R["by_bin"][i]["p50"] or 0)
    R["worst_bin"], R["worst_min"] = worst, R["by_bin"][worst]["p50"]
    R["worst_speed"] = R["km"] / (R["worst_min"] / 60)

# How often each segment is below 80% of the limit (72 km/h) in each hour, across weekdays: share of 5-min intervals.
def slow_share(s, limit=90):
    out = []
    for h in range(24):
        v = [LENGTH[s] / 1000 / (t / 3600) for d in times[s].values() for sl in range(h * 12, h * 12 + 12) if (t := d.get(sl))]
        out.append(sum(x < 0.8 * limit for x in v) / len(v) if v else None)
    return out
for s in segments:
    segments[s]["slow_share"] = slow_share(s)

# ---------------------------------------------------------------- MTO car GPS speeds, 2016 (all three roads)
# sources/congestion/mto-car-speeds-2016-toronto.json: MTO, "2016 travel speed and performance measure - car"
# (data.ontario.ca, "Average car travel speed and performance indices"; Open Government Licence - Ontario), the
# average weekday speed on each road segment in each hour (ATS_WD00 ... ATS_WD23, km/h; 0 = too few observations),
# from the GPS traces of a smartphone traveller-information app. DIR: 1 north, 2 east, 3 west, 4 south.
# Corridor speed in an hour = length / time summed over the segments with data, in hours when they cover at least
# 70% of the corridor. 401: Hwy 427 (79.59 W) to Kennedy Rd (79.28 W), express and collector lanes together.
mto = json.load(open("sources/congestion/mto-car-speeds-2016-toronto.json"))["features"]
MTO_ROUTES = {
    "h401_eb": (("Highway 401 Expy", "Highway 401 Collector"), 2, (-79.595, -79.28), "lon"),
    "h401_wb": (("Highway 401 Expy", "Highway 401 Collector"), 3, (-79.595, -79.28), "lon"),
    "gardiner_eb": (("Gardiner Expy E",), 2, (-79.545, -79.35), "lon"),
    "gardiner_wb": (("Gardiner Expy W",), 3, (-79.545, -79.35), "lon"),
    "dvp_sb": (("Don Valley Pky S",), 4, (43.648, 43.775), "lat"),
    "dvp_nb": (("Don Valley Pky N",), 1, (43.648, 43.775), "lat"),
}
def mto_route(roads, d, rng, axis):
    fs = []
    for f in mto:
        a = f["attributes"]
        x0, y0 = f["geometry"]["paths"][0][0]
        v = x0 if axis == "lon" else y0
        if a["RDNAME"] in roads and a["DIR"] == d and rng[0] <= v <= rng[1]:
            fs.append(a)
    total = sum(a["LENGTH"] for a in fs) / (len(roads))  # km of corridor (express and collector each span it)
    speed, cover = [], []
    for h in range(24):
        have = [(a["LENGTH"], a[f"ATS_WD{h:02d}"]) for a in fs if a[f"ATS_WD{h:02d}"] > 0]
        L = sum(l for l, _ in have)
        c = L / (total * len(roads))
        cover.append(c)
        speed.append(L / sum(l / v for l, v in have) if have and c >= 0.7 else None)
    return {"km": total, "segments": len(fs), "speed": speed, "coverage": cover}
mto_out = {k: mto_route(*v) for k, v in MTO_ROUTES.items()}
for k, R in mto_out.items():
    v = [x for x in R["speed"] if x]
    R["min_speed"] = min(v)
    R["min_hour"] = R["speed"].index(R["min_speed"])
# Bluetooth corridor speeds by hour (median weekday), for the same chart
for k, R in routes.items():
    R["speed_by_hour"] = [R["km"] / (statistics.mean(b["p50"] for b in R["by_bin"][h * 4:h * 4 + 4]) / 60) for h in range(24)]

# Hours in which a corridor moves below 80% of its limit in either direction: the shading in the hourly-flow chart.
# 401: MTO (100 km/h limit); Gardiner: Bluetooth, Islington - Don Roadway (90 km/h).
# 6 a.m. - 9 p.m. only: overnight the MTO sample is thin (and lane closures for roadwork are common).
def slow(series, limit):
    return [6 <= h < 21 and any(v is not None and v < 0.8 * limit for v in (s[h] for s in series)) for h in range(24)]
slow_hours = {
    "h401": slow([mto_out["h401_eb"]["speed"], mto_out["h401_wb"]["speed"]], 100),
    "gdvp": slow([routes["gardiner_eb"]["speed_by_hour"], routes["gardiner_wb"]["speed_by_hour"]], 90),
}

out = {"year": 2016, "weekdays": len(set.union(*(set(times[s]) for s in SEGS))), "bin_minutes": 5 * QSLOT,
       "names": NAMES, "routes": routes, "segments": segments, "mto": mto_out, "slow_hours": slow_hours}
json.dump(out, open("congestion.json", "w"), indent=1)

def hm(i):
    return f"{i * 15 // 60:02d}:{i * 15 % 60:02d}"
print("weekdays", out["weekdays"])
for k, R in routes.items():
    print(f"{k}: {R['from']} -> {R['to']} {R['km']:.1f} km, at the limit {R['limit_min']:.1f} min, best {R['free_min']:.1f}, "
          f"worst median {R['worst_min']:.1f} min at {hm(R['worst_bin'])} ({R['worst_speed']:.0f} km/h); days {R['days']}")
for s, S in segments.items():
    p = [b["p50"] for b in S["speed"]]
    lo = min(range(96), key=lambda i: p[i] or 999)
    print(f"  {s:6s} {S['from']:>11s} -> {S['to']:<11s} {S['km']:.1f} km  slowest median {p[lo]:.0f} km/h at {hm(lo)}; "
          f"share <72 km/h 8h {S['slow_share'][8]:.0%} 17h {S['slow_share'][17]:.0%}")
for k, R in mto_out.items():
    print(f"MTO {k}: {R['km']:.1f} km, {R['segments']} segs, slowest {R['min_speed']:.0f} km/h at {R['min_hour']} h;",
          " ".join(f"{h}:{R['speed'][h]:.0f}" if R['speed'][h] else f"{h}:-" for h in range(5, 23)))
for k, R in routes.items():
    print(f"BT  {k}:", " ".join(f"{h}:{R['speed_by_hour'][h]:.0f}" for h in range(5, 23)))
print("slow hours", {k: [h for h, x in enumerate(v) if x] for k, v in slow_hours.items()})
