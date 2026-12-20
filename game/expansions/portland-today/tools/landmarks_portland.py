"""Portland's landmarks, for build_region.py (CITY=.../portland-today/tools/region.json). The bridges first: the map
gives their roads; their heights over the river and the structures that carry them are set here from the real ones
(Multnomah County, ODOT, TriMet and the bridges' own records), and pdx_landmarks.gd builds each along its deck.

build(ctx) runs before the heights where ways meet are joined: it raises each bridge's deck to its real clearance over
the river (the map's bridge ways were laid straight between their own ends, and where a bridge is cut into several ways,
a way between two piers lay at the water). after_join(...) runs once the heights are settled and records, for each
bridge, its deck's line and height every 5 m and where its spans, piers, towers and arches stand.
"""
import math
import numpy as np

# Colours, as the bridges are painted now.
ODOT_GREEN = (0.42, 0.56, 0.46)  # the St. Johns' "verdant green" (ODOT Green started with it, 1931)
BLACK = (0.13, 0.13, 0.14)
GG_RED = (0.74, 0.24, 0.15)  # the Broadway: "Golden Gate red" since 1963
DARK_GREEN = (0.18, 0.33, 0.25)  # the Hawthorne since 1999, with red trim
BLUE_GREEN = (0.16, 0.36, 0.4)  # the Ross Island: deep blue-green (repainted to its 1967 colour, 2019)
LIGHT = (0.86, 0.87, 0.86)
GREY = (0.6, 0.62, 0.6)
CONCRETE = (0.78, 0.76, 0.71)

# Each bridge: the names of its ways on the map; what it is; its clearance over the river at low water (m) under the
# middle of its main span; its spans in order across the river (metres; each [length, what it is]) and which of them
# is set over the middle of the channel; the rest as the scene needs it. Numbers from Multnomah County (multco.us),
# ODOT, TriMet, HAER/NRHP records; where a number wasn't found it says "est.".
BRIDGES = [
    dict(n="St. Johns Bridge", ways=["Saint Johns Bridge"], style="suspension", clear=62.0, deck=2.5, grade=0.045, col=ODOT_GREEN,
         spans=[[131.0, "side"], [368.0, "main"], [131.0, "side"]], centre=1, tower=124.0,  # 1931: 408 ft towers, 1,207 ft span, 205 ft clear
         approach="gothic"),
    dict(n="Fremont Bridge", ways=["Fremont Bridge"], style="tied_arch", clear=53.0, deck=1.5, grade=0.04, col=LIGHT, decks=2, gap=7.5,
         spans=[[137.7, "deck_arch"], [382.6, "tied_arch"], [137.7, "deck_arch"]], centre=1, rise=116.0, through=275.0),  # 1973
    dict(n="Broadway Bridge", ways=["Broadway Bridge"], style="rall", clear=21.3, deck=1.5, grade=0.05, col=GG_RED,
         spans=[[82.3, "petit"], [87.2, "petit"], [90.5, "petit"], [84.7, "rall"], [56.4, "pratt"]], centre=3),  # 1913; 70 ft clear
    dict(n="Steel Bridge", ways=["Steel Bridge", "Steel Bridge (Upper Deck)"], low_ways=["Steel Bridge (Lower Deck)"], style="double_lift", clear=7.9, deck=14.1, grade=0.05, col=BLACK,
         spans=[[88.0, "pratt_deep"], [64.3, "lift2"], [88.0, "pratt_deep"]], centre=1, tower=62.0, rail_deck=9.4),  # 1912; lower deck 26 ft up
    dict(n="Burnside Bridge", ways=["Burnside Bridge"], style="bascule", clear=19.5, deck=2.0, grade=0.05, col=(0.7, 0.69, 0.64),
         spans=[[81.7, "deck_truss"], [76.8, "strauss"], [81.7, "deck_truss"]], centre=1, houses="renaissance"),  # 1926; 64 ft clear
    dict(n="Morrison Bridge", ways=["Morrison Bridge"], style="bascule", clear=21.0, deck=2.0, grade=0.05, col=GREY,
         spans=[[72.5, "deck_truss"], [86.7, "chicago"], [72.5, "deck_truss"]], centre=1, houses="modern"),  # 1958; 69 ft clear
    dict(n="Hawthorne Bridge", ways=["Hawthorne Bridge"], style="lift", clear=15.0, deck=1.5, grade=0.05, col=DARK_GREEN, trim=(0.68, 0.17, 0.14),
         spans=[[78.0, "parker"], [74.4, "lift"], [78.0, "parker"], [63.8, "parker"], [63.8, "parker"], [63.8, "parker"]], centre=1,
         tower=50.3, anchor="west"),  # 1910; 244 ft lift span, towers 165 ft above the deck, 49 ft clear
    dict(n="Marquam Bridge", ways=["Marquam Bridge"], style="double_deck", clear=40.0, deck=1.5, grade=0.045, col=(0.58, 0.63, 0.58), decks=2, gap=8.5,
         spans=[[92.0, "cant_through"], [134.1, "cant_through"], [92.0, "cant_through"]], centre=1),  # 1966; 440 ft span, 130 ft clear
    dict(n="Ross Island Bridge", ways=["Ross Island Bridge"], style="cantilever_deck", clear=36.0, deck=2.0, grade=0.045, col=BLUE_GREEN,
         spans=[[102.0, "cant_deck"], [163.1, "cant_deck"], [102.0, "cant_deck"]], centre=1),  # 1926; 535 ft span; clearance est.
    dict(n="Tilikum Crossing", ways=["Tilikum Crossing"], style="cablestay", clear=23.6, deck=2.4, grade=0.05, col=(0.95, 0.95, 0.93),
         spans=[[118.9, "stay_end"], [237.7, "stay_main"], [118.9, "stay_end"]], centre=1, tower=55.0, rails=True),  # 2015; 780 ft span, 180 ft
    dict(n="Sellwood Bridge", ways=["Sellwood Bridge"], style="deck_arch", clear=23.0, deck=2.5, grade=0.05, col=(0.62, 0.64, 0.64),
         spans=[[117.3, "deck_arch"], [129.5, "deck_arch"], [141.7, "deck_arch"]], centre=1),  # 2016; 385, 425, 465 ft; 75 ft clear
    dict(n="Interstate Bridge", ways=["Interstate Bridge"], style="twin_lift", clear=11.6, deck=1.5, grade=0.045, col=(0.5, 0.58, 0.52),
         spans=[[80.8, "parker"], [84.7, "lift"], [83.8, "parker"]] + [[80.8, "parker"]] * 6, centre=1, tower=57.9, anchor="north",
         hump=[3, 5, 21.9]),  # 1917/1958; 278 ft lift span, towers 190 ft; the hump south of it 72 ft clear, the rest 38 ft
    dict(n="Oregon City Bridge", ways=["Oregon City Bridge"], style="through_arch", clear=None, deck=0.0, grade=0.05, col=(0.84, 0.83, 0.79),
         spans=[[109.7, "through_arch"]], centre=0, rise=None),  # 1922, McCullough: a 360 ft steel arch cased in gunite
]
NOT_MAIN = ("footway", "path", "steps", "track", "cycleway", "pedestrian")


def _axis(pts):
    c0 = pts.mean(axis=0)
    _, _, vt = np.linalg.svd(pts - c0)
    ua = vt[0]
    if ua[0] < 0 or (abs(ua[0]) < 1e-6 and ua[1] < 0): ua = -ua  # west to east (or north to south)
    return c0, ua, np.array([-ua[1], ua[0]])


def build(ctx):
    G, ground, inside, area = ctx["G"], ctx["ground"], ctx["inside"], ctx["area"]
    RAW, SEA, roads, AREAS = ctx["RAW"], ctx["SEA"], ctx["roads"], ctx["AREAS"]
    X0, Z0, CELL, GX, GZ = ctx["X0"], ctx["Z0"], ctx["CELL"], ctx["GX"], ctx["GZ"]
    RAILS = ctx.get("RAILS", [])

    def cell(p):
        i = int((p[0] - X0) / CELL); j = int((p[1] - Z0) / CELL)
        return (j, i) if 0 <= i < GX and 0 <= j < GZ else None
    def wet(p):
        c = cell(p); return c is not None and bool(SEA[c])
    def level(p):
        c = cell(p); return float(RAW[c]) if c is not None else 0.0

    found = []
    for B in BRIDGES:
        ways = [i for i, r in enumerate(roads) if r["b"] and r["n"] in B["ways"]]
        main = [i for i in ways if roads[i]["k"] not in NOT_MAIN] or ways
        if not main:
            print("  no bridge:", B["n"]); continue
        # The line across the river: from the main ways that cross the water (others named for the bridge can be its
        # ramps, running off another way).
        crossing = [i for i in main if any(wet(q) for q in roads[i]["p"])] or main
        P = np.concatenate([roads[i]["p"] for i in crossing]).astype(np.float64)
        c0, ua, va = _axis(P)
        t = (P - c0) @ ua
        wet_t = [x for x in np.arange(t.min(), t.max(), 4.0) if wet(c0 + ua * x)]
        if wet_t:
            near = (t > min(wet_t) - 200) & (t < max(wet_t) + 200)
            if near.sum() > 6:
                c0, ua, va = _axis(P[near])
                t = (P - c0) @ ua
                wet_t = [x for x in np.arange(t.min(), t.max(), 4.0) if wet(c0 + ua * x)]
        if not wet_t:
            print("  bridge not over water:", B["n"]); continue
        w0, w1 = min(wet_t), max(wet_t)
        lv = float(np.median([level(c0 + ua * x) for x in wet_t]))
        total = sum(s[0] for s in B["spans"])
        anchor = B.get("anchor", "centre")
        flip = False
        if anchor == "north":
            # The lift span near the Washington shore: the structure runs from the north bank south (z grows south).
            flip = (c0 + ua * w0)[1] > (c0 + ua * w1)[1]
        spans = B["spans"][::-1] if flip else list(B["spans"])
        idx = list(range(len(spans)))[::-1] if flip else list(range(len(spans)))  # laid span -> its number in B["spans"]
        k_main = idx.index(B["centre"])
        before = sum(s_[0] for s_ in spans[:k_main])
        if anchor == "west":
            start = w0 - 12.0  # the first span from the seawall
        elif anchor == "north":
            start = (w1 + 15.0 - total) if flip else (w0 - 15.0)
        else:
            start = (w0 + w1) / 2.0 - before - spans[k_main][0] / 2.0
        edges = np.concatenate([[0.0], np.cumsum([s_[0] for s_ in spans])]) + start
        rec = dict(B=B, ways=ways, main=main, crossing=crossing, c0=c0, ua=ua, va=va, water=(w0, w1), level=lv, start=start, spans=spans)
        found.append(rec)
        # ---- the deck's height: its real clearance over the main span, falling away along the approaches.
        if B["clear"] is not None:
            peak = lv + B["clear"] + B["deck"]
            m0, m1 = edges[k_main], edges[k_main + 1]
            hump = B.get("hump")
            if hump:
                ks = [idx.index(k) for k in range(hump[0], hump[1])]
                h0, h1 = edges[min(ks)], edges[max(ks) + 1]
                hpeak = lv + hump[2] + B["deck"]
            def target(tt, m0=m0, m1=m1, peak=peak, B=B, hump=hump, h0=(h0 if hump else 0), h1=(h1 if hump else 0), hpeak=(hpeak if hump else 0)):
                y = peak - B["grade"] * np.maximum(0.0, np.maximum(m0 - tt, tt - m1))
                if hump:
                    y = np.maximum(y, hpeak - B["grade"] * np.maximum(0.0, np.maximum(h0 - tt, tt - h1)))
                return y
            rec["target"] = target
            decks = B.get("decks", 1)
            Ls = sorted(set(roads[i]["L"] for i in crossing))
            upper_L = Ls[-1]
            for i in main:
                r = roads[i]; p = r["p"].astype(np.float64)
                tt = (p - c0) @ ua; sd = (p - c0) @ va
                on = (tt > start - 400) & (tt < start + total + 400) & (np.abs(sd) < 60)
                if not on.any(): continue
                want = target(tt)
                if decks == 2 and (r["L"] == upper_L or len(Ls) == 1):
                    want = want + B["gap"]  # the clearance is under the lower deck; the upper is a storey above it
                r["y"] = np.where(on, np.maximum(r["y"], want), r["y"]).astype(np.float32)
            if B["style"] == "double_lift":
                # The Steel Bridge's lower deck: the railroad and the path, 26 ft over the river (when it's down).
                low = lv + B["rail_deck"]
                for r in RAILS:
                    if not r["b"] or r["L"] >= 2: continue
                    p = r["p"].astype(np.float64); tt = (p - c0) @ ua; sd = (p - c0) @ va
                    on = (tt > start - 80) & (tt < start + total + 80) & (np.abs(sd) < 25)
                    if on.any(): r["y"] = np.where(on, np.maximum(r["y"], low - 0.05 * np.maximum(0, np.maximum(start - tt, tt - start - total))), r["y"]).astype(np.float32)
                for i, r in enumerate(roads):
                    if r["b"] and r["n"] in B.get("low_ways", []):
                        p = r["p"].astype(np.float64); tt = (p - c0) @ ua
                        r["y"] = np.maximum(r["y"], low - 0.05 * np.maximum(0, np.maximum(start - tt, tt - start - total))).astype(np.float32)
                        ways.append(i)
                for r in RAILS:
                    if not r["b"] or r["L"] < 2: continue
                    p = r["p"].astype(np.float64); tt = (p - c0) @ ua; sd = (p - c0) @ va
                    on = (tt > start - 300) & (tt < start + total + 300) & (np.abs(sd) < 25)
                    if on.any(): r["y"] = np.where(on, np.maximum(r["y"], target(tt)), r["y"]).astype(np.float32)
            if B.get("rails"):
                for r in RAILS:
                    if not r["b"]: continue
                    p = r["p"].astype(np.float64); tt = (p - c0) @ ua; sd = (p - c0) @ va
                    on = (tt > start - 300) & (tt < start + total + 300) & (np.abs(sd) < 25)
                    if on.any(): r["y"] = np.where(on, np.maximum(r["y"], target(tt)), r["y"]).astype(np.float32)
        print("  bridge: %-20s water %5.0f m wide at %.1f m; spans %4.0f m from %.0f" % (B["n"], w1 - w0, lv, total, start))
    # ---- every other bridge over the water clears it: 8 m for a road or a railway, 5 m for a path (the map's bridges
    # are otherwise laid between their own ends, and a way between two piers lay at the water).
    named = set(i for rec in found for i in rec["ways"])
    lifted = 0
    for kind, coll in (("road", roads), ("rail", RAILS)):
        for i, r in enumerate(coll):
            if not r["b"] or (kind == "road" and i in named): continue
            p = r["p"]
            wets = [k for k in range(len(p)) if wet(p[k])]
            if not wets: continue
            clear = 5.0 if (kind == "road" and r["k"] in NOT_MAIN) else 8.0
            need = r["y"].astype(np.float64).copy()
            s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p.astype(np.float64), axis=0).T))])
            for k in wets:
                need = np.maximum(need, level(p[k]) + clear - np.abs(s - s[k]) * 0.05)
            if (need > r["y"] + 0.3).any():
                r["y"] = need.astype(np.float32); lifted += 1
    print("  other bridges over the water lifted to clear it:", lifted)
    ctx["_pdx_bridges"] = found

    landmarks = _landmarks(ctx)
    recolour = {"US Bancorp Tower": (0.64, 0.47, 0.46),  # "Big Pink": its granite and glass
                "Wells Fargo Center": (0.86, 0.85, 0.81), "The Portland Building": (0.86, 0.8, 0.68),
                "Portland Union Station": (0.74, 0.6, 0.47), "Pittock Mansion": (0.78, 0.74, 0.66)}
    BC, BPART = ctx["BC"], ctx["BPART"]
    spires = [np.array([1288.0, -1086.0]), np.array([1230.0, -1145.0])]
    def colour_fix(i, nm, c, h, col):
        # The Oregon Convention Center's twin spires, glass.
        if BPART[i] and h > 60 and any(math.dist(c, q) < 8 for q in spires): return (0.56, 0.68, 0.76)
        if BPART[i] and any(math.dist(c, q) < 40 for q in [np.array([250.0, -405.0])]) and h > 100: return (0.64, 0.47, 0.46)
        return col
    return {"landmarks": landmarks, "drop": [], "recolour": recolour, "styles": [], "skip": set(),
            "height_fix": lambda i, nm, c, h, part: h, "colour_fix": colour_fix, "_ctx": ctx}


def _landmarks(ctx):
    """The city's own landmarks: what the map has only as an outline, or not at all."""
    G, ground, inside, area = ctx["G"], ctx["ground"], ctx["inside"], ctx["area"]
    BXY, BOFF, BNAME, BPART = ctx["BXY"], ctx["BOFF"], ctx["BNAME"], ctx["BPART"]
    RAW, SEA, roads, AREAS, POINTS = ctx["RAW"], ctx["SEA"], ctx["roads"], ctx["AREAS"], ctx["POINTS"]
    X0, Z0, CELL, GX, GZ = ctx["X0"], ctx["Z0"], ctx["CELL"], ctx["GX"], ctx["GZ"]
    r1 = lambda v: round(float(v), 1)
    def gy(p): return float(ground(np.array([p[0]]), np.array([p[1]]), G)[0])
    def bpoly(name):
        for i, n in enumerate(BNAME):
            if n == name and not BPART[i]: return BXY[BOFF[i]:BOFF[i + 1]].astype(np.float64)
        return None
    def point(name):
        for q in POINTS:
            if q.get("n") == name: return np.array(q["p"], np.float64)
        return None
    def street_dir(pt, name):
        best = None
        for r in roads:
            if r["n"] != name: continue
            p = r["p"].astype(np.float64)
            for k in range(len(p) - 1):
                d = np.hypot(*((p[k] + p[k + 1]) / 2 - pt))
                if best is None or d < best[0]: best = (d, (p[k + 1] - p[k]) / max(np.hypot(*(p[k + 1] - p[k])), 1e-6))
        return best[1] if best else np.array([0.0, 1.0])
    out = []
    # Union Station's clock tower (1896), 46 m, at the south end of the station toward NW 6th Avenue: its clocks, its
    # "GO BY TRAIN" signs (two faces) and "UNION STATION" (the others), red neon since 1948.
    us = bpoly("Portland Union Station")
    if us is not None:
        end = us[np.argmax(us[:, 1])]
        near = us[np.hypot(*(us - end).T) < 18]
        c0 = us.mean(axis=0); ax = end - c0; ax /= np.hypot(*ax)
        c = near.mean(axis=0) - ax * 7.0
        out.append({"kind": "union_tower", "n": "Union Station clock tower", "p": [], "c": [r1(c[0]), r1(c[1])], "drop": False,
                    "ax": [round(float(ax[0]), 3), round(float(ax[1]), 3)], "base": r1(gy(c)), "h": 46.0})
    # The "Portland Oregon" sign (1940, the city's since 2010) on the White Stag Building, facing the Burnside Bridge.
    ws = bpoly("White Stag Building")
    if ws is not None:
        c = ws.mean(axis=0)
        toward = np.array([948.0, -458.0]) - c; toward /= np.hypot(*toward)  # the Burnside Bridge
        out.append({"kind": "stag_sign", "n": "Portland Oregon sign", "p": [], "c": [r1(c[0]), r1(c[1])], "drop": False,
                    "out": [round(float(toward[0]), 3), round(float(toward[1]), 3)], "base": r1(gy(c) + 22.0)})
    # Pioneer Courthouse Square: "Portland's living room", the block west of the courthouse, brick steps down into it;
    # its weather machine; and in December the city's 75 ft Christmas tree.
    corners = []
    for a_, b_ in (("Southwest 6th Avenue", "Southwest Yamhill Street"), ("Southwest Broadway", "Southwest Yamhill Street"),
                   ("Southwest 6th Avenue", "Southwest Morrison Street"), ("Southwest Broadway", "Southwest Morrison Street")):
        best = None
        for r in roads:
            if r["n"] != a_: continue
            for o in roads:
                if o["n"] != b_: continue
                for q in r["p"]:
                    d = np.hypot(*(o["p"] - q).T).min()
                    if d < 1.0: best = q.astype(np.float64)
        if best is not None: corners.append(best)
    if len(corners) == 4:
        c = np.mean(corners, axis=0)
        ax = (corners[0] - corners[2]); ax /= np.hypot(*ax)  # along the avenues
        out.append({"kind": "pcsq", "n": "Pioneer Courthouse Square", "p": [], "c": [r1(c[0]), r1(c[1])], "drop": False,
                    "ax": [round(float(ax[0]), 3), round(float(ax[1]), 3)], "base": r1(gy(c))})
    # The Chinatown Gateway (1986) over NW 4th Avenue at Burnside.
    cg = point("Chinatown Gateway")
    if cg is not None:
        d = street_dir(cg, "Northwest 4th Avenue")
        out.append({"kind": "china_gate", "n": "Chinatown Gateway", "p": [], "c": [r1(cg[0]), r1(cg[1])], "drop": False,
                    "ax": [round(float(d[0]), 3), round(float(d[1]), 3)], "base": r1(gy(cg))})
    # USS Blueback (SS-581), the Navy's last diesel submarine, moored at OMSI since 1994.
    bb = bpoly("USS Blueback")
    if bb is not None:
        c = bb.mean(axis=0); _, _, vt = np.linalg.svd(bb - c); ax = vt[0]
        lv = float(RAW[int((c[1] - Z0) / CELL), int((c[0] - X0) / CELL)])
        out.append({"kind": "submarine", "n": "USS Blueback", "p": [], "c": [r1(c[0]), r1(c[1])], "drop": True,
                    "ax": [round(float(ax[0]), 3), round(float(ax[1]), 3)], "base": r1(min(lv, 4.1))})
    # The Portland Aerial Tram (2007): from South Moody and Gibbs, due west 1 km and 152 m up to OHSU's Kohler Pavilion,
    # over a single 60 m tower; the upper station stands 42.7 m over its ground.
    low = None
    for r in roads:
        if r["n"] != "South Moody Avenue": continue
        for o in roads:
            if o["n"] != "South Gibbs Street": continue
            for q in r["p"]:
                if np.hypot(*(o["p"] - q).T).min() < 1.0: low = q.astype(np.float64)
    if low is not None:
        lower = low + np.array([-14.0, 0.0])
        upper = lower + np.array([-1000.0, 0.0])
        tower = lower + np.array([-560.0, 0.0])
        ly = gy(lower) + 9.0; uy = gy(upper) + 42.7; ty = gy(tower) + 60.0
        if uy - ly < 140: uy = ly + 152.0
        out.append({"kind": "tram", "n": "Portland Aerial Tram", "p": [], "c": [r1(lower[0]), r1(lower[1])], "drop": False,
                    "lower": [r1(lower[0]), r1(lower[1]), r1(ly)], "tower": [r1(tower[0]), r1(tower[1]), r1(ty)],
                    "upper": [r1(upper[0]), r1(upper[1]), r1(uy)], "tower_base": r1(gy(tower)), "upper_base": r1(gy(upper)),
                    "lower_base": r1(gy(lower))})
    # Willamette Falls: the river's horseshoe over the basalt at Oregon City, 12 to 15 m. Its crest: the river's cells
    # high on the shelf with low water just downstream.
    j0, j1 = int((18200 - Z0) / CELL), int((18640 - Z0) / CELL); i0, i1 = int((4300 - X0) / CELL), int((5150 - X0) / CELL)
    crest = []
    for j in range(j0, j1):
        for i in range(i0, i1):
            if not SEA[j, i] or RAW[j, i] < 13.5: continue
            lows = [(dj, di) for dj in (-2, -1, 0, 1, 2) for di in (-2, -1, 0, 1, 2) if SEA[j + dj, i + di] and RAW[j + dj, i + di] < 8.0]
            if lows:
                dj, di = min(lows, key=lambda q: q[0] ** 2 + q[1] ** 2)
                crest.append((X0 + i * CELL, Z0 + j * CELL, float(RAW[j, i]), di, dj))
    if len(crest) > 6:
        P = np.array([q[:2] for q in crest]); c = P.mean(axis=0); _, _, vt = np.linalg.svd(P - c); ax = vt[0]
        order = np.argsort((P - c) @ ax)
        pts = []
        last = None
        for k in order:
            q = crest[k]
            if last is not None and math.dist(q[:2], last) < 10.0: continue
            pts += [r1(q[0]), r1(q[1]), r1(q[2]), round(float(q[3]), 0), round(float(q[4]), 0)]
            last = q[:2]
        foot = float(np.median([RAW[j, i] for j in range(j0, j1) for i in range(i0, i1) if SEA[j, i] and RAW[j, i] < 6.0] or [3.1]))
        out.append({"kind": "falls", "n": "Willamette Falls", "p": [], "c": [r1(c[0]), r1(c[1])], "drop": False, "crest": pts, "foot": r1(foot)})
        print("  Willamette Falls: crest of", len(pts) // 5, "points over", round(float(np.ptp((P - c) @ ax))), "m, to", round(foot, 1), "m")
    for lm in out: print("  landmark:", lm["n"], lm["c"])
    return out


def after_join(landmarks, roads, AREAS, inside, ctx=None):
    """The bridges, once the heights are settled: each one's deck line and height every 5 m, its width, the river under
    it, and where its spans stand along it."""
    if ctx is None or "_pdx_bridges" not in ctx: return
    r1 = lambda v: round(float(v), 1)
    for rec in ctx["_pdx_bridges"]:
        B = rec["B"]; c0, ua, va = rec["c0"], rec["ua"], rec["va"]
        start = rec["start"]; spans = rec["spans"]; total = sum(s[0] for s in spans)
        t0, t1 = start - 60.0, start + total + 60.0
        # The deck: the main ways' points along the line, by station: the middle across (between the outermost
        # carriageways), the highest deck, the lowest (a double deck), the half-width.
        pts = []
        for i in rec["main"]:
            r = roads[i]; p = r["p"].astype(np.float64); y = r["y"].astype(np.float64)
            # densify to 2 m so a long straight way gives a point at every station
            for k in range(len(p) - 1):
                n = max(1, int(math.hypot(*(p[k + 1] - p[k])) / 2.0))
                for f in np.linspace(0, 1, n, endpoint=False):
                    q = p[k] + (p[k + 1] - p[k]) * f
                    tt = (q - c0) @ ua; sd = (q - c0) @ va
                    if t0 <= tt <= t1 and abs(sd) < 45:
                        pts.append((tt, sd, y[k] + (y[k + 1] - y[k]) * f, r["w"], r["L"]))
        if len(pts) < 10:
            print("  no deck for", B["n"]); continue
        pts = np.array(pts)
        wide = []
        for i in rec["ways"]:
            p = roads[i]["p"].astype(np.float64)
            tt = (p - c0) @ ua; sd = (p - c0) @ va
            ok = (tt >= t0) & (tt <= t1) & (np.abs(sd) < 30)
            for k in np.nonzero(ok)[0]: wide.append((tt[k], sd[k], roads[i]["w"]))
        wide = np.array(wide) if wide else np.zeros((0, 3))
        path = []; lows = []; halves = []
        for x in np.arange(t0, t1 + 0.1, 5.0):
            m = np.abs(pts[:, 0] - x) <= 3.5
            if not m.any(): continue
            q = pts[m]
            lo = (q[:, 1] - q[:, 3] / 2).min(); hi = (q[:, 1] + q[:, 3] / 2).max()
            if len(wide):
                wq = wide[np.abs(wide[:, 0] - x) <= 12.0]
                if len(wq):
                    lo = min(lo, (wq[:, 1] - wq[:, 2] / 2).min()); hi = max(hi, (wq[:, 1] + wq[:, 2] / 2).max())
            mid = (lo + hi) / 2.0
            c = c0 + ua * x + va * mid
            path += [r1(c[0]), r1(c[1]), round(float(q[:, 2].max()), 2)]
            lows.append(round(float(q[:, 2].min()), 2)); halves.append((hi - lo) / 2.0)
        n = len(path) // 3
        if n < 4: continue
        P2 = np.array(path).reshape(-1, 3)
        cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P2[:, :2], axis=0).T))])
        # where along the path (from its first point) the structure's spans begin and end
        first_t = (P2[0, :2] - c0) @ ua
        d = start - first_t
        marks = []
        for L, what in spans:
            marks.append([r1(d), r1(d + L), what]); d += L
        half = float(np.median(halves)) if halves else 10.0
        lm = {"kind": "pdx_bridge", "n": B["n"], "style": B["style"], "p": [], "c": [r1(np.mean(P2[:, 0])), r1(np.mean(P2[:, 1]))], "drop": False,
              "path": path, "low": lows, "half": round(half, 1), "water": round(rec["level"], 2), "spans": marks,
              "col": [round(v, 3) for v in B["col"]], "w": [r1(rec["water"][0] - first_t), r1(rec["water"][1] - first_t)]}
        for key in ("tower", "rise", "through", "gap", "trim", "houses", "approach", "rail_deck", "decks", "hump"):
            if key in B and B[key] is not None:
                lm[key] = B[key]
        if B["style"] == "twin_lift":
            # Two bridges side by side, a carriageway each: their middles across.
            sds = pts[:, 1]
            lm["twins"] = [r1(np.median(sds[sds < np.median(sds)])), r1(np.median(sds[sds >= np.median(sds)]))]
            lm["twin_half"] = 7.5
        # No piers of the scene's own under the structure: it stands on its own.
        a = c0 + ua * (start - 5.0); e = c0 + ua * (start + total + 5.0)
        lm["nopiers"] = [[r1(a[0]), r1(a[1]), r1(e[0]), r1(e[1]), r1(half + 14.0)]]
        landmarks.append(lm)
        print("  %-20s deck %4.1f-%4.1f m (river at %.1f), %d m of path, half %.1f" % (B["n"], P2[:, 2].min(), P2[:, 2].max(), rec["level"], cum[-1], half))
