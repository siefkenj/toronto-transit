"""What the same trip costs by Uber or Lyft: the average 2024 fare (in 2026 dollars) for a weekday trip of each corridor's average length.

The City of Toronto publishes ride-hail (Private Transportation Company) trips by pick-up ward, drop-off ward and
hour, each group with its number of trips, average fare and average distance; not single trips. Fares include the
City's fees and HST, but not tips or promotional discounts. From 51 M weekday trips in 2024
(sources/opendata/ptc-fares-2024-weekday.csv, made by fetch_open_data.py, which adds the groups up in bins of 0.5 km
of average distance), the fare for a trip of L km is the trip-weighted average fare of the bins within 1 km of L, by
period (a.m. 6-9, midday 9-3, p.m. 3-7) and for the whole weekday. Those bins' trips do not average exactly L (8.6 km
against 8.8 for the 401, as there are more short trips than long ones), so the average fare is moved to exactly L km
along the fare's rise with distance over the same bins (a trip-weighted least-squares line: about $1 to $2 a km,
which moves the fare by 25 cents at most). A ride-hail trip of the same length is taken as the
alternative for each corridor's average trip (model.py): for the subways this is the same distance by road, door to
door.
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
        mean_fare, mean_km = sum(r[3] for r in sel) / trips, sum(r[4] for r in sel) / trips
        # the fare's rise with distance over these bins: a least-squares line through the bins' average fares and
        # distances, weighted by their trips
        sxx = sum(r[2] * (r[4] / r[2] - mean_km) ** 2 for r in sel)
        sxy = sum(r[2] * (r[4] / r[2] - mean_km) * (r[3] / r[2] - mean_fare) for r in sel)
        per_km = sxy / sxx
        # 2024 fares in report dollars. fare: at the corridor's trip length; fare_bins: the bins' own average, at km
        return {"fare": (mean_fare + per_km * (km - mean_km)) * F, "fare_bins": mean_fare * F, "per_km": per_km * F,
                "km": mean_km, "trips": trips}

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
