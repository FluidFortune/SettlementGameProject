import osmium, json, math, gzip, collections
W, E_, S, N = -118.3475, -118.2225, 34.0389, 34.1361
LON0, LAT0 = -118.285, 34.0875
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
def xz(lon, lat): return [round((lon - LON0) * KX, 1), round(-(lat - LAT0) * KZ, 1)]
res = {"water": [], "areas": [], "buildings": []}
st = collections.Counter()
class A(osmium.SimpleHandler):
    def area(self, a):
        if a.from_way(): return
        t = a.tags
        nat, lu, le = t.get("natural"), t.get("landuse"), t.get("leisure")
        kind = None
        if nat == "water" or lu == "reservoir" or t.get("water"): kind = "water"
        elif t.get("building") or t.get("building:part"): kind = "building"
        elif (le or lu or nat) in ("park","golf_course","stadium","pitch","cemetery","grass","wood","scrub","forest","nature_reserve","recreation_ground","university","school","parking","residential","commercial","retail","industrial"): kind = le or lu or nat
        if not kind: return
        for outer in a.outer_rings():
            pts = [(n.lon, n.lat) for n in outer]
            if not any(W <= p[0] <= E_ and S <= p[1] <= N for p in pts): continue
            holes = [[xz(n.lon, n.lat) for n in inner][:-1] for inner in a.inner_rings(outer)]
            g = [xz(*p) for p in pts][:-1]
            if kind == "water": res["water"].append({"p": g, "n": t.get("name", ""), "holes": holes})
            elif kind == "building":
                b = {"p": g}
                if t.get("building:part") and t.get("building:part") != "no": b["part"] = 1
                for key, short in (("height","h"),("building:levels","v"),("name","n"),("building","k"),("roof:shape","rs"),("min_height","mh"),("building:min_level","mv"),
                                   ("building:colour","c"),("roof:colour","rc"),("roof:height","rh"),("roof:levels","rl"),("building:material","mat"),("amenity","am"),("leisure","le")):
                    v = t.get(key)
                    if v: b[short] = v
                res["buildings"].append(b)
            else: res["areas"].append({"k": kind, "p": g, "n": t.get("name", ""), "holes": holes})
            st[kind] += 1
fp = osmium.FileProcessor("LosAngeles.osm.pbf").with_areas().with_locations()
h = A()
for o in fp:
    if o.is_area(): h.area(o)
print(dict(st))
print([w["n"] for w in res["water"] if w["n"]], [a["n"] for a in res["areas"] if a["n"]][:40], [b["n"] for b in res["buildings"] if b.get("n")][:30])
json.dump(res, gzip.open("osm_rel.json.gz", "wt"), separators=(",", ":"))
