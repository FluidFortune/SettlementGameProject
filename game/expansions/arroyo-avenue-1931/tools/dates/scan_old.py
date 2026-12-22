"""What the map still knows of things gone: railways mapped as abandoned, disused or razed (the red and yellow cars'
lines), and roads that carry a date or an old name.  python3 scan_old.py <pbf> <out.json>"""
import sys, json, collections, math
import osmium
src, out = sys.argv[1], sys.argv[2]
kinds = collections.Counter(); names = collections.Counter(); length = collections.Counter()
hw = collections.Counter(); hw_old = collections.Counter()
GONE = ("abandoned", "disused", "razed", "dismantled")
def metres(nodes):
    d = 0.0; prev = None
    for n in nodes:
        if not n.location.valid(): continue
        p = (n.location.lon, n.location.lat)
        if prev: d += math.hypot((p[0] - prev[0]) * 92193.0, (p[1] - prev[1]) * 110574.0)
        prev = p
    return d
fp = (osmium.FileProcessor(src).with_locations().with_filter(osmium.filter.EntityFilter(osmium.osm.WAY))
      .with_filter(osmium.filter.KeyFilter("railway", "highway", "abandoned:railway", "disused:railway", "razed:railway", "dismantled:railway",
                                           "railway:abandoned", "railway:disused", "railway:razed")))
for o in fp:
    t = o.tags
    rw = t.get("railway"); k = None
    if rw in GONE: k = rw + ":" + (t.get(rw) or t.get("railway:" + rw) or t.get(rw + ":railway") or "?")
    else:
        for g in GONE:
            v = t.get(g + ":railway") or t.get("railway:" + g)
            if v: k = g + ":" + v; break
    if k:
        m = metres(o.nodes); kinds[k] += 1; length[k] += m
        nm = t.get("name") or t.get("old_name") or t.get("operator") or t.get("old_operator") or ""
        names[nm] += m
    h = t.get("highway")
    if h:
        hw["ways"] += 1
        for key in ("start_date", "old_name", "old_ref", "opening_date", "name:etymology:wikidata", "historic"):
            if t.get(key): hw_old[key] += 1
json.dump({"kinds": kinds.most_common(), "km": {k: round(v / 1000, 1) for k, v in length.most_common()},
           "names_km": [(k, round(v / 1000, 1)) for k, v in names.most_common(60)], "highways": dict(hw), "highway_tags": dict(hw_old)}, open(out, "w"), indent=1)
print("done")
