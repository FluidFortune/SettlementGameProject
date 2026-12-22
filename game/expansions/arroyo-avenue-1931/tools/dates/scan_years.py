"""Every building way in the extract: where it is (its first corner, metres from Los Angeles' origin) and the year built
(start_date; 0 where the map gives none).  python3 scan_years.py <pbf> <out.npz>"""
import sys, re, math
from array import array
import numpy as np
import osmium
src, out = sys.argv[1], sys.argv[2]
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
YEAR = re.compile(r"(?<!\d)(\d{4})(?!\d)")
xs = array("f"); zs = array("f"); ys = array("h")
fp = osmium.FileProcessor(src).with_locations().with_filter(osmium.filter.EntityFilter(osmium.osm.WAY)).with_filter(osmium.filter.KeyFilter("building"))
for o in fp:
    loc = None
    for n in o.nodes:
        if n.location.valid(): loc = n.location; break
    if loc is None: continue
    m = YEAR.search(o.tags.get("start_date") or "")
    y = int(m.group(1)) if m and 1700 <= int(m.group(1)) <= 2100 else 0
    xs.append((loc.lon - LON0) * KX); zs.append(-(loc.lat - LAT0) * KZ); ys.append(y)
np.savez_compressed(out, x=np.frombuffer(xs, np.float32), z=np.frombuffer(zs, np.float32), yr=np.frombuffer(ys, np.int16))
print("buildings", len(ys), "dated", int((np.frombuffer(ys, np.int16) > 0).sum()))
