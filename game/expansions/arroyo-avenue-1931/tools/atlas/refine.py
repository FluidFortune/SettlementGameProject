"""Second pass of register.py: the scale bar's length isn't exact, so the scale is tried from 6% under to 10% over it,
and the best match of the panel's streets against OpenStreetMap's kept.  python3 refine.py"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, gzip, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import signal
P = json.load(open(_os.path.join(HERE, 'panels.json'))); M = json.load(open(_os.path.join(HERE, 'modern.json')))
R = json.load(gzip.open(ROADS))
KEEP = {"motorway": 14, "motorway_link": 8, "trunk": 12, "trunk_link": 8, "primary": 10, "primary_link": 7, "secondary": 10, "secondary_link": 7,
        "tertiary": 8, "tertiary_link": 6, "residential": 7, "unclassified": 7, "living_street": 6}
def panel_mask(rgb):
    r, g, b = rgb[..., 0].astype(np.int16), rgb[..., 1].astype(np.int16), rgb[..., 2].astype(np.int16)
    return (((r > 250) & (g > 250) & (b > 246)) | ((r > 200) & (g < 215) & (b < 190) & (r - b > 40))).astype(np.float32)
out = {}
for name, info in P.items():
    rgb = np.asarray(Image.open(SHEETS + '/' + name).convert("RGB"))
    x0, y0, x1, y1 = info["modern"]
    pm = panel_mask(rgb[y0:y1, x0:x1]); pm[:130, -130:] = 0; pm[-90:, :430] = 0
    pz = pm - pm.mean(); pn = float(np.sqrt((pz ** 2).sum()))
    base = M[name]
    cx = base["x0"] + pm.shape[1] / 2 * base["mpp"]; cz = base["z0"] + pm.shape[0] / 2 * base["mpp"]   # the panel's middle stays about put
    best = None
    for k in range(-12, 21):
        mpp = base["mpp"] * (1 + 0.005 * k)
        m = 70
        X = cx - pm.shape[1] / 2 * mpp; Z = cz - pm.shape[0] / 2 * mpp
        w, h = pm.shape[1] + 2 * m, pm.shape[0] + 2 * m
        im = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im)
        for r in R:
            px = KEEP.get(r["k"])
            if not px or r.get("t"): continue
            xs = [q[0] for q in r["p"]]; zs = [q[1] for q in r["p"]]
            if max(xs) < X - m * mpp or min(xs) > X + w * mpp or max(zs) < Z - m * mpp or min(zs) > Z + h * mpp: continue
            d.line([((x - X) / mpp + m, (z - Z) / mpp + m) for x, z in r["p"]], fill=255, width=px)
        fine = np.asarray(im, np.float32) / 255.0
        c2 = signal.fftconvolve(fine, pz[::-1, ::-1], mode="valid")
        j2, i2 = np.unravel_index(np.argmax(c2), c2.shape)
        win = fine[j2:j2 + pm.shape[0], i2:i2 + pm.shape[1]]
        score = float(c2[j2, i2]) / (pn * float(np.sqrt(((win - win.mean()) ** 2).sum())) + 1e-9)
        if best is None or score > best["score"]:
            best = {"mpp": mpp, "x0": X + (i2 - m) * mpp, "z0": Z + (j2 - m) * mpp, "score": score, "k": k}
    print(name[:9], "bar %.4f -> %.4f (%+.1f%%)" % (base["mpp"], best["mpp"], 0.5 * best["k"]), "x %.0f z %.0f" % (best["x0"], best["z0"]), "score %.3f" % best["score"], flush=True)
    out[name] = best
json.dump(out, open(_os.path.join(HERE, 'modern.json'), 'w'), indent=1)
