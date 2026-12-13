"""Policing and fire response on each corridor, and who pays for it.

No police service publishes what it spends on one road or one subway line, so each figure is scaled from a cost that
is published:
  - Expressways: the 407 ETR pays the OPP "over $8 million annually" for a detachment of "over 30 officers" that
    polices its 108 km (407 ETR, January 2026). Divided by the 407's vehicle-km (2,657.9 million in 2024, the latest
    year's, 407 International's 2024 results), this is a cost per vehicle-km, applied to each expressway's
    vehicle-km (central). The 407's figure is a minimum ("over $8 million" for "over 30 officers"), so the central
    figure is built on a floor: the detachment's cost, and with it the rate, may be higher. The 401 and the Gardiner-DVP carry far more traffic on each km than the 407 (about 118 and
    37 million vehicle-km a km a year against 25), and a detachment's size may follow the length it patrols rather
    than the traffic: the same cost per km of route, applied to each expressway's length, is the low end. The 407
    reports a collision rate 60% below the other 400-series highways, so if police time follows collisions rather
    than traffic, the 401 and the Gardiner-DVP need 1 / 0.4 = 2.5 times the central figure (high).
    The OPP polices the 401 and is paid by the Province (Solicitor General), not from MTO's highway budget. The
    Toronto Police polices the Gardiner-DVP and is paid by the City, until the Province takes the roads over in
    fall 2027.
  - Subways: the TTC's Special Constables (2024 budget $27.4 M; 30,355 of their 35,484 calls in 2024 were on the
    subway), paid from the TTC's operating budget. Policing is left out of all four corridors' totals, so model.py
    takes them out of the subway's operating cost and they are counted here, split between the lines like operating
    cost (in the low, central and high figures alike). The Toronto Police's own work in the subway is added to them.
    Its upper bound is the subway's share of the major crimes reported in Toronto (stations, trains and tunnels; TPS
    Major Crime Indicators) applied to the Service's 2024 budget for response and patrol and for investigations. The
    share is the usage year's: 2024's (2.1%) from 2022 on, 2019's (1.4%) before, the two years extracted. Some of
    that crime would happen elsewhere without the subway, so the central figure is half the bound. The low end is
    the eight Neighbourhood Community Officers the Service has dedicated to Line 1 (Union to Eglinton) since
    November 2025 (TPS news release, 1 December 2025), at the Service's 2024 gross budget per approved position;
    Line 2 has none, so its low end is zero.
  - Fire: Toronto Fire's vehicle collision and extrication calls whose location names the 401, the Gardiner or the
    DVP (ramps included; Gardiner Rd, a street, left out), and its subway fire and rescue calls, a year over
    2023-2025, at Toronto Fire's average gross cost per emergency incident (2024 budget: $540.4 M, 182,745
    incidents). Three in ten of the expressway calls were dispatched as street collisions, at the crossings where
    ramps meet the streets, and may not be the expressway's: the calls dispatched as highway collisions alone are
    the low end. The 401's calls cover all of the 401 in Toronto and are cut to the segment by its share of that
    stretch's vehicle-km (MTO's 2019 figures for both; collisions.py).
  - Paramedics are in the health-care cost of collisions (collisions.py), whose costs per case include ambulances.
Per trip: expressway costs are shared between cars and trucks by vehicle-km and the cars' share is divided by car
occupants' trips; subway costs (the Special Constables', the Toronto Police's and Toronto Fire's alike) are shared
between the lines like operating cost, which leaves Line 4 its share, and divided by each line's boardings.
"""
import csv
import re
from collections import Counter

from collisions import h401_segment_vkm, toronto_ph_vkm
from common import SC_BUDGET, SC_CALLS, SC_SUBWAY, TRIPS_PER_RIDER_YEAR, USAGE_YEAR, read_output, to_base, write_output

# 407 ETR and its OPP detachment
ETR_OPP = 8_000_000  # "over $8 million annually" (news release, 9 Jan 2026), 2025 $
ETR_VKM = 2_657_871e3  # 407 International, 2024 results (the latest year's; as ramps.py)
ETR_VKM_2019 = 2_741_564e3  # 407 International, 2019 results (for comparison)
ETR_KM = 108
ETR_COLLISION_FACTOR = 1 / (1 - 0.60)  # "60% lower collision rate than other 400-series highways"
# The expressways' lengths (as model.py's segments_km; main() checks them against its output)
ROUTE_KM = {"h401": 27.0, "gdvp": 33.0}

# Toronto Police Service, 2024 gross operating budget by service (2024 Program Summary), 2024 $
TPS_RESPONSE = 563_935_100  # 9-1-1 Response & Patrol (Program Summary: $563.9 M)
TPS_INVESTIGATIONS = 462_169_200  # Investigations & Victim Support
SUBWAY_LOCATIONS = ("Ttc Subway Station", "Ttc Subway Train", "Ttc Subway Tunnel / Outdoor Tracks")
TPS_SUBWAY_CENTRAL = 0.5  # assumed: half of the subway's share of major crimes is police work the subway adds
TPS_GROSS = 1_361_499_800  # 2024 gross operating budget (Program Summary, Table 1)
TPS_POSITIONS = 8_098  # 2024 approved positions, uniform and civilian
TPS_NCO_LINE1 = 8  # Neighbourhood Community Officers dedicated to Line 1 since November 2025 (news release 64697)
# The usage year (model.py's; its default when none is set; main() checks it) and the year of major crimes used for
# it, of the two extracted.
DEFAULT_YEAR = 2024
MCI_YEARS = ("2019", "2024")


def mci_year(year=None):
    year = year or (int(USAGE_YEAR) if USAGE_YEAR else DEFAULT_YEAR)
    return "2024" if year >= 2022 else "2019"


# Toronto Fire Services, 2024 budget notes
TFS_GROSS = 540_360_000
TFS_INCIDENTS = 182_745
TFS_YEARS = ("2023", "2024", "2025")
NOT_THE_GARDINER = re.compile(r"\bGardiner Rd\b")  # a street off Eglinton Ave W, not the expressway


def rates():
    """Everything that does not depend on how much each corridor is used (report dollars). model.py calls this, road()
    and subway() to put police and fire in each corridor's total; main() uses them for the report's tables."""
    f24 = to_base(2024)
    opp = ETR_OPP * to_base(2025)
    per_vkm, per_km = opp / ETR_VKM, opp / ETR_KM
    per_incident = TFS_GROSS / TFS_INCIDENTS * f24
    # Fire calls a year, 2023-2025: all of them, and those dispatched as highway collisions ("... - Highway")
    calls, calls_hw = Counter(), Counter()
    for r in csv.DictReader(open("sources/opendata/tfs-corridor-incidents-2023-2025.csv", encoding="utf-8")):
        if r["TFS_Alarm_Time"][:4] not in TFS_YEARS:
            continue
        if r["road"] == "Gardiner" and NOT_THE_GARDINER.search(r["Intersection"]):
            continue
        calls[r["road"]] += 1 / len(TFS_YEARS)
        if "Highway" in r["Initial_CAD_Event_Type"]:
            calls_hw[r["road"]] += 1 / len(TFS_YEARS)
    # the 401 segment's share of the 401's vehicle-km inside Toronto, both from MTO's 2019 figures
    vkm_401_toronto = toronto_ph_vkm(only="401")[2019]
    seg_401_share = h401_segment_vkm(2019) / vkm_401_toronto
    # Major crimes in the subway
    mci = Counter()
    for r in csv.DictReader(open("sources/opendata/tps-mci-by-location-2019-2024.csv", encoding="utf-8")):
        mci[(r["year"], "all")] += int(r["n"])
        if r["LOCATION_TYPE"] in SUBWAY_LOCATIONS:
            mci[(r["year"], "subway")] += int(r["n"])
    mci_share = {y: mci[(y, "subway")] / mci[(y, "all")] for y in MCI_YEARS}
    tps_subway_max = mci_share[mci_year()] * (TPS_RESPONSE + TPS_INVESTIGATIONS) * f24
    tps_per_position = TPS_GROSS / TPS_POSITIONS * f24
    return {"f24": f24, "per_vkm": per_vkm, "per_km": per_km, "per_incident": per_incident, "calls": calls,
            "calls_hw": calls_hw, "vkm_401_toronto": vkm_401_toronto, "seg_401_share": seg_401_share, "mci": mci,
            "mci_share": mci_share, "mci_year": mci_year(), "tps_subway_max": tps_subway_max,
            "tps_per_position": tps_per_position, "tps_nco_line1": TPS_NCO_LINE1 * tps_per_position}


def _per(police, fire, trips, car=1.0, fire_low=None):
    """police: (low, central, high) a year; fire: central (and high) a year, fire_low: its low end."""
    fires = [fire if fire_low is None else fire_low, fire, fire]
    per_trip = {"police": [p * car / trips for p in police], "fire": [f * car / trips for f in fires],
                "total": [(p + f) * car / trips for p, f in zip(police, fires)]}
    return {"police_M": [p / 1e6 for p in police], "fire_M": fire / 1e6, "fire_range_M": [f / 1e6 for f in fires],
            "fire_calls": None, "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()}}


def road(key, X, R):
    """A road's police and fire a year (low, central, high police). X: its use (vkm_B, car_vkm_B, car_trips_M)."""
    v = X["vkm_B"] * 1e9
    seg = R["seg_401_share"] if key == "h401" else 1.0  # the 401's calls cut to the segment
    roads = ("401",) if key == "h401" else ("Gardiner", "DVP")
    calls = sum(R["calls"][r] for r in roads) * seg
    calls_low = sum(R["calls_hw"][r] for r in roads) * seg
    by_vkm, by_km = R["per_vkm"] * v, R["per_km"] * ROUTE_KM[key]
    o = _per([min(by_km, by_vkm), by_vkm, by_vkm * ETR_COLLISION_FACTOR], calls * R["per_incident"],
             X["car_trips_M"] * 1e6, car=X["car_vkm_B"] / X["vkm_B"], fire_low=calls_low * R["per_incident"])
    o["fire_calls"] = calls
    o["fire_calls_low"] = calls_low
    o["police_by_km_M"] = by_km / 1e6
    o["seg_share"] = seg if key == "h401" else None
    return o


def subway(key, X, share, sc, R):
    """A line's police and fire a year. X: its use (boardings_M); sc: its Special Constables (report dollars, as
    model.py takes them out of its operating cost). The Toronto Police's and Toronto Fire's work in the subway is
    shared between the lines as the Special Constables are, by operating cost, which leaves Line 4 its share: the
    line's share is sc over the subway's Special Constables. (share, its share of the two lines' boardings, is used
    only where sc is zero.)"""
    sc_subway = SC_SUBWAY * R["f24"]
    share = sc / sc_subway if sc > 0 else share
    low = R["tps_nco_line1"] if key == "l1" else 0.0
    tps = [low, max(low, R["tps_subway_max"] * TPS_SUBWAY_CENTRAL * share), max(low, R["tps_subway_max"] * share)]
    trips = X["boardings_M"] * 1e6
    o = _per([sc + x for x in tps], R["calls"]["subway"] * share * R["per_incident"], trips)
    o["fire_calls"] = R["calls"]["subway"] * share
    o["line_share"] = share
    o["tps_M"] = [x / 1e6 for x in tps]
    o["tps_per_trip"] = [x / trips for x in tps]
    o["special_constables_M"] = sc / 1e6
    o["special_constables_per_trip"] = sc / trips
    return o


def main():
    m = read_output("model")
    cl = read_output("collisions")
    assert USAGE_YEAR or m["usage_year"]["year"] == DEFAULT_YEAR, "policing.py's DEFAULT_YEAR is not model.py's"
    assert all(abs(m[k]["route_km"] - km) < 1e-6 for k, km in ROUTE_KM.items()), "policing.py's ROUTE_KM is not model.py's"
    R = rates()
    y = R["mci_year"]
    out = {"per_1000_vkm_407": R["per_vkm"] * 1000, "per_km_407": R["per_km"],
           "vkm_per_km_M": {"etr407": ETR_VKM / ETR_KM / 1e6,
                            **{k: m[k]["vkm_B"] * 1e3 / km for k, km in ROUTE_KM.items()}},
           "collision_factor": ETR_COLLISION_FACTOR,
           "fire_per_incident": R["per_incident"],
           "mci_year": int(y), "mci_subway_share_used": R["mci_share"][y],
           "mci_subway_share": R["mci_share"], "mci_subway": {y_: R["mci"][(y_, "subway")] for y_ in MCI_YEARS},
           "mci_all": {y_: R["mci"][(y_, "all")] for y_ in MCI_YEARS}}
    for key in ("h401", "gdvp"):
        out[key] = road(key, m[key], R)
        out[key]["collisions"] = cl[key]["collisions"]
    out["seg_401_share"] = out["h401"]["seg_share"]
    for key in ("l1", "l2"):
        out[key] = subway(key, m[key], m[key]["share_of_subway"], m[key]["special_constables_M"] * 1e6, R)
    roads_calls = sum(R["calls"][r] for r in ("401", "Gardiner", "DVP"))
    out["fire_calls"] = {"h401": out["h401"]["fire_calls"], "gdvp": out["gdvp"]["fire_calls"],
                         "subway": R["calls"]["subway"], "lines_1_2": out["l1"]["fire_calls"] + out["l2"]["fire_calls"],
                         "h401_low": out["h401"]["fire_calls_low"], "gdvp_low": out["gdvp"]["fire_calls_low"],
                         "street_share": 1 - sum(R["calls_hw"][r] for r in ("401", "Gardiner", "DVP")) / roads_calls}
    sc_subway = SC_BUDGET * R["f24"] * SC_CALLS["subway"] / SC_CALLS["total"]
    out["subway"] = {"special_constables_M": sc_subway / 1e6, "special_constables_budget_M": SC_BUDGET * R["f24"] / 1e6,
                     "special_constables_subway_share": SC_CALLS["subway"] / SC_CALLS["total"],
                     "lines_1_2_share": out["l1"]["line_share"] + out["l2"]["line_share"],
                     "tps_max_M": R["tps_subway_max"] / 1e6,
                     "tps_budget_M": (TPS_RESPONSE + TPS_INVESTIGATIONS) * R["f24"] / 1e6,
                     "tps_nco_line1": TPS_NCO_LINE1, "tps_per_position": R["tps_per_position"],
                     "tps_nco_line1_M": R["tps_nco_line1"] / 1e6}

    for key in ("l1", "l2", "h401", "gdvp"):
        o = out[key]
        pt = o["per_trip"]
        print(f"{key:5s} police ${o['police_M'][1]:5.1f} M ({o['police_M'][0]:.1f}-{o['police_M'][2]:.1f}), "
              f"fire ${o['fire_M']:.2f} M ({o['fire_calls']:.0f} calls; low ${o['fire_range_M'][0]:.2f} M); per trip "
              f"police {pt['police'][1] * 100:.1f}¢ ({pt['police'][0] * 100:.1f}-{pt['police'][2] * 100:.1f}), "
              f"fire {pt['fire'][1] * 100:.2f}¢, per rider-year ${o['per_ry']['total'][1]:.0f}")
    print(f"407 OPP ${R['per_vkm'] * 1000:.2f} per 1,000 vkm, ${R['per_km']:,.0f} per km; fire ${R['per_incident']:,.0f} "
          f"per incident; 401 segment {out['seg_401_share']:.0%} of the 401's Toronto vkm; subway MCI share "
          f"{R['mci_share']} (used: {y}); Special Constables on the subway ${sc_subway / 1e6:.1f} M; TPS subway bound "
          f"${R['tps_subway_max'] / 1e6:.1f} M")
    write_output("policing", out, doc=__doc__, reads=["model", "collisions", "sources/opendata/"])


if __name__ == "__main__":
    main()
