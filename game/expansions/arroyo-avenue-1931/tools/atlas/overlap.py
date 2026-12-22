"""The overlaps: each sheet's historic panel with today's roads drawn over it (OpenStreetMap), placed as hist.py places
it, with a line under it saying how it was placed.   python3 overlap.py <out folder>"""
import os as _os
HERE = _os.path.dirname(_os.path.abspath(__file__))
SHEETS = _os.environ.get("ATLAS_SHEETS", "sheets")          # the folder of the atlas's eight JPGs (not in the repository)
ROADS = _os.environ.get("ATLAS_ROADS", "r_roads.json.gz")   # today's roads: the corridor's, from extract_region.py
import sys, json, gzip, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hist
P = hist.P
R = json.load(gzip.open(ROADS))
HOW = {
 "01": "by the atlas's own A and B; Barranca, Virginia and Oregon (Grand) then fall on their lines without being used",
 "02": "by the atlas's own A and B; Covina Hills Road and Monte Verde then fall on their lines without being used",
 "03": "by matching the sheet's ink to today's old roads (no A or B on this sheet); the surveyor's north arrow agrees",
 "04": "by matching the sheet's ink (lower-left drawing only: the upper-right one is the line's continuation, moved on the page)",
 "07": "by two junctions that are still there (Ridgeway at Valley, Humane Way at Valley); good to about 25 m",
 "08": "by four junctions that are still there (they disagree by 8 to 15 m)",
}
TITLE = {"01": "Barranca Street to Oregon Avenue (Grand)", "02": "the Holt cutoff and Covina Hills Road", "03": "the Shouse and Chapman tract",
         "04": "east end of the tract", "07": "west Pomona", "08": "Bellevue and Union, Pomona"}
BIG = ("Holt", "Covina Hills", "Freeway", "Valley Boulevard", "Temple", "San Dimas Avenue", "Ridgeway", "Bellevue", "Union Avenue", "Orange Grove",
       "Mount Vernon", "Pomona Boulevard", "Fairplex", "Barranca", "Grand Avenue", "Virginia", "Golden Bough", "Monte Verde", "Arroyo", "Humane", "Garvey",
       "Via Verde", "Oak Knoll", "South Campus", "Kellogg", "Roselawn")
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 24)
small = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 26)
head = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 34)
os.makedirs(sys.argv[1], exist_ok=True)
for n in sorted(HOW):
    f = [k for k in P if k.startswith('Arroyo_' + n)][0]
    a, b = hist.placing(n)
    x0, y0, x1, y1 = P[f]['historic']
    im = Image.open(SHEETS + '/' + f).convert('RGB').crop((x0, y0, x1, y1))
    over = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(over)
    def px(q):
        p = (complex(q[0], q[1]) - b) / a; return (p.real, p.imag)
    for r in R:
        if r['k'] in ('service', 'footway', 'path', 'steps', 'pedestrian', 'track', 'cycleway'): continue
        pts = [px(q) for q in r['p']]
        if max(p[0] for p in pts) < 0 or min(p[0] for p in pts) > im.size[0] or max(p[1] for p in pts) < 0 or min(p[1] for p in pts) > im.size[1]: continue
        k = r['k']
        col = (225, 0, 40, 170) if k == 'motorway' else (240, 130, 0, 130) if k == 'motorway_link' else (0, 80, 255, 170) if k != 'residential' else (0, 80, 255, 105)
        d.line(pts, fill=col, width=7 if k == 'motorway' else 4 if k != 'residential' else 3, joint='curve')
    im = Image.alpha_composite(im.convert('RGBA'), over); d = ImageDraw.Draw(im)
    seen = set()
    for r in R:
        nm = r.get('n', '')
        if not nm or not any(w in nm for w in BIG) or r['k'] in ('service', 'footway', 'path', 'steps', 'pedestrian', 'track', 'motorway_link'): continue
        q = r['p'][len(r['p']) // 2]; p = px(q)
        key = (nm, int(p[0] // 520), int(p[1] // 360))
        if key in seen or not (20 < p[0] < im.size[0] - 260 and 20 < p[1] < im.size[1] - 40): continue
        seen.add(key)
        w = d.textlength(nm, font=font)
        d.rectangle([p[0] + 4, p[1] + 2, p[0] + 12 + w, p[1] + 32], fill=(255, 255, 255, 215))
        d.text((p[0] + 8, p[1] + 3), nm, fill=(170, 0, 30, 255) if 'Freeway' in nm else (0, 50, 190, 255), font=font)
    W, H = im.size
    page = Image.new('RGB', (W, H + 190), (255, 255, 255)); page.paste(im.convert('RGB'), (0, 60))
    d = ImageDraw.Draw(page)
    d.text((14, 10), "Arroyo Avenue atlas, sheet %d: %s. Today's roads over the 1929-30 survey" % (int(n), TITLE[n]), fill=(20, 30, 50), font=head)
    d.text((14, H + 70), "Black: County Surveyor B-426 (1929-30 survey, later revisions), from the owner's atlas. Blue: today's streets; red: freeways; orange: ramps", fill=(40, 40, 40), font=small)
    d.text((14, H + 106), "(OpenStreetMap contributors). North is %.0f degrees left of straight up. Scale: %.2f m to a pixel of the sheet." % (np.degrees(np.angle(a)), abs(a)), fill=(40, 40, 40), font=small)
    d.text((14, H + 142), "How it was placed: " + HOW[n] + ".", fill=(40, 40, 40), font=small)
    out = os.path.join(sys.argv[1], "Arroyo_%s_overlap_todays_roads_on_the_1929-30_survey.jpg" % n)
    page.save(out, quality=84); print(out, page.size)
