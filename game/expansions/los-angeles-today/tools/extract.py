import osmium, json, math, collections, gzip, sys
W, E_, S, N = -118.3475, -118.2225, 34.0389, 34.1361
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
def xz(lon, lat): return [round((lon - LON0) * KX, 1), round(-(lat - LAT0) * KZ, 1)]
def inside(lon, lat, m=0.002): return W - m <= lon <= E_ + m and S - m <= lat <= N + m
stats = collections.Counter()
out = {"roads": [], "rails": [], "buildings": [], "areas": [], "water": [], "places": []}
KEEP_HW = {"motorway","motorway_link","trunk","trunk_link","primary","primary_link","secondary","secondary_link","tertiary","tertiary_link","residential","unclassified","living_street","service","pedestrian","footway","steps","path","track"}
# What a building's tags say about its shape (the "Simple 3D Buildings" scheme).
BTAGS = (("height","h"),("building:levels","v"),("name","n"),("building","k"),("roof:shape","rs"),("min_height","mh"),("building:min_level","mv"),
         ("building:colour","c"),("roof:colour","rc"),("roof:height","rh"),("roof:levels","rl"),("building:material","mat"),("amenity","am"),("leisure","le"))
class H(osmium.SimpleHandler):
    def way(self, w):
        t = w.tags
        try:
            pts = [(n.lon, n.lat) for n in w.nodes]
        except osmium.InvalidLocationError:
            return
        if not pts or not any(inside(*p) for p in pts): return
        g = [xz(*p) for p in pts]
        hw = t.get("highway")
        if hw in KEEP_HW:
            if hw == "service" and t.get("service") in ("parking_aisle", "drive-through"): return
            if hw in ("footway", "path", "track") and not t.get("name"): stats["skip_path"] += 1; return
            r = {"k": hw, "p": g}
            for key, short in (("name","n"),("ref","r"),("lanes","l"),("oneway","o"),("bridge","b"),("tunnel","t"),("layer","y"),("width","w"),("maxspeed","s"),("junction","j"),("destination","d")):
                v = t.get(key)
                if v: r[short] = v
            out["roads"].append(r); stats["road_" + hw] += 1; return
        rw = t.get("railway")
        if rw in ("rail","light_rail","subway","tram","narrow_gauge","funicular"):
            r = {"k": rw, "p": g}
            for key, short in (("name","n"),("bridge","b"),("tunnel","t"),("layer","y")):
                v = t.get(key)
                if v: r[short] = v
            out["rails"].append(r); stats["rail_" + rw] += 1; return
        if (t.get("building") or t.get("building:part")) and w.is_closed():
            b = {"p": g[:-1]}
            if t.get("building:part") and t.get("building:part") != "no": b["part"] = 1
            for key, short in BTAGS:
                v = t.get(key)
                if v: b[short] = v
            out["buildings"].append(b); stats["building"] += 1; return
        if w.is_closed():
            nat = t.get("natural"); lu = t.get("landuse"); le = t.get("leisure"); am = t.get("amenity")
            if nat == "water" or t.get("water") or lu == "reservoir":
                out["water"].append({"p": g[:-1], "n": t.get("name", "")}); stats["water"] += 1; return
            kind = le or lu or nat or (am if am in ("parking","school","university","hospital","theatre") else None)
            if kind in ("park","golf_course","stadium","pitch","cemetery","grass","wood","scrub","forest","grassland","recreation_ground","nature_reserve","parking","school","university","hospital","commercial","retail","industrial","residential","railway","heath","theatre"):
                out["areas"].append({"k": kind, "p": g[:-1], "n": t.get("name", "")}); stats["area_" + kind] += 1
    def node(self, n):
        t = n.tags
        if not inside(n.location.lon, n.location.lat, 0): return
        nm = t.get("name")
        if nm and (t.get("tourism") in ("attraction","viewpoint","museum") or t.get("historic") or t.get("place") in ("neighbourhood","suburb","quarter") or t.get("natural") == "peak"):
            out["places"].append({"n": nm, "p": xz(n.location.lon, n.location.lat), "k": t.get("place") or t.get("tourism") or t.get("historic") or t.get("natural"), "ele": t.get("ele", "")})
            stats["place"] += 1
H().apply_file("LosAngeles.osm.pbf", locations=True)
print(dict(sorted(stats.items())))
json.dump(out, gzip.open("osm_la.json.gz", "wt"), separators=(",", ":"))
