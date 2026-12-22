"""Roads still tagged with a route number they once carried (old_ref): how many, by number, with the streets that carry
them.  python3 scan_oldref.py <pbf> <out.json>"""
import sys, json, collections, osmium
c = collections.Counter(); names = collections.defaultdict(collections.Counter)
for o in osmium.FileProcessor(sys.argv[1], osmium.osm.WAY).with_filter(osmium.filter.KeyFilter("old_ref")):
    t = o.tags
    if not t.get("highway"): continue
    for v in t.get("old_ref").split(";"):
        v = v.strip(); c[v] += 1; names[v][t.get("name", "")] += 1
out = [(k, n, [x for x, _ in names[k].most_common(4)]) for k, n in c.most_common(40)]
json.dump(out, open(sys.argv[2], "w"), indent=1)
for k, n, nm in out[:30]: print(n, k, nm)
