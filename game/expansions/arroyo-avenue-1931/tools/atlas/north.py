"""The surveyor's north arrow on a sheet's historic panel: which way it points, in the panel (degrees the arrow leans
left of straight up). That is how far the panel is turned from north-up.  python3 north.py   (writes north.json)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import json, math
import numpy as np
from PIL import Image
P = json.load(open(_os.path.join(HERE, 'panels.json')))
WHERE = {"02": (665, 440), "03": (1182, 480), "05": (21, 367), "06": (1870, 440), "07": (124, 423)}
out = {}
for n, (cx, cy) in WHERE.items():
    f = [k for k in P if k.startswith('Arroyo_' + n)][0]
    x0, y0, x1, y1 = P[f]['historic']
    g = np.asarray(Image.open(SHEETS + '/' + f).convert('L').crop((x0, y0, x1, y1)), np.float32)
    best = None
    # the shaft: among lines through points near the middle, the one with most ink along 300 px
    H, W = g.shape
    ink = g < 120
    for ang in np.arange(-15, 15.01, 0.25):
        dx, dy = -math.sin(math.radians(ang)), -math.cos(math.radians(ang))   # pointing up, leaning left by ang
        for ox in range(-60, 61, 2):
            for oy in (-30, 0, 30):
                s = 0
                for t in range(-150, 151, 2):
                    px, py = int(round(cx + ox + dx * t)), int(round(cy + oy + dy * t))
                    if 0 <= px < W and 0 <= py < H and ink[py, px]: s += 1
                if best is None or s > best[0]: best = (s, ang, ox, oy)
    out[n] = best[1]
    print(n, 'arrow leans', best[1], 'deg left; ink', best[0], 'of 151; offset', best[2], best[3])
json.dump(out, open(_os.path.join(HERE, 'north.json'), 'w'))
