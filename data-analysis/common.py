"""Paths and the output format shared by the analysis scripts.

Every script reads its inputs from sources/ (paths relative to the repository root) and writes exactly one file,
data-analysis/output/<name>.json, named after the script. Each output is a JSON object whose "_meta" key says what wrote
it and what it read; the other keys are the script's results, which the report (report/toronto-transit-report.typ) reads
directly. run_all.py runs the scripts in dependency order and writes output/index.json, a table of contents.

Usage years (the web page's year slider): with USAGE_YEAR set in the environment, the scripts whose results depend on
how many people use the corridors (YEARLY) read and write data-analysis/output/years/<year>/<name>.json instead, and
every other output is read from data-analysis/output/ as usual. Without it, they write the report's default year.
"""
import csv
import json
import math
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "data-analysis" / "output"

# Scripts name their inputs relative to the repository root ("sources/..."), wherever they are run from.
os.chdir(ROOT)

# The usage year to compute (a string such as "2022"), or None for the report's default year (see model.py).
USAGE_YEAR = os.environ.get("USAGE_YEAR") or None
# The outputs that change with the usage year; run_all.py reruns these for each year on the web page's slider.
YEARLY = ("model", "backtest", "gta_flows")


def output_path(name):
    """Where output <name> lives for this run's usage year."""
    if USAGE_YEAR and name in YEARLY:
        return OUTPUT / "years" / USAGE_YEAR / f"{name}.json"
    return OUTPUT / f"{name}.json"


# ---------------------------------------------------------------- dollars
# The report is in 2026 dollars. The analysis works in 2024 dollars (the year of most of its budgets and actuals) and
# converts its results at the end (to_dollar_year). CPI: Statistics Canada's annual all-items index, Canada
# (table 18-10-0005-01, sources/statcan-18100005-cpi-annual.csv, to 2025); 2026 is the average of the months published so far (Bank of
# Canada Valet, series V41690973, sources/cpi-monthly-boc.json).
DOLLAR_YEAR = 2026
# A rider-year: one person commuting on a corridor for a year, out and back on each workday. Costs and times per
# trip are multiplied by TRIPS_PER_RIDER_YEAR to give them per rider-year.
WORKDAYS = 240
TRIPS_PER_DAY = 2
TRIPS_PER_RIDER_YEAR = TRIPS_PER_DAY * WORKDAYS
CPI_ANNUAL = {int(_r["REF_DATE"]): float(_r["VALUE"])  # the published years only
              for _r in csv.DictReader(open(ROOT / "sources" / "statcan-18100005-cpi-annual.csv", encoding="utf-8"))}
CPI = dict(CPI_ANNUAL)
_boc = json.load(open(ROOT / "sources" / "cpi-monthly-boc.json", encoding="utf-8"))["observations"]
_months = [float(o["V41690973"]["v"]) for o in _boc if o["d"].startswith(str(DOLLAR_YEAR))]
CPI[DOLLAR_YEAR] = sum(_months) / len(_months)
CPI_MONTHS = len(_months)  # months of DOLLAR_YEAR in its average
F = CPI[DOLLAR_YEAR] / CPI[2024]  # 2024 $ -> report dollars

# TTC Special Constable Service, 2024 (ttc-254416-special-constable-2024, ttc-254417-special-constable-report-2024):
# its operating budget (2024 $) and its calls, those on the subway and in all. Policing is left out of all four
# corridors' totals and counted together in policing.py, so model.py takes the subway's share out of TTC operating cost.
SC_BUDGET = 27_400_000
SC_CALLS = {"subway": 30_355, "total": 35_484}
SC_SUBWAY = SC_BUDGET * SC_CALLS["subway"] / SC_CALLS["total"]


def to_base(year):
    """Factor from `year` dollars to the report's dollars (DOLLAR_YEAR)."""
    return CPI[DOLLAR_YEAR] / CPI[year]


# Not money: counts, distances, areas, times, speeds, shares, emissions and nominal (as-spent) amounts. A leaf is money
# unless its own key or one of its parents' keys is listed here (exactly) or matches NOT_MONEY_RE.
NOT_MONEY_KEYS = {
    "boardings_M", "car_km_M", "car_trips_M", "car_pkm_B", "car_vkm_B", "vkm_B", "pkm_M", "pkm_B", "gas_L_M", "dsl_L_M",
    "subway_boardings_base_M", "weekday_boardings", "nominal_M", "year", "stations", "capacity", "capacity_future",
    "lanes_per_dir", "lane_km", "through_lane_km", "ramp_lane_km", "length_km", "route_km", "trip_km", "ry_pkm",
    "spaces", "truck_share", "occupancy", "car_cost_share", "opex_share", "paid_share", "public_share", "share_parking",
    "rider_years_k", "rider_year_trips", "workdays", "trips_per_day", "k", "veh_per_lane_hr", "grid_g_per_kwh", "interval", "speed", "ride", "wait",
    "ridership_gain", "vehicles", "line_share", "subway_share", "time", "land", "segments_km", "periods", "mix", "paid",
    "public", "current_split", "split", "op_share", "hist_payers_share", "ridership_2019", "opt_speed",
    "aadt", "weekday", "mto_km", "people_per_boarding", "tts_trips", "tts_links", "trips_M", "overhead_rate",
    "end_km", "fare_share_actual", "fare_share_opt", "hours_off", "hours_rush", "users", "population", "people",
    "people_per_M", "per_person_people", "weekday_trips", "half_width_km", "km", "trips", "periods",
    "usage_year", "load_per_car", "peak_riders", "capacity_trains", "trains_per_hour", "capital_factor", "life_years", "capital_rate", "km_year", "fuel_price_pretax_L", "nominal", "rise",
    "fuel_speed", "car_L_per_100km", "peak_riders_range", "subway_kwh", "trip_stress_km",
}
NOT_MONEY_RE = re.compile(r"^(co2|share_of_|hours|pop_|n_)|_ha$|_km2|_m2_|_share$|_k_people$")


def to_dollar_year(data, money=None, path=""):
    """Copy of data with every money leaf × F (2024 $ -> report dollars). `money(path)` decides; by default every
    numeric leaf whose dotted key path does not look like a non-money quantity."""
    def default(p):
        return not any(k in NOT_MONEY_KEYS or NOT_MONEY_RE.search(k) for k in p.split("."))
    test = money or default
    if isinstance(data, dict):
        return {k: to_dollar_year(v, money, f"{path}.{k}" if path else str(k)) for k, v in data.items()}
    if isinstance(data, list):
        return [to_dollar_year(v, money, path) for v in data]
    if isinstance(data, (int, float)) and not isinstance(data, bool) and test(path):
        return data * F
    return data




# ---------------------------------------------------------------- map helpers (land.py, ramps.py, fetch_open_data.py)
# Local flat coordinates in metres (equirectangular at 43.7°N; under 0.1% error across Toronto).
KX, KY = 111320 * math.cos(math.radians(43.7)), 110574


def to_m(lon, lat):
    return lon * KX, lat * KY


# Which study corridor an expressway centreline (Toronto Centreline name) belongs to, or None. A ramp that names
# the 401 belongs to the 401 (the DVP and the Allen end there); one that names the Gardiner or the DVP, to the
# Gardiner–DVP. The 401 runs from the middle of the Hwy 427 junction to Kennedy Rd; the Gardiner from the Hwy 427
# junction east.
H401_LON = (-79.575, -79.2835)  # 27.0 km of express lanes, as in model.py
GARDINER_LON_MIN = -79.560


def corridor_of(name, lon):
    n = f" {name} "
    if " 401 " in n:
        return "h401" if H401_LON[0] <= lon <= H401_LON[1] else None
    if "Gardiner" in n:
        return "gardiner" if lon >= GARDINER_LON_MIN else None
    if " Dvp " in n or "Don Valley Parkway" in n:
        return "dvp"
    return None


def write_output(name, data, *, doc, reads=()):
    """Write output/<name>.json: {"_meta": {...}, **data}.

    doc: the script's docstring (its first line becomes the description).
    reads: other outputs (by name) and source folders the results depend on.
    """
    meta = {
        "name": name,
        "script": f"data-analysis/{name}.py",
        "description": doc.strip().splitlines()[0],
        "reads": list(reads),
    }
    path = output_path(name)
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w") as f:
        json.dump({"_meta": meta, **data}, f, indent=1)
        f.write("\n")


def read_output(name):
    """Another script's results (run that script first; run_all.py does)."""
    with open(output_path(name)) as f:
        return json.load(f)


# ---------------------------------------------------------------- road traffic by hour of an average weekday
# MTO Commercial Vehicle Survey, modelled 2012 weekday hourly counts (sources/hourly/mto-cvs-hourly-401.json; field
# descriptions in mto-cvs-field-descriptions.txt) at the two 401 stations nearest Toronto that have data: east of James
# Snow Parkway, Milton (ON0032 EB, ON0033 WB) and east of Thickson Road, Whitby (ON0034 EB, ON0034W WB). flow401.py
# starts the 401's flows from them at its ends; model.py weights its road speeds by them.
_CVS = None

def cvs_series(site, prefix="Tot_Veh"):
    """A station's 24 weekday hourly values (00-01 ... 23-24) of one field: Tot_Veh (all vehicles), Tot_Tru (trucks)."""
    global _CVS
    if _CVS is None:
        with open(ROOT / "sources" / "hourly" / "mto-cvs-hourly-401.json") as f:
            _CVS = {x["attributes"]["Site_ID"]: x["attributes"] for x in json.load(f)["features"]}
    a = _CVS[site]
    return [a[k] for k in a if k.startswith(prefix)][:24]


def hour_shape(*sites):
    """The stations' weekday traffic by hour, each as a share of its day, averaged: 24 shares that add up to 1."""
    shares = [[v / sum(xs) for v in xs] for xs in (cvs_series(s) for s in sites)]
    return [sum(v) / len(v) for v in zip(*shares)]

