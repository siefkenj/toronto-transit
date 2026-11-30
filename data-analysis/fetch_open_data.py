"""Download the City of Toronto open datasets and OpenStreetMap data used by land.py and ramps.py, and save clipped
extracts in sources/opendata/.

  python3 data-analysis/fetch_open_data.py

Not run by run_all.py: the extracts are committed, so the analysis never needs the network. The full downloads
(about 400 MB) go to .cache/open-data/, which git ignores. Sources (City of Toronto Open Data, Open Government
Licence – Toronto; OpenStreetMap, ODbL):
  - Property Boundaries: every property parcel in the city. Roads, highways and most rail lines are not parcels,
    so a highway's land is a gap between parcels.
  - Toronto Centreline (TCL) v2: every street, expressway, ramp, railway, river and hydro line as a line.
  - Traffic Volumes – Midblock Vehicle Speed, Volume and Classification Counts: summary of every count since 1993.
  - Private Transportation Companies (Uber, Lyft) trip data, 2024: completed trips by pick-up and drop-off ward and
    hour, with average fare (City fees and HST included, tips excluded) and distance. Kept as weekday totals by time
    of day and trip distance (0.5 km bins).
  - TTC Subway Delay Data, 2019: every delay incident, with the gap it left between trains (copied whole).
  - OpenStreetMap (via Overpass): TTC subway track (with tunnel and bridge tags), yards, stations, bus terminals
    and commuter lots.
Extracts keep only what lies within BUFFER m of the 401, the Gardiner and the DVP (parcels and centrelines), the
counts taken on expressways and their ramps, and the subway features.
"""
import csv
import gzip
import io
import json
import math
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
    "ttc-subway-delay-2019.xlsx": CKAN + "/dataset/996cfe8d-fb35-40ce-b569-698d51fc683b/resource/1df6aace-fa16-40e9-a0d3-416a912bfaf1"
                                         "/download/ttc-subway-delay-data-2019.xlsx",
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


if __name__ == "__main__":
    main()
