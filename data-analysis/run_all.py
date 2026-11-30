"""Run every analysis script in dependency order, then write output/index.json.

  python3 data-analysis/run_all.py            # all of them, printing each script's summary
  python3 data-analysis/run_all.py --quiet    # only errors

Each script writes data-analysis/output/<script name>.json (see common.py). index.json lists them, with each one's
description, what it reads and its top-level keys.
"""
import json
import subprocess
import sys

from common import OUTPUT, ROOT

# Order matters: each script may read the outputs of those before it.
SCRIPTS = [
    "congestion",  # 2016 road speeds                       -> read by model, hourly
    "land",  # surface land, measured from maps             -> read by model
    "ramps",  # DVP average trip, from its ramp counts      -> read by backtest
    "subway_delays",  # delay per subway trip (2019 log)    -> read by the report
    "model",  # the cost model                              -> read by backtest, gta_flows
    "backtest",  # back-tests and error bars
    "ridehail",  # the same trips by Uber or Lyft (2024 fares)
    "hourly",  # people per hour at key points
    "gta_flows",  # transportation money and population streams
    "disruptions",  # subway closures and slow zones (report/disruptions-chart.typ)
]


def main():
    quiet = "--quiet" in sys.argv
    for name in SCRIPTS:
        script = ROOT / "data-analysis" / f"{name}.py"
        if not quiet:
            print(f"== {name}.py", flush=True)
        r = subprocess.run([sys.executable, str(script)], cwd=ROOT,
                           stdout=subprocess.DEVNULL if quiet else None)
        if r.returncode:
            sys.exit(f"{name}.py failed (exit {r.returncode})")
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
