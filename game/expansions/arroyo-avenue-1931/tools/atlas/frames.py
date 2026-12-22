"""Where each sheet's panel lies on the ground: the four corners of the historic panel as placed (sheets 1-4, 7, 8), or
of the modern panel where the historic one couldn't be placed well enough (5, 6).  python3 frames.py ../sheet_frames.json"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hist
P = hist.P; M = json.load(open(_os.path.join(HERE, 'modern.json')))
out = {}
for f in sorted(P):
    n = f.split('_')[1]
    if n in ('05', '06'):
        x0, y0, x1, y1 = P[f]['modern']; m = M[f]; w, h = x1 - x0, y1 - y0
        q = [[m['x0'] + cx * m['mpp'], m['z0'] + cy * m['mpp']] for cx, cy in ((0, 0), (w, 0), (w, h), (0, h))]
        out[n] = {"by": "modern panel", "quad": [[round(v, 1) for v in p] for p in q]}
    else:
        a, b = hist.placing(n); x0, y0, x1, y1 = P[f]['historic']; w, h = x1 - x0, y1 - y0
        q = [a * complex(cx, cy) + b for cx, cy in ((0, 0), (w, 0), (w, h), (0, h))]
        out[n] = {"by": "historic panel", "quad": [[round(p.real, 1), round(p.imag, 1)] for p in q], "m_per_px": round(abs(a), 4)}
    print(n, out[n])
json.dump(out, open(sys.argv[1], 'w'), indent=1)
