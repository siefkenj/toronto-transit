"""Paths and the output format shared by the analysis scripts.

Every script reads its inputs from sources/ (paths relative to the repository root) and writes exactly one file,
data-analysis/output/<name>.json, named after the script. Each output is a JSON object whose "_meta" key says what wrote
it and what it read; the other keys are the script's results, which the report (report/toronto-transit-report.typ) reads
directly. run_all.py runs the scripts in dependency order and writes output/index.json, a table of contents.
"""
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "data-analysis" / "output"

# Scripts name their inputs relative to the repository root ("sources/..."), wherever they are run from.
os.chdir(ROOT)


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
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with open(OUTPUT / f"{name}.json", "w") as f:
        json.dump({"_meta": meta, **data}, f, indent=1)
        f.write("\n")


def read_output(name):
    """Another script's results (run that script first; run_all.py does)."""
    with open(OUTPUT / f"{name}.json") as f:
        return json.load(f)
