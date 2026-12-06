"""Land under the 401 and the Gardiner–DVP (City parcel map) and the subways' above-ground land (OpenStreetMap).

Roads. The City's parcel map covers every property, but no road, so a highway's land is part of the unparcelled
land between parcels. Within that land, each 5 m cell goes to its nearest line in the Toronto Centreline (distance
measured through the unparcelled land): the highway's own carriageways and ramps, or a crossing street, a railway, a
river, a trail or another highway. The highway's land is the cells that go to it, up to a distance D from its
lines. Its right-of-way edge is where the parcels begin, usually 30–60 m out; beyond that, unparcelled land is
interchange infield or open space (ravines, parks). The central value takes D = 100 m; the range runs from
D = 30 m to D = 200 m, widened by 5% for the map's accuracy and the corridor ends (MAP_ERROR).

Subways. OpenStreetMap maps each TTC track, with tunnel and bridge tags, and the yards, station grounds, bus
terminals as areas or points. Above-ground land is: the yards, all track outside them that is not in a tunnel
(open cuts, at-grade and median sections, and bridges and viaducts such as the Prince Edward and Humber viaducts)
as a 15 m wide strip (range 10–25 m), and the bus terminals at Line 1 and 2 stations. Elevated track counts like
surface track: the land under it can't be built on. A terminal mapped only as a point gets the median area of the
mapped ones (range: none to the upper quartile). Tunnels are left out.
Commuter lots are left out, like the drivers' destination parking: the report counts both under parking.

Sources: sources/opendata/ (see fetch_open_data.py).
"""
import collections
import gzip
import json
import math
from collections import deque

from common import corridor_of, to_m, write_output

CELL = 5.0  # m
TILE = 1000.0  # m, core of each tile
MARGIN = 250.0  # m of context around each core
D_LIST = (30, 45, 60, 75, 100, 125, 150, 200)
D_CENTRAL = 100
# The parcel map is "suitable for general planning purposes" (City of Toronto); with the choice of where each corridor
# ends (the middle of the 427 junction, Kennedy Rd, the Don), we allow 5% either way on top of the range in D.
MAP_ERROR = 0.05
SKIP_TYPES = {"Geostatistical line", "Major Shoreline", "Minor Shoreline (Land locked)", "Ferry Route", "Pending"}


# ---------------------------------------------------------------- roads
def load_lines():
    d = json.load(gzip.open("sources/opendata/centreline-near-expressways.geojson.gz", "rt", encoding="utf-8"))
    lines = []  # (label, [(x, y), ...])
    for f in d["features"]:
        p = f["properties"]
        if p["FEATURE_CODE_DESC"] in SKIP_TYPES:
            continue
        for l in f["geometry"]["coordinates"]:
            lon = sum(q[0] for q in l) / len(l)
            lab = corridor_of(p["LINEAR_NAME_FULL"], lon) if p["FEATURE_CODE_DESC"].startswith("Expressway") else None
            lines.append((lab or "other", [to_m(*q) for q in l]))
    return lines


def load_parcels():
    d = json.load(gzip.open("sources/opendata/parcels-near-expressways.geojson.gz", "rt", encoding="utf-8"))
    polys = []  # list of rings (all rings of a parcel together: even-odd fill handles holes)
    for f in d["features"]:
        for poly in f["geometry"]["coordinates"]:
            rings = [[to_m(*q) for q in ring] for ring in poly]
            xs = [x for x, _ in rings[0]]
            ys = [y for _, y in rings[0]]
            polys.append((min(xs), min(ys), max(xs), max(ys), rings))
    return polys


def grid_index(items, bbox_of, size=250.0):
    idx = collections.defaultdict(list)
    for i, it in enumerate(items):
        x0, y0, x1, y1 = bbox_of(it)
        for gx in range(int(x0 // size), int(x1 // size) + 1):
            for gy in range(int(y0 // size), int(y1 // size) + 1):
                idx[(gx, gy)].append(i)
    return idx, size


def query(index, x0, y0, x1, y1):
    idx, size = index
    out = set()
    for gx in range(int(x0 // size), int(x1 // size) + 1):
        for gy in range(int(y0 // size), int(y1 // size) + 1):
            out.update(idx.get((gx, gy), ()))
    return out


def measure_tile(cx, cy, lines, lidx, parcels, pidx, labels):
    """Area (m²) of each corridor's cells in the core tile [cx, cx+TILE) x [cy, cy+TILE), by distance band."""
    x0, y0 = cx - MARGIN, cy - MARGIN
    n = int((TILE + 2 * MARGIN) / CELL)
    covered = bytearray(n * n)
    # parcels: even-odd scanline fill at cell centres
    for i in query(pidx, x0, y0, x0 + n * CELL, y0 + n * CELL):
        px0, py0, px1, py1, rings = parcels[i]
        r0, r1 = max(0, int((py0 - y0) / CELL)), min(n - 1, int((py1 - y0) / CELL))
        for r in range(r0, r1 + 1):
            yc = y0 + (r + 0.5) * CELL
            xs = []
            for ring in rings:
                for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]):
                    if (ya > yc) != (yb > yc):
                        xs.append(xa + (yc - ya) * (xb - xa) / (yb - ya))
            xs.sort()
            for a, b in zip(xs[0::2], xs[1::2]):
                c0 = max(0, math.ceil((a - x0) / CELL - 0.5))
                c1 = min(n - 1, math.floor((b - x0) / CELL - 0.5))
                if c1 >= c0:
                    covered[r * n + c0:r * n + c1 + 1] = b"\1" * (c1 - c0 + 1)
    # seeds: every centreline point, every CELL/2 along each line
    best = [1e18] * (n * n)
    seed = [None] * (n * n)
    q = deque()
    for i in query(lidx, x0, y0, x0 + n * CELL, y0 + n * CELL):
        lab, pts = lines[i]
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            k = max(1, int(math.hypot(xb - xa, yb - ya) / (CELL / 2)))
            for j in range(k + 1):
                x, y = xa + (xb - xa) * j / k, ya + (yb - ya) * j / k
                c, r = int((x - x0) / CELL), int((y - y0) / CELL)
                if 0 <= c < n and 0 <= r < n:
                    cell = r * n + c
                    d = math.hypot(x0 + (c + 0.5) * CELL - x, y0 + (r + 0.5) * CELL - y)
                    if d < best[cell]:
                        if seed[cell] is None:
                            q.append(cell)
                        best[cell], seed[cell] = d, (x, y, labels[lab])
    # propagate the nearest seed through unparcelled cells (label-correcting search; exact distance to the seed)
    nb = (-1, 1, -n, n, -n - 1, -n + 1, n - 1, n + 1)
    dmax = max(D_LIST)
    while q:
        cell = q.popleft()
        sx, sy, sl = seed[cell]
        r, c = divmod(cell, n)
        for o in nb:
            m = cell + o
            if m < 0 or m >= n * n or covered[m]:
                continue
            mr, mc = divmod(m, n)
            if abs(mr - r) > 1 or abs(mc - c) > 1:
                continue
            d = math.hypot(x0 + (mc + 0.5) * CELL - sx, y0 + (mr + 0.5) * CELL - sy)
            if d < best[m] - 1e-9 and d <= dmax:
                best[m], seed[m] = d, (sx, sy, sl)
                q.append(m)
    # tally the core
    out = collections.Counter()
    k0 = int(MARGIN / CELL)
    k1 = k0 + int(TILE / CELL)
    for r in range(k0, k1):
        for c in range(k0, k1):
            cell = r * n + c
            if covered[cell] or seed[cell] is None:
                continue
            for D in D_LIST:
                if best[cell] <= D:
                    out[(seed[cell][2], D)] += CELL * CELL
    return out


def roads():
    lines = load_lines()
    parcels = load_parcels()
    names = sorted({lab for lab, _ in lines})
    labels = {lab: i for i, lab in enumerate(names)}
    lidx = grid_index(lines, lambda l: (min(x for x, _ in l[1]), min(y for _, y in l[1]),
                                         max(x for x, _ in l[1]), max(y for _, y in l[1])))
    pidx = grid_index(parcels, lambda p: p[:4])
    tiles = set()
    for lab, pts in lines:
        if lab == "other":
            continue
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            k = max(1, int(math.hypot(xb - xa, yb - ya) / 50))
            for j in range(k + 1):
                x, y = xa + (xb - xa) * j / k, ya + (yb - ya) * j / k
                for dx in (-max(D_LIST), 0, max(D_LIST)):
                    for dy in (-max(D_LIST), 0, max(D_LIST)):
                        tiles.add((int((x + dx) // TILE), int((y + dy) // TILE)))
    total = collections.Counter()
    for tx, ty in sorted(tiles):
        total.update(measure_tile(tx * TILE, ty * TILE, lines, lidx, parcels, pidx, labels))
    res = {}
    for lab in ("h401", "gardiner", "dvp"):
        by_d = {D: total[(labels[lab], D)] / 1e4 for D in D_LIST}  # ha
        res[lab] = {"by_d_ha": {str(D): a for D, a in by_d.items()}, "central": by_d[D_CENTRAL],
                    "lo": by_d[min(D_LIST)] / (1 + MAP_ERROR), "hi": by_d[max(D_LIST)] * (1 + MAP_ERROR)}
    return res


# ---------------------------------------------------------------- subways
YARDS = {"Wilson Yard": "l1", "Davisville Yard": "l1", "TTC Greenwood Yard": "l2", "Keele Yard": "l2"}
TTC_NAMES = ("TTC", "Toronto Transit Commission")
TERMINAL_REACH = 250.0  # m: a bus terminal this close to a Line 1 or 2 station serves it
# OSM's point there marks the subway platforms: no buses or streetcars stop at St George station.
NOT_TERMINALS = {"St. George"}
SUB_CELL = 2.5  # m: the subways' strips are 10-30 m wide
SECTION_GAP = 150.0  # m: open track this close together is measured together
SUB_PAD = 250.0  # m of context around each section
# A parcel that holds open track is the subway's own right-of-way when this share of its area lies within this
# distance of the track (central); the stricter and looser rules give the range.
OWN_RULE = {"central": (20.0, 0.7), "lo": (20.0, 0.9), "hi": (30.0, 0.6)}
MEDIAN_HALF = 7.5  # m: the range's low end keeps only unparcelled land this close to the track (a 15 m strip)
BRIDGE_WIDTH = (15.0, 10.0, 25.0)  # m, a viaduct's deck and the land kept clear under it (ASSUMPTION: central, lo, hi)


def ring_area(ring):
    xy = [to_m(p["lon"], p["lat"]) for p in ring]
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(xy, xy[1:] + xy[:1]))) / 2


def xy_area(ring):
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1]))) / 2


def inside(x, y, ring):
    c = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def scan_fill(rings, x0, y0, nx, ny, cell, mark):
    """Call mark(row, c0, c1) for the cells whose centres lie inside rings (even-odd)."""
    ys = [y for r in rings for _, y in r]
    r0, r1 = max(0, int((min(ys) - y0) / cell)), min(ny - 1, int((max(ys) - y0) / cell))
    for r in range(r0, r1 + 1):
        yc = y0 + (r + 0.5) * cell
        xs = []
        for ring in rings:
            for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]):
                if (ya > yc) != (yb > yc):
                    xs.append(xa + (yc - ya) * (xb - xa) / (yb - ya))
        xs.sort()
        for a, b in zip(xs[0::2], xs[1::2]):
            c0, c1 = max(0, math.ceil((a - x0) / cell - 0.5)), min(nx - 1, math.floor((b - x0) / cell - 0.5))
            if c1 >= c0:
                mark(r, c0, c1)


def load_subway_map():
    """Parcels (with their areas) and centreline lines near the subways (fetch_open_data.py subway)."""
    d = json.load(gzip.open("sources/opendata/parcels-near-subway.geojson.gz", "rt", encoding="utf-8"))
    parcels = []
    for f in d["features"]:
        for poly in f["geometry"]["coordinates"]:
            rings = [[to_m(*q) for q in ring] for ring in poly]
            xs = [x for x, _ in rings[0]]
            ys = [y for _, y in rings[0]]
            area = xy_area(rings[0]) - sum(xy_area(r) for r in rings[1:])
            parcels.append((min(xs), min(ys), max(xs), max(ys), rings, area))
    d = json.load(gzip.open("sources/opendata/centreline-near-subway.geojson.gz", "rt", encoding="utf-8"))
    lines = [[to_m(*q) for q in l] for f in d["features"] if f["properties"]["FEATURE_CODE_DESC"] not in SKIP_TYPES
             for l in f["geometry"]["coordinates"]]
    return parcels, lines


def subway_tracks(E, member, yard_rings):
    """Each Line 1 and 2 track way, in pieces: (line or None, kind, points); kind is open (outside tunnels and yards,
    not a bridge), bridge, tunnel or yard."""
    out = []
    for e in E:
        t = e.get("tags", {})
        if not (e["type"] == "way" and t.get("railway") == "subway"):
            continue
        keys = (member.get(e["id"]) or {None}) - {None} or {None}
        xy = [to_m(p["lon"], p["lat"]) for p in e["geometry"]]
        for key in keys:
            if t.get("tunnel") in ("yes", "building_passage"):
                out.append((key, "tunnel", xy))
                continue
            cur, cur_yard = [xy[0]], None
            for a, b in zip(xy, xy[1:]):
                y = any(inside((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, r) for r in yard_rings)
                if cur_yard is not None and y != cur_yard:
                    out.append((key, "yard" if cur_yard else ("bridge" if t.get("bridge") else "open"), cur))
                    cur = [a]
                cur.append(b)
                cur_yard = y
            out.append((key, "yard" if cur_yard else ("bridge" if t.get("bridge") else "open"), cur))
    return out


def open_land(tracks, parcels, lines, yard_rings):
    """The land of the track outside tunnels and yards, measured on the parcel map, for each line.

    Each section of open track is gridded in SUB_CELL cells. A parcel the track runs through is the subway's own when
    most of it lies near the track (OWN_RULE); it counts whole. Unparcelled land (a road median, the edge of a ravine)
    goes, cell by cell, to its nearest line through unparcelled land, as for the roads: the open track, or a street,
    railway, river, the subway's tunnels and bridges; the subway keeps the cells that go to its open track. Track
    through someone else's parcel (a park, station grounds) gets a strip as wide as the subway's own parcels are."""
    pidx = grid_index(parcels, lambda p: p[:4])
    lidx = grid_index(lines, lambda l: (min(x for x, _ in l), min(y for _, y in l), max(x for x, _ in l), max(y for _, y in l)))
    pieces = [(k, xy) for k, kind, xy in tracks if kind == "open" and k]
    # sections: open and bridge pieces within SECTION_GAP of each other
    groups = []
    for p in [(k, xy) for k, kind, xy in tracks if kind in ("open", "bridge") and k]:
        hit = [g for g in groups if any(math.hypot(x - u, y - v) < SECTION_GAP
                                        for _, q in g for u, v in q[::2] + q[-1:] for x, y in p[1][::2] + p[1][-1:])]
        groups = [g for g in groups if g not in hit] + [[p] + [q for g in hit for q in g]]
    C = SUB_CELL
    done = set()  # global cells already tallied (sections' boxes can overlap)
    gap = collections.Counter()  # (line, "near" | "central" | "hi") -> m²
    near_cells = collections.Counter()  # (parcel, distance) -> cells within that distance of open track
    yard_cells = collections.Counter()  # parcel -> cells inside a yard outline
    holds = collections.defaultdict(set)  # parcel -> lines whose open track runs through it
    dists = sorted({r[0] for r in OWN_RULE.values()})
    for g in groups:
        xs = [x for _, q in g for x, _ in q]
        ys = [y for _, q in g for _, y in q]
        gx0, gy0 = math.floor((min(xs) - SUB_PAD) / C), math.floor((min(ys) - SUB_PAD) / C)
        x0, y0 = gx0 * C, gy0 * C
        nx, ny = int((max(xs) + SUB_PAD - x0) / C) + 1, int((max(ys) + SUB_PAD - y0) / C) + 1
        N = nx * ny
        pid = [-1] * N
        for i in query(pidx, x0, y0, x0 + nx * C, y0 + ny * C):
            def mark(r, c0, c1, i=i):
                pid[r * nx + c0:r * nx + c1 + 1] = [i] * (c1 - c0 + 1)
            scan_fill(parcels[i][4], x0, y0, nx, ny, C, mark)
        yard = bytearray(N)
        for ring in yard_rings:
            def mark(r, c0, c1):
                yard[r * nx + c0:r * nx + c1 + 1] = b"\1" * (c1 - c0 + 1)
            if any(x0 <= x <= x0 + nx * C and y0 <= y <= y0 + ny * C for x, y in ring):
                scan_fill([ring], x0, y0, nx, ny, C, mark)
        # seeds: open track (its line), everything else (0)
        seeds = [({"l1": 1, "l2": 2}.get(k, 0) if kind == "open" else 0, xy) for k, kind, xy in tracks]
        seeds += [(0, lines[i]) for i in query(lidx, x0, y0, x0 + nx * C, y0 + ny * C)]
        best, seed, q = [1e18] * N, [None] * N, deque()
        tbest, tseed, tq = [1e18] * N, [None] * N, deque()
        for lab, pts in seeds:
            for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
                k = max(1, int(math.hypot(xb - xa, yb - ya) / (C / 2)))
                for j in range(k + 1):
                    x, y = xa + (xb - xa) * j / k, ya + (yb - ya) * j / k
                    c, r = int((x - x0) / C), int((y - y0) / C)
                    if not (0 <= c < nx and 0 <= r < ny):
                        continue
                    cell = r * nx + c
                    d = math.hypot(x0 + (c + 0.5) * C - x, y0 + (r + 0.5) * C - y)
                    if d < best[cell]:
                        if seed[cell] is None:
                            q.append(cell)
                        best[cell], seed[cell] = d, (x, y, lab)
                    if lab:
                        if pid[cell] >= 0:
                            holds[pid[cell]].add(("l1", "l2")[lab - 1])
                        if d < tbest[cell]:
                            if tseed[cell] is None:
                                tq.append(cell)
                            tbest[cell], tseed[cell] = d, (x, y, lab)
        nb = (-1, 1, -nx, nx, -nx - 1, -nx + 1, nx - 1, nx + 1)

        def spread(q, best, seed, through_parcels, dmax):
            while q:
                cell = q.popleft()
                sx, sy, sl = seed[cell]
                r, c = divmod(cell, nx)
                for o in nb:
                    m = cell + o
                    if m < 0 or m >= N or (not through_parcels and pid[m] >= 0):
                        continue
                    mr, mc = divmod(m, nx)
                    if abs(mr - r) > 1 or abs(mc - c) > 1:
                        continue
                    d = math.hypot(x0 + (mc + 0.5) * C - sx, y0 + (mr + 0.5) * C - sy)
                    if d < best[m] - 1e-9 and d <= dmax:
                        best[m], seed[m] = d, (sx, sy, sl)
                        q.append(m)
        spread(q, best, seed, False, max(D_LIST))
        spread(tq, tbest, tseed, True, max(dists))
        for cell in range(N):
            r, c = divmod(cell, nx)
            key = (gx0 + c, gy0 + r)
            if key in done:
                continue
            p = pid[cell]
            if p >= 0:
                if yard[cell]:
                    yard_cells[p] += 1
                for dd in dists:
                    if tbest[cell] <= dd and not yard[cell]:
                        near_cells[(p, dd)] += 1
                done.add(key)
            elif not yard[cell] and seed[cell] is not None and seed[cell][2]:
                k = ("l1", "l2")[seed[cell][2] - 1]
                if best[cell] <= MEDIAN_HALF:
                    gap[(k, "lo")] += C * C
                if best[cell] <= D_CENTRAL:
                    gap[(k, "central")] += C * C
                if best[cell] <= max(D_LIST):
                    gap[(k, "hi")] += C * C
                done.add(key)
    # each parcel holding open track: the subway's own, by each rule?
    own = {b: {} for b in OWN_RULE}
    for p, ks in holds.items():
        area = parcels[p][5] - yard_cells[p] * C * C
        for b, (dd, share) in OWN_RULE.items():
            if area > 0 and near_cells[(p, dd)] * C * C >= share * area:
                own[b][p] = (min(ks), area)
    # the open track's route-km in the subway's parcels, in others' parcels and in the gaps (each track mapped apart)
    def parcel_at(x, y):
        for i in query(pidx, x, y, x, y):
            px0, py0, px1, py1, rings, _ = parcels[i]
            if px0 <= x <= px1 and py0 <= y <= py1 and sum(inside(x, y, r) for r in rings) % 2:
                return i
        return None
    km = {b: collections.Counter() for b in OWN_RULE}
    in_parcel = collections.Counter()  # (line, parcel) -> route-m
    for k, xy in pieces:
        for a, b2 in zip(xy, xy[1:]):
            L = math.hypot(b2[0] - a[0], b2[1] - a[1]) / 2
            p = parcel_at((a[0] + b2[0]) / 2, (a[1] + b2[1]) / 2)
            for b in OWN_RULE:
                km[b][(k, "gap" if p is None else "own" if p in own[b] else "other")] += L / 1000
            if p is not None:
                in_parcel[p] += L
    # the subway's own strips: how wide they are (area ÷ route length), the length-weighted quartiles
    ws = sorted((area / in_parcel[p], in_parcel[p]) for p, (_, area) in own["central"].items() if in_parcel[p] >= 20)
    tot, acc, q = sum(l for _, l in ws), 0.0, {}
    for w, l in ws:
        acc += l
        for f in (0.25, 0.5, 0.75):
            if f not in q and acc >= f * tot:
                q[f] = w
    width = {"central": q[0.5], "lo": q[0.25], "hi": q[0.75]}
    out = {}
    for k in ("l1", "l2"):
        o = {"own_parcels_ha": {b: sum(a for kk, a in own[b].values() if kk == k) / 1e4 for b in OWN_RULE},
             "own_parcel_route_km": {b: km[b][(k, "own")] for b in OWN_RULE},
             "other_parcel_route_km": {b: km[b][(k, "other")] for b in OWN_RULE},
             "median_route_km": km["central"][(k, "gap")],
             "median_ha": {"central": gap[(k, "central")] / 1e4, "lo": gap[(k, "lo")] / 1e4, "hi": gap[(k, "hi")] / 1e4}}
        o["other_parcel_ha"] = {b: o["other_parcel_route_km"][b] * width[b] / 10 for b in OWN_RULE}
        out[k] = o
    return out, width


def subways():
    E = json.load(open("sources/opendata/osm-ttc-subway.json", encoding="utf-8"))["elements"]
    member = collections.defaultdict(set)
    for r in E:
        if r["type"] == "relation" and r.get("tags", {}).get("route") == "subway":
            for m in r.get("members", []):
                if m["type"] == "way":
                    member[m["ref"]].add({"1": "l1", "2": "l2"}.get(r["tags"].get("ref")))
    out = {k: {"yards": {}, "terminals": {}} for k in ("l1", "l2")}
    yard_rings = []
    for e in E:
        t = e.get("tags", {})
        if e["type"] == "way" and t.get("landuse") == "railway" and t.get("name") in YARDS:
            out[YARDS[t["name"]]]["yards"][t["name"]] = ring_area(e["geometry"]) / 1e4
            yard_rings.append([to_m(p["lon"], p["lat"]) for p in e["geometry"]])
    tracks = subway_tracks(E, member, yard_rings)
    for k, v in out.items():
        # OSM maps each track of a double-track line separately: route length = track length / 2
        for kind, name in (("open", "surface"), ("bridge", "bridge"), ("tunnel", "tunnel")):
            v[f"{name}_route_km"] = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for kk, kd, xy in tracks
                                        if kk == k and kd == kind for a, b in zip(xy, xy[1:])) / 2000
        v["open_route_km"] = v["surface_route_km"] + v["bridge_route_km"]  # all track outside tunnels and yards
    parcels, lines = load_subway_map()
    measured, width = open_land(tracks, parcels, lines, yard_rings)
    for k, v in out.items():
        v.update(measured[k])
        v["bridge_ha"] = {b: v["bridge_route_km"] * w / 10 for b, w in zip(("central", "lo", "hi"), BRIDGE_WIDTH)}
        lo_hi = {"central": 1.0, "lo": 1 / (1 + MAP_ERROR), "hi": 1 + MAP_ERROR}
        v["surface_ha"] = {b: (v["own_parcels_ha"][b] + v["median_ha"][b]) * lo_hi[b] + v["other_parcel_ha"][b]
                           + v["bridge_ha"][b] for b in ("central", "lo", "hi")}
    # Line 1 and 2 stations, then the TTC bus terminals next to them
    stations = []
    for e in E:
        t = e.get("tags", {})
        if e["type"] == "node" and t.get("railway") == "station" and t.get("station") == "subway":
            stations.append((t.get("name", "?"), to_m(e["lon"], e["lat"])))
    track_pts = {k: [p for kk, _, xy in tracks if kk == k for p in xy] for k in out}

    def line_of(pt):
        d = {k: min(math.hypot(pt[0] - x, pt[1] - y) for x, y in v) for k, v in track_pts.items()}
        k = min(d, key=d.get)
        return k if d[k] < 150 else None
    st_line = [(n, p, line_of(p)) for n, p in stations]
    pidx = grid_index(parcels, lambda p: p[:4])

    def parcel_area(x, y):  # m² of the parcel at (x, y), or None in a street
        for i in query(pidx, x, y, x, y):
            px0, py0, px1, py1, rings, area = parcels[i]
            if px0 <= x <= px1 and py0 <= y <= py1 and sum(inside(x, y, r) for r in rings) % 2:
                return area
        return None
    points = {k: {} for k in out}  # station -> its parcel's area (m²), where OSM maps its terminal only as a point
    shares = []  # a mapped terminal's area ÷ its parcel's
    for e in E:
        t = e.get("tags", {})
        if e["type"] not in ("way", "node") or t.get("amenity") != "bus_station":
            continue
        if t.get("operator") and not any(s in t["operator"] for s in TTC_NAMES):
            continue
        if e["type"] == "way":
            xy = [to_m(p["lon"], p["lat"]) for p in e["geometry"]]
            cx, cy = sum(x for x, _ in xy) / len(xy), sum(y for _, y in xy) / len(xy)
        else:
            cx, cy = to_m(e["lon"], e["lat"])
        near = [(math.hypot(cx - p[0], cy - p[1]), n, k) for n, p, k in st_line if k]
        if near and min(near)[0] < TERMINAL_REACH:
            _, n, k = min(near)
            if n in NOT_TERMINALS:
                continue
            pa = parcel_area(cx, cy)
            if e["type"] == "way":
                a = ring_area(e["geometry"])
                out[k]["terminals"][n] = out[k]["terminals"].get(n, 0) + a / 1e4
                if pa:
                    shares.append(a / pa)
            else:
                points[k][n] = pa
    shares.sort()
    share = {"central": shares[len(shares) // 2], "lo": shares[len(shares) // 4], "hi": shares[3 * len(shares) // 4]}
    mapped = sorted(a for v in out.values() for a in v["terminals"].values())
    median_terminal = mapped[len(mapped) // 2]
    for k, v in out.items():
        pts = {n: a for n, a in points[k].items() if n not in v["terminals"]}
        v["terminal_points"] = sorted(pts)
        # a point terminal: its station parcel times the share that mapped terminals take of theirs (in a street:
        # the median mapped terminal)
        v["terminals_imputed_ha"] = {b: sum(a * share[b] / 1e4 if a else median_terminal for a in pts.values())
                                     for b in ("central", "lo", "hi")}
    for k, v in out.items():
        v["yards_ha"] = sum(v["yards"].values())
        v["terminals_ha"] = sum(v["terminals"].values())
        v["stations"] = sorted(n for n, _, kk in st_line if kk == k)
        # the yards' OSM outlines agree with the parcel map within about 5% (MAP_ERROR, as for the roads)
        yd = {"central": v["yards_ha"], "lo": v["yards_ha"] / (1 + MAP_ERROR), "hi": v["yards_ha"] * (1 + MAP_ERROR)}
        v["total_ha"] = {b: yd[b] + v["surface_ha"][b] + v["terminals_ha"] + v["terminals_imputed_ha"][b]
                         for b in ("central", "lo", "hi")}
    return out, {"strip_width_m": width, "terminal_share": share, "terminal_shares": shares}


def main():
    r = roads()
    s, info = subways()
    for lab, v in r.items():
        print(f"{lab}: {v['central']:.0f} ha ({v['lo']:.0f}–{v['hi']:.0f})")
    for lab, v in s.items():
        t, c = v["total_ha"], "central"
        print(f"{lab}: {t[c]:.1f} ha ({t['lo']:.1f}–{t['hi']:.1f}); yards {v['yards_ha']:.1f}; open track "
              f"{v['surface_ha'][c]:.1f} ({v['surface_ha']['lo']:.1f}–{v['surface_ha']['hi']:.1f}): own parcels "
              f"{v['own_parcels_ha'][c]:.2f} over {v['own_parcel_route_km'][c]:.2f} km, medians {v['median_ha'][c]:.2f} over "
              f"{v['median_route_km']:.2f} km, others' parcels {v['other_parcel_ha'][c]:.2f} over "
              f"{v['other_parcel_route_km'][c]:.2f} km, bridges {v['bridge_ha'][c]:.2f} over {v['bridge_route_km']:.2f} km; "
              f"terminals {v['terminals_ha']:.1f} + points {v['terminals_imputed_ha'][c]:.2f} {v['terminal_points']}")
    print("own strips' width (m):", {b: round(w, 1) for b, w in info["strip_width_m"].items()},
          "terminal share of its parcel:", {b: round(w, 2) for b, w in info["terminal_share"].items()})
    write_output("land", {"roads": r, "subways": s, "d_central": D_CENTRAL, "d_list": list(D_LIST), "cell_m": CELL,
                          "map_error": MAP_ERROR, "subway_cell_m": SUB_CELL, "own_rule": OWN_RULE,
                          "median_half_m": MEDIAN_HALF, "bridge_width_m": list(BRIDGE_WIDTH), **info},
                 doc=__doc__, reads=["sources/opendata/"])


if __name__ == "__main__":
    main()
