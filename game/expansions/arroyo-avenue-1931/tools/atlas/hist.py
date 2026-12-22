"""A sheet's historic panel with today's roads drawn over it, placed by the sheet's control points (a similarity:
scale, turn, shift; least squares when there are more than two).
python3 hist.py <sheet no> [x0 y0 x1 y1] [width]     reads control.json: {"01": [[hx, hy, gx, gz], ...]}; writes hist_<no>.jpg"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, gzip
import numpy as np
from PIL import Image, ImageDraw, ImageFont
P = json.load(open(_os.path.join(HERE, 'panels.json')))
C = json.load(open(_os.path.join(HERE, 'control.json')))
R = json.load(gzip.open(ROADS))
def fit(pts):
    h = np.array([complex(p[0], p[1]) for p in pts]); g = np.array([complex(p[2], p[3]) for p in pts])
    hm, gm = h.mean(), g.mean()
    a = ((g - gm) * np.conj(h - hm)).sum() / (np.abs(h - hm) ** 2).sum()
    b = gm - a * hm
    return a, b
def placing(n):
    """Panel pixels to the ground for sheet n: from its control points when it has two or more (atlas/control.json),
    else from the match of its ink against today's old roads (atlas/autofit.json)."""
    if len(C.get(n, [])) >= 2: return fit(C[n])
    A = json.load(open(_os.path.join(HERE, 'autofit.json')))[n]
    return complex(*A['a']), complex(*A['b'])
if __name__ == '__main__':
    n = sys.argv[1]
    f = [k for k in P if k.startswith('Arroyo_' + n)][0]
    a, b = placing(n)
    res = [abs(a * complex(p[0], p[1]) + b - complex(p[2], p[3])) for p in C.get(n, [])]
    print('sheet', n, 'm/px %.4f' % abs(a), 'turned %.2f deg' % np.degrees(np.angle(a)), 'control points off by (m)', [round(float(r), 1) for r in res])
    px0, py0, px1, py1 = P[f]['historic']
    im = Image.open(SHEETS + '/' + f).convert('RGB').crop((px0, py0, px1, py1))
    box = [int(v) for v in sys.argv[2:6]] if len(sys.argv) >= 6 else [0, 0, im.size[0], im.size[1]]
    W = int(sys.argv[6]) if len(sys.argv) >= 7 else 1560
    d = ImageDraw.Draw(im, 'RGBA')
    COL = {"motorway": (230, 0, 40, 150), "motorway_link": (230, 120, 0, 110)}
    for r in R:
        if r['k'] in ('service', 'footway', 'path', 'steps', 'pedestrian', 'track'): continue
        pts = [((complex(x, z) - b) / a) for x, z in r['p']]
        pts = [(p.real, p.imag) for p in pts]
        if max(p[0] for p in pts) < 0 or min(p[0] for p in pts) > im.size[0] or max(p[1] for p in pts) < 0 or min(p[1] for p in pts) > im.size[1]: continue
        d.line(pts, fill=COL.get(r['k'], (0, 70, 255, 150)), width=5 if r['k'] == 'motorway' else 3)
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 20)
    seen = set()
    for r in R:
        nm = r.get('n', '')
        if not nm or r['k'] in ('service', 'footway', 'path', 'steps', 'pedestrian', 'track', 'motorway_link'): continue
        q = r['p'][len(r['p']) // 2]; p = (complex(q[0], q[1]) - b) / a
        key = (nm, int(p.real // 420), int(p.imag // 300))
        if key in seen or not (box[0] < p.real < box[2] and box[1] < p.imag < box[3]): continue
        seen.add(key); d.text((p.real + 4, p.imag + 2), nm, fill=(0, 40, 200, 255), font=font)
    im = im.crop(box); s = W / im.size[0]
    im = im.resize((W, int(im.size[1] * s)), Image.LANCZOS)
    im.save('hist_%s.jpg' % n, quality=82)
