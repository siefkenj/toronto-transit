"""Subway trips affected by planned closures and reduced speed zones (slow zones), TTC Lines 1-4, 2016-2026.

Writes data-analysis/output/disruptions.json, which report/disruptions-chart.typ reads. Data are in sources/disruptions/ (text in sources/text/).

A trip is "affected" when its path on a line uses a closed section (closures) or passes through at least one reduced
speed zone in its direction of travel (slow zones). Trips are counted per line, as boardings are (a ride from Kipling
to Finch is one Line 2 trip and one Line 1 trip), and a person making a return journey is counted twice.

How the estimate is built:
  1. Who rides between which stations. The TTC publishes the number of customers travelling to and from each
     station platform on an average weekday (half boarding, half alighting; the sum over a line is exactly twice
     the line's trips). With no published origin-destination table, trips between platforms i and j on a line are
     taken as proportional to usage_i * usage_j * exp(-|i - j| / L), with L set so the average trip has the length
     the cost model assumes (model.py), scaled to the line total.
  2. How many ride each day. Weekday line trips from the station table, moved to each year with the TTC's annual
     subway (or Scarborough RT) passengers; Saturdays and Sundays as fractions of a weekday (TTC CEO's Report).
  3. Closures. blogTO's announcements (2017-2026) and each year's TTC Board forecast give where closures fell; each
     year's TTC review gives how many of each type took place. Where blogTO covered a year well, its closures set
     the sections; the TTC's counts set how many where it published them (see sections 3 and 4).
  4. Slow zones. The TTC's Reduced Speed Zones page, archived by the Wayback Machine (78 files, Jan 2024 -
     Oct 2026), lists each zone by the two stations it lies between and the direction. Each snapshot's zones are
     taken to hold for half the time to the snapshot before and half to the one after.
"""
import csv
import datetime
import glob
import html
import json
import math
import re

from common import read_output, write_output

M = 1e6

# ---------------------------------------------------------------- lines, in track order
# Line 1 runs as one track from Vaughan down the University side, through Union, and up the Yonge side to Finch, so a
# trip between any two stations covers every station in between in this order.
TYSSE = ["Vaughan Metropolitan Centre", "Highway 407", "Pioneer Village", "York University", "Finch West", "Downsview Park"]
LINE1 = TYSSE + ["Sheppard West", "Wilson", "Yorkdale", "Lawrence West", "Glencairn", "Eglinton West",
                 "St Clair West", "Dupont", "Spadina", "St George", "Museum", "Queen's Park", "St Patrick", "Osgoode",
                 "St Andrew", "Union", "King", "Queen", "Dundas", "College", "Wellesley", "Bloor-Yonge", "Rosedale",
                 "Summerhill", "St Clair", "Davisville", "Eglinton", "Lawrence", "York Mills", "Sheppard-Yonge",
                 "North York Centre", "Finch"]
LINE2 = ["Kipling", "Islington", "Royal York", "Old Mill", "Jane", "Runnymede", "High Park", "Keele", "Dundas West",
         "Lansdowne", "Dufferin", "Ossington", "Christie", "Bathurst", "Spadina", "St George", "Bay", "Bloor-Yonge",
         "Sherbourne", "Castle Frank", "Broadview", "Chester", "Pape", "Donlands", "Greenwood", "Coxwell", "Woodbine",
         "Main Street", "Victoria Park", "Warden", "Kennedy"]
LINE3 = ["Kennedy", "Lawrence East", "Ellesmere", "Midland", "Scarborough Centre", "McCowan"]
LINE4 = ["Sheppard-Yonge", "Bayview", "Bessarion", "Leslie", "Don Mills"]
LINES = {1: LINE1, 2: LINE2, 3: LINE3, 4: LINE4}
UNION = LINE1.index("Union")

ALIAS = {"bloor": "Bloor-Yonge", "yonge": "Bloor-Yonge", "sheppard": "Sheppard-Yonge", "downsview": "Sheppard West",
         "vmc": "Vaughan Metropolitan Centre", "vaughan metro centre": "Vaughan Metropolitan Centre",
         "vaughan": "Vaughan Metropolitan Centre", "lawerence": "Lawrence", "lawerence west": "Lawrence West",
         "st clair w": "St Clair West", "lawrence w": "Lawrence West", "queens park": "Queen's Park",
         "cedarvale": "Eglinton West", "tmu": "Dundas", "main": "Main Street", "sheppard yonge": "Sheppard-Yonge"}
CANON = {s.lower(): s for line in LINES.values() for s in line}

def station(name):
    """Canonical station name, or None for places that are not stations (yards, wyes, Lower Bay)."""
    n = re.sub(r"\(.*?\)?$|\bstation\b", "", name, flags=re.I).replace("’", "'").replace(".", "")
    n = re.sub(r"\s+", " ", n).strip().lower()
    return CANON.get(n) or ALIAS.get(n)

def line_of(a, b, direction=""):
    """The line both stations are on. Stations on two lines (St George, Spadina, ...) are told apart by the direction:
    Line 1 runs north-south, Lines 2-4 east-west."""
    on = [k for k, ss in LINES.items() if a in ss and b in ss]
    if len(on) > 1 and direction:
        ns = direction.lower()[0] in "ns"
        on = [k for k in on if (k == 1) == ns] or on
    return on[0] if on else None

# ---------------------------------------------------------------- 1. station usage tables
# sources/disruptions/ridership/subway-ridership-{2016,2019}.pdf and sources/hourly/ttc-subway-ridership-2023-2024.pdf
# (text in sources/text/). Each is a two-column table, Lines 1 and 2 then Lines 3 and 4; the 2019 one wraps long names
# onto the line above the number. The 2022 table is not used: several of its rows are visibly swapped (Spadina and
# St George on Line 2; Summerhill, Glencairn and Yorkdale on Line 1).
NUM = re.compile(r"(?<![\w,])\d{1,3}(?:,\d{3})+(?![\w,])")
HEADER = re.compile(r"^(LINE )?(\d) [A-Z]{3}")

def usage_table(path):
    use = {1: {}, 2: {}, 3: {}, 4: {}}
    split, cur, pending = 60, [None, None], ["", ""]
    for raw in open(path, encoding="utf-8"):
        raw = raw.rstrip("\n")
        nums = list(NUM.finditer(raw))
        if len(nums) == 2:
            split = len(raw[:nums[0].end()]) + (len(raw[nums[0].end():nums[1].start()]) - len(raw[nums[0].end():nums[1].start()].lstrip()))
        pieces, start = [], 0
        for m in nums:
            pieces.append((start, raw[start:m.start()], m.group()))
            start = m.end()
        pieces.append((start, raw[start:], None))
        for pos, text, num in pieces:
            # A run of text may hold a left-column fragment and a right-column name; cut it at the column split.
            parts = [(pos, text)]
            if pos < split < pos + len(text):
                parts = [(pos, text[:split - pos]), (split, text[split - pos:])]
            for k, (p, t) in enumerate(parts):
                t = t.strip()
                col = 0 if p + (len(text) - len(text.lstrip()) if k == 0 else 0) < split else 1
                last = k == len(parts) - 1
                if not (num and last):
                    if t and not (")" in t and "(" not in t):  # skip the tail of a wrapped name, "UNIVERSITY)"
                        pending[col] = t
                    continue
                name = t or pending[col]
                pending[col] = ""
                h = HEADER.match(name)
                if h and any(w in name.upper() for w in ("YONGE-UNIVERSITY", "BLOOR-DANFORTH", "SCARBOROUGH", "SHEPPARD")):
                    cur[col] = int(h.group(2))
                    continue
                s = station(name)
                if s == "Lawrence West" and cur[col] == 3:
                    s = "Lawrence East"  # 2019 table misprint
                if s and cur[col] and s in LINES[cur[col]]:
                    use[cur[col]][s] = int(num.replace(",", ""))
    return use

TABLES = {2016: usage_table("sources/text/subway-ridership-2016.txt"),
          2019: usage_table("sources/text/subway-ridership-2019.txt"),
          2023.5: usage_table("sources/text/ttc-subway-ridership-2023-2024.txt")}  # Sep 2023 - Aug 2024
for t, use in TABLES.items():
    want = {1: 32 if t == 2016 else 38, 2: 31, 3: 6 if t < 2023 else 0, 4: 5}
    got = {k: len(v) for k, v in use.items()}
    assert got == want, (t, got, want)

def table_for(year):
    # The Spadina extension (six stations north of Sheppard West) opened 17 Dec 2017; Line 3 closed 24 Jul 2023.
    return 2016 if year <= 2017 else 2019 if year <= 2021 else 2023.5

# ---------------------------------------------------------------- 2. riders per day
# TTC Operating Statistics, "Passengers by vehicle mode" (sources/disruptions/opstats/ttc-YYYY-conventional.html;
# 2019 and 2024 are sources/ttc-2019-conventional.html and sources/ttc-2024-conventional.html). Subway Trains covers
# Lines 1, 2 and 4; Scarborough RT Trains is Line 3. Used only as an index from year to year.
SUBWAY_PASS = {2016: 221_620_993, 2017: 213_011_622, 2018: 216_736_775, 2019: 231_710_270, 2020: 84_605_245,
               2021: 68_648_664, 2022: 129_041_575, 2023: 167_772_843, 2024: 181_270_209, 2025: 185_531_129}
SRT_PASS = {2016: 2_950_241, 2017: 3_176_627, 2018: 4_264_942, 2019: 4_220_839, 2020: 1_864_242, 2021: 1_448_198,
            2022: 2_452_497, 2023: 1_592_463}
# 2026: no annual figure yet. The CEO's Report (sources/disruptions/ttc-ceo-report-2026-02.pdf) has November 2025
# weekday boardings up 2% on a year earlier; 2026 is taken as equal to 2025.
SUBWAY_PASS[2026] = SUBWAY_PASS[2025]
YEARS = list(range(2016, 2027))

def pass_index(line, year):
    if line == 3:
        return SRT_PASS.get(year, 0)
    return SUBWAY_PASS[year]

def weekday_trips(line, year):
    """Average weekday trips on a line in a year: the station table's total, moved by the passenger index."""
    t = table_for(year)
    base = sum(TABLES[t][line].values()) / 2
    if line == 3 and year >= 2023:
        base = sum(TABLES[2019][3].values()) / 2
        t = 2019
    ref = (pass_index(line, 2023) + pass_index(line, 2024)) / 2 if t == 2023.5 else pass_index(line, int(t))
    v = base * pass_index(line, year) / ref
    if line == 3 and year == 2023:
        v *= 365 / datetime.date(2023, 7, 24).timetuple().tm_yday  # SRT_PASS 2023 covers 1 Jan - 24 Jul only
    return v

# Saturday and Sunday subway boardings as a share of a weekday. CEO's Report, February 2026 (November 2025 data):
# weekday 1,188K (-22% on pre-COVID), Saturday 770K (+2%), Sunday 585K (-8%).
WKD, SAT, SUN = 1188, 770, 585
DAYFACTOR_NOW = {"sat": SAT / WKD, "sun": SUN / WKD}
DAYFACTOR_PRE = {"sat": (SAT / 1.02) / (WKD / 0.78), "sun": (SUN / 0.92) / (WKD / 0.78)}

def dayfactor(year):
    # Weekday riding fell further than weekend riding in the pandemic and has stayed further down.
    return DAYFACTOR_PRE if year <= 2019 else DAYFACTOR_NOW

# Annual days: 250 weekdays, 52 Saturdays, 52 Sundays and 11 holidays (run as Sundays).
def annual_trips(line, year):
    f = dayfactor(year)
    return weekday_trips(line, year) * (250 + 52 * f["sat"] + 63 * f["sun"])

# Assumptions without a published figure (no TTC hourly profile is public):
LATE_SHARE = 0.03   # weekday trips after 11 p.m., the start of an early (weeknight) closure
LO_SHARE = 0.15     # Sunday trips before noon, the end of a late opening (Sunday service starts at 8 a.m.)

# ---------------------------------------------------------------- the trip table on each line
# Average trip length on the line, as in model.py (not published; fitted to the 2016 cordon counts, subway_trips.py),
# in links: Line 1 38.4 km, 37 links; Line 2 26.2 km, 30 links. Lines 3 and 4 are short and get no distance decay.
TRIP_KM = {1: read_output("subway_trips")["l1"]["trip_km"], 2: read_output("subway_trips")["l2"]["trip_km"]}
TRIP_LINKS = {1: TRIP_KM[1] / (38.4 / 37), 2: TRIP_KM[2] / (26.2 / 30)}
_tables = {}

def trip_table(line, year):
    """{(i, j): share of the line's weekday trips} for platform indexes i != j along the line: proportional to
    usage_i * usage_j * exp(-|i - j| / L), with L set so the average trip is TRIP_LINKS[line] links long."""
    key = (line, table_for(year) if not (line == 3 and year >= 2023) else 2019)
    if key in _tables:
        return _tables[key]
    use = TABLES[key[1]][line]
    p = [use.get(s, 0) for s in LINES[line]]
    pairs = [(i, j) for i in range(len(p)) for j in range(len(p)) if i != j and p[i] and p[j]]

    def table(L):
        w = {(i, j): p[i] * p[j] * (math.exp(-abs(i - j) / L) if L else 1) for i, j in pairs}
        z = sum(w.values())
        return {k: v / z for k, v in w.items()}

    def mean_links(t):
        return sum(abs(i - j) * v for (i, j), v in t.items())

    target, L = TRIP_LINKS.get(line), 0
    if target and mean_links(table(0)) > target:
        lo, hi = 0.5, 200.0
        for _ in range(60):
            L = (lo + hi) / 2
            lo, hi = (L, hi) if mean_links(table(L)) < target else (lo, L)
    _tables[key] = table(L)
    return _tables[key]

def closed_share(line, year, a, b):
    """Share of the line's trips whose path uses track between stations a and b (both indexes, a < b). The end
    stations stay open, so a trip ending at a, from beyond it, is not affected."""
    return sum(v for (i, j), v in trip_table(line, year).items() if max(min(i, j), a) < min(max(i, j), b))

# ---------------------------------------------------------------- 3. closures as blogTO reported them
# blogTO announces nearly every planned closure a few days ahead ("TTC to shut down ... between Kipling and Jane stations
# this weekend"). sources/disruptions/blogto-articles.jsonl holds the text of the 379 blogTO articles (2015-2026) that
# name a closed section: candidates were every blogto.com/city/ URL in its sitemap whose slug mentions a closure or
# shutdown, keeping those whose text names two stations on one line. The closures below are read from that text.
AS_OF = datetime.date(2026, 11, 29)  # the last day counted in 2026
HORIZON = 10  # days: only closures announced within this time are counted, not season previews (many later cancelled)
MONTHS = {m: i + 1 for i, m in enumerate(["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"])}
NAME = r"([A-Z][A-Za-z.'’]*(?:[ -](?:[A-Z][A-Za-z.'’]*|West|East|Park|Centre|Street))*)"
SEG = re.compile(r"between " + NAME + r"(?: [Ss]tations?)? and " + NAME)
FROMTO = re.compile(r"from " + NAME + r"(?: [Ss]tations?)?[^.;]{0,70}? to " + NAME)
LIST = re.compile(r"(?:spanning|including|covering|covers|affecting|between|encompassing|impacting)\s+"
                  r"((?:[A-Z][A-Za-z.'’ -]+?,\s*)+(?:and\s+)?[A-Z][A-Za-z.'’ -]+?)\s+stations")
DATE = re.compile(r"\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.? (\d{1,2})(?:st|nd|rd|th)?\b")
PROSPECT = re.compile(r"\bwill\b|plans?\b|planned|scheduled|set to|this (coming )?weekend|upcoming|next weekend|"
                      r"is shutting|to shut|to close|closing|be closed|be shut|no subway service|shuttle buses will", re.I)
UNPLANNED = re.compile(r"delay|stall|outage|not yet running|overr[au]n|reopen|chaos|fire|police|smoke|derail|injur|"
                       r"flood|power|signal problem|security|investigat|emergency|stuck|evacuat|strike", re.I)
RANGE = re.compile(r"weekend|two-day|two days|and sunday|and \w+ \d|\b\d{1,2}(?:st|nd|rd|th)?\s*(?:and|to|&|-|–)\s*\d{1,2}\b", re.I)

def bt_dates(text, pub):
    out = []
    for m in DATE.finditer(text):
        mo = MONTHS[m.group(1)[:3].lower()]
        y = pub.year + (1 if mo < pub.month - 6 else 0) - (1 if mo > pub.month + 6 else 0)
        try:
            out.append(datetime.date(y, mo, int(m.group(2))))
        except ValueError:
            pass
    return out

def bt_kind(text):
    t = text.lower()
    if re.search(r"early (nightly |weeknight )?closure|nightly early|close early|closing early|ends? early|"
                 r"service ends at|11 p\.?m\.?|10 p\.?m\.?|every night", t):
        return "EA"
    if re.search(r"late (sunday )?opening|open(s|ing)? (late|at noon|at 12)|until (noon|12 p\.m\.|11 a\.m\.|10 a\.m\.)|"
                 r"begin(s)? at (noon|12)|start(s|ing)? (by|at|around) (noon|12)|(won't|not) (start|open|begin) until", t):
        return "LO"
    if re.search(r"one-day|single-day|one day|single day|only (on )?(saturday|sunday)|full day on (saturday|sunday)|"
                 r"entire day on|for the full day", t):
        return "SD"
    if re.search(r"weekend|saturday and sunday|saturday, .* and sunday|two days|two-day|all weekend", t):
        return "FW"
    if re.search(r"\b(saturday|sunday)\b", t):
        return "SD"
    return None

def bt_segments(text):
    """Stations named in the text as the ends (or the list) of a closed section, with the lines they share."""
    found = [(m.start(), m.end(), [m.group(1), m.group(2)]) for rx in (SEG, FROMTO) for m in rx.finditer(text)]
    for m in LIST.finditer(text):
        found.append((m.start(), m.end(), [x for x in re.split(r",\s*(?:and\s+)?|\s+and\s+", m.group(1)) if x.strip()]))
    res = []
    for s0, s1, names in found:
        ss = [x for x in map(station, names) if x]
        lines = [k for k, st in LINES.items() if len(ss) > 1 and all(x in st for x in ss)]
        if lines:
            res.append((s0, s1, ss, lines))
    return res

def blogto_closures():
    """[(kind, line, i, j, date, url)]: full weekends keyed on their Saturday, single days, late openings."""
    events = []
    for raw in open("sources/disruptions/blogto-articles.jsonl", encoding="utf-8"):
        a = json.loads(raw)
        pub = datetime.date.fromisoformat(a["date"][:10])
        headline = a["headline"] or ""
        if UNPLANNED.search(headline + " " + a["url"]) and not re.search(r"weekend|closure", a["url"]):
            continue
        lead = headline + " " + " ".join(a["paras"][:3])
        art_kind, art_dates = bt_kind(headline + " " + " ".join(a["paras"][:2])), bt_dates(lead, pub)
        for p in a["paras"]:
            if re.search(r"\b(was|were) (closed|shut)|last weekend|yesterday", p, re.I):
                continue
            for s0, s1, ss, lines in bt_segments(p):
                b0, b1 = p.rfind(". ", 0, s0) + 1, p.find(". ", s1)
                sent = p[b0: b1 if b1 > 0 else len(p)]
                if (UNPLANNED.search(sent) and not PROSPECT.search(sent)) or \
                        re.search(r"next scheduled|next closure|next weekend|following weekend|later this", sent, re.I):
                    continue
                kind = bt_kind(sent) or bt_kind(p) or art_kind
                if kind not in ("FW", "SD", "LO"):
                    continue  # blogTO covers early closures too unevenly to count them
                if kind == "FW" and len(set(bt_dates(sent, pub))) == 1 and not RANGE.search(sent):
                    kind = "SD"
                hint = re.search(r"Line (\d)", sent) or re.search(r"Line (\d)", p) or re.search(r"Line (\d)", lead)
                line = int(hint.group(1)) if hint and int(hint.group(1)) in lines else lines[0]
                idx = sorted(LINES[line].index(x) for x in ss)
                ds = bt_dates(sent, pub) or bt_dates(p, pub) or art_dates
                d0 = min(ds) if ds else pub + datetime.timedelta(days=(5 - pub.weekday()) % 7)  # "this weekend"
                if not pub - datetime.timedelta(days=3) <= d0 <= pub + datetime.timedelta(days=HORIZON):
                    continue
                if d0.weekday() < 5:
                    if kind != "FW":
                        continue  # a weekday "single day" or late opening is a misreading
                    d0 += datetime.timedelta(days=5 - d0.weekday())
                events.append((kind, line, idx[0], idx[-1], d0, a["url"]))
    # One entry per line and weekend: a full weekend (or single days on both days) wins, with its longest section.
    weekend = {}
    for e in events:
        sat = e[4] - datetime.timedelta(days=1) if e[4].weekday() == 6 else e[4]
        weekend.setdefault((e[1], sat), []).append(e)
    out = []
    for (line, sat), es in weekend.items():
        sd_days = {e[4].weekday() for e in es if e[0] == "SD"}
        full = [e for e in es if e[0] == "FW"] or ([e for e in es if e[0] == "SD"] if sd_days >= {5, 6} else [])
        widest = lambda xs: max(xs, key=lambda e: e[3] - e[2])
        if full:
            e = widest(full)
            out.append(("FW", line, e[2], e[3], sat, e[5]))
            continue
        for kind in ("SD", "LO"):
            if any(e[0] == kind for e in es):
                e = widest([e for e in es if e[0] == kind])
                out.append((kind, line, e[2], e[3], e[4], e[5]))
    return sorted((e for e in out if e[4] <= AS_OF), key=lambda e: (e[4], e[1]))

BLOGTO = blogto_closures()
# Checked against the TTC's own counts of full weekends: blogTO finds 26 (TTC 23) in 2018, 24 (24) in 2021, 26 (24) in
# 2022, 17 (15) in 2023 and 29 (25) in 2024, but only 14 of 38 in 2016 and 9 of 27 in 2020. So blogTO sets where the
# full weekends and single days fell in 2018-2019 and 2021-2026, and the TTC's lists do in 2016, 2017 and 2020; the
# TTC's counts are kept where it published them. For 2019 the review's wording ("31 full weekend closures ... 11
# cancelled ... 5 postponed") is ambiguous, and blogTO announced 27, so blogTO's count is used, as it is for 2025 and
# 2026 (to AS_OF), where the TTC has published no count of what took place.
BLOGTO_YEARS = {2018, 2019, 2021, 2022, 2023, 2024, 2025, 2026}

# ---------------------------------------------------------------- 4. closures: counts and sections by year
# Actual counts by year and type, from each year's review (text in sources/text/ttc-closures-YYYY-review.txt):
#   2016  the presentation lists the year's 38 closures by section; used as is (all full weekends).
#   2017  "35 subway closures ... 20 on Line 1, 10 on Line 2, four on Line 3 and one on Line 4" (2017 review).
#   2018  54 planned, 22 cancelled; done: 23 full weekend, 3 single-day, 6 late openings (2018 review).
#   2019  planned 31 full weekend, 6 single-day, 8 late openings, 28 weeks of early closures; 11 full weekend and 1
#         single-day cancelled, 5 full weekend postponed to 2020 (2019 review).
#   2020  done: 27 full weekend, 13 single-day, 7 late openings, 138 early nights, one 4-day and one 10-day closure
#         (Dec 4-14) (2020 review).
#   2021  done: 24 full weekend, 5 single-day, 13 late openings, 135 early nights, four 10-day closures (2021 review).
#   2022  done: 24 full weekend, 6 single-day, 8 late openings, 116 early nights (2022 review).
#   2023  done: 15 full weekend, 4 single-day, 10 late openings, 130 early nights (2023 review).
#   2024  done: 25 full weekend, 2 single-day, 6 late openings, 169 early nights (2024 review).
#   2025  no review yet. Full weekends and single days as blogTO reported them (section 3a); late openings and early
#         closures as planned: 10 late openings, 217 early nights (2024 review).
#   2026  to 29 November. Full weekends and single days from blogTO; late openings and early closures as in 2025's
#         plan, for the part of the year counted. (The preliminary plan had 54 full weekends: 26 on Line 1, 23 on Line
#         2 and 5 on Line 4; 2024 review, attachment 3.)
# Station by-passes (trains run through one station without stopping) and single-line operation are not counted.
ACTUAL = {
    2017: {"FW": {1: 20, 2: 10, 3: 4, 4: 1}},
    2018: {"FW": 23, "SD": 3, "LO": 6},
    2019: {"SD": 5, "LO": 8, "EA": 28 * 4},
    2020: {"FW": 27, "SD": 13, "LO": 7, "EA": 138},
    2021: {"FW": 24, "SD": 5, "LO": 13, "EA": 135},
    2022: {"FW": 24, "SD": 6, "LO": 8, "EA": 116},
    2023: {"FW": 15, "SD": 4, "LO": 10, "EA": 130},
    2024: {"FW": 25, "SD": 2, "LO": 6, "EA": 169},
    2025: {"LO": 10, "EA": 217},
    2026: {"LO": 10 * AS_OF.timetuple().tm_yday / 365, "EA": 217 * AS_OF.timetuple().tm_yday / 365},
}
BASIS = {y: "actual" for y in range(2016, 2025)} | {2025: "actual; early closures and late openings as planned",
                                                     2026: "to 29 Nov; early closures and late openings as 2025's plan"}
PLANNED_KINDS = {2025: ["EA", "LO"], 2026: ["EA", "LO"]}
# Multi-day closures between St George and St Andrew (asbestos removal at St Patrick and Queen's Park): the 2020 and
# 2021 reviews do not give their sections; the 2021 review ties three of the four 2021 ones to this work.
MULTIDAY = {2020: [("St George", "St Andrew", {"wkd": 1, "sat": 1, "sun": 2}),   # 4 days
                   ("St George", "St Andrew", {"wkd": 6, "sat": 2, "sun": 2})],  # 10 days
            2021: [("St George", "St Andrew", {"wkd": 6, "sat": 2, "sun": 2})] * 4}

# Day-trips lost per closure of each type, in weekday-equivalents: a full weekend is a Saturday and a Sunday, a single
# day is one or the other, a late opening is a Sunday morning, an early closure is the late evening of a weeknight.
def day_weight(kind, year):
    f = dayfactor(year)
    return {"FW": f["sat"] + f["sun"], "SD": (f["sat"] + f["sun"]) / 2, "LO": f["sun"] * LO_SHARE,
            "EA": LATE_SHARE, "MD3": f["sat"] + 2 * f["sun"]}[kind]

# Hours of service lost, for counting closures without weighting by riders. "The subway system opens at 6 a.m., six days
# a week, and at 8 a.m. on Sundays, with a closing time between 2 a.m. and 3 a.m." (2019 and 2024 reviews); taken to
# 2 a.m. An hour lost on one section counts as one hour, however long the section.
SERVICE_HOURS = {"wkd": 20, "sat": 20, "sun": 18}
CLOSURE_HOURS = {"FW": SERVICE_HOURS["sat"] + SERVICE_HOURS["sun"],  # full weekend
                 "SD": (SERVICE_HOURS["sat"] + SERVICE_HOURS["sun"]) / 2,  # one weekend day
                 "LO": 4,  # late opening: 8 a.m. to noon on a Sunday
                 "EA": 3}  # early closure: 11 p.m. to 2 a.m.

rows = list(csv.DictReader(open("sources/disruptions/closures.csv")))
plan = {}  # year -> kind -> list of (line, a, b, count)
unplaced = []
for r in rows:
    a, b = station(r["from"]), station(r["to"])
    line = line_of(a, b) if a and b else None
    if not line:
        unplaced.append(r)
        continue
    i, j = sorted((LINES[line].index(a), LINES[line].index(b)))
    kind = r["type"]
    if kind == "SLO":
        continue
    plan.setdefault(int(r["year"]), {}).setdefault(kind, []).append((line, i, j, int(r["count"])))
plan[2026] = {k: v for k, v in plan[2025].items() if k in ("LO", "EA")}
for year in BLOGTO_YEARS:
    plan[year].pop("MD3", None)
    for kind in ("FW", "SD"):
        found = [(line, i, j, 1) for k, line, i, j, d, url in BLOGTO if k == kind and d.year == year]
        if found:
            plan[year][kind] = found
        else:
            plan[year].pop(kind, None)

closures = {}
for year in YEARS:
    per = {"FW": 0.0, "SD": 0.0, "LO": 0.0, "EA": 0.0, "MD": 0.0}
    counts = {}
    groups = {}  # the 2018 three-day closure counts with that year's full weekends
    for kind, items in plan[year].items():
        groups.setdefault("FW" if kind == "MD3" else kind, []).extend((kind, *it) for it in items)
    for group, items in groups.items():
        target = ACTUAL.get(year, {}).get(group)
        for line in sorted({it[1] for it in items}):
            on = [it for it in items if it[1] == line]
            if isinstance(target, dict):  # actual counts by line
                scale = target.get(line, 0) / sum(it[4] for it in on)
            elif target is None:  # the list is the year's actual closures
                scale = 1.0
            else:
                scale = target / sum(it[4] for it in items)
            for kind, ln, i, j, c in on:
                per[group] += weekday_trips(ln, year) * closed_share(ln, year, i, j) * day_weight(kind, year) * c * scale
            counts[(group, line)] = sum(it[4] for it in on) * scale
    # A type that took place but had nothing planned (2022's six single days) is placed like that year's weekends.
    for kind in ("SD", "LO"):
        target = ACTUAL.get(year, {}).get(kind)
        if target and kind not in plan[year]:
            fw = plan[year]["FW"]
            n = sum(it[3] for it in fw)
            per[kind] += sum(weekday_trips(ln, year) * closed_share(ln, year, i, j) * day_weight(kind, year) * c
                             for ln, i, j, c in fw) / n * target
            counts[(kind, 0)] = target
    for a, b, days in MULTIDAY.get(year, []):
        i, j = sorted((LINE1.index(a), LINE1.index(b)))
        f = dayfactor(year)
        per["MD"] += weekday_trips(1, year) * closed_share(1, year, i, j) * (days["wkd"] + f["sat"] * days["sat"] + f["sun"] * days["sun"])
    n = {k: sum(v for (kk, _), v in counts.items() if kk == k) for k in ("FW", "SD", "LO", "EA")}
    n["MD"] = len(MULTIDAY.get(year, []))
    md_hours = sum(sum(SERVICE_HOURS[k] * c for k, c in days.items()) for _, _, days in MULTIDAY.get(year, []))
    closures[year] = {"trips_M": {k: v / M for k, v in per.items()},
                      "counts": {f"{k}_line{l}" if l else k: round(v, 1) for (k, l), v in sorted(counts.items())},
                      "n": n, "hours": {k: n[k] * CLOSURE_HOURS[k] for k in CLOSURE_HOURS} | {"MD": md_hours}}

# ---------------------------------------------------------------- 5. reduced speed zones
# The page has had these layouts: "Northbound from Bloor to Rosedale" under a line heading (to Sep 2024), with
# "Both ways from X to Y" and "Northbound between X and Y stations" rows from January 2024; a two-column
# list of "St Clair and Davisville" / "Both ways" (Oct 2024 - Jul 2025); and a table per line and direction starting
# "Southbound Eglinton to Davisville" with the defect's length and speeds (from 31 Jul 2025). The page's own count
# ("There are currently 12 ...") counts each direction of a both-ways zone, as the zones below do.
DIRS = r"(North|South|East|West)bound"

def page_text(path):
    s = open(path, encoding="utf-8", errors="replace").read()
    s = re.sub(r"<script.*?</script>|<style.*?</style>|<!--.*?-->", "", s, flags=re.S | re.I)
    s = html.unescape(re.sub(r"<[^>]+>", "\n", s)).replace("\xa0", " ")
    t = [re.sub(r" +", " ", x).strip() for x in s.split("\n") if x.strip()]
    for k, x in enumerate(t):  # stop at the streetcar section
        if re.search(r"streetcar network|Route$", x) and k > 5:
            return t[:k]
    return t

def directed(line, a, b, way):
    """Directed links (line, k, +1/-1) between stations a and b; way is 'both' or the travel direction."""
    st = LINES[line]
    i, j = st.index(a), st.index(b)
    lo, hi = min(i, j), max(i, j)
    links = range(lo, hi)
    if way == "both":
        return {(line, k, d) for k in links for d in (1, -1)}
    if way == "from-to":
        return {(line, k, 1 if j > i else -1) for k in links}
    # Compass direction to direction along the list: on Line 1 south is towards Union from either side.
    if line == 1:
        south = 1 if lo < UNION else -1
        d = south if way == "s" else -south
    else:
        d = 1 if way == "e" else -1
    return {(line, k, d) for k in links}

def zones(path):
    """The page's stated count, and its zones as a list of (directed links, how many zones)."""
    t = page_text(path)
    stated = next((m.group(1) for x in t for m in [re.search(r"currently (\w+) [Rr]educed [Ss]peed [Zz]ones", x)] if m), None)
    found = []
    for k, x in enumerate(t):
        mult = re.search(r"\(x(\d)\)\s*$", x)
        x = re.sub(r"\s*\(x\d\)\s*$", "", x)
        n = int(mult.group(1)) if mult else 1
        # spellings the station list does not know
        x = re.sub(r"\s+stations?$", "", x).replace("Center", "Centre").replace("Woodbine Street", "Woodbine")
        x = re.sub(r"^Victoria and", "Victoria Park and", x.replace("Sumerhill", "Summerhill"))
        # Jan-Oct 2024: "Both ways from Bloor to Rosedale", "Northbound between Eglinton and Davisville stations"
        mb = re.match(r"(Both ways|" + DIRS + r") (?:from|between) (.+?) (?:to|and) (.+)$", x)
        if mb:
            a, b = station(mb.group(3)), station(mb.group(4))
            w = mb.group(1).lower()
            line = line_of(a, b, "" if w.startswith("both") else w) if a and b else None
            if line:
                if w.startswith("both"):
                    found += [(directed(line, a, b, "s" if line == 1 else "e"), n),
                              (directed(line, a, b, "n" if line == 1 else "w"), n)]
                else:
                    found.append((directed(line, a, b, w[0]), n))
            continue
        # "Sheppard-Yonge to York Mills" with its direction on the next line
        mt = re.match(r"(.+?) to (.+)$", x)
        if mt and not re.match(DIRS, x) and k + 1 < len(t) and re.match(DIRS + "$", t[k + 1]):
            a, b = station(mt.group(1)), station(mt.group(2))
            w = t[k + 1].lower()
            line = line_of(a, b, w) if a and b else None
            if line:
                found.append((directed(line, a, b, w[0]), n))
                continue
        m = re.match(DIRS + r"(?: from)? (.+?) to (.+)$", x)
        if m:
            a, b = station(m.group(2)), station(m.group(3))
            line = line_of(a, b, m.group(1)) if a and b else None
            if line:
                found.append((directed(line, a, b, "from-to"), n))
            continue
        m = re.match(r"(.+?) and (.+)$", x)
        if m and k + 1 < len(t) and re.match(r"Both ways|" + DIRS, t[k + 1]):
            a, b = station(m.group(1)), station(m.group(2))
            w = t[k + 1].lower()
            line = line_of(a, b, "" if w.startswith("both") else w) if a and b else None
            if not line:
                continue
            if w.startswith("both"):
                found += [(directed(line, a, b, "s" if line == 1 else "e"), n), (directed(line, a, b, "n" if line == 1 else "w"), n)]
            else:
                found.append((directed(line, a, b, w[0]), n))
    return stated, found

def snapshot_date(path):
    ts = re.search(r"(\d{14})", path).group(1)
    return datetime.date(int(ts[:4]), int(ts[4:6]), int(ts[6:8]))

snaps = []
for path in sorted(glob.glob("sources/disruptions/rsz/rsz-*.html")):
    stated, found = zones(path)
    if not found and stated is None:
        continue  # a page that is not the English list
    words = {"zero": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
             "nine": 9, "ten": 10, "eleven": 11, "twelve": 12}
    n_stated = int(stated) if stated and stated.isdigit() else words.get((stated or "").lower())
    snaps.append({"date": snapshot_date(path), "entries": found, "stated": n_stated,
                  "links": set().union(*(z for z, _ in found)) if found else set(), "zone_count": sum(n for _, n in found)})
snaps.sort(key=lambda s: s["date"])

def zone_share(line, year, zs):
    """Share of the line's trips that pass through at least one of the directed links zs."""
    on = [(k, d) for l, k, d in zs if l == line]
    if not on:
        return 0.0
    tot = 0.0
    for (i, j), v in trip_table(line, year).items():
        d = 1 if j > i else -1
        lo, hi = min(i, j), max(i, j)
        if any(dd == d and lo <= k < hi for k, dd in on):
            tot += v
    return tot

def daily_avg(line, year):
    return annual_trips(line, year) / 365

# The TTC: "One reduced speed zone can add approximately one to three minutes to a subway trip."
RSZ_MIN = 2
rsz = {y: {"trips_M": 0.0, "zone_days": 0.0, "delay_hours_M": 0.0, "observed_days": 0} for y in YEARS}
edges = [datetime.date(2024, 1, 1)] + [snaps[k]["date"] + (snaps[k + 1]["date"] - snaps[k]["date"]) / 2
                                       for k in range(len(snaps) - 1)] + [AS_OF + datetime.timedelta(days=1)]
for s, start, end in zip(snaps, edges[:-1], edges[1:]):
    per_year = {}
    day = start
    while day < end:
        y = day.year
        if y not in per_year:
            trips = sum(daily_avg(l, y) * zone_share(l, y, s["links"]) for l in (1, 2, 4))
            zcross = sum(n * daily_avg(l, y) * zone_share(l, y, z) for z, n in s["entries"] for l in {ll for ll, _, _ in z})
            per_year[y] = (trips, zcross)
        trips, zcross = per_year[y]
        rsz[y]["trips_M"] += trips / M
        rsz[y]["zone_days"] += s["zone_count"]
        rsz[y]["delay_hours_M"] += zcross * RSZ_MIN / 60 / M
        rsz[y]["observed_days"] += day <= snaps[-1]["date"]
        day += datetime.timedelta(days=1)

# 2023: the page was not archived. The TTC imposed 296 zones between 1 Jan 2023 and 10 Sep 2024 (CBC, 2024), about
# 14 a month; the 2024 snapshots show the same scale, so 2023 is taken as 2024's average, scaled for ridership.
r24 = rsz[2024]
k = sum(annual_trips(l, 2023) for l in (1, 2, 4)) / sum(annual_trips(l, 2024) for l in (1, 2, 4))
rsz[2023] = {"trips_M": r24["trips_M"] * k, "zone_days": r24["zone_days"] * 365 / 366,
             "delay_hours_M": r24["delay_hours_M"] * k, "observed_days": 0, "estimated": True}

# ---------------------------------------------------------------- output
out = {"service_hours": SERVICE_HOURS, "closure_hours_each": CLOSURE_HOURS, "years": YEARS, "basis": BASIS, "planned_kinds": PLANNED_KINDS, "as_of": AS_OF.isoformat(), "late_share": LATE_SHARE, "lo_share": LO_SHARE, "rsz_minutes": RSZ_MIN,
       "dayfactor_pre": DAYFACTOR_PRE, "dayfactor_now": DAYFACTOR_NOW, "by_year": {}}
for y in YEARS:
    c = closures[y]["trips_M"]
    total_trips = sum(annual_trips(l, y) for l in (1, 2, 3, 4) if pass_index(l, y)) / M
    out["by_year"][str(y)] = {
        "full_weekend_M": c["FW"], "single_day_M": c["SD"], "late_opening_M": c["LO"], "early_closure_M": c["EA"],
        "multi_day_M": c["MD"], "slow_zone_M": rsz[y]["trips_M"],
        "slow_zone_estimated": bool(rsz[y].get("estimated")), "slow_zone_observed_days": rsz[y]["observed_days"],
        "slow_zone_days": rsz[y]["zone_days"], "slow_zone_delay_hours_M": rsz[y]["delay_hours_M"],
        "line_trips_M": total_trips, "closure_counts": closures[y]["counts"],
        "closures_n": closures[y]["n"], "closure_hours": closures[y]["hours"],
        # days in the year that the figures cover (2026 runs to AS_OF); line_trips_M is for the whole year
        "days_counted": (min(datetime.date(y, 12, 31), AS_OF) - datetime.date(y, 1, 1)).days + 1,
    }
out["blogto_closures"] = [{"type": k, "line": l, "from": LINES[l][i], "to": LINES[l][j], "date": d.isoformat(), "url": u}
                          for k, l, i, j, d, u in BLOGTO]
out["snapshots"] = [{"date": s["date"].isoformat(), "zones": s["zone_count"], "stated": s["stated"]} for s in snaps]
out["trip_km"] = {"l1": TRIP_KM[1], "l2": TRIP_KM[2]}
out["unplaced_closures"] = [f'{r["year"]} {r["type"]} {r["from"]} - {r["to"]}' for r in unplaced]
write_output("disruptions", out, doc=__doc__, reads=["subway_trips", "sources/disruptions/", "sources/text/"])

if __name__ == "__main__":
    print(f"{'year':>6}{'weekend':>9}{'1-day':>7}{'late':>6}{'early':>7}{'multi':>7}{'slow':>7}{'all trips':>10}")
    for y in YEARS:
        b = out["by_year"][str(y)]
        print(f"{y:>6}{b['full_weekend_M']:9.1f}{b['single_day_M']:7.1f}{b['late_opening_M']:6.1f}"
              f"{b['early_closure_M']:7.1f}{b['multi_day_M']:7.1f}{b['slow_zone_M']:7.1f}{b['line_trips_M']:10.0f}")
    bad = [s for s in snaps if s["stated"] is not None and s["stated"] != s["zone_count"]]
    print(len(snaps), "snapshots;", len(bad), "where the page's count differs from the zones read:",
          [(s["date"].isoformat(), s["stated"], s["zone_count"]) for s in bad])
    print("unplaced closures:", out["unplaced_closures"])
