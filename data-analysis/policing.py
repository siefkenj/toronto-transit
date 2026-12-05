"""Policing and fire response on each corridor, and who pays for it.

No police service publishes what it spends on one road or one subway line, so each figure is scaled from a cost that
is published:
  - Expressways: the 407 ETR pays the OPP "over $8 million annually" for a detachment of "over 30 officers" that
    polices its 108 km (407 ETR, January 2026). Divided by the 407's vehicle-km (2,741.6 million in 2019, 407
    International's 2019 results), this is a cost per vehicle-km, applied to each expressway's vehicle-km (central).
    The 407 reports a collision rate 60% below the other 400-series highways, so if police time follows collisions
    rather than traffic, the 401 and the Gardiner-DVP need 1 / 0.4 = 2.5 times as much (high). The 407's figure is
    a floor ("over"), so the low end equals the central one.
    The OPP polices the 401 and is paid by the Province (Solicitor General), not from MTO's highway budget. The
    Toronto Police polices the Gardiner-DVP and is paid by the City, until the Province takes the roads over in
    fall 2027.
  - Subways: the TTC's Special Constables (2024 budget $27.4 M; 30,355 of their 35,484 calls in 2024 were on the
    subway) are paid from the TTC's operating budget, which the report already counts. The Toronto Police's own work
    in the subway is not. Its upper bound is the subway's share of the major crimes reported in Toronto in 2019
    (stations, trains and tunnels; TPS Major Crime Indicators) applied to the Service's 2024 budget for response and
    patrol and for investigations. Some of that crime would happen elsewhere without the subway, so the low end is
    zero and the central figure half the bound.
  - Fire: Toronto Fire's vehicle collision and extrication calls whose location names the 401, the Gardiner or the
    DVP (ramps included), and its subway fire and rescue calls, a year over 2023-2025, at Toronto Fire's average
    gross cost per emergency incident (2024 budget: $540.4 M, 182,745 incidents). The 401's calls cover all of the
    401 in Toronto and are scaled to the segment by vehicle-km.
  - Paramedics are in the health-care cost of collisions (collisions.py) as the public share of ambulance trips.
Per trip: expressway costs are shared between cars and trucks by vehicle-km and the cars' share is divided by car
occupants' trips; subway costs are shared between the lines by boardings and divided by them.
"""
import csv
from collections import Counter

from common import read_output, to_base, write_output

# 407 ETR and its OPP detachment
ETR_OPP = 8_000_000  # "over $8 million annually" (news release, 9 Jan 2026), 2025 $
ETR_VKM_2019 = 2_741_564e3  # 407 International, 2019 results
ETR_COLLISION_FACTOR = 1 / (1 - 0.60)  # "60% lower collision rate than other 400-series highways"

# Toronto Police Service, 2024 gross operating budget by service (2024 Program Summary), 2024 $
TPS_RESPONSE = 563_935_100  # 9-1-1 Response & Patrol (Program Summary: $563.9 M)
TPS_INVESTIGATIONS = 462_169_200  # Investigations & Victim Support
SUBWAY_LOCATIONS = ("Ttc Subway Station", "Ttc Subway Train", "Ttc Subway Tunnel / Outdoor Tracks")
TPS_SUBWAY_CENTRAL = 0.5  # assumed: half of the subway's share of major crimes is police work the subway adds

# TTC Special Constable Service, 2024
SC_BUDGET = 27_400_000  # 2024 operating budget, 2024 $
SC_CALLS = {"subway": 30_355, "total": 35_484}

# Toronto Fire Services, 2024 budget notes
TFS_GROSS = 540_360_000
TFS_INCIDENTS = 182_745
TFS_YEARS = ("2023", "2024", "2025")


def main():
    m = read_output("model")
    cl = read_output("collisions")
    f24 = to_base(2024)
    per_vkm = ETR_OPP * to_base(2025) / ETR_VKM_2019
    per_incident = TFS_GROSS / TFS_INCIDENTS * f24

    # Fire calls a year, 2023-2025
    calls = Counter()
    for r in csv.DictReader(open("sources/opendata/tfs-corridor-incidents-2023-2025.csv", encoding="utf-8")):
        if r["TFS_Alarm_Time"][:4] in TFS_YEARS:
            calls[r["road"]] += 1 / len(TFS_YEARS)
    vkm_401_toronto = sum(float(r["Length"]) * float(r["AADT"].replace(",", "")) * 365
                          for r in csv.DictReader(open("sources/opendata/mto-aadt-toronto-2015-2019.csv", encoding="utf-8"))
                          if r["Year"] == "2019" and r["Hwy No"] == "401")
    seg_401 = min(1.0, m["h401"]["vkm_B"] * 1e9 / vkm_401_toronto)
    fire_calls = {"h401": calls["401"] * seg_401, "gdvp": calls["Gardiner"] + calls["DVP"], "subway": calls["subway"]}

    # Major crimes in the subway, 2019
    mci = Counter()
    for r in csv.DictReader(open("sources/opendata/tps-mci-by-location-2019-2024.csv", encoding="utf-8")):
        mci[(r["year"], "all")] += int(r["n"])
        if r["LOCATION_TYPE"] in SUBWAY_LOCATIONS:
            mci[(r["year"], "subway")] += int(r["n"])
    mci_share = {y: mci[(y, "subway")] / mci[(y, "all")] for y in ("2019", "2024")}
    tps_subway_max = mci_share["2019"] * (TPS_RESPONSE + TPS_INVESTIGATIONS) * f24

    out = {"per_1000_vkm_407": per_vkm * 1000, "collision_factor": ETR_COLLISION_FACTOR,
           "fire_per_incident": per_incident, "fire_calls": fire_calls, "seg_401_share": seg_401,
           "mci_subway_share": mci_share, "mci_subway": {y: mci[(y, "subway")] for y in ("2019", "2024")},
           "mci_all": {y: mci[(y, "all")] for y in ("2019", "2024")}}

    def per(key, police, fire, car=1.0, trips=None):
        trips = trips or m[key]["car_trips_M"] * 1e6
        per_trip = {"police": [p * car / trips for p in police], "fire": [fire * car / trips] * 3,
                    "total": [(p + fire) * car / trips for p in police]}
        return {"police_M": [p / 1e6 for p in police], "fire_M": fire / 1e6, "fire_calls": None,
                "per_trip": per_trip,
                "per_ry": {k: [x * m["rider_year_trips"] for x in vs] for k, vs in per_trip.items()}}

    for key in ("h401", "gdvp"):
        X = m[key]
        base = per_vkm * X["vkm_B"] * 1e9
        o = per(key, [base, base, base * ETR_COLLISION_FACTOR], fire_calls[key] * per_incident,
                car=X["car_vkm_B"] / X["vkm_B"])
        o["fire_calls"] = fire_calls[key]
        o["collisions"] = cl[key]["collisions"]
        out[key] = o

    b = {k: m[k]["boardings_M"] for k in ("l1", "l2")}
    sc_subway = SC_BUDGET * f24 * SC_CALLS["subway"] / SC_CALLS["total"]
    for key in ("l1", "l2"):
        share = b[key] / sum(b.values())
        o = per(key, [0, tps_subway_max * TPS_SUBWAY_CENTRAL * share, tps_subway_max * share],
                fire_calls["subway"] * share * per_incident, trips=b[key] * 1e6)
        o["fire_calls"] = fire_calls["subway"] * share
        o["special_constables_M"] = sc_subway * share / 1e6
        o["special_constables_per_trip"] = sc_subway * share / (b[key] * 1e6)
        out[key] = o
    out["subway"] = {"special_constables_M": sc_subway / 1e6, "special_constables_budget_M": SC_BUDGET * f24 / 1e6,
                     "special_constables_subway_share": SC_CALLS["subway"] / SC_CALLS["total"],
                     "tps_max_M": tps_subway_max / 1e6, "tps_budget_M": (TPS_RESPONSE + TPS_INVESTIGATIONS) * f24 / 1e6}

    for key in ("l1", "l2", "h401", "gdvp"):
        o = out[key]
        pt = o["per_trip"]
        print(f"{key:5s} police ${o['police_M'][1]:5.1f} M ({o['police_M'][0]:.1f}-{o['police_M'][2]:.1f}), "
              f"fire ${o['fire_M']:.2f} M ({o['fire_calls']:.0f} calls); per trip police {pt['police'][1] * 100:.1f}¢ "
              f"({pt['police'][0] * 100:.1f}-{pt['police'][2] * 100:.1f}), fire {pt['fire'][1] * 100:.2f}¢, "
              f"per rider-year ${o['per_ry']['total'][1]:.0f}")
    print(f"407 OPP ${per_vkm * 1000:.2f} per 1,000 vkm; fire ${per_incident:,.0f} per incident; 401 segment "
          f"{seg_401:.0%} of the 401's Toronto vkm; subway MCI share {mci_share}; Special Constables on the subway "
          f"${sc_subway / 1e6:.1f} M; TPS subway bound ${tps_subway_max / 1e6:.1f} M")
    write_output("policing", out, doc=__doc__, reads=["model", "collisions", "sources/opendata/"])


if __name__ == "__main__":
    main()
