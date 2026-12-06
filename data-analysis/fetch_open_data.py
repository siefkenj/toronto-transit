"""Download the City of Toronto open datasets and OpenStreetMap data used by land.py and ramps.py, and save clipped
extracts in sources/opendata/.

  python3 data-analysis/fetch_open_data.py

Not run by run_all.py: the extracts are committed, so the analysis never needs the network. The full downloads
(about 400 MB) go to .cache/open-data/, which git ignores. Sources (City of Toronto Open Data, Open Government
Licence – Toronto; OpenStreetMap, ODbL):
  - Property Boundaries: every property parcel in the city. Roads, highways and most rail lines are not parcels,
    so a highway's land is a gap between parcels.
  - Toronto Centreline (TCL) v2: every street, expressway, ramp, railway, river and hydro line as a line.
    Both are clipped twice: near the 401, the Gardiner and the DVP, and near the subways' track outside tunnels and
    the bus terminals (SUBWAY_BUFFER), for the subways' land. `python3 data-analysis/fetch_open_data.py subway`
    makes only the subway clips (from the OSM extract already in sources/opendata/).
  - Traffic Volumes – Midblock Vehicle Speed, Volume and Classification Counts: summary of every count since 1993.
  - Neighbourhoods (the 158): their outlines, which together are the city's, for the map's optional population
    density (map.py). Fetched with the map backdrop.
  - Statistics Canada's 2021 Geographic Attribute File (92-151-X; Statistics Canada Open Licence): every
    dissemination block's 2021 Census population (the 100% count) and land area, with the representative point of
    its dissemination area (DA). Kept: the populations of Ontario, the City of Toronto and the four GTA regions
    (gta_flows.py), and each of Toronto's DAs, its blocks summed, for the map's population density (map.py).
    Statistics Canada refuses scripted downloads, so the zip is fetched in a browser from GAF_URL and put in
    .cache/open-data/. `python3 data-analysis/fetch_open_data.py census` makes only these extracts.
  - Private Transportation Companies (Uber, Lyft) trip data, 2024: completed trips by pick-up and drop-off ward and
    hour, with average fare (City fees and HST included, tips excluded) and distance. Kept as weekday totals by time
    of day and trip distance (0.5 km bins).
  - TTC Subway Delay Data, 2019: every delay incident, with the gap it left between trains (copied whole).
  - Motor Vehicle Collisions involving Killed or Seriously Injured Persons (Toronto Police Service): one row per
    person in each collision; only the collisions that name the Gardiner or the DVP are kept (collisions.py).
    `python3 data-analysis/fetch_open_data.py ksi` fetches only this.
  - MTO Traffic Volumes 1988–2024 (Ontario Ministry of Transportation; Open Government Licence – Ontario): the AADT
    of every provincial highway section. Only the 400-series sections inside the City of Toronto, 2015–2019, are
    kept (collisions.py). `python3 data-analysis/fetch_open_data.py ksi` fetches this too.
  - Fire Services Basic Incident Details, 2023 onward (Toronto Fire Services): the vehicle collisions on the 401, the
    Gardiner and the DVP and the subway fire and rescue calls, 2023-2025. Major Crime Indicators (Toronto Police
    Service): counts by premises and location type, 2019 and 2024, from its ArcGIS service (policing.py).
    `python3 data-analysis/fetch_open_data.py policing` fetches only these.
  - Traffic Volumes – the raw 15-minute counts, 1990–2004: every count of a 401 ramp (flow401.py) and the Gardiner's
    2001 main-lane counts (hourly.py, trips.py), kept whole in sources/road-volumes/.
    `python3 data-analysis/fetch_open_data.py svc` fetches only these (about 470 MB).
  - OpenStreetMap (via Overpass): TTC subway track (with tunnel and bridge tags), yards, stations, bus terminals
    and commuter lots; and, for the report's map (map.py), Lake Ontario's shoreline, the motorways and the City of
    Toronto's boundary. `python3 data-analysis/fetch_open_data.py map` fetches only the map backdrop.
Extracts keep only what lies within BUFFER m of the 401, the Gardiner and the DVP (parcels and centrelines), the
counts taken on expressways and their ramps, and the subway features.
"""
import csv
import gzip
import io
import json
import math
import re
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

from common import ROOT, corridor_of, to_m

CACHE = ROOT / ".cache" / "open-data"
OUT = ROOT / "sources" / "opendata"
CKAN = "https://ckan0.cf.opendata.inter.prod-toronto.ca"
URLS = {
    "parcels.zip": CKAN + "/dataset/1acaa8b0-f235-4df6-8305-02025ccdeb07/resource/882ec6ce-3e20-409c-a5fd-c7c9018860b3"
                          "/download/property_boundaries_wgs84_geojson.zip",
    "centreline.csv": CKAN + "/dataset/1d079757-377b-4564-82df-eb5638583bfb/resource/4dec5884-a5cf-49e7-b562-f835150dc0b1"
                             "/download/centreline-version-2-4326.csv",
    "svc_summary.csv": CKAN + "/datastore/dump/b72cca3a-8190-47f7-8761-98f0b49bafc7",
    "ptc-trips-2024.zip": "https://opendata.toronto.ca/transportation.services/private-transportation-company-dev/trips/trips_2024.zip",
    "ptc-trips-readme.pdf": CKAN + "/dataset/fbac8e59-4883-4252-b73c-4a5caf19126d/resource/6c7e183b-9df4-4179-b2d0-4929afd8e8d4"
                                   "/download/trips_and_summary_readme.pdf",
    # the map's population density: the 158 neighbourhoods, whose union is the city
    "neighbourhoods-158-4326.geojson": CKAN + "/dataset/fc443770-ef0a-4025-9c2c-2cb558bfab00/resource/0719053b-28b7-48ea-b863-068823a93aaa"
                                              "/download/neighbourhoods-4326.geojson",
    "ttc-subway-delay-2019.xlsx": CKAN + "/dataset/996cfe8d-fb35-40ce-b569-698d51fc683b/resource/1df6aace-fa16-40e9-a0d3-416a912bfaf1"
                                         "/download/ttc-subway-delay-data-2019.xlsx",
    "mto-traffic-volumes.csv": "https://www.library.mto.gov.on.ca/SydneyPLUS/TechPubs/Theme.aspx?r=702797"
                               "&f=files%2fTraffic_Volumes_1988-2024.csv&m=resource",
    "tfs-incidents-2023-onward.csv": CKAN + "/datastore/dump/3f499c4a-258d-434b-9ec6-ebd5f980c1d0",
    "ksi.csv": CKAN + "/dataset/73a8e475-9683-42e1-ac06-b8690dcba062/resource/b95f5270-4eb0-40c2-917d-37fb494328a1"
                      "/download/motor-vehicle-collisions-with-ksi-data-4326.csv",
    # the City's raw 15-minute counts behind svc_summary.csv, by five-year file
    **{f"svc-raw-volume-{a}-{a + 4}.csv": CKAN + f"/dataset/7a0ac637-43da-4e42-a79c-6d8279e21d85/resource/{r}"
                                              f"/download/svc_raw_data_volume_{a}_{a + 4}.csv"
       for a, r in ((1990, "48d704d1-7b0c-4f45-9a9b-91070dbed939"), (1995, "73cb2759-23ed-45aa-bca6-6fbd87a6d3a1"),
                    (2000, "26d88d9d-f465-451c-8ce2-1dc99581db3c"))},
}
OVERPASS = "https://maps.mail.ru/osm/tools/overpass/api/interpreter"  # an Overpass mirror (ODbL data)
OSM_QUERY = """[out:json][timeout:180];
(
  way["railway"="subway"](43.58,-79.65,43.80,-79.12);
  way["landuse"="railway"](43.58,-79.65,43.80,-79.12);
  nwr["railway"="station"]["station"="subway"](43.58,-79.65,43.80,-79.12);
  nwr["amenity"="bus_station"](43.58,-79.65,43.80,-79.12);
  nwr["amenity"="parking"]["operator"~"TTC|Toronto Transit",i](43.58,-79.65,43.80,-79.12);
  relation["route"="subway"]["network"~"TTC"](43.58,-79.65,43.80,-79.12);
);
out geom;"""
# The map backdrop. Lake Ontario is one water area in OpenStreetMap (the Great Lakes are not mapped as coastline): its
# outline is kept over a wider box than the map, so that the shore runs past the map's edges and can be closed into
# the lake; its inner rings are the islands.
MAP_QUERY = """[out:json][timeout:180];
(
  way["highway"="motorway"](43.55,-79.72,43.86,-79.12);
  relation["boundary"="administrative"]["admin_level"="6"]["name"="Toronto"];
);
out geom;
relation["natural"="water"]["name"="Lake Ontario"];
out geom(43.40,-79.90,43.85,-78.95);"""
# Land where no one lives, for the density layer (map.py spreads each neighbourhood's people over the rest of it):
# airports, parks and nature reserves, golf courses, cemeteries, industrial and rail land, landfills and quarries,
# woods, wetlands, beaches and inland water. Lake Ontario is left out (no neighbourhood reaches into it).
UNINHABITED_QUERY = """[out:json][timeout:300];
(
  wr["aeroway"="aerodrome"](43.57,-79.65,43.86,-79.10);
  wr["leisure"~"^(park|nature_reserve|golf_course|marina|stadium)$"](43.57,-79.65,43.86,-79.10);
  wr["landuse"~"^(cemetery|industrial|railway|landfill|quarry|forest|military|brownfield|grass|meadow|recreation_ground|farmyard)$"](43.57,-79.65,43.86,-79.10);
  wr["natural"~"^(wood|wetland|scrub|beach|water|sand|grassland)$"]["name"!="Lake Ontario"](43.57,-79.65,43.86,-79.10);
  wr["tourism"~"^(zoo|theme_park)$"](43.57,-79.65,43.86,-79.10);
);
out geom;"""
# Homes on the lake's islands (the Ward's and Algonquin Island communities): map.py counts only these as lived on there,
# as the Toronto Islands are otherwise park and airport, and OSM's park outline leaves gaps.
ISLAND_HOMES_QUERY = """[out:json][timeout:120];
wr["landuse"="residential"](43.60,-79.41,43.635,-79.34);
out geom;"""
UNINHABITED_MIN_HA = 1.0  # smaller pieces barely touch a 150 m density cell
BUFFER = 400.0  # m around the expressway corridors
GRID = 400.0


def fetch(name, url, data=None):
    path = CACHE / name
    if not path.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        print("downloading", name)
        req = urllib.request.Request(url, data=data, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=900) as r, open(path, "wb") as f:
            while chunk := r.read(1 << 20):
                f.write(chunk)
    return path


GAF_URL = ("https://www12.statcan.gc.ca/census-recensement/2021/geo/aip-pia/attribute-attribs/files-fichiers/"
           "2021_92-151_X.zip")
# 2021 Census geographic codes: Ontario, the City of Toronto (a census subdivision) and the four regions around it
# (census divisions). Together, Toronto and the four regions are the GTA.
GTA_GEOS = {"35": ("ontario", "PRUID_PRIDU"), "3520005": ("toronto", "CSDUID_SDRIDU"), "3518": ("durham", "CDUID_DRIDU"),
            "3519": ("york", "CDUID_DRIDU"), "3521": ("peel", "CDUID_DRIDU"), "3524": ("halton", "CDUID_DRIDU")}


SUBWAY_BUFFER = 300.0  # m around Line 1 and 2 track outside tunnels, and around the TTC's bus terminals


def subway_extract():
    """Parcels and centreline lines near the subways' open track and terminals (land.py), from the OSM extract."""
    csv.field_size_limit(10 ** 9)
    E = json.load(open(OUT / "osm-ttc-subway.json", encoding="utf-8"))["elements"]
    lines = {w["ref"] for r in E if r["type"] == "relation" and r.get("tags", {}).get("route") == "subway"
             and r["tags"].get("ref") in ("1", "2") for w in r.get("members", []) if w["type"] == "way"}
    pts = []
    for e in E:
        t = e.get("tags", {})
        if e["type"] == "way" and e["id"] in lines and t.get("tunnel") not in ("yes", "building_passage"):
            pts += [to_m(p["lon"], p["lat"]) for p in e["geometry"]]
        elif t.get("amenity") == "bus_station":
            pts += [to_m(p["lon"], p["lat"]) for p in e["geometry"]] if e["type"] == "way" else [to_m(e["lon"], e["lat"])]
    G = SUBWAY_BUFFER
    near = {(int(x // G) + dx, int(y // G) + dy) for x, y in pts for dx in (-1, 0, 1) for dy in (-1, 0, 1)}

    def is_near(xy):
        return any((int(x // G), int(y // G)) in near for x, y in xy)

    with zipfile.ZipFile(fetch("parcels.zip", URLS["parcels.zip"])) as z:
        data = json.load(z.open(z.namelist()[0]))
    kept = []
    for f in data["features"]:
        g = f["geometry"]
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        if is_near([to_m(*q[:2]) for poly in polys for ring in poly for q in ring]):
            kept.append({"type": "Feature", "properties": {"F_TYPE": f["properties"]["F_TYPE"]},
                         "geometry": {"type": "MultiPolygon",
                                      "coordinates": [[[[round(x, 7), round(y, 7)] for x, y in ring] for ring in poly] for poly in polys]}})
    with gzip.open(OUT / "parcels-near-subway.geojson.gz", "wt", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": kept}, f, separators=(",", ":"))
    print("subway parcels kept:", len(kept))
    keep = ("CENTRELINE_ID", "LINEAR_NAME_FULL", "FEATURE_CODE_DESC")
    feats = []
    for r in csv.DictReader(open(fetch("centreline.csv", URLS["centreline.csv"]), encoding="utf-8")):
        g = json.loads(r["geometry"])
        parts = g["coordinates"] if g["type"] == "MultiLineString" else [g["coordinates"]]
        if is_near([to_m(*q[:2]) for l in parts for q in l]):
            feats.append({"type": "Feature", "properties": {k: r[k] for k in keep},
                          "geometry": {"type": "MultiLineString",
                                       "coordinates": [[[round(x, 7), round(y, 7)] for x, y in l] for l in parts]}})
    with gzip.open(OUT / "centreline-near-subway.geojson.gz", "wt", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": feats}, f, separators=(",", ":"))
    print("subway centreline lines kept:", len(feats))


def census_extract():
    """The 2021 Census populations from the Geographic Attribute File: the GTA's regions, and Toronto's DAs."""
    path = CACHE / "2021_92-151_X.zip"
    if not path.exists():
        raise SystemExit(f"Download {GAF_URL} in a browser and put it in {CACHE}/ (Statistics Canada refuses scripts).")
    z = zipfile.ZipFile(path)
    rows = csv.DictReader(io.TextIOWrapper(z.open("2021_92-151_X.csv"), encoding="latin-1"))
    pop = {k: 0 for k, _ in GTA_GEOS.values()}
    da = {}
    for r in rows:
        if r["PRUID_PRIDU"] != "35":
            continue
        p = int(r["DBPOP2021_IDPOP2021"] or 0)
        for code, (key, col) in GTA_GEOS.items():
            if r[col] == code:
                pop[key] += p
        if r["CSDUID_SDRIDU"] == "3520005":
            d = da.setdefault(r["DAUID_ADIDU"], [r["DARPLONG_ADLONG"], r["DARPLAT_ADLAT"], 0, 0.0])
            d[2] += p
            d[3] += float(r["DBAREA2021_IDSUP2021"] or 0)
    with open(OUT / "statcan-2021-population-gta.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["key", "geo_code", "population_2021"])
        for code, (key, _) in GTA_GEOS.items():
            w.writerow([key, code, pop[key]])
    with open(OUT / "statcan-2021-da-toronto.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["dauid", "lon", "lat", "population_2021", "land_km2"])
        for k in sorted(da):
            lon, lat, p, a = da[k]
            w.writerow([k, lon, lat, p, round(a, 4)])
    print("census:", pop, "Toronto DAs:", len(da), "people in them:", sum(d[2] for d in da.values()))


def map_backdrop():
    """OpenStreetMap shoreline, motorways and city boundary for the report's map: geometry and a few tags only."""
    OUT.mkdir(parents=True, exist_ok=True)
    body = urllib.parse.urlencode({"data": MAP_QUERY}).encode()
    osm = json.load(open(fetch("osm-map-backdrop.json", OVERPASS, data=body)))
    keep = ("natural", "water", "highway", "ref", "name", "boundary", "admin_level")

    def slim(e):
        out = {"type": e["type"], "id": e["id"], "tags": {k: v for k, v in e.get("tags", {}).items() if k in keep}}
        if "geometry" in e:
            out["geometry"] = [[round(p["lon"], 6), round(p["lat"], 6)] for p in e["geometry"]]
        if "members" in e:
            # a member clipped to the query's box has null for each point outside it
            out["members"] = [{"role": m.get("role", ""), "geometry": [[round(p["lon"], 6), round(p["lat"], 6)] if p else None
                                                                      for p in m.get("geometry", [])]}
                              for m in e["members"] if m["type"] == "way" and any(m.get("geometry") or [])]
        return out

    with open(OUT / "osm-map-backdrop.json", "w", encoding="utf-8") as f:
        json.dump({"elements": [slim(e) for e in osm["elements"]]}, f, separators=(",", ":"))
    print("OSM map elements:", len(osm["elements"]))

    # Population density: the City's 158 neighbourhoods (boundaries, rounded to ~1 m), whose union is the city.
    nb = json.load(open(fetch("neighbourhoods-158-4326.geojson", URLS["neighbourhoods-158-4326.geojson"]), encoding="utf-8"))
    def rnd(c):
        return [rnd(x) for x in c] if isinstance(c[0], list) else [round(c[0], 5), round(c[1], 5)]
    feats = [{"type": "Feature", "properties": {"AREA_SHORT_CODE": f["properties"]["AREA_SHORT_CODE"],
                                                "AREA_NAME": f["properties"]["AREA_NAME"]},
              "geometry": {"type": f["geometry"]["type"], "coordinates": rnd(f["geometry"]["coordinates"])}}
             for f in nb["features"]]
    with gzip.open(OUT / "neighbourhoods-158.geojson.gz", "wt", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": feats}, f, separators=(",", ":"))
    print("neighbourhoods:", len(feats))
    uninhabited_land()


def uninhabited_land():
    """OpenStreetMap areas where no one lives (UNINHABITED_QUERY), and residential land near the lake's islands
    (ISLAND_HOMES_QUERY), as closed rings for map.py's density layer: each feature's outer and inner rings together,
    filled even-odd. Simplified to about 5 m and rounded to about 1 m."""
    kx = math.cos(math.radians(43.7))  # degrees of longitude to degrees of latitude, near Toronto

    def simplify(pts, tol=5e-5):  # Douglas-Peucker in degrees of latitude (5e-5 ≈ 5.5 m)
        if len(pts) < 3:
            return pts
        (x1, y1), (x2, y2) = pts[0], pts[-1]
        dx, dy = (x2 - x1) * kx, y2 - y1
        L = math.hypot(dx, dy)
        best, bi = -1.0, 0
        for i in range(1, len(pts) - 1):
            x, y = (pts[i][0] - x1) * kx, pts[i][1] - y1
            d = abs(dy * x - dx * y) / L if L > 0 else math.hypot(x, y)
            if d > best:
                best, bi = d, i
        if best <= tol:
            return [pts[0], pts[-1]]
        return simplify(pts[: bi + 1], tol)[:-1] + simplify(pts[bi:], tol)

    def rings_of(ways):  # join a relation's member ways into closed rings (pieces may be reversed)
        chains, rings = [list(w) for w in ways if len(w) >= 2], []
        while chains:
            c = chains.pop()
            while c[0] != c[-1]:
                nxt = next((k for k, d in enumerate(chains) if c[-1] in (d[0], d[-1])), None)
                if nxt is None:
                    break
                d = chains.pop(nxt)
                c += d[1:] if d[0] == c[-1] else d[-2::-1]
            if c[0] == c[-1] and len(c) >= 4:
                rings.append(c)
        return rings

    def area_ha(r):
        return abs(sum((x1 * y2 - x2 * y1) for (x1, y1), (x2, y2) in zip(r, r[1:]))) / 2 * kx * 111.32e3 * 110.574e3 / 1e4

    kinds = ("aeroway", "leisure", "landuse", "natural", "tourism")

    def areas(name, query, min_ha):
        osm = json.load(open(fetch(name, OVERPASS, data=urllib.parse.urlencode({"data": query}).encode())))
        return [f for f in map(area, osm["elements"]) if f and max(area_ha(r) for r in f["rings"]) >= min_ha], len(osm["elements"])

    def area(e):
        t = e.get("tags", {})
        if e["type"] == "way":
            rings = [[(p["lon"], p["lat"]) for p in e["geometry"]]]
            rings = [r for r in rings if r[0] == r[-1] and len(r) >= 4]
        else:
            rings = rings_of([[(p["lon"], p["lat"]) for p in m["geometry"]] for m in e.get("members", [])
                              if m["type"] == "way" and m.get("geometry") and m.get("role") in ("outer", "inner", "")])
        if not rings:
            return None
        kind = next(k + "=" + t[k] for k in kinds if k in t)
        return {"kind": kind, "rings": [[[round(x, 5), round(y, 5)] for x, y in simplify(r)] for r in rings]}

    feats, n = areas("osm-uninhabited.json", UNINHABITED_QUERY, UNINHABITED_MIN_HA)
    homes, _ = areas("osm-island-homes.json", ISLAND_HOMES_QUERY, 0.0)
    with gzip.open(OUT / "osm-uninhabited.json.gz", "wt", encoding="utf-8") as f:
        json.dump({"source": "OpenStreetMap (ODbL), via Overpass", "query": UNINHABITED_QUERY,
                   "min_ha": UNINHABITED_MIN_HA, "features": feats,
                   "island_homes_query": ISLAND_HOMES_QUERY, "island_homes": homes}, f, separators=(",", ":"))
    print("uninhabited areas:", len(feats), "of", n, "elements; residential areas near the islands:", len(homes))


def ksi_extract():
    """The KSI rows (one per person involved) of every collision that names the Gardiner or the DVP in any of its
    street fields, ramps and cross streets included; collisions.py decides which are on the corridors."""
    names = re.compile(r"GARDINER|\\bFGX\\b|DON VALLEY P|\\bDVP\\b", re.I)
    keep = ("collision_id", "accdate", "stname1", "stname2", "stname3", "acclass", "road_class", "latitude",
            "longitude", "per_no", "road_user", "injury")
    with open(fetch("ksi.csv", URLS["ksi.csv"]), encoding="utf-8") as f:
        rows = [r for r in csv.DictReader(f) if any(names.search(r[k] or "") for k in ("stname1", "stname2", "stname3"))]
    with open(OUT / "ksi-gardiner-dvp.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=keep, extrasaction="ignore")
        w.writeheader()
        w.writerows(sorted(rows, key=lambda r: (r["accdate"], r["collision_id"], r["per_no"])))
    print("KSI rows kept:", len(rows))

    # MTO AADT: the provincial highways inside Toronto, by LHRS (each row is the section starting at its point).
    # 401: Hwy 2 / Kingston Rd (near the Rouge) to Renforth Dr (the last row runs on to the Etobicoke Creek boundary);
    # 400 and 404: to Steeles; 409; 427: south end to Steeles. The QEW's 1.5 km in Toronto is not in the file.
    toronto = {"401": (47614, 47672), "400": (46795, 46815), "404": (48440, 48469), "409": (48980, 48990),
               "427": (50205, 50355)}
    with open(fetch("mto-traffic-volumes.csv", URLS["mto-traffic-volumes.csv"]), encoding="latin-1") as f:
        rd = csv.DictReader(f)
        rows = [r for r in rd if "2015" <= r["Year"] <= "2019" and not r["Hwy No Suffix"] and r["Hwy No"] in toronto
                and r["LHRS"].isdigit() and toronto[r["Hwy No"]][0] <= int(r["LHRS"]) <= toronto[r["Hwy No"]][1]]
    with open(OUT / "mto-aadt-toronto-2015-2019.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["Year", "Hwy No", "LHRS", "Offset", "Description", "Length", "AADT"],
                           extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)
    print("MTO AADT rows kept:", len(rows))


MCI_QUERY = ("https://services.arcgis.com/S9th0jAJ7bqgIRjw/arcgis/rest/services/Major_Crime_Indicators_Open_Data"
             "/FeatureServer/0/query")
# Toronto Fire incidents counted in policing.py: vehicle collisions and extrications whose location names the 401, the
# Gardiner or the DVP (ramps included), and every fire or rescue call the dispatcher typed as a subway call.
TFS_VEHICLE = ("62 - Vehicle Collision", "61 - Vehicle Extrication")
TFS_ROADS = {"401": re.compile(r"\b401\b"), "Gardiner": re.compile(r"gardiner", re.I),
             "DVP": re.compile(r"\bdvp\b|don valley p", re.I)}


def policing_extract():
    """Toronto Fire's incidents on the expressways and in the subway (2023-2025), and the Toronto Police's major crimes
    by premises and location type (2019 and 2024), for policing.py."""
    csv.field_size_limit(10 ** 9)
    keep = ("INCIDENT_NUMBER", "Initial_CAD_Event_Type", "Final_Incident_Type", "Intersection", "TFS_Alarm_Time",
            "Last_TFS_Unit_Clear_Time", "road")
    rows = []
    with open(fetch("tfs-incidents-2023-onward.csv", URLS["tfs-incidents-2023-onward.csv"]), encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if not "2023" <= r["TFS_Alarm_Time"][:4] <= "2025":
                continue
            if "subway" in r["Initial_CAD_Event_Type"].lower():
                rows.append({**r, "road": "subway"})
            elif r["Final_Incident_Type"] in TFS_VEHICLE:
                road = next((k for k, p in TFS_ROADS.items() if p.search(r["Intersection"])), None)
                if road:
                    rows.append({**r, "road": road})
    with open(OUT / "tfs-corridor-incidents-2023-2025.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=keep, extrasaction="ignore")
        w.writeheader()
        w.writerows(sorted(rows, key=lambda r: r["TFS_Alarm_Time"]))
    print("TFS incidents kept:", len(rows))

    out = []
    for year in (2019, 2024):
        q = urllib.parse.urlencode({
            "where": f"OCC_YEAR={year}", "groupByFieldsForStatistics": "PREMISES_TYPE,LOCATION_TYPE", "f": "json",
            "outStatistics": json.dumps([{"statisticType": "count", "onStatisticField": "OBJECTID",
                                          "outStatisticFieldName": "n"}])})
        with urllib.request.urlopen(urllib.request.Request(f"{MCI_QUERY}?{q}", headers={"User-Agent": "Mozilla/5.0"}),
                                    timeout=300) as r:
            out += [{"year": year, **x["attributes"]} for x in json.load(r)["features"]]
    with open(OUT / "tps-mci-by-location-2019-2024.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["year", "PREMISES_TYPE", "LOCATION_TYPE", "n"])
        w.writeheader()
        w.writerows(sorted(out, key=lambda r: (r["year"], r["PREMISES_TYPE"] or "", r["LOCATION_TYPE"] or "")))
    print("MCI groups kept:", len(out))


# The Gardiner's 2001 mainline counts (express + collectors, both directions): at Islington (hourly.py's and trips.py's
# hourly shape) and at the Humber.
GARDINER_2001 = ("346025", "350924", "350894", "350742", "350910", "350912", "350914", "350916", "350920", "350922")


def svc_raw_extract():
    """The City's raw 15-minute counts (1990-2004) of every 401 ramp (flow401.py) and of the Gardiner's main lanes in
    2001 (hourly.py, trips.py), into sources/road-volumes/."""
    csv.field_size_limit(10 ** 9)
    with open(fetch("svc_summary.csv", URLS["svc_summary.csv"]), encoding="utf-8") as f:
        ramps = {r["count_id"] for r in csv.DictReader(f)
                 if "401" in r["location_name"] and ":" not in r["location_name"] and "Ramp" in r["location_name"]}
    want = {"toronto-svc-401-ramps-1990-2004-15min.csv": ramps,
            "toronto-svc-gardiner-mainline-2001-15min.csv": set(GARDINER_2001)}
    rows = {k: [] for k in want}
    for name in sorted(n for n in URLS if n.startswith("svc-raw-volume-")):
        with open(fetch(name, URLS[name]), encoding="utf-8") as f:
            for r in csv.DictReader(f):
                for k, ids in want.items():
                    if r["count_id"] in ids:
                        rows[k].append(r)
    for k, rs in rows.items():
        with open(ROOT / "sources" / "road-volumes" / k, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(rs[0]))
            w.writeheader()
            w.writerows(sorted(rs, key=lambda r: (int(r["count_id"]), r["time_start"], r["direction"], int(r["id"]))))
        print(k, "rows kept:", len(rs))


def main():
    csv.field_size_limit(10 ** 9)
    OUT.mkdir(parents=True, exist_ok=True)

    # Centreline: corridor lines define the buffer; every line within it is kept (they compete for the gap land).
    rows = list(csv.DictReader(open(fetch("centreline.csv", URLS["centreline.csv"]), encoding="utf-8")))
    near = set()
    lines = []
    for r in rows:
        g = json.loads(r["geometry"])
        parts = g["coordinates"] if g["type"] == "MultiLineString" else [g["coordinates"]]
        lon = sum(p[0] for l in parts for p in l) / sum(len(l) for l in parts)
        lines.append((r, parts))
        if r["FEATURE_CODE_DESC"].startswith("Expressway") and corridor_of(r["LINEAR_NAME_FULL"], lon):
            for l in parts:
                for (x1, y1), (x2, y2) in zip(map(lambda p: to_m(*p), l), map(lambda p: to_m(*p), l[1:])):
                    n = max(1, int(math.hypot(x2 - x1, y2 - y1) // (GRID / 2)))
                    for i in range(n + 1):
                        x, y = x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n
                        for dx in (-1, 0, 1):
                            for dy in (-1, 0, 1):
                                near.add((int(x // GRID) + dx, int(y // GRID) + dy))

    def is_near(parts):
        return any((int(x // GRID), int(y // GRID)) in near for l in parts for x, y in map(lambda p: to_m(*p), l))

    keep = ("CENTRELINE_ID", "LINEAR_NAME_FULL", "FEATURE_CODE_DESC")
    feats = [{"type": "Feature", "properties": {k: r[k] for k in keep},
              "geometry": {"type": "MultiLineString", "coordinates": [[[round(x, 7), round(y, 7)] for x, y in l] for l in parts]}}
             for r, parts in lines if is_near(parts) or r["FEATURE_CODE_DESC"].startswith("Expressway")]
    with gzip.open(OUT / "centreline-near-expressways.geojson.gz", "wt", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": feats}, f, separators=(",", ":"))
    print("centreline lines kept:", len(feats))
    expressway_ids = {r["CENTRELINE_ID"] for r, _ in lines if r["FEATURE_CODE_DESC"].startswith("Expressway")}

    # Parcels within the buffer.
    with zipfile.ZipFile(fetch("parcels.zip", URLS["parcels.zip"])) as z:
        data = json.load(z.open(z.namelist()[0]))
    kept = []
    for f in data["features"]:
        g = f["geometry"]
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        if is_near([ring for poly in polys for ring in poly]):
            kept.append({"type": "Feature", "properties": {"F_TYPE": f["properties"]["F_TYPE"]},
                         "geometry": {"type": "MultiPolygon",
                                      "coordinates": [[[[round(x, 7), round(y, 7)] for x, y in ring] for ring in poly] for poly in polys]}})
    with gzip.open(OUT / "parcels-near-expressways.geojson.gz", "wt", encoding="utf-8") as f:
        json.dump({"type": "FeatureCollection", "features": kept}, f, separators=(",", ":"))
    print("parcels kept:", len(kept), "of", len(data["features"]))

    # Counts on expressways and their ramps.
    with open(fetch("svc_summary.csv", URLS["svc_summary.csv"]), encoding="utf-8") as f:
        rd = csv.DictReader(f)
        out = [r for r in rd if r["centreline_id"] in expressway_ids]
    with open(OUT / "svc-counts-expressways.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=[k for k in out[0] if k != "_id"], extrasaction="ignore")
        w.writeheader()
        w.writerows(out)
    print("counts kept:", len(out))

    # Ride-hail trips, 2024: weekday totals by period and distance bin.
    import collections
    import datetime
    def period(h):
        return "am" if 6 <= h < 9 else "midday" if 9 <= h < 15 else "pm" if 15 <= h < 19 else "late" if (h >= 22 or h < 2) else "other"
    agg = collections.defaultdict(lambda: [0, 0.0, 0.0])
    with zipfile.ZipFile(fetch("ptc-trips-2024.zip", URLS["ptc-trips-2024.zip"])) as z:
        for n in sorted(z.namelist()):
            for r in csv.DictReader(io.TextIOWrapper(z.open(n), "utf-8")):
                if datetime.date.fromisoformat(r["dt"]).weekday() >= 5:
                    continue
                t, dist = int(r["trips_total"]), float(r["distance_avg"])
                a = agg[(period(int(r["pickup_hr"][11:13])), round(dist * 2) / 2)]
                a[0] += t
                a[1] += t * float(r["fare_avg"])
                a[2] += t * dist
    with open(OUT / "ptc-fares-2024-weekday.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["period", "distance_bin_km", "trips", "fare_sum", "distance_sum_km"])
        for (per, b), (t, fs, ds) in sorted(agg.items()):
            w.writerow([per, b, t, round(fs, 2), round(ds, 2)])
    import shutil
    shutil.copy(fetch("ptc-trips-readme.pdf", URLS["ptc-trips-readme.pdf"]), OUT / "ptc-trips-readme.pdf")

    # The TTC's 2019 subway delay log, whole (1 MB).
    shutil.copy(fetch("ttc-subway-delay-2019.xlsx", URLS["ttc-subway-delay-2019.xlsx"]), OUT / "ttc-subway-delay-2019.xlsx")

    # OpenStreetMap subway features.
    body = urllib.parse.urlencode({"data": OSM_QUERY}).encode()
    osm = json.load(open(fetch("osm-ttc-subway.json", OVERPASS, data=body)))
    with open(OUT / "osm-ttc-subway.json", "w", encoding="utf-8") as f:
        json.dump(osm, f, separators=(",", ":"))
    print("OSM elements:", len(osm["elements"]))
    subway_extract()
    map_backdrop()
    census_extract()
    ksi_extract()
    policing_extract()
    svc_raw_extract()


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["map"]:
        map_backdrop()
    elif sys.argv[1:] == ["ksi"]:
        ksi_extract()
    elif sys.argv[1:] == ["policing"]:
        policing_extract()
    elif sys.argv[1:] == ["svc"]:
        svc_raw_extract()
    elif sys.argv[1:] == ["census"]:
        census_extract()
    elif sys.argv[1:] == ["subway"]:
        subway_extract()
    else:
        main()
