"""The Arroyo Avenue corridor's sources as they might have stood about 1931, made from today's.

    python3 era_1931.py <today's sources> <1931 sources>

Today's sources are what ../../los-angeles-today/tools/extract_region.py writes for the corridor (CITY=region.json).
The 1931 sources are the same files, so build_region.py builds them like any region. README.md says where each thing
comes from; in short:

  from the atlas's sheets (County Surveyor B-426, 1929-30 survey with later revisions)
      Arroyo Avenue's line, the roads' names of the time, which roads the sheets draw, the first survey's line east of
      the San Dimas Avenue junction (from its printed bearing and curve), the vacated La Puente Road, Roselawn Avenue
  from today's map (OpenStreetMap)
      where those roads lie (the freeway's middle for Arroyo Avenue, the old roads that are still streets), and each
      building's year built (Los Angeles County's come from the assessor's roll): only those built by 1931 stand
  from the survey of the ground (USGS 3DEP)
      today's heights, freeway cuts and all
  by rule, not from any source
      which other streets were there (those with buildings of the time along them), and what grew on the land
      (region.json "groves")
"""
import collections
import gzip
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import centre_line as CL

SRC, OUT = sys.argv[1], sys.argv[2]
YEAR = 1931
HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
report = {"year": YEAR}


def load(name):
    with gzip.open(os.path.join(SRC, name)) as f:
        return json.load(f)


def dump(name, obj):
    with gzip.open(os.path.join(OUT, name), "wt", compresslevel=6) as f:
        json.dump(obj, f, separators=(",", ":"))


def rnd(p):
    return [[round(float(x), 1), round(float(z), 1)] for x, z in p]


# ---------------------------------------------------------------- buildings: those standing by 1931
B = np.load(os.path.join(SRC, "r_bld.npz"))
with gzip.open(os.path.join(SRC, "r_bld_names.json.gz")) as f:
    BN = json.load(f)
yr = B["yr"]; off = B["off"]; xy = B["xy"].reshape(-1, 2)
keep = (yr > 0) & (yr <= YEAR)
idx = np.nonzero(keep)[0]
new_xy = np.concatenate([xy[off[i]:off[i + 1]] for i in idx]) if len(idx) else np.zeros((0, 2), np.float32)
new_off = np.concatenate([[0], np.cumsum([off[i + 1] - off[i] for i in idx])]).astype(np.int32)
np.savez_compressed(os.path.join(OUT, "r_bld.npz"), xy=new_xy.astype(np.float32).ravel(), off=new_off, part=B["part"][idx], yr=yr[idx],
                    **{k: B[k][idx] for k in ("h", "v", "mh", "mv", "rh", "rl")})
with gzip.open(os.path.join(OUT, "r_bld_names.json.gz"), "wt") as f:
    # Today's names (shops, churches under later names) are left off.
    json.dump({"names": ["" for _ in idx], **{k: [BN[k][i] for i in idx] for k in ("rs", "c", "rc", "mat", "k")}}, f, separators=(",", ":"))
CEN = np.array([xy[off[i]:off[i + 1]].mean(axis=0) for i in idx]) if len(idx) else np.zeros((0, 2))
report["buildings"] = {"today": int(len(yr)), "with_a_year": int((yr > 0).sum()), "standing_by_%d" % YEAR: int(len(idx))}
print("buildings today", len(yr), "with a year", int((yr > 0).sum()), "built by", YEAR, len(idx), flush=True)
cells = collections.defaultdict(list)
for n, c in enumerate(CEN):
    cells[(int(c[0] // 50), int(c[1] // 50))].append(n)


def old_buildings_along(p, reach=45.0):
    """How many of the 1931 buildings stand within `reach` of the line p."""
    a = np.array(p, np.float64)
    seen = set()
    for q0, q1 in zip(a, a[1:]):
        n = max(1, int(math.ceil(math.dist(q0, q1) / 15.0)))
        for k in range(n + 1):
            q = q0 + (q1 - q0) * k / n
            ci, cj = int(q[0] // 50), int(q[1] // 50)
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    for m in cells.get((ci + di, cj + dj), ()):
                        if m not in seen and math.dist(CEN[m], q) <= reach:
                            seen.add(m)
    return len(seen)


# ---------------------------------------------------------------- roads
R = load("r_roads.json.gz")
with open(os.path.join(HERE, "sheet_frames.json")) as f:
    FRAMES = [np.array(v["quad"]) for v in json.load(f).values()]


def in_quad(p, q):
    s = 0
    for a, b in zip(q, np.roll(q, -1, axis=0)):
        c = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        if abs(c) < 1e-9: continue
        if s == 0: s = 1 if c > 0 else -1
        elif (c > 0) != (s > 0): return False
    return True


def on_a_sheet(p):
    return any(in_quad(q, f) for q in p[::max(1, len(p) // 12)] + [p[-1]] for f in FRAMES)


# Roads the sheets draw that are still streets: today's name -> the sheet's name, the road's kind then, and whether it
# ran on beyond the sheets (the through roads are kept the corridor's whole length; the others only where a sheet shows them).
SHEET_ROADS = {
    "East Holt Avenue": ("Holt Avenue", "secondary", True), "East Oak Knoll Drive": ("Holt Avenue", "secondary", False),
    "West Holt Avenue": ("Holt Avenue", "secondary", True),
    "East Covina Hills Road": ("Pomona and Covina Road", "secondary", True), "Covina Hills Road": ("Pomona and Covina Road", "secondary", True),
    "Ridgeway Street": ("Pomona and Covina Road", "secondary", True),
    "Valley Boulevard": ("Valley Boulevard", "secondary", True),
    "South Barranca Street": ("Barranca Street", "tertiary", True), "South Barranca Avenue": ("Barranca Street", "tertiary", True),
    "North Barranca Avenue": ("Barranca Street", "tertiary", True),
    "Grand Avenue": ("Oregon Avenue", "tertiary", True), "South Grand Avenue": ("Oregon Avenue", "tertiary", True),
    "North Grand Avenue": ("Oregon Avenue", "tertiary", True),
    "San Dimas Avenue": ("San Dimas Avenue", "tertiary", True), "South San Dimas Avenue": ("San Dimas Avenue", "tertiary", True),
    "East Virginia Avenue": ("Virginia Avenue", "residential", False), "Virginia Avenue": ("Virginia Avenue", "residential", False),
    "East Golden Bough Drive": ("Golden Bough Drive", "residential", False),
    "South Monte Verde Street": ("Monte Verde Street", "residential", False), "North Monte Verde Drive": ("Monte Verde Street", "residential", False),
    "Fairplex Drive": ("Bellevue Avenue", "tertiary", False), "Bellevue Avenue": ("Bellevue Avenue", "tertiary", False),
    "Union Avenue": ("Union Avenue", "residential", False),
    "West Orange Grove Avenue": ("Orange Grove Avenue", "tertiary", False),
    "Arroyo Avenue": ("Arroyo Avenue", "residential", False),  # Pomona's own street of the name, east of Bellevue
    "Mount Vernon Avenue": ("Pomona Boulevard", "tertiary", False),
}
# Where a sheet draws only part of what is one street today: [west, east] in metres east of the origin.
ONLY_BETWEEN = {"Orange Grove Avenue": (45840.0, 1e9),   # from Bellevue Avenue east (sheet 8); west of it is later
                "Virginia Avenue": (37190.0, 38060.0)}    # Barranca Street to Oregon Avenue (sheet 1)
NOT_THEN = {"Humane Way"}  # stands in for Roselawn Avenue at Valley Boulevard, then leaves its line: the sheet's is drawn instead
LATER_NAMES = {"Fairplex Drive"}  # a street kept for its buildings beyond the sheets, whose name is a later one: left unnamed
STREETS = {"primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
WIDTH = {"secondary": 8.0, "tertiary": 7.5, "residential": 7.5}

roads = []          # the 1931 roads, in extract_region.py's form
anchored = []       # which of them a sheet vouches for
stats = collections.Counter()


def add(kind, p, name, w=None, sure=True, note=""):
    rec = {"k": kind, "p": rnd(p), "n": name, "l": "2", "w": str(w if w is not None else WIDTH.get(kind, 7.5))}
    roads.append(rec); anchored.append(sure)
    stats[note or kind] += 1
    return rec


def heading(p):
    return np.array(p[-1], np.float64) - np.array(p[0], np.float64)


# A divided road today is two one-way lines: only one is kept (the one that runs east, or north).
oneway = [r for r in R if r.get("o") == "yes" and r["k"] in STREETS and r.get("n")]
by_name = collections.defaultdict(list)
for r in oneway: by_name[r["n"]].append(r)


def second_carriageway(r):
    if r.get("o") != "yes" or not r.get("n"): return False
    h = heading(r["p"])
    if (h[0] if abs(h[0]) >= abs(h[1]) else -h[1]) >= 0: return False  # runs east or north: the one kept
    m = np.array(r["p"][len(r["p"]) // 2], np.float64)
    for o in by_name[r["n"]]:
        if o is r: continue
        ho = heading(o["p"])
        if float(np.dot(h, ho)) >= 0: continue
        a = np.array(o["p"], np.float64)
        if float(np.hypot(a[:, 0] - m[0], a[:, 1] - m[1]).min()) < 45.0: return True
    return False


for r in R:
    k = r["k"]; nm = r.get("n", "")
    if k == "service" and nm == "Mount Vernon Avenue": k = "residential"   # Pomona Boulevard's line; a service road today
    if k not in STREETS or nm in NOT_THEN: continue
    if second_carriageway(r):
        stats["second carriageways left out"] += 1; continue
    L = CL.length(r["p"])
    if r.get("o") == "yes" and L < 400.0 and math.dist(r["p"][0], r["p"][-1]) < 0.9 * L:
        stats["slip roads left out"] += 1; continue   # a short, curving one-way piece: a turn lane or a ramp of today's junctions
    if nm in SHEET_ROADS and (SHEET_ROADS[nm][2] or on_a_sheet(r["p"])) and all(
            ONLY_BETWEEN.get(SHEET_ROADS[nm][0], (-1e9, 1e9))[0] <= q[0] <= ONLY_BETWEEN.get(SHEET_ROADS[nm][0], (-1e9, 1e9))[1] for q in r["p"]):
        then, kind, _ = SHEET_ROADS[nm]
        if then == "Oregon Avenue" and not on_a_sheet(r["p"]):
            then = "Grand Avenue"   # the sheet writes Oregon only where it crosses Arroyo Avenue: beyond, the name it has now
        add(kind, r["p"], then, note="named on a sheet")
        continue
    n_old = old_buildings_along(r["p"])
    if (n_old >= 3 and n_old / max(L, 1.0) >= 1.0 / 250.0) or (n_old >= 2 and L <= 120.0):
        add("residential" if k in ("residential", "living_street", "unclassified") else "tertiary", r["p"], "" if nm in LATER_NAMES else nm, sure=False,
            note="kept for the 1931 buildings along it")
    else:
        stats["streets left out (nothing of 1931 along them)"] += 1

# ---- Arroyo Avenue, on the middle of the freeway that took its line
fw = [r for r in R if r["k"] == "motorway" and "San Bernardino" in r.get("n", "")]
east = CL.chains([r["p"] for r in fw if r["p"][-1][0] > r["p"][0][0]])[0]
west = CL.chains([r["p"] for r in fw if r["p"][-1][0] <= r["p"][0][0]])[0]
mid = CL.middle(east, west)


def nearest(pt):
    """The point of the freeway's middle line nearest pt (its index), and how far pt is from the line."""
    d = np.hypot(mid[:, 0] - pt[0], mid[:, 1] - pt[1]); k = int(np.argmin(d))
    off = float(d[k]); p = np.array(pt, np.float64)
    for a, b in ((mid[max(k - 1, 0)], mid[k]), (mid[k], mid[min(k + 1, len(mid) - 1)])):
        ab = b - a; L2 = float(ab @ ab)
        if L2 > 0:
            t = min(1.0, max(0.0, float((p - a) @ ab) / L2)); off = min(off, float(np.hypot(*(p - (a + ab * t)))))
    return k, off


def az(a):
    """A step of one metre on azimuth a (degrees east of north), as (east, south)."""
    return np.array([math.sin(math.radians(a)), -math.cos(math.radians(a))])


with open(os.path.join(HERE, "atlas", "marks.json")) as f:
    MARKS = json.load(f)
BARRANCA = MARKS["Arroyo_01_Barranca_Grand.jpg"]["A"]["ground"]      # the atlas's A and B on sheet 1, on the ground
OREGON = MARKS["Arroyo_01_Barranca_Grand.jpg"]["B"]["ground"]
HOLT_X = MARKS["Arroyo_02_Holt_Covina_Hills.jpg"]["A"]["ground"]     # sheet 2's A: where old Holt crosses the new line
_, dB = nearest(BARRANCA); _, dO = nearest(OREGON); _, dX = nearest(HOLT_X)
report["arroyo_on_freeway"] = {"barranca_off_m": round(dB, 1), "oregon_off_m": round(dO, 1), "holt_crossing_off_m": round(dX, 1)}


def abreast(pt):
    """Puts the point of the middle line abreast of pt into the line, so a road can begin or end exactly there."""
    global mid
    k, _ = nearest(pt); p = np.array(pt, np.float64); best = None
    for i in (max(k - 1, 0), min(k, len(mid) - 2)):
        a, b = mid[i], mid[i + 1]; ab = b - a; t = min(1.0, max(0.0, float((p - a) @ ab) / max(float(ab @ ab), 1e-9)))
        q = a + ab * t; d = float(np.hypot(*(p - q)))
        if best is None or d < best[0]: best = (d, i, t, q)
    _, i, t, q = best
    if 0.02 < t < 0.98: mid = np.vstack([mid[:i + 1], q[None, :], mid[i + 1:]])


abreast(BARRANCA); abreast(OREGON)
iB, _ = nearest(BARRANCA); iO, _ = nearest(OREGON)


def ends_of(names):
    pts = collections.Counter()
    for r in R:
        if r.get("n") in names and r["k"] in STREETS:
            pts[(r["p"][0][0], r["p"][0][1])] += 1; pts[(r["p"][-1][0], r["p"][-1][1])] += 1
    return [p for p, c in pts.items() if c == 1]


def meets(names, x_lo, x_hi):
    """Where a road of today (by its names) ends nearest the freeway's middle, between two eastings."""
    best = None
    for e in ends_of(names):
        if not x_lo <= e[0] <= x_hi: continue
        k, d = nearest(e)
        if best is None or d < best[1]: best = (k, d, e)
    return best


holt = meets({"East Holt Avenue"}, 37300, 38000)                       # where old Holt left the line, east of Barranca
hills = meets({"Covina Hills Road", "East Covina Hills Road"}, 41500, 42300)  # where the old road came down to it again
ridge = meets({"Ridgeway Street"}, 44500, 45000)                       # the top of the Pomona and Covina Road
iH = hills[0]; iR = ridge[0]

# The first survey's line east of the San Dimas Avenue junction: sheets 6 and 7 print its bearing (S 75 55'45" E) and
# the curve that brought it onto Valley Boulevard (N 88 13'00" E) at the Pomona and Covina Road: radius 1,500 ft through
# 15 55'15". Laid out from there backwards, from today's Ridgeway Street at Valley Boulevard.
J = None
for r in R:
    if r.get("n") == "Ridgeway Street":
        for q in r["p"]:
            if any(o.get("n") == "Valley Boulevard" and q in o["p"] for o in R): J = np.array(q, np.float64)
assert J is not None, "Ridgeway Street doesn't meet Valley Boulevard"
RAD = 1500 * 0.3048; DELTA = 15 + 55 / 60 + 15 / 3600
a0 = 88 + 13 / 60 + 180.0
curve = [J]
for i in range(1, 13):
    curve.append(curve[-1] + az(a0 + DELTA * (i - 0.5) / 12) * (RAD * math.radians(DELTA) / 12))
a1 = 360.0 - (75 + 55 / 60 + 45 / 3600)   # the reverse of S 75 55'45" E
PC = curve[-1]
best = None
for t in np.arange(0.0, 2600.0, 2.0):
    k, d = nearest(PC + az(a1) * t)
    if best is None or d < best[1]: best = (t, d, k)
    if d < 3.0: break
tangent_len, _, iJ = best
us99 = [q[0] for r in fw if "US 99" in r.get("r", "") for q in r["p"]]
report["first_survey_east"] = {"tangent_m": round(float(tangent_len)), "meets_freeway_at": [round(float(v), 1) for v in mid[iJ]],
                               "us_99_hist_on_the_freeway_ends_at_x": round(max(us99), 1) if us99 else None}
first = [mid[iJ]] + [PC + az(a1) * t for t in np.arange(math.floor(tangent_len / 40.0) * 40.0, -1.0, -40.0)] + curve[::-1][1:]

add("secondary", mid[:iB + 1], "Garvey Avenue", note="on the freeway's middle")
add("secondary", mid[iB:iO + 1], "Arroyo Avenue", w=9.0, note="on the freeway's middle")
add("track", mid[iO:iH + 1], "Arroyo Avenue (proposed)", w=12.0, note="on the freeway's middle")
add("secondary", mid[iH:iJ + 1], "Pomona and Covina Road", note="on the freeway's middle")
add("secondary", mid[iJ:iR + 1], "Pomona and Covina Road", note="on the freeway's middle")
add("track", first, "Arroyo Avenue (first survey)", w=12.0, note="laid out from the sheet's bearings")
# Short links where an old road came onto the line (the corner is under the freeway now).
for what, name in ((holt, "Holt Avenue"), (hills, "Pomona and Covina Road"), (ridge, "Pomona and Covina Road")):
    k, d, e = what
    if d > 1.0: add("secondary", [list(e), mid[k]], name, note="links to the line")
report["links_m"] = {"holt": round(holt[1], 1), "covina_hills": round(hills[1], 1), "ridgeway": round(ridge[1], 1)}

# The vacated La Puente Road (sheets 7 and 8): from the foot of the Pomona and Covina Road to Bellevue Avenue south of
# Holt, read off the sheets at Roselawn and at Bellevue (good to about 30 m).
RIDGE_S = max((e for e in ends_of({"Ridgeway Street"})), key=lambda e: e[1])
HUMANE = None
for r in R:
    if r.get("n") == "Humane Way":
        for q in r["p"]:
            if any(o.get("n") == "Valley Boulevard" and q in o["p"] for o in R): HUMANE = np.array(q, np.float64)
assert HUMANE is not None
BELLEVUE = None
for r in R:
    if r.get("n") in ("Fairplex Drive", "Bellevue Avenue"):
        for q in r["p"]:
            if any(o.get("n") in ("Valley Boulevard", "West Holt Avenue") and q in o["p"] for o in R):
                if BELLEVUE is None or q[1] > BELLEVUE[1]: BELLEVUE = np.array(q, np.float64)
assert BELLEVUE is not None
rose_s = HUMANE + az(180.0 - 0.1) * 348.0        # Roselawn Avenue North: S 0 06' E from Valley Boulevard to Pomona Boulevard
add("residential", [HUMANE, rose_s], "Roselawn Avenue", note="laid out from the sheet's bearings")
bell_s = BELLEVUE + az(180.0 - 0.34) * 350.0     # Bellevue Avenue south of Holt: S 0 20'20" E to Pomona Boulevard (under the freeway now)
add("tertiary", [BELLEVUE, bell_s], "Bellevue Avenue", note="laid out from the sheet's bearings")
add("residential", [list(RIDGE_S), HUMANE + az(180.0 - 0.1) * 257.0, BELLEVUE + az(180.0) * 87.0], "La Puente Road", sure=True, note="read off the sheets")

# ---- drop scraps: bits of street kept for their buildings that join nothing a sheet vouches for and are short
node = {}
parent = list(range(len(roads)))


def find(a):
    while parent[a] != a:
        parent[a] = parent[parent[a]]; a = parent[a]
    return a


for n, r in enumerate(roads):
    for q in r["p"]:
        key = (round(q[0] * 2), round(q[1] * 2))
        if key in node: parent[find(n)] = find(node[key])
        else: node[key] = n
comp_len = collections.Counter(); comp_sure = collections.Counter()
for n, r in enumerate(roads):
    c = find(n); comp_len[c] += CL.length(r["p"]); comp_sure[c] += 1 if anchored[n] else 0
kept = [r for n, r in enumerate(roads) if comp_sure[find(n)] or comp_len[find(n)] >= 300.0]
stats["scraps dropped"] = len(roads) - len(kept)
dump("r_roads.json.gz", kept)
km = collections.Counter()
for r in kept: km[r["n"] or "(unnamed)"] += CL.length(r["p"]) / 1000.0
report["roads"] = {"today_streets": sum(1 for r in R if r["k"] in STREETS), "kept": len(kept), "how": dict(stats),
                   "km_by_name": {k: round(v, 2) for k, v in km.most_common(30)}}
print("roads kept", len(kept), dict(stats), flush=True)

# ---------------------------------------------------------------- the land, the places, the railways
AREAS = load("r_areas.json.gz")
areas = [a for a in AREAS if a["k"] == "water" and a.get("n") == "Puddingstone Reservoir"]  # filled in 1928; nothing else of today's
dump("r_areas.json.gz", areas)
PTS = load("r_points.json.gz")
NOT_YET = {"Diamond Bar", "Woodside Village", "Citrus"}   # a ranch then, and two names of later years
points = [p for p in PTS if p["k"] in ("city", "town", "village", "hamlet", "peak") and p["n"] not in NOT_YET]
# The tracts the sheets name, where the sheets write them.
for name, at in (("Phillips Tract", (37560.0, 2010.0)), ("Shouse and Chapman Tract", (40350.0, 1930.0)), ("J. E. Packard's Orange Grove Tract", (46090.0, 3070.0))):
    points.append({"k": "neighbourhood", "n": name, "p": list(at)})
dump("r_points.json.gz", points)
RAILS = load("r_rails.json.gz")
THEN = {"Los Angeles Subdivision": "Union Pacific (Los Angeles and Salt Lake)", "UP Los Angeles Subdivision": "Union Pacific (Los Angeles and Salt Lake)",
        "UP Alhambra Subdivision": "Southern Pacific", "Pasadena Subdivision": "Santa Fe", "Metrolink San Gabriel Subdivision": ""}
rails = []
for r in RAILS["rails"]:
    if r["k"] != "rail" or r.get("sv") or r.get("n") not in THEN: continue
    q = dict(r); q["n"] = THEN[r["n"]]; rails.append(q)
dump("r_rails.json.gz", {"rails": rails, "routes": []})
report["rails_kept"] = len(rails); report["places"] = [p["n"] for p in points]
with open(os.path.join(OUT, "era_report.json"), "w") as f:
    json.dump(report, f, indent=1)
print(json.dumps(report, indent=1))
