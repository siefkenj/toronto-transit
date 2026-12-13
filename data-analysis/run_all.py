"""Run every analysis script in dependency order, then write output/index.json.

  python3 data-analysis/run_all.py            # all of them, printing each script's summary
  python3 data-analysis/run_all.py --quiet    # only errors

Each script writes data-analysis/output/<script name>.json (see common.py). index.json lists them, with each one's
description, what it reads and its top-level keys. Then the scripts whose results depend on usage (common.YEARLY) run
again for each other year on the web page's year slider, into data-analysis/output/years/<year>/.
"""
import json
import os
import subprocess
import sys

from common import OUTPUT, ROOT, YEARLY

# Order matters: each script may read the outputs of those before it.
SCRIPTS = [
    "construction_prices",  # construction price index, 1954-2025 -> read by model, backtest
    "congestion",  # 2016 road speeds                       -> read by model, hourly
    "land",  # above-ground land, measured from maps        -> read by model
    "subway_trips",  # each line's average trip, fitted to cordon counts -> read by model
    "ramps",  # DVP average trip and the roads' trips       -> read by model, backtest
    "subway_delays",  # delay per subway trip (2019 log)    -> read by the report
    "model",  # the cost model                              -> read by linked_trips, backtest, gta_flows
    "car_maintenance",  # a car's maintenance cost from Ontario household spending -> read by backtest
    "ridehail",  # the same trips by Uber or Lyft (2024 fares)
    "flow401",  # the 401 hour by hour through its ramps    -> read by hourly, trips
    "linked_trips",  # a trip on both lines or both expressways counted once -> read by backtest, trips, gta_flows
    "collisions",  # people killed and injured, health care and who pays -> read by policing, backtest
    "policing",  # police and fire response on each corridor -> read by backtest
    "backtest",  # back-tests and error bars
    "hourly",  # people per hour at key points, capacity    -> read by trips
    "trips",  # trips per hour on each corridor
    "gta_flows",  # transportation money and population streams
    "disruptions",  # subway closures and slow zones (report/disruptions-chart.typ)
    "map",  # the corridors on a map (report/graphics/corridor-map.typ)
]


def run(name, quiet, year=None):
    script = ROOT / "data-analysis" / f"{name}.py"
    if not quiet:
        print(f"== {name}.py" + (f" (usage year {year})" if year else ""), flush=True)
    env = {**os.environ, "USAGE_YEAR": str(year)} if year else {k: v for k, v in os.environ.items() if k != "USAGE_YEAR"}
    r = subprocess.run([sys.executable, str(script)], cwd=ROOT, env=env, stdout=subprocess.DEVNULL if quiet else None)
    if r.returncode:
        sys.exit(f"{name}.py failed (exit {r.returncode})" + (f" for usage year {year}" if year else ""))


def main():
    quiet = "--quiet" in sys.argv
    for name in SCRIPTS:
        run(name, quiet)
    # The other years on the slider (the default year is the base output above).
    with open(OUTPUT / "model.json") as f:
        slider = json.load(f)["usage_year"]["slider"]
    for year in slider["years"]:
        if year == slider["default"]:
            continue
        for name in SCRIPTS:
            if name in YEARLY:
                run(name, True, year)
    index = {}
    for name in SCRIPTS:
        with open(OUTPUT / f"{name}.json") as f:
            data = json.load(f)
        index[name] = {**data["_meta"], "file": f"data-analysis/output/{name}.json",
                       "keys": [k for k in data if k != "_meta"]}
    with open(OUTPUT / "index.json", "w") as f:
        json.dump(index, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
