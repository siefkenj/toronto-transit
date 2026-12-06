"""How much unplanned delays add to an average subway trip, from the TTC's 2019 delay log.

The TTC logs every subway delay incident with the gap it left between trains ("Min Gap", minutes). A rider who
arrives at a random moment waits half the gap ahead; during an incident's gap g instead of the usual interval h, the
riders arriving then (a share g/T of all riders, T = minutes of service) wait g/2 instead of h/2. Summed over the
year, the extra wait per average trip is the sum of (g^2 - h^2)/2 over incidents, divided by T, per direction.
Riders are assumed spread evenly over the service day, and riders already on board a stopped train are not
counted separately (the gap behind a stopped train measures the same stoppage).

The schedule-based trip times in the report can only grow by this; nothing makes a trip faster than scheduled.
Source: City of Toronto Open Data, TTC Subway Delay Data, 2019 (pre-pandemic, like the usage figures);
sources/opendata/ttc-subway-delay-2019.xlsx.
"""
import re
import zipfile

from common import write_output

LINES = {"YU": "l1", "BD": "l2"}
INTERVAL = 3.5  # min, typical all-day interval (TTC Service Summary: 2'38"-6'00" by period)
SERVICE_MIN = 19.5 * 60 * 365  # minutes of service a year, per direction (about 6 a.m.-1:30 a.m.)


def read_rows(path):
    z = zipfile.ZipFile(path)
    ss = z.read("xl/sharedStrings.xml").decode()
    strs = [re.sub(r"<[^>]+>", "", si) for si in re.findall(r"<si>(.*?)</si>", ss, re.S)]
    rows = []
    for name in sorted(n for n in z.namelist() if n.startswith("xl/worksheets/sheet")):
        for row in re.findall(r"<row[^>]*>(.*?)</row>", z.read(name).decode(), re.S):
            cells = {}
            # (a cell may be empty and self-closing, <c r="H5" s="4"/>, so the body is optional)
            for ref, attrs, body in re.findall(r'<c r="([A-Z]+)\d+"([^>]*?)(?:/>|>(.*?)</c>)', row, re.S):
                v = re.search(r"<v>(.*?)</v>", body)
                if v:
                    cells[ref] = strs[int(v.group(1))] if 't="s"' in attrs else v.group(1)
            rows.append(cells)
    return rows


def main():
    rows = read_rows("sources/opendata/ttc-subway-delay-2019.xlsx")
    head = {v: k for k, v in rows[0].items()}
    out = {k: {"incidents": 0, "delay_min": 0.0, "extra_wait_min_per_trip": 0.0} for k in LINES.values()}
    for r in rows:
        key = LINES.get(r.get(head["Line"]))
        if not key or r.get(head["Date"]) == "Date":
            continue
        gap = float(r.get(head["Min Gap"]) or 0)
        o = out[key]
        o["incidents"] += 1
        o["delay_min"] += float(r.get(head["Min Delay"]) or 0)
        o["extra_wait_min_per_trip"] += max(0.0, gap * gap - INTERVAL ** 2) / 2 / (2 * SERVICE_MIN)
    for k, o in out.items():
        print(f"{k}: {o['incidents']} incidents, {o['delay_min']:,.0f} delay-minutes; "
              f"+{o['extra_wait_min_per_trip']:.2f} min per average trip")
    write_output("subway_delays", {**out, "interval_min": INTERVAL, "service_min_per_dir": SERVICE_MIN},
                 doc=__doc__, reads=["sources/opendata/"])


if __name__ == "__main__":
    main()
