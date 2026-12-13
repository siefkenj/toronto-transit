"""A check on a car's maintenance, repairs and tires per km, from what Ontario households spend on them.

The model takes this cost from AAA's Your Driving Costs, a US figure for a car's first five years (model.py). This
script works out a Canadian figure to set beside it. It changes nothing in the model.

Method: Statistics Canada publishes what Ontario households spend in a year on keeping their vehicles running and on
fuel, but not how far they drive. The distance is taken from the fuel: fuel spending, divided by Toronto's average
pump price that year (with tax) and by the fleet's fuel use (the model's 9.0 L/100 km, back-tested), is the km
driven. Spending on maintenance, repairs, tires and parts over those km is the cost per km. Each year's figure is
brought to report dollars with the CPI.

Two sources, which define the spending differently:
  - The Survey of Household Spending (table 11-10-0222-01): what households say they paid, a household's average.
    "Maintenance and repairs of vehicles" and "Tires, batteries, and other parts and supplies for vehicles", over
    "Gas and other fuels (all vehicles and tools)". The survey ran in 2019, 2021 and 2023 in the years the pump
    price file covers, and its vehicle figures move a lot from one survey to the next.
  - The accounts of all household spending (table 36-10-0225-01, Ontario totals, current prices): "Maintenance and
    repair of vehicles" and "Spare parts and accessories for vehicles", over "Fuels and lubricants". This is wider:
    it includes accessories, and repairs that insurers paid for (the accounts count insurance as premiums less
    claims: their "Insurance related to transport" is about $4 billion a year, well under half of what the
    survey's households say they pay in premiums).
Both cover cars of every age, not new ones, and fuel bought for anything else (boats, mowers) makes the km too many
and the cost per km too low.

A second reading of the accounts needs no fuel price: the spending per light vehicle registered in Ontario (table
23-10-0308-01). The registrations include vehicles owned by businesses, whose spending is not in the household
accounts, so the figure per vehicle is low. It is given with the km per vehicle that the fuel implies.

Sources: sources/cars/statcan-11100222-household-spending-ontario.csv,
statcan-36100225-household-consumption-ontario.csv and statcan-23100308-vehicle-registrations-ontario.csv: the
Ontario rows of the three tables (current prices only for the accounts). The full tables were downloaded by hand in a
browser on 2026-12-13, as statcan.gc.ca refuses automated downloads. Pump prices:
sources/cars/ontario-canadianpumppricesall.csv (Toronto, "Total" rows).
"""
import csv

from common import CPI, DOLLAR_YEAR, ROOT, read_output, write_output

CARS = ROOT / "sources" / "cars"
SURVEY_YEARS = (2019, 2021, 2023)  # the surveys in the years the pump price file covers (2018 on)
ACCOUNT_YEARS = tuple(range(2018, 2026))


def rows(name):
    return csv.DictReader(open(CARS / name, encoding="utf-8"))


def main():
    model = read_output("model")
    l_km = model["fuel_speed"]["fleet_L_per_100km"] / 100
    pumps = list(csv.reader(open(CARS / "ontario-canadianpumppricesall.csv", encoding="utf-8-sig")))

    def pump(year):  # Toronto, regular gasoline with tax, $/L: the average of the year's months
        v = [float(r[1]) for r in pumps[1:] if r[0].startswith(str(year)) and r[13] == "Total" and r[1]]
        assert len(v) == 12, year
        return sum(v) / len(v) / 100

    def per_km(year, upkeep, fuel):
        """Report dollars per km: a year's spending on upkeep over the km its fuel spending buys."""
        return upkeep / (fuel / pump(year) / l_km) * CPI[DOLLAR_YEAR] / CPI[year]

    category = "Household expenditures, summary-level categories"
    shs = {(int(r["REF_DATE"]), r[category]): float(r["VALUE"]) for r in rows("statcan-11100222-household-spending-ontario.csv")
           if r["VALUE"]}
    survey = {}
    for y in SURVEY_YEARS:
        repairs = shs[(y, "Maintenance and repairs of vehicles")]
        parts = shs[(y, "Tires, batteries, and other parts and supplies for vehicles")]
        fuel = shs[(y, "Gas and other fuels (all vehicles and tools)")]
        survey[str(y)] = {"repairs_household": repairs, "parts_household": parts, "fuel_household": fuel,
                          "pump_price": pump(y), "km_household": fuel / pump(y) / l_km,
                          "repairs_per_km": per_km(y, repairs, fuel), "with_parts_per_km": per_km(y, repairs + parts, fuel)}

    acc = {(int(r["REF_DATE"]), r["Estimates"]): float(r["VALUE"]) * 1e6 for r in rows("statcan-36100225-household-consumption-ontario.csv")
           if r["VALUE"]}
    light = {int(r["REF_DATE"]): float(r["VALUE"]) for r in rows("statcan-23100308-vehicle-registrations-ontario.csv")
             if r["Vehicle Type"] == "Total, vehicles weighing 4,536 kilograms or less" and r["Fuel Type"] == "All fuel types"
             and r["VALUE"]}
    accounts = {}
    for y in ACCOUNT_YEARS:
        repairs = acc[(y, "Maintenance and repair of vehicles")]
        parts = acc[(y, "Spare parts and accessories for vehicles")]
        fuel = acc[(y, "Fuels and lubricants")]
        accounts[str(y)] = {"repairs_M": repairs / 1e6, "parts_M": parts / 1e6, "fuel_M": fuel / 1e6, "pump_price": pump(y),
                            "repairs_per_km": per_km(y, repairs, fuel), "with_parts_per_km": per_km(y, repairs + parts, fuel),
                            "light_vehicles": light[y],
                            # per registered light vehicle (business vehicles included, so low), in report dollars
                            "with_parts_per_vehicle_year": (repairs + parts) / light[y] * CPI[DOLLAR_YEAR] / CPI[y],
                            "km_per_vehicle_from_fuel": fuel / pump(y) / l_km / light[y]}

    def span(d, key):
        v = [o[key] for o in d.values()]
        return [min(v), max(v)]
    out = {
        "fuel_L_per_100km": l_km * 100,
        "survey": {"years": list(SURVEY_YEARS), "by_year": survey, "latest": survey[str(SURVEY_YEARS[-1])],
                   "with_parts_per_km_range": span(survey, "with_parts_per_km")},
        "accounts": {"years": [ACCOUNT_YEARS[0], ACCOUNT_YEARS[-1]], "by_year": accounts,
                     "latest": accounts[str(ACCOUNT_YEARS[-1])],
                     "with_parts_per_km_range": span(accounts, "with_parts_per_km"),
                     "repairs_per_km_range": span(accounts, "repairs_per_km")},
        # the figures it is a check on (report dollars per km; model.py)
        "used_per_km": model["car"]["maintenance_per_km"], "caa_per_km": model["car"]["maintenance_caa_per_km"],
    }
    print(f"Maintenance, repairs and tires, {DOLLAR_YEAR} $ per km (used: {out['used_per_km']:.3f}; CAA's routine "
          f"maintenance: {out['caa_per_km']:.3f}), at {l_km * 100:.1f} L/100 km")
    for y, o in survey.items():
        print(f"  survey {y}: repairs ${o['repairs_household']:,.0f} + parts ${o['parts_household']:,.0f} over fuel "
              f"${o['fuel_household']:,.0f} a household -> {o['repairs_per_km']:.3f} without parts, {o['with_parts_per_km']:.3f} with")
    for y, o in accounts.items():
        print(f"  accounts {y}: {o['repairs_per_km']:.3f} without parts, {o['with_parts_per_km']:.3f} with; "
              f"${o['with_parts_per_vehicle_year']:,.0f} a registered light vehicle, {o['km_per_vehicle_from_fuel']:,.0f} km each")
    write_output("car_maintenance", out, doc=__doc__, reads=["model", "sources/cars/"])


if __name__ == "__main__":
    main()
