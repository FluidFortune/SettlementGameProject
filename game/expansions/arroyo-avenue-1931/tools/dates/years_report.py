"""The year-built scan (scan_years.py) counted inside Los Angeles County's own line, and inside the Arroyo Avenue test's frame.
python3 years_report.py years.npz <county outline json> <out.json>"""
import sys, json, math
import numpy as np
from PIL import Image, ImageDraw
d = np.load(sys.argv[1]); x, z, yr = d["x"], d["z"], d["yr"]
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
X0, Z0, NX, NZ, SQ = -62592.0, -82176.0, 159, 294, 768.0
F = 16  # 48 m a pixel
im = Image.new("L", (NX * F, NZ * F), 0); dr = ImageDraw.Draw(im)
for ring in json.load(open(sys.argv[2]))["rings"]:
    dr.polygon([(((lo - LON0) * KX - X0) / SQ * F, (-(la - LAT0) * KZ - Z0) / SQ * F) for lo, la in ring], fill=1)
mask = np.asarray(im) == 1
i = ((x - X0) / SQ * F).astype(np.int64); j = ((z - Z0) / SQ * F).astype(np.int64)
ok = (i >= 0) & (i < NX * F) & (j >= 0) & (j < NZ * F)
inc = np.zeros(len(x), bool); inc[ok] = mask[j[ok], i[ok]]
res = {"extract": {"buildings": int(len(x)), "dated": int((yr > 0).sum())}}
def block(sel, name):
    n = int(sel.sum()); y = yr[sel]; dated = int((y > 0).sum())
    r = {"buildings": n, "dated": dated, "share_dated": round(dated / max(n, 1), 4)}
    for cut in (1900, 1920, 1931, 1940, 1947, 1955, 1970):
        r["by_%d" % cut] = int(((y > 0) & (y <= cut)).sum())
    res[name] = r; print(name, r)
block(inc, "county")
cor = (x >= 33408) & (x < 51072) & (z >= -3072) & (z < 7680)   # the Arroyo Avenue test's frame (../region.json)
block(cor, "arroyo_frame")
json.dump(res, open(sys.argv[3], "w"), indent=1)
