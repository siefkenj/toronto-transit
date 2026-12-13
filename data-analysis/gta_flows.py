"""Who pays for transportation in Ontario, how much of it is spent in the GTA, and on what: the money stream of the
report's alluvial diagram, with a parallel population stream. Writes data-analysis/output/gta_flows.json. Run after
construction_prices.py and model.py (data-analysis/run_all.py runs them in order).

Money is public money only (fares and other user fees are left out, as in the report's net public cost) and is
*spending*: operating spending plus capital investment in the year, not the amortized cost used elsewhere in the report.
It is a typical year of the last ten: each input below is found for every year from 2015 to 2024 (municipal calendar
years; provincial and Metrolinx fiscal years, 2015-16 to 2024-25, taken as the year they start), brought to 2024
prices with the construction price index (construction_prices.py), and its median taken. The streams are then built
from the medians, so they still add up; a total is the sum of its parts' medians, not the median of the totals. One
year's spending is lumpy: municipalities record capital when an asset is added, so a finished project shows in one
year (Toronto's transit, 2017: the Spadina subway extension), and Metrolinx's capital has grown with its projects.

Sources (sources/funding/, text in sources/text/):
- Municipal Financial Information Returns (FIR) 2015-2024, Ontario Ministry of Municipal Affairs and Housing, open data:
  fir2015-2024-transport.csv, extracted from schedules 40 (expenses), 51 (capital assets), 12 (grants and user fees by
  function) and 10 (gas tax and Canada Community-Building Fund) for every municipality, transportation lines only.
  Two things in them are counted once (muni_year): the provincial gas tax, which some municipalities report both on
  schedule 10 and among schedule 12's grants, and Metrolinx's payments to York Region for the bus rapidways York
  builds for it, which are in Metrolinx's capital already.
- metrolinx-provincial-funding-2005-2025.csv: the Province's operating contribution and capital contributions
  (including its grants for land) to Metrolinx, and its municipal and federal capital contributions, from Metrolinx's
  audited financial statements (metrolinx-annual-reports; 2024-25: metrolinx-fs-2024-25).
- ontario-highway-spending-2005-2025.csv: provincial highways capital (each year's interim figure in the next spring's
  Ontario budget, infrastructure expenditure table; ontario-budgets) and highway operations and maintenance (the actual
  of MTO's Operations and Maintenance sub-item, Public Accounts; ontario-public-accounts).
- ontario-federal-infrastructure-transfers-2005-2025.csv: federal infrastructure-program transfers to Ontario (Public
  Accounts, Schedule 1, actuals).
- Statistics Canada, 2021 Census of Population, from its Geographic Attribute File (population;
  sources/opendata/statcan-2021-population-gta.csv).
"""
import csv
import json
import statistics
from collections import defaultdict

from common import DOLLAR_YEAR, F, read_output, to_dollar_year, write_output

M = 1e6
YEARS = range(2015, 2025)  # the last ten years of spending
GTA_UT = {"1", "10", "14", "21", "27"}  # Toronto (single tier); Durham, Halton, Peel, York regions and their lower tiers
ROADS = {"611", "612", "613", "614", "621", "622", "640", "650", "698"}  # roads, bridges, winter control, parking, lights, other
TRANSIT = {"631", "632"}
GROUPS = ("toronto", "gta_other", "rest")

# each year's dollars -> 2024 dollars, by the construction price index
IDX = read_output("construction_prices")["index_2024"]
def to_2024(year):
    return IDX["2024"] / IDX[str(year)]

def group(row):
    if row["municipality"] == "Toronto C":
        return "toronto"
    return "gta_other" if row["ut"] in GTA_UT else "rest"

# ---------------------------------------------------------------- municipalities (FIR), year by year
fir = defaultdict(list)
for r in csv.DictReader(open("sources/funding/fir2015-2024-transport.csv")):
    fir[int(r["year"])].append(r)

# Canada Community-Building Fund: Toronto puts all of it into the TTC (toronto-243004-gas-tax); elsewhere it also
# funds water, recreation and other assets, so half is assumed to go to transportation, all of it to roads
# (ASSUMPTION, grade D).
CCBF_TRANSPORT = {"toronto": ("transit", 1.0), "gta_other": ("roads", 0.5), "rest": ("roads", 0.5)}

# The provincial gas tax (schedule 10: line 4018 used for transit operations, line 4019 for transit capital) is also in
# schedule 12's Ontario grants for transit (column 01 operating, column 05 capital) in some municipalities' returns
# and not in others': Toronto's column 05 equals its line 4019 to the dollar in 2022 and 2023 ($114,470,039 and
# $116,431,065) and its column 01 its line 4018 in 2019, 2022 and 2023 ($91.6 M), while both columns are empty or
# smaller in its other years, and most municipalities leave them empty. So each line is added only where the
# municipality's column does not already cover it (to within 5%). Where the column is larger, the gas tax is taken to
# be inside it (ASSUMPTION, grade C: it may hold other grants instead, as Toronto's column 05 may in 2015-2017).
GAS_TAX = {"4018": "12 xxxx 01", "4019": "12 xxxx 05"}
# York Region's Ontario grants under "other transportation" (line 698: $270 M in 2015 falling to $16 M in 2022, none
# after, against $12 M to $146 M of its own spending on the line) are Metrolinx's payments for the bus rapidways that
# York Region and its Rapid Transit Corporation built on Metrolinx's behalf (Master Agreement of 2011; metrolinx-fs
# note 10). That money is the Province's capital contribution to Metrolinx, counted there, so here it is neither an
# Ontario grant to a municipality's roads nor, up to the line's spending in the year, York's own spending
# (ASSUMPTION that these grants are those payments, grade C: no return names their source).
YORK_RAPIDWAY = ("York R", "698")

def muni_year(rows):
    """One year's FIR: per (group, mode) gross spending, its public part, and who paid it; with the CCBF, the
    provincial gas tax added to schedule 12's grants (operating, capital) and York's rapidway grants left out, by
    group."""
    v = defaultdict(float)  # (group, mode, item) -> $
    ccbf = defaultdict(float)  # group -> CCBF recognized in the year
    gas = defaultdict(lambda: defaultdict(float))  # municipality -> gas tax lines and the transit grant columns
    york = defaultdict(float)  # York Region's line 698, by column
    groups = {}
    # the CCBF recognized in the year (line 4299, from 2024); before, the Canada gas tax line 4099
    ccbf_line = "4299" if any(r["schedule"] == "10" and r["line"] == "4299" for r in rows) else "4099"
    for r in rows:
        g, line, col, x = group(r), r["line"], r["column"], float(r["value"])
        groups[r["municipality"]] = g
        if r["schedule"] == "10":
            if line == ccbf_line:
                ccbf[g] += x
            elif line in GAS_TAX:
                gas[r["municipality"]][line] += x
            continue
        mode = "roads" if line in ROADS else "transit" if line in TRANSIT else None
        if mode is None:
            continue
        item = {"40 xxxx 11": "expenses", "40 xxxx 16": "amortization", "51 xxxx 03": "capital_additions",
                "12 xxxx 01": "ont", "12 xxxx 05": "ont", "12 xxxx 02": "can", "12 xxxx 06": "can",
                "12 xxxx 03": "other_munis", "12 xxxx 04": "user_fees", "12 xxxx 07": "other_munis"}[col]
        v[(g, mode, item)] += x
        if mode == "transit" and col in GAS_TAX.values():
            gas[r["municipality"]][col] += x
        if (r["municipality"], line) == YORK_RAPIDWAY:
            york[col] += x
    # the gas tax that schedule 12's columns do not already hold
    pgt_op, pgt_cap = defaultdict(float), defaultdict(float)
    for mun, d in gas.items():
        for line, added in (("4018", pgt_op), ("4019", pgt_cap)):
            if d[GAS_TAX[line]] < 0.95 * d[line]:
                added[groups[mun]] += d[line]
    # Metrolinx's payments to York Region, and the spending they paid for
    york_grant = york["12 xxxx 01"] + york["12 xxxx 05"]
    york_spent = min(york_grant, max(york["40 xxxx 11"] - york["40 xxxx 16"] + york["51 xxxx 03"], 0.0))
    v[("gta_other", "roads", "ont")] -= york_grant
    v[("gta_other", "roads", "expenses")] -= york_spent
    muni = {}
    for g in GROUPS:
        for mode in ("roads", "transit"):
            gross = v[(g, mode, "expenses")] - v[(g, mode, "amortization")] + v[(g, mode, "capital_additions")]
            public = gross - v[(g, mode, "user_fees")] - v[(g, mode, "other_munis")]
            ont = v[(g, mode, "ont")] + (pgt_op[g] + pgt_cap[g] if mode == "transit" else 0.0)
            cm, share = CCBF_TRANSPORT[g]
            can = v[(g, mode, "can")] + (ccbf[g] * share if mode == cm else 0.0)
            own = max(public - ont - can, 0.0)
            muni[(g, mode)] = {"gross": gross, "public": ont + can + own, "ont": ont, "can": can, "own": own,
                               "user_fees": v[(g, mode, "user_fees")]}
    return muni, ccbf, pgt_cap, pgt_op, {"grant": york_grant, "spent": york_spent}

# ---------------------------------------------------------------- the Province, Metrolinx and Ottawa, year by year
def fiscal(path):
    return {int(r["fiscal_year"][:4]): r for r in csv.DictReader(open("sources/funding/" + path))}
MX = fiscal("metrolinx-provincial-funding-2005-2025.csv")
HWYS = fiscal("ontario-highway-spending-2005-2025.csv")
FED = fiscal("ontario-federal-infrastructure-transfers-2005-2025.csv")

def year_inputs(y):
    k = to_2024(y)
    muni, ccbf, pgt_cap, pgt_op, york = muni_year(fir[y])
    m, h = MX[y], HWYS[y]
    return {
        "muni": {gm: {key: x * k for key, x in d.items()} for gm, d in muni.items()},
        "ccbf": {g: x * k for g, x in ccbf.items()},
        "pgt_cap": {g: x * k for g, x in pgt_cap.items()},
        "pgt_op": {g: x * k for g, x in pgt_op.items()},
        "york_rapidway": {key: x * k for key, x in york.items()},
        # Metrolinx (GO Transit and UP Express, and the provincial subway, LRT and GO projects): the Province's
        # contribution to its operations, and its capital contributions with its grants for land (as the Public
        # Accounts' transfers to Metrolinx); its capital contributions from municipalities and from Canada.
        "mx_oper": float(m["prov_operating_M"]) * M * k,
        "mx_cap": float(m["prov_capital_incl_land_M"]) * M * k,
        "mx_mun": float(m["municipal_capital_M"]) * M * k,
        "mx_can": float(m["federal_capital_M"]) * M * k,
        # Federal infrastructure-program transfers to Ontario, for every sector.
        "fed_infra": float(FED[y]["infrastructure_programs_musd"]) * M * k,
        # Provincial highways: capital (budget interim) + operations and maintenance (Public Accounts actual).
        "hwy": (float(h["highway_capital_M"]) + float(h["highway_om_subitem_M"])) * M * k,
    }

def median_of(xs):
    """The median of each input across the years, the dictionaries' structure kept."""
    first = xs[0]
    if isinstance(first, dict):
        return {key: median_of([x.get(key, 0.0) for x in xs]) for key in first}
    return statistics.median(xs)

per_year = {y: year_inputs(y) for y in YEARS}
for y in YEARS:  # every year has the same groups, so the medians line up
    for g in GROUPS:
        per_year[y]["ccbf"].setdefault(g, 0.0)
        per_year[y]["pgt_cap"].setdefault(g, 0.0)
        per_year[y]["pgt_op"].setdefault(g, 0.0)
med = median_of([{**i, "muni": {f"{g}|{mo}": d for (g, mo), d in i["muni"].items()}} for i in per_year.values()])
muni = {tuple(gm.split("|")): d for gm, d in med["muni"].items()}
for d in muni.values():  # medians taken one by one: the public part is again the sum of who paid it
    d["public"] = d["ont"] + d["can"] + d["own"]
ccbf, pgt_cap, pgt_op = defaultdict(float, med["ccbf"]), defaultdict(float, med["pgt_cap"]), defaultdict(float, med["pgt_op"])

# ---------------------------------------------------------------- the Province's own spending
MX_PROV_OPER, MX_PROV_CAP = med["mx_oper"], med["mx_cap"]
MX_MUN, MX_CAN = med["mx_mun"], med["mx_can"]
MX_OTHER = MX_MUN + MX_CAN
# Federal infrastructure-program transfers to Ontario, for every sector. Transit is ≈70% of Ontario's allocation under
# the Investing in Canada Infrastructure Program (ASSUMPTION from the program's stream allocations, grade D). What the
# Province passed on to municipalities appears in their FIR as Canada grants; the rest is taken to fund Metrolinx.
FED_INFRA_TO_ONTARIO = med["fed_infra"]
FED_TRANSIT_SHARE = 0.70
fed_muni_transit = sum(muni[(g, "transit")]["can"] for g in GROUPS) - ccbf["toronto"]
fed_via_ontario_to_mx = max(FED_INFRA_TO_ONTARIO * FED_TRANSIT_SHARE - fed_muni_transit, 0.0)
mx_total = MX_PROV_OPER + MX_PROV_CAP + MX_OTHER
# Share of Metrolinx spending in the GTA: GO Transit and UP Express operate in the GTHA and beyond; the capital program is
# the GTA subways, LRTs and GO Expansion, with the Hamilton LRT and the outer ends of GO lines outside. ASSUMPTION 90%, D.
MX_GTA = 0.90
# Provincial highways, capital and operations. Share in the GTA: the region has ≈5% of provincial lane-km but much of the
# expansion (401, 427, QEW, 413) and the costliest urban maintenance. ASSUMPTION 30%, D.
HWY = med["hwy"]
HWY_GTA = 0.30
# Ontario Northland (rail and bus in the north), MTO Estimates 2024-25: operating $73.8 M + capital $266.6 M; outside the
# GTA. (2024-25 only, as it does not reach the GTA's streams.)
ONTC = (73.848 + 266.600) * M

# ---------------------------------------------------------------- the corridors (public spending, 2024 costs)
# Operations + renewal, less fares and the TTC's own revenue, at 2024 ridership for the subways; for the roads,
# rehabilitation + operations. Operations, fares and the TTC's revenue are 2024's; renewal is the model's steady
# annual average (trains and signals over their lives, the capital plans' yearly averages), not what was spent in
# 2024. Original construction is left out.
d = read_output("model")
def line_public(key):
    L = d[key]
    a = L["annual_M"]
    fares_2024 = L["y2024"]["fare_per_trip"] * L["y2024"]["boardings_M"]
    # the TTC's own revenue follows the line's boardings, as its fares do (model.py): at 2024's boardings
    anc_2024 = L["pay_detail_M"]["op_ancillary"] * L["y2024"]["boardings_M"] / L["boardings_M"]
    # (+ the Special Constables, TTC spending that model.py counts with policing instead of operations)
    return (a["opex"] + L["special_constables_M"] + a["renewal"] - fares_2024 - anc_2024) * M / F  # report $ -> 2024 $
corr = {
    "l1": line_public("l1"), "l2": line_public("l2"),
    "h401": (d["h401"]["annual_M"]["rehab"] + d["h401"]["annual_M"]["om"]) * M / F,
    "gdvp": (d["gdvp"]["annual_M"]["rehab"] + d["gdvp"]["annual_M"]["om"]) * M / F,
}

# ---------------------------------------------------------------- assemble
gta_m = {mode: {k: muni[("toronto", mode)][k] + muni[("gta_other", mode)][k] for k in ("public", "ont", "can", "own", "gross", "user_fees")}
         for mode in ("roads", "transit")}
rest_m = {mode: muni[("rest", mode)] for mode in ("roads", "transit")}

ont_gta = (MX_PROV_OPER + MX_PROV_CAP - fed_via_ontario_to_mx) * MX_GTA + HWY * HWY_GTA + gta_m["roads"]["ont"] + gta_m["transit"]["ont"]
# Metrolinx's direct municipal and federal capital contributions are all for GTA work
can_gta = fed_via_ontario_to_mx * MX_GTA + gta_m["roads"]["can"] + gta_m["transit"]["can"] + MX_CAN
mun_gta = gta_m["roads"]["own"] + gta_m["transit"]["own"] + MX_MUN
ont_rest = (MX_PROV_OPER + MX_PROV_CAP - fed_via_ontario_to_mx) * (1 - MX_GTA) + HWY * (1 - HWY_GTA) + rest_m["roads"]["ont"] + rest_m["transit"]["ont"] + ONTC
can_rest = fed_via_ontario_to_mx * (1 - MX_GTA) + rest_m["roads"]["can"] + rest_m["transit"]["can"]

gta_roads = HWY * HWY_GTA + gta_m["roads"]["public"]
gta_transit = (MX_PROV_OPER + MX_PROV_CAP) * MX_GTA + MX_OTHER + gta_m["transit"]["public"]
gta_total = ont_gta + can_gta + mun_gta
assert abs(gta_total - gta_roads - gta_transit) < 1e3, (gta_total, gta_roads + gta_transit)

# ---------------------------------------------------------------- population (2021 Census of Population)
# Ontario, the City of Toronto and the four regions, from Statistics Canada's Geographic Attribute File
# (sources/opendata/statcan-2021-population-gta.csv, made by fetch_open_data.py census).
POP = {r["key"]: int(r["population_2021"])
       for r in csv.DictReader(open("sources/opendata/statcan-2021-population-gta.csv", encoding="utf-8"))}
POP["gta"] = sum(POP[k] for k in ("toronto", "durham", "york", "peel", "halton"))
# Corridor users as full-time-commuter equivalents (rider-years, as in model.py) from the model at its usage year
# (the default: pre-pandemic), each line on its own: for money per trip.
users = {k: d[k]["rider_years_k"] * 1e3 for k in ("l1", "l2", "h401", "gdvp")}
# People who use each corridor pair on an average weekday (the population stream): its one-way trips that day ÷ 2, as
# each makes a trip there and back. A trip that changes between Line 1 and Line 2 counts once, and so does a trip on
# both the 401 and the Gardiner-DVP (linked_trips.py). Some 401 users live outside the GTA.
LJ = read_output("linked_trips")
pb, eb = LJ["subways"]["share"][1], LJ["expressways"]["share"][1]
people = {"subs": (d["l1"]["weekday_trips"] + d["l2"]["weekday_trips"]) * pb / 2,
          "hwys": (d["h401"]["weekday_trips"] + d["gdvp"]["weekday_trips"]) * eb / 2}

out = {
    "M": {
        "ontario": ont_gta + ont_rest, "canada": can_gta + can_rest,
        "ont_gta": ont_gta, "ont_rest": ont_rest, "can_gta": can_gta, "can_rest": can_rest, "mun_gta": mun_gta,
        "gta": gta_total, "rest": ont_rest + can_rest,
        # the rest of Ontario's municipalities' own money, which the streams leave out, and the rest with it: on the
        # same footing as the GTA's total, which has its municipalities' own money
        "mun_rest": rest_m["roads"]["own"] + rest_m["transit"]["own"],
        "rest_with_municipal": ont_rest + can_rest + rest_m["roads"]["own"] + rest_m["transit"]["own"],
        "gta_roads": gta_roads, "gta_transit": gta_transit,
        "corridors": corr,
        "other_roads": gta_roads - corr["h401"] - corr["gdvp"], "other_transit": gta_transit - corr["l1"] - corr["l2"],
    },
    "parts": {
        "metrolinx_total": mx_total, "metrolinx_gta": (MX_PROV_OPER + MX_PROV_CAP) * MX_GTA + MX_OTHER, "mx_gta_share": MX_GTA,
        "highways_total": HWY, "highways_gta": HWY * HWY_GTA, "hwy_gta_share": HWY_GTA,
        "fed_via_ontario_to_metrolinx": fed_via_ontario_to_mx, "fed_infra_to_ontario": FED_INFRA_TO_ONTARIO,
        "muni": {f"{g}_{m}": x for (g, m), x in muni.items()}, "ccbf": dict(ccbf), "pgt_cap": dict(pgt_cap),
        "pgt_op": dict(pgt_op), "york_rapidway": med["york_rapidway"],
    },
    "years": {"first": YEARS[0], "last": YEARS[-1]},  # the years whose median is taken
    "pop": {**POP, "rest": POP["ontario"] - POP["gta"], "users": users, "people": people,
            "other_gta": POP["gta"] - sum(people.values())},
}
# ---------------------------------------------------------------- the same streams, scaled
# Money per person affected, for each node of the money stream: provincial and federal money per Ontarian, the GTA
# municipalities' own money and everything spent in the GTA (by mode, and on the other roads and transit) per GTA
# resident, the rest of Ontario's per resident there, and each corridor pair's money per person using it on a weekday.
# And the reverse for the population stream: people per $1 M of the public money that reaches them.
mm, pp, uu = out["M"], out["pop"], out["pop"]["users"]
hw_m, sb_m = corr["h401"] + corr["gdvp"], corr["l1"] + corr["l2"]
hw_u, sb_u = people["hwys"], people["subs"]  # people on an average weekday
rest_muni_own = rest_m["roads"]["own"] + rest_m["transit"]["own"]
out["per_person"] = {
    "ont": mm["ontario"] / pp["ontario"], "can": mm["canada"] / pp["ontario"], "mun": mm["mun_gta"] / pp["gta"],
    "gta": mm["gta"] / pp["gta"], "rest": mm["rest"] / pp["rest"],
    "rest_with_municipal": (mm["rest"] + rest_muni_own) / pp["rest"],
    "roads": mm["gta_roads"] / pp["gta"], "transit": mm["gta_transit"] / pp["gta"],
    "hwys": hw_m / hw_u, "subs": sb_m / sb_u,
    "oroads": mm["other_roads"] / pp["gta"], "otransit": mm["other_transit"] / pp["gta"],
}
out["people_per_M"] = {
    "on": pp["ontario"] / (mm["ontario"] + mm["canada"] + mm["mun_gta"]) * M,
    "gta": pp["gta"] / mm["gta"] * M, "rest": pp["rest"] / mm["rest"] * M,
    "rest_with_municipal": pp["rest"] / (mm["rest"] + rest_muni_own) * M,
    "hwys": hw_u / hw_m * M, "subs": sb_u / sb_m * M,
    "other": pp["other_gta"] / (mm["other_roads"] + mm["other_transit"]) * M,
}
out["rest_municipal_own"] = rest_muni_own

# ---------------------------------------------------------------- each stream re-sized by the other quantity
# Same nodes and links, with the heights of the money stream measured in people and those of the population stream in
# dollars, so that the bands still add up:
#   money topology in people: each place's residents (GTA, rest of Ontario), split among the payers by their share of
#   the money spent there; the GTA's residents split between roads and transit by how GTHA residents commuted in 2016
#   (City of Toronto 2016 Census backgrounder, Table 4: of 3,213,230 commuters, 716,415 by public transit; walking,
#   cycling and other modes, which use the streets, go with roads); the corridors' users, and the rest of each mode.
#   population topology in dollars: the money that reaches each group (as in the money stream).
GTHA_COMMUTERS, GTHA_TRANSIT = 3_213_230, 716_415
transit_share = GTHA_TRANSIT / GTHA_COMMUTERS
gp, rp = pp["gta"], pp["rest"]
link_pop = {
    ("ont", "gta"): gp * mm["ont_gta"] / mm["gta"], ("can", "gta"): gp * mm["can_gta"] / mm["gta"],
    ("mun", "gta"): gp * mm["mun_gta"] / mm["gta"],
    ("ont", "rest"): rp * mm["ont_rest"] / mm["rest"], ("can", "rest"): rp * mm["can_rest"] / mm["rest"],
    ("gta", "roads"): gp * (1 - transit_share), ("gta", "transit"): gp * transit_share,
    ("roads", "hwys"): hw_u, ("roads", "oroads"): gp * (1 - transit_share) - hw_u,
    ("transit", "subs"): sb_u, ("transit", "otransit"): gp * transit_share - sb_u,
}
out["money_topology_in_people"] = {"links": {f"{a}>{b}": x for (a, b), x in link_pop.items()}, "transit_share": transit_share}
link_money = {
    ("on", "gta"): mm["gta"], ("on", "rest"): mm["rest"],
    ("gta", "hwys"): hw_m, ("gta", "subs"): sb_m, ("gta", "other"): mm["other_roads"] + mm["other_transit"],
}
out["population_topology_in_money"] = {"links": {f"{a}>{b}": x for (a, b), x in link_money.items()}}

# 2024 spending, expressed in report dollars. People are not money; people per $1 M scale the other way.
def _money(p):
    top = p.split(".")[0]
    return top not in ("pop", "money_topology_in_people", "people_per_M", "years") and not p.endswith("_share")
out = to_dollar_year(out, money=_money)
out["people_per_M"] = {k: v / F for k, v in out["people_per_M"].items()}
out["dollars"] = {"year": DOLLAR_YEAR, "from_2024": F}
write_output("gta_flows", out, doc=__doc__, reads=["construction_prices", "model", "linked_trips", "sources/funding/", "sources/opendata/"])

B = 1e9
m = out["M"]
print(f"Ontario {m['ontario']/B:.2f} B (GTA {m['ont_gta']/B:.2f}, rest {m['ont_rest']/B:.2f}); Canada {m['canada']/B:.2f} B (GTA {m['can_gta']/B:.2f}, rest {m['can_rest']/B:.2f}); GTA municipal own {m['mun_gta']/B:.2f} B")
print(f"GTA {m['gta']/B:.2f} B: roads {m['gta_roads']/B:.2f}, transit {m['gta_transit']/B:.2f}")
print("corridors", {k: round(x / M) for k, x in corr.items()}, "other roads", round(m["other_roads"] / M), "other transit", round(m["other_transit"] / M))
for (g, mode), x in muni.items():
    print(f"  {g:10s} {mode:8s} gross {x['gross']/M:7.0f}  fees {x['user_fees']/M:6.0f}  public {x['public']/M:7.0f} = ont {x['ont']/M:6.0f} + can {x['can']/M:6.0f} + own {x['own']/M:7.0f}")
print("fed via Ontario to Metrolinx", round(fed_via_ontario_to_mx / M), "ccbf", {k: round(x / M) for k, x in ccbf.items()})
print("pop", POP["gta"], {k: round(x) for k, x in users.items()})
print("per person", {k: round(v) for k, v in out["per_person"].items()})
print("people per $1 M", {k: round(v) for k, v in out["people_per_M"].items()})
print("money topology in people", {k: round(v / 1e3) for k, v in out["money_topology_in_people"]["links"].items()})
