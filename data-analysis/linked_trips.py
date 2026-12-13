"""Journeys instead of trips: a ride that uses both subway lines, or both expressway corridors, counted once.

Costs are per corridor: everywhere a cost is divided by trips, the report counts a trip on each corridor it uses: a rider who changes from Line 2 to Line 1 makes a
trip on each line, and a driver who comes down the DVP from the 401 makes a trip on each expressway corridor. Here
such a journey counts once, on both sides of the comparison, so per-trip figures for the two subways together and for
the two expressways together rise by the share of trips that were the second half of a journey. Per-year and
per-passenger-km figures do not change. The same shares (central) turn each pair's trips into people wherever the
two corridors of a mode are added together: trips.py, gta_flows.py and the report's combined charts.

Subways: the weekday Line 1 - Line 2 transfers (subway_trips.py: the TTS 2016's share of line trips that change between
the lines, applied to 2019; at most the smaller of the two platform counts at Bloor-Yonge, St George and Spadina) out
of the two lines' trips a weekday (half their stations' usage, transfers included), both scaled from 2019 to the usage
year by its subway passengers ÷ 2019's (model.py).
Expressways: people moving between the 401 and the DVP at their interchange, and between the Gardiner and the 401 by
way of Hwy 427, out of the two corridors' weekday trips (model.py).
  - DVP to the 401: the City's counts of both ramps from the northbound DVP onto the 401 (2000), scaled to 2016 by
    MTO's growth across the interchange (flow401.py). The two ramps from the 401 down the DVP were not counted; each
    is taken to carry what the reverse movement does over a day (ASSUMPTION; ±15% in the range).
  - Gardiner and the 401 by way of Hwy 427: only drivers between the Gardiner and the 401 east of Hwy 427 use both
    corridors. No count splits the Gardiner-427 ramps (the City's 2001 and 2005 counts, one each way, as counted) by
    where their traffic goes on the 427; 5% of them (0-10%) is assumed to come from or go to the 401 eastward.
  - The usage year: the ramps' vehicles are pre-pandemic, like the corridors' own counts, so they are scaled to the
    usage year as the corridors' vehicle-km are (model.py's road_vkm_factor), as the subways' transfers are scaled
    with their trips.
  - Vehicles to people: cars only (the Gardiner-DVP's truck share), at the corridors' car occupancy.
Each pair's transfers are also given by the corridor changed to (transfers_to): the subways' in the TTS's proportions,
the expressways' from the ramps that lead onto each corridor.
"""
import csv

from common import read_output, write_output

M = read_output("model")
FL = read_output("flow401")
ST = read_output("subway_trips")

OFF_RAMPS = (0.85, 1.0, 1.15)  # 401 -> DVP ramps as a share of the counted DVP -> 401 ramps (ASSUMPTION)
VIA_427 = (0.0, 0.05, 0.10)  # share of the Gardiner-427 ramps' traffic to or from the 401 east (ASSUMPTION)
GARDINER_427 = ("371728", "578786")  # Gardiner W -> 427 N (2001), 427 S -> Gardiner E (2005): count_id
TO_401_427 = "371728"  # the Gardiner-427 ramp whose traffic, where it uses the 401, goes on to it


def main():
    # ---- subways
    # 2019's station usage scaled to the usage year (model.py's subway passengers)
    series = M["usage_year"]["series"]
    # subway_trips.py runs before model.py, so it keeps its own copy of the TTC's annual subway passengers (for one of
    # its trip-length alternatives): it must be model.py's
    for y, v in ST["usage_base"]["annual_passengers"].items():
        assert series[y]["subway"] == v, f"subway_trips.py's annual passengers for {y} are not model.py's"
    k_year = series[str(M["usage_year"]["year"])]["subway"] / series["2019"]["subway"]
    line_trips = sum(ST[k]["weekday_trips"] for k in ("l1", "l2")) * k_year
    sub_transfers = [x * k_year for x in ST["transfers"]["weekday"]]  # low, central, high
    # ---- expressways
    dvp_on = sum(r["day_2016"] for r in FL["ramps"] if r["ic"] == "Hwy 404" and r["kind"] == "on")
    g427, g427_to_401 = 0.0, 0.0
    for r in csv.DictReader(open("sources/hourly/toronto-svc-summary-expressways.csv", encoding="utf-8")):
        if r["count_id"] in GARDINER_427:
            g427 += float(r["avg_weekday_daily_vol"])
            if r["count_id"] == TO_401_427:
                g427_to_401 += float(r["avg_weekday_daily_vol"])
    G = M["gdvp"]
    # people in cars per pre-pandemic vehicle on the ramps, in the usage year: its traffic ÷ pre-pandemic (the factor
    # on the corridors' vehicle-km, so transfers and trips are of the same year), cars only, at its occupancy
    road_year = M["usage_year"]["road_vkm_factor"]
    people = road_year * G["occupancy"] * (1 - G["truck_share"])
    veh = [dvp_on * (1 + o) + g427 * v for o, v in zip(OFF_RAMPS, VIA_427)]
    exp_transfers = [x * people for x in veh]
    exp_trips = M["h401"]["weekday_trips"] + M["gdvp"]["weekday_trips"]
    # by the corridor changed to: onto the 401, the counted DVP ramps and the Gardiner's ramp to the 427 north; onto
    # the Gardiner-DVP, the assumed reverse ramps and the 427's ramp to the Gardiner east (low, central, high)
    exp_to = {"h401": [(dvp_on + g427_to_401 * v) * people for v in VIA_427],
              "gdvp": [(dvp_on * o + (g427 - g427_to_401) * v) * people for o, v in zip(OFF_RAMPS, VIA_427)]}

    out = {"subways": {"weekday_trips": line_trips, "transfers": sub_transfers,
                       "weekday_trips_by": {k: ST[k]["weekday_trips"] * k_year for k in ("l1", "l2")},
                       "transfers_to": {k: [x * k_year for x in v] for k, v in ST["transfers"]["weekday_to"].items()},
                       "year_vs_2019": k_year},
           "expressways": {"weekday_trips": exp_trips, "transfers": exp_transfers, "dvp_on_2016": dvp_on,
                           "weekday_trips_by": {k: M[k]["weekday_trips"] for k in ("h401", "gdvp")},
                           "transfers_to": exp_to,
                           "gardiner_427": g427, "people_per_vehicle": people / road_year,
                           "year_vs_counts": road_year,
                           "off_ramps_assumed": list(OFF_RAMPS), "via_427_assumed": list(VIA_427)}}
    for mode, keys, trips_key in (("subways", ("l1", "l2"), "boardings_M"), ("expressways", ("h401", "gdvp"), "car_trips_M")):
        o = out[mode]
        share = [1 - t / o["weekday_trips"] for t in o["transfers"]]  # journeys ÷ trips, low-high transfers
        trips = sum(M[k][trips_key] for k in keys)
        pkm = sum(M[k]["pkm_M"] / 1000 if mode == "subways" else M[k]["car_pkm_B"] for k in keys)
        o.update({"share": share, "factor": [1 / x for x in share], "trips_M": trips,
                  "journeys_M": [trips * x for x in share], "trip_km": pkm * 1000 / trips,
                  "journey_km": [pkm * 1000 / (trips * x) for x in share]})
        print(f"{mode:11s} transfers {o['transfers'][1]:,.0f} a weekday ({o['transfers'][0]:,.0f}-"
              f"{o['transfers'][2]:,.0f}) of {o['weekday_trips']:,.0f} trips: journeys = {share[1]:.1%} of trips "
              f"({share[2]:.1%}-{share[0]:.1%}); per-trip figures x{1 / share[1]:.2f}; "
              f"average {o['trip_km']:.1f} -> {o['journey_km'][1]:.1f} km")
    write_output("linked_trips", out, doc=__doc__, reads=["model", "flow401", "subway_trips", "sources/hourly/"])


if __name__ == "__main__":
    main()
