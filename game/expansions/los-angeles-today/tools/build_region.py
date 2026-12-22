"""Builds a city scenario's data (Los Angeles; or the city named by CITY, see city.py) for the whole region: for Los
Angeles, from Santa Monica to Long Beach and from Hollywood to
Point Fermin (47 by 63 squares of 768 m). Run from anywhere:

    python3 build_region.py <sources folder> [stage]

The sources folder holds the terrain tiles (dem2/) and what extract_region.py made from OpenStreetMap's extract
(© OpenStreetMap contributors, ODbL). Heights: USGS 3DEP via the AWS Terrain Tiles. Slow stages are cached in
<sources>/cache, so a rerun after changing the landmarks takes a few minutes, not an hour.

Writes ../data/:
  network.bin.gz   every road: its line, heights, kind, width, lanes, name; which squares it runs through; where its ends
                   meet others; the signals
  names.json.gz    the roads' names and numbers
  ground.bin.gz    the ground on an 8 m grid (decimetres) and what covers it: coarse here, and a file per square in
                   ground/ (ground_tiles.py)
  towers.bin.gz    buildings over 40 m (always drawn)
  tiles/t<k>.bin.gz one per square: its buildings and its pools
  map.json.gz      landmarks, lakes, places, named areas, piers, runways
  metro.json.gz    rail lines, Metro lines in order, stations, entrances
"""
import gc, gzip, json, math, os, pickle, struct, sys, collections
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

SRC = sys.argv[1] if len(sys.argv) > 1 else "."
ONLY = sys.argv[2] if len(sys.argv) > 2 else ""
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import city  # Los Angeles County, or the city named by CITY (see city.py)
OUT = city.OUT
CACHE = os.path.join(SRC, "cache")
os.makedirs(CACHE, exist_ok=True)
LON0, LAT0 = city.LON0, city.LAT0
KX = city.KX; KZ = city.KZ
SQ = 768.0; NX, NZ = city.NX, city.NZ
X0, Z0 = city.X0, city.Z0
X1, Z1 = X0 + NX * SQ, Z0 + NZ * SQ
CELL = 8.0
PER = int(SQ / CELL)  # 96 cells a square
GX, GZ = NX * PER + 1, NZ * PER + 1

def lonlat(x, z): return LON0 + x / KX, LAT0 - z / KZ
BIG = 120_000_000  # grid points: a region bigger than this keeps its grids on disk (a county), not all held at once
def cached(name, make):
    path = os.path.join(CACHE, name + ".pkl")
    npy = os.path.join(CACHE, name + ".npy")
    if ONLY != name:
        if os.path.exists(npy) and not os.path.exists(path):
            return np.load(npy, mmap_mode="r+")
        if os.path.exists(path):
            with open(path, "rb") as f: return pickle.load(f)
    v = make()
    if isinstance(v, np.ndarray) and v.size >= BIG:
        if not isinstance(v, np.memmap):
            np.save(npy, v); v = np.load(npy, mmap_mode="r+")
        else:
            v.flush()
        if os.path.exists(path): os.remove(path)
        return v
    with open(path, "wb") as f: pickle.dump(v, f, protocol=4)
    return v
def say(*a):
    if say.big:  # a county: what the build holds in memory as it goes (it has about 8 GB)
        with open("/proc/self/statm") as f: m = f.read().split()
        a = a + ("[%.1f GB held]" % ((int(m[1]) - int(m[2])) * os.sysconf("SC_PAGE_SIZE") / 1e9),)  # (not counting the grids on disk)
    print(*a, flush=True)
say.big = GX * GZ >= BIG
def load(name): return json.load(gzip.open(os.path.join(SRC, name)))

# ---------------------------------------------------------------- the ground
def make_dem():
    """The survey's heights at every point of the 8 m grid, bilinear between its pixels. Done a band of rows at a time,
    each from only the tiles it needs (a county's tiles held at once would want 8 GB)."""
    zoom = 15; n = 2 ** zoom
    folder = os.path.join(SRC, city.DEM)
    files = [f for f in os.listdir(folder) if f.endswith(".png")]
    have = {(int(f.split("_")[1]), int(f.split("_")[2][:-4])) for f in files}
    xs = sorted({t[0] for t in have}); ys = sorted({t[1] for t in have})
    TX0, TX1, TY0, TY1 = xs[0], xs[-1], ys[0], ys[-1]
    W_, H_ = (TX1 - TX0 + 1) * 256, (TY1 - TY0 + 1) * 256  # the whole mosaic's size (never made)
    tile_cache = {}
    def tile(tx, ty):
        if (tx, ty) not in tile_cache:
            if (tx, ty) in have:
                a = np.asarray(Image.open(os.path.join(folder, "%d_%d_%d.png" % (zoom, tx, ty))).convert("RGB"), np.float32)
                tile_cache[(tx, ty)] = a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
            else:
                tile_cache[(tx, ty)] = np.zeros((256, 256), np.float32)  # as the whole mosaic had it: no tile, nought
        return tile_cache[(tx, ty)]
    out = np.zeros((GZ, GX), np.float32) if GX * GZ < BIG else np.lib.format.open_memmap(os.path.join(CACHE, "dem.npy"), "w+", np.float32, (GZ, GX))
    gxs = X0 + np.arange(GX) * CELL
    for j0 in range(0, GZ, 400):
        gzs = Z0 + np.arange(j0, min(j0 + 400, GZ)) * CELL
        LX, LZ = np.meshgrid(gxs, gzs)
        lo, la = lonlat(LX, LZ)
        px = (lo + 180) / 360 * n * 256 - TX0 * 256 - 0.5
        py = (1 - np.arcsinh(np.tan(np.radians(la))) / np.pi) / 2 * n * 256 - TY0 * 256 - 0.5
        i0 = np.floor(px).astype(np.int64); k0 = np.floor(py).astype(np.int64); fx = px - i0; fy = py - k0
        # this band's piece of the mosaic: the tiles under it, and the next ones for the bilinear's far neighbours
        ci0, ci1 = max(int(i0.min()), 0) // 256, min(int(i0.max()) + 1, W_ - 1) // 256
        ck0, ck1 = max(int(k0.min()), 0) // 256, min(int(k0.max()) + 1, H_ - 1) // 256
        mos = np.zeros(((ck1 - ck0 + 1) * 256, (ci1 - ci0 + 1) * 256), np.float32)
        for ty in range(ck0, ck1 + 1):
            for tx in range(ci0, ci1 + 1):
                mos[(ty - ck0) * 256:(ty - ck0 + 1) * 256, (tx - ci0) * 256:(tx - ci0 + 1) * 256] = tile(TX0 + tx, TY0 + ty)
        def g(k, i):
            return mos[np.clip(k, 0, H_ - 1) - ck0 * 256, np.clip(i, 0, W_ - 1) - ci0 * 256]
        out[j0:j0 + len(gzs)] = g(k0, i0) * (1 - fx) * (1 - fy) + g(k0, i0 + 1) * fx * (1 - fy) + g(k0 + 1, i0) * (1 - fx) * fy + g(k0 + 1, i0 + 1) * fx * fy
        for key in [k for k in tile_cache if k[1] - TY0 < ck0]:
            del tile_cache[key]  # rows of tiles behind this band won't be wanted again
    return out
RAW = cached("dem", make_dem)
RAW[RAW < -500] = -30.0  # a few survey tiles have no data: all of them out at sea
say("ground", RAW.shape, float(RAW.min()), float(RAW.max()))

def ground(x, z, grid=None):
    g = RAW if grid is None else grid
    fx = (np.asarray(x, np.float64) - X0) / CELL; fz = (np.asarray(z, np.float64) - Z0) / CELL
    i = np.clip(np.floor(fx).astype(np.int64), 0, GX - 2); j = np.clip(np.floor(fz).astype(np.int64), 0, GZ - 2)
    tx = np.clip(fx - i, 0, 1); tz = np.clip(fz - j, 0, 1)
    return g[j, i] * (1 - tx) * (1 - tz) + g[j, i + 1] * tx * (1 - tz) + g[j + 1, i] * (1 - tx) * tz + g[j + 1, i + 1] * tx * tz

# The sea: everything on the sea's side of OpenStreetMap's coastline (which runs into the harbours, along the
# wharves, and round the marinas' basins). The coastline crosses the region from its west edge to its east, so
# the sea is what's joined to the region's south-west corner, out in the Pacific, without crossing it.
def make_sea():
    img = Image.new("L", (GX, GZ), 0); dr = ImageDraw.Draw(img)
    # A region cut to a county's line (Los Angeles County) loses the coastline past it, and the sea would run in through
    # the gap; so a whole coastline cut from the wider extract by box (tools/coast.py), when there is one, is used.
    coast = "r_coast.json.gz" if os.path.exists(os.path.join(SRC, "r_coast.json.gz")) else "r_areas.json.gz"
    for a in load(coast):
        if a["k"] == "coastline" and len(a["p"]) >= 2:
            dr.line([((x - X0) / CELL, (z - Z0) / CELL) for x, z in a["p"]], fill=1, width=3)
    bar = np.asarray(img) == 1
    lab, n = ndimage.label(~bar)
    sea = lab == lab[GZ - 1, 0]
    sea |= bar & (RAW < 1.0) & ndimage.binary_dilation(sea, iterations=2)
    # Water mapped as an area that opens onto the sea, and is at sea level, is the sea too: Marina del Rey's basins,
    # the channels and lagoons. (Rivers running into it stay rivers above 3 m.)
    for rnd in range(2):
        near = ndimage.binary_dilation(sea, iterations=3)
        for a in load("r_areas.json.gz"):
            if a["k"] != "water" or len(a["p"]) < 3 or a.get("line"): continue
            pa = (np.array(a["p"], np.float64) - [X0, Z0]) / CELL
            i0, j0 = max(int(pa[:, 0].min()) - 1, 0), max(int(pa[:, 1].min()) - 1, 0)
            i1, j1 = min(int(pa[:, 0].max()) + 2, GX), min(int(pa[:, 1].max()) + 2, GZ)
            if i1 <= i0 or j1 <= j0: continue
            im = Image.new("L", (i1 - i0, j1 - j0), 0); d2 = ImageDraw.Draw(im)
            d2.polygon([(x - i0, z - j0) for x, z in pa], fill=1)
            for h in a.get("holes", []):
                if len(h) >= 3: d2.polygon([((x - X0) / CELL - i0, (z - Z0) / CELL - j0) for x, z in h], fill=0)
            m = (np.asarray(im) == 1) & (RAW[j0:j1, i0:i1] < 3.0)
            if (m & near[j0:j1, i0:i1]).any():
                sea[j0:j1, i0:i1] |= m
    return sea
# Or, for a city on rivers (Portland): the rivers mapped as water areas, drawn on the ground at the survey's own water
# level (the survey gives a river's surface, falling downstream); lakes and reservoirs stay flat lakes.
RIVER_NAMES = ("River", "Slough", "Channel")
def is_river(a):
    return a["k"] == "water" and (a.get("wt") in ("river", "canal", "oxbow", "stream") or any(w in a.get("n", "") for w in RIVER_NAMES))
def make_rivers():
    areas = load("r_areas.json.gz")
    img = Image.new("L", (GX, GZ), 0); dr = ImageDraw.Draw(img)
    for a in areas:
        if not is_river(a) or len(a["p"]) < 3 or a.get("line"): continue
        dr.polygon([((x - X0) / CELL, (z - Z0) / CELL) for x, z in a["p"]], fill=1)
        for h in a.get("holes", []):
            if len(h) >= 3: dr.polygon([((x - X0) / CELL, (z - Z0) / CELL) for x, z in h], fill=0)
    water = np.asarray(img) == 1
    # The big rivers (the Columbia, the Willamette) aren't in the extract as water at all: their outlines belong to
    # relations far bigger than it. But the survey flattens a river's surface (it reads 4.0 m all the way across the
    # Willamette downtown, the banks 10 m). So their water is found there: from each river's middle line, the flat
    # ground within half a metre of the river's height at the nearest point of its line, joined to the line, within
    # 2.5 km of it. Outlines that did come (water_edge) still stop the fill.
    BIG = ("River", "Channel", "Harbor", "Slough")
    line = np.zeros((GZ, GX), bool)
    for a in areas:
        if a["k"] != "river_line" or len(a["p"]) < 2 or not any(w in a.get("n", "") for w in BIG): continue
        p = a["p"]
        for (x0_, z0_), (x1_, z1_) in zip(p, p[1:]):
            m = max(1, int(math.hypot(x1_ - x0_, z1_ - z0_) / 8.0))
            for k in range(m + 1):
                i = int((x0_ + (x1_ - x0_) * k / m - X0) / CELL); j = int((z0_ + (z1_ - z0_) * k / m - Z0) / CELL)
                if 0 <= i < GX and 0 <= j < GZ: line[j, i] = True
    if not line.any():
        return water
    wall = Image.new("L", (GX, GZ), 0); dw = ImageDraw.Draw(wall)
    for a in areas:
        if a["k"] == "water_edge" and len(a["p"]) >= 2:
            dw.line([((x - X0) / CELL, (z - Z0) / CELL) for x, z in a["p"]], fill=1, width=2)
    wall = np.asarray(wall) == 1
    dist, (ji, ii) = ndimage.distance_transform_edt(~line, return_indices=True)
    level = RAW[ji, ii]
    gy, gxx = np.gradient(RAW, CELL)
    flat = (np.abs(RAW - level) < 0.5) & (np.hypot(gy, gxx) < 0.03) & (dist * CELL < 2500.0) & ~wall
    lab, n = ndimage.label(flat)
    keep = np.zeros(n + 1, bool); keep[np.unique(lab[line & flat])] = True; keep[0] = False
    big = keep[lab]
    big = ndimage.binary_closing(big, iterations=2) & (np.abs(RAW - level) < 0.8)
    say("river water found on the survey:", int(big.sum()), "cells; from areas:", int(water.sum()))
    # Falls and rapids: the survey's water isn't flat there, so the river would break. A box per falls (city "fill":
    # [x0, z0, x1, z1, below]) is water wherever it's lower than `below` and near the river's middle line.
    for x0_, z0_, x1_, z1_, below in city.C.get("fill", []):
        i0, i1 = int((x0_ - X0) / CELL), int((x1_ - X0) / CELL); j0, j1 = int((z0_ - Z0) / CELL), int((z1_ - Z0) / CELL)
        box = np.zeros_like(big); box[j0:j1, i0:i1] = True
        big |= box & (RAW < below) & (dist * CELL < 320.0)
        say("falls filled:", int((box & big).sum()), "cells")
    return water | big
SEA = cached("sea", make_sea if city.WATER == "coastline" else make_rivers)
say("sea cells", int(SEA.sum()), "of", SEA.size)


# ---------------------------------------------------------------- roads
def num(v, d):
    try: return float(str(v).split(";")[0].split()[0])
    except Exception: return d
LANES = {"motorway": 3, "trunk": 4, "primary": 4, "secondary": 4, "tertiary": 2, "residential": 2, "unclassified": 2,
         "living_street": 1, "service": 1, "motorway_link": 1, "trunk_link": 1, "primary_link": 1, "secondary_link": 1, "tertiary_link": 1,
         "pedestrian": 1, "footway": 1, "steps": 1, "path": 1, "track": 1}
LANE_W = {"motorway": 3.66, "motorway_link": 3.66, "trunk": 3.6, "trunk_link": 3.6}
KINDS = ["motorway", "motorway_link", "trunk", "trunk_link", "primary", "primary_link", "secondary", "secondary_link", "tertiary", "tertiary_link",
         "residential", "unclassified", "living_street", "service", "pedestrian", "footway", "steps", "path", "track"]
def width(r):
    k = r["k"]
    if "w" in r and num(r["w"], 0) > 1: return num(r["w"], 6)
    lanes = num(r.get("l"), LANES.get(k, 2))
    if k in ("pedestrian",): return 6.0
    if k in ("footway", "path", "track", "steps"): return 2.5
    if k == "service": return 4.0
    w = lanes * LANE_W.get(k, 3.3)
    if k == "motorway": return w + 2.4 + 0.6
    if k.endswith("_link"): return w + 2.4 + 1.2
    if k in ("primary", "secondary", "tertiary", "residential", "unclassified"):
        return w + (2.4 if r.get("o") in ("yes", "-1") else 4.8)
    return w

def densify(p, step):
    out = [p[0]]
    for a, b in zip(p, p[1:]):
        d = math.dist(a, b); n = max(1, int(math.ceil(d / step)))
        for k in range(1, n + 1): out.append([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n])
    return out

def layer_of(r):
    L = num(r.get("y"), None)
    if L is None:
        L = 1.0 if r.get("b", "no") != "no" else (-1.0 if r.get("t", "no") != "no" else 0.0)
    return L

DRIVE = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link",
         "residential","unclassified","living_street","service","pedestrian"}

def make_roads():
    src = load("r_roads.json.gz")
    if os.path.exists(os.path.join(SRC, "r_roads_construction.json.gz")):
        src += load("r_roads_construction.json.gz")  # mapped as being rebuilt (the Vincent Thomas Bridge's deck): drawn as built
    roads = []
    for r in src:
        xs_ = [q[0] for q in r["p"]]; zs_ = [q[1] for q in r["p"]]
        if max(xs_) < X0 - 30 or min(xs_) > X1 + 30 or max(zs_) < Z0 - 30 or min(zs_) > Z1 + 30: continue
        if r["k"] not in KINDS: continue
        if city.HAS is not None and not any(city.kept(q[0], q[1]) for q in r["p"]): continue  # beyond the outline
        roads.append(r)
    say("roads in the region", len(roads))
    # Junctions: sidewalks and lines stop at the kerb of the road met.
    at_point = {}
    for ri, r in enumerate(roads):
        if r["k"] not in DRIVE: continue
        for vi, q in enumerate(r["p"]):
            at_point.setdefault((round(q[0], 1), round(q[1], 1)), []).append((ri, vi))
    widths = [width(r) for r in roads]
    cuts_of = {}
    for here in at_point.values():
        if len(here) < 2: continue
        for ri, vi in here:
            others = [widths[o] / 2.0 for o, _ in here if o != ri]
            if others: cuts_of.setdefault(ri, []).append((vi, max(others)))
    del at_point
    out = []
    for ri, r in enumerate(roads):
        bridge = r.get("b", "no") != "no"; tunnel = r.get("t", "no") != "no"
        p = densify(r["p"], 10.0)
        a = np.array(p, np.float64)
        y = ground(a[:, 0], a[:, 1])
        if bridge or tunnel:
            s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(a, axis=0).T))])
            y = y[0] + (y[-1] - y[0]) * s / max(s[-1], 0.01)
        elif len(y) > 4:
            yp = np.pad(y, 1, mode="edge"); y = np.convolve(yp, np.ones(3) / 3, mode="valid")
        rec = {"k": r["k"], "w": round(widths[ri], 2), "p": a.astype(np.float32), "y": y.astype(np.float32),
               "l": int(num(r.get("l"), LANES.get(r["k"], 2))), "o": r.get("o", ""), "n": r.get("n", ""), "ref": r.get("r", ""),
               "b": bridge, "t": tunnel, "L": layer_of(r), "sf": r.get("sf", "")}
        if ri in cuts_of:
            orig = r["p"]; along = [0.0]
            for a_, b_ in zip(orig, orig[1:]): along.append(along[-1] + math.dist(a_, b_))
            rec["c"] = [v for vi, half in cuts_of[ri] for v in (round(along[vi], 1), round(half + 0.3, 1))]
        out.append(rec)
    return out
roads = cached("roads", make_roads)
say("roads", len(roads))

def make_rails():
    src = load("r_rails.json.gz")
    rails = []
    for r in src["rails"]:
        xs_ = [q[0] for q in r["p"]]; zs_ = [q[1] for q in r["p"]]
        if max(xs_) < X0 - 30 or min(xs_) > X1 + 30 or max(zs_) < Z0 - 30 or min(zs_) > Z1 + 30: continue
        if city.HAS is not None and not any(city.kept(q[0], q[1]) for q in r["p"]): continue
        if r.get("sv") in ("yard", "siding", "spur") and r["k"] == "rail" and not r.get("n"): continue
        a = np.array(densify(r["p"], 10.0), np.float64)
        y = ground(a[:, 0], a[:, 1])
        bridge = r.get("b", "no") != "no"; tunnel = r.get("t", "no") != "no" or r["k"] == "subway"
        if bridge or tunnel:
            s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(a, axis=0).T))]); y = y[0] + (y[-1] - y[0]) * s / max(s[-1], 0.01)
        rails.append({"k": r["k"], "n": r.get("n", ""), "p": a.astype(np.float32), "y": y.astype(np.float32), "b": bridge, "t": tunnel,
                      "L": layer_of(r), "id": r.get("id", 0), "ends": (tuple(np.round(r["p"][0], 1)), tuple(np.round(r["p"][-1], 1)))})
    return {"rails": rails, "routes": src["routes"]}
RAILS = cached("rails", make_rails)
say("rails", len(RAILS["rails"]), "routes", len(RAILS["routes"]))

# ---- bridges clear what they cross. The survey's ground has no bridges in it, so a bridge's deck is laid straight
# between its ends; where it crosses a road or a line on a lower layer it must be high enough over it (6.4 m a layer),
# so it's raised there, easing back down to its ends at no more than a 6% grade. Done lowest layer first.
def clear_bridges():
    segs = collections.defaultdict(list)  # 50 m cell -> (kind, index, seg), only near bridges
    things = [("r", i, r) for i, r in enumerate(roads)] + [("l", i, r) for i, r in enumerate(RAILS["rails"])]
    near = set()
    for kind, i, r in things:
        if not r["b"]: continue
        for q in r["p"]:
            ci, cj = int(q[0] // 50), int(q[1] // 50)
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1): near.add((ci + di, cj + dj))
    for kind, i, r in things:
        if r["t"] or (kind == "r" and r["k"] in ("footway", "steps", "path", "track")): continue
        p = r["p"]
        mid = (p[:-1] + p[1:]) / 2
        for s in range(len(p) - 1):
            key = (int(mid[s][0] // 50), int(mid[s][1] // 50))
            if key in near: segs[key].append((kind, i, s))
    raised = 0
    order = sorted([t for t in things if t[2]["b"]], key=lambda t: t[2]["L"])
    for kind, i, r in order:
        p = r["p"].astype(np.float64); y = r["y"].astype(np.float64)
        s_along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        need = y.copy()
        for s in range(len(p) - 1):
            a, b = p[s], p[s + 1]
            cx, cz = (a + b) / 2
            for gi in (-1, 0, 1):
                for gj in (-1, 0, 1):
                    for (k2, i2, s2) in segs.get((int(cx // 50) + gi, int(cz // 50) + gj), ()):
                        if k2 == kind and i2 == i: continue
                        o = roads[i2] if k2 == "r" else RAILS["rails"][i2]
                        if o["L"] >= r["L"]: continue
                        c, d = o["p"][s2].astype(np.float64), o["p"][s2 + 1].astype(np.float64)
                        den = (b[0] - a[0]) * (d[1] - c[1]) - (b[1] - a[1]) * (d[0] - c[0])
                        if abs(den) < 1e-9: continue
                        t = ((c[0] - a[0]) * (d[1] - c[1]) - (c[1] - a[1]) * (d[0] - c[0])) / den
                        u = ((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / den
                        if not (0 <= t <= 1 and 0 <= u <= 1): continue
                        low = float(o["y"][s2] + (o["y"][s2 + 1] - o["y"][s2]) * u)
                        req = low + 6.4 * max(1.0, r["L"] - o["L"])
                        at = s_along[s] + (s_along[s + 1] - s_along[s]) * t
                        need = np.maximum(need, req - np.abs(s_along - at) * 0.06)
        if (need > y + 0.3).any():
            r["y"] = need.astype(np.float32); raised += 1
    return raised
if "bridges_done" not in roads[0]:
    n_raised = clear_bridges()
    roads[0]["bridges_done"] = True
    with open(os.path.join(CACHE, "roads.pkl"), "wb") as f: pickle.dump(roads, f, protocol=4)
    say("bridges raised to clear what they cross:", n_raised)

# ---------------------------------------------------------------- the ground under the roads
# Graded flat across under every road at ground level, at the road's height (lesser roads first, so the greater win).
ORDER = {k: i for i, k in enumerate(["footway", "path", "track", "steps", "service", "living_street", "pedestrian", "residential", "unclassified",
         "tertiary_link", "tertiary", "secondary_link", "secondary", "primary_link", "primary", "trunk_link", "trunk", "motorway_link", "motorway"])}
def draw_roads_banded(target, sel, label):
    """For a region too big to draw whole (a county): draw roads' lines into `target` (a float32 grid on disk) a band of
    rows at a time, each band only the segments that reach it, in the same order as drawn whole."""
    BAND = 1024
    nb = (GZ + BAND - 1) // BAND
    per_band = [[] for _ in range(nb)]
    for order_i, i in enumerate(sel):
        r = roads[i]; p = r["p"]; y = r["y"]
        wpx = max(1, int(round((r["w"] + 2.0) / CELL)))
        for k in range(len(p) - 1):
            za, zb = (p[k][1] - Z0) / CELL, (p[k + 1][1] - Z0) / CELL
            lo, hi = min(za, zb) - wpx - 2, max(za, zb) + wpx + 2
            for b in range(max(int(lo // BAND), 0), min(int(hi // BAND), nb - 1) + 1):
                per_band[b].append((order_i, k, i, wpx))
    M = 32  # each band drawn with this many rows more either side, so a line isn't drawn differently at a band's edge
    for b in range(nb):
        j0, j1 = b * BAND, min((b + 1) * BAND, GZ)
        e0, e1 = max(j0 - M, 0), min(j1 + M, GZ)
        img = Image.fromarray(np.array(target[e0:e1], np.float32), mode="F"); dh = ImageDraw.Draw(img)
        segs = sorted(set(per_band[b]) | set(per_band[b - 1] if b > 0 and per_band[b - 1] is not None else []) |
                      set(per_band[b + 1] if b + 1 < nb else []), key=lambda t: (t[0], t[1]))
        for _, k, i, wpx in segs:
            r = roads[i]; p = r["p"]; y = r["y"]
            dh.line([((p[k][0] - X0) / CELL, (p[k][1] - Z0) / CELL - e0), ((p[k + 1][0] - X0) / CELL, (p[k + 1][1] - Z0) / CELL - e0)],
                    fill=float((y[k] + y[k + 1]) / 2), width=wpx)
        target[j0:j1] = np.asarray(img, np.float32)[j0 - e0:j0 - e0 + (j1 - j0)]
        if b > 0: per_band[b - 1] = None
    say(label, nb, "bands")

def make_graded():
    if GX * GZ >= BIG:
        out = np.lib.format.open_memmap(os.path.join(CACHE, "graded.npy"), "w+", np.float32, (GZ, GX))
        for j0 in range(0, GZ, 2048): out[j0:j0 + 2048] = RAW[j0:j0 + 2048]
        sel = [i for i in sorted(range(len(roads)), key=lambda i: ORDER.get(roads[i]["k"], 0))
               if not (roads[i]["b"] or roads[i]["t"] or roads[i]["k"] in ("footway", "path", "track", "steps"))]
        draw_roads_banded(out, sel, "ground graded under the roads in")
        return out
    hgt = Image.fromarray(RAW.copy(), mode="F")
    dh = ImageDraw.Draw(hgt)
    for r in sorted(roads, key=lambda r: ORDER.get(r["k"], 0)):
        if r["b"] or r["t"] or r["k"] in ("footway", "path", "track", "steps"): continue
        p = r["p"]; y = r["y"]
        wpx = max(1, int(round((r["w"] + 2.0) / CELL)))
        for s in range(len(p) - 1):
            a = ((p[s][0] - X0) / CELL, (p[s][1] - Z0) / CELL); b = ((p[s + 1][0] - X0) / CELL, (p[s + 1][1] - Z0) / CELL)
            dh.line([a, b], fill=float((y[s] + y[s + 1]) / 2), width=wpx)
    return np.asarray(hgt, np.float32).copy()
G = cached("graded", make_graded)
G[G < -500] = -30.0
# The shore: the survey's sea floor runs right up under the wharves and the beach's edge, so the land beside the sea
# would dip below it in lumps. Land within two cells of the sea is kept at least 1.5 m above it.
if city.WATER == "coastline":
    SHORE = ndimage.binary_dilation(SEA, iterations=2) & ~SEA
    G[SHORE] = np.maximum(G[SHORE], 1.5)
    G[SEA] = np.minimum(G[SEA], -0.4)
else:
    # A river's surface is the survey's own, a little below the banks it runs between.
    G[SEA] = np.minimum(G[SEA], RAW[SEA]) - 0.3

# ---------------------------------------------------------------- what covers the ground
COVER = {"urban": 0, "park": 1, "scrub": 2, "wood": 3, "golf": 4, "parking": 5, "water": 6, "cemetery": 7, "campus": 8, "industrial": 9, "pitch": 10,
         "sand": 11, "tarmac": 12, "slide": 13, "sea": 14, "farm": 17, "vineyard": 18, "desert": 19, "grove": 20, "earth": 21}  # (14 to 16: the sea, shallow to deep;
         # 20: a planted grove, its trees in rows, and 21: bare earth (a yard, a roadside), for a region drawn as it was when
         # the valleys were citrus: see city "groves")
KIND = {"park": "park", "grass": "park", "recreation_ground": "park", "garden": "park", "village_green": "park", "playground": "park", "meadow": "park",
        "nature_reserve": "scrub", "scrub": "scrub", "heath": "scrub", "grassland": "scrub", "bare_rock": "scrub", "cliff": "scrub", "wetland": "scrub",
        "wood": "wood", "forest": "wood", "orchard": "wood", "golf_course": "golf", "parking": "parking", "cemetery": "cemetery", "school": "campus",
        "university": "campus", "college": "campus", "hospital": "campus", "industrial": "industrial", "railway": "industrial", "port": "industrial",
        "brownfield": "industrial", "construction": "industrial", "landfill": "industrial", "quarry": "industrial", "military": "industrial",
        "pitch": "pitch", "stadium": "pitch", "track": "pitch", "sports_centre": "pitch", "beach": "sand", "sand": "sand",
        "apron": "tarmac", "runway": "tarmac", "taxiway": "tarmac", "helipad": "tarmac", "farmland": "farm", "farmyard": "farm",
        "vineyard": "vineyard", "grove": "grove"}
LAYER = ["grove", "farm", "vineyard", "campus", "industrial", "parking", "scrub", "wood", "park", "cemetery", "golf", "pitch", "sand", "tarmac"]
AREAS = load("r_areas.json.gz")
# The Portuguese Bend landslide: the ground that has been moving since 1956 (outline from the reserve's maps, simplified).
SLIDE = [((lon - LON0) * KX, -(lat - LAT0) * KZ) for lon, lat in city.SLIDE_LONLAT]
def make_cover():
    img = Image.new("L", (GX, GZ), 0); dr = ImageDraw.Draw(img)
    def poly(p): return [((x - X0) / CELL, (z - Z0) / CELL) for x, z in p]
    for want in LAYER:
        for a in AREAS:
            if KIND.get(a["k"]) != want: continue
            if a.get("line"): continue
            if len(a["p"]) >= 3:
                dr.polygon(poly(a["p"]), fill=COVER[want])
                for hole in a.get("holes", []):
                    if len(hole) >= 3: dr.polygon(poly(hole), fill=0)
    # Runways and taxiways drawn as lines at their width.
    for a in AREAS:
        if a["k"] in ("runway", "taxiway") and len(a["p"]) >= 2 and "holes" not in a and not (len(a["p"]) >= 4 and a["p"][0] == a["p"][-1]):
            wd = num(a.get("w"), 45.0 if a["k"] == "runway" else 23.0)
            dr.line(poly(a["p"]), fill=COVER["tarmac"], width=max(1, int(round(wd / CELL))))
    cover = np.asarray(img).copy()
    if city.GROVES:
        # A valley of groves (the Arroyo Avenue corridor as it might have stood in 1931): a rule, not a survey. Ground the
        # map leaves bare, outside the yard round a building, is a grove where the land lies flat enough to plant, in lots
        # of ten acres, some of them open field by lot; and the country's own (scrub) on the hills. "Flat" is judged over
        # about 70 m, so today's terraced hillsides still read as hills.
        g = city.GROVES
        lay = ndimage.uniform_filter(np.asarray(RAW, np.float32), int(g.get("over", 72.0) / CELL) | 1)
        gy, gxx = np.gradient(lay, CELL)
        flat = np.hypot(gy, gxx) < float(g.get("slope", 0.10))
        del lay, gy, gxx
        yard = np.zeros((GZ, GX), bool)
        bxy = np.load(os.path.join(SRC, "r_bld.npz"))["xy"].reshape(-1, 2)
        bi = np.round((bxy[:, 0] - X0) / CELL).astype(np.int64); bj = np.round((bxy[:, 1] - Z0) / CELL).astype(np.int64)
        ok = (bi >= 0) & (bi < GX) & (bj >= 0) & (bj < GZ); yard[bj[ok], bi[ok]] = True
        yard = ndimage.binary_dilation(yard, iterations=max(1, int(round(float(g.get("yard", 30.0)) / CELL))))
        lot = float(g.get("lot", 201.168))  # 660 ft: a ten-acre lot's side
        lx = np.floor((X0 + np.arange(GX) * CELL) / lot).astype(np.int64); lz = np.floor((Z0 + np.arange(GZ) * CELL) / lot).astype(np.int64)
        roll = ((lx[None, :] * 73856093) ^ (lz[:, None] * 19349663)) % 1000
        field = roll >= int(1000 * float(g.get("planted", 0.8)))
        bare = (cover == 0) & ~yard
        earth = COVER[g.get("bare", "urban")]  # what a yard and a roadside are: the city's ground, or bare earth
        cover[(cover == 0) & yard] = earth
        cover[bare & flat & ~field] = COVER["grove"]
        cover[bare & flat & field] = COVER[g.get("fallow", "farm")]
        cover[bare & ~flat] = COVER[city.WILD or "scrub"]
        # The trees stand back from the roads: a strip of bare ground each side.
        strip = Image.new("L", (GX, GZ), 0); ds = ImageDraw.Draw(strip)
        for r in roads:
            if r["k"] in ("footway", "path", "steps"): continue
            ds.line([((x - X0) / CELL + 0.5, (z - Z0) / CELL + 0.5) for x, z in r["p"]], fill=1,  # (a pixel's middle is its grid point)
                    width=max(3, int(math.ceil((r["w"] + float(g.get("verge", 9.0))) / CELL))))
        strip = np.asarray(strip) == 1
        cover[strip & ((cover == COVER["grove"]) | (bare & flat & field))] = earth
        del strip
        say("groves: planted", int((cover == COVER["grove"]).sum()), "cells; left open", int((bare & flat & field).sum()), "; hills", int((bare & ~flat).sum()),
            "; yards and roadsides", int((cover == earth).sum()))
    if city.WILD:
        # Ground the map doesn't cover, away from any building or street, is the country's own (Portland's fields,
        # Los Angeles County's chaparral and desert), not the city's: anything more than about 130 m from both.
        F = 16  # on a 128 m grid
        dev = np.zeros(((GZ + F - 1) // F, (GX + F - 1) // F), bool)
        bxy = np.load(os.path.join(SRC, "r_bld.npz"))["xy"].reshape(-1, 2)
        bi = ((bxy[:, 0] - X0) / (CELL * F)).astype(np.int64); bj = ((bxy[:, 1] - Z0) / (CELL * F)).astype(np.int64)
        ok = (bi >= 0) & (bi < dev.shape[1]) & (bj >= 0) & (bj < dev.shape[0]); dev[bj[ok], bi[ok]] = True
        for r in roads:
            if r["k"] in ("footway", "path", "track", "steps", "motorway", "motorway_link", "trunk"): continue
            q = r["p"]; qi = ((q[:, 0] - X0) / (CELL * F)).astype(np.int64); qj = ((q[:, 1] - Z0) / (CELL * F)).astype(np.int64)
            ok = (qi >= 0) & (qi < dev.shape[1]) & (qj >= 0) & (qj < dev.shape[0]); dev[qj[ok], qi[ok]] = True
        dev = ndimage.binary_dilation(dev, iterations=1)
        cols = np.arange(GX) // F
        for j0 in range(0, GZ, 2048):
            j1 = min(j0 + 2048, GZ)
            near = dev[np.arange(j0, j1) // F][:, cols]
            band = cover[j0:j1]
            band[(band == 0) & ~near] = COVER[city.WILD]
    if city.DESERT:
        # The desert (Los Angeles County's Antelope Valley, the Mojave's edge): there the country's own ground, and the
        # scrub the map marks, are desert; and so is unmapped ground by a road but away from buildings (the valley's
        # roads run a mile apart across open desert). On a 128 m grid, like the above.
        F = 16
        im = Image.new("L", ((GX + F - 1) // F, (GZ + F - 1) // F), 0)
        ImageDraw.Draw(im).polygon([(((lon - LON0) * KX - X0) / (CELL * F), (-(lat - LAT0) * KZ - Z0) / (CELL * F)) for lon, lat in city.DESERT], fill=1)
        dz = np.asarray(im) == 1
        built = np.zeros(dz.shape, bool)
        bxy = np.load(os.path.join(SRC, "r_bld.npz"))["xy"].reshape(-1, 2)
        bi = ((bxy[:, 0] - X0) / (CELL * F)).astype(np.int64); bj = ((bxy[:, 1] - Z0) / (CELL * F)).astype(np.int64)
        ok = (bi >= 0) & (bi < built.shape[1]) & (bj >= 0) & (bj < built.shape[0]); built[bj[ok], bi[ok]] = True
        built = ndimage.binary_dilation(built, iterations=1)
        cols = np.arange(GX) // F
        wild = COVER[city.WILD] if city.WILD else COVER["scrub"]
        for j0 in range(0, GZ, 2048):
            j1 = min(j0 + 2048, GZ)
            rows = np.arange(j0, j1) // F
            inside = dz[rows][:, cols]
            near = built[rows][:, cols]
            band = cover[j0:j1]
            band[inside & ((band == wild) | (band == COVER["scrub"]) | ((band == 0) & ~near))] = COVER["desert"]
    for j0 in range(0, GZ, 2048):
        a0, a1 = max(j0 - 1, 0), min(j0 + 2049, GZ)  # a row either side, for the slope at the band's edges
        gy, gxx = np.gradient(np.asarray(RAW[a0:a1], np.float32), CELL)
        steep = (np.hypot(gy, gxx) > 0.22)[j0 - a0:j0 - a0 + min(2048, GZ - j0)]
        band = cover[j0:j0 + 2048]
        band[(band == 0) & steep] = COVER["scrub"]
    if SLIDE:
        s_img = Image.new("L", (GX, GZ), 0); ImageDraw.Draw(s_img).polygon(poly(SLIDE), fill=1)
        cover[(np.asarray(s_img) == 1) & ~SEA] = COVER["slide"]
    return cover
cover = cached("cover", make_cover)
cover[SEA] = COVER["sea"]

# Lakes, reservoirs, the river: each a flat surface a little below the ground at its edge. (Not the sea.)
waters = []
for w in AREAS:
    if w["k"] != "water" or len(w["p"]) < 3: continue
    p = np.array(w["p"])
    if p[:, 0].max() < X0 or p[:, 0].min() > X1 or p[:, 1].max() < Z0 or p[:, 1].min() > Z1: continue
    c = p.mean(axis=0)
    if not any(city.kept(x, z) for x, z in p[::max(1, len(p) // 16)]): continue  # beyond the region's outline
    ci, cj = int(np.clip((c[0] - X0) / CELL, 0, GX - 1)), int(np.clip((c[1] - Z0) / CELL, 0, GZ - 1))
    if SEA[cj, ci] or (city.WATER == "rivers" and is_river(w)): continue
    lv = ground(p[:, 0], p[:, 1])
    level = float(np.percentile(lv, 10)) - 0.6
    waters.append({"n": w.get("n", ""), "p": [round(float(v), 1) for q in w["p"] for v in q], "y": round(level, 2),
                   "holes": [[round(float(v), 1) for q in h for v in q] for h in w.get("holes", []) if len(h) >= 3]})
say("lakes", len(waters))

# ---------------------------------------------------------------- buildings
B = np.load(os.path.join(SRC, "r_bld.npz"))
BXY = B["xy"].reshape(-1, 2); BOFF = B["off"]; NB = len(BOFF) - 1
BATTR = json.load(gzip.open(os.path.join(SRC, "r_bld_names.json.gz")))
BNAME = BATTR["names"]
BPART = B["part"]
cnt = np.diff(BOFF)
sums = np.add.reduceat(BXY, BOFF[:-1], axis=0)
BC = sums / cnt[:, None]
BX0 = np.minimum.reduceat(BXY[:, 0], BOFF[:-1]); BX1 = np.maximum.reduceat(BXY[:, 0], BOFF[:-1])
BZ0 = np.minimum.reduceat(BXY[:, 1], BOFF[:-1]); BZ1 = np.maximum.reduceat(BXY[:, 1], BOFF[:-1])
say("buildings", NB, "parts", int(BPART.sum()))
def bpoly(i): return BXY[BOFF[i]:BOFF[i + 1]]

def inside(pt, poly):
    x, z = pt; c = False; n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]; x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1: c = not c
    return c
def area(p):
    p = np.asarray(p, np.float64)
    return 0.5 * abs(float(np.dot(p[:, 0], np.roll(p[:, 1], -1)) - np.dot(p[:, 1], np.roll(p[:, 0], -1))))

# An outline whose parts are mapped isn't drawn itself (the parts are the building); its parts stand on its ground.
def make_parents():
    parts = np.nonzero(BPART == 1)[0]
    outl = np.nonzero(BPART == 0)[0]
    grid = collections.defaultdict(list)
    for i in parts: grid[(int(BC[i, 0] // 100), int(BC[i, 1] // 100))].append(i)
    has_parts = np.zeros(NB, bool); parent = np.full(NB, -1, np.int64); parent_area = np.zeros(NB)
    big = outl[(BX1[outl] - BX0[outl]) > 4]
    for o in big:
        cands = []
        for gi in range(int(BX0[o] // 100), int(BX1[o] // 100) + 1):
            for gj in range(int(BZ0[o] // 100), int(BZ1[o] // 100) + 1):
                cands.extend(grid.get((gi, gj), ()))
        if not cands: continue
        poly = bpoly(o); ao = None
        for p_ in cands:
            if BX0[o] <= BC[p_, 0] <= BX1[o] and BZ0[o] <= BC[p_, 1] <= BZ1[o] and inside(BC[p_], poly):
                has_parts[o] = True
                if ao is None: ao = area(poly)
                if parent[p_] < 0 or ao > parent_area[p_]:
                    parent[p_] = o; parent_area[p_] = ao
    return has_parts, parent
HAS_PARTS, PARENT = cached("parents", make_parents)

# ---------------------------------------------------------------- landmarks (see landmarks_region.py)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib.util
_spec = importlib.util.spec_from_file_location("landmarks_city", city.LANDMARKS)
LMR = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(LMR)
ctx = dict(G=G, RAW=RAW, SEA=SEA, ground=ground, roads=roads, AREAS=AREAS, BXY=BXY, BOFF=BOFF, BC=BC, BX0=BX0, BX1=BX1, BZ0=BZ0, BZ1=BZ1,
           BNAME=BNAME, BPART=BPART, BATTR=BATTR, bpoly=bpoly, inside=inside, area=area, num=num, X0=X0, Z0=Z0, CELL=CELL, GX=GX, GZ=GZ,
           B_h=B["h"], lonlat=lonlat, LON0=LON0, LAT0=LAT0, KX=KX, KZ=KZ, POINTS=load("r_points.json.gz"), SLIDE=SLIDE, cover=cover, COVER=COVER,
           RAILS=RAILS["rails"])
LM = LMR.build(ctx)
landmarks = LM["landmarks"]; drop_polys = LM["drop"]; RECOLOUR = LM["recolour"]; STYLE_AREAS = LM["styles"]; SKIP_NAMES = LM["skip"]
say("landmarks", len(landmarks))

# ---------------------------------------------------------------- where ways meet, one height (heights.py, 19 Dec)
# Bridges were laid between their ends and raised to clear what they cross or to their real height; the roads leading
# onto them stayed on the ground, so a drive could leap metres from one point to the next. Every place ways meet is made
# one height and the lift carried back along the approaches at no more than 6% (4% for rail); the ground under a lifted
# road is graded up to it. And nothing drivable is under the sea (the survey's harbour floor runs under the wharves).
import heights as HJ
for r in roads:
    if not r["t"] and float(r["y"].min()) < 0.5:
        r["y"] = np.maximum(r["y"], 0.5).astype(np.float32)
say("steps where ways meet, before:", HJ.report(roads))
eased = HJ.ease(roads, 0.06, kinds=("motorway", "motorway_link", "trunk", "trunk_link"))
say("bridge decks and freeways eased where they stepped:", len(eased))
lifted, worst = HJ.join(roads, grade=0.06)
lifted = sorted(set(lifted) | set(eased))
say("ways lifted to meet:", len(lifted), "; largest step left", round(worst, 2), "; after:", HJ.report(roads))
r_lifted, r_worst = HJ.join(RAILS["rails"], grade=0.04, skip=())
say("rail ways lifted:", len(r_lifted), "; largest step left", round(r_worst, 2))
_regrade = sorted([i for i in lifted if not roads[i]["b"] and not roads[i]["t"] and roads[i]["k"] not in ("footway", "path", "track", "steps")],
                  key=lambda i: ORDER.get(roads[i]["k"], 0))
if GX * GZ >= BIG:
    draw_roads_banded(G, _regrade, "ground regraded under lifted roads in")
else:
    _img = Image.fromarray(G, mode="F"); _dh = ImageDraw.Draw(_img)
    for i in _regrade:
        r = roads[i]; p = r["p"]; y = r["y"]
        wpx = max(1, int(round((r["w"] + 2.0) / CELL)))
        for k in range(len(p) - 1):
            _dh.line([((p[k][0] - X0) / CELL, (p[k][1] - Z0) / CELL), ((p[k + 1][0] - X0) / CELL, (p[k + 1][1] - Z0) / CELL)],
                     fill=float((y[k] + y[k + 1]) / 2), width=wpx)
    G[:] = np.asarray(_img, np.float32)
    del _img, _dh
for lm in (landmarks if not hasattr(LMR, "after_join") else []):
    if lm["kind"] in ("arches", "suspension", "cablestay"):
        line = LMR.deck_line(roads, np.array(lm["p"], np.float64).reshape(-1, 2), lm["lateral"], lm.get("span"))
        if line: lm.update(line)
        if lm["kind"] == "arches":
            lm["path"] = LMR.deck_path(roads, np.array(lm["p"], np.float64).reshape(-1, 2))
            lm["rises"] = LMR.arch_rises(lm, roads, AREAS, inside)
if hasattr(LMR, "after_join"):  # a city's landmarks module that places its bridges itself, once the heights are settled
    LMR.after_join(landmarks, roads, AREAS, inside, ctx)

# ---------------------------------------------------------------- each building's shape and look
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
PALETTE = [(0.86, 0.82, 0.74), (0.92, 0.9, 0.85), (0.8, 0.72, 0.62), (0.75, 0.68, 0.6), (0.9, 0.86, 0.78), (0.7, 0.66, 0.62), (0.82, 0.78, 0.72), (0.66, 0.6, 0.55)]
TOWER = [(0.55, 0.62, 0.68), (0.62, 0.66, 0.7), (0.45, 0.52, 0.58), (0.7, 0.7, 0.68), (0.5, 0.55, 0.52)]
MATERIAL = {"glass": (0.5, 0.62, 0.7), "mirror": (0.45, 0.5, 0.52), "metal": (0.8, 0.81, 0.83), "brick": (0.62, 0.36, 0.28), "concrete": (0.72, 0.71, 0.68),
            "stone": (0.8, 0.76, 0.68), "plaster": (0.9, 0.87, 0.8), "stucco": (0.9, 0.87, 0.8)}
TILE_ROOF = (0.66, 0.34, 0.24); SHINGLE = (0.42, 0.4, 0.38)

# Main streets on a 20 m grid: a low building along one has shopfronts.
main_cells = set()
for r in roads:
    if r["k"] in ("primary", "secondary", "trunk"):
        for x_, z_ in r["p"]: main_cells.add((int(x_ // 20), int(z_ // 20)))
def near_main(c):
    i, j = int(c[0] // 20), int(c[1] // 20)
    return any((i + di, j + dj) in main_cells for di in (-1, 0, 1) for dj in (-1, 0, 1))

def simplify(p, tol=0.5):
    if len(p) <= 6: return p
    def rdp(pts):
        if len(pts) < 3: return pts
        a, b = pts[0], pts[-1]; ab = b - a; L = math.hypot(*ab)
        if L < 1e-6: d = np.hypot(*(pts[1:-1] - a).T)
        else: d = np.abs(ab[0] * (pts[1:-1, 1] - a[1]) - ab[1] * (pts[1:-1, 0] - a[0])) / L
        i = int(np.argmax(d)) + 1
        if d[i - 1] > tol: return np.vstack([rdp(pts[:i + 1])[:-1], rdp(pts[i:])])
        return np.vstack([pts[0], pts[-1]])
    q = rdp(np.vstack([p, p[:1]]))[:-1]
    return q if len(q) >= 3 else p

STYLE_OF = np.full(NB, -1, np.int64)
for si in range(len(STYLE_AREAS) - 1, -1, -1):
    x0_, z0_, x1_, z1_ = STYLE_AREAS[si]["box"]
    for i in np.nonzero((BC[:, 0] >= x0_) & (BC[:, 0] <= x1_) & (BC[:, 1] >= z0_) & (BC[:, 1] <= z1_))[0]:
        if inside(BC[i], STYLE_AREAS[si]["poly"]): STYLE_OF[i] = si
DROPPED = np.zeros(NB, bool)
for dp in drop_polys:
    pa = np.array(dp)
    for i in np.nonzero((BC[:, 0] >= pa[:, 0].min() - 5) & (BC[:, 0] <= pa[:, 0].max() + 5) & (BC[:, 1] >= pa[:, 1].min() - 5) & (BC[:, 1] <= pa[:, 1].max() + 5))[0]:
        if inside(BC[i], dp): DROPPED[i] = True
say("styled", int((STYLE_OF >= 0).sum()), "dropped for landmarks", int(DROPPED.sum()))
BNUM = {k: B[k] for k in ("h", "v", "mh", "mv", "rh", "rl")}
# Buildings on a pier over the sea stand on its deck (the Santa Monica Pier's is 7.5 m up; others 4 m).
PIER_BASE = np.full(NB, np.nan)
for a in AREAS:
    if a["k"] != "pier" or a.get("line") or len(a["p"]) < 3: continue
    pa = np.array(a["p"], np.float64); c = pa.mean(axis=0)
    ci, cj = int((c[0] - X0) / CELL), int((c[1] - Z0) / CELL)
    if not (0 <= ci < GX and 0 <= cj < GZ and SEA[cj, ci]): continue
    deck = 7.5 if a.get("n") == "Santa Monica Pier" else 4.0
    for i in np.nonzero((BC[:, 0] >= pa[:, 0].min()) & (BC[:, 0] <= pa[:, 0].max()) & (BC[:, 1] >= pa[:, 1].min()) & (BC[:, 1] <= pa[:, 1].max()))[0]:
        if inside(BC[i], pa): PIER_BASE[i] = deck
say("buildings on piers", int(np.isfinite(PIER_BASE).sum()))
def kind_guess(kk, h, a):
    """A house or a small building, whose walls take the city's own colours (painted siding in Portland)."""
    return h < 15 and a < 1500
def make_buildings():
    per_sq = collections.defaultdict(list)
    towers = []
    for i in range(NB):
        if HAS_PARTS[i]: continue
        c = BC[i]
        if not (X0 <= c[0] < X1 and Z0 <= c[1] < Z1): continue
        if not city.kept(c[0], c[1]): continue  # beyond the region's outline (a county's line)
        nm = BNAME[i]
        if nm in SKIP_NAMES: continue
        if DROPPED[i]: continue
        p = simplify(bpoly(i).astype(np.float64))
        a = area(p)
        if a < 6: continue
        h = float(BNUM["h"][i]); lv = float(BNUM["v"][i])
        if not h > 0:
            h = lv * 3.4 + 1.0 if lv > 0 else (4.5 if a < 180 else 6.5 if a < 500 else 9.0 if a < 3000 else 12.0)
        mh = float(BNUM["mh"][i]) if BNUM["mh"][i] > 0 else (float(BNUM["mv"][i]) * 3.4 if BNUM["mv"][i] > 0 else 0.0)
        rs = ROOF.get(BATTR["rs"][i].lower(), 0)
        rh = float(BNUM["rh"][i]) if BNUM["rh"][i] > 0 else (float(BNUM["rl"][i]) * 3.0 if BNUM["rl"][i] > 0 else 0.0)
        kk = BATTR["k"][i].lower()
        house = kk in ("house", "detached", "bungalow", "semidetached_house", "terrace", "cabin") or (kk in ("residential", "yes") and h < 9 and a < 300)
        st = STYLE_AREAS[STYLE_OF[i]] if STYLE_OF[i] >= 0 else None
        # Houses get a pitched roof where the map gives none: hipped, tile or shingle.
        if rs == 0 and house and a < 900 and not BPART[i]:
            rs = 1; h = max(h, 6.0); rh = min(3.2, 1.2 + math.sqrt(a) * 0.12)
        if rs and rh <= 0: rh = min(h - mh, 3.0 if a < 500 else 6.0)
        h = LM["height_fix"](i, nm, c, h, BPART[i])
        host = PARENT[i] if PARENT[i] >= 0 else i
        hp = bpoly(host)
        base = float(ground(hp[:, 0], hp[:, 1], G).min())
        if np.isfinite(PIER_BASE[i]): base = float(PIER_BASE[i])
        seed = (int(c[0] * 7) ^ int(c[1] * 13)) & 0xffff
        col = RECOLOUR.get(nm) or colour(BATTR["c"][i]) or MATERIAL.get(BATTR["mat"][i].lower()) or None
        rcol = colour(BATTR["rc"][i])
        if st is not None:
            if col is None and (h < 40 or st.get("towers")): col = st["wall"][seed % len(st["wall"])]
            if rcol is None and st.get("roof"): rcol = st["roof"]
            if st.get("pitch") and rs == 0 and a < st.get("pitch_max", 3000) and h < 25 and not BPART[i]:
                rs = 1; rh = min(4.0, 1.5 + math.sqrt(a) * 0.08)
        if col is None: col = TOWER[seed % len(TOWER)] if h > 30 else (city.WALLS[seed % len(city.WALLS)] if city.WALLS and kind_guess(kk, h, a) else PALETTE[seed % len(PALETTE)])
        if rcol is None and rs == 1 and h < 15: rcol = (city.ROOFS[(seed >> 3) % len(city.ROOFS)] if city.ROOFS else (TILE_ROOF if seed % 3 else SHINGLE))
        col = LM["colour_fix"](i, nm, c, h, col)
        if kk in ("garage", "garages", "parking", "shed", "roof", "carport", "hut", "tank", "storage_tank", "silo", "service", "transformer_tower", "grandstand", "stadium"): kind = 0
        elif house: kind = 1
        elif h >= 40 or (kk in ("office", "commercial") and h >= 15): kind = 3
        elif kk in ("retail", "supermarket", "kiosk") or (kk in ("commercial", "yes") and h < 25 and near_main(c)): kind = 2
        elif kk in ("apartments", "residential", "hotel", "dormitory") or h >= 8: kind = 4
        elif kk in ("industrial", "warehouse", "manufacture"): kind = 0
        else: kind = 1
        ci = int((c[0] - X0) // SQ) + int((c[1] - Z0) // SQ) * NX
        rec = (p.astype(np.float32), base, h, pack(col), mh, rs, rh, pack(rcol) if rcol else -1, kind, ci)
        if h > 40.0: towers.append(rec)
        else: per_sq[ci].append(rec)
        if i % 200000 == 0: say("  buildings", i)
    return dict(per_sq), towers
PER_SQ, TOWERS = cached("buildings", make_buildings)
say("towers", len(TOWERS))

# Pools, by square.
POOLS = collections.defaultdict(list)
for a in AREAS:
    if a["k"] != "pool" or len(a["p"]) < 3: continue
    p = np.array(a["p"])
    c = p.mean(axis=0)
    if not (X0 <= c[0] < X1 and Z0 <= c[1] < Z1): continue
    p = simplify(p.astype(np.float64), 0.3)
    y = float(ground(p[:, 0], p[:, 1], G).min())
    POOLS[int((c[0] - X0) // SQ) + int((c[1] - Z0) // SQ) * NX].append((p.astype(np.float32), y))

# ---------------------------------------------------------------- write
os.makedirs(os.path.join(OUT, "tiles"), exist_ok=True)
def put_gz(path, data):
    """Writes a gzipped file only if its contents changed, with no timestamp inside, so a rebuild that changes nothing in
    a square leaves its file exactly as it was."""
    if isinstance(data, str): data = data.encode()
    if os.path.exists(path):
        try:
            if gzip.decompress(open(path, "rb").read()) == data: return False
        except OSError: pass
    with open(path, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0) as f: f.write(data)
    return True
def wgz(name, data): put_gz(os.path.join(OUT, name), data)

def bld_bytes(recs, ox, oz, rel):
    """Buildings: count, vertex count, then per building 11 int32 (first vertex, vertex count, base cm, height cm, colour,
    square, min height cm, roof shape, roof height cm, roof colour, kind), then the vertices: int16 decimetres from the
    square's corner (rel) or float32 metres (not rel)."""
    meta = []; vx = []
    for (p, base, h, col, mh, rs, rh, rcol, kind, ci) in recs:
        meta += [len(vx) // 2, len(p), int(round(base * 100)), int(round(h * 100)), col, ci, int(round(mh * 100)), rs, int(round(rh * 100)), rcol, kind]
        for q in p: vx += [float(q[0]), float(q[1])]
    head = struct.pack("<ii", len(recs), len(vx) // 2)
    v = np.array(vx, np.float64).reshape(-1, 2)
    if rel:
        v = np.round((v - [ox, oz]) * 10).clip(-32768, 32767).astype("<i2")
    else:
        v = v.astype("<f4")
    return head + np.array(meta, "<i4").tobytes() + v.tobytes()

# The ground, everywhere, in decimetres, and what covers it. The sea is flat at 0.3 m below the datum, its depth
# kept as its cover (14 shallow, 15, 16 deep) for its colour.
if GX * GZ >= BIG:
    Gdm = np.lib.format.open_memmap(os.path.join(CACHE, "out_h.npy"), "w+", "<i2", (GZ, GX))
    cv = np.lib.format.open_memmap(os.path.join(CACHE, "out_c.npy"), "w+", np.uint8, (GZ, GX))
else:
    Gdm = np.zeros((GZ, GX), "<i2"); cv = np.zeros((GZ, GX), np.uint8)
BAND = 512 if GX * GZ >= BIG else 2048
for j0 in range(0, GZ, BAND):
    j1 = min(j0 + BAND, GZ)
    Gs = np.array(G[j0:j1], np.float32); sea = np.asarray(SEA[j0:j1])
    if city.WATER == "coastline": Gs[sea] = -0.3
    Gdm[j0:j1] = np.round(Gs * 10).clip(-32768, 32767).astype("<i2")
    c = np.array(cover[j0:j1], np.uint8)
    depth = -np.asarray(RAW[j0:j1])
    if city.WATER == "coastline":
        c[sea] = np.where(depth[sea] < 6, 14, np.where(depth[sea] < 25, 15, 16)).astype(np.uint8)
    else:
        c[sea] = 15  # a river's middle depth colour
    cv[j0:j1] = c
# Lakes and reservoirs: the survey reads their surface, flattened, and its water would hide the lake drawn a little below
# the shore (Silver Lake, Castaic, Hagg Lake were dry flats). So the ground within each, a cell in from its shore, is let
# down half a metre below its water, and coloured as water (for the far ground).
for w in waters:
    pa = (np.array(w["p"], np.float64).reshape(-1, 2) - [X0, Z0]) / CELL
    i0, j0 = max(int(pa[:, 0].min()) - 1, 0), max(int(pa[:, 1].min()) - 1, 0)
    i1, j1 = min(int(pa[:, 0].max()) + 2, GX), min(int(pa[:, 1].max()) + 2, GZ)
    if i1 - i0 < 3 or j1 - j0 < 3: continue
    im = Image.new("L", (i1 - i0, j1 - j0), 0); d2 = ImageDraw.Draw(im)
    d2.polygon([(x - i0, z - j0) for x, z in pa], fill=1)
    for h in w["holes"]:
        hp = (np.array(h, np.float64).reshape(-1, 2) - [X0, Z0]) / CELL
        d2.polygon([(x - i0, z - j0) for x, z in hp], fill=0)
    m = ndimage.binary_erosion(np.asarray(im) == 1, iterations=1) & ~np.asarray(SEA[j0:j1, i0:i1])  # (not the sea, or a river)
    if not m.any(): continue
    sub = np.array(Gdm[j0:j1, i0:i1]); sc = np.array(cv[j0:j1, i0:i1])
    sub[m] = np.minimum(sub[m], int(round((w["y"] - 0.5) * 10)))
    sc[m] = COVER["water"]
    Gdm[j0:j1, i0:i1] = sub; cv[j0:j1, i0:i1] = sc
import ground_tiles
say("ground squares written:", ground_tiles.write(OUT, Gdm, cv, X0, Z0, CELL, SQ, NX, NZ, getattr(city, "HAS", None)))
# Each square's buildings and pools.
for k in range(NX * NZ):
    i, j = k % NX, k // NX
    ox, oz = X0 + i * SQ, Z0 + j * SQ
    if city.HAS is not None and not city.HAS[j, i]:
        stale = os.path.join(OUT, "tiles", "t%d.bin.gz" % k)
        if os.path.exists(stale): os.remove(stale)
        continue  # beyond the region's outline: no file (the scene takes it as empty)
    pools = POOLS.get(k, [])
    pb = struct.pack("<i", len(pools)) + b"".join(struct.pack("<if", len(p), y) + p.astype("<f4").tobytes() for p, y in pools)
    data = struct.pack("<4siff", b"LAT2", k, ox, oz) + bld_bytes(PER_SQ.get(k, []), ox, oz, True) + pb
    put_gz(os.path.join(OUT, "tiles", "t%d.bin.gz" % k), data)
say("tiles written")
del PER_SQ, POOLS  # (a county's buildings, square by square, are a few GB held: let them go before the network)
gc.collect()
wgz("towers.bin.gz", bld_bytes(TOWERS, 0, 0, False))

# ---- the road network
SLIDE_A = np.array(SLIDE) if SLIDE else np.zeros((1, 2)); SL_BOX = (SLIDE_A[:, 0].min(), SLIDE_A[:, 0].max(), SLIDE_A[:, 1].min(), SLIDE_A[:, 1].max())
def on_slide(p):
    if not SLIDE: return False
    if p[:, 0].max() < SL_BOX[0] or p[:, 0].min() > SL_BOX[1] or p[:, 1].max() < SL_BOX[2] or p[:, 1].min() > SL_BOX[3]: return False
    return any(inside(q, SLIDE) for q in p[::3])
names = [""]; name_ix = {"": 0}
def nix(s):
    if s not in name_ix: name_ix[s] = len(names); names.append(s)
    return name_ix[s]
rkind = []; rw = []; rl = []; ro = []; rf = []; rn = []; rref = []; poff = [0]; coff = [0]
P = []; Y = []; C = []
for r in roads:
    rkind.append(KINDS.index(r["k"])); rw.append(r["w"]); rl.append(r["l"])
    ro.append(1 if r["o"] == "yes" else (-1 if r["o"] == "-1" else 0))
    rf.append((1 if r["b"] else 0) | (2 if r["t"] else 0) | (4 if on_slide(r["p"]) else 0))
    rn.append(nix(r["n"])); rref.append(nix(r["ref"]))
    P.append(r["p"]); Y.append(r["y"]); poff.append(poff[-1] + len(r["p"]))
    cc = r.get("c", []); C.append(np.array(cc, np.float32)); coff.append(coff[-1] + len(cc) // 2)
P = np.concatenate(P).astype("<f4"); Y = np.concatenate(Y).astype("<f4"); C = np.concatenate(C).astype("<f4") if C else np.zeros(0, "<f4")
# Which squares each road runs through: [road, from point, to point] by square.
runs = collections.defaultdict(list)
for ri, r in enumerate(roads):
    p = r["p"]; mid = (p[:-1] + p[1:]) / 2
    sq = (np.clip(((mid[:, 0] - X0) // SQ), 0, NX - 1) + np.clip(((mid[:, 1] - Z0) // SQ), 0, NZ - 1) * NX).astype(np.int64)
    start = 0
    for s in range(1, len(sq) + 1):
        if s == len(sq) or sq[s] != sq[start]:
            runs[int(sq[start])].append((ri, start, s)); start = s
run_off = [0]; run_flat = []
for k in range(NX * NZ):
    for t in runs.get(k, []): run_flat += list(t)
    run_off.append(len(run_flat) // 3)
# Where road ends meet (for traffic): roads cars drive on, by the point their ends share.
CAR = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link","residential","unclassified","living_street"}
ends = collections.defaultdict(list)
for ri, r in enumerate(roads):
    if r["k"] not in CAR or r["t"]: continue
    for side in (0, 1):
        q = r["p"][-1] if side else r["p"][0]
        ends[(round(float(q[0]) * 2), round(float(q[1]) * 2))].append(ri * 2 + side)
end_off = np.zeros(len(roads) * 2 + 1, np.int64); end_lists = [[] for _ in range(len(roads) * 2)]
for here in ends.values():
    for e in here: end_lists[e] = here
flat_ends = []
for e in range(len(roads) * 2):
    end_off[e] = len(flat_ends); flat_ends += end_lists[e]
end_off[-1] = len(flat_ends)
# Signals: where three or more road ends meet and one is a main street (not at freeway ramps).
MAIN = {"primary", "secondary", "trunk"}
signals = []; sig_of = np.full(len(roads) * 2, -1, np.int64)
for key, here in ends.items():
    if len(here) < 3: continue
    kinds = [roads[e >> 1]["k"] for e in here]
    if any(k in ("motorway", "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link") for k in kinds): continue
    mains = [e for e in here if roads[e >> 1]["k"] in MAIN]
    if not mains: continue
    e = mains[0]; r = roads[e >> 1]; p = r["p"]
    ax = (p[1] - p[0]) if (e & 1) == 0 else (p[-1] - p[-2]); ax = ax / max(np.hypot(*ax), 1e-6)
    at = p[0] if (e & 1) == 0 else p[-1]
    sq = int(np.clip((at[0] - X0) // SQ, 0, NX - 1) + np.clip((at[1] - Z0) // SQ, 0, NZ - 1) * NX)
    for e2 in here: sig_of[e2] = len(signals)
    signals.append((float(at[0]), float(at[1]), float(ax[0]), float(ax[1]), float(roads[here[0] >> 1]["w"]), sq))
say("signals", len(signals))
nr = len(roads)
# (Its parts joined once, not added one to the next: a county's network is a few hundred MB.)
net = [struct.pack("<4siiiiiii", b"LAN1", nr, len(P), len(C), len(run_flat) // 3, len(flat_ends), len(signals), NX * NZ)]
for part in (np.array(rkind, "<i4"), np.array(rw, "<f4"), np.array(rl, "<i4"), np.array(ro, "<i4"), np.array(rf, "<i4"), np.array(rn, "<i4"),
             np.array(rref, "<i4"), np.array(poff, "<i4"), np.array(coff, "<i4"), P, Y, C, np.array(run_off, "<i4"), np.array(run_flat, "<i4"),
             end_off.astype("<i4"), np.array(flat_ends, "<i4"), sig_of.astype("<i4"), np.array(signals, "<f4").reshape(-1, 6)):
    net.append(part.tobytes())
net = b"".join(net)
wgz("network.bin.gz", net)
del net
# Lane-kilometres of the roads cars drive on, by kind (so the scene can say how many cars the region holds at its density).
lane_km = collections.Counter()
for r in roads:
    if r["k"] not in CAR or r["t"]: continue
    one = r["o"] in ("yes", "-1") or r["k"] in ("motorway", "motorway_link")
    total = max(r["l"], 1)
    lanes = min(total, 8) if one else 2 * min(max(total >> 1, 1), 8)
    lane_km[r["k"]] += float(np.hypot(*np.diff(r["p"].astype(np.float64), axis=0).T).sum()) / 1000.0 * lanes
wgz("names.json.gz", json.dumps({"names": names, "kinds": KINDS, "lane_km": {k: round(v, 1) for k, v in lane_km.items()}}, separators=(",", ":")))

# ---- map: landmarks, lakes, places, named areas, piers and breakwaters, runways
POINTS = ctx["POINTS"]
# (Only what's inside the region's outline, for a region cut to a county's line: its labels, and its parks, piers and runways.)
places = [{"n": q["n"], "k": q["k"], "p": q["p"], "ele": q.get("ele", "")} for q in POINTS if city.kept(q["p"][0], q["p"][1]) and q["k"] in ("neighbourhood", "suburb", "quarter", "city", "town", "village", "hamlet", "peak", "cape", "island", "viewpoint", "attraction", "museum")]
named = []
for a in AREAS:
    if a.get("n") and KIND.get(a["k"]) in ("park", "pitch", "golf", "campus", "scrub", "cemetery", "sand") and len(a["p"]) >= 3:
        pa = np.array(a["p"])
        if not city.kept(float(pa[:, 0].mean()), float(pa[:, 1].mean())): continue
        named.append({"n": a["n"], "k": a["k"], "p": [round(float(pa[:, 0].mean()), 1), round(float(pa[:, 1].mean()), 1)], "a": round(area(pa))})
piers = []
for a in AREAS:
    if a["k"] not in ("pier", "breakwater", "groyne") or len(a["p"]) < 2: continue
    p = np.array(a["p"], np.float64)
    c = p.mean(axis=0)
    if not (X0 <= c[0] < X1 and Z0 <= c[1] < Z1) or not city.kept(c[0], c[1]): continue
    ci, cj = int((c[0] - X0) / CELL), int((c[1] - Z0) / CELL)
    wet = bool(SEA[min(cj, GZ - 1), min(ci, GX - 1)])
    piers.append({"k": a["k"], "line": a.get("line", 0), "p": [round(float(v), 1) for q in p for v in q], "w": num(a.get("w"), 0), "n": a.get("n", ""), "wet": wet,
                  "y": round(float(ground(p[:, 0], p[:, 1], G).max()), 2)})
runways = [{"k": a["k"], "p": [round(float(v), 1) for q in a["p"] for v in q], "w": num(a.get("w"), 45.0 if a["k"] == "runway" else 23.0), "n": a.get("n", "")}
           for a in AREAS if a["k"] in ("runway", "taxiway") and len(a["p"]) >= 2 and "holes" not in a and not a["p"][0] == a["p"][-1]
           and city.kept(a["p"][0][0], a["p"][0][1])]
wgz("map.json.gz", json.dumps({"landmarks": landmarks, "origin": [LAT0, LON0], "squares": [NX, NZ], "square": SQ, "corner": [X0, Z0], "cell": CELL, "water": waters,
           "places": places, "named": named, "piers": piers, "runways": runways, "slide": [round(float(v), 1) for q in SLIDE for v in q],
           "credit": "Map data © OpenStreetMap contributors (ODbL). Heights: USGS 3DEP, via the AWS Terrain Tiles."}, separators=(",", ":")))

# ---- rail: every line (for drawing), and the Metro lines in order (for trains), with stations and entrances
by_ends = {}
for i, r in enumerate(RAILS["rails"]):
    by_ends[r["ends"]] = i; by_ends[(r["ends"][1], r["ends"][0])] = i
lines = []
for rt in RAILS["routes"]:
    chain = []
    for g in rt["geom"]:
        g = np.array(g, np.float64)
        if not chain: chain = [g]; continue
        last = chain[-1]
        if np.hypot(*(g[0] - last[-1])) < 1.0: chain.append(g)
        elif np.hypot(*(g[-1] - last[-1])) < 1.0: chain.append(g[::-1])
        elif len(chain) == 1 and np.hypot(*(g[0] - last[0])) < 1.0: chain = [last[::-1], g]
        elif len(chain) == 1 and np.hypot(*(g[-1] - last[0])) < 1.0: chain = [last[::-1], g[::-1]]
        else:
            if sum(len(c) for c in chain) > 3: lines.append((rt, chain))
            chain = [g]
    if chain and sum(len(c) for c in chain) > 3: lines.append((rt, chain))
metro = []
for rt, chain in lines:
    pts = np.vstack([c if k == 0 else c[1:] for k, c in enumerate(chain)])
    d = np.array(densify(pts.tolist(), 10.0), np.float64)
    # Heights from the rail ways themselves (bridges, tunnels), matched by position.
    y = ground(d[:, 0], d[:, 1], G)
    under = np.zeros(len(d), bool)
    seg_y = {}
    for r in RAILS["rails"]:
        if r["k"] not in ("light_rail", "subway", "tram", "funicular", "monorail"): continue
        for q, yy in zip(r["p"][::2], r["y"][::2]):
            seg_y[(int(q[0] // 6), int(q[1] // 6))] = (float(yy), r["t"])
    for k, q in enumerate(d):
        hit = seg_y.get((int(q[0] // 6), int(q[1] // 6)))
        if hit is not None:
            y[k] = hit[0]; under[k] = hit[1]
    if rt["route"] == "subway": under[:] = True
    # Its stops: the stations within 60 m of it, by how far along it they are.
    cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(d, axis=0).T))])
    stops = []
    for q in POINTS:
        if q["k"] != "station": continue
        sp = np.array(q["p"], np.float64)
        if sp[0] < d[:, 0].min() - 60 or sp[0] > d[:, 0].max() + 60 or sp[1] < d[:, 1].min() - 60 or sp[1] > d[:, 1].max() + 60: continue
        dist = np.hypot(d[:, 0] - sp[0], d[:, 1] - sp[1]); k = int(np.argmin(dist))
        if dist[k] < 60: stops.append((round(float(cum[k]), 1), q["n"]))
    stops.sort()
    metro.append({"stops": [v for v, _ in stops], "stop_names": [n for _, n in stops], "n": rt["n"], "ref": rt["ref"], "route": rt["route"], "colour": rt["colour"], "p": [round(float(v), 1) for q in d for v in q],
                  "y": [round(float(v), 2) for v in y], "u": [1 if u else 0 for u in under]})
rails_out = [{"k": r["k"], "n": r["n"], "p": [round(float(v), 1) for q in r["p"] for v in q], "y": [round(float(v), 2) for v in r["y"]], "b": int(r["b"]), "t": int(r["t"])}
             for r in RAILS["rails"]]
stations = [{"n": q["n"], "k": q["k"], "p": q["p"], "st": q.get("st", "")} for q in POINTS if q["k"] in ("station", "subway_entrance") and city.kept(q["p"][0], q["p"][1])]
platforms = [{"n": a.get("n", ""), "p": [round(float(v), 1) for q in a["p"] for v in q]} for a in AREAS if a["k"] == "platform" and city.kept(a["p"][0][0], a["p"][0][1])]
wgz("metro.json.gz", json.dumps({"rails": rails_out, "lines": metro, "stations": stations, "platforms": platforms}, separators=(",", ":")))
total = 0
for root, _, files in os.walk(OUT):
    for f in files:
        if f.endswith(".gz"): total += os.path.getsize(os.path.join(root, f))
say("written; data", round(total / 1e6, 1), "MB; network", round(os.path.getsize(os.path.join(OUT, "network.bin.gz")) / 1e6, 1), "MB")
