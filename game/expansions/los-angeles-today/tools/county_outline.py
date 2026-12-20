"""Los Angeles County's outline, from OpenStreetMap (relation 396479, admin_level 6): its outer rings, to
lacounty_outline.json (the region keeps only the squares it touches; see city.py):  python3 county_outline.py
(run where lacounty.osm.pbf is; then copy the result here, as {"name", "source", "rings"})."""
import osmium, json, time
t0 = time.time()
out = []
fp = osmium.FileProcessor("lacounty.osm.pbf").with_areas(osmium.filter.TagFilter(("admin_level", "6")))
for o in fp:
    if o.is_area() and o.tags.get("name") == "Los Angeles County":
        rings = []
        for outer in o.outer_rings():
            rings.append([[n.lon, n.lat] for n in outer])
        out.append({"id": o.id, "rings": rings})
        print("found", o.id, len(rings), [len(r) for r in rings], flush=True)
json.dump(out, open("lacounty_outline.json", "w"))
print("done", round(time.time() - t0), "s")
