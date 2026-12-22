"""Reads what the Los Angeles scenario needs out of OpenStreetMap's Los Angeles extract, for the whole region
(Santa Monica to Long Beach, Hollywood to Point Fermin). Run from the sources folder:

    python3 extract_region.py LosAngeles.osm.pbf

Writes, beside it:
  r_roads.json.gz     streets, freeways, paths (with lanes, layers, bridges, tunnels)
  r_roads_construction.json.gz  roads mapped as being rebuilt (drawn as built)
  r_rails.json.gz     rail lines, and the ways of each Metro line in order (from its route relation)
  r_bld.npz           every building and building part: outlines, what the tags say of their shape, and the year built
                      (yr, from start_date; 0 where the map gives none)
  r_bld_names.json.gz the buildings' names
  r_areas.json.gz     land use, parks, water, pools, beaches, airport runways and aprons, piers, breakwaters
  r_points.json.gz    places, peaks, stations, subway entrances, cranes, named venues

Coordinates are metres east (x) and south (z) of the region's origin (city.py; Los Angeles: 34.0875 N, 118.285 W).
"""
import gzip, json, math, re, sys, collections
from array import array
import numpy as np
import osmium

SRC = sys.argv[1] if len(sys.argv) > 1 else "LosAngeles.osm.pbf"
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from city import W, E_, S, N, LON0, LAT0, KX, KZ  # Los Angeles, or the city named by CITY (city.py)
def xz(lon, lat): return [round((lon - LON0) * KX, 1), round(-(lat - LAT0) * KZ, 1)]
def inside(lon, lat, m=0.003): return W - m <= lon <= E_ + m and S - m <= lat <= N + m
stats = collections.Counter()

# ---- pass 1: the Metro's route relations (which ways each line runs on, in order)
routes = []
route_ways = set()
water_edge = {}  # way id -> the river's name: the ways that outline a big river's water
for o in osmium.FileProcessor(SRC, osmium.osm.RELATION):
    t = o.tags
    if t.get("type") == "route" and t.get("route") in ("light_rail", "subway", "tram", "monorail", "funicular"):
        ways = [m.ref for m in o.members if m.type == "w" and m.role in ("", "forward", "backward")]
        routes.append({"n": t.get("name", ""), "ref": t.get("ref", ""), "route": t.get("route"), "colour": t.get("colour", ""), "ways": ways})
        route_ways.update(ways)
    # A big river's water is a relation whose outline runs far beyond the extract, so it can't be put together as an
    # area here: keep the ways of its outline (and its islands'), as edges the build can fill between.
    if t.get("type") == "multipolygon" and (t.get("natural") == "water" or t.get("waterway") == "riverbank") and (
            t.get("water") in ("river", "canal", None) or t.get("waterway") == "riverbank"):
        for m in o.members:
            if m.type == "w" and m.role in ("outer", "inner", ""):
                water_edge[m.ref] = t.get("name", "")
print("routes", len(routes), "river outline ways", len(water_edge), flush=True)

KEEP_HW = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link",
           "residential","unclassified","living_street","service","pedestrian","footway","steps","path","track","cycleway"}
BTAGS = (("height","h"),("building:levels","v"),("name","n"),("building","k"),("roof:shape","rs"),("min_height","mh"),("building:min_level","mv"),
         ("building:colour","c"),("roof:colour","rc"),("roof:height","rh"),("roof:levels","rl"),("building:material","mat"),("amenity","am"),("leisure","le"))
AREA_KINDS = {"park","golf_course","stadium","pitch","cemetery","grass","wood","scrub","forest","grassland","recreation_ground","nature_reserve","parking",
              "school","university","college","hospital","commercial","retail","industrial","residential","railway","heath","theatre","beach","sand","marina",
              "port","military","farmland","orchard","garden","playground","sports_centre","track","bare_rock","cliff","wetland","brownfield","construction",
              "quarry","landfill","meadow","village_green","zoo","theme_park","aerodrome","vineyard","farmyard"}

roads, rails, areas, points = [], [], [], []
construction = []
route_geom = {}
# Buildings, compactly.
bxy = array("f"); boff = array("i", [0])
bnum = {k: array("f") for k in ("h", "v", "mh", "mv", "rh", "rl")}
byear = array("h")  # the year each was built (start_date), or 0: Los Angeles County's come from the assessor's roll
bstr = {k: [] for k in ("rs", "c", "rc", "mat", "k")}
bpart = array("b"); bname = []

YEAR = re.compile(r"(?<!\d)(\d{4})(?!\d)")
def num(v):
    if not v: return float("nan")
    try: return float(str(v).split(";")[0].replace(",", ".").split()[0].rstrip("m'"))
    except ValueError: return float("nan")

def year(v):
    """The year in a start_date ("1927", "1927-05-01", "~1888", "before 1924"), or 0."""
    m = YEAR.search(v or "")
    return int(m.group(1)) if m and 1700 <= int(m.group(1)) <= 2100 else 0

def add_building(g, t, part):
    for q in g: bxy.append(q[0]); bxy.append(q[1])
    boff.append(len(bxy) // 2)
    byear.append(year(t.get("start_date")))
    for k, short in (("height", "h"), ("building:levels", "v"), ("min_height", "mh"), ("building:min_level", "mv"), ("roof:height", "rh"), ("roof:levels", "rl")):
        bnum[short].append(num(t.get(k)))
    for k, short in (("roof:shape", "rs"), ("building:colour", "c"), ("roof:colour", "rc"), ("building:material", "mat")):
        bstr[short].append(t.get(k, "") or "")
    bstr["k"].append(t.get("building") or t.get("building:part") or "yes")
    bpart.append(1 if part else 0)
    bname.append(t.get("name", "") or "")

POINT_AMENITY = {"theatre","nightclub","cinema","arts_centre","music_venue","events_venue","bar","pub","restaurant","fast_food","cafe","place_of_worship","library","townhall"}
for o in osmium.FileProcessor(SRC).with_locations():
    if o.is_node():
        t = o.tags
        if not len(t): continue
        lon, lat = o.location.lon, o.location.lat
        if not inside(lon, lat, 0): continue
        p = xz(lon, lat)
        nm = t.get("name", "")
        rec = None
        if t.get("place") in ("neighbourhood","suburb","quarter","city","town","village","hamlet","island","islet") and nm:
            rec = {"k": t.get("place")}
        elif t.get("natural") in ("peak", "cape", "cliff") and nm:
            rec = {"k": t.get("natural"), "ele": t.get("ele", "")}
        elif t.get("railway") in ("station", "halt", "subway_entrance", "tram_stop") or t.get("public_transport") == "station":
            rec = {"k": "subway_entrance" if t.get("railway") == "subway_entrance" else "station", "st": t.get("station", "") or t.get("subway", "") or t.get("light_rail", "")}
        elif t.get("man_made") in ("crane", "lighthouse", "tower", "water_tower") or t.get("seamark:type") in ("light_major", "light_minor"):
            rec = {"k": t.get("man_made") or "light", "ct": t.get("crane:type", "")}
        elif nm and (t.get("tourism") in ("attraction","viewpoint","museum","hotel","artwork","theme_park","zoo","gallery") or t.get("historic")
                     or t.get("amenity") in POINT_AMENITY or t.get("leisure") in ("stadium","park","marina","sports_centre","beach_resort")
                     or t.get("building") or t.get("shop") in ("mall","department_store")):
            rec = {"k": t.get("tourism") or ("historic" if t.get("historic") else None) or t.get("amenity") or t.get("leisure") or t.get("shop") or "poi"}
        if rec is not None:
            rec["n"] = nm; rec["p"] = p
            points.append(rec); stats["pt_" + rec["k"]] += 1
        continue
    if not o.is_way(): continue
    w = o; t = w.tags
    in_route = w.id in route_ways
    try:
        pts = [(n.lon, n.lat) for n in w.nodes]
    except osmium.InvalidLocationError:
        continue
    if not pts or not any(inside(*p) for p in pts):
        continue
    g = [xz(*p) for p in pts]
    if in_route:
        route_geom[w.id] = g
    if w.id in water_edge:
        areas.append({"k": "water_edge", "p": g, "line": 1, "n": water_edge[w.id]}); stats["water_edge"] += 1
    if t.get("waterway") == "river":  # a river's middle line: where to start filling its water from
        areas.append({"k": "river_line", "p": g, "line": 1, "n": t.get("name", "")}); stats["river_line"] += 1
    hw = t.get("highway")
    if hw == "construction" and t.get("construction") in KEEP_HW and t.get("construction") not in ("footway", "path", "track", "cycleway", "steps", "service"):
        # A road mapped as being rebuilt (the Vincent Thomas Bridge's deck, 2026): kept apart, drawn as built.
        r = {"k": t.get("construction"), "p": g, "cx": 1}
        for key, short in (("name","n"),("ref","r"),("lanes","l"),("oneway","o"),("bridge","b"),("tunnel","t"),("layer","y"),("surface","sf")):
            v = t.get(key)
            if v: r[short] = v
        construction.append(r); stats["construction"] += 1; continue
    if hw in KEEP_HW:
        if hw == "service" and t.get("service") in ("parking_aisle", "drive-through"): continue
        if hw in ("footway", "path", "track", "cycleway") and not t.get("name"): stats["skip_path"] += 1; continue
        r = {"k": "path" if hw == "cycleway" else hw, "p": g}
        for key, short in (("name","n"),("ref","r"),("lanes","l"),("oneway","o"),("bridge","b"),("tunnel","t"),("layer","y"),("width","w"),("junction","j"),("surface","sf")):
            v = t.get(key)
            if v: r[short] = v
        roads.append(r); stats["road_" + hw] += 1; continue
    rw = t.get("railway")
    if rw in ("rail","light_rail","subway","tram","narrow_gauge","funicular","monorail"):
        r = {"k": rw, "p": g, "id": w.id}
        for key, short in (("name","n"),("bridge","b"),("tunnel","t"),("layer","y"),("service","sv"),("usage","u")):
            v = t.get(key)
            if v: r[short] = v
        rails.append(r); stats["rail_" + rw] += 1; continue
    if rw == "platform" or t.get("public_transport") == "platform":
        if w.is_closed() or t.get("area") == "yes":
            areas.append({"k": "platform", "p": g[:-1] if w.is_closed() else g, "n": t.get("name", "")}); stats["platform"] += 1
        continue
    closed = w.is_closed()
    if (t.get("building") or t.get("building:part")) and closed:
        part = bool(t.get("building:part")) and t.get("building:part") != "no"
        add_building(g[:-1], t, part); stats["building"] += 1; continue
    aw = t.get("aeroway")
    if aw in ("runway", "taxiway") and not closed:
        areas.append({"k": aw, "p": g, "w": t.get("width", ""), "n": t.get("ref", "")}); stats[aw] += 1; continue
    mm = t.get("man_made")
    if mm in ("pier", "breakwater", "groyne", "quay", "bridge"):
        areas.append({"k": mm, "p": g[:-1] if closed else g, "line": 0 if closed else 1, "n": t.get("name", ""), "w": t.get("width", "")}); stats[mm] += 1; continue
    if mm == "crane":
        areas.append({"k": "crane", "p": g, "line": 1, "ct": t.get("crane:type", "")}); stats["crane_way"] += 1; continue
    if t.get("natural") == "coastline":
        areas.append({"k": "coastline", "p": g, "line": 1}); stats["coastline"] += 1; continue
    if not closed: continue
    nat = t.get("natural"); lu = t.get("landuse"); le = t.get("leisure"); am = t.get("amenity")
    if le == "swimming_pool" or (am == "swimming_pool"):
        areas.append({"k": "pool", "p": g[:-1]}); stats["pool"] += 1; continue
    if nat == "water" or t.get("water") or lu in ("reservoir", "basin"):
        areas.append({"k": "water", "p": g[:-1], "n": t.get("name", ""), "wt": t.get("water", "")}); stats["water"] += 1; continue
    if aw in ("apron", "runway", "taxiway", "aerodrome", "helipad"):
        areas.append({"k": aw, "p": g[:-1], "n": t.get("name", "")}); stats["area_" + aw] += 1; continue
    kind = le or lu or nat or (am if am in ("parking","school","university","college","hospital","theatre") else None)
    if kind in AREA_KINDS:
        areas.append({"k": kind, "p": g[:-1], "n": t.get("name", "")}); stats["area_" + kind] += 1

print("pass 2", dict(sorted(stats.items())), flush=True)

# ---- pass 3: multipolygons (buildings, water, parks... drawn from relations)
rel_stats = collections.Counter()
for o in osmium.FileProcessor(SRC).with_areas().with_locations():
    if not o.is_area() or o.from_way(): continue
    t = o.tags
    nat, lu, le, aw = t.get("natural"), t.get("landuse"), t.get("leisure"), t.get("aeroway")
    building = t.get("building") or t.get("building:part")
    kind = None
    if nat == "water" or lu in ("reservoir", "basin") or t.get("water"): kind = "water"
    elif building: kind = "building"
    elif le == "swimming_pool": kind = "pool"
    elif aw in ("apron", "runway", "aerodrome"): kind = aw
    elif (le or lu or nat or t.get("amenity")) in AREA_KINDS: kind = le or lu or nat or t.get("amenity")
    if not kind: continue
    try:
        for outer in o.outer_rings():
            ps = [(n.lon, n.lat) for n in outer]
            if not any(inside(*p) for p in ps): continue
            g = [xz(*p) for p in ps][:-1]
            holes = [[xz(n.lon, n.lat) for n in inner][:-1] for inner in o.inner_rings(outer)]
            if kind == "building":
                part = bool(t.get("building:part")) and t.get("building:part") != "no"
                add_building(g, t, part)
            else:
                areas.append({"k": kind, "p": g, "n": t.get("name", ""), "holes": holes})
            rel_stats[kind] += 1
    except Exception:
        continue
print("pass 3", dict(rel_stats), flush=True)

# The Metro lines, as the route relations list their ways.
for r in routes:
    r["geom"] = [route_geom[i] for i in r["ways"] if i in route_geom]
    del r["ways"]
routes = [r for r in routes if r["geom"]]

def dump(name, obj):
    with gzip.open(name, "wt", compresslevel=6) as f: json.dump(obj, f, separators=(",", ":"))
dump("r_roads.json.gz", roads)
if construction:
    dump("r_roads_construction.json.gz", construction)
dump("r_rails.json.gz", {"rails": rails, "routes": routes})
dump("r_areas.json.gz", areas)
dump("r_points.json.gz", points)
dump("r_bld_names.json.gz", {"names": bname, "rs": bstr["rs"], "c": bstr["c"], "rc": bstr["rc"], "mat": bstr["mat"], "k": bstr["k"]})
np.savez_compressed("r_bld.npz", xy=np.frombuffer(bxy, np.float32), off=np.frombuffer(boff, np.int32), part=np.frombuffer(bpart, np.int8),
                    yr=np.frombuffer(byear, np.int16), **{k: np.frombuffer(v, np.float32) for k, v in bnum.items()})
print("buildings", len(boff) - 1, "roads", len(roads), "rails", len(rails), "areas", len(areas), "points", len(points), "routes", len(routes))
