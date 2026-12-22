"""The atlas's A and B rings in each panel (their centres, in panel pixels), and from the modern panel's placing, where
each is on the ground.  python3 marks.py   (writes marks.json)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import json
import numpy as np
from PIL import Image
from scipy import ndimage
P = json.load(open(_os.path.join(HERE, 'panels.json'))); M = json.load(open(_os.path.join(HERE, 'modern.json')))
out = {}
for f in sorted(P):
    rgb = np.asarray(Image.open(SHEETS + '/' + f).convert('RGB')).astype(np.int16)
    navy = (rgb[..., 2] - rgb[..., 0] > 25) & (rgb[..., 0] < 110) & (rgb[..., 2] < 150)
    rec = {}
    for name in ('historic', 'modern'):
        x0, y0, x1, y1 = P[f][name]
        sub = navy[y0:y1, x0:x1]
        lab, n = ndimage.label(sub)
        discs, rings = [], []
        for k, sl in enumerate(ndimage.find_objects(lab), 1):
            h_, w_ = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
            area = int((lab[sl] == k).sum())
            if (w_, h_) == (43, 43): discs.append((sl[1].start + 21.5, sl[0].start + 21.5, area))
            elif 52 <= w_ <= 66 and 40 <= h_ <= 54 and area < 900:
                # the ring with its leader: the ring is the part whose pixels lie round a hollow; its centre is the
                # centre of the biggest hole in the component
                comp = lab[sl] == k
                holes, m = ndimage.label(~comp)
                best = None
                for q in range(1, m + 1):
                    hh = holes == q
                    ys, xs = np.nonzero(hh)
                    if ys.min() == 0 or xs.min() == 0 or ys.max() == comp.shape[0] - 1 or xs.max() == comp.shape[1] - 1: continue
                    if best is None or hh.sum() > best[0]: best = (hh.sum(), xs.mean(), ys.mean())
                if best: rings.append((sl[1].start + best[1] + 0.5, sl[0].start + best[2] + 0.5))
        for dx, dy, area in discs:
            letter = 'A' if area > 1160 else 'B'
            ring = min(rings, key=lambda r: (r[0] - (dx - 36)) ** 2 + (r[1] - (dy + 34)) ** 2)
            rec.setdefault(letter, {})[name] = [round(ring[0], 1), round(ring[1], 1)]
    for L in rec:
        if 'modern' in rec[L]:
            m = M[f]; px, py = rec[L]['modern']
            rec[L]['ground'] = [round(m['x0'] + px * m['mpp'], 1), round(m['z0'] + py * m['mpp'], 1)]
    out[f] = rec
    print(f[:9], rec)
json.dump(out, open(_os.path.join(HERE, 'marks.json'), 'w'), indent=1)
