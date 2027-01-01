extends RefCounted
## The country round the valley (step 61; plan in docs/plan-1828-the-country.md): what the region record holds
## beyond the valley itself. Nine squares, the valley and eight of land round it; and beyond them a sketch: the
## creek from its head to the river, the line of its watershed, the road's two ends, and the places people in the
## game already speak of. Nobody lives out there and nothing there is worked out hour by hour: these are readings
## of a record, for the map and the picture. The land's shape is in terrain.gd; its numbers and every name and
## distance are in data/world/region.json, "country".
##
## Static functions on the simulation, like exchange.gd.

const KM_PER_MILE := 1.609344


static func C(sim) -> Dictionary:
	return sim.region.get("country", {})


static func zones(sim) -> Array:
	return sim.region.get("zones", [])


## The squares round the valley: land, with nobody on it.
static func land_zones(sim) -> Array:
	return zones(sim).filter(func(z): return str(z.get("id", "")) != str(sim.active_zone))


## The square a point of the region is in, or nothing if it is beyond them all.
static func zone_at(sim, x: float, z: float) -> Dictionary:
	for zn in zones(sim):
		var o: Dictionary = zn.get("origin", {})
		var size := float(zn.get("size_m", 0))
		if x >= float(o.get("x", 0)) and z >= float(o.get("z", 0)) and x < float(o.get("x", 0)) + size and z < float(o.get("z", 0)) + size:
			return zn
	return {}


static func places(sim) -> Array:
	return C(sim).get("places", [])


static func place(sim, id: String) -> Dictionary:
	for p in places(sim):
		if str(p.get("id", "")) == id:
			return p
	return {}


## The road's two ends, as the region has them: {"down": place, "up": place}.
static func road_ends(sim) -> Dictionary:
	var r: Dictionary = C(sim).get("road", {})
	return {"down": place(sim, str(r.get("down", ""))), "up": place(sim, str(r.get("up", "")))}


## The area inside the watershed's line, in square kilometres.
static func watershed_km2(sim) -> float:
	var pts: Array = C(sim).get("watershed", [])
	var a := 0.0
	for i in pts.size():
		var p: Array = pts[i]
		var q: Array = pts[(i + 1) % pts.size()]
		a += float(p[0]) * float(q[1]) - float(q[0]) * float(p[1])
	return absf(a) / 2.0


## The valley's middle, which the sketch's kilometres are counted from.
static func middle(sim) -> Vector2:
	var o: Vector3 = sim.zone_origin()
	return Vector2(o.x + sim.zone_size() / 2.0, o.z + sim.zone_size() / 2.0)


## The valley's own road, once it is cut: its points as Vector2 (x, z), north end first. Empty until then.
static func valley_road(sim) -> Array:
	for r in sim.roads:
		var pts: Array = r.get("points", [])
		if str(r.get("status", "")) == "complete" and pts.size() >= 2:
			var out: Array = pts.map(func(p): return Vector2(float(p[0]), float(p[1])))
			if (out[0] as Vector2).y > (out[-1] as Vector2).y:
				out.reverse()
			return out
	return []


## The road going on beyond the valley's edge, from the two ends of the valley's own to the edge of the nine
## squares: two lines of Vector2 (x, z), each beginning at the valley's edge; none until the valley's road is cut.
## It keeps the distance from the creek's general line that it has in the valley, and stands off further where the
## valley floor widens: a road keeps to the foot of the hill, above the ground the creek floods.
static func far_road(sim) -> Array:
	var road := valley_road(sim)
	var t = sim.terrain
	if road.is_empty() or t == null or not t.country_on:
		return []
	var general: float = t.anchor.x + t.creek_base_x
	var lines: Array = []
	for end in [[road[0], -1.0, t.country_min.y], [road[-1], 1.0, t.country_max.y]]:
		var from: Vector2 = end[0]
		var dir: float = end[1]
		var side := signf(from.x - general) if absf(from.x - general) > 1.0 else 1.0
		var off0 := absf(from.x - general)
		var line: Array = [from]
		var z := from.y
		while (dir < 0.0 and z > float(end[2]) + 12.0) or (dir > 0.0 and z < float(end[2]) - 12.0):
			z += dir * 12.0
			var want: float = maxf(off0, float(t.floor_width(general + side * off0, z)) + 14.0)
			var off: float = lerpf(off0, want, smoothstep(0.0, 150.0, absf(z - from.y)))
			line.append(Vector2(general + float(t._bend(z)) + side * off, z))
		lines.append(line)
	return lines


## A name as it begins a sentence ("the creek" → "The creek"; a proper name is left as it is).
static func _cap(name: String) -> String:
	return name.left(1).to_upper() + name.substr(1)


## "1.5 mi" or "2.4 km", by the units the game is shown in.
static func distance_text(km: float, metric: bool) -> String:
	var v := km if metric else km / KM_PER_MILE
	var unit := "km" if metric else "mi"
	if v >= 20.0:
		return "%d %s" % [roundi(v), unit]
	return "%s %s" % [str(snappedf(v, 0.1)).trim_suffix(".0"), unit]


## What the map's page says under it: the squares, the creek, and the places beyond the map.
static func lines(sim, metric: bool) -> Array:
	var c := C(sim)
	if c.is_empty():
		return []
	var out: Array = []
	var side := float(c.get("size_m", 2304)) / 1000.0
	out.append("Nine squares: the valley, and eight of land round it, %s across. Nobody lives out there. The land is open to the eye; what is in it has to be found." % distance_text(side, metric))
	var creek: Dictionary = c.get("creek", {})
	var ws := watershed_km2(sim)
	out.append("%s rises %s to the north and comes out into %s %s to the south. Above the valley it drains %s." % [_cap(str(creek.get("name", "the creek"))),
		distance_text(float(creek.get("head_km_north", 0.0)), metric), str(creek.get("into", "the river")), distance_text(float(creek.get("mouth_km_south", 0.0)), metric),
		("%d km²" % roundi(ws)) if metric else ("%s sq mi" % str(snappedf(ws / (KM_PER_MILE * KM_PER_MILE), 0.1)))])
	var far: Array = []
	for p in places(sim):
		if float(p.get("km", 0.0)) >= 10.0:
			far.append("%s (%s, %s)" % [str(p.get("name", "")), distance_text(float(p.get("km", 0.0)), metric), str(p.get("way", ""))])
	if not far.is_empty():
		out.append("Further off: " + "; ".join(PackedStringArray(far)) + ".")
	return out
