"""The coastline's ways within a box, from a whole extract (the county's cut left out the Orange County shore, so the
sea had a gap to run into the land through): CITY=<region.json> python3 coast.py <extract.osm.pbf> <src>/r_coast.json.gz"""
import osmium, json, gzip, sys
from city import W, E_ as E, S, N, LON0, LAT0, KX, KZ
src, out = sys.argv[1], sys.argv[2]
W, E, S, N = W - 0.01, E + 0.01, S - 0.01, N + 0.01
res = []
fp = osmium.FileProcessor(src).with_locations().with_filter(osmium.filter.TagFilter(("natural", "coastline")))
for o in fp:
    if not o.is_way(): continue
    try: pts = [(n.lon, n.lat) for n in o.nodes]
    except osmium.InvalidLocationError: continue
    if not any(W <= p[0] <= E and S <= p[1] <= N for p in pts): continue
    res.append({"k": "coastline", "line": 1, "p": [[round((lo - LON0) * KX, 1), round(-(la - LAT0) * KZ, 1)] for lo, la in pts], "id": o.id})
json.dump(res, gzip.open(out, "wt"))
print("coastline ways", len(res))
