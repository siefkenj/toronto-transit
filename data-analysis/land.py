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
SURFACE_WIDTH = (15.0, 10.0, 25.0)  # m, a double-track open section with its fences and slopes (ASSUMPTION: central, range)
YARDS = {"Wilson Yard": "l1", "Davisville Yard": "l1", "TTC Greenwood Yard": "l2", "Keele Yard": "l2"}
TTC_NAMES = ("TTC", "Toronto Transit Commission")
TERMINAL_REACH = 250.0  # m: a bus terminal this close to a Line 1 or 2 station serves it


def ring_area(ring):
    xy = [to_m(p["lon"], p["lat"]) for p in ring]
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(xy, xy[1:] + xy[:1]))) / 2


def inside(x, y, ring):
    c = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def subways():
    E = json.load(open("sources/opendata/osm-ttc-subway.json", encoding="utf-8"))["elements"]
    member = collections.defaultdict(set)
    for r in E:
        if r["type"] == "relation" and r.get("tags", {}).get("route") == "subway":
            for m in r.get("members", []):
                if m["type"] == "way":
                    member[m["ref"]].add({"1": "l1", "2": "l2"}.get(r["tags"].get("ref")))
    out = {k: {"yards": {}, "surface_track_km": 0.0, "bridge_track_km": 0.0, "tunnel_track_km": 0.0, "terminals": {}}
           for k in ("l1", "l2")}
    yard_rings = []
    for e in E:
        t = e.get("tags", {})
        if e["type"] == "way" and t.get("landuse") == "railway" and t.get("name") in YARDS:
            out[YARDS[t["name"]]]["yards"][t["name"]] = ring_area(e["geometry"]) / 1e4
            yard_rings.append([to_m(p["lon"], p["lat"]) for p in e["geometry"]])
    for e in E:
        t = e.get("tags", {})
        if not (e["type"] == "way" and t.get("railway") == "subway" and t.get("service") is None):
            continue
        for key in member.get(e["id"], ()) or ():
            if key not in out:
                continue
            xy = [to_m(p["lon"], p["lat"]) for p in e["geometry"]]
            for a, b in zip(xy, xy[1:]):
                L = math.hypot(b[0] - a[0], b[1] - a[1]) / 1000
                mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
                if t.get("tunnel") in ("yes", "building_passage"):
                    out[key]["tunnel_track_km"] += L
                elif any(inside(mx, my, r) for r in yard_rings):
                    continue  # counted in the yard's area
                elif t.get("bridge"):
                    out[key]["bridge_track_km"] += L
                else:
                    out[key]["surface_track_km"] += L
    # Line 1 and 2 stations, then the TTC bus terminals mapped as areas next to them
    stations = []
    for e in E:
        t = e.get("tags", {})
        if e["type"] == "node" and t.get("railway") == "station" and t.get("station") == "subway":
            stations.append((t.get("name", "?"), to_m(e["lon"], e["lat"])))
    track_pts = {k: [] for k in out}
    for e in E:
        if e["type"] == "way" and e.get("tags", {}).get("railway") == "subway":
            for key in member.get(e["id"], ()) or ():
                if key in track_pts:
                    track_pts[key] += [to_m(p["lon"], p["lat"]) for p in e["geometry"]]
    def line_of(pt):
        d = {k: min(math.hypot(pt[0] - x, pt[1] - y) for x, y in v) for k, v in track_pts.items()}
        k = min(d, key=d.get)
        return k if d[k] < 150 else None
    st_line = [(n, p, line_of(p)) for n, p in stations]
    points = {k: set() for k in out}  # stations whose TTC terminal OSM maps only as a point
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
            if e["type"] == "way":
                out[k]["terminals"][n] = out[k]["terminals"].get(n, 0) + ring_area(e["geometry"]) / 1e4
            else:
                points[k].add(n)
    mapped = sorted(a for v in out.values() for a in v["terminals"].values())
    median_terminal = mapped[len(mapped) // 2]
    q3_terminal = mapped[3 * len(mapped) // 4]
    for k, v in out.items():
        v["terminal_points"] = sorted(points[k] - set(v["terminals"]))
        v["terminals_imputed_ha"] = {"central": len(v["terminal_points"]) * median_terminal, "lo": 0.0,
                                     "hi": len(v["terminal_points"]) * q3_terminal}
    for k, v in out.items():
        # OSM maps each track of a double-track line separately: route length = track length / 2
        v["surface_route_km"] = v["surface_track_km"] / 2
        v["bridge_route_km"] = v["bridge_track_km"] / 2
        v["open_route_km"] = v["surface_route_km"] + v["bridge_route_km"]  # all track outside tunnels and yards
        v["surface_ha"] = {lab: v["open_route_km"] * 1000 * w / 1e4 for lab, w in zip(("central", "lo", "hi"), SURFACE_WIDTH)}
        v["yards_ha"] = sum(v["yards"].values())
        v["terminals_ha"] = sum(v["terminals"].values())
        v["stations"] = sorted(n for n, _, kk in st_line if kk == k)
        v["total_ha"] = {b: v["yards_ha"] + v["surface_ha"][b] + v["terminals_ha"] + v["terminals_imputed_ha"][b]
                         for b in ("central", "lo", "hi")}
    return out


def main():
    r = roads()
    s = subways()
    for lab, v in r.items():
        print(f"{lab}: {v['central']:.0f} ha ({v['lo']:.0f}–{v['hi']:.0f})")
    for lab, v in s.items():
        t = v["total_ha"]
        print(f"{lab}: {t['central']:.1f} ha ({t['lo']:.1f}–{t['hi']:.1f}); yards {v['yards_ha']:.1f}, "
              f"surface {v['surface_route_km']:.1f} km + elevated {v['bridge_route_km']:.1f} km, terminals {v['terminals_ha']:.1f} + {len(v['terminal_points'])} points")
    write_output("land", {"roads": r, "subways": s, "d_central": D_CENTRAL, "d_list": list(D_LIST), "cell_m": CELL,
                          "map_error": MAP_ERROR, "surface_width_m": list(SURFACE_WIDTH)},
                 doc=__doc__, reads=["sources/opendata/"])


if __name__ == "__main__":
    main()
