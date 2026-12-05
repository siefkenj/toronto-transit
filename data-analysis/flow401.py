"""Highway 401 through Toronto, hour by hour and section by section, in each direction: a flow model through its ramps.

Writes data-analysis/output/flow401.json, which hourly.py (the 401's busiest point) and trips.py (its trips by hour)
read.

The vehicles on each mainline section in an hour = the traffic entering at one end + the on-ramps - the off-ramps
along the way. Weekday average, 2016 (the MTO volumes' latest counted base before the pandemic).
- Daily volumes per section: MTO's AADT for 2016 (sources/road-volumes/mto-traffic-volumes-1988-2024.csv; each row's
  section runs west from its interchange) ÷ 0.90 (an average day ÷ an average weekday, model.py) ÷ 2 per direction.
- Ends: MTO's Commercial Vehicle Survey, modelled 2012 weekday hourly counts at the nearest 401 stations with data:
  Milton (ON0032 EB, ON0033 WB) at the west end and Whitby (ON0034 EB, ON0034W WB) at the east end. Each direction is
  run forward from its upstream end and backward from its downstream end, and the two runs are blended linearly by
  distance (each counts fully at its own end).
- Counted ramps: the City's weekday counts of the 401's ramps, 1990-2004 (sources/road-volumes/toronto-svc-401-ramps-
  1990-2004-15min.csv; fetch_open_data.py svc), give each ramp's hourly shape. Its daily volume is scaled to 2016 by
  MTO's growth across that interchange since the count year.
- Everything not counted (the freeway-to-freeway ramps at Hwys 427, 409, 400 and 404, and uncounted arterial ramps):
  the difference between MTO's daily change across the interchange and the counted ramps' net, given the mainline's
  own hourly shape there.
Variants (the ranges): each direction from its upstream end only, or from its downstream end only.
"""
import collections
import csv
import datetime
import re

from common import cvs_series, write_output

WEEKDAY = 0.90
YEAR = "2016"
TRUCK_PPV = 1.0  # a truck carries its driver


def ppv(h):
    """Expressway occupancy by hour (hourly.py: GTHA cordon count 2016, persons per car)."""
    return 1.13 if 6 <= h < 10 else 1.175 if 10 <= h < 15 else 1.165 if 15 <= h < 19 else 1.17


def norm(xs):
    s = sum(xs)
    return [x / s for x in xs]


# ---------------------------------------------------------------- MTO sections, west -> east
num = lambda s: float(s.replace(",", "")) if s.strip() and s.strip() != "N/A" else None
AADT, LEN, TRUCK = collections.defaultdict(dict), {}, {}
for r in csv.DictReader(open("sources/road-volumes/mto-traffic-volumes-1988-2024.csv", encoding="latin-1")):
    if r["Hwy No"].strip() != "401":
        continue
    AADT[r["LHRS"]][r["Year"]] = num(r["AADT"])
    if r["Year"] == YEAR:
        LEN[r["LHRS"]], TRUCK[r["LHRS"]] = num(r["Length"]), num(r["Truck %"]) / 100
# Each row's section runs west from its interchange, so listed west -> east each section ends at its own interchange.
# From the Etobicoke Creek (Toronto's west boundary) to Kingston Rd near the Rouge.
SECTIONS = [("47671", "Hwy 427"), ("47667", "Dixon Rd"), ("47663", "Islington Ave"), ("47661", "Weston Rd"),
            ("47660", "Hwy 400"), ("47656", "Keele St"), ("47654", "Dufferin St"), ("47652", "Allen Rd"),
            ("47650", "Bathurst St"), ("47647", "Avenue Rd"), ("47643", "Yonge St"), ("47642", "Bayview Ave"),
            ("47640", "Leslie St"), ("47635", "Hwy 404"), ("47633", "Victoria Park Ave"), ("47631", "Warden Ave"),
            ("47629", "Kennedy Rd"), ("47628", "Brimley Rd"), ("47627", "McCowan Rd"), ("47626", "Markham Rd"),
            ("47625", "Neilson Rd"), ("47624", "Morningside Ave"), ("47622", "Meadowvale Rd"), ("47614", "Kingston Rd")]
N = len(SECTIONS)
KM0, x = [], 0.0
for lhrs, _ in SECTIONS:
    KM0.append(x)
    x += LEN[lhrs]
TOTAL_KM = x
ICS = [name for _, name in SECTIONS[:-1]]  # the interchange between section k and k + 1 (section k's east end)
# The report's corridor (model.py): Hwy 427 to Kennedy Rd
CORRIDOR = list(range(1, [l for l, _ in SECTIONS].index("47629") + 1))
POINT = "47660"  # Weston Rd - Hwy 400, the busiest section (hourly.py's point)


def weekday_dir(lhrs, year=YEAR):
    return AADT[lhrs][year] / WEEKDAY / 2


END = {"EB": {"west": norm(cvs_series("ON0032")), "east": norm(cvs_series("ON0034"))},
       "WB": {"west": norm(cvs_series("ON0033")), "east": norm(cvs_series("ON0034W"))}}

# ---------------------------------------------------------------- the counted ramps
# Two formats appear in the City's raw counts. Most 1993-94 counts (and some later) are 24 hourly values stored as if
# they were 15-minute records: a run of 24 consecutive records starting at the hour the count began, with zeros
# around it, so each record is one hour (hour = start hour + i, mod 24). The others are 15-minute records over full
# days. A weekday is kept only if every hour from 5 a.m. to 11 p.m. has traffic.
RAW = collections.defaultdict(list)  # (count, direction) -> [(time, volume)]
INFO = {}
for r in csv.DictReader(open("sources/road-volumes/toronto-svc-401-ramps-1990-2004-15min.csv", encoding="utf-8")):
    t = datetime.datetime.fromisoformat(r["time_start"])
    RAW[(r["count_id"], r["direction"] or "-")].append((t, int(float(r["volume_15min"] or 0))))
    i = INFO.setdefault(r["count_id"], {"name": r["location_name"], "centreline": r["centreline_id"], "date": t.date()})
    i["date"] = min(i["date"], t.date())


def weekday_days(rows):
    byday = collections.defaultdict(list)
    for t, v in sorted(rows):
        byday[t.date()].append((t, v))
    days = []
    for d, rs in byday.items():
        nz = [i for i, (_, v) in enumerate(rs) if v > 0]
        if d.weekday() >= 5 or not nz or len(rs) != 96:
            continue
        hours = [0] * 24
        if nz[-1] - nz[0] < 24 and len(nz) >= 20:  # 24 hourly values under 15-minute stamps
            block = rs[nz[0]:nz[0] + 24]
            if len(block) < 24:
                continue
            for i, (_, v) in enumerate(block):
                hours[(block[0][0].hour + i) % 24] = v
        else:
            for t, v in rs:
                hours[t.hour] += v
        if min(hours[5:23]) > 0:
            days.append(hours)
    return days


COUNTS = {}  # count -> its weekday profile, directions added
for (cid, _), rows in RAW.items():
    days = weekday_days(rows)
    if days:
        prof = [sum(d[h] for d in days) / len(days) for h in range(24)]
        c = COUNTS.setdefault(cid, [0.0] * 24)
        COUNTS[cid] = [a + b for a, b in zip(c, prof)]

# Which interchange, direction and kind each count is, from its name ("Weston Rd S to 401 W Ramp", "401 E to Keele St
# Ramp"): the side that names the 401 gives the direction; on-ramp if the 401 is where it goes.
KEYS = [("Martin G", "Dixon Rd"), ("Dixon", "Dixon Rd"), ("Islington", "Islington Ave"), ("Weston", "Weston Rd"),
        ("Keele", "Keele St"), ("Dufferin", "Dufferin St"), ("Allen", "Allen Rd"), ("Yorkdale", "Allen Rd"),
        ("Avenue", "Avenue Rd"), ("Yonge", "Yonge St"), ("Bayview", "Bayview Ave"), ("Leslie", "Leslie St"),
        ("DVP", "Hwy 404"), ("Victoria", "Victoria Park Ave"), ("Warden", "Warden Ave"), ("Kennedy", "Kennedy Rd"),
        ("Brimley", "Brimley Rd"), ("Progress", "McCowan Rd"), ("Mccowan", "McCowan Rd"), ("Corporate", "McCowan Rd"),
        ("Markham", "Markham Rd"), ("Morningside", "Morningside Ave"), ("Meadowvale", "Meadowvale Rd")]
# left out: the 427/Eglinton ramps, a 404 count that is the mainline, and ramps east of the model
SKIP = ("Hwy 427", "Hwy 404 Ramp", "Port Union", "2a E", "Kingston Rd")
SKIP_IDS = {"1677"}  # an Islington on-ramp counted at 980 a day on a day of its own: a partial count


def parse(name):
    n = re.sub(r"\s*\(id: \d+\)", "", name)
    n = re.sub(r"^[^/]*? to ", "", n)
    if any(s in n for s in SKIP):
        return None
    a, b = [p.strip() for p in n.removesuffix(" Ramp").split(" / ", 1)]
    if "401" in a:
        kind, side, other = "off", a, b
    elif "401" in b:
        kind, side, other = "on", b, a
    else:
        return None
    m = re.search(r"\b([EW])$", side)
    ic = next((v for k, v in KEYS if k in other), None)
    return (ic, "EB" if m.group(1) == "E" else "WB", kind) if m and ic else None


def ic_growth(ic, year):
    """MTO's growth across an interchange, from the count year to 2016."""
    k = ICS.index(ic)
    a, b = SECTIONS[k][0], SECTIONS[k + 1][0]
    y = str(min(max(int(year), 1988), 2024))
    return (AADT[a][YEAR] + AADT[b][YEAR]) / (AADT[a][y] + AADT[b][y])


# Counts on the same centreline and day are parts of one ramp (added); other days are repeat counts (averaged). The
# 1993 pair at Weston Rd S -> 401 W collectors, on different days, matches the 1996 same-day pair, so it is added too.
by_ramp = collections.defaultdict(lambda: collections.defaultdict(list))
for cid, hours in COUNTS.items():
    p = parse(INFO[cid]["name"]) if cid not in SKIP_IDS else None
    if not p:
        continue
    day = INFO[cid]["date"].isoformat()
    if INFO[cid]["centreline"] == "445769" and day[:4] == "1993":
        day = "1993-weston"
    by_ramp[(p, INFO[cid]["centreline"])][day].append(hours)
RAMPS = []
for (p, cl), days in by_ramp.items():
    obs = [(day[:4], [sum(h[i] for h in hs) for i in range(24)]) for day, hs in days.items()]
    RAMPS.append({"ic": p[0], "dir": p[1], "kind": p[2], "centreline": cl, "years": sorted({y for y, _ in obs}),
                  "day_2016": sum(sum(t) * ic_growth(p[0], y) for y, t in obs) / len(obs),
                  "shape": [sum(norm(t)[h] for _, t in obs) / len(obs) for h in range(24)]})


# ---------------------------------------------------------------- the flows
def run(d, start_end):
    """One direction, from one end: vehicles per hour on every section (west -> east order)."""
    order = list(range(N)) if start_end == "west" else list(range(N - 1, -1, -1))
    forward = (d == "EB") == (start_end == "west")
    flow = {order[0]: [weekday_dir(SECTIONS[order[0]][0]) * s for s in END[d][start_end]]}
    for a, b in zip(order, order[1:]):
        ic = ICS[min(a, b)]
        net = weekday_dir(SECTIONS[b][0]) - weekday_dir(SECTIONS[a][0])
        if not forward:
            net = -net  # in the direction of travel: from b (upstream) to a
        ramp = [sum(r["day_2016"] * r["shape"][h] * (1 if r["kind"] == "on" else -1)
                    for r in RAMPS if r["ic"] == ic and r["dir"] == d) for h in range(24)]
        resid = net - sum(ramp)
        sh = norm(flow[a])
        delta = [ramp[h] + resid * sh[h] for h in range(24)]  # downstream - upstream
        flow[b] = [flow[a][h] + delta[h] if forward else flow[a][h] - delta[h] for h in range(24)]
    return [flow[k] for k in range(N)]


RUNS = {}
for d in ("EB", "WB"):
    up, down = ("west", "east") if d == "EB" else ("east", "west")
    f, g = run(d, up), run(d, down)
    blend = []
    for k in range(N):
        mid = (KM0[k] + LEN[SECTIONS[k][0]] / 2) / TOTAL_KM
        w = 1 - mid if d == "EB" else mid  # the weight on the run from the upstream end
        blend.append([w * a + (1 - w) * b for a, b in zip(f[k], g[k])])
    RUNS[d] = {"blend": blend, "upstream": f, "downstream": g}
VARIANTS = ("blend", "upstream", "downstream")


def people(veh, k, h):
    t = TRUCK[SECTIONS[k][0]]
    return veh * ((1 - t) * ppv(h) + t * TRUCK_PPV)


def person_km(v, ks):
    return [sum(people(RUNS[d][v][k][h], k, h) * LEN[SECTIONS[k][0]] for d in ("EB", "WB") for k in ks)
            for h in range(24)]


# checks: how far each one-ended run lands from the other end's station shape (half the summed absolute difference of
# the hourly shares), against how far the two stations' shapes are apart
dist = lambda a, b: sum(abs(x - y) for x, y in zip(norm(a), norm(b))) / 2
checks = {}
for d in ("EB", "WB"):
    first, last = (0, N - 1) if d == "EB" else (N - 1, 0)
    src, tgt = (END[d]["west"], END[d]["east"]) if d == "EB" else (END[d]["east"], END[d]["west"])
    checks[d] = {"upstream_run_vs_downstream_station": dist(RUNS[d]["upstream"][last], tgt),
                 "downstream_run_vs_upstream_station": dist(RUNS[d]["downstream"][first], src),
                 "stations_apart": dist(src, tgt),
                 "min_flow": min(min(v) for r in ("upstream", "downstream") for v in RUNS[d][r])}

kp = [l for l, _ in SECTIONS].index(POINT)
out = {
    "sections": [{"lhrs": l, "to": n, "km0": KM0[k], "len": LEN[l], "truck": TRUCK[l], "weekday_dir": weekday_dir(l)}
                 for k, (l, n) in enumerate(SECTIONS)],
    "km": TOTAL_KM,
    "corridor": {"sections": CORRIDOR, "km": sum(LEN[SECTIONS[k][0]] for k in CORRIDOR),
                 "from": SECTIONS[CORRIDOR[0] - 1][1], "to": SECTIONS[CORRIDOR[-1]][1]},
    "flows": {v: {d: RUNS[d][v] for d in RUNS} for v in VARIANTS},
    # people per hour, each direction, at the busiest section (hourly.py)
    "point": {"lhrs": POINT, "from": SECTIONS[kp - 1][1], "to": SECTIONS[kp][1], "truck": TRUCK[POINT],
              "weekday": 2 * weekday_dir(POINT),
              "vehicles": {v: {d: RUNS[d][v][kp] for d in RUNS} for v in VARIANTS}},
    "person_km": {v: person_km(v, CORRIDOR) for v in VARIANTS},
    "checks": checks,
    "ramps": [{k: r[k] for k in ("ic", "dir", "kind", "centreline", "years", "day_2016")} for r in RAMPS],
    "n_ramps": len(RAMPS),
    "n_counts": sum(len(d) for d in by_ramp.values()),
}
write_output("flow401", out, doc=__doc__, reads=["sources/road-volumes/", "sources/hourly/"])

for v in VARIANTS:
    p = out["person_km"][v]
    b = max(range(24), key=lambda h: p[h])
    print(f"{v:10s} busiest hour {b}: {p[b]:,.0f} person-km; day {sum(p):,.0f}")
print(f"{len(RAMPS)} ramps from {out['n_counts']} counts; corridor {out['corridor']['from']} - {out['corridor']['to']}, "
      f"{out['corridor']['km']:.1f} km")
print("checks", {d: {k: round(v, 4) for k, v in c.items()} for d, c in checks.items()})
