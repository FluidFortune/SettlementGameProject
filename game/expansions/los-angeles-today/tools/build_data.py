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
LANES = {"motorway": 3, "trunk": 2, "primary": 4, "secondary": 2, "tertiary": 2, "residential": 2, "unclassified": 2,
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

roads = []
for r in osm["roads"]:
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
    rec = {"k": r["k"], "w": round(width(r), 2), "p": [round(v, 1) for q in p for v in q], "y": [round(float(v), 2) for v in y]}
    for key in ("n", "r", "l", "o", "s", "j"):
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

PALETTE = [(0.86, 0.82, 0.74), (0.92, 0.9, 0.85), (0.8, 0.72, 0.62), (0.75, 0.68, 0.6), (0.9, 0.86, 0.78), (0.7, 0.66, 0.62),
           (0.82, 0.78, 0.72), (0.66, 0.6, 0.55)]
TOWER = [(0.55, 0.62, 0.68), (0.62, 0.66, 0.7), (0.45, 0.52, 0.58), (0.7, 0.7, 0.68), (0.5, 0.55, 0.52)]
bl = []
for b in osm["buildings"] + rel["buildings"]:
    p = b["p"]
    if len(p) < 3: continue
    c = np.mean(np.array(p), axis=0)
    if not (X0 <= c[0] < -X0 and Z0 <= c[1] < -Z0): continue
    p = simplify(p)
    a = area(p)
    if a < 6: continue
    h = num(b.get("h"), 0)
    if h <= 0:
        lv = num(b.get("v"), 0)
        h = lv * 3.4 + 1.0 if lv > 0 else (4.5 if a < 180 else 6.5 if a < 500 else 9.0 if a < 3000 else 12.0)
    arr = np.array(p)
    base = float(ground(arr[:, 0], arr[:, 1], G).min())
    seed = (int(c[0] * 7) ^ int(c[1] * 13)) & 0xffff
    col = TOWER[seed % len(TOWER)] if h > 30 else PALETTE[seed % len(PALETTE)]
    ci = int((c[0] - X0) // SQ) + int((c[1] - Z0) // SQ) * NX
    bl.append((ci, p, base, h, col))
bl.sort(key=lambda t: t[0])
meta = []; verts = []; index = [[0, 0] for _ in range(NX * NZ)]
for n, (ci, p, base, h, col) in enumerate(bl):
    if index[ci][1] == 0: index[ci][0] = n
    index[ci][1] += 1
    meta += [len(verts) // 2, len(p), int(round(base * 100)), int(round(h * 100)), (int(col[0] * 255) << 16) | (int(col[1] * 255) << 8) | int(col[2] * 255), ci]
    for q in p: verts += [q[0], q[1]]
print("buildings", len(bl), "verts", len(verts) // 2)

# ---------------------------------------------------------------- write
os.makedirs(OUT, exist_ok=True)
def wgz(name, data):
    with gzip.open(os.path.join(OUT, name), "wb", compresslevel=9) as f: f.write(data)
wgz("ground.bin.gz", struct.pack("<iiff", GX, GZ, X0, Z0) + struct.pack("<f", CELL) + G.astype("<f4").tobytes() + cover.astype(np.uint8).tobytes())
wgz("buildings.bin.gz", struct.pack("<iii", len(bl), len(verts) // 2, NX * NZ) + np.array(meta, "<i4").tobytes()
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
# Ballparks: the outline, and which way home plate is from the middle (Dodger Stadium's faces northeast,
# so home plate is to the southwest).
stadiums = []
for a in areas:
    if a["k"] == "stadium" and a.get("n") == "Dodger Stadium":
        stadiums.append({"n": a["n"], "p": [round(v, 1) for q in a["p"] for v in q], "home": [-0.7071, 0.7071]})
json.dump({"stadiums": stadiums, "origin": [LAT0, LON0], "squares": [NX, NZ], "square": SQ, "roads": roads, "rails": rails, "water": waters, "places": places, "named": named,
           "credit": "Map data © OpenStreetMap contributors (ODbL). Heights: USGS 3DEP, via the AWS Terrain Tiles."},
          gzip.open(os.path.join(OUT, "map.json.gz"), "wt", compresslevel=9), separators=(",", ":"))
for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
