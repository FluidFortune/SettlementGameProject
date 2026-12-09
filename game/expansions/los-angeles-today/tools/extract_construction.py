"""A second, small pass over OpenStreetMap's Los Angeles extract: the roads the map marks as under construction
(highway=construction, construction=<the kind of road>). The Vincent Thomas Bridge's deck is one: mapped while
it was being rebuilt. They're kept as the roads they are being built as. Run from the sources folder:

    python3 extract_construction.py LosAngeles.osm.pbf

Writes r_roads_construction.json.gz beside it (the same form as r_roads.json.gz).
"""
import gzip, json, math, sys
import osmium

SRC = sys.argv[1] if len(sys.argv) > 1 else "LosAngeles.osm.pbf"
W, E_, S, N = -118.5056, -118.1143, 33.6985, 34.1361
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
def xz(lon, lat): return [round((lon - LON0) * KX, 1), round(-(lat - LAT0) * KZ, 1)]
def inside(lon, lat, m=0.003): return W - m <= lon <= E_ + m and S - m <= lat <= N + m
KINDS = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link",
         "residential","unclassified"}
roads = []
for o in osmium.FileProcessor(SRC, osmium.osm.NODE | osmium.osm.WAY).with_locations():
    if not o.is_way() or "construction" not in o.tags: continue
    t = o.tags
    if t.get("highway") != "construction" or t.get("construction") not in KINDS: continue
    try:
        pts = [(n.lon, n.lat) for n in o.nodes]
    except osmium.InvalidLocationError:
        continue
    if not pts or not any(inside(*p) for p in pts): continue
    r = {"k": t.get("construction"), "p": [xz(*p) for p in pts], "cx": 1}
    for key, short in (("name","n"),("ref","r"),("lanes","l"),("oneway","o"),("bridge","b"),("tunnel","t"),("layer","y"),("width","w"),("junction","j"),("surface","sf")):
        v = t.get(key)
        if v: r[short] = v
    roads.append(r)
json.dump(roads, gzip.open("r_roads_construction.json.gz", "wt"), separators=(",", ":"))
print("roads under construction", len(roads))
