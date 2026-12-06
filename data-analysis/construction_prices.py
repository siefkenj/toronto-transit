"""Construction prices in Ontario since 1954: the index that brings past construction spending to 2024 prices.

Construction prices have risen faster than prices in general, so construction spending is brought to 2024 prices with
a construction price index rather than the CPI. Two Statistics Canada series, for Ontario, are joined:
  - 1956-1993: highway construction price indexes, total of all types of construction, contract work and materials
    (table 18-10-0096-01, archived; its 1971=100 and 1986=100 series linked over the years both cover, 1981-1985).
  - 1981-2025: the price of investment in transportation engineering infrastructure (roads, bridges, tunnels, railway
    lines), current dollars / constant dollars (table 36-10-0608-01, Infrastructure Economic Accounts). The roads',
    bridges', tunnels' and railway lines' own series differ by under 2% in Ontario.
The second is used from 1981, and the first is scaled to it over 1981-1993, where the two agree within 3%. Years
before 1956 (Line 1's 1954 Yonge section) take the CPI back from 1956. Extracts of both tables, Ontario only, are in
sources/construction-prices/.

Used for construction (the subway sections and the roads' original construction, and the back-tests that compare
construction costs across years). Everything else stays on the CPI. Writes output/construction_prices.json.
"""
import csv

from common import CPI, write_output

DIR = "sources/construction-prices/"


def _highway():
    rows = list(csv.DictReader(open(DIR + "statcan-18100096-ontario-highway-prices.csv", encoding="utf-8")))
    ser = {}
    for r in rows:
        if r["VALUE"]:
            ser.setdefault(r["Index base period"], {})[int(r["REF_DATE"])] = float(r["VALUE"])
    s71, s86 = ser["1971=100"], ser["1986=100"]
    both = [y for y in s71 if y in s86]
    k = sum(s86[y] / s71[y] for y in both) / len(both)
    out = {y: v * k for y, v in s71.items()}
    out.update(s86)
    return out, {"link_years": [min(both), max(both)], "link_ratio": k}


def _infrastructure():
    v = {}
    for r in csv.DictReader(open(DIR + "statcan-36100608-ontario-transport-engineering.csv", encoding="utf-8")):
        if r["VALUE"]:
            v.setdefault(r["Prices"], {})[int(r["REF_DATE"])] = float(r["VALUE"])
    cur, con = v["Current dollars"], v["Constant dollars"]
    return {y: cur[y] / con[y] * 100 for y in cur if y in con and con[y]}


HIGHWAY, LINK_71_86 = _highway()
INFRA = _infrastructure()
_both = [y for y in HIGHWAY if y in INFRA]
SPLICE = sum(INFRA[y] / HIGHWAY[y] for y in _both) / len(_both)
INDEX = {y: v * SPLICE for y, v in HIGHWAY.items() if y not in INFRA}
INDEX.update(INFRA)
for _y in range(min(CPI), min(INDEX)):  # before 1956: the CPI
    INDEX[_y] = INDEX[min(HIGHWAY)] * CPI[_y] / CPI[min(HIGHWAY)]


def to2024(year):
    """Factor from `year`'s construction prices to 2024's."""
    return INDEX[2024] / INDEX[year]


def main():
    years = sorted(INDEX)
    agree = {y: INFRA[y] / (HIGHWAY[y] * SPLICE) for y in _both}
    out = {
        "index_2024": {str(y): INDEX[y] / INDEX[2024] * 100 for y in years},
        "factor_2024": {str(y): to2024(y) for y in years},
        "cpi_factor_2024": {str(y): CPI[2024] / CPI[y] for y in years if y in CPI},
        "splice_years": [min(_both), max(_both)], "splice_agreement": [min(agree.values()), max(agree.values())],
        "highway_link": LINK_71_86, "first_year": {"highway": min(HIGHWAY), "infrastructure": min(INFRA)},
        "last_year": max(INFRA),
    }
    print("construction vs CPI, factor to 2024: " + ", ".join(
        f"{y} {to2024(y):.2f}/{CPI[2024] / CPI[y]:.2f}" for y in (1954, 1956, 1964, 1966, 1974, 1996, 2017)))
    print(f"spliced over {min(_both)}-{max(_both)}: the two agree within {max(abs(a - 1) for a in agree.values()):.1%}")
    write_output("construction_prices", out, doc=__doc__, reads=["sources/construction-prices/"])


if __name__ == "__main__":
    main()
