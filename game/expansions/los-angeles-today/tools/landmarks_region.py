"""The landmarks of the Los Angeles region, for build_region.py. Each is found on the map (by name, or where it
is), and what the map doesn't give is recorded for the scene to build (la_landmarks.gd draws them).

build(ctx) returns {"landmarks": [...], "drop": [polygons whose own buildings aren't drawn], "recolour": {name: rgb},
"styles": [areas whose buildings take a look of their own], "skip": {names not drawn}, "height_fix", "colour_fix"}.
"""
import math
import numpy as np


def build(ctx):
    G, ground, inside, area, num = ctx["G"], ctx["ground"], ctx["inside"], ctx["area"], ctx["num"]
    BXY, BOFF, BC, BNAME, BPART = ctx["BXY"], ctx["BOFF"], ctx["BC"], ctx["BNAME"], ctx["BPART"]
    BX0, BX1, BZ0, BZ1 = ctx["BX0"], ctx["BX1"], ctx["BZ0"], ctx["BZ1"]
    AREAS, POINTS, roads = ctx["AREAS"], ctx["POINTS"], ctx["roads"]
    X0, Z0, CELL, GX, GZ = ctx["X0"], ctx["Z0"], ctx["CELL"], ctx["GX"], ctx["GZ"]
    LON0, LAT0, KX, KZ = ctx["LON0"], ctx["LAT0"], ctx["KX"], ctx["KZ"]
    def xz(lon, lat): return np.array([(lon - LON0) * KX, -(lat - LAT0) * KZ])
    name_ix = {}
    for i, n in enumerate(BNAME):
        if n: name_ix.setdefault(n, []).append(i)
    def bpoly(i): return BXY[BOFF[i]:BOFF[i + 1]].astype(np.float64)
    def find(name, part=None):
        for i in name_ix.get(name, []):
            if part is None or bool(BPART[i]) == part:
                return {"p": bpoly(i).tolist(), "i": i}
        for a in AREAS:
            if a.get("n") == name and len(a["p"]) >= 3 and not a.get("line"):
                return {"p": a["p"]}
        return None
    def point(name):
        for q in POINTS:
            if q.get("n") == name: return np.array(q["p"], np.float64)
        return None
    def building_at(pt, outline_only=True):
        pt = np.asarray(pt, np.float64)
        cand = np.nonzero((BX0 - 3 <= pt[0]) & (pt[0] <= BX1 + 3) & (BZ0 - 3 <= pt[1]) & (pt[1] <= BZ1 + 3))[0]
        best = None
        for i in cand:
            if outline_only and BPART[i]: continue
            p = bpoly(i)
            if inside(pt, p):
                if best is None or area(p) > area(bpoly(best)): best = int(i)
        return {"p": bpoly(best).tolist(), "i": best} if best is not None else None
    def nearest_building(pt, reach=60.0):
        pt = np.asarray(pt, np.float64)
        cand = np.nonzero((BX0 - reach <= pt[0]) & (pt[0] <= BX1 + reach) & (BZ0 - reach <= pt[1]) & (pt[1] <= BZ1 + reach) & (BPART == 0))[0]
        if not len(cand): return None
        d = np.hypot(BC[cand, 0] - pt[0], BC[cand, 1] - pt[1])
        i = int(cand[int(np.argmin(d))])
        return {"p": bpoly(i).tolist(), "i": i}
    def parts_near(pt, reach):
        pt = np.asarray(pt, np.float64)
        return [int(i) for i in np.nonzero((np.abs(BC[:, 0] - pt[0]) < reach) & (np.abs(BC[:, 1] - pt[1]) < reach))[0]]
    # Streets for theatres to face.
    sa, sb, sw = [], [], []
    for r in roads:
        if r["k"] in ("primary", "secondary", "tertiary"):
            q = r["p"]
            sa.append(q[:-1]); sb.append(q[1:]); sw.append(np.full(len(q) - 1, r["w"]))
    sa = np.concatenate(sa).astype(np.float64); sb = np.concatenate(sb).astype(np.float64); sw = np.concatenate(sw)
    def nearest_street(pt):
        pt = np.asarray(pt, np.float64)
        near = np.nonzero((np.abs(sa[:, 0] - pt[0]) < 300) & (np.abs(sa[:, 1] - pt[1]) < 300))[0]
        if not len(near): near = np.arange(len(sa))
        a, b = sa[near], sb[near]; ab = b - a
        t = np.clip(((pt - a) * ab).sum(1) / np.maximum((ab * ab).sum(1), 1e-6), 0, 1)
        q = a + ab * t[:, None]; d = np.hypot(*(q - pt).T); i = int(np.argmin(d))
        return q[i], d[i], sw[near][i]
    def facade(p, toward):
        pts = np.array(p, np.float64); best = None
        for i in range(len(pts)):
            a_, e_ = pts[i], pts[(i + 1) % len(pts)]; ab = e_ - a_
            t = np.clip(((toward - a_) @ ab) / max(ab @ ab, 1e-6), 0.15, 0.85); q = a_ + ab * t
            d = np.hypot(*(q - toward))
            if best is None or d < best[0]: best = (d, q, ab / max(np.hypot(*ab), 1e-6))
        _, q, along = best
        n = np.array([-along[1], along[0]])
        if (toward - q) @ n < 0: n = -n
        return q, n
    def gy(pt): return float(ground(np.array([pt[0]]), np.array([pt[1]]), G)[0])
    def r1(v): return round(float(v), 1)

    landmarks = []
    def add(kind, name, b, drop, **extra):
        if b is None:
            print("  no landmark:", name); return None
        pts = [list(map(float, q)) for q in b["p"]] if b.get("p") is not None else []
        if pts:
            pa = np.array(pts); c = pa.mean(axis=0)
        else:
            c = np.array(b["c"], np.float64)
        lm = {"kind": kind, "n": name, "p": [r1(v) for q in pts for v in q], "c": [r1(c[0]), r1(c[1])], "drop": drop}
        lm.update(extra)
        landmarks.append(lm)
        return lm
    def at(pt): return {"p": None, "c": [float(pt[0]), float(pt[1])]}

    # ---- from the first map (Hollywood to Downtown)
    add("observatory", "Griffith Observatory", find("Griffith Observatory"), True, h=35.9)
    add("capitol", "Capitol Records Building", find("Capitol Records Building"), True, h=46.8)
    add("bonaventure", "Westin Bonaventure", find("Westin Bonaventure"), True, h=112.0)
    add("disney", "Walt Disney Concert Hall", find("Walt Disney Concert Hall"), True, h=36.7)
    add("union", "Union Station", find("Union Station"), True, h=14.0, tower=38.0)
    add("wiltern", "The Wiltern", find("Wiltern Theatre and Pellissier Building"), True, h=57.3)
    add("library", "Central Library", find("Los Angeles Public Library"), True, h=20.0)
    add("arena", "Crypto.com Arena", find("Crypto.com Arena"), True, h=39.1, roof=46.0)
    add("chinese", "TCL Chinese Theatre", find("TCL Chinese Theatre"), False)
    # The Wilshire Grand: the map has the block's outline and a few parts of the tower without heights; drawn here
    # whole instead. The tower is the slab along Wilshire at the Figueroa end of the block (where the map's spire
    # point is); its glass sail rises 30 m from the 73rd floor toward that end, and the spire runs up the sail's
    # high edge to 335.3 m.
    wg = find("Wilshire Grand Building", False)
    if wg is not None:
        poly = np.array(wg["p"]); cw = poly.mean(axis=0)
        tower_pts = []; spire_at = None
        for i in parts_near(cw, 130):
            if not BPART[i] or not inside(BC[i], poly): continue
            p_ = bpoly(i); a_ = area(p_)
            if float(ctx["B_h"][i]) > 300: spire_at = BC[i]
            if a_ < 2500: tower_pts.extend(p_.tolist())
        from scipy.spatial import ConvexHull
        tp = np.array(tower_pts); hull = tp[ConvexHull(tp).vertices]
        add("wilshire_grand", "Wilshire Grand Center", wg, True, tower=[r1(v) for q in hull for v in q],
            spire=[r1(spire_at[0]), r1(spire_at[1])] if spire_at is not None else None, roof=253.0, sail=283.0, h=335.3)
    add("belltower", "Pershing Square bell tower", find("Pershing Square Bell Tower"), True, h=39.2)
    bowl = find("Hollywood Bowl")
    shell = None
    if bowl is not None:
        c = np.array(bowl["p"]).mean(axis=0)
        for i in parts_near(c, 150):
            if BPART[i] and ctx["BATTR"]["rs"][i] == "round": shell = BC[i]; break
    add("bowl", "Hollywood Bowl", bowl, False, stage=[r1(shell[0]), r1(shell[1])] if shell is not None else None)
    greek = find("Greek Theatre")
    gst = None
    if greek is not None:
        c = np.array(greek["p"]).mean(axis=0)
        for i in parts_near(c, 80):
            if BPART[i] and ctx["BATTR"]["rs"][i] == "gabled": gst = BC[i]; break
    add("greek", "Greek Theatre", greek, True, stage=[r1(gst[0]), r1(gst[1])] if gst is not None else None)
    sign = point("Hollywood Sign")
    if sign is not None: add("sign", "Hollywood Sign", at(sign), False)
    dodger = find("Dodger Stadium")
    if dodger is not None:
        cf = np.array([math.sin(math.radians(25)), -math.cos(math.radians(25))])
        pa = np.array(dodger["p"]); back = (pa @ -cf).max(); centre = pa.mean(axis=0)
        home = centre + (-cf) * (back - centre @ -cf - 70.0)
        second = home + cf * 38.8
        field_y = gy(second)
        fence = [home - cf * 20.0]
        for k in range(-45, 46, 3):
            ang = math.radians(k); r = 100.6 + (120.4 - 100.6) * (1 - abs(k) / 45.0) ** 1.4
            d = np.array([cf[0] * math.cos(ang) - cf[1] * math.sin(ang), cf[0] * math.sin(ang) + cf[1] * math.cos(ang)])
            fence.append(home + d * r)
        fence = np.array(fence)
        for zz in np.arange(fence[:, 1].min() - 8, fence[:, 1].max() + 8, CELL):
            for xx in np.arange(fence[:, 0].min() - 8, fence[:, 0].max() + 8, CELL):
                if inside((xx, zz), fence):
                    G[int(round((zz - Z0) / CELL)), int(round((xx - X0) / CELL))] = field_y
        add("ballpark", "Dodger Stadium", dodger, False, home=[r1(home[0]), r1(home[1])], cf=[round(float(cf[0]), 4), round(float(cf[1]), 4)], y=round(field_y, 2))
    add("cinerama", "Cinerama Dome", find("Pacific Theatres Cinerama Dome"), True, h=21.0)

    THEATRES = [("Million Dollar", "Grauman's Million Dollar Theatre", (3349, 4027)), ("Los Angeles", "Los Angeles Theatre", None),
        ("Palace", "Downtown Palace Theatre", None), ("State", "State Theatre", (2878, 4678)), ("Globe", "Globe Theatre", (2846, 4805)),
        ("Tower", "Tower Theatre", None), ("Rialto", "Quinn's Rialto Nickelodeon", (2786, 4893)), ("Orpheum", "Orpheum Theatre", (2730, 4952)),
        ("United Artists", "United Artists Theater Building", None), ("Arcade", "Arcade Theatre", None), ("Cameo", "Cameo Theatre", None),
        ("Roxie", "Roxie Theatre", None), ("Olympic", "Olympic Theatre", None),
        ("Pantages", "Pantages Theater", None), ("El Capitan", "El Capitan Theatre", None), ("Egyptian", "Egyptian Theater", None),
        ("Palladium", "Hollywood Palladium", None), ("Henry Fonda", "Henry Fonda Theater", None), ("Montalban", "Ricardo Montalban Theatre", None),
        ("Fox", "Fox Theatre", None), ("Vista", "The Vista Theatre", None), ("Wiltern", "Wiltern Theatre and Pellissier Building", None),
        ("El Rey", "El Rey Theatre", None), ("Westlake", "Westlake Theater", None), ("Ivar", "Ivar Theatre", None),
        # West Hollywood: the Sunset Strip's and Santa Monica Boulevard's venues.
        ("Whisky a Go Go", "Whisky a Go Go", None), ("The Roxy", "The Roxy Theatre", None), ("Troubadour", "Troubadour", None),
        ("The Comedy Store", "The Comedy Store", None), ("Viper Room", None, "The Viper Room"), ("The Kia Forum", None, None)]
    for short, name, node in THEATRES:
        if name is None and node is None: continue
        if isinstance(node, str):
            pt = point(node); b = (building_at(pt) or nearest_building(pt, 25)) if pt is not None else None
            c = pt
        elif node:
            b = building_at(np.array(node, float)); c = np.array(node, float)
        else:
            b = find(name, False) or find(name); c = np.array(b["p"]).mean(axis=0) if b else None
        if b is None or c is None:
            print("  no theatre:", name or node); continue
        road_pt, dist, rw = nearest_street(c)
        q, n = facade(b["p"], road_pt)
        i = b.get("i")
        h = 15.0
        if i is not None:
            hh = float(ctx["B_h"][i]) if "B_h" in ctx else float("nan")
            h = hh if hh > 0 else 15.0
        landmarks.append({"kind": "marquee", "n": name or node, "short": short, "p": [], "c": [r1(q[0]), r1(q[1])], "drop": False,
                          "out": [round(float(n[0]), 3), round(float(n[1]), 3)], "h": round(min(h, 40.0), 1), "base": round(gy(q), 2)})
    tommys = np.array([778.0, 1985.0])
    tb = building_at(tommys)
    road_pt, _, _ = nearest_street(tommys)
    landmarks.append({"kind": "stand", "n": "Original Tommy's", "p": [r1(v) for q in tb["p"] for v in q] if tb else [], "c": [778.0, 1985.0],
                      "drop": tb is not None, "street": [r1(road_pt[0]), r1(road_pt[1])]})
    plaza = np.array([1720.0, 4740.0]); screens = []
    for nm in ("Peacock Theater", "L.A. Live", "Regal L.A. Live", "Ritz-Carlton/Marriott Marquis Los Angeles"):
        b = find(nm)
        if b is None: continue
        q, n = facade(b["p"], plaza)
        screens.append([r1(q[0]), r1(q[1]), round(float(n[0]), 3), round(float(n[1]), 3)])
    landmarks.append({"kind": "lalive", "n": "L.A. Live", "p": [], "c": [1720.0, 4740.0], "drop": False, "screens": screens})
    ec = find("Eastern Columbia Building")
    if ec: landmarks.append({"kind": "clock", "n": "Eastern Columbia Building", "p": [], "c": [r1(v) for v in np.array(ec["p"]).mean(axis=0)], "drop": False, "h": 57.8})

    # ---- bridges: the deck is the map's roads; the structure is built here along it.
    def bridge_line(outline_name, peak=None, grade=0.05, span=None, lateral=40.0):
        b = find(outline_name)
        if b is None: return None, None
        poly = np.array(b["p"])
        if peak is not None:
            # The survey's ground has no bridge in it: the deck is laid at its real height, level over the main span
            # and falling away at `grade` toward both ends, on every bridge way along the bridge's line (the approaches
            # are viaducts too). Where the approaches meet the roads on the ground is evened out afterwards (heights.py).
            c0, ua, va = main_axis(roads, poly, span, lateral)
            for r in roads:
                if not r["b"] or r["k"] in ("footway", "path", "steps", "track"): continue
                p = r["p"].astype(np.float64)
                t = (p - c0) @ ua; sd = (p - c0) @ va
                near = (np.abs(sd) < lateral) & (np.abs(t) < 2200)
                if not near.any(): continue
                hump = peak - grade * np.maximum(0.0, np.abs(t) - span / 2.0)
                r["y"] = np.where(near, np.maximum(r["y"], hump), r["y"]).astype(np.float32)
        return b, deck_line(roads, poly, lateral, span)
    for kind, name, outline, peak, grade, span, lateral, extra in (
            ("arches", "Sixth Street Viaduct", "6th Street Viaduct", None, 0.05, None, 16.0, {"pairs": 10}),
            ("suspension", "Vincent Thomas Bridge", "Vincent Thomas Bridge", 59.0, 0.05, 457.0, 24.0, {"span": 457.0, "tower": 111.0}),  # 56 m (185 ft) clear
            ("cablestay", "Long Beach International Gateway", "Long Beach International Gateway", 66.0, 0.055, 305.0, 150.0, {"span": 305.0, "tower": 157.0})):  # 62 m (205 ft) clear
        b, line = bridge_line(outline, peak, grade, span, lateral)
        if line is None:
            print("  no bridge deck:", name); continue
        lm = add(kind, name, b, kind == "suspension", lateral=lateral, **line, **extra)
        if kind == "arches":
            lm["path"] = deck_path(roads, np.array(b["p"], np.float64))
            lm["rises"] = arch_rises(lm, roads, AREAS, inside)

    # ---- the harbour and the coast
    qm = find("The Queen Mary"); add("liner", "The Queen Mary", qm, True)
    io = find("Battleship USS Iowa"); add("battleship", "Battleship USS Iowa", io, True)
    bell = xz(-118.29282, 33.70962)  # Korean Bell of Friendship, Angels Gate Park
    add("bell", "Korean Bell of Friendship", at(bell), False)
    sc = point("Sunken City")
    if sc is not None: add("sunken", "Sunken City", at(sc), False)
    add("lighthouse_victorian", "Point Fermin Lighthouse", find("Point Fermin Lighthouse"), True, h=20.0)
    add("lighthouse", "Point Vicente Lighthouse", find("Point Vicente Lighthouse"), True, h=20.0)
    angels = xz(-118.2513, 33.7084)  # Angels Gate Lighthouse, at the end of the San Pedro breakwater
    add("lighthouse_breakwater", "Angels Gate Lighthouse", at(angels), False, h=22.0)
    cranes = []
    for q in POINTS:
        if q["k"] == "crane":
            p = np.array(q["p"], np.float64)
            # Facing the water: toward the nearest sea within 80 m.
            best = None
            for ang in np.linspace(0, 2 * math.pi, 24, endpoint=False):
                for d in (20, 40, 60, 80):
                    t = p + np.array([math.cos(ang), math.sin(ang)]) * d
                    i, j = int((t[0] - X0) / CELL), int((t[1] - Z0) / CELL)
                    if 0 <= i < GX and 0 <= j < GZ and ctx["SEA"][j, i]:
                        if best is None or d < best[0]: best = (d, ang)
                        break
            ang = best[1] if best else 0.0
            cranes.append([r1(p[0]), r1(p[1]), round(ang, 3), round(gy(p), 2)])
    landmarks.append({"kind": "cranes", "n": "the port's cranes", "p": [], "c": [0.0, 0.0], "drop": False, "cranes": cranes})
    aq = xz(-118.1965, 33.7620)
    aqb = building_at(aq) or nearest_building(aq, 80)
    add("aquarium", "Aquarium of the Pacific", aqb, False)
    # Santa Monica: the pier (the map's deck), the wheel and the coaster on it, the Promenade.
    add("wheel", "Pacific Wheel", at(xz(-118.49675, 34.00895)), False, h=26.0, deck=7.5)
    add("coaster", "West Coaster", find("West Coaster"), True, deck=7.5)
    add("promenade", "Third Street Promenade", find("Third Street Promenade"), False)
    add("venice_sign", "Venice sign", at(xz(-118.47053, 33.99075)), False)
    # LAX
    add("theme", "Theme Building", find("Theme Building"), True, h=41.0)
    add("control_tower", "LAX control tower", at(xz(-118.40812, 33.94250)), False, h=84.0)
    add("pylons", "LAX gateway pylons", at(xz(-118.39674, 33.94565)), False)
    # ---- campuses
    add("statue", "Tommy Trojan", at(point("Tommy Trojan")) if point("Tommy Trojan") is not None else None, False)
    add("coliseum", "Los Angeles Memorial Coliseum", find("Los Angeles Memorial Coliseum"), False)
    rh, pl = find("Royce Hall"), find("Powell Library")
    if rh and pl:
        rc, pc = np.array(rh["p"]).mean(axis=0), np.array(pl["p"]).mean(axis=0)
        add("royce", "Royce Hall", rh, True, face=[r1(pc[0]), r1(pc[1])])
        add("powell", "Powell Library", pl, True, face=[r1(rc[0]), r1(rc[1])])
    add("chapel", "Sacred Heart Chapel", find("Sacred Heart Chapel"), True, h=37.8)
    # ---- stadiums and arenas in Inglewood
    sofi = find("SoFi Stadium")
    if sofi is not None:
        c = np.array(sofi["p"]).mean(axis=0)
        hull = []
        for i in parts_near(c, 260):
            if BPART[i]: hull.extend(bpoly(i).tolist())
        if hull:
            from scipy.spatial import ConvexHull
            hp = np.array(hull); hv = hp[ConvexHull(hp).vertices]
            add("sofi", "SoFi Stadium", {"p": hv.tolist()}, True, field=[r1(c[0]), r1(c[1])])
    add("forum", "The Kia Forum", find("Kia Forum"), True, h=19.3)
    add("intuit", "Intuit Dome", find("Intuit Dome"), True)
    # ---- the Westside and Mid-City
    add("beverly_center", "Beverly Center", find("Beverly Center"), True, h=46.6)
    add("grove", "The Grove", find("The Grove"), False)
    fm = find("Farmers Market")
    add("clock_tower", "Original Farmers Market", fm, False)
    add("marmont", "Chateau Marmont", find("Chateau Marmont"), False)
    add("pdc", "Pacific Design Center", find("Pacific Design Center"), False)
    add("sphere", "Academy Museum", find("Sphere Building"), True)
    add("petersen", "Petersen Automotive Museum", find("Petersen Automotive Museum"), False)
    add("tarpits", "La Brea Tar Pits", at(point("La Brea Tar Pits")) if point("La Brea Tar Pits") is not None else None, False)
    add("billboards", "Sunset Strip billboards", at(xz(-118.3786, 34.0918)), False)
    rd = xz(-118.37045, 33.96165)  # the original, at Manchester and La Cienega in Inglewood (1953)
    add("donut", "Randy's Donuts", building_at(rd) or nearest_building(rd, 40) or at(rd), False)
    # ---- Palos Verdes
    cren = None
    for r in roads:
        if r["n"] in ("Crenshaw Boulevard",) and r["p"][:, 1].max() > 33000:
            k = int(np.argmax(r["p"][:, 1]))
            if cren is None or r["p"][k, 1] > cren[1]: cren = r["p"][k].astype(np.float64)
    if cren is not None: add("road_end", "Crenshaw Boulevard ends", at(cren), False, text="END\nCrenshaw Blvd\nTrail continues into the Portuguese Bend Reserve")
    add("landslide", "Portuguese Bend landslide", {"p": ctx["SLIDE"]}, False)
    # Palos Verdes Drive's segments, North, East, South and West (and the plain one), each named on its longest stretch;
    # and Gaffey Street's bridge over the old alignments, where it crosses to the end of the Harbor Freeway.
    best = {}
    for r in roads:
        if r["n"].startswith("Palos Verdes Drive") and r["k"] not in ("footway", "path"):
            L = float(np.hypot(*np.diff(r["p"].astype(np.float64), axis=0).T).sum())
            if L > best.get(r["n"], (0, None))[0]: best[r["n"]] = (L, r["p"][len(r["p"]) // 2])
    for nm, (L, q) in best.items():
        add("label", nm, at(q), False, text=nm, up=14.0)
    for r in roads:
        if r["b"] and "Gaffey" in r["n"] and r["p"][:, 1].min() > 30000:
            q = r["p"][len(r["p"]) // 2]
            add("label", "Gaffey Street overpass", at(q), False, text="Gaffey Street overpass", up=22.0)
            break

    boats = []
    SEA = ctx["SEA"]
    def wet(q):
        i, j = int((q[0] - X0) / CELL), int((q[1] - Z0) / CELL)
        return 0 <= i < GX and 0 <= j < GZ and bool(SEA[j, i])
    for a_ in AREAS:
        if a_["k"] != "pier" or not a_.get("line") or len(a_["p"]) < 2: continue
        p = np.array(a_["p"], np.float64)
        L = float(np.hypot(*np.diff(p, axis=0).T).sum())
        if L > 700 or not wet(p.mean(axis=0)): continue
        for s_ in range(len(p) - 1):
            a0, b0 = p[s_], p[s_ + 1]; d = b0 - a0; seg = math.hypot(*d)
            if seg < 1: continue
            d /= seg; nn = np.array([-d[1], d[0]])
            t = 4.0
            while t < seg - 3:
                for sgn in (-1, 1):
                    q = a0 + d * t + nn * sgn * 6.2
                    h = (int(q[0] * 13) ^ int(q[1] * 7)) & 0xffff
                    if wet(q) and h % 10 < 8:
                        boats.append([r1(q[0]), r1(q[1]), round(math.atan2(nn[0] * sgn, nn[1] * sgn), 2), 7 + h % 9, h % 3])
                t += 6.5
    landmarks.append({"kind": "boats", "n": "boats in the marinas", "p": [], "c": [0.0, 0.0], "drop": False, "boats": boats})
    print("  boats", len(boats))
    drop = [np.array(lm["p"]).reshape(-1, 2).tolist() for lm in landmarks if lm["drop"] and lm["p"]]
    for lm in landmarks:
        if lm["kind"] == "bowl" and lm.get("stage"):
            sx, sz = lm["stage"]
            drop.append([[sx + 32 * math.cos(t), sz + 32 * math.sin(t)] for t in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
    for lm in landmarks:
        b = lm.get("p")
        if b:
            pa = np.array(b).reshape(-1, 2)
            lm["base"] = round(float(ground(pa[:, 0], pa[:, 1], G).min()), 2)
        else:
            lm["base"] = round(gy(lm["c"]), 2)
        if "deck" in lm: lm["base"] = lm["deck"]

    recolour = {"Bradbury Building": (0.6, 0.33, 0.25), "Eastern Columbia Building": (0.24, 0.6, 0.56), "Pantages Theater": (0.86, 0.8, 0.66),
                "Los Angeles Theatre": (0.85, 0.8, 0.68), "United Artists Theater Building": (0.82, 0.76, 0.66), "Hollywood Palladium": (0.9, 0.88, 0.82),
                "Beverly Center": (0.42, 0.46, 0.5), "Pacific Design Center": (0.22, 0.4, 0.72), "MOCA Pacific Design Center": (0.9, 0.9, 0.88),
                "Petersen Automotive Museum": (0.74, 0.12, 0.12), "Saban Building": (0.88, 0.72, 0.36), "Whisky a Go Go": (0.15, 0.15, 0.16),
                "The Roxy Theatre": (0.12, 0.12, 0.14), "Chateau Marmont": (0.93, 0.92, 0.88), "Troubadour": (0.15, 0.14, 0.13),
                "The Comedy Store": (0.12, 0.12, 0.13), "Royce Hall": (0.72, 0.42, 0.3), "Powell Library": (0.72, 0.42, 0.3),
                "Bovard Administration Building": (0.66, 0.36, 0.27), "Natural History Museum of Los Angeles County": (0.78, 0.6, 0.44),
                "Long Beach Convention Center": (0.82, 0.8, 0.76), "Kia Forum": (0.9, 0.88, 0.84), "Cabrillo Marine Aquarium": (0.92, 0.92, 0.9)}
    # Areas whose buildings share a look: brick campuses, stucco and tile on Palos Verdes, travertine at the Getty.
    def area_poly(name):
        for a in AREAS:
            if a.get("n") == name and len(a["p"]) >= 3 and not a.get("line"): return np.array(a["p"], np.float64)
        return None
    def circle(c, r): return np.array([[c[0] + r * math.cos(t), c[1] + r * math.sin(t)] for t in np.linspace(0, 2 * math.pi, 24, endpoint=False)])
    BRICK = [(0.62, 0.33, 0.25), (0.66, 0.38, 0.28), (0.58, 0.3, 0.24), (0.7, 0.44, 0.33)]
    STUCCO = [(0.95, 0.93, 0.88), (0.9, 0.86, 0.76), (0.92, 0.88, 0.8), (0.86, 0.8, 0.7)]
    TILE = (0.66, 0.34, 0.24)
    styles = []
    def style(poly, **kw):
        if poly is None: return
        poly = np.asarray(poly, np.float64)
        styles.append(dict(poly=poly, box=(poly[:, 0].min(), poly[:, 1].min(), poly[:, 0].max(), poly[:, 1].max()), **kw))
    style(area_poly("University of Southern California"), wall=BRICK, roof=TILE, pitch=True, pitch_max=6000)
    style(area_poly("University of California, Los Angeles"), wall=BRICK, roof=TILE, pitch=True, pitch_max=4000)
    style(area_poly("Loyola Marymount University"), wall=STUCCO, roof=TILE, pitch=True, pitch_max=5000)
    style(circle(xz(-118.3945, 33.7345), 420), wall=[(0.9, 0.84, 0.72), (0.86, 0.78, 0.64)], roof=TILE, pitch=True, pitch_max=6000)  # Terranea
    gt = area_poly("The Getty Center")
    if gt is None: gt = circle(xz(-118.4741, 34.0780), 330)
    style(gt, wall=[(0.92, 0.9, 0.84), (0.96, 0.95, 0.92)], roof=(0.9, 0.89, 0.86), towers=True)
    PV = [xz(lon, lat) for lon, lat in [(-118.432, 33.792), (-118.37, 33.806), (-118.335, 33.80), (-118.312, 33.778), (-118.303, 33.745),
                                         (-118.33, 33.722), (-118.40, 33.724), (-118.432, 33.752)]]
    style(np.array(PV), wall=STUCCO, roof=TILE, pitch=True, pitch_max=2500)

    def height_fix(i, nm, c, h, part):
        return h
    def colour_fix(i, nm, c, h, col):
        if BPART[i] and math.dist(c, (2819, 4029)) < 60 and not ctx["BATTR"]["c"][i]:
            return (0.55, 0.66, 0.72) if h >= 309 else (0.8, 0.76, 0.7)
        return col
    return {"landmarks": landmarks, "drop": drop, "recolour": recolour, "styles": styles, "skip": {"Greek Theatre"},
            "height_fix": height_fix, "colour_fix": colour_fix}


def corridor(poly, roads=None):
    """A bridge's line: its middle, the direction along it, and across it. From the bridge ways inside its outline where
    there are enough of them (an outline can take in its ramps and run off to one side), else from the outline."""
    poly = np.asarray(poly, np.float64).reshape(-1, 2)
    pts = []
    if roads is not None:
        x0, z0 = poly.min(axis=0); x1, z1 = poly.max(axis=0)
        for r in roads:
            if not r["b"] or r["k"] in ("footway", "path", "steps", "track", "service"): continue
            p = r["p"].astype(np.float64)
            if p[:, 0].max() < x0 or p[:, 0].min() > x1 or p[:, 1].max() < z0 or p[:, 1].min() > z1: continue
            for q in p:
                if x0 <= q[0] <= x1 and z0 <= q[1] <= z1 and _inside(q, poly): pts.append(q)
    src = np.array(pts) if len(pts) >= 10 else poly
    c0 = src.mean(axis=0)
    _, _, vt = np.linalg.svd(src - c0)
    ua = vt[0]
    return c0, ua, np.array([-ua[1], ua[0]])


def _inside(pt, poly):
    x, z = pt; c = False; n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1: c = not c
    return c


def main_axis(roads, poly, span, lateral):
    """A main span's middle and line: the bridge ways' points within half a span of the corridor's middle (and within
    `lateral` of its line), their own middle and direction. Falls back to the corridor."""
    c0, ua, va = corridor(poly, roads)
    pts = []
    for r in roads:
        if not r["b"] or r["k"] in ("footway", "path", "steps", "track", "service"): continue
        p = r["p"].astype(np.float64)
        if p[:, 0].max() < c0[0] - span or p[:, 0].min() > c0[0] + span or p[:, 1].max() < c0[1] - span or p[:, 1].min() > c0[1] + span: continue
        t = (p - c0) @ ua; sd = (p - c0) @ va
        pts.extend(p[(np.abs(t) < span / 2.0) & (np.abs(sd) < lateral)])
    if len(pts) < 6: return c0, ua, va
    pts = np.array(pts)
    c1 = pts.mean(axis=0)
    _, _, vt = np.linalg.svd(pts - c1)
    u1 = vt[0] if vt[0] @ ua >= 0 else -vt[0]
    return c1, u1, np.array([-u1[1], u1[0]])


def deck_line(roads, poly, lateral, span=None):
    """The deck along a bridge, from the bridge ways near its line: its two ends, its height every 10 m (the main deck,
    the highest way there, so a ramp alongside doesn't drag it down) and its width. For a bridge with a main span (the
    harbour bridges), the line is the main span's own: through the middle of its carriageways and along them, with the
    span's middle halfway between the two ends (where the towers are measured from), and "half" its deck's half-width.
    Their approaches bend away, so a line through the whole bridge would miss the span by tens of metres."""
    c0, ua, va = corridor(poly, roads)
    pts = []
    for r in roads:
        if not r["b"] or r["k"] in ("footway", "path", "steps", "track"): continue
        p = r["p"].astype(np.float64)
        if p[:, 0].max() < c0[0] - 2500 or p[:, 0].min() > c0[0] + 2500 or p[:, 1].max() < c0[1] - 2500 or p[:, 1].min() > c0[1] + 2500: continue
        t = (p - c0) @ ua; sd = (p - c0) @ va
        poly2 = np.asarray(poly, np.float64).reshape(-1, 2)
        pt = (poly2 - c0) @ ua
        ok = (np.abs(sd) < lateral) & (t >= pt.min() - 5) & (t <= pt.max() + 5)
        for k in np.nonzero(ok)[0]:
            pts.append((p[k, 0], p[k, 1], float(r["y"][k]), float(r["w"])))
    if len(pts) < 2: return None
    pts = np.array(pts)
    xy = pts[:, :2]
    half = None
    if span is not None:
        c0, ua, va = main_axis(roads, poly, span, lateral)
        sd_all = (xy - c0) @ va; t_all = (xy - c0) @ ua
        main = (np.abs(t_all) < span / 2.0) & (np.abs(sd_all) < lateral)
        if main.any():
            half = float(np.ptp(sd_all[main])) / 2.0 + float(pts[main, 3].max()) / 2.0 + 0.5
        keep = np.abs(sd_all) < max(lateral, (half or 0.0) + 6.0)
        pts = pts[keep]; xy = pts[:, :2]
    t = (xy - c0) @ ua; sd = (xy - c0) @ va
    if span is not None:
        reach = float(max(-t.min(), t.max()))
        t0, t1 = -reach, reach  # the main span's middle halfway along
        mid = 0.0
    else:
        t0, t1 = float(t.min()), float(t.max())
        mid = float(np.median(sd))
    bins = np.arange(t0, t1 + 10.0, 10.0)
    prof = []
    for x in bins:
        m = np.abs(t - x) <= 6.0
        if m.any(): prof.append([round(float(x - t0), 1), round(float(pts[m, 2].max()), 2)])
    a = c0 + ua * t0 + va * mid; e = c0 + ua * t1 + va * mid
    width = float(np.ptp(sd)) + 8.0
    r1 = lambda v: round(float(v), 1)
    out = {"from": [r1(a[0]), r1(a[1])], "to": [r1(e[0]), r1(e[1])], "prof": prof, "width": round(width, 1)}
    if half is not None: out["half"] = round(half, 1)
    return out


def arch_rises(lm, roads, AREAS, inside):
    """The Sixth Street Viaduct's arches, pair by pair along its path: 18.3 m (60 ft) for the two pairs nearest the Los
    Angeles River, 12.2 m (40 ft) for the pair by the 101 at Boyle Heights, 9.1 m (30 ft) for the rest (City of Los
    Angeles, HNTB). The pairs are spread as la_landmarks.gd spreads them: over the middle 76% of the path."""
    raw = lm.get("path", [])
    if len(raw) < 12: return []
    P = np.array(raw, np.float64).reshape(-1, 3)[:, :2]
    cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))]); L = float(cum[-1])
    def at(d): return np.array([np.interp(d, cum, P[:, 0]), np.interp(d, cum, P[:, 1])])
    n = int(lm.get("pairs", 10)); start = L * 0.12; span = L * 0.76 / n
    centres = [start + (k + 0.5) * span for k in range(n)]
    river = None
    for ar in AREAS:
        if ar.get("n") == "Los Angeles River" and ar["k"] == "water" and len(ar["p"]) >= 3:
            poly = np.array(ar["p"], np.float64)
            wet = [d for d in np.arange(0.0, L, 5.0) if inside(at(d), poly)]
            if wet: river = float(np.mean(wet))
    # The 101 is past the map's end of the viaduct, at Boyle Heights: the east end.
    fwy = centres[-1] if P[-1, 0] > P[0, 0] else centres[0]
    rises = [9.1] * n
    if river is not None:
        for k in sorted(range(n), key=lambda k: abs(centres[k] - river))[:2]: rises[k] = 18.3
    k = min(range(n), key=lambda k: abs(centres[k] - fwy))
    if rises[k] < 18.0: rises[k] = 12.2
    print("  viaduct:", round(L), "m; the river at", None if river is None else round(river), "m;", rises)
    return rises


def deck_path(roads, poly):
    """A bridge that is one way down its middle (the Sixth Street Viaduct), followed as it bends: its centre line and
    height every 5 m, as [x, z, y, x, z, y, ...]. The longest bridge way in its outline, and on from each end along the
    bridge ways that join it there (the map cuts the viaduct into a few), while they stay mostly in the outline."""
    poly = np.asarray(poly, np.float64).reshape(-1, 2)
    x0, z0 = poly.min(axis=0) - 20; x1, z1 = poly.max(axis=0) + 20
    ways = []
    for r in roads:
        if not r["b"] or r["k"] in ("footway", "path", "steps", "track", "service"): continue
        p = r["p"].astype(np.float64)
        if p[:, 0].max() < x0 or p[:, 0].min() > x1 or p[:, 1].max() < z0 or p[:, 1].min() > z1: continue
        if np.mean([_inside(q, poly) for q in p]) < 0.3: continue
        ways.append(np.column_stack([p, r["y"].astype(np.float64)]))
    if not ways: return []
    def length(w): return float(np.hypot(*np.diff(w[:, :2], axis=0).T).sum())
    ways.sort(key=length, reverse=True)
    chain = ways.pop(0)
    grew = True
    while grew and ways:
        grew = False
        for i, w in enumerate(ways):
            if np.hypot(*(w[0, :2] - chain[-1, :2])) < 1.0: chain = np.vstack([chain, w[1:]])
            elif np.hypot(*(w[-1, :2] - chain[-1, :2])) < 1.0: chain = np.vstack([chain, w[::-1][1:]])
            elif np.hypot(*(w[-1, :2] - chain[0, :2])) < 1.0: chain = np.vstack([w[:-1], chain])
            elif np.hypot(*(w[0, :2] - chain[0, :2])) < 1.0: chain = np.vstack([w[::-1][:-1], chain])
            else: continue
            ways.pop(i); grew = True
            break
    s_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(chain[:, :2], axis=0).T))])
    out = []
    for d in np.arange(0.0, s_[-1] + 0.01, 5.0):
        out += [round(float(np.interp(d, s_, chain[:, 0])), 1), round(float(np.interp(d, s_, chain[:, 1])), 1), round(float(np.interp(d, s_, chain[:, 2])), 2)]
    return out
