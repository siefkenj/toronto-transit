"""How much unplanned delays add to an average subway trip, from the TTC's 2019 delay log.

The TTC logs every subway delay incident with the gap it left between trains ("Min Gap", minutes). A rider who
arrives at a random moment waits half the gap ahead; during an incident's gap g instead of the usual interval h, the
riders arriving then (a share g/T of all riders, T = minutes of service) wait g/2 instead of h/2. Summed over the
year, the extra wait per average trip is the sum of g(g - h)/2 over incidents, divided by T, per direction (an
incident holds up one direction, so half the line's riders).
Riders are assumed spread evenly over the service day, and riders already on board a stopped train are not
counted separately (the gap behind a stopped train measures the same stoppage).

A few very long gaps make up most of the figure, since a gap counts by its square: the 20 longest of the year are
two-thirds of Line 1's and over half of Line 2's (share_from_20_longest), and Line 1's longest alone (460 minutes) is
about a quarter. Nobody waits half of a seven-hour closure: riders take a shuttle bus or another route, so for those
gaps the formula overstates the wait. With every gap capped at 30 minutes the figure is a third of the one used on
Line 1 and two-fifths on Line 2 (extra_wait_min_per_trip_capped_30). The uncapped figure is kept as the top of the report's travel-time range;
the capped one is given beside it.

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
GAP_CAP = 30  # min: the cap on a gap in the capped figure, given beside the one used (ASSUMPTION)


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
    gaps = {k: [] for k in LINES.values()}
    for r in rows:
        key = LINES.get(r.get(head["Line"]))
        if not key or r.get(head["Date"]) == "Date":
            continue
        gap = float(r.get(head["Min Gap"]) or 0)
        o = out[key]
        o["incidents"] += 1
        o["delay_min"] += float(r.get(head["Min Delay"]) or 0)
        o["extra_wait_min_per_trip"] += max(0.0, gap * (gap - INTERVAL)) / 2 / (2 * SERVICE_MIN)
        gaps[key].append(gap)

    def wait(gs):
        return sum(max(0.0, g * (g - INTERVAL)) / 2 / (2 * SERVICE_MIN) for g in gs)
    for k, o in out.items():
        # how much of the figure the longest gaps make up (see the docstring): the 20 longest's share, the longest
        # gap, and the figure with every gap capped at GAP_CAP minutes
        o["longest_gap_min"] = max(gaps[k])
        o["share_from_20_longest"] = wait(sorted(gaps[k])[-20:]) / o["extra_wait_min_per_trip"]
        o["extra_wait_min_per_trip_capped_30"] = wait(min(g, GAP_CAP) for g in gaps[k])
        print(f"{k}: {o['incidents']} incidents, {o['delay_min']:,.0f} delay-minutes; "
              f"+{o['extra_wait_min_per_trip']:.2f} min per average trip ({o['share_from_20_longest']:.0%} of it from the "
              f"20 longest gaps, the longest {o['longest_gap_min']:.0f} min; +{o['extra_wait_min_per_trip_capped_30']:.2f} "
              f"with gaps capped at {GAP_CAP} min)")
    write_output("subway_delays", {**out, "interval_min": INTERVAL, "service_min_per_dir": SERVICE_MIN,
                                   "gap_cap_min": GAP_CAP},
                 doc=__doc__, reads=["sources/opendata/"])


if __name__ == "__main__":
    main()
