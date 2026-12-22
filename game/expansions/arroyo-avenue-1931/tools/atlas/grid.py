"""A sheet's historic (or modern) panel with a labelled grid in the panel's own pixels, for reading points off it.
python3 grid.py <sheet no> <historic|modern> [x0 y0 x1 y1] [out width]   (writes grid_<no>_<which>.jpg)"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json
from PIL import Image, ImageDraw, ImageFont
P = json.load(open(_os.path.join(HERE, 'panels.json')))
n, which = sys.argv[1], sys.argv[2]
f = [k for k in P if k.startswith('Arroyo_' + n)][0]
px0, py0, px1, py1 = P[f][which]
im = Image.open(SHEETS + '/' + f).convert('RGB').crop((px0, py0, px1, py1))
box = [int(v) for v in sys.argv[3:7]] if len(sys.argv) >= 7 else [0, 0, im.size[0], im.size[1]]
W = int(sys.argv[7]) if len(sys.argv) >= 8 else 1560
im = im.crop(box)
s = W / im.size[0]
im = im.resize((W, int(im.size[1] * s)), Image.LANCZOS)
d = ImageDraw.Draw(im)
step = 100 if (box[2] - box[0]) > 900 else 50
try: font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)
except Exception: font = ImageFont.load_default()
for gx in range((box[0] // step + 1) * step, box[2], step):
    X = (gx - box[0]) * s; d.line([(X, 0), (X, im.size[1])], fill=(255, 0, 200), width=1)
    d.text((X + 2, 2), str(gx), fill=(200, 0, 160), font=font)
for gy in range((box[1] // step + 1) * step, box[3], step):
    Y = (gy - box[1]) * s; d.line([(0, Y), (im.size[0], Y)], fill=(0, 170, 255), width=1)
    d.text((2, Y + 2), str(gy), fill=(0, 120, 200), font=font)
im.save('grid_%s_%s.jpg' % (n, which), quality=82)
print(im.size, 'scale', round(s, 3))
