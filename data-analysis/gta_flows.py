"""Who pays for transportation in Ontario, how much of it is spent in the GTA, and on what: the money stream of the
report's alluvial diagram, with a parallel population stream. Writes data-analysis/output/gta_flows.json. Run after
model.py (data-analysis/run_all.py runs both in order).

Money is public money only (fares and other user fees are left out, as in the report's net public cost) and is
*spending*: operating spending plus capital investment in the year, not the amortized cost used elsewhere in the report.
Years: municipal calendar 2024; provincial and Metrolinx fiscal 2024-25.

Sources (sources/funding/, text in sources/text/):
- Municipal Financial Information Returns (FIR) 2024, Ontario Ministry of Municipal Affairs and Housing, open data:
  fir2024-transport.csv, extracted from schedules 40 (expenses), 51 (capital assets), 12 (grants and user fees by
  function) and 10 (gas tax and Canada Community-Building Fund) for every municipality, transportation lines only.
- Metrolinx audited financial statements 2024-25 (metrolinx-fs-2024-25): provincial operating contribution and capital
  contributions by source.
- Ontario Budget 2025, Table 3.11 (provincial highways capital, 2024-25 interim) and Table 3.9 (federal infrastructure
  program transfers to Ontario, 2024-25 interim); MTO Expenditure Estimates 2024-25 (mto-estimates-2024-25; Operations).
- Statistics Canada, 2021 Census of Population (population).
"""
import csv
import json
from collections import defaultdict

from common import read_output, write_output

M = 1e6
GTA_UT = {"1", "10", "14", "21", "27"}  # Toronto (single tier); Durham, Halton, Peel, York regions and their lower tiers
ROADS = {"611", "612", "613", "614", "621", "622", "640", "650", "698"}  # roads, bridges, winter control, parking, lights, other
TRANSIT = {"631", "632"}

def group(row):
    if row["municipality"] == "Toronto C":
        return "toronto"
    return "gta_other" if row["ut"] in GTA_UT else "rest"

# ---------------------------------------------------------------- municipalities (FIR 2024)
v = defaultdict(float)  # (group, mode, item) -> $
ccbf = defaultdict(float)  # group -> CCBF recognized in the year
pgt_cap = defaultdict(float)  # group -> provincial gas tax used for transit capital
for r in csv.DictReader(open("sources/funding/fir2024-transport.csv")):
    g, line, col, x = group(r), r["line"], r["column"], float(r["value"])
    if r["schedule"] == "10":
        if line == "4299":
            ccbf[g] += x
        elif line == "4019":
            pgt_cap[g] += x
        continue
    mode = "roads" if line in ROADS else "transit" if line in TRANSIT else None
    if mode is None:
        continue
    item = {"40 xxxx 11": "expenses", "40 xxxx 16": "amortization", "51 xxxx 03": "capital_additions",
            "12 xxxx 01": "ont", "12 xxxx 05": "ont", "12 xxxx 02": "can", "12 xxxx 06": "can",
            "12 xxxx 03": "other_munis", "12 xxxx 04": "user_fees", "12 xxxx 07": "other_munis"}[col]
    v[(g, mode, item)] += x

# Canada Community-Building Fund: Toronto puts all of it into the TTC (toronto-243004-gas-tax); elsewhere it also
# funds water, recreation and other assets, so half is assumed to go to transportation, all of it to roads
# (ASSUMPTION, grade D).
CCBF_TRANSPORT = {"toronto": ("transit", 1.0), "gta_other": ("roads", 0.5), "rest": ("roads", 0.5)}

muni = {}
for g in ("toronto", "gta_other", "rest"):
    for mode in ("roads", "transit"):
        gross = v[(g, mode, "expenses")] - v[(g, mode, "amortization")] + v[(g, mode, "capital_additions")]
        public = gross - v[(g, mode, "user_fees")] - v[(g, mode, "other_munis")]
        ont = v[(g, mode, "ont")] + (pgt_cap[g] if mode == "transit" else 0.0)
        cm, share = CCBF_TRANSPORT[g]
        can = v[(g, mode, "can")] + (ccbf[g] * share if mode == cm else 0.0)
        own = max(public - ont - can, 0.0)
        muni[(g, mode)] = {"gross": gross, "public": ont + can + own, "ont": ont, "can": can, "own": own,
                           "user_fees": v[(g, mode, "user_fees")]}

# ---------------------------------------------------------------- the Province's own spending
# Metrolinx, fiscal 2024-25 (metrolinx-fs-2024-25): contribution from the Province $1,288.9 M (operating) and capital
# contributions from the Province $7,681.8 M, municipalities $9.5 M, Canada $1.3 M. Federal money for the provincial
# subway projects reaches Metrolinx through the Province.
MX_PROV_OPER = 1_288.853 * M
MX_PROV_CAP = 7_681.841 * M
MX_OTHER = (9.464 + 1.263) * M
# Federal infrastructure-program transfers to Ontario, 2024-25 interim: $1,222 M (Ontario Budget 2025, Table 3.9), for
# every sector. Transit is ≈70% of Ontario's allocation under the Investing in Canada Infrastructure Program (ASSUMPTION
# from the program's stream allocations, grade D). What the Province passed on to municipalities appears in their FIR
# as Canada grants; the rest is taken to fund Metrolinx.
FED_INFRA_TO_ONTARIO = 1_222 * M
FED_TRANSIT_SHARE = 0.70
fed_muni_transit = sum(muni[(g, "transit")]["can"] for g in ("toronto", "gta_other", "rest")) - ccbf["toronto"]
fed_via_ontario_to_mx = max(FED_INFRA_TO_ONTARIO * FED_TRANSIT_SHARE - fed_muni_transit, 0.0)
mx_total = MX_PROV_OPER + MX_PROV_CAP + MX_OTHER
# Share of Metrolinx spending in the GTA: GO Transit and UP Express operate in the GTHA and beyond; the capital program is
# the GTA subways, LRTs and GO Expansion, with the Hamilton LRT and the outer ends of GO lines outside. ASSUMPTION 90%, D.
MX_GTA = 0.90
# Provincial highways: capital 2024-25 interim $3,387 M (Ontario Budget 2025, Table 3.11); operations (maintenance,
# winter control, traffic management) $652 M (MTO Estimates 2024-25, vote 2707). Share in the GTA: the region has ≈5% of
# provincial lane-km but much of the expansion (401, 427, QEW, 413) and the costliest urban maintenance. ASSUMPTION 30%, D.
HWY = 3_387 * M + 652 * M
HWY_GTA = 0.30
# Ontario Northland (rail and bus in the north), MTO Estimates 2024-25: operating $73.8 M + capital $266.6 M; outside the GTA.
ONTC = (73.848 + 266.600) * M

# ---------------------------------------------------------------- the corridors (2024 public spending)
# Operations + renewal, less fares and the TTC's own revenue, at 2024 ridership for the subways (money actually spent in
# 2024); for the roads, rehabilitation + operations. Original construction is not 2024 spending and is left out.
d = read_output("model")
def line_public(key):
    L = d[key]
    a = L["annual_M"]
    fares_2024 = L["y2024"]["fare_per_trip"] * L["y2024"]["boardings_M"]
    # the TTC's own revenue is a fixed share of the operating subsidy (opex - fares); recompute it at 2024 fares
    anc_2024 = (a["opex"] - fares_2024) * L["pay_detail_M"]["op_ancillary"] / (a["opex"] - a["fares"])
    return (a["opex"] + a["renewal"] - fares_2024 - anc_2024) * M
corr = {
    "l1": line_public("l1"), "l2": line_public("l2"),
    "h401": (d["h401"]["annual_M"]["rehab"] + d["h401"]["annual_M"]["om"]) * M,
    "gdvp": (d["gdvp"]["annual_M"]["rehab"] + d["gdvp"]["annual_M"]["om"]) * M,
}

# ---------------------------------------------------------------- assemble
gta_m = {mode: {k: muni[("toronto", mode)][k] + muni[("gta_other", mode)][k] for k in ("public", "ont", "can", "own", "gross", "user_fees")}
         for mode in ("roads", "transit")}
rest_m = {mode: muni[("rest", mode)] for mode in ("roads", "transit")}

ont_gta = (MX_PROV_OPER + MX_PROV_CAP - fed_via_ontario_to_mx) * MX_GTA + HWY * HWY_GTA + gta_m["roads"]["ont"] + gta_m["transit"]["ont"]
# Metrolinx's direct municipal ($9.5 M, York Region and Toronto) and federal ($1.3 M) contributions are all for GTA work
can_gta = fed_via_ontario_to_mx * MX_GTA + gta_m["roads"]["can"] + gta_m["transit"]["can"] + 1.263 * M
mun_gta = gta_m["roads"]["own"] + gta_m["transit"]["own"] + 9.464 * M
ont_rest = (MX_PROV_OPER + MX_PROV_CAP - fed_via_ontario_to_mx) * (1 - MX_GTA) + HWY * (1 - HWY_GTA) + rest_m["roads"]["ont"] + rest_m["transit"]["ont"] + ONTC
can_rest = fed_via_ontario_to_mx * (1 - MX_GTA) + rest_m["roads"]["can"] + rest_m["transit"]["can"]

gta_roads = HWY * HWY_GTA + gta_m["roads"]["public"]
gta_transit = (MX_PROV_OPER + MX_PROV_CAP) * MX_GTA + MX_OTHER + gta_m["transit"]["public"]
gta_total = ont_gta + can_gta + mun_gta
assert abs(gta_total - gta_roads - gta_transit) < 1e3, (gta_total, gta_roads + gta_transit)

# ---------------------------------------------------------------- population (2021 Census of Population)
POP = {"ontario": 14_223_942, "toronto": 2_794_356, "durham": 696_992, "york": 1_173_334, "peel": 1_451_022, "halton": 596_637}
POP["gta"] = sum(POP[k] for k in ("toronto", "durham", "york", "peel", "halton"))
# Corridor users as full-time-commuter equivalents (rider-years: 480 one-way trips) from the model's base case
# (pre-pandemic usage). They overlap (a rider who changes trains counts on both lines) and some 401 users live outside
# the GTA, so they are equivalents, not distinct residents.
users = {k: d[k]["rider_years_k"] * 1e3 for k in ("l1", "l2", "h401", "gdvp")}

out = {
    "M": {
        "ontario": ont_gta + ont_rest, "canada": can_gta + can_rest,
        "ont_gta": ont_gta, "ont_rest": ont_rest, "can_gta": can_gta, "can_rest": can_rest, "mun_gta": mun_gta,
        "gta": gta_total, "rest": ont_rest + can_rest,
        "gta_roads": gta_roads, "gta_transit": gta_transit,
        "corridors": corr,
        "other_roads": gta_roads - corr["h401"] - corr["gdvp"], "other_transit": gta_transit - corr["l1"] - corr["l2"],
    },
    "parts": {
        "metrolinx_total": mx_total, "metrolinx_gta": (MX_PROV_OPER + MX_PROV_CAP) * MX_GTA + MX_OTHER, "mx_gta_share": MX_GTA,
        "highways_total": HWY, "highways_gta": HWY * HWY_GTA, "hwy_gta_share": HWY_GTA,
        "fed_via_ontario_to_metrolinx": fed_via_ontario_to_mx, "fed_infra_to_ontario": FED_INFRA_TO_ONTARIO,
        "muni": {f"{g}_{m}": x for (g, m), x in muni.items()}, "ccbf": dict(ccbf), "pgt_cap": dict(pgt_cap),
    },
    "pop": {**POP, "rest": POP["ontario"] - POP["gta"], "users": users,
            "other_gta": POP["gta"] - sum(users.values())},
}
write_output("gta_flows", out, doc=__doc__, reads=["model", "sources/funding/"])

B = 1e9
m = out["M"]
print(f"Ontario {m['ontario']/B:.2f} B (GTA {m['ont_gta']/B:.2f}, rest {m['ont_rest']/B:.2f}); Canada {m['canada']/B:.2f} B (GTA {m['can_gta']/B:.2f}, rest {m['can_rest']/B:.2f}); GTA municipal own {m['mun_gta']/B:.2f} B")
print(f"GTA {m['gta']/B:.2f} B: roads {m['gta_roads']/B:.2f}, transit {m['gta_transit']/B:.2f}")
print("corridors", {k: round(x / M) for k, x in corr.items()}, "other roads", round(m["other_roads"] / M), "other transit", round(m["other_transit"] / M))
for (g, mode), x in muni.items():
    print(f"  {g:10s} {mode:8s} gross {x['gross']/M:7.0f}  fees {x['user_fees']/M:6.0f}  public {x['public']/M:7.0f} = ont {x['ont']/M:6.0f} + can {x['can']/M:6.0f} + own {x['own']/M:7.0f}")
print("fed via Ontario to Metrolinx", round(fed_via_ontario_to_mx / M), "ccbf", {k: round(x / M) for k, x in ccbf.items()})
print("pop", POP["gta"], {k: round(x) for k, x in users.items()})
