"""Builds the Los Angeles scenario's data from public map data. Run once; the output in ../data is committed.

    python3 build_data.py <sources folder>

The sources folder holds what this reads (not committed, too big):
  LosAngeles.osm.pbf  OpenStreetMap's Los Angeles extract (https://download.bbbike.org/osm/bbbike/LosAngeles/),
                      © OpenStreetMap contributors, under the Open Database Licence.
  dem/15_<x>_<y>.png  Terrain tiles at zoom 15 in the "terrarium" encoding (https://registry.opendata.aws/terrain-tiles/;
                      in this part of the US the heights are the USGS 3DEP survey's).
  osm_la.json.gz, osm_rel.json.gz  made from the .pbf by extract.py and extract_rel.py (beside this file).

Coordinates: metres east (x) and south (z) of 34.0875 N, 118.285 W; heights in metres above sea level.
The map is 15 by 14 squares of 768 m (11,520 by 10,752 m).
"""
import gzip, json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw

SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
SQ = 768.0; NX, NZ = 15, 14
X0, Z0 = -NX * SQ / 2, -NZ * SQ / 2
CELL = 8.0
GX, GZ = int(NX * SQ / CELL) + 1, int(NZ * SQ / CELL) + 1

def lonlat(x, z): return LON0 + x / KX, LAT0 - z / KZ

# ---------------------------------------------------------------- the ground
def load_dem():
    zoom = 15; n = 2 ** zoom
    files = [f for f in os.listdir(os.path.join(SRC, "dem")) if f.endswith(".png")]
    xs = sorted({int(f.split("_")[1]) for f in files}); ys = sorted({int(f.split("_")[2][:-4]) for f in files})
    mos = np.zeros(((ys[-1] - ys[0] + 1) * 256, (xs[-1] - xs[0] + 1) * 256), np.float32)
    for f in files:
        tx, ty = int(f.split("_")[1]), int(f.split("_")[2][:-4])
        a = np.asarray(Image.open(os.path.join(SRC, "dem", f)).convert("RGB"), np.float32)
        mos[(ty - ys[0]) * 256:(ty - ys[0] + 1) * 256, (tx - xs[0]) * 256:(tx - xs[0] + 1) * 256] = a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
    def sample(lon, lat):
        px = (lon + 180) / 360 * n * 256 - xs[0] * 256 - 0.5
        py = (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) / 2 * n * 256 - ys[0] * 256 - 0.5
        i0 = np.floor(px).astype(int); j0 = np.floor(py).astype(int); fx = px - i0; fy = py - j0
        g = lambda j, i: mos[np.clip(j, 0, mos.shape[0] - 1), np.clip(i, 0, mos.shape[1] - 1)]
        return (g(j0, i0) * (1 - fx) * (1 - fy) + g(j0, i0 + 1) * fx * (1 - fy) + g(j0 + 1, i0) * (1 - fx) * fy + g(j0 + 1, i0 + 1) * fx * fy)
    return sample

sample = load_dem()
gx = X0 + np.arange(GX) * CELL; gz = Z0 + np.arange(GZ) * CELL
LX, LZ = np.meshgrid(gx, gz)
lo, la = lonlat(LX, LZ)
H = sample(lo, la).astype(np.float32)
RAW = H.copy()

def ground(x, z, grid=None):
    g = RAW if grid is None else grid
    fx = (np.asarray(x) - X0) / CELL; fz = (np.asarray(z) - Z0) / CELL
    i = np.clip(np.floor(fx).astype(int), 0, GX - 2); j = np.clip(np.floor(fz).astype(int), 0, GZ - 2)
    tx = np.clip(fx - i, 0, 1); tz = np.clip(fz - j, 0, 1)
    return g[j, i] * (1 - tx) * (1 - tz) + g[j, i + 1] * tx * (1 - tz) + g[j + 1, i] * (1 - tx) * tz + g[j + 1, i + 1] * tx * tz

osm = json.load(gzip.open(os.path.join(SRC, "osm_la.json.gz")))
rel = json.load(gzip.open(os.path.join(SRC, "osm_rel.json.gz")))

# ---------------------------------------------------------------- roads
def num(v, d):
    try: return float(str(v).split(";")[0].split()[0])
    except Exception: return d
LANES = {"motorway": 3, "trunk": 4, "primary": 4, "secondary": 4, "tertiary": 2, "residential": 2, "unclassified": 2,
         "living_street": 1, "service": 1, "motorway_link": 1, "trunk_link": 1, "primary_link": 1, "secondary_link": 1, "tertiary_link": 1,
         "pedestrian": 1, "footway": 1, "steps": 1, "path": 1, "track": 1}
LANE_W = {"motorway": 3.66, "motorway_link": 3.66, "trunk": 3.6, "trunk_link": 3.6}
def width(r):
    k = r["k"]
    if "w" in r and num(r["w"], 0) > 1: return num(r["w"], 6)
    lanes = num(r.get("l"), LANES.get(k, 2))
    if k in ("pedestrian",): return 6.0
    if k in ("footway", "path", "track", "steps"): return 2.5
    if k == "service": return 4.0
    lw = LANE_W.get(k, 3.3)
    w = lanes * lw
    if k == "motorway": return w + 2.4 + 0.6          # right shoulder, and the narrow one inside by the barrier
    if k.endswith("_link"): return w + 2.4 + 1.2
    if k in ("primary", "secondary", "tertiary", "residential", "unclassified"):
        oneway = r.get("o") in ("yes", "-1")
        return w + (2.4 if oneway else 4.8)             # parked cars along the kerb
    return w

def densify(p, step=8.0):
    out = [p[0]]
    for a, b in zip(p, p[1:]):
        d = math.dist(a, b); n = max(1, int(math.ceil(d / step)))
        for k in range(1, n + 1): out.append([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n])
    return out

# Junctions: where two or more roads share a point of the map. Each road's sidewalks and lines stop at the kerb of
# the road it meets there ("c": [distance along it, how far either side to leave clear], ...).
DRIVE = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link",
         "residential","unclassified","living_street","service","pedestrian"}
at_point = {}
for ri_, r in enumerate(osm["roads"]):
    if r["k"] not in DRIVE: continue
    for vi, q in enumerate(r["p"]):
        at_point.setdefault((round(q[0], 1), round(q[1], 1)), []).append((ri_, vi))
cuts_of = {}
for key, here in at_point.items():
    if len(here) < 2: continue
    for ri_, vi in here:
        others = [width(osm["roads"][o]) / 2.0 for o, _ in here if o != ri_]
        if not others: continue
        cuts_of.setdefault(ri_, []).append((vi, max(others)))

roads = []
for ri_, r in enumerate(osm["roads"]):
    p = densify(r["p"])
    xs_ = np.array([q[0] for q in p]); zs_ = np.array([q[1] for q in p])
    if xs_.max() < X0 - 50 or xs_.min() > -X0 + 50 or zs_.max() < Z0 - 50 or zs_.min() > -Z0 + 50: continue
    y = ground(xs_, zs_)
    bridge = r.get("b", "no") not in ("no",); tunnel = r.get("t", "no") not in ("no",)
    if bridge or tunnel:
        # A bridge or a tunnel runs straight from one end to the other.
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(xs_), np.diff(zs_)))])
        y = y[0] + (y[-1] - y[0]) * s / max(s[-1], 0.01)
    else:
        # Smooth out the survey's noise along the road (about 25 m).
        if len(y) > 4:
            k = np.ones(3) / 3; yp = np.pad(y, 1, mode="edge"); y = np.convolve(yp, k, mode="valid")
    rec = {"k": r["k"], "w": round(width(r), 2), "p": [round(v, 1) for q in p for v in q], "y": [round(float(v), 2) for v in y],
           "l": str(int(num(r.get("l"), LANES.get(r["k"], 2))))}
    if ri_ in cuts_of:
        orig = r["p"]; along = [0.0]
        for a_, b_ in zip(orig, orig[1:]): along.append(along[-1] + math.dist(a_, b_))
        rec["c"] = [v for vi, half in cuts_of[ri_] for v in (round(along[vi], 1), round(half + 0.3, 1))]
    for key in ("n", "r", "o", "s", "j"):
        if key in r: rec[key] = r[key]
    if bridge: rec["b"] = 1
    if tunnel: rec["t"] = 1
    if "y" in r: rec["L"] = r["y"]
    roads.append(rec)
print("roads", len(roads))

# The ground is graded under every road at ground level: flat across, at the road's height.
G = RAW.copy()
ORDER = ["footway", "path", "track", "steps", "service", "living_street", "pedestrian", "residential", "unclassified", "tertiary_link", "tertiary",
         "secondary_link", "secondary", "primary_link", "primary", "trunk_link", "trunk", "motorway_link", "motorway"]
for r in sorted(roads, key=lambda r: ORDER.index(r["k"]) if r["k"] in ORDER else 0):
    if r.get("b") or r.get("t") or r["k"] in ("footway", "path", "track", "steps"): continue
    pts = np.array(r["p"]).reshape(-1, 2); ys = np.array(r["y"])
    half = r["w"] / 2 + 1.0
    for (a, b, ya, yb) in zip(pts, pts[1:], ys, ys[1:]):
        lo_x, hi_x = min(a[0], b[0]) - half, max(a[0], b[0]) + half; lo_z, hi_z = min(a[1], b[1]) - half, max(a[1], b[1]) + half
        i0, i1 = max(0, int((lo_x - X0) / CELL)), min(GX - 1, int((hi_x - X0) / CELL) + 1)
        j0, j1 = max(0, int((lo_z - Z0) / CELL)), min(GZ - 1, int((hi_z - Z0) / CELL) + 1)
        if i1 < i0 or j1 < j0: continue
        cx = X0 + np.arange(i0, i1 + 1) * CELL; cz = Z0 + np.arange(j0, j1 + 1) * CELL
        CX, CZ = np.meshgrid(cx, cz)
        ab = b - a; L2 = max(ab @ ab, 1e-6)
        t = np.clip(((CX - a[0]) * ab[0] + (CZ - a[1]) * ab[1]) / L2, 0, 1)
        d = np.hypot(CX - (a[0] + t * ab[0]), CZ - (a[1] + t * ab[1]))
        m = d <= half + CELL * 0.5
        G[j0:j1 + 1, i0:i1 + 1][m] = (ya + (yb - ya) * t)[m]

# ---------------------------------------------------------------- what covers the ground
COVER = {"urban": 0, "park": 1, "scrub": 2, "wood": 3, "golf": 4, "parking": 5, "water": 6, "cemetery": 7, "campus": 8, "industrial": 9, "pitch": 10}
KIND = {"park": "park", "grass": "park", "recreation_ground": "park", "garden": "park", "nature_reserve": "scrub", "scrub": "scrub", "heath": "scrub",
        "grassland": "scrub", "wood": "wood", "forest": "wood", "golf_course": "golf", "parking": "parking", "cemetery": "cemetery", "school": "campus",
        "university": "campus", "hospital": "campus", "industrial": "industrial", "railway": "industrial", "pitch": "pitch", "stadium": "pitch"}
img = Image.new("L", (GX, GZ), 0); dr = ImageDraw.Draw(img)
def poly(p): return [((x - X0) / CELL, (z - Z0) / CELL) for x, z in p]
LAYER = ["campus", "industrial", "parking", "scrub", "wood", "park", "cemetery", "golf", "pitch"]
areas = osm["areas"] + rel["areas"]
for want in LAYER:
    for a in areas:
        if KIND.get(a["k"]) == want and len(a["p"]) >= 3:
            dr.polygon(poly(a["p"]), fill=COVER[want])
            for hole in a.get("holes", []):
                if len(hole) >= 3: dr.polygon(poly(hole), fill=0)
cover = np.asarray(img).copy()
gy, gxx = np.gradient(RAW, CELL)
steep = np.hypot(gy, gxx) > 0.22
cover[(cover == 0) & steep] = COVER["scrub"]  # hillsides nobody has built on: chaparral

waters = []
for w in osm["water"] + rel["water"]:
    if len(w["p"]) < 3: continue
    p = np.array(w["p"])
    if p[:, 0].max() < X0 or p[:, 0].min() > -X0 or p[:, 1].max() < Z0 or p[:, 1].min() > -Z0: continue
    level = float(np.percentile(ground(p[:, 0], p[:, 1]), 10)) - 0.6
    waters.append({"n": w.get("n", ""), "p": [round(v, 1) for q in w["p"] for v in q], "y": round(level, 2),
                   "holes": [[round(v, 1) for q in h for v in q] for h in w.get("holes", []) if len(h) >= 3]})
    dr.polygon(poly(w["p"]), fill=COVER["water"])
cover = np.maximum(cover, 0); cover[np.asarray(img) == COVER["water"]] = COVER["water"]

# ---------------------------------------------------------------- buildings
def simplify(p, tol=0.5):
    if len(p) < 4: return p
    def rdp(pts):
        if len(pts) < 3: return pts
        a, b = np.array(pts[0]), np.array(pts[-1]); ab = b - a; L = np.hypot(*ab)
        ds = [abs(ab[0] * (q[1] - a[1]) - ab[1] * (q[0] - a[0])) / L if L > 1e-6 else math.dist(q, a) for q in pts[1:-1]]
        i = int(np.argmax(ds)) + 1
        if ds[i - 1] > tol: return rdp(pts[:i + 1])[:-1] + rdp(pts[i:])
        return [pts[0], pts[-1]]
    q = rdp(p + [p[0]])[:-1]
    return q if len(q) >= 3 else p

def area(p):
    return 0.5 * abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))))

def inside(pt, poly):
    x, z = pt; c = False; n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1: c = not c
    return c

NAMED_COL = {"white": (0.93, 0.93, 0.91), "gray": (0.55, 0.55, 0.55), "grey": (0.55, 0.55, 0.55), "black": (0.15, 0.15, 0.15), "red": (0.65, 0.2, 0.18),
    "brown": (0.5, 0.36, 0.26), "beige": (0.85, 0.8, 0.68), "yellow": (0.88, 0.8, 0.4), "blue": (0.3, 0.45, 0.65), "green": (0.35, 0.55, 0.35),
    "silver": (0.75, 0.76, 0.78), "tan": (0.8, 0.7, 0.55), "orange": (0.85, 0.5, 0.25), "pink": (0.88, 0.65, 0.65), "cream": (0.92, 0.88, 0.76)}
def colour(v):
    if not v: return None
    v = str(v).split(";")[0].strip().lower()
    if v.startswith("#") and len(v) == 7:
        try: return tuple(int(v[k:k + 2], 16) / 255 for k in (1, 3, 5))
        except ValueError: return None
    return NAMED_COL.get(v)
def pack(c): return (int(c[0] * 255) << 16) | (int(c[1] * 255) << 8) | int(c[2] * 255)
ROOF = {"flat": 0, "pyramidal": 1, "hipped": 1, "gabled": 1, "half-hipped": 1, "mansard": 1, "gambrel": 1, "dome": 2, "round": 2, "onion": 2, "skillion": 0}

PALETTE = [(0.86, 0.82, 0.74), (0.92, 0.9, 0.85), (0.8, 0.72, 0.62), (0.75, 0.68, 0.6), (0.9, 0.86, 0.78), (0.7, 0.66, 0.62),
           (0.82, 0.78, 0.72), (0.66, 0.6, 0.55)]
TOWER = [(0.55, 0.62, 0.68), (0.62, 0.66, 0.7), (0.45, 0.52, 0.58), (0.7, 0.7, 0.68), (0.5, 0.55, 0.52)]
MATERIAL = {"glass": (0.5, 0.62, 0.7), "mirror": (0.45, 0.5, 0.52), "metal": (0.8, 0.81, 0.83), "brick": (0.62, 0.36, 0.28), "concrete": (0.72, 0.71, 0.68),
            "stone": (0.8, 0.76, 0.68), "plaster": (0.9, 0.87, 0.8), "stucco": (0.9, 0.87, 0.8)}

allb = osm["buildings"] + rel["buildings"]
for b in allb:
    b["p"] = [list(q) for q in b["p"]]
    pa = np.array(b["p"]); b["_c"] = pa.mean(axis=0); b["_box"] = (pa[:, 0].min(), pa[:, 1].min(), pa[:, 0].max(), pa[:, 1].max())
parts = [b for b in allb if b.get("part")]
outlines = [b for b in allb if not b.get("part")]
# An outline whose parts are mapped isn't drawn itself (the parts are the building); its parts stand on its ground.
grid_parts = {}
for p_ in parts:
    grid_parts.setdefault((int(p_["_c"][0] // 100), int(p_["_c"][1] // 100)), []).append(p_)
for o in outlines:
    x0_, z0_, x1_, z1_ = o["_box"]
    for gi in range(int(x0_ // 100), int(x1_ // 100) + 1):
        for gj in range(int(z0_ // 100), int(z1_ // 100) + 1):
            for p_ in grid_parts.get((gi, gj), []):
                if x0_ <= p_["_c"][0] <= x1_ and z0_ <= p_["_c"][1] <= z1_ and inside(p_["_c"], o["p"]):
                    o["_has_parts"] = True
                    if "_parent" not in p_ or area(o["p"]) > area(p_["_parent"]["p"]): p_["_parent"] = o

# ---------------------------------------------------------------- landmarks
# Each is found on the map by name; what the map gives (its footprint, its parts) is kept, and what it doesn't
# (domes, a band shell, a ballpark's decks) is built here to the real thing's dimensions. "drop": the map's
# own buildings within its footprint aren't drawn, because the landmark replaces them.
def find(name, kind=None):
    for b in allb + [dict(a, _area=1) for a in areas]:
        if b.get("n") == name and len(b["p"]) >= 3 and (kind is None or b.get("k") == kind or b.get("am") == kind or b.get("le") == kind):
            return b
    return None
landmarks = []
def landmark(kind, name, b, drop, **extra):
    if b is None:
        print("no landmark:", name); return
    pts = [list(q) for q in b["p"]]
    pa = np.array(pts)
    lm = {"kind": kind, "n": name, "p": [round(v, 1) for q in pts for v in q], "c": [round(float(pa[:, 0].mean()), 1), round(float(pa[:, 1].mean()), 1)], "drop": drop}
    lm.update(extra)
    landmarks.append(lm)
landmark("observatory", "Griffith Observatory", find("Griffith Observatory"), True, h=35.9)
landmark("capitol", "Capitol Records Building", find("Capitol Records Building"), True, h=46.8)
landmark("bonaventure", "Westin Bonaventure", find("Westin Bonaventure"), True, h=112.0)
landmark("disney", "Walt Disney Concert Hall", find("Walt Disney Concert Hall"), True, h=36.7)
landmark("union", "Union Station", find("Union Station"), True, h=14.0, tower=38.0)
landmark("wiltern", "The Wiltern", find("Wiltern Theatre and Pellissier Building"), True, h=57.3)
landmark("library", "Central Library", find("Los Angeles Public Library"), True, h=20.0)
landmark("arena", "Crypto.com Arena", find("Crypto.com Arena"), True, h=39.1, roof=46.0)
landmark("chinese", "TCL Chinese Theatre", find("TCL Chinese Theatre"), False)
landmark("spire", "Wilshire Grand Center", find("Wilshire Grand Building"), False, roof=284.0, h=335.3)
landmark("belltower", "Pershing Square bell tower", find("Pershing Square Bell Tower"), True, h=39.2)
bowl = find("Hollywood Bowl")
shell = [p_ for p_ in parts if p_.get("rs") == "round" and bowl is not None and math.dist(p_["_c"], np.array(bowl["p"]).mean(axis=0)) < 150]
landmark("bowl", "Hollywood Bowl", bowl, False, stage=[round(float(shell[0]["_c"][0]), 1), round(float(shell[0]["_c"][1]), 1)] if shell else None)
greek = find("Greek Theatre")
gparts = [p_ for p_ in parts if greek is not None and p_.get("rs") == "gabled" and math.dist(p_["_c"], np.array(greek["p"]).mean(axis=0)) < 80]
landmark("greek", "Greek Theatre", greek, True, stage=[round(float(gparts[0]["_c"][0]), 1), round(float(gparts[0]["_c"][1]), 1)] if gparts else None)
for pl in osm["places"]:
    if pl["n"] == "Hollywood Sign":
        landmarks.append({"kind": "sign", "n": "Hollywood Sign", "p": [], "c": pl["p"], "drop": False})
# Dodger Stadium: home plate to the south-southwest, centre field 25 degrees east of north; 330 ft down the lines,
# 395 ft to centre. Home plate goes where the stands behind it fit inside the map's outline of the ballpark.
dodger = find("Dodger Stadium")
if dodger is not None:
    cf = np.array([math.sin(math.radians(25)), -math.cos(math.radians(25))])
    pa = np.array(dodger["p"]); back = (pa @ -cf).max()
    centre = pa.mean(axis=0)
    home = centre + (-cf) * (back - centre @ -cf - 70.0)
    second = home + cf * 38.8
    field_y = float(ground(np.array([second[0]]), np.array([second[1]]))[0])
    # The field is level: the ground inside the fence is graded to the field's height.
    fence = []
    for k in range(-45, 46, 3):
        ang = math.radians(k); r = 100.6 + (120.4 - 100.6) * (1 - abs(k) / 45.0) ** 1.4
        d = np.array([cf[0] * math.cos(ang) - cf[1] * math.sin(ang), cf[0] * math.sin(ang) + cf[1] * math.cos(ang)])
        fence.append(home + d * r)
    fpoly = [list(home - cf * 20.0)] + [list(q) for q in fence]
    for jj in range(GZ):
        pass
    xs_ = gx[(gx > min(q[0] for q in fpoly) - 10) & (gx < max(q[0] for q in fpoly) + 10)]
    zs_ = gz[(gz > min(q[1] for q in fpoly) - 10) & (gz < max(q[1] for q in fpoly) + 10)]
    for z_ in zs_:
        for x_ in xs_:
            if inside((x_, z_), fpoly):
                G[int(round((z_ - Z0) / CELL)), int(round((x_ - X0) / CELL))] = field_y
    landmarks.append({"kind": "ballpark", "n": "Dodger Stadium", "p": [round(v, 1) for q in dodger["p"] for v in q], "c": [round(float(centre[0]), 1), round(float(centre[1]), 1)],
                      "drop": False, "home": [round(float(home[0]), 1), round(float(home[1]), 1)], "cf": [round(float(cf[0]), 4), round(float(cf[1]), 4)], "y": round(field_y, 2)})
# The Cinerama Dome: the geodesic dome is drawn as a landmark; the map's lobby stays.
landmark("cinerama", "Cinerama Dome", find("Pacific Theatres Cinerama Dome"), True, h=21.0)

# Theatres: a marquee over the door and a blade sign up the front, facing the street they're on. Positions are the
# map's: its building where it has one, otherwise its point for the theatre (marked "node").
THEATRES = [("Million Dollar", "Grauman's Million Dollar Theatre", (3349, 4027)), ("Los Angeles", "Los Angeles Theatre", None),
    ("Palace", "Downtown Palace Theatre", None), ("State", "State Theatre", (2878, 4678)), ("Globe", "Globe Theatre", (2846, 4805)),
    ("Tower", "Tower Theatre", None), ("Rialto", "Quinn's Rialto Nickelodeon", (2786, 4893)), ("Orpheum", "Orpheum Theatre", (2730, 4952)),
    ("United Artists", "United Artists Theater Building", None), ("Arcade", "Arcade Theatre", None), ("Cameo", "Cameo Theatre", None),
    ("Roxie", "Roxie Theatre", None), ("Olympic", "Olympic Theatre", None),
    ("Pantages", "Pantages Theater", None), ("El Capitan", "El Capitan Theatre", None), ("Egyptian", "Egyptian Theater", None),
    ("Palladium", "Hollywood Palladium", None), ("Henry Fonda", "Henry Fonda Theater", None), ("Montalban", "Ricardo Montalban Theatre", None),
    ("Fox", "Fox Theatre", None), ("Vista", "The Vista Theatre", None), ("Wiltern", "Wiltern Theatre and Pellissier Building", None),
    ("El Rey", "El Rey Theatre", None), ("Westlake", "Westlake Theater", None), ("Ivar", "Ivar Theatre", None)]
STREETS = ("primary", "secondary", "tertiary")
street_segs = []
for r in roads:
    if r["k"] in STREETS:
        q = np.array(r["p"]).reshape(-1, 2)
        for a_, b_ in zip(q, q[1:]): street_segs.append((a_, b_, r["w"]))
street_a = np.array([sg[0] for sg in street_segs]); street_b = np.array([sg[1] for sg in street_segs]); street_w = np.array([sg[2] for sg in street_segs])
def nearest_street(pt):
    ab = street_b - street_a; t = np.clip(((pt - street_a) * ab).sum(1) / np.maximum((ab * ab).sum(1), 1e-6), 0, 1)
    q = street_a + ab * t[:, None]; d = np.hypot(*(q - pt).T); i = int(np.argmin(d))
    return q[i], d[i], street_w[i]
def building_at(pt, name=None):
    best = None
    for b in outlines:
        if name and b.get("n") != name: continue
        x0_, z0_, x1_, z1_ = b["_box"]
        if not name and not (x0_ - 3 <= pt[0] <= x1_ + 3 and z0_ - 3 <= pt[1] <= z1_ + 3): continue
        if name or inside(pt, b["p"]):
            best = b; break
    return best
def facade(b, toward):
    pts = np.array(b["p"]); best = None
    for i in range(len(pts)):
        a_, e_ = pts[i], pts[(i + 1) % len(pts)]; ab = e_ - a_
        t = np.clip(((toward - a_) @ ab) / max(ab @ ab, 1e-6), 0.15, 0.85); q = a_ + ab * t
        d = np.hypot(*(q - toward))
        if best is None or d < best[0]: best = (d, q, ab / max(np.hypot(*ab), 1e-6))
    _, q, along = best
    n = np.array([-along[1], along[0]])
    if (toward - q) @ n < 0: n = -n
    return q, n
for short, name, node in THEATRES:
    b = building_at(np.array(node, float)) if node else building_at(None, name)
    if b is None: print("no theatre:", name); continue
    c = np.array(node, float) if node else b["_c"]
    road_pt, dist, rw = nearest_street(c)
    q, n = facade(b, road_pt)
    h = num(b.get("h"), 0) or (num(b.get("v"), 0) * 3.4 + 1.0) or 15.0
    y = float(ground(np.array([q[0]]), np.array([q[1]]), G)[0])
    landmarks.append({"kind": "marquee", "n": name, "short": short, "p": [], "c": [round(float(q[0]), 1), round(float(q[1]), 1)], "drop": False,
                      "out": [round(float(n[0]), 3), round(float(n[1]), 3)], "h": round(min(h, 40.0), 1), "base": round(y, 2)})

# Original Tommy's, at Beverly and Rampart: the little stand and its sign on a pole.
tommys = np.array([778.0, 1985.0])
tb = building_at(tommys)
road_pt, _, _ = nearest_street(tommys)
landmarks.append({"kind": "stand", "n": "Original Tommy's", "p": [round(v, 1) for q in tb["p"] for v in q] if tb else [], "c": [778.0, 1985.0], "drop": tb is not None,
                  "street": [round(float(road_pt[0]), 1), round(float(road_pt[1]), 1)]})
# L.A. Live: the video screens round its plaza, on the faces of the buildings that look onto it.
plaza = np.array([1720.0, 4740.0])
screens = []
for nm in ("Peacock Theater", "L.A. Live", "Regal L.A. Live", "Ritz-Carlton/Marriott Marquis Los Angeles"):
    b = building_at(None, nm)
    if b is None: continue
    q, n = facade(b, plaza)
    screens.append([round(float(q[0]), 1), round(float(q[1]), 1), round(float(n[0]), 3), round(float(n[1]), 3)])
landmarks.append({"kind": "lalive", "n": "L.A. Live", "p": [], "c": [1720.0, 4740.0], "drop": False, "screens": screens})
# Colours the map doesn't give: the Bradbury's brick, the Eastern Columbia's turquoise terracotta.
RECOLOUR = {"Bradbury Building": (0.6, 0.33, 0.25), "Eastern Columbia Building": (0.24, 0.6, 0.56), "Pantages Theater": (0.86, 0.8, 0.66),
            "Los Angeles Theatre": (0.85, 0.8, 0.68), "United Artists Theater Building": (0.82, 0.76, 0.66), "Hollywood Palladium": (0.9, 0.88, 0.82)}
landmarks.append({"kind": "clock", "n": "Eastern Columbia Building", "p": [], "c": [round(float(v), 1) for v in building_at(None, "Eastern Columbia Building")["_c"]], "drop": False,
                  "h": 57.8, "base": 0.0})

drop_polys = [np.array(lm["p"]).reshape(-1, 2).tolist() for lm in landmarks if lm["drop"] and lm["p"]]
for lm in landmarks:
    if lm["kind"] == "bowl" and lm.get("stage"):
        # The band shell is built here; the map's pieces of it aren't drawn.
        sx, sz = lm["stage"]
        drop_polys.append([[sx + 32 * math.cos(t), sz + 32 * math.sin(t)] for t in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
SKIP_NAMES = {"Greek Theatre"}  # its seating is built here; its stage house is the map's

# Main streets, on a 20 m grid: a low building along one has shopfronts.
main_cells = set()
for r in roads:
    if r["k"] in ("primary", "secondary", "trunk"):
        for x_, z_ in np.array(r["p"]).reshape(-1, 2):
            main_cells.add((int(x_ // 20), int(z_ // 20)))
def near_main(c):
    i, j = int(c[0] // 20), int(c[1] // 20)
    return any((i + di, j + dj) in main_cells for di in (-1, 0, 1) for dj in (-1, 0, 1))

bl = []
for b in allb:
    if b.get("_has_parts") or b.get("n") in SKIP_NAMES: continue
    p = b["p"]
    if len(p) < 3: continue
    c = b["_c"]
    if not (X0 <= c[0] < -X0 and Z0 <= c[1] < -Z0): continue
    if any(inside(c, dp) for dp in drop_polys if min(q[0] for q in dp) - 5 <= c[0] <= max(q[0] for q in dp) + 5): continue
    p = simplify(p)
    a = area(p)
    if a < 6: continue
    h = num(b.get("h"), 0)
    if h <= 0:
        lv = num(b.get("v"), 0)
        h = lv * 3.4 + 1.0 if lv > 0 else (4.5 if a < 180 else 6.5 if a < 500 else 9.0 if a < 3000 else 12.0)
    mh = num(b.get("mh"), 0) or num(b.get("mv"), 0) * 3.4
    rs = ROOF.get(str(b.get("rs", "flat")).lower(), 0)
    rh = num(b.get("rh"), 0) or num(b.get("rl"), 0) * 3.0
    if rs and rh <= 0: rh = min(h - mh, 3.0 if a < 500 else 6.0) * (1.0 if rs == 1 else 1.0)
    if b.get("n") == "Wilshire Grand Building" or (b.get("part") and h > 330 and math.dist(c, (2285, 4145)) < 120): h = 284.0  # its sail and spire are drawn as a landmark
    host = b.get("_parent", b)
    arr = np.array(host["p"])
    base = float(ground(arr[:, 0], arr[:, 1], G).min())
    seed = (int(c[0] * 7) ^ int(c[1] * 13)) & 0xffff
    col = RECOLOUR.get(b.get("n")) or colour(b.get("c")) or MATERIAL.get(str(b.get("mat", "")).lower()) or (TOWER[seed % len(TOWER)] if h > 30 else PALETTE[seed % len(PALETTE)])
    # What its walls look like: 0 blank, 1 a house, 2 shopfronts below and windows above, 3 an office or tower's glass, 4 flats or a hotel.
    kk = str(b.get("k", "yes")).lower()
    if kk in ("garage", "garages", "parking", "shed", "roof", "carport", "hut", "tank", "storage_tank", "silo", "service", "transformer_tower", "grandstand", "stadium"): kind = 0
    elif kk in ("house", "detached", "bungalow", "semidetached_house", "terrace", "cabin") or (kk in ("residential", "yes") and h < 9 and a < 300): kind = 1
    elif h >= 40 or (kk in ("office", "commercial") and h >= 15): kind = 3
    elif kk in ("retail", "supermarket", "kiosk") or (kk in ("commercial", "yes") and h < 25 and near_main(c)): kind = 2
    elif kk in ("apartments", "residential", "hotel", "dormitory") or h >= 8: kind = 4
    elif kk in ("industrial", "warehouse", "manufacture"): kind = 0
    else: kind = 1
    rcol = colour(b.get("rc")) or (0.0, 0.0, 0.0)
    if b.get("part") and math.dist(c, (2819, 4029)) < 60 and not b.get("c"):
        # The U.S. Bank Tower: pale granite, its glass crown at the top.
        col = (0.55, 0.66, 0.72) if h >= 309 else (0.8, 0.76, 0.7)
    ci = int((c[0] - X0) // SQ) + int((c[1] - Z0) // SQ) * NX
    bl.append((ci, p, base, h, col, mh, rs, rh, rcol, kind))
bl.sort(key=lambda t: t[0])
meta = []; verts = []; index = [[0, 0] for _ in range(NX * NZ)]
for n, (ci, p, base, h, col, mh, rs, rh, rcol, kind) in enumerate(bl):
    if index[ci][1] == 0: index[ci][0] = n
    index[ci][1] += 1
    meta += [len(verts) // 2, len(p), int(round(base * 100)), int(round(h * 100)), pack(col), ci, int(round(mh * 100)), rs, int(round(rh * 100)), pack(rcol) if rcol != (0.0, 0.0, 0.0) else -1, kind]
    for q in p: verts += [q[0], q[1]]
for lm in landmarks:
    if lm["p"]:
        pa = np.array(lm["p"]).reshape(-1, 2)
        lm["base"] = round(float(ground(pa[:, 0], pa[:, 1], G).min()), 2)
    else:
        lm["base"] = round(float(ground(np.array([lm["c"][0]]), np.array([lm["c"][1]]), G)[0]), 2)
print("buildings", len(bl), "verts", len(verts) // 2, "landmarks", [lm["n"] for lm in landmarks])

# ---------------------------------------------------------------- write
os.makedirs(OUT, exist_ok=True)
def wgz(name, data):
    with gzip.open(os.path.join(OUT, name), "wb", compresslevel=9) as f: f.write(data)
wgz("ground.bin.gz", struct.pack("<iiff", GX, GZ, X0, Z0) + struct.pack("<f", CELL) + G.astype("<f4").tobytes() + cover.astype(np.uint8).tobytes())
wgz("buildings.bin.gz", struct.pack("<iiii", len(bl), len(verts) // 2, NX * NZ, 11) + np.array(meta, "<i4").tobytes()
    + np.array([v for pair in index for v in pair], "<i4").tobytes() + np.array(verts, "<f4").tobytes())
rails = []
for r in osm["rails"]:
    p = densify(r["p"]); a = np.array(p)
    y = ground(a[:, 0], a[:, 1], G)
    if r.get("b", "no") != "no" or r.get("t", "no") != "no":
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(a, axis=0).T))]); y = y[0] + (y[-1] - y[0]) * s / max(s[-1], 0.01)
    rails.append({"k": r["k"], "n": r.get("n", ""), "t": 1 if r.get("t", "no") != "no" or r["k"] == "subway" else 0,
                  "b": 1 if r.get("b", "no") != "no" else 0, "p": [round(v, 1) for q in p for v in q], "y": [round(float(v), 2) for v in y]})
places = [{"n": q["n"], "k": q["k"], "p": q["p"], "ele": q.get("ele", "")} for q in osm["places"]]
named = []
for a in areas:
    if a.get("n") and KIND.get(a["k"]) in ("park", "pitch", "golf", "campus", "scrub", "cemetery") and len(a["p"]) >= 3:
        pa = np.array(a["p"]); named.append({"n": a["n"], "k": a["k"], "p": [round(float(pa[:, 0].mean()), 1), round(float(pa[:, 1].mean()), 1)], "a": round(area(a["p"]))})
for b in osm["buildings"] + rel["buildings"]:
    if b.get("n") and len(b["p"]) >= 3 and area(b["p"]) > 2500:
        pb = np.array(b["p"]); named.append({"n": b["n"], "k": "building", "p": [round(float(pb[:, 0].mean()), 1), round(float(pb[:, 1].mean()), 1)], "a": round(area(b["p"]))})
json.dump({"landmarks": landmarks, "origin": [LAT0, LON0], "squares": [NX, NZ], "square": SQ, "roads": roads, "rails": rails, "water": waters, "places": places, "named": named,
           "credit": "Map data © OpenStreetMap contributors (ODbL). Heights: USGS 3DEP, via the AWS Terrain Tiles."},
          gzip.open(os.path.join(OUT, "map.json.gz"), "wt", compresslevel=9), separators=(",", ":"))
for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
