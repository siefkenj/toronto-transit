"""What the same trip costs by Uber or Lyft: the average 2024 fare (in 2026 dollars) for a weekday trip of each corridor's average length.

The City of Toronto publishes every ride-hail (Private Transportation Company) trip's fare, aggregated by pick-up and
drop-off ward and hour. Fares include the City's fees and HST, but not tips or promotional discounts. From 51 M
weekday trips in 2024 (sources/opendata/ptc-fares-2024-weekday.csv, made by fetch_open_data.py), the fare for a trip
of L km is the trip-weighted average fare of trips within 1 km of L, by period (a.m. 6-9, midday 9-3, p.m. 3-7) and
for the whole weekday. A ride-hail trip of the same length is taken as the alternative for each corridor's average
trip (model.py): for the subways this is the same distance by road, door to door.
"""
import csv

from common import F, read_output, write_output

PERIODS = ("am", "midday", "pm")
HALF_WIDTH = 1.0  # km either side of the trip length


def main():
    rows = []
    with open("sources/opendata/ptc-fares-2024-weekday.csv", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            rows.append((r["period"], float(r["distance_bin_km"]), int(r["trips"]), float(r["fare_sum"]), float(r["distance_sum_km"])))
    d = read_output("model")

    def fare(km, periods):
        sel = [r for r in rows if r[0] in periods and abs(r[1] - km) <= HALF_WIDTH]
        trips = sum(r[2] for r in sel)
        return {"fare": sum(r[3] for r in sel) / trips * F, "km": sum(r[4] for r in sel) / trips, "trips": trips}  # 2024 fares in report dollars

    out = {"periods": list(PERIODS), "weekday_trips": sum(r[2] for r in rows), "half_width_km": HALF_WIDTH}
    for key in ("l1", "l2", "h401", "gdvp"):
        km = d[key]["trip_km"]
        o = {"trip_km": km, "all": fare(km, ("am", "midday", "pm", "late", "other"))}
        for per in PERIODS:
            o[per] = fare(km, (per,))
        o["ry"] = o["all"]["fare"] * d["rider_year_trips"]
        out[key] = o
        print(f"{key}: {km} km trip: ${o['all']['fare']:.2f} on an average weekday "
              f"(a.m. ${o['am']['fare']:.2f}, midday ${o['midday']['fare']:.2f}, p.m. ${o['pm']['fare']:.2f})")
    write_output("ridehail", out, doc=__doc__, reads=["model", "sources/opendata/"])


if __name__ == "__main__":
    main()
