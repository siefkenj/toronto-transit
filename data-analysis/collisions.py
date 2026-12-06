"""People killed and injured on each corridor, the health care their injuries need, and who pays for it.

Casualties a year (2015-2019, before the pandemic, like the report's usage):
  - 401: MTO's Ontario Road Safety Annual Report (ORSAR) gives collisions, people killed and people injured on the
    provincial highways inside Toronto each year (Table 4.1, "Toronto: Provincial Highway"). Divided by the
    vehicle-km on those highways (MTO AADT x section length, sources/opendata/mto-aadt-toronto-2015-2019.csv) this
    is a rate, which is applied to the 401 segment's vehicle-km. No count for the segment itself is published.
  - Gardiner-DVP: people killed are counted from the City's KSI data (killed or seriously injured, one row per
    person; sources/opendata/ksi-gardiner-dvp.csv): collisions whose first street is the Gardiner or the DVP
    mainline, the DVP south of the 401. The Toronto Police's all-collision data puts expressway collisions at
    nearby intersections and cannot be counted reliably, so people injured use the Toronto freeway rate above. The
    KSI data supports this: the Gardiner-DVP's rate of people killed or seriously injured per vehicle-km is close to
    the Toronto freeways'.
  - Subways: customer injuries are the TTC's subway injury rate per million boardings (2019, read from the chart in
    the CEO's Report of March 2020) times each line's boardings. People struck by trains or fallen to the tracks are
    the TTC's 2019 count (Platform Edge Door business case, Table 5), split between the lines by the delay log's
    "Priority One - train in contact with person" incidents in 2019. About three in four people hit by a train
    were harming themselves (Ho et al. 2021).
Severity of the police-reported injured (ORSAR 2019 Table 2.1, drivers and passengers): admitted to hospital,
treated in emergency and released, or not taken to hospital.

Health care per person (report dollars). Road injuries, per police-reported injured person:
  - Public (hospitals, OHIP physicians, other public programs), central: the same method as the subway's, Public
    Health Ontario's direct cost per motor vehicle case (2019) by severity: admitted (a hospital stay, and lasting
    disability at PHO's rate of disabilities per hospitalized case) or treated in emergency, plus the public share of
    ambulance trips. High: the lifetime public cost of one year's motor vehicle injuries in Ontario (HSPRN 2016)
    divided by the injuries police reported (ORSAR), which also takes in injuries police never record and care
    beyond the first year (and off-road and non-traffic crashes, which HSPRN's case list includes).
  - Auto insurers: the accident benefits paid for medical, rehabilitation and attendant care (GISA 2013, in the
    Marshall review) divided by the same injuries.
  - Low: police-reported injuries only, with the public first-year cost per hospital-treated case and the accident
    benefits invoiced per claimant (IBC HCDB, which excludes attendant care and drugs). High: the 2013 totals over
    2019's lower police counts (claims did not fall with them), accident benefits scaled by HCDB's 2013-2019 rise.
    (HSPRN's lifetime cost over 2013's police counts, the former central figure, lies between PHO's and the high.)
  - Ontario's health plan cannot recover its costs from a driver insured in Ontario (Health Insurance Act
    s. 30(5)). Instead, auto insurers pay a fixed $142,327,944 a year toward them (Insurance Act s. 14.1; O. Reg.
    401/96, unchanged since 2006), spread here over Ontario's police-recorded injuries (2019) at the same public cost per
    injury as each bound, so each corridor gets the share that its injuries' public cost is of Ontario's.
Subway injuries (Public Health Ontario 2024, cost per case in 2019): falls on stairs for customers; motor vehicle
injuries for people struck by trains (hospital stay, and lasting disability at the motor vehicle rate per admitted
case, as the roads). Accident benefits do not apply to a
subway ("automobile" excludes rolling stock that runs on rails, Insurance Act s. 1), so the private share is only
the rider's own health plan and pocket (assumed). The TTC's own claims costs are in its operating budget already.
Death: the direct health cost of a motor vehicle death (ambulance, emergency care, coroner; PHO 2024).
"""
import csv
from collections import Counter, defaultdict

from common import TRIPS_PER_RIDER_YEAR, read_output, to_base, write_output
from subway_delays import read_rows

YEARS = range(2015, 2020)

# ---------------------------------------------------------------- road casualties
# ORSAR Table 4.1, Toronto, "Provincial Highway" row: (collisions, people killed, people injured).
ORSAR_TORONTO_PH = {2015: (7753, 10, 2161), 2016: (7070, 12, 1930), 2017: (7764, 6, 2007),
                    2018: (8404, 7, 2186), 2019: (8609, 8, 1944)}
# ORSAR 2019 Table 2.1, drivers + passengers by severity of injury (none excluded).
OCCUPANTS = {"minimal": 12964 + 5591, "minor": 14482 + 5934, "major": 589 + 248}
# ORSAR 2019, people injured in Ontario (historical table): 2013 and 2019.
ON_INJURED = {2013: 59570, 2019: 47027}
# MTO AADT rows inside Toronto: the 401 from Kingston Rd to Renforth Dr, whose last section (to the city limit) is
# counted at half; the 400, 404, 409 and 427.
RENFORTH = 47672


def toronto_ph_vkm():
    vkm = defaultdict(float)
    for r in csv.DictReader(open("sources/opendata/mto-aadt-toronto-2015-2019.csv", encoding="utf-8")):
        v = float(r["Length"]) * float(r["AADT"].replace(",", "")) * 365
        vkm[int(r["Year"])] += v / 2 if r["Hwy No"] == "401" and int(r["LHRS"]) == RENFORTH else v
    return vkm


def gdvp_ksi():
    """People killed and seriously injured a year on the Gardiner and DVP mainlines (DVP south of the 401)."""
    out = defaultdict(Counter)
    for r in csv.DictReader(open("sources/opendata/ksi-gardiner-dvp.csv", encoding="utf-8")):
        s1 = r["stname1"].upper()
        if "RAMP" in s1:
            continue
        if "GARDINER" in s1 or " FGX" in f" {s1}":
            road = "gardiner"
        elif "DON VALLEY P" in s1 or " DVP" in f" {s1}":
            if float(r["latitude"]) >= 43.760:
                continue
            road = "dvp"
        else:
            continue
        y = int(r["accdate"][:4])
        out[y]["killed"] += r["injury"] == "Fatal"
        out[y]["serious"] += r["injury"] == "Major"
    return out


# ---------------------------------------------------------------- health care per person (source-year dollars)
HSPRN_PV_2013 = 383_099_805  # lifetime public cost of the MVAs of 2013/14 (2013 $)
HSPRN_FIRST_YEAR_CASE = 3_134  # first-year public cost per hospital-treated MVA case (2013 $, Table 2a)
GISA_CARE_2013 = 1_406_773_177  # accident benefits: medical, rehabilitation, attendant care (2013, Marshall App. V)
HCDB = {2013: 635_713_946, 2019: 347_535_097 + 394_874_077}  # accident benefits invoiced (IBC HCDB)
HCDB_PER_CLAIMANT_2019 = (347_535_097 + 394_874_077) / (34_143 + 39_064)
LEVY = 142_327_944  # O. Reg. 401/96 s. 2(1), nominal, a year since 2006
# Ambulance: ~$1,600 a transport in Toronto (2025 budget notes: $360 M for emergency care and dispatch, ~225,000
# transports), 65% of it public (provincial and City shares); assumed: 40% of hospital-treated injuries arrive by
# ambulance.
AMBULANCE = 1_600 * to_base(2025) * 0.65 * 0.40
# PHO 2024, direct cost per case (2019 $): (killed, hospitalized, ED, lasting disability)
PHO = {"motor vehicle": (3_480_121 / 392, 142_901_852 / 4_483, 233_024_247 / 67_329, 48_782_970 / 1_017),
       "falls on stairs": (2_071_709 / 228, 111_266_682 / 4_504, 125_479_611 / 55_766, 31_918_897 / 1_103)}
MV_DISABLED_PER_ADMITTED = 1_017 / 4_483  # PHO 2019: motor vehicle cases with lasting disability per hospitalized case
STAIRS_ADMITTED = 4_504 / (4_504 + 55_766)  # of hospital-treated stair falls, the share admitted (PHO 2019)

# ---------------------------------------------------------------- subway casualties
SUBWAY_INJURY_RATE = (1.0, 1.14, 1.25)  # customer injuries per million boardings, 2019 (low, central, high)
TO_HOSPITAL = (0.3, 0.5, 0.7)  # assumed: share of reported customer injuries treated in hospital
TRACK_2019 = {"killed": 12, "major": 5, "minor": 26}  # PED business case Table 5, 2019
SELF_HARM = 39 / 51  # Ho et al. 2021: people hit by a train, St. Michael's Hospital 2010-2018
SUBWAY_PRIVATE = (0.05, 0.15, 0.30)  # assumed: rider's own plan and pocket, share of the total health cost


def rates():
    """Everything that does not depend on how much each corridor is used: casualty rates, counts and costs per case.
    model.py calls this (and road() and subway() below) to put the public health-care cost in each corridor's total;
    main() uses the same functions for the report's tables. Money in report dollars."""
    vkm = toronto_ph_vkm()
    vkm_5 = sum(vkm[y] for y in YEARS)
    rate = {k: sum(ORSAR_TORONTO_PH[y][i] for y in YEARS) / vkm_5 for i, k in enumerate(("collisions", "killed", "injured"))}
    rate_2019 = {k: ORSAR_TORONTO_PH[2019][i] / vkm[2019] for i, k in enumerate(("collisions", "killed", "injured"))}
    n_occ = sum(OCCUPANTS.values())
    sev = {k: v / n_occ for k, v in OCCUPANTS.items()}
    hosp_share = sev["minor"] + sev["major"]

    ksi = gdvp_ksi()
    g_killed = sum(ksi[y]["killed"] for y in YEARS) / len(YEARS)
    g_serious = sum(ksi[y]["serious"] for y in YEARS) / len(YEARS)
    g_killed_10 = sum(ksi[y]["killed"] for y in range(2015, 2025)) / 10

    # Health care per police-reported injured person and per death, report dollars: (low, central, high).
    f13, f19 = to_base(2013), to_base(2019)
    mv_ = PHO["motor vehicle"]
    disabled = MV_DISABLED_PER_ADMITTED
    pho = (sev["major"] * (mv_[1] + disabled * mv_[3]) + sev["minor"] * mv_[2]) * f19 + hosp_share * AMBULANCE
    pub = (hosp_share * HSPRN_FIRST_YEAR_CASE * f13 + hosp_share * AMBULANCE,
           pho,
           HSPRN_PV_2013 / ON_INJURED[2019] * f13 + hosp_share * AMBULANCE)
    hsprn_2013 = HSPRN_PV_2013 / ON_INJURED[2013] * f13 + hosp_share * AMBULANCE
    ins = (HCDB_PER_CLAIMANT_2019 * f19,
           GISA_CARE_2013 / ON_INJURED[2013] * f13,
           GISA_CARE_2013 * HCDB[2019] / HCDB[2013] / ON_INJURED[2019] * f19)
    death = PHO["motor vehicle"][0] * f19
    # The insurers' fixed levy, spread over Ontario's police-recorded injuries (2019) at the same public cost per
    # injury as each bound, so it repays the same share wherever that cost is spent; at most all of it.
    levy_share = [min(1.0, LEVY / (p * ON_INJURED[2019])) for p in pub]

    # Subways: people struck by trains split by the delay log's 2019 Priority One incidents.
    rows = read_rows("sources/opendata/ttc-subway-delay-2019.xlsx")
    head = {v: k for k, v in rows[0].items()}
    p1 = Counter(r.get(head["Line"]) for r in rows[1:] if r.get(head["Code"]) == "MUPR1")
    track_share = {"l1": p1["YU"] / (p1["YU"] + p1["BD"]), "l2": p1["BD"] / (p1["YU"] + p1["BD"])}
    mv, st = [x * f19 for x in PHO["motor vehicle"]], [x * f19 for x in PHO["falls on stairs"]]
    return {"vkm": vkm, "rate": rate, "rate_2019": rate_2019, "sev": sev, "hosp_share": hosp_share,
            "g_killed": g_killed, "g_serious": g_serious, "g_killed_10": g_killed_10, "pub": pub,
            "hsprn_2013": hsprn_2013, "ins": ins, "death": death, "levy_share": levy_share, "p1": p1,
            "track_share": track_share, "mv": mv, "st": st}


def road(key, X, R):
    """A road's casualties and their health care a year. X: its use (vkm_B, car_vkm_B, car_trips_M, car_pkm_B)."""
    rate, sev = R["rate"], R["sev"]
    v = X["vkm_B"] * 1e9
    killed = rate["killed"] * v if key == "h401" else R["g_killed"]
    injured = rate["injured"] * v
    car = X["car_vkm_B"] / X["vkm_B"]  # cars' share of the vehicle-km (trucks' casualties are left out per trip)
    trips = X["car_trips_M"] * 1e6
    public = [injured * p + killed * R["death"] for p in R["pub"]]
    insurers = [injured * i for i in R["ins"]]
    levy = [p * x for p, x in zip(public, R["levy_share"])]
    per_trip = {
        "public": [p * car / trips for p in public],
        "levy": [x * car / trips for x in levy],
        "net_public": [(p - l) * car / trips for p, l in zip(public, levy)],
        "insurers": [i * car / trips for i in insurers],
        "total": [(p + i) * car / trips for p, i in zip(public, insurers)],
    }
    return {"killed": killed, "injured": injured, "admitted": injured * sev["major"],
            "emergency": injured * sev["minor"], "collisions": rate["collisions"] * v,
            "public_M": [p / 1e6 for p in public], "levy_M": [x / 1e6 for x in levy],
            "insurers_M": [i / 1e6 for i in insurers], "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()},
            "per_M_pkm": [(p + i) * car / (X["car_pkm_B"] * 1e9) * 1e6 for p, i in zip(public, insurers)],
            "killed_injured_per_B_pkm": (killed + injured) * car / X["car_pkm_B"]}


def subway(key, X, R):
    """A line's casualties and their health care a year. X: its use (boardings_M, pkm_M)."""
    mv, st = R["mv"], R["st"]
    b = X["boardings_M"]
    cust = [r * b for r in SUBWAY_INJURY_RATE]
    public_c = []
    for i in range(3):
        hosp = cust[i] * TO_HOSPITAL[i]
        public_c.append(hosp * STAIRS_ADMITTED * st[1] + hosp * (1 - STAIRS_ADMITTED) * st[2] + hosp * AMBULANCE)
    t = {k: v * R["track_share"][key] for k, v in TRACK_2019.items()}
    # admitted: a hospital stay, and lasting disability at the motor vehicle rate per admitted case (as the roads)
    t_cost = t["killed"] * mv[0] + t["major"] * (mv[1] + MV_DISABLED_PER_ADMITTED * mv[3]) + t["minor"] * mv[2]
    public_t = [t_cost * 0.6, t_cost, t_cost * 1.5]
    public = [c + tr for c, tr in zip(public_c, public_t)]
    private = [p * s / (1 - s) for p, s in zip(public, SUBWAY_PRIVATE)]
    trips = b * 1e6
    per_trip = {"public": [p / trips for p in public], "levy": [0, 0, 0], "net_public": [p / trips for p in public],
                "insurers": [0, 0, 0], "private": [p / trips for p in private],
                "total": [(p + q) / trips for p, q in zip(public, private)],
                "no_self_harm": [(c + tr * (1 - SELF_HARM)) * (1 + q / p) / trips
                                 for c, tr, p, q in zip(public_c, public_t, public, private)]}
    return {"customer_injuries": cust[1], "customer_injuries_range": [cust[0], cust[2]],
            "admitted": cust[1] * TO_HOSPITAL[1] * STAIRS_ADMITTED, "track": t,
            "killed": t["killed"], "public_M": [p / 1e6 for p in public],
            "private_M": [q / 1e6 for q in private], "per_trip": per_trip,
            "per_ry": {k: [x * TRIPS_PER_RIDER_YEAR for x in vs] for k, vs in per_trip.items()},
            "per_M_pkm": [(p + q) / (X["pkm_M"] * 1e6) * 1e6 for p, q in zip(public, private)],
            "killed_injured_per_B_pkm": (cust[1] + sum(t.values())) / (X["pkm_M"] / 1e3)}


def main():
    m = read_output("model")
    R = rates()
    out = {"per_injured": {"public": list(R["pub"]), "insurers": list(R["ins"]), "public_hsprn_2013": R["hsprn_2013"]},
           "per_death": R["death"], "levy": LEVY, "levy_share": R["levy_share"], "severity": R["sev"],
           "hospital_share": R["hosp_share"],
           "rates_per_100M_vkm": {k: v * 1e8 for k, v in R["rate"].items()},
           "rates_2019_per_100M_vkm": {k: v * 1e8 for k, v in R["rate_2019"].items()},
           "toronto_ph_vkm_B": {y: v / 1e9 for y, v in sorted(R["vkm"].items())},
           "on_injured": ON_INJURED}
    out["h401"] = road("h401", m["h401"], R)
    out["gdvp"] = road("gdvp", m["gdvp"], R)
    out["gdvp"].update({"serious_ksi": R["g_serious"], "killed_2015_2024": R["g_killed_10"],
                        "ksi_per_100M_vkm": (R["g_killed"] + R["g_serious"]) / (m["gdvp"]["vkm_B"] * 10)})
    out["toronto_ph_ksi_per_100M_vkm"] = (R["rate"]["killed"] + R["rate"]["injured"] * R["sev"]["major"]) * 1e8
    for key in ("l1", "l2"):
        out[key] = subway(key, m[key], R)
    out["subway"] = {"injury_rate_per_M": SUBWAY_INJURY_RATE[1], "to_hospital": TO_HOSPITAL[1],
                     "track_2019": TRACK_2019, "self_harm_share": SELF_HARM, "priority_one_2019": dict(R["p1"]),
                     "private_share": SUBWAY_PRIVATE[1]}

    for key in ("l1", "l2", "h401", "gdvp"):
        o = out[key]
        pt = o["per_trip"]
        print(f"{key:5s} killed {o['killed']:4.1f}  injured {o.get('injured', o.get('customer_injuries')):6.0f}  "
              f"per trip: total {pt['total'][1] * 100:4.1f}¢ ({pt['total'][0] * 100:.1f}-{pt['total'][2] * 100:.1f}), "
              f"public {pt['public'][1] * 100:.1f}¢, not repaid {pt['net_public'][1] * 100:.1f}¢, "
              f"insurers {pt['insurers'][1] * 100:.1f}¢")
    print(f"per injured: public {[round(x) for x in R['pub']]}, insurers {[round(x) for x in R['ins']]}; "
          f"levy share " + ", ".join(f"{x:.0%}" for x in R['levy_share']))
    print(f"Gardiner-DVP KSI per 100M vkm {out['gdvp']['ksi_per_100M_vkm']:.2f} vs Toronto freeways "
          f"{out['toronto_ph_ksi_per_100M_vkm']:.2f}")
    write_output("collisions", out, doc=__doc__, reads=["model", "sources/opendata/", "sources/"])


if __name__ == "__main__":
    main()
