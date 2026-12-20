"""Cut OpenStreetMap extracts to boxes, whole ways and relations kept, several files merged into one:
    python3 cut.py out.osm.pbf in1.osm.pbf [in2.osm.pbf ...] -- W E S N [W E S N ...]"""
import sys, os, time
import osmium
a = sys.argv[1:]; cut = a.index("--")
out, ins, nums = a[0], a[1:cut], [float(v) for v in a[cut + 1:]]
boxes = [nums[k:k + 4] for k in range(0, len(nums), 4)]
def inb(lon, lat): return any(w <= lon <= e and s <= lat <= n for w, e, s, n in boxes)
t0 = time.time()
tr = osmium.IdTracker()
for f in ins:
    for o in osmium.FileProcessor(f, osmium.osm.NODE):
        if o.location.valid() and inb(o.location.lon, o.location.lat): tr.add_node(o.id)
print("nodes", round(time.time() - t0), "s", flush=True)
for f in ins:
    for o in osmium.FileProcessor(f, osmium.osm.WAY):
        if tr.contains_any_references(o): tr.add_way(o.id)
print("ways", round(time.time() - t0), "s", flush=True)
for f in ins:
    for o in osmium.FileProcessor(f, osmium.osm.RELATION):
        if tr.contains_any_references(o): tr.add_relation(o.id)
print("relations", round(time.time() - t0), "s", flush=True)
for f in ins:
    tr.complete_backward_references(f, relation_depth=2)
print("completed", round(time.time() - t0), "s", flush=True)
parts = []
for k, f in enumerate(ins):
    p = out + ".part%d.pbf" % k; parts.append(p)
    if os.path.exists(p): os.remove(p)
    with osmium.SimpleWriter(p) as w:
        for o in osmium.FileProcessor(f).with_filter(tr.id_filter()):
            w.add(o)
print("written", round(time.time() - t0), "s", flush=True)
if len(parts) == 1:
    os.replace(parts[0], out)
else:
    mir = osmium.MergeInputReader()
    for p in parts: mir.add_file(p)
    if os.path.exists(out): os.remove(out)
    with osmium.SimpleWriter(out) as w:
        mir.apply(w)
    for p in parts: os.remove(p)
print("merged", out, os.path.getsize(out) // 1000000, "MB in", round(time.time() - t0), "s", flush=True)
