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
    subway), paid from the TTC's operating budget. Policing is left out of all four corridors' totals, so model.py
    takes them out of the subway's operating cost and they are counted here, split between the lines like operating
    cost (in the low, central and high figures alike). The Toronto Police's own work in the subway is added to them.
    Its upper bound is the subway's share of the major crimes reported in Toronto in 2019 (stations, trains and
    tunnels; TPS Major Crime Indicators) applied to the Service's 2024 budget for response and patrol and for
    investigations. Some of that crime would happen elsewhere without the subway, so the central figure is half the
    bound. The low end is the eight Neighbourhood Community Officers the Service has dedicated to Line 1 (Union to
    Eglinton) since November 2025 (TPS news release, 1 December 2025), at the Service's 2024 gross budget per
    approved position; Line 2 has none, so its low end is zero.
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

from common import SC_BUDGET, SC_CALLS, TRIPS_PER_RIDER_YEAR, read_output, to_base, write_output

# 407 ETR and its OPP detachment
ETR_OPP = 8_000_000  # "over $8 million annually" (news release, 9 Jan 2026), 2025 $
ETR_VKM_2019 = 2_741_564e3  # 407 International, 2019 results
ETR_COLLISION_FACTOR = 1 / (1 - 0.60)  # "60% lower collision rate than other 400-series highways"

# Toronto Police Service, 2024 gross operating budget by service (2024 Program Summary), 2024 $
TPS_RESPONSE = 563_935_100  # 9-1-1 Response & Patrol (Program Summary: $563.9 M)
TPS_INVESTIGATIONS = 462_169_200  # Investigations & Victim Support
SUBWAY_LOCATIONS = ("Ttc Subway Station", "Ttc Subway Train", "Ttc Subway Tunnel / Outdoor Tracks")
TPS_SUBWAY_CENTRAL = 0.5  # assumed: half of the subway's share of major crimes is police work the subway adds
TPS_GROSS = 1_361_499_800  # 2024 gross operating budget (Program Summary, Table 1)
TPS_POSITIONS = 8_098  # 2024 approved positions, uniform and civilian
TPS_NCO_LINE1 = 8  # Neighbourhood Community Officers dedicated to Line 1 since November 2025 (news release 64697)

# Toronto Fire Services, 2024 budget notes
TFS_GROSS = 540_360_000
TFS_INCIDENTS = 182_745
TFS_YEARS = ("2023", "2024", "2025")


def rates():
    """Everything that does not depend on how much each corridor is used (report dollars). model.py calls this, road()
    and subway() to put police and fire in each corridor's total; main() uses them for the report's tables."""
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
    # Major crimes in the subway, 2019
    mci = Counter()
    for r in csv.DictReader(open("sources/opendata/tps-mci-by-location-2019-2024.csv", encoding="utf-8")):
        mci[(r["year"], "all")] += int(r["n"])
        if r["LOCATION_TYPE"] in SUBWAY_LOCATIONS:
            mci[(r["year"], "subway")] += int(r["n"])
    mci_share = {y: mci[(y, "subway")] / mci[(y, "all")] for y in ("2019", "2024")}
    tps_subway_max = mci_share["2019"] * (TPS_RESPONSE + TPS_INVESTIGATIONS) * f24
    tps_per_position = TPS_GROSS / TPS_POSITIONS * f24
    return {"f24": f24, "per_vkm": per_vkm, "per_incident": per_incident, "calls": calls,
            "vkm_401_toronto": vkm_401_toronto, "mci": mci, "mci_share": mci_share, "tps_subway_max": tps_subway_max,
            "tps_per_position": tps_per_position, "tps_nco_line1": TPS_NCO_LINE1 * tps_per_position}


def _per(police, fire, trips, car=1.0):
    per_trip = {"police": [p * car / trips for p in police], "fire": [fire * car / trips] * 3,
                "total": [(p + fire) * car / trips for p in police]}
    return {"police_M": [p / 1e6 for p in police], "fire_M": fire / 1e6, "fire_calls": None, "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()}}


def road(key, X, R):
    """A road's police and fire a year (low, central, high police). X: its use (vkm_B, car_vkm_B, car_trips_M)."""
    v = X["vkm_B"] * 1e9
    if key == "h401":
        calls = R["calls"]["401"] * min(1.0, v / R["vkm_401_toronto"])  # the 401's calls cut to the segment
    else:
        calls = R["calls"]["Gardiner"] + R["calls"]["DVP"]
    base = R["per_vkm"] * v
    o = _per([base, base, base * ETR_COLLISION_FACTOR], calls * R["per_incident"], X["car_trips_M"] * 1e6,
             car=X["car_vkm_B"] / X["vkm_B"])
    o["fire_calls"] = calls
    o["seg_share"] = min(1.0, v / R["vkm_401_toronto"]) if key == "h401" else None
    return o


def subway(key, X, share, sc, R):
    """A line's police and fire a year. X: its use (boardings_M); share: its share of the two lines' boardings;
    sc: its Special Constables (report dollars, as model.py takes them out of its operating cost)."""
    low = R["tps_nco_line1"] if key == "l1" else 0.0
    tps = [low, max(low, R["tps_subway_max"] * TPS_SUBWAY_CENTRAL * share), max(low, R["tps_subway_max"] * share)]
    trips = X["boardings_M"] * 1e6
    o = _per([sc + x for x in tps], R["calls"]["subway"] * share * R["per_incident"], trips)
    o["fire_calls"] = R["calls"]["subway"] * share
    o["tps_M"] = [x / 1e6 for x in tps]
    o["tps_per_trip"] = [x / trips for x in tps]
    o["special_constables_M"] = sc / 1e6
    o["special_constables_per_trip"] = sc / trips
    return o


def main():
    m = read_output("model")
    cl = read_output("collisions")
    R = rates()
    out = {"per_1000_vkm_407": R["per_vkm"] * 1000, "collision_factor": ETR_COLLISION_FACTOR,
           "fire_per_incident": R["per_incident"],
           "mci_subway_share": R["mci_share"], "mci_subway": {y: R["mci"][(y, "subway")] for y in ("2019", "2024")},
           "mci_all": {y: R["mci"][(y, "all")] for y in ("2019", "2024")}}
    for key in ("h401", "gdvp"):
        out[key] = road(key, m[key], R)
        out[key]["collisions"] = cl[key]["collisions"]
    out["seg_401_share"] = out["h401"]["seg_share"]
    b = {k: m[k]["boardings_M"] for k in ("l1", "l2")}
    for key in ("l1", "l2"):
        out[key] = subway(key, m[key], b[key] / sum(b.values()), m[key]["special_constables_M"] * 1e6, R)
    out["fire_calls"] = {"h401": out["h401"]["fire_calls"], "gdvp": out["gdvp"]["fire_calls"],
                         "subway": R["calls"]["subway"]}
    sc_subway = SC_BUDGET * R["f24"] * SC_CALLS["subway"] / SC_CALLS["total"]
    out["subway"] = {"special_constables_M": sc_subway / 1e6, "special_constables_budget_M": SC_BUDGET * R["f24"] / 1e6,
                     "special_constables_subway_share": SC_CALLS["subway"] / SC_CALLS["total"],
                     "tps_max_M": R["tps_subway_max"] / 1e6,
                     "tps_budget_M": (TPS_RESPONSE + TPS_INVESTIGATIONS) * R["f24"] / 1e6,
                     "tps_nco_line1": TPS_NCO_LINE1, "tps_per_position": R["tps_per_position"],
                     "tps_nco_line1_M": R["tps_nco_line1"] / 1e6}

    for key in ("l1", "l2", "h401", "gdvp"):
        o = out[key]
        pt = o["per_trip"]
        print(f"{key:5s} police ${o['police_M'][1]:5.1f} M ({o['police_M'][0]:.1f}-{o['police_M'][2]:.1f}), "
              f"fire ${o['fire_M']:.2f} M ({o['fire_calls']:.0f} calls); per trip police {pt['police'][1] * 100:.1f}¢ "
              f"({pt['police'][0] * 100:.1f}-{pt['police'][2] * 100:.1f}), fire {pt['fire'][1] * 100:.2f}¢, "
              f"per rider-year ${o['per_ry']['total'][1]:.0f}")
    print(f"407 OPP ${R['per_vkm'] * 1000:.2f} per 1,000 vkm; fire ${R['per_incident']:,.0f} per incident; 401 segment "
          f"{out['seg_401_share']:.0%} of the 401's Toronto vkm; subway MCI share {R['mci_share']}; Special Constables "
          f"on the subway ${sc_subway / 1e6:.1f} M; TPS subway bound ${R['tps_subway_max'] / 1e6:.1f} M")
    write_output("policing", out, doc=__doc__, reads=["model", "collisions", "sources/opendata/"])


if __name__ == "__main__":
    main()
