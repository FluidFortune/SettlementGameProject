"""Places a sheet's historic panel on the ground without control points: today's old roads (Holt, Covina Hills Road,
the freeways that took Arroyo Avenue's line, and so on) are drawn at a range of scales and turns and matched against
the panel's ink. A check on the sheets that have the atlas's A and B; the way in for those that don't.
python3 autofit.py <sheet no> [...]   (adds to autofit.json; sheets 3 and 4 are placed this way)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, gzip, math
import numpy as np
from PIL import Image, ImageDraw
from scipy import signal
P = json.load(open(_os.path.join(HERE, 'panels.json'))); M = json.load(open(_os.path.join(HERE, 'modern.json')))
R = json.load(gzip.open(ROADS))
OLD = ("Holt", "Covina Hills", "San Bernardino Freeway", "Chino Valley", "Valley Boulevard", "Temple", "San Dimas Avenue", "Kellogg",
       "Ridgeway", "Bellevue", "Union Avenue", "Orange Grove", "Mount Vernon", "Pomona Boulevard", "Fairplex", "Garvey", "Barranca", "Grand Avenue",
       "Virginia", "Golden Bough", "Monte Verde", "Arroyo", "Orange Freeway", "Roselawn", "Dudley", "White Avenue", "Hamilton", "Humane")
old = [r for r in R if any(w in r.get('n', '') for w in OLD) and r['k'] not in ('service', 'footway', 'path', 'motorway_link')]
F = 4
out = {}
for n in sys.argv[1:]:
    f = [k for k in P if k.startswith('Arroyo_' + n)][0]
    hx0, hy0, hx1, hy1 = P[f]['historic']; mx0, my0, mx1, my1 = P[f]['modern']
    g = np.asarray(Image.open(SHEETS + '/' + f).convert('L').crop((hx0, hy0, hx1, hy1)), np.float32)
    ink = (g < 140).astype(np.float32)
    H, W = ink.shape
    small = ink[:H // F * F, :W // F * F].reshape(H // F, F, W // F, F).mean(axis=(1, 3))
    sz = small - small.mean()
    m = M[f]
    cx = m['x0'] + (mx1 - mx0) / 2 * m['mpp']; cz = m['z0'] + (my1 - my0) / 2 * m['mpp']   # the modern panel's middle, on the ground
    best = None
    pad = 110   # px of the small picture either way (so about 440 panel px, some 350 m)
    for sc in np.arange(0.66, 0.921, 0.01) * m['mpp']:
        for rot in np.arange(-3.0, 9.01, 0.75):
            a = sc * complex(math.cos(math.radians(rot)), math.sin(math.radians(rot)))
            # ground = a * (panel px - panel middle) + (cx, cz), for the trial with no shift
            im = Image.new('L', (W // F + 2 * pad, H // F + 2 * pad), 0); d = ImageDraw.Draw(im)
            for r in old:
                pts = [(complex(x - cx, z - cz) / a) for x, z in r['p']]
                pts = [((p.real + W / 2) / F + pad, (p.imag + H / 2) / F + pad) for p in pts]
                if max(p[0] for p in pts) < 0 or min(p[0] for p in pts) > im.size[0] or max(p[1] for p in pts) < 0 or min(p[1] for p in pts) > im.size[1]: continue
                d.line(pts, fill=255, width=max(2, int(round((26 if r['k'] == 'motorway' else 18) / sc / F))))
            ras = np.asarray(im, np.float32) / 255.0
            c = signal.fftconvolve(ras, sz[::-1, ::-1], mode='valid')
            j, i = np.unravel_index(np.argmax(c), c.shape)
            win = ras[j:j + sz.shape[0], i:i + sz.shape[1]]
            score = float(c[j, i]) / (float(np.sqrt((sz ** 2).sum())) * float(np.sqrt(((win - win.mean()) ** 2).sum())) + 1e-9)
            if best is None or score > best[0]:
                # the panel's corner sits at raster (i, j): so panel px p -> ground a*(p - mid - shift) + c0
                dx, dy = (i - pad) * F, (j - pad) * F
                best = (score, sc, rot, dx, dy)
    score, sc, rot, dx, dy = best
    a = sc * complex(math.cos(math.radians(rot)), math.sin(math.radians(rot)))
    b = complex(cx, cz) + a * complex(dx - W / 2, dy - H / 2)
    print(n, 'score %.3f' % score, 'm/px %.4f' % sc, 'turned %.2f' % rot, 'shift', dx, dy, flush=True)
    out[n] = {'a': [a.real, a.imag], 'b': [b.real, b.imag], 'score': score}
    C = json.load(open(_os.path.join(HERE, 'control.json')))
    for hx, hy, gx, gz in C.get(n, []):
        q = a * complex(hx, hy) + b
        print('   control point off by %.1f m' % abs(q - complex(gx, gz)))
prev = {}
try: prev = json.load(open(_os.path.join(HERE, 'autofit.json')))
except Exception: pass
prev.update(out); json.dump(prev, open(_os.path.join(HERE, 'autofit.json'), 'w'), indent=1)
