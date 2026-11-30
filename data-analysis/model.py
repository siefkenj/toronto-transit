"""Cost model: TTC Lines 1 and 2 vs. Highway 401 (Hwy 427 - Kennedy Rd) and the Gardiner-DVP, in 2026 CAD.

Computed in 2024 dollars (the year of the budgets and actuals) and converted to 2026 dollars on output (common.F).

Writes data-analysis/output/model.json, which report/toronto-transit-report.typ reads for every figure and chart.
Reads the congestion output (run congestion.py first) for road speeds. Source files referenced below live in sources/
(text in sources/text/). Run:  python3 data-analysis/model.py  (or data-analysis/run_all.py for everything)
"""
import csv
import json

from common import CPI_MONTHS, DOLLAR_YEAR, F, read_output, to_dollar_year, write_output

M = 1e6
TRIPS_PER_RIDER_YEAR = 480  # 2 trips x 240 workdays

# ---------------------------------------------------------------- CPI (Statistics Canada, 2002=100)
# sources/cpi-annual-statcan-via-bc.csv: StatCan annual all-items CPI, Canada column
CPI = {}
for row in csv.reader(open("sources/cpi-annual-statcan-via-bc.csv", encoding="utf-8-sig")):
    try:
        CPI[int(row[0].strip())] = float(row[2])
    except (ValueError, IndexError):
        pass

def to2024(year):
    return CPI[2024] / CPI[year]

# ---------------------------------------------------------------- TTC system inputs
# ttc-2024-boardings: subway boardings 2024; Nov-2024 weekday boardings by line
subway_boardings = 331.788 * M
all_boardings = 800.212 * M
wk = {"l1": 669e3, "l2": 438e3, "l4": 41e3}
# Usage is pre-pandemic for all four corridors, so that they are compared like for like: the road volumes come from
# 2015-2019 counts and 2016 occupancy, and 2024 subway ridership was still well below 2019's. Base case: 2019 subway
# ridership on the 2024 cost base. TTC Operating Statistics, "Passengers by Vehicle Mode" (linked trips assigned to the
# mode): subway trains 231,710,270 in 2019 (ttc-2019-conventional) vs. 181,270,209 in 2024 (ttc-2024-conventional);
# all modes 525,470,117 vs. 419,861,084. 2024 boardings are scaled by these ratios and the line split kept at 2024's.
# TTC service was at 97% of pre-pandemic levels in 2024 (ttc-2024-yearend-254429), so the 2024 costs carry 2019's
# riders without more service. Variant ("y2024"): 2024 ridership as counted.
SUBWAY_2019_VS_2024 = 231_710_270 / 181_270_209
ALL_2019_VS_2024 = 525_470_117 / 419_861_084

# ttc-2024-yearend-254429, Table 8 (TTC Conventional, 2024 actual, $M)
conv = dict(expenses=2336.4, fares=1019.3, ancillary=118.7, prov_new_deal=108.0, reserve=17.6)
conv_net_city = conv["expenses"] - conv["fares"] - conv["ancillary"] - conv["prov_new_deal"] - conv["reserve"]
pgt_operating = 91.6  # toronto-243004-gas-tax: PGT applied to TTC operating
city_own_operating = conv_net_city - pgt_operating
subway_share_of_opex = 0.36  # ASSUMPTION, range 0.32-0.40

nonfare_operating = conv["expenses"] - conv["fares"]
op_share = {
    "city": city_own_operating / nonfare_operating,
    "prov_pgt": pgt_operating / nonfare_operating,
    "prov_new_deal": conv["prov_new_deal"] / nonfare_operating,
    "other": (conv["ancillary"] + conv["reserve"]) / nonfare_operating,
}
# ttc-2024-budget-capital-plan Table 6 (2024-2033)
cap_share = {"city": 0.648, "prov": 0.116, "fed": 0.212, "other": 0.024}

subway_car_km = 81.363e6  # ttc-2024-conventional: subway kilometres operated (car-km)
# Surface land, measured (land.py): City parcel map for the roads, OpenStreetMap for the subways (yards, surface
# track, bus terminals). Gardiner-DVP = the two roads together.
_LAND = read_output("land")
LAND_HA = {k: _LAND["subways"][k]["total_ha"] for k in ("l1", "l2")}
LAND_HA["h401"] = {b: _LAND["roads"]["h401"][b] for b in ("central", "lo", "hi")}
LAND_HA["gdvp"] = {b: _LAND["roads"]["gardiner"][b] + _LAND["roads"]["dvp"][b] for b in ("central", "lo", "hi")}
LAND_DETAIL = {"roads": {k: {b: v[b] for b in ("central", "lo", "hi")} for k, v in _LAND["roads"].items()},
               "subways": {k: {f: v[f] for f in ("yards", "yards_ha", "surface_route_km", "bridge_route_km", "surface_ha",
                                                 "terminals_ha", "terminals_imputed_ha", "terminal_points")}
                           for k, v in _LAND["subways"].items()},
               "surface_width_m": _LAND["surface_width_m"]}

grid_g_per_kwh = 73  # taf-ontario-emissions-factors-2025: Ontario 2024 annual average 73 gCO2e/kWh

# ---------------------------------------------------------------- subway lines
# Historical construction segments: (label, opening year, nominal $, funding shares).
# Funding keys: riders (paid from TTC fare revenue), city (Metro/City/York Region), prov, fed.
LINES = {
    "l2": dict(
        name="Line 2", length_km=26.2, stations=31,
        trip_km=7.5,  # ASSUMPTION (not published); range 6-9
        opex_share=0.37,  # of subway opex: route-km 26.2/70.1 = 37.4%; boardings 38.2%
        segments=[
            # ttc-1966-annual-report: $200M for the 10-mile Bloor-Danforth-University project;
            # the 8-mile Keele-Woodbine section is allocated 8/10 of it (grade C)
            ("Keele–Woodbine (8/10 of the $200 M Bloor–Danforth–University project)", 1966, 160 * M, {"city": 0.85, "prov": 0.15}),
            ("Islington and Warden extensions", 1968, 77 * M, {"city": 0.75, "prov": 0.25}),
            ("Kipling and Kennedy extensions", 1980, 110 * M, {"city": 0.5, "prov": 0.5}),
        ],
        # 3 x $758M (cbc-line2-trains), 40-year life; split one-third each
        trains_cost=2.274e9, trains_split={"city": 1 / 3, "prov": 1 / 3, "fed": 1 / 3},
        # Hitachi contract $407.7M (munro-2026-07-hitachi); whole project ~0.8B ASSUMPTION; funded per TTC plan mix
        atc_cost=0.8e9, atc_split=None,
        other_sogr=180 * M,  # ASSUMPTION
        repl_cost=30e9,  # ASSUMPTION ~$1.15B/km
        land_ha=None,  # measured: land.py
        capacity=None,  # computed below from Line 1's load per car (the published 26,000 is riders)
        peak_riders=26000,  # wiki-line2: "almost 26,000 peak-hour riders" (2016)
        # TTC Service Summary Oct 2024, p.5: round trip 52.46 km; avg speed; combined interval (min)
        periods={"am": (30.0, 2 + 38 / 60), "midday": (28.6, 4 + 4 / 60), "pm": (30.0, 3 + 23 / 60), "late": (32.4, 5 + 23 / 60)},
        grades={"trains": "A", "atc": "C"},
    ),
    "l1": dict(
        name="Line 1", length_km=38.4, stations=38,
        trip_km=9.0,  # ASSUMPTION (not published); range 7-11
        opex_share=0.56,  # of subway opex: route-km 38.4/70.1 = 54.8%; boardings 58.3%
        segments=[
            # wiki-line1 / Canadian Encyclopedia: final cost $67M; financed from TTC revenue (1946 referendum)
            ("Yonge: Union–Eglinton", 1954, 67 * M, {"riders": 1.0}),
            # ttc-1966-annual-report: 2 of the 10 miles of the $200M Bloor-Danforth-University project
            ("University: Union–St George (2/10 of the $200 M project)", 1963, 40 * M, {"city": 1.0}),
            # wiki-yonge-ext-1974: $135M; Metro funded all but $17M, nearly half of it by Ontario
            ("Yonge: Eglinton–Finch", 1974, 135 * M, {"city": 0.55, "prov": 0.45}),
            # wiki-spadina-line: $215M (1978); $117M (1996)
            ("Spadina: St George–Wilson", 1978, 215 * M, {"city": 0.5, "prov": 0.5}),
            ("Wilson–Downsview (Sheppard West)", 1996, 117 * M, {"city": 0.25, "prov": 0.75}),
            # wiki-tysse: $3.2B; fed $697M, prov $870M, Toronto + York Region the rest
            ("Toronto–York Spadina extension to Vaughan", 2017, 3.2e9, {"fed": 697 / 3200, "prov": 870 / 3200, "city": 1 - 1567 / 3200}),
        ],
        # Toronto Rocket: 78 cars cost $236.7M in 2010 (fed 92.3 / prov 83.7 / city 60.7) -> 456 Line 1 cars
        trains_cost=456 * 236.7e6 / 78 * to2024(2010), trains_split={"fed": 92.3 / 236.7, "prov": 83.7 / 236.7, "city": 60.7 / 236.7},
        # wiki-line1: ATC $562.3M, $424M funded by Metrolinx (provincial); ~2018 dollars
        atc_cost=562.3e6 * to2024(2018), atc_split={"prov": 424 / 562.3, "city": 1 - 424 / 562.3},
        other_sogr=270 * M,  # ASSUMPTION (Line 1 share of subway state-of-good-repair)
        repl_cost=44e9,  # ASSUMPTION ~$1.15B/km
        land_ha=None,  # measured: land.py
        capacity=28000,  # wiki-line1: scheduled capacity 28,000/h
        # TTC Service Summary Oct 2024, p.5: round trip 76.78 km
        periods={"am": (29.2, 2 + 52 / 60), "midday": (29.7, 4 + 34 / 60), "pm": (29.2, 2 + 59 / 60), "late": (29.7, 6.0)},
        grades={"trains": "B", "atc": "A"},
    ),
}

def per_ry(x, boardings):
    return x / boardings * TRIPS_PER_RIDER_YEAR

# Line 2's capacity. Its published "almost 26,000" counts peak-hour riders, not capacity. Its capacity is its a.m.-peak
# trains an hour × 6 cars × the people per car of Line 1's scheduled capacity (28,000 ÷ Line 1's a.m.-peak trains an hour
# ÷ 6). ASSUMPTION: Line 2's T1 cars hold as many as Line 1's Toronto Rocket cars (the Rockets' open gangways add a
# little room, so this is if anything high).
def trains_per_hour(P):
    return 60 / P["periods"]["am"][1]
LOAD_PER_CAR = LINES["l1"]["capacity"] / (trains_per_hour(LINES["l1"]) * 6)
LINES["l2"]["capacity"] = trains_per_hour(LINES["l2"]) * 6 * LOAD_PER_CAR

def build_line(key, P, scale=None, all_scale=None):
    """scale, all_scale: subway and all-mode boardings relative to 2024 (fare revenue follows all-mode boardings).
    Default: 2019 (pre-pandemic) ridership."""
    scale = SUBWAY_2019_VS_2024 if scale is None else scale
    all_scale = ALL_2019_VS_2024 if all_scale is None else all_scale
    boardings = subway_boardings * scale * wk[key] / sum(wk.values())
    pkm = boardings * P["trip_km"]
    opex = conv["expenses"] * M * subway_share_of_opex * P["opex_share"]
    fares = conv["fares"] * M * all_scale * boardings / (all_boardings * all_scale)
    trains = P["trains_cost"] / 40
    atc = P["atc_cost"] / 25
    other = P["other_sogr"]
    renewal = trains + atc + other
    segs = [(lab, yr, nom, nom * to2024(yr), split) for lab, yr, nom, split in P["segments"]]
    hist_cost = sum(s[3] for s in segs)
    amort_hist = hist_cost / 100
    amort_repl = P["repl_cost"] / 100

    # who pays
    op_sub = opex - fares
    keys = ["riders", "city", "prov", "fed", "other"]
    detail = {
        "op_city": op_sub * op_share["city"],
        "op_pgt": op_sub * op_share["prov_pgt"],
        "op_new_deal": op_sub * op_share["prov_new_deal"],
        "op_other": op_sub * op_share["other"],
        # split of op_other: TTC's own non-fare revenue (advertising, parking, rents) vs. its reserves (public money)
        "op_ancillary": op_sub * conv["ancillary"] / nonfare_operating,
        "op_reserve": op_sub * conv["reserve"] / nonfare_operating,
    }
    cap = {k: 0.0 for k in keys}
    for amount, split in ((trains, P["trains_split"]), (atc, P["atc_split"]), (other, None)):
        split = split or cap_share
        for k, v in split.items():
            cap[k] += amount * v
    hist = {k: 0.0 for k in keys}
    for _, _, _, real, split in segs:
        for k, v in split.items():
            hist[k] += real / 100 * v
    for k in keys:
        detail["cap_" + k] = cap[k]
        detail["hist_" + k] = hist[k]
    pay = {
        "riders": fares + hist["riders"],
        "city": detail["op_city"] + cap["city"] + hist["city"],
        "prov": detail["op_pgt"] + detail["op_new_deal"] + cap["prov"] + hist["prov"],
        "fed": cap["fed"] + hist["fed"],
        "other": detail["op_other"] + cap["other"] + hist["other"],
    }

    # CO2: average of (1) bottom-up 3.0 kWh/car-km + 25% and (2) TTC 2022 Scope 2 (12,500 t at a 49 g grid)
    car_km = subway_car_km * P["opex_share"]
    co2_bu = car_km * 3.0 * 1.25 * grid_g_per_kwh / 1e6
    co2_sc = 12500 * 0.75 * P["opex_share"] * grid_g_per_kwh / 49
    co2 = (co2_bu + co2_sc) / 2
    ry_count = boardings / TRIPS_PER_RIDER_YEAR

    L = {
        "name": P["name"], "length_km": P["length_km"], "stations": P["stations"],
        "boardings_M": boardings / M, "trip_km": P["trip_km"], "pkm_M": pkm / M,
        "weekday_boardings": wk[key], "share_of_subway": wk[key] / sum(wk.values()),
        "share_of_all_boardings": boardings / (all_boardings * all_scale), "opex_share": P["opex_share"],
        "segments": [{"label": s[0], "year": s[1], "nominal_M": s[2] / M, "factor": to2024(s[1]), "real_M": s[3] / M} for s in segs],
        "hist_cost_M": hist_cost / M, "repl_cost_M": P["repl_cost"] / M,
        "trains_cost_M": P["trains_cost"] / M, "atc_cost_M": P["atc_cost"] / M,
        "annual_M": {"amort_hist": amort_hist / M, "amort_repl": amort_repl / M, "trains": trains / M,
                     "atc": atc / M, "other_sogr": other / M, "renewal": renewal / M, "opex": opex / M, "fares": fares / M},
        "total_hist_M": (amort_hist + renewal + opex) / M,
        "total_repl_M": (amort_repl + renewal + opex) / M,
        "ry": {"amort_hist": per_ry(amort_hist, boardings), "amort_repl": per_ry(amort_repl, boardings),
               "renewal": per_ry(renewal, boardings), "opex": per_ry(opex, boardings)},
        "pay_M": {k: v / M for k, v in pay.items()},
        "pay_ry": {k: per_ry(v, boardings) for k, v in pay.items()},
        "pay_detail_M": {k: v / M for k, v in detail.items()},
        "pay_detail_ry": {k: per_ry(v, boardings) for k, v in detail.items()},
        "op_share": op_share,
        "fare_per_trip": fares / boardings, "fare_per_pkm": fares / pkm,
        "land_ha": LAND_HA[key]["central"], "land_lo_ha": LAND_HA[key]["lo"], "land_hi_ha": LAND_HA[key]["hi"],
        "land_m2_per_ry": LAND_HA[key]["central"] * 1e4 / ry_count,
        "capacity": P["capacity"], "peak_riders": P.get("peak_riders"), "load_per_car": LOAD_PER_CAR,
        "co2_t": co2, "co2_lo": min(co2_bu, co2_sc), "co2_hi": max(co2_bu, co2_sc), "co2_bu_t": co2_bu, "co2_sc_t": co2_sc,
        "car_km_M": car_km / M,
        "co2_kg_per_ry": co2 * 1e3 / ry_count, "co2_g_per_pkm": co2 * 1e6 / pkm,
        "rider_years_k": ry_count / 1e3,
        "grades_M": {"A": (amort_hist + (trains if P["grades"]["trains"] == "A" else 0) + (atc if P["grades"]["atc"] == "A" else 0)) / M,
                     "B": ((trains if P["grades"]["trains"] == "B" else 0) + (atc if P["grades"]["atc"] == "B" else 0)) / M,
                     "C": (other + opex + (atc if P["grades"]["atc"] == "C" else 0)) / M, "D": 0},
    }
    L["ry"]["total_hist"] = L["ry"]["amort_hist"] + L["ry"]["renewal"] + L["ry"]["opex"]
    L["ry"]["total_repl"] = L["ry"]["amort_repl"] + L["ry"]["renewal"] + L["ry"]["opex"]
    L["per_trip_hist"] = L["total_hist_M"] / L["boardings_M"]
    L["per_trip_repl"] = L["total_repl_M"] / L["boardings_M"]
    L["per_pkm_hist"] = L["total_hist_M"] / L["pkm_M"]
    L["per_pkm_repl"] = L["total_repl_M"] / L["pkm_M"]
    # Net public cost: total minus what riders pay (fares, and Line 1's 1950s construction financed from fares)
    # and the TTC's own non-fare revenue. Capital "other" sources (≈2%) are left in as public.
    nonpublic = fares + hist["riders"] + detail["op_ancillary"]
    L["nonpublic_M"] = nonpublic / M
    L["nonpublic_ry"] = per_ry(nonpublic, boardings)
    L["net_public_ry"] = {"hist": L["ry"]["total_hist"] - L["nonpublic_ry"], "repl": L["ry"]["total_repl"] - L["nonpublic_ry"]}
    L["net_public_trip"] = {b: v / TRIPS_PER_RIDER_YEAR for b, v in L["net_public_ry"].items()}
    L["hist_payers_share"] = {k: v / (hist_cost / 100) * 100 for k, v in hist.items()}

    # sensitivity
    k = TRIPS_PER_RIDER_YEAR / boardings
    E = conv["expenses"] * M
    s_lo = E * 0.32 * (P["opex_share"] - 0.04) + renewal * 0.75 + amort_hist
    s_hi = E * 0.40 * (P["opex_share"] + 0.04) + renewal * 1.22 + amort_hist
    L["sens"] = {
        "subway_share": E * 0.04 * P["opex_share"] * k,
        "line_share": E * subway_share_of_opex * 0.04 * k,
        "renewal_lo": -0.25 * renewal * k, "renewal_hi": 0.22 * renewal * k,
        "repl": P["repl_cost"] / 3 / 100 * k,
        "range_hist": [s_lo * k, s_hi * k],
        "range_M_hist": [s_lo / M, s_hi / M],
    }

    # travel time
    L["periods"] = {per: {"speed": sp, "interval": iv} for per, (sp, iv) in P["periods"].items()}
    return L

out = {"rider_year_trips": TRIPS_PER_RIDER_YEAR, "cpi_2024": {str(y): to2024(y) for y in (1954, 1956, 1963, 1966, 1968, 1974, 1978, 1980, 1996, 2010, 2017, 2018)}}
for key, P in LINES.items():
    out[key] = build_line(key, P)
    # the same line with 2024 ridership as counted (still below pre-pandemic)
    V = build_line(key, P, 1.0, 1.0)
    out[key]["y2024"] = {k: V[k] for k in ("boardings_M", "per_trip_hist", "per_trip_repl", "net_public_trip", "net_public_ry",
                                          "ry", "fare_per_trip", "rider_years_k", "co2_kg_per_ry")}
out["subway_boardings_base_M"] = subway_boardings * SUBWAY_2019_VS_2024 / M
out["ridership_2019"] = {"subway_vs_2024": SUBWAY_2019_VS_2024, "all_vs_2024": ALL_2019_VS_2024,
                         "subway_2019": 231_710_270, "subway_2024": 181_270_209, "service_2024": 0.97}
for key in LINES:
    out[key]["route_km"] = out[key]["length_km"]
out["conv_net_city"] = conv_net_city
out["city_own_operating"] = city_own_operating

# ---------------------------------------------------------------- roads
OCCUPANCY = 1.15  # ASSUMPTION (GTA weekday)
PCE = 2.5  # truck = 2.5 passenger-car equivalents for cost allocation
GAS_L_PER_KM, DSL_L_PER_KM = 0.09, 0.35
GAS_KG_PER_L, DSL_KG_PER_L = 2.31, 2.68  # combustion CO2e per litre (Environment Canada NIR factors)
MTO_OM_PER_LANE_KM = 635e6 / 40662  # mto-estimates-2024-25 O&M / auditor-general-2022 lane-km
# Lane capacity: Highway Capacity Manual (7th ed., ch. 12), basic freeway segment: c = 2,200 + 10 x (FFS - 50)
# passenger cars/h/lane (FFS in mi/h, at most 2,400); trucks count as 2 cars. FFS = posted limit + 10 km/h (ASSUMPTION).
# At c, traffic still moves at c/45 mi/h (≈83-85 km/h here), above 80% of the limit, so c is also the most a lane
# carries at >= 80% of the limit. See hourly.py.
def veh_per_lane_hr(limit_kmh, truck_share):
    ffs = (limit_kmh + 10) / 1.609344
    return min(2400.0, 2200 + 10 * (ffs - 50)) / (1 + truck_share)

ROADS = {
    "h401": dict(
        name="401", segments_km={"401": 27},
        # wiki-401 / MTO AADT, pre-pandemic: 416,500 Weston-400 (2016); 360,300 Hogg's Hollow (2019). (424,600 Weston-400 in 2021.)
        vkm=400e3 * 27 * 365,
        truck_share=0.08,  # ASSUMPTION, range 0.05-0.10
        trip_km=12,  # ASSUMPTION, range 8-18
        through_lane_km=5 * 12 + 22 * 13,  # 427-409 12 lanes; collector-express avg ~13 lanes
        lane_km=400,  # incl. ~20 interchanges' ramps + express/collector transfers (ASSUMPTION)
        # blogto: $17M (1956) for 37 km -> 27/37; plus ASSUMED $2.0B for 1960s widening + interchanges
        hist=[("Toronto Bypass (pro-rated)", 1956, 17e6 * 27 / 37, {"prov": 1.0}),
              ("Collector–express widening and later rebuilds (estimate)", None, 2.0e9, {"prov": 1.0})],
        life=75,
        repl_cost=9e9,  # ASSUMPTION (grade D), includes interchanges and ramps
        renewal=70e6,  # from tendered contracts, which include interchange structures and ramps
        om=None,  # computed from lane-km x MTO average x 2 (urban)
        om_factor=2.0,
        current_payers={"prov": 1.0},  # MTO, Ontario CRF
        lanes_per_dir=6.5, speed_limit=100,
        # AM peak: MTO GPS 427->404 (globalnews); others: Geotab readings (ASSUMPTION)
        speeds={"am": 47, "midday": 70, "pm": 40, "late": 95},
        end_km=27,
    ),
    "gdvp": dict(
        name="Gardiner–DVP", segments_km={"Gardiner": 18.0, "DVP": 15.0},
        # Gardiner: ~140,000 weekday avg (toronto-about-gardiner); DVP ~110,000 weekday north of Bloor
        # (toronto-83671-road-pricing-2015). Weekday -> annual average x 0.9 (ASSUMPTION)
        vkm=(140e3 * 18.0 + 105e3 * 15.0) * 0.9 * 365,
        truck_share=0.05,  # ASSUMPTION (fewer trucks than the 401), range 3-8%
        trip_km=10,  # ASSUMPTION, range 6-15
        # Gardiner: 6 lanes east of the Humber (13.5 km), 10 lanes west (4.5 km); DVP mostly 6 lanes
        through_lane_km=13.5 * 6 + 4.5 * 10 + 15.0 * 6,
        lane_km=13.5 * 6 + 4.5 * 10 + 15.0 * 6 + 35,  # + ~35 lane-km of ramps (ASSUMPTION)
        # toronto-about-gardiner: $103M, completed 1965; wiki-dvp: $40M (1961-66).
        # Built by Metro Toronto with provincial highway funds: 50/50 split ASSUMED (grade D)
        # The 10-lane section west of the Humber (4.5 km) was built by the province as part of the QEW; its cost is
        # not published. It carries the corridor's heaviest traffic, so it is included at the DVP's cost per lane-km
        # (1966 at-grade parkway; $40 M / (15 km x 6 lanes), 2024 $), grade D, paid by the province.
        hist=[("Gardiner Expressway (Humber–Don)", 1965, 103e6, {"city": 0.5, "prov": 0.5}),
              ("Don Valley Parkway", 1966, 40e6, {"city": 0.5, "prov": 0.5}),
              ("Gardiner west of the Humber, built as the QEW (estimate)", None, 40e6 * CPI[2024] / CPI[1966] / (15.0 * 6) * 4.5 * 10, {"prov": 1.0})],
        life=75,
        repl_cost=8e9,  # ASSUMPTION (grade D): 6.8 km elevated + at-grade + DVP valley structures
        # toronto-247388 / toronto-news: $1.888B in the City's 2024-2033 capital plan for the two roads
        renewal=1888e6 / 10,
        # Gardiner maintenance $12M/yr (2011, wiki-gardiner) inflated; DVP O&M at the urban lane-km rate
        om=12e6 * CPI[2024] / CPI[2011] + 15.0 * 6 * MTO_OM_PER_LANE_KM * 2,
        om_factor=None,
        # toronto-288630: Province paid $204.4M in 2024 for operating and capital support (TPA)
        current_payers=None, prov_2024=204.4e6,
        lanes_per_dir=3, speed_limit=90,
        # Gardiner (16.5 km, 427-Cherry): Geotab Jan-Mar 2024 pre-construction: AM 23 min, PM 25, midday 11.
        # DVP: City 2015 model AM peak-direction 26 km/h (toronto-83671); PM, midday, late ASSUMED.
        seg_speeds={"Gardiner": {"am": 16.5 / 23 * 60, "midday": 16.5 / 11 * 60, "pm": 16.5 / 25 * 60, "late": 90},
                    "DVP": {"am": 26, "midday": 70, "pm": 26, "late": 85}},
        construction_2024={"am": 16.5 / 33 * 60, "pm": 16.5 / 35 * 60, "midday": 16.5 / 19.5 * 60},  # Geotab, during works
        end_km=33,
        toll_break_even_2015=0.10,  # $/km light vehicles, 30-year payback (toronto-83671)
    ),
}

def build_road(key, P):
    vkm = P["vkm"]
    ts = P["truck_share"]
    car_vkm, trk_vkm = vkm * (1 - ts), vkm * ts
    car_pkm = car_vkm * OCCUPANCY
    car_share = car_vkm / (car_vkm + trk_vkm * PCE)
    car_trips = car_pkm / P["trip_km"]
    hist_items = []
    for lab, yr, nom, split in P["hist"]:
        real = nom * (to2024(yr) if yr else 1.0)
        hist_items.append({"label": lab, "year": yr, "nominal_M": nom / M, "factor": to2024(yr) if yr else None, "real_M": real / M, "split": split})
    hist_cost = sum(h_["real_M"] for h_ in hist_items) * M
    amort_hist = hist_cost / P["life"]
    amort_repl = P["repl_cost"] / P["life"]
    renewal = P["renewal"]
    om = P["om"] if P["om"] is not None else P["lane_km"] * MTO_OM_PER_LANE_KM * P["om_factor"]
    gas_L, dsl_L = car_vkm * GAS_L_PER_KM, trk_vkm * DSL_L_PER_KM
    tax = {"car_prov": gas_L * 0.09, "car_fed": gas_L * 0.10,
           "car_carbon": gas_L * (3 * 14.31 + 9 * 17.61) / 12 / 100, "car_hst": gas_L * 0.184,
           "trk_prov": dsl_L * 0.09, "trk_fed": dsl_L * 0.04}
    per_ry = lambda x_car: x_car / car_trips * TRIPS_PER_RIDER_YEAR
    ry_pkm = TRIPS_PER_RIDER_YEAR * P["trip_km"]
    ry_vkm_person = ry_pkm / OCCUPANCY
    rider_years = car_trips / TRIPS_PER_RIDER_YEAR
    land = LAND_HA[key]["central"]

    # who pays (historical basis): construction by its funders; current costs by current payers
    current = renewal + om
    if P["current_payers"] is not None:
        cur_split = P["current_payers"]
    else:
        prov = min(P["prov_2024"], current) / current
        cur_split = {"prov": prov, "city": 1 - prov}
    pay = {k: 0.0 for k in ("city", "prov", "fed")}
    hist_pay = {k: 0.0 for k in ("city", "prov", "fed")}
    for h_ in hist_items:
        for k, v in h_["split"].items():
            hist_pay[k] += h_["real_M"] * M / P["life"] * v
    for k, v in cur_split.items():
        pay[k] += current * v
    for k in pay:
        pay[k] += hist_pay[k]

    R = {
        "name": P["name"], "segments_km": P["segments_km"],
        "vkm_B": vkm / 1e9, "car_vkm_B": car_vkm / 1e9, "car_pkm_B": car_pkm / 1e9,
        "car_trips_M": car_trips / M, "car_cost_share": car_share, "trip_km": P["trip_km"],
        "truck_share": ts, "occupancy": OCCUPANCY, "lane_km": P["lane_km"],
        "through_lane_km": P["through_lane_km"], "ramp_lane_km": P["lane_km"] - P["through_lane_km"],
        "hist_items": hist_items, "hist_cost_M": hist_cost / M, "repl_cost_M": P["repl_cost"] / M,
        "om_per_lane_km_k": MTO_OM_PER_LANE_KM / 1e3,
        "annual_M": {"amort_hist": amort_hist / M, "amort_repl": amort_repl / M, "rehab": renewal / M, "om": om / M},
        "total_hist_M": (amort_hist + renewal + om) / M, "total_repl_M": (amort_repl + renewal + om) / M,
        "ry": {k: per_ry(v * car_share) for k, v in
               {"amort_hist": amort_hist, "amort_repl": amort_repl, "rehab": renewal, "om": om}.items()},
        "tax_M": {k: v / M for k, v in tax.items()},
        "tax_ry": {k: per_ry(tax[k]) for k in ("car_prov", "car_fed", "car_carbon", "car_hst")},
        "gas_L_M": gas_L / M, "dsl_L_M": dsl_L / M,
        "transit_2c_ry": ry_vkm_person * GAS_L_PER_KM * 0.02,
        "private_ry": {"marginal": ry_vkm_person * 0.20, "full": ry_vkm_person * 0.65},
        "ry_pkm": ry_pkm,
        "capacity": P["lanes_per_dir"] * veh_per_lane_hr(P["speed_limit"], ts) * ((1 - ts) * OCCUPANCY + ts),
        "veh_per_lane_hr": veh_per_lane_hr(P["speed_limit"], ts), "lanes_per_dir": P["lanes_per_dir"],
        "land_ha": land, "land_lo_ha": LAND_HA[key]["lo"], "land_hi_ha": LAND_HA[key]["hi"],
        "land_m2_per_ry": land * 1e4 * car_share / rider_years,
        "co2_cars_t": gas_L * GAS_KG_PER_L / 1e3, "co2_trucks_t": dsl_L * DSL_KG_PER_L / 1e3,
        "rider_years_k": rider_years / 1e3,
        "pay_M": {k: v / M for k, v in pay.items()},
        "pay_ry": {k: per_ry(v * car_share) for k, v in pay.items()},
        "hist_pay_ry": {k: per_ry(v * car_share) for k, v in hist_pay.items()},
        "current_split": cur_split,
    }
    R["ry"]["total_hist"] = R["ry"]["amort_hist"] + R["ry"]["rehab"] + R["ry"]["om"]
    R["ry"]["total_repl"] = R["ry"]["amort_repl"] + R["ry"]["rehab"] + R["ry"]["om"]
    R["car_total_hist_M"] = R["total_hist_M"] * car_share
    R["car_total_repl_M"] = R["total_repl_M"] * car_share
    R["per_trip_hist"] = R["car_total_hist_M"] * M / car_trips
    R["per_pkm_hist"] = R["car_total_hist_M"] * M / car_pkm
    R["per_pkm_repl"] = R["car_total_repl_M"] * M / car_pkm
    R["tax_per_pkm"] = (tax["car_prov"] + tax["car_fed"]) / car_pkm
    R["co2_kg_per_ry"] = R["co2_cars_t"] * 1e3 / rider_years
    R["co2_g_per_pkm"] = R["co2_cars_t"] * 1e6 / car_pkm
    R["k"] = car_share * TRIPS_PER_RIDER_YEAR / car_trips  # $/rider-yr per $ of annual cost
    # roads: no tolls, so the whole cost is public (fuel taxes go to general revenue; shown separately)
    R["nonpublic_ry"] = 0.0
    R["net_public_ry"] = {"hist": R["ry"]["total_hist"], "repl": R["ry"]["total_repl"]}
    R["net_public_trip"] = {b: v / TRIPS_PER_RIDER_YEAR for b, v in R["net_public_ry"].items()}
    R["per_trip_repl"] = R["car_total_repl_M"] * M / car_trips
    if "toll_break_even_2015" in P:
        toll = P["toll_break_even_2015"] * CPI[2024] / CPI[2015]
        R["toll_break_even_per_km_2024"] = toll
        R["toll_break_even_ry"] = toll * ry_vkm_person  # per person, at average occupancy
    return R

for key, P in ROADS.items():
    out[key] = build_road(key, P)
h = out["h401"]
g = out["gdvp"]
h["bypass_M"] = h["hist_items"][0]["real_M"]
for key in ROADS:
    out[key]["route_km"] = sum(out[key]["segments_km"].values())
# Land per km of route (km² per km = the average width of the land strip, in km), so corridors of different lengths compare
for key in ("l1", "l2", "h401", "gdvp"):
    out[key]["land_km2"] = out[key]["land_ha"] / 100
    out[key]["land_km2_per_km"] = out[key]["land_km2"] / out[key]["route_km"]
    out[key]["land_km2_per_km_range"] = [out[key]["land_lo_ha"] / 100 / out[key]["route_km"], out[key]["land_hi_ha"] / 100 / out[key]["route_km"]]

out["grades_M"] = {
    "l1": out["l1"]["grades_M"], "l2": out["l2"]["grades_M"],
    "h401": {"A": 0, "B": 0, "C": (h["annual_M"]["rehab"] + h["annual_M"]["om"]), "D": h["annual_M"]["amort_hist"]},
    # Gardiner-DVP: renewal from the City's published capital plan (A); O&M partly estimated (C);
    # construction costs published but funding split and lane-km assumed (B)
    # (the section west of the Humber, built as the QEW, is our estimate: D)
    "gdvp": {"A": g["annual_M"]["rehab"], "B": g["annual_M"]["amort_hist"] - g["hist_items"][2]["real_M"] / ROADS["gdvp"]["life"],
             "C": g["annual_M"]["om"], "D": g["hist_items"][2]["real_M"] / ROADS["gdvp"]["life"]},
}
out["grid_g_per_kwh"] = grid_g_per_kwh
out["land"] = LAND_DETAIL

# ---------------------------------------------------------------- parking at one end
# Roads: a parking space at the destination (work, school, shops). Annualized cost per space (land at 3%,
# construction, O&M) from VTPI tca0504 Table 5.4.3-8 (2022 US$), converted at PPP 1.22 and US CPI 2022->2024 (×1.073).
# Cross-check: Altus Group puts underground spaces in Toronto at ≈$64-100k to build (≈$3,500-4,300/yr at 3% over
# 40 years, plus O&M), and downtown monthly parking at ≈$316 in 2012 (Colliers) is ≈$4,500/yr today.
# Land is left out, as it is for the corridors themselves (their land is in no budget and is discussed separately):
# construction + O&M columns only. With land (VTPI's "Total Annual"): 994, 2,198, 3,222 and 4,487 (no land underground).
USD22 = 1.22 * 1.073
SPACE_YEAR = {"suburban_surface": (436 + 400) * USD22, "urban_surface": (872 + 600) * USD22,
              "urban_structure": (2180 + 800) * USD22, "cbd_underground": (3487 + 1000) * USD22}
SPACE_YEAR_WITH_LAND = {"suburban_surface": 994 * USD22, "urban_surface": 2198 * USD22,
                        "urban_structure": 3222 * USD22, "cbd_underground": 4487 * USD22}
# Where these drivers park (ASSUMPTION, grade D): the 401 serves mostly suburban workplaces; the Gardiner-DVP feeds downtown.
PARK_MIX = {"h401": {"suburban_surface": 0.50, "urban_surface": 0.30, "urban_structure": 0.15, "cbd_underground": 0.05},
            "gdvp": {"suburban_surface": 0.10, "urban_surface": 0.25, "urban_structure": 0.30, "cbd_underground": 0.35}}
# Share of the destination space's cost the driver pays directly (ASSUMPTION, grade D): downtown drivers mostly pay;
# elsewhere parking is mostly free to the driver, paid by employers, landlords and shops (VTPI: ≈5% paid directly in the US).
PARK_PAID = {"suburban_surface": 0.05, "urban_surface": 0.10, "urban_structure": 0.30, "cbd_underground": 0.80}
# Who pays (Shoup; VTPI tca0504): a space costs the same whoever pays. The driver pays fees; the rest is either
# bundled into wages, rents and prices (employers, landlords, shops) or, for City-run spaces, paid by the City net of
# the fees it collects. City-run spaces: Toronto Parking Authority (Green P), 2025 (tpa-2025-annual-report;
# toronto-2026-budget-tpa): ≈40,000 off-street and ≈21,000 curbside spaces; parking revenue $157.7 M (on-street
# $66.3 M, off-street $91.4 M); total costs $144.3 M including $21.2 M municipal property tax and amortization;
# bike share (revenue $17.1 M) assumed to break even. Its books charge nothing for the City land under the lots or
# the road space under the meters, so the full resource cost adds land at the VTPI urban rate (≈C$950-4,400 a year
# per space from suburban to downtown; C$1,500 assumed for Green P's mix, grade D). Property tax is a payment to the
# City, not a resource cost, so it is left out of the resource cost and counted as City income on the cash basis.
TPA = {"spaces": 61_000, "revenue": 157.7e6, "costs": 144.3e6 - 17.1e6, "property_tax": 21.2e6,
       "dividend": 32.807e6, "land_per_space": 1_500}
TPA["fee_per_space"] = TPA["revenue"] / TPA["spaces"]
TPA["resource_per_space"] = (TPA["costs"] - TPA["property_tax"]) / TPA["spaces"]  # without land, like every other cost
TPA["net_resource_per_space"] = TPA["resource_per_space"] - TPA["fee_per_space"]  # negative: fees exceed the cost
TPA["net_resource_with_land"] = TPA["net_resource_per_space"] + TPA["land_per_space"]
TPA["net_cash_per_space"] = -(TPA["dividend"] + TPA["property_tax"]) / TPA["spaces"]  # what the City's books show
# Share of these commuters' destination spaces that are City-run (ASSUMPTION, grade D): few suburban workplaces use
# municipal parking; downtown has Green P garages and meters.
PARK_PUBLIC = {"h401": 0.05, "gdvp": 0.15}
for key in ("h401", "gdvp"):
    R = out[key]
    mix = PARK_MIX[key]
    private_space = sum(SPACE_YEAR[t] * w for t, w in mix.items())
    private_paid = sum(SPACE_YEAR[t] * w * PARK_PAID[t] for t, w in mix.items())
    pub = PARK_PUBLIC[key]
    space = (1 - pub) * private_space + pub * TPA["resource_per_space"]
    by = {  # per space-year, by payer (full resource cost)
        "driver": (1 - pub) * private_paid + pub * TPA["fee_per_space"],
        "bundled": (1 - pub) * (private_space - private_paid),
        "city": pub * TPA["net_resource_per_space"],
    }
    city_cash = pub * TPA["net_cash_per_space"]
    # Where fees exceed the cost of the City's spaces, part of what drivers pay is a City surplus, not a parking cost.
    covered = by["driver"] + min(by["city"], 0.0)
    paid = covered / space
    land_space = (1 - pub) * sum(SPACE_YEAR_WITH_LAND[t] * w for t, w in mix.items()) + pub * (TPA["resource_per_space"] + TPA["land_per_space"])
    # one space per commuting car, used 240 workdays; shared by its occupants
    per = lambda x: x / OCCUPANCY
    R["parking"] = {"space_year": space, "mix": mix, "paid_share": paid, "public_share": pub,
                    "ry": per(space), "trip": per(space) / TRIPS_PER_RIDER_YEAR,
                    "by_ry": {k: per(v) for k, v in by.items()}, "city_cash_ry": per(city_cash),
                    "driver_covers_ry": per(covered), "city_surplus_ry": per(max(-by["city"], 0.0)),
                    "with_land_ry": per(land_space), "land_ry": per(land_space - space),
                    "by_trip": {k: per(v) / TRIPS_PER_RIDER_YEAR for k, v in by.items()}}
# Subways: TTC commuter lots (ttc-255188-commuter-parking-2025, 2024 actuals): 12,043 spaces at 17 stations;
# operating costs $12.6 M (TPA operation $4.2 M, Hydro One licences $8.3 M, taxes $0.1 M); parking revenue $7.7 M.
# Land the City owns under its lots (≈2,900 of the spaces are on Hydro One land, already paid through licences), at an
# assumed $4 M per acre and 145 spaces per acre, 3% a year (grade D), is left out like all other land; shown for reference.
lots_cash = 12.6e6
lots_revenue = 7.7e6
lots_land = (12043 - 2900) * 4e6 / 145 * 0.03
lots_total = lots_cash
sub_boardings_base = subway_boardings * SUBWAY_2019_VS_2024
for key in ("l1", "l2"):
    L = out[key]
    per_boarding = lots_total / sub_boardings_base
    k_ry = TRIPS_PER_RIDER_YEAR / sub_boardings_base
    L["parking"] = {"ry": per_boarding * TRIPS_PER_RIDER_YEAR, "trip": per_boarding, "paid_share": lots_revenue / lots_total,
                    "by_ry": {"driver": lots_revenue * k_ry, "bundled": 0.0, "city": (lots_total - lots_revenue) * k_ry},
                    "city_cash_ry": (lots_cash - lots_revenue) * k_ry,
                    "land_ry": lots_land * k_ry, "lots_total_M": lots_total / M, "lots_cash_M": lots_cash / M, "lots_land_M": lots_land / M,
                    "lots_revenue_M": lots_revenue / M, "spaces": 12043, "share_parking": 0.02}
out["parking"] = {"space_year": SPACE_YEAR, "space_year_with_land": SPACE_YEAR_WITH_LAND, "paid": PARK_PAID, "usd22": USD22, "tpa": TPA, "public": PARK_PUBLIC}

# ---------------------------------------------------------------- travel time
# Times are on the road itself: ramps, interchanges and the roads leading to them are not included.
PERIODS = ["am", "midday", "pm", "late"]

def tot(t):
    return t["ride"] + t["wait"]

def sub_time(L, per, km):
    p = L["periods"][per]
    return {"ride": km / p["speed"] * 60, "wait": p["interval"] / 2}

# Road speeds by period from the 2016 measurements (congestion.json; pre-pandemic, like the usage figures):
# 401 = MTO car GPS speeds, Hwy 427 - Kennedy Rd, both directions (no single inbound direction); Gardiner-DVP =
# City Bluetooth medians, inbound in the a.m. (Gardiner eastbound, DVP southbound) and outbound in the p.m., both
# directions otherwise, combined by length (Gardiner 18 km, DVP 15 km). Period speed = distance / average time over
# its hours: a.m. 6-9, midday 9-15, p.m. 15-19, late 22-1:30 (hours 22, 23, 0 and 1).
CG = read_output("congestion")
PER_HOURS = {"am": [6, 7, 8], "midday": [9, 10, 11, 12, 13, 14], "pm": [15, 16, 17, 18], "late": [22, 23, 0, 1]}
def hmean(vals):
    vals = [v for v in vals if v]
    return len(vals) / sum(1 / v for v in vals)
h401_speeds = {per: hmean([CG["mto"][d]["speed"][h] for d in ("h401_eb", "h401_wb") for h in hrs_])
               for per, hrs_ in PER_HOURS.items()}
bt = {k: CG["routes"][k]["speed_by_hour"] for k in ("gardiner_eb", "gardiner_wb", "dvp_sb", "dvp_nb")}
GDIR = {"am": (("gardiner_eb",), ("dvp_sb",)), "pm": (("gardiner_wb",), ("dvp_nb",)),
        "midday": (("gardiner_eb", "gardiner_wb"), ("dvp_sb", "dvp_nb")), "late": (("gardiner_eb", "gardiner_wb"), ("dvp_sb", "dvp_nb"))}
gseg = {"Gardiner": {}, "DVP": {}}
for per, (gd, dd) in GDIR.items():
    gseg["Gardiner"][per] = hmean([bt[k][h] for k in gd for h in PER_HOURS[per]])
    gseg["DVP"][per] = hmean([bt[k][h] for k in dd for h in PER_HOURS[per]])
gkm = ROADS["gdvp"]["segments_km"]
gdvp_speeds = {per: sum(gkm.values()) / sum(gkm[s] / gseg[s][per] for s in gkm) for per in PERIODS}
road_speeds = {"h401": h401_speeds, "gdvp": gdvp_speeds}

def road_time(key, per, km):
    return {"ride": km / road_speeds[key][per] * 60, "wait": 0.0}

T = {"periods": PERIODS, "h401_speeds": road_speeds["h401"], "gdvp_speeds": gdvp_speeds,
     "gdvp_seg_speeds": gseg, "gdvp_construction_speeds": ROADS["gdvp"]["construction_2024"],
     "end_km": {"l1": 38.4, "l2": 26.2, "h401": 27, "gdvp": 33}}
for key in ("l1", "l2"):
    L = out[key]
    T[key] = {per: {"typical": sub_time(L, per, L["trip_km"]), "end": sub_time(L, per, L["length_km"]),
                    "same": sub_time(L, per, out["h401"]["trip_km"])} for per in PERIODS}
    T[key + "_speeds"] = {per: L["periods"][per]["speed"] for per in PERIODS}
    T[key + "_intervals"] = {per: L["periods"][per]["interval"] for per in PERIODS}
for key in ("h401", "gdvp"):
    T[key] = {per: {"typical": road_time(key, per, out[key]["trip_km"]), "end": road_time(key, per, T["end_km"][key])} for per in PERIODS}
hrs = {}
for key in ("l1", "l2", "h401", "gdvp"):
    hrs[key + "_rush"] = (tot(T[key]["am"]["typical"]) + tot(T[key]["pm"]["typical"])) * 240 / 60
    hrs[key + "_off"] = tot(T[key]["midday"]["typical"]) * 480 / 60
for key in ("l1", "l2"):
    hrs[key + "_rush_12km"] = (tot(T[key]["am"]["same"]) + tot(T[key]["pm"]["same"])) * 240 / 60
    hrs[key + "_off_12km"] = tot(T[key]["midday"]["same"]) * 480 / 60
T["hours_ry"] = hrs
out["time"] = T

# ---------------------------------------------------------------- road sensitivity
k_401 = h["k"]
amort_h, amort_hr = h["annual_M"]["amort_hist"] * M, h["annual_M"]["amort_repl"] * M
reh_om = (h["annual_M"]["rehab"] + h["annual_M"]["om"]) * M
h_lo = 22 * M + 45 * M + 8 * M
h_hi = 42 * M + 110 * M + 20 * M
out["sens"] = {
    "h_orig_lo": (22 * M - amort_h) * k_401, "h_orig_hi": (42 * M - amort_h) * k_401,
    "h_repl_lo": (5e9 / 75 - amort_hr) * k_401, "h_repl_hi": (15e9 / 75 - amort_hr) * k_401,
    "h_rehab_om_lo": (53 * M - reh_om) * k_401, "h_rehab_om_hi": (130 * M - reh_om) * k_401,
    "h_trip": [h["ry"]["total_hist"] * 8 / 12, h["ry"]["total_hist"] * 18 / 12],
    "h_range_hist": [h_lo * k_401, h_hi * k_401],
    "h_range_repl": [(5e9 / 75 + 53 * M) * k_401, (15e9 / 75 + 130 * M) * k_401],
    "h_worst": (15e9 / 75 + 130 * M) * k_401 * 18 / 12 * OCCUPANCY / 1.05,
    "h_range_M_hist": [h_lo / M, h_hi / M],
}
kg = g["k"]
g_ren, g_om, g_am = g["annual_M"]["rehab"] * M, g["annual_M"]["om"] * M, g["annual_M"]["amort_hist"] * M
g_lo = g_am + 0.6 * g_ren + 0.6 * g_om  # renewal could settle ~40% lower after the Gardiner rebuild
g_hi = g_am + 1.2 * g_ren + 1.6 * g_om
g["sens"] = {
    "renewal_lo": -0.4 * g_ren * kg, "renewal_hi": 0.2 * g_ren * kg,
    "om_lo": -0.4 * g_om * kg, "om_hi": 0.6 * g_om * kg,
    "repl_lo": (5e9 / 75 - g["annual_M"]["amort_repl"] * M) * kg, "repl_hi": (12e9 / 75 - g["annual_M"]["amort_repl"] * M) * kg,
    "trip": [g["ry"]["total_hist"] * 6 / 10, g["ry"]["total_hist"] * 15 / 10],
    "range_hist": [g_lo * kg, g_hi * kg], "range_M_hist": [g_lo / M, g_hi / M],
}

# ---------------------------------------------------------------- "optimal conditions" scenario
# A thought experiment: rebuild and run each corridor at the cheapest well-documented costs.
# Currency: PPP conversions use ~C$1.22 per US$/INT$ (OECD-type PPP, ASSUMPTION, grade C).
PPP = 1.22
BEST = {
    # uoft-transit-costs-canada-2025 (2023 INT$): Seoul Shinbundang 149, Helsinki/Istanbul ~130-150, Milan M5 108 M/km
    "subway_construction_per_km": 150e6 * PPP * CPI[2024] / CPI[2023],
    # levy-rolling-stock-2024: ~US$100,000 per metre of train (2017 PPP), Europe and China
    "train_per_m": 100e3 * PPP * CPI[2024] / CPI[2017],
    # levy-subway-operating-costs-2026: London $6.2, Berlin $6-7, Paris ~$6 per car-km (2024 PPP)
    "opex_per_car_km": 6.5 * PPP,
    # sustainablehighways (FHWA C&P 23rd ed., Exhibit A-1, 2014 US$): added lane, major urbanized, normal cost $15.4M/lane-mile
    "road_construction_per_lane_km": 15.4e6 / 1.609 * PPP * 1.33,  # 1.33 = US CPI 2014->2024
    # eu-road-infrastructure-costs-2008 Table 2 (2005 EUR per motorway-km, Germany): investive maintenance 83,826;
    # routine maintenance + operation 39,383. ~4.5 lanes; x2.16 to 2024 CAD (HICP 1.466 x EUR/CAD 1.476); x1.5 urban
    "road_renewal_per_lane_km": 83826 / 4.5 * 2.16 * 1.5,
    "road_om_per_lane_km": 39383 / 4.5 * 2.16 * 1.5,
}
BENCH = {  # for the benchmark chart (2024 C$)
    "subway_per_km": {"toronto_repl": 1.15e9, "sse": 10.2e9 / 7.8, "canada_avg": 377e6 * PPP * 1.024,
                      "world_avg": 242e6 * PPP * 1.024, "seoul": 149e6 * PPP * 1.024, "milan_m5": 108e6 * PPP * 1.024,
                      "spain_avg": 95e6 * PPP * 1.024},
    "train_per_m": {"toronto": 300e3, "canada": 200e3 * CPI[2024] / CPI[2023], "best": BEST["train_per_m"]},
    "opex_per_car_km": {"nyc": 11.58 * PPP, "line2": out["l2"]["annual_M"]["opex"] / out["l2"]["car_km_M"],
                        "line1": out["l1"]["annual_M"]["opex"] / out["l1"]["car_km_M"], "london": 6.2 * PPP, "berlin": 6.5 * PPP},
    "road_per_lane_km": {"h401_repl": out["h401"]["repl_cost_M"] * M / out["h401"]["lane_km"],
                         "gdvp_repl": out["gdvp"]["repl_cost_M"] * M / out["gdvp"]["lane_km"],
                         "fhwa_urban_high": 64.219e6 / 1.609 * PPP * 1.33,
                         "fhwa_urban_normal": BEST["road_construction_per_lane_km"],
                         "fhwa_rural_flat_new": 3.55e6 / 1.609 * PPP * 1.33},
    "road_upkeep_per_lane_km": {"h401": (out["h401"]["annual_M"]["rehab"] + out["h401"]["annual_M"]["om"]) * M / out["h401"]["lane_km"],
                                "gdvp": (out["gdvp"]["annual_M"]["rehab"] + out["gdvp"]["annual_M"]["om"]) * M / out["gdvp"]["lane_km"],
                                "germany_urban": BEST["road_renewal_per_lane_km"] + BEST["road_om_per_lane_km"],
                                "germany_avg": (BEST["road_renewal_per_lane_km"] + BEST["road_om_per_lane_km"]) / 1.5},
}
TRAINS = {"l1": 76, "l2": 55}  # six-car trains, ~138 m each
RIDERSHIP_GAIN = 1.25  # FANTASY: fill spare off-peak capacity
OPT = {}
for key in ("l1", "l2"):
    L = out[key]
    b0 = L["boardings_M"] * M
    k0 = TRIPS_PER_RIDER_YEAR / b0
    a = L["annual_M"]
    steps = {}
    actual = (a["amort_repl"] + a["renewal"] + a["opex"]) * M
    steps["actual"] = actual * k0
    c1 = BEST["subway_construction_per_km"] * L["length_km"] / 100
    t1 = actual - a["amort_repl"] * M + c1
    steps["construction"] = t1 * k0
    tr = BEST["train_per_m"] * 138 * TRAINS[key] / 40
    t2 = t1 - a["trains"] * M + tr
    steps["trains"] = t2 * k0
    op = BEST["opex_per_car_km"] * L["car_km_M"] * M
    t3 = t2 - a["opex"] * M + op
    steps["operations"] = t3 * k0
    b1 = b0 * RIDERSHIP_GAIN
    steps["ridership"] = t3 * TRIPS_PER_RIDER_YEAR / b1
    fare_ry = L["fare_per_trip"] * TRIPS_PER_RIDER_YEAR
    k1 = TRIPS_PER_RIDER_YEAR / b1
    OPT[key] = {"steps": steps, "total_ry": steps["ridership"],
                "components_ry": {"amort": c1 * k1, "renewal": (tr + (a["atc"] + a["other_sogr"]) * M) * k1, "opex": op * k1},
                "actual_components_ry": {"amort": L["ry"]["amort_repl"], "renewal": L["ry"]["renewal"], "opex": L["ry"]["opex"]},
                "fare_ry": fare_ry, "fare_share_actual": fare_ry / L["ry"]["total_repl"], "fare_share_opt": fare_ry / steps["ridership"],
                "construction_M": BEST["subway_construction_per_km"] * L["length_km"] / M, "trains_M": tr * 40 / M,
                "opex_M": op / M}
USAGE = {"vehicles": 0.90, "occupancy": 1.4}  # FANTASY: congestion pricing diverts ~10% (City 2015 model: 9-12%); carpooling
ELEVATED_LANE_KM = {"h401": 0, "gdvp": 6.8 * 6}
for key in ("h401", "gdvp"):
    R = out[key]
    P = ROADS[key]
    lk, el = R["lane_km"], ELEVATED_LANE_KM[key]
    trips0 = R["car_trips_M"] * M
    share = R["car_cost_share"]
    k0 = share * TRIPS_PER_RIDER_YEAR / trips0
    a = R["annual_M"]
    steps = {}
    actual = (a["amort_repl"] + a["rehab"] + a["om"]) * M
    steps["actual"] = actual * k0
    c1 = BEST["road_construction_per_lane_km"] * (lk + el) / P["life"]  # elevated lane-km counted twice
    t1 = actual - a["amort_repl"] * M + c1
    steps["construction"] = t1 * k0
    rn = BEST["road_renewal_per_lane_km"] * (lk + el)
    t2 = t1 - a["rehab"] * M + rn
    steps["renewal"] = t2 * k0
    om = BEST["road_om_per_lane_km"] * lk
    t3 = t2 - a["om"] * M + om
    steps["operations"] = t3 * k0
    trips1 = trips0 * USAGE["vehicles"] * USAGE["occupancy"] / OCCUPANCY
    k1 = share * TRIPS_PER_RIDER_YEAR / trips1
    steps["usage"] = t3 * k1
    car_vkm1 = R["car_vkm_B"] * 1e9 * USAGE["vehicles"]
    OPT[key] = {"steps": steps, "total_ry": steps["usage"],
                "components_ry": {"amort": c1 * k1, "renewal": rn * k1, "opex": om * k1},
                "actual_components_ry": {"amort": R["ry"]["amort_repl"], "renewal": R["ry"]["rehab"], "opex": R["ry"]["om"]},
                "toll_per_vkm": t3 * share / car_vkm1, "toll_ry": steps["usage"],
                "construction_M": c1 * P["life"] / M, "renewal_M": rn / M, "om_M": om / M}
# optimal travel time: subways every 2 min, 10% faster (ATC, shorter dwells); roads priced to free flow all day
OPT_SPEED = {"h401": 90, "gdvp": 80}
for key in ("l1", "l2"):
    L = out[key]
    OPT[key]["time"] = {per: {"ride": L["trip_km"] / (L["periods"][per]["speed"] * 1.1) * 60, "wait": 1.0} for per in PERIODS}
for key in ("h401", "gdvp"):
    OPT[key]["time"] = {per: {"ride": out[key]["trip_km"] / OPT_SPEED[key] * 60, "wait": 0.0} for per in PERIODS}
for key in OPT:
    tt_ = OPT[key]["time"]
    OPT[key]["hours_rush"] = (tot(tt_["am"]) + tot(tt_["pm"])) * 240 / 60
    OPT[key]["hours_off"] = tot(tt_["midday"]) * 480 / 60
out["optimal"] = {"best": BEST, "bench": BENCH, "ridership_gain": RIDERSHIP_GAIN, "usage": USAGE, "opt_speed": OPT_SPEED, **OPT}

out = to_dollar_year(out)
out["dollars"] = {"year": DOLLAR_YEAR, "from_2024": F, "cpi_months": CPI_MONTHS}
write_output("model", out, doc=__doc__, reads=["congestion", "sources/"])

# ---------------------------------------------------------------- console summary
for key in ("l1", "l2"):
    L = out[key]
    print(f"{L['name']}: boardings {L['boardings_M']:.1f}M  hist cost {L['hist_cost_M']:.0f}M  total hist {L['total_hist_M']:.0f}M repl {L['total_repl_M']:.0f}M")
    print(f"   per trip {L['per_trip_hist']:.2f}/{L['per_trip_repl']:.2f}  ry {L['ry']['total_hist']:.0f}/{L['ry']['total_repl']:.0f}")
    print("   pay ry", {k: round(v) for k, v in L["pay_ry"].items()}, "hist payer %", {k: round(v) for k, v in L["hist_payers_share"].items()})
for key in ("h401", "gdvp"):
    R = out[key]
    print(f"{R['name']}: vkm {R['vkm_B']:.2f}B trips {R['car_trips_M']:.0f}M car share {R['car_cost_share']:.3f} hist cost {R['hist_cost_M']:.0f}M")
    print(f"   annual {{{', '.join(f'{k}: {v:.1f}' for k, v in R['annual_M'].items())}}} total {R['total_hist_M']:.0f}/{R['total_repl_M']:.0f}")
    print("   ry", {k: round(v) for k, v in R["ry"].items()}, "tax ry", {k: round(v) for k, v in R["tax_ry"].items()})
    print("   pay ry", {k: round(v) for k, v in R["pay_ry"].items()}, "split", {k: round(v, 2) for k, v in R["current_split"].items()})
    print(f"   co2 {R['co2_cars_t']:.0f}t ({R['co2_kg_per_ry']:.0f} kg/ry); land {R['land_ha']:.0f} ha; cap {R['capacity']:.0f}; per pkm {R['per_pkm_hist']:.4f}")
print("gdvp toll", round(g["toll_break_even_per_km_2024"], 3), round(g["toll_break_even_ry"]), "sens", {k: (round(v) if isinstance(v, float) else [round(x) for x in v]) for k, v in g["sens"].items()})
print("speeds gdvp", {k: round(v, 1) for k, v in gdvp_speeds.items()})
print("hours", {k: round(v) for k, v in hrs.items()})
print("BEST", {k: round(v) for k, v in BEST.items()})
for k in ("l1","l2","h401","gdvp"):
    o=OPT[k]; print(k, {s_: round(v) for s_, v in o["steps"].items()}, "h", round(o["hours_rush"]), round(o["hours_off"]), {kk: round(vv,3) for kk, vv in o.items() if kk in ("fare_share_actual","fare_share_opt","toll_per_vkm")})
print("bench", {k: {kk: round(vv) for kk, vv in v.items()} for k, v in BENCH.items()})
