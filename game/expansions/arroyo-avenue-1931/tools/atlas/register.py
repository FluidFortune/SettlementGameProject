"""Places each sheet's modern panel on the ground: the panel's streets (white and orange on the basemap) are matched
against OpenStreetMap's for the corridor, at the scale its 250 m bar gives, north up.
python3 register.py   (writes modern.json; refine.py then sharpens it)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, gzip, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import signal, ndimage
src, panels, roads_f, out = SHEETS, _os.path.join(HERE, 'panels.json'), ROADS, _os.path.join(HERE, 'modern.json')
P = json.load(open(panels))
R = json.load(gzip.open(roads_f))
KEEP = {"motorway": 14, "motorway_link": 8, "trunk": 12, "trunk_link": 8, "primary": 10, "primary_link": 7, "secondary": 10, "secondary_link": 7,
        "tertiary": 8, "tertiary_link": 6, "residential": 7, "unclassified": 7, "living_street": 6}
BX0, BX1, BZ0, BZ1 = 33500.0, 51000.0, -2200.0, 6800.0   # where to look (region metres)

def osm_raster(mpp, f):
    """The corridor's streets as a picture, mpp metres a pixel, lines f times thinner (for the coarse pass)."""
    w, h = int((BX1 - BX0) / mpp), int((BZ1 - BZ0) / mpp)
    im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im)
    for r in R:
        px = KEEP.get(r["k"])
        if not px or r.get("t"): continue
        d.line([((x - BX0) / mpp, (z - BZ0) / mpp) for x, z in r["p"]], fill=255, width=max(1, int(round(px / f))))
    return np.asarray(im, np.float32) / 255.0

def panel_mask(rgb):
    r, g, b = rgb[..., 0].astype(np.int16), rgb[..., 1].astype(np.int16), rgb[..., 2].astype(np.int16)
    white = (r > 250) & (g > 250) & (b > 246)
    orange = (r > 200) & (g < 215) & (b < 190) & (r - b > 40)
    return (white | orange).astype(np.float32)

res = {}
for name, info in P.items():
    rgb = np.asarray(Image.open(os.path.join(src, name)).convert("RGB"))
    x0, y0, x1, y1 = info["modern"]
    pm = panel_mask(rgb[y0:y1, x0:x1])
    pm[:130, -130:] = 0; pm[-90:, :430] = 0   # the north arrow's box and the scale bar's
    best = None
    for label, mpp in (("ground", 250.0 / info["bar_px"]), ("mercator", 250.0 / info["bar_px"] * math.cos(math.radians(34.07)))):
        F = 4
        coarse = osm_raster(mpp * F, F)
        small = np.asarray(Image.fromarray((pm * 255).astype(np.uint8)).resize((pm.shape[1] // F, pm.shape[0] // F), Image.BOX), np.float32) / 255.0
        a = coarse - coarse.mean(); b = small - small.mean()
        c = signal.fftconvolve(a, b[::-1, ::-1], mode="valid")
        j, i = np.unravel_index(np.argmax(c), c.shape)
        peak = float(c[j, i]); second = float(np.partition(c.ravel(), -400)[-400])
        # refine at full size round the coarse place
        full = None
        m = 24
        X = BX0 + i * F * mpp; Z = BZ0 + j * F * mpp
        w, h = pm.shape[1] + 2 * m, pm.shape[0] + 2 * m
        im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im)
        for r in R:
            px = KEEP.get(r["k"])
            if not px or r.get("t"): continue
            xs = [q[0] for q in r["p"]]; zs = [q[1] for q in r["p"]]
            if max(xs) < X - m * mpp or min(xs) > X + w * mpp or max(zs) < Z - m * mpp or min(zs) > Z + h * mpp: continue
            d.line([((x - X) / mpp + m, (z - Z) / mpp + m) for x, z in r["p"]], fill=255, width=px)
        fine = np.asarray(im, np.float32) / 255.0
        c2 = signal.fftconvolve(fine - fine.mean(), (pm - pm.mean())[::-1, ::-1], mode="valid")
        j2, i2 = np.unravel_index(np.argmax(c2), c2.shape)
        Xf = X + (i2 - m) * mpp; Zf = Z + (j2 - m) * mpp
        score = float(c2[j2, i2]) / float(np.sqrt(((fine - fine.mean()) ** 2).sum() * ((pm - pm.mean()) ** 2).sum()) + 1e-9) * (fine.size / pm.size) ** 0.5
        print(name[:9], label, "mpp %.4f" % mpp, "at x %.0f z %.0f" % (Xf, Zf), "peak/second %.2f" % (peak / max(second, 1e-6)), "score %.3f" % score, flush=True)
        if best is None or score > best["score"]:
            best = {"mpp": mpp, "x0": Xf, "z0": Zf, "score": score, "scale": label}
    res[name] = best
json.dump(res, open(out, "w"), indent=1)
