"""The Arroyo Avenue atlas's sheets: where their panels are, the modern panel's scale (from its 250 m bar) and the
atlas's own A/B markers in each panel.  python3 panels.py   (writes panels.json)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, glob, os
import numpy as np
from PIL import Image
from scipy import ndimage
src, out = SHEETS, _os.path.join(HERE, 'panels.json')
res = {}
for f in sorted(glob.glob(os.path.join(src, 'Arroyo_*.jpg'))):
    rgb = np.asarray(Image.open(f).convert('RGB')).astype(np.int16)
    H, W, _ = rgb.shape
    g = rgb.mean(axis=2)
    rows = (g[:, 60:W - 60] < 110).mean(axis=1)
    ys = [y for y in range(H) if rows[y] > 0.85 and y > 20]
    grp = []
    for y in ys:
        if grp and y - grp[-1][-1] <= 3: grp[-1].append(y)
        else: grp.append([y])
    assert len(grp) == 4, (f, grp)
    hist = (34, grp[0][-1] + 1, 2234, grp[1][0])     # x0, y0, x1, y1
    mod = (34, grp[2][-1] + 1, 2234, grp[3][0])
    # the scale bar: the longest dark horizontal run in the bottom-left corner of the modern panel
    x0, y0, x1, y1 = mod
    box = g[y1 - 110:y1 - 8, x0 + 8:x0 + 480] < 90
    best = (0, 0, 0)
    for yy in range(box.shape[0]):
        run = 0
        for xx in range(box.shape[1]):
            if box[yy, xx]:
                run += 1
                if run > best[0]: best = (run, yy, xx)
            else: run = 0
    bar_px = best[0]
    # the atlas's markers are navy (27, 54, 79)-ish: bluer than they are red, and dark
    navy = (rgb[..., 2] - rgb[..., 0] > 30) & (rgb[..., 0] < 90) & (rgb[..., 2] < 140)
    marks = {}
    for name, (px0, py0, px1, py1) in (("historic", hist), ("modern", mod)):
        sub = navy[py0:py1, px0:px1]
        lab, n = ndimage.label(ndimage.binary_closing(sub, iterations=2))
        found = []
        for k, sl in enumerate(ndimage.find_objects(lab), 1):
            h_, w_ = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
            area = int((lab[sl] == k).sum())
            if 28 <= h_ <= 70 and 28 <= w_ <= 70 and abs(h_ - w_) < 10:
                fill = area / (h_ * w_)
                cy, cx = (sl[0].start + sl[0].stop) / 2, (sl[1].start + sl[1].stop) / 2
                found.append({"x": round(cx, 1), "y": round(cy, 1), "d": (h_ + w_) / 2, "fill": round(fill, 2)})
        marks[name] = found
    res[os.path.basename(f)] = {"size": [W, H], "historic": hist, "modern": mod, "bar_px": bar_px, "m_per_px": round(250.0 / bar_px, 4) if bar_px else None, "marks": marks}
    print(os.path.basename(f), hist, mod, 'bar', bar_px, {k: [(m['x'], m['y'], m['d'], m['fill']) for m in v] for k, v in marks.items()})
json.dump(res, open(out, 'w'), indent=1)
