"""Geometry for the report's map of the four corridors (report/graphics/corridor-map.typ), in km on the map.

Reads the clipped open-data extracts in sources/opendata/ (made by fetch_open_data.py):
  - the corridors: the expressway centrelines of the 401 (Hwy 427 - Kennedy Rd), the Gardiner and the DVP from the
    City of Toronto's Toronto Centreline, picked as in land.py (common.corridor_of), the Gardiner and the DVP as
    one road (gdvp); and the tracks of Lines 1 and 2
    from OpenStreetMap (the ways of the TTC's Line 1 and Line 2 route relations);
  - the backdrop, from OpenStreetMap: Lake Ontario's shore and islands, the other motorways and the City of Toronto's
    boundary;
  - population density (an optional layer): each of the City's 158 neighbourhoods' 2021 Census population, on a
    DENSITY_CELL km grid inside the city, spread over the neighbourhood's lived-on land only: cells on land where no
    one lives (OpenStreetMap's airports, parks, woods, industrial and rail land, ...; osm-uninhabited.json.gz), in
    the lake, or on its islands outside their homes (OSM's residential land) get none (dasymetric mapping). Then smoothed (Gaussian, DENSITY_SIGMA km) so that it reads as a surface rather than as
    neighbourhood outlines.
Lines are simplified (Douglas-Peucker, SIMPLIFY m) to keep the drawing light. The map's frame is the corridors'
extent plus a margin.
"""
import csv
import gzip
import json
import math

from common import ROOT, corridor_of, write_output

SRC = ROOT / "sources" / "opendata"
SIMPLIFY = 30.0  # m
MARGIN = 1.8  # km around the corridors
LAT0 = 43.70  # the projection's reference latitude
KX = 111.320 * math.cos(math.radians(LAT0))  # km per degree of longitude
KY = 110.574  # km per degree of latitude
DENSITY_CELL = 0.15  # km
DENSITY_SIGMA = 0.35  # km


def project(lon, lat):
    return ((lon + 79.5) * KX, (lat - LAT0) * KY)


def simplify(pts, tol=SIMPLIFY / 1000):
    """Douglas-Peucker, in km."""
    if len(pts) < 3:
        return pts
    (x1, y1), (x2, y2) = pts[0], pts[-1]
    dx, dy = x2 - x1, y2 - y1
    L = math.hypot(dx, dy)
    best, bi = -1.0, 0
    for i in range(1, len(pts) - 1):
        x, y = pts[i]
        d = abs(dy * (x - x1) - dx * (y - y1)) / L if L > 0 else math.hypot(x - x1, y - y1)
        if d > best:
            best, bi = d, i
    if best <= tol:
        return [pts[0], pts[-1]]
    return simplify(pts[: bi + 1], tol)[:-1] + simplify(pts[bi:], tol)


def stitch(segs):
    """Join line pieces that share end points into as few chains as possible (pieces may be reversed)."""
    chains = [list(s) for s in segs if len(s) >= 2]
    merged = True
    while merged:
        merged = False
        for i in range(len(chains)):
            for j in range(len(chains)):
                if i == j:
                    continue
                a, b = chains[i], chains[j]
                if a[-1] == b[0]:
                    chains[i] = a + b[1:]
                elif a[-1] == b[-1]:
                    chains[i] = a + b[-2::-1]
                elif a[0] == b[-1]:
                    chains[i] = b + a[1:]
                elif a[0] == b[0]:
                    chains[i] = b[::-1] + a[1:]
                else:
                    continue
                del chains[j]
                merged = True
                break
            if merged:
                break
    return chains


def pieces(geom):
    """A clipped OpenStreetMap way (null = a point outside the query's box) as its unbroken pieces."""
    out, cur = [], []
    for p in geom:
        if p is None:
            if len(cur) >= 2:
                out.append(cur)
            cur = []
        else:
            cur.append(tuple(p))
    if len(cur) >= 2:
        out.append(cur)
    return out


def ring_area(r):
    return abs(sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(r, r[1:] + r[:1]))) / 2


def point_in(x, y, ring):
    c = False
    for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]):
        if (ya > y) != (yb > y) and x < (xb - xa) * (y - ya) / (yb - ya) + xa:
            c = not c
    return c


def area_cells(feats, x0, y0, nx, ny, h):
    """The grid cells (j, i) whose centre lies in one of the areas feats (osm-uninhabited.json.gz). Each feature's rings
    are filled together, even-odd, row by row."""
    cells = set()
    for f in feats:
        rings = [[(x - x0, y - y0) for x, y in (project(*q) for q in r)] for r in f["rings"]]
        edges = [(a, b) for r in rings for a, b in zip(r, r[1:]) if a[1] != b[1]]
        ys = [y for r in rings for _, y in r]
        for j in range(max(0, math.floor((h - max(ys)) / DENSITY_CELL)), min(ny, math.ceil((h - min(ys)) / DENSITY_CELL))):
            y = h - (j + 0.5) * DENSITY_CELL
            xs = sorted(xa + (xb - xa) * (y - ya) / (yb - ya) for (xa, ya), (xb, yb) in edges if (ya > y) != (yb > y))
            for xa, xb in zip(xs[::2], xs[1::2]):
                for i in range(max(0, math.ceil(xa / DENSITY_CELL - 0.5)), min(nx, math.floor(xb / DENSITY_CELL - 0.5) + 1)):
                    cells.add((j, i))
    return cells


def density_grid(x0, y0, w, h, lake, islands):
    """People per km² on a grid over the map's frame (rows from the top); -1 away from the city. Each neighbourhood's
    people are spread over its cells that are lived on (dasymetric mapping); the others get none. Not lived on: OSM's
    uninhabited land (osm-uninhabited.json.gz), the lake (lake, less its islands; in unshifted km), as some lakeshore
    neighbourhoods take it in (St Lawrence-East Bayfront-The Islands takes in the whole Inner Harbour), and the lake's
    islands except their residential land (the Ward's and Algonquin Island homes): the Toronto Islands are otherwise
    park and airport, and OSM's outline of the park leaves gaps."""
    pop = {int(r["neighbourhood_number"]): int(r["population_2021"])
           for r in csv.DictReader(open(SRC / "neighbourhood-population-2021.csv", encoding="utf-8"))}
    nb = json.load(gzip.open(SRC / "neighbourhoods-158.geojson.gz", "rt", encoding="utf-8"))["features"]
    hoods = []
    for f in nb:
        g = f["geometry"]
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        polys = [[[(x - x0, y - y0) for x, y in (project(*q) for q in ring)] for ring in poly] for poly in polys]
        area = sum(ring_area(p[0]) - sum(ring_area(hole) for hole in p[1:]) for p in polys)
        xs = [x for p in polys for x, _ in p[0]]
        ys = [y for p in polys for _, y in p[0]]
        hoods.append((pop[int(f["properties"]["AREA_SHORT_CODE"])] / area, polys, (min(xs), max(xs), min(ys), max(ys))))
    nx, ny = math.ceil(w / DENSITY_CELL), math.ceil(h / DENSITY_CELL)
    hood = [[None] * nx for _ in range(ny)]  # each cell's neighbourhood (its index in hoods)
    for j in range(ny):
        y = h - (j + 0.5) * DENSITY_CELL
        for i in range(nx):
            x = (i + 0.5) * DENSITY_CELL
            for n, (dens, polys, (a, b, c, d)) in enumerate(hoods):
                if a <= x <= b and c <= y <= d and any(
                        point_in(x, y, p[0]) and not any(point_in(x, y, hole) for hole in p[1:]) for p in polys):
                    hood[j][i] = n
                    break
    # A neighbourhood's density over its lived-on land: its density over its whole area, scaled up by the share of its
    # cells (on this grid) that are lived on. A neighbourhood with no lived-on cell keeps its whole-area density.
    osm = json.load(gzip.open(SRC / "osm-uninhabited.json.gz", "rt", encoding="utf-8"))
    empty = area_cells(osm["features"], x0, y0, nx, ny, h)
    homes = area_cells(osm["island_homes"], x0, y0, nx, ny, h)
    water, offshore = set(), set()
    for j in range(ny):
        for i in range(nx):
            x, y = x0 + (i + 0.5) * DENSITY_CELL, y0 + h - (j + 0.5) * DENSITY_CELL
            if hood[j][i] is not None and point_in(x, y, lake):
                if not any(point_in(x, y, r) for r in islands):
                    water.add((j, i))
                elif (j, i) not in homes:
                    offshore.add((j, i))  # on an island, but not in its homes
    empty |= water | offshore
    cells, lived = [0] * len(hoods), [0] * len(hoods)
    for j in range(ny):
        for i in range(nx):
            if hood[j][i] is not None:
                cells[hood[j][i]] += 1
                lived[hood[j][i]] += (j, i) not in empty
    scale = [c / l if l else 1.0 for c, l in zip(cells, lived)]
    raw = [[None if n is None else 0.0 if (j, i) in empty and lived[n] else hoods[n][0] * scale[n]
            for i, n in enumerate(row)] for j, row in enumerate(hood)]
    # Smooth inside the city only (normalized by how much of the kernel falls inside it), so the edges stay true.
    r = math.ceil(3 * DENSITY_SIGMA / DENSITY_CELL)
    k = [math.exp(-0.5 * (t * DENSITY_CELL / DENSITY_SIGMA) ** 2) for t in range(-r, r + 1)]
    def blur(grid):  # separable: rows, then columns
        rows = [[sum(k[t + r] * row[i + t] for t in range(-r, r + 1) if 0 <= i + t < nx) for i in range(nx)] for row in grid]
        return [[sum(k[t + r] * rows[j + t][i] for t in range(-r, r + 1) if 0 <= j + t < ny) for i in range(nx)]
                for j in range(ny)]
    val = blur([[v or 0.0 for v in row] for row in raw])
    wt = blur([[1.0 if v is not None else 0.0 for v in row] for row in raw])
    # Cells just outside the city take the smoothed value of the city next to them, so that the map can cut the surface
    # cleanly at the city's boundary (corridor-map.typ masks everything outside it); -1 further out.
    out = [[round(val[j][i] / wt[j][i]) if wt[j][i] > 0.05 else -1 for i in range(nx)] for j in range(ny)]
    # The islands' uninhabited land stays empty: the smoothing would carry the mainland's density across the water. So
    # does the water next to it, which the map's smooth scaling would otherwise blend into the islands' edges.
    for j, i in offshore | {(j + dj, i + di) for j, i in offshore for dj in (-1, 0, 1) for di in (-1, 0, 1)} & water:
        out[j][i] = 0
    dens = sorted(h_[0] for h_ in hoods)
    on_land = sum(cells) - len(water)
    return {"cell_km": DENSITY_CELL, "sigma_km": DENSITY_SIGMA, "nx": nx, "ny": ny,
            "people": sum(pop.values()), "neighbourhoods": len(hoods),
            "uninhabited": {"osm_areas": len(osm["features"]), "share_of_city_land": round((on_land - sum(lived)) / on_land, 3)},
            "neighbourhood_density": {"min": round(dens[0]), "median": round(dens[len(dens) // 2]), "max": round(dens[-1])},
            "values": [v for row in out for v in row]}


def rnd(line):
    return [[round(x, 3), round(y, 3)] for x, y in line]


def main():
    # ---- corridors
    tcl = json.load(gzip.open(SRC / "centreline-near-expressways.geojson.gz", "rt", encoding="utf-8"))
    corr = {"h401": [], "gdvp": []}  # the Gardiner and the DVP are one corridor, as in the model
    for f in tcl["features"]:
        p = f["properties"]
        if p["FEATURE_CODE_DESC"] != "Expressway":
            continue
        parts = f["geometry"]["coordinates"]
        lon = sum(q[0] for l in parts for q in l) / sum(len(l) for l in parts)
        k = corridor_of(p["LINEAR_NAME_FULL"], lon)
        if k:
            corr["gdvp" if k in ("gardiner", "dvp") else k] += [[project(*q) for q in l] for l in parts]
    osm = json.load(open(SRC / "osm-ttc-subway.json", encoding="utf-8"))["elements"]
    line_of = {}
    for r in osm:
        t = r.get("tags", {})
        if r["type"] == "relation" and t.get("route") == "subway" and t.get("ref") in ("1", "2"):
            for m in r.get("members", []):
                if m["type"] == "way":
                    line_of[m["ref"]] = "l" + t["ref"]
    corr.update({"l1": [], "l2": []})
    for e in osm:
        t = e.get("tags", {})
        if e["type"] == "way" and t.get("railway") == "subway" and e["id"] in line_of and t.get("service") is None:
            corr[line_of[e["id"]]].append([project(q["lon"], q["lat"]) for q in e["geometry"]])
    corr = {k: [simplify(c) for c in stitch(v)] for k, v in corr.items()}

    # Stations named on the map: the ends of the lines, Union and the two interchanges.
    want = ("Vaughan Metropolitan Centre", "Finch", "Union", "Kipling", "Kennedy", "Bloor-Yonge", "St. George")
    stations = {}
    for e in osm:
        t = e.get("tags", {})
        if e["type"] == "node" and t.get("railway") == "station" and t.get("station") == "subway" and t.get("name") in want:
            stations.setdefault(t["name"], project(e["lon"], e["lat"]))

    # ---- frame: the corridors and a margin
    xs = [x for v in corr.values() for c in v for x, _ in c]
    ys = [y for v in corr.values() for c in v for _, y in c]
    x0, x1, y0, y1 = min(xs) - MARGIN, max(xs) + MARGIN, min(ys) - MARGIN, max(ys) + MARGIN

    def shift(line):
        return [(x - x0, y - y0) for x, y in line]

    def near(line, pad=3.0):
        return any(x0 - pad <= x <= x1 + pad and y0 - pad <= y <= y1 + pad for x, y in line)

    # ---- backdrop
    bk = json.load(open(SRC / "osm-map-backdrop.json", encoding="utf-8"))["elements"]
    lake = next(e for e in bk if e["tags"].get("name") == "Lake Ontario")
    outer = stitch([[project(*q) for q in s] for m in lake["members"] if m["role"] == "outer" for s in pieces(m["geometry"])])
    shore = max(outer, key=len)  # the north shore, from one edge of the query's box to the other
    # Close it into the lake through points far to the south (the lake lies south of this shore).
    far = min(y for _, y in shore) - 40
    lake_poly = simplify(shore) + [(shore[-1][0], far), (shore[0][0], far)]
    islands = [simplify(r) for r in stitch([[project(*q) for q in s] for m in lake["members"] if m["role"] == "inner"
                                              for s in pieces(m["geometry"])]) if r[0] == r[-1] and near(r, 0)]
    motorways = [simplify([project(*q) for q in e["geometry"]]) for e in bk
                 if e["tags"].get("highway") == "motorway" and near([project(*q) for q in e["geometry"]])]
    motorways = [simplify(c) for c in stitch(motorways)]
    city = next(e for e in bk if e["tags"].get("boundary") == "administrative")
    # The city's boundary runs out into the lake; only its parts on land are drawn.
    def in_lake(x, y):
        def inside(ring):
            c = False
            for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]):
                if (ya > y) != (yb > y) and x < (xb - xa) * (y - ya) / (yb - ya) + xa:
                    c = not c
            return c
        return inside(lake_poly) and not any(inside(r) for r in islands)
    boundary = []
    for c in stitch([[project(*q) for q in m["geometry"] if q] for m in city["members"]]):
        run = []
        for q in c:
            if in_lake(*q):
                if len(run) >= 2:
                    boundary.append(simplify(run))
                run = []
            else:
                run.append(q)
        if len(run) >= 2:
            boundary.append(simplify(run))

    write_output("map", {
        "frame_km": {"w": round(x1 - x0, 3), "h": round(y1 - y0, 3)},
        "projection": {"lat0": LAT0, "km_per_deg_lon": KX, "km_per_deg_lat": KY},
        "simplify_m": SIMPLIFY,
        "corridors": {k: [rnd(shift(c)) for c in v] for k, v in corr.items()},
        "stations": {k: rnd(shift([p]))[0] for k, p in stations.items()},
        "lake": rnd(shift(lake_poly)),
        "islands": [rnd(shift(r)) for r in islands],
        "motorways": [rnd(shift(c)) for c in motorways],
        "boundary": [rnd(shift(c)) for c in boundary],
        # the city's whole outline (closed rings, lake side included): the density layer's mask
        "city": [rnd(shift(simplify(c))) for c in stitch([[project(*q) for q in m["geometry"] if q] for m in city["members"]])
                 if c[0] == c[-1]],
        "density": density_grid(x0, y0, x1 - x0, y1 - y0, lake_poly, islands),
    }, doc=__doc__, reads=["sources/opendata"])
    print("frame %.1f x %.1f km; %d motorway lines, %d islands, %d shore points" % (
        x1 - x0, y1 - y0, len(motorways), len(islands), len(lake_poly)))
    for k, v in corr.items():
        print(" ", k, len(v), "lines,", sum(len(c) for c in v), "points")


if __name__ == "__main__":
    main()
