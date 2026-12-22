extends SceneTree
## Headless checks for the Arroyo Avenue test (the corridor as it might have stood about 1931):
##   godot --headless --path game -s res://expansions/arroyo-avenue-1931/check_arroyo.gd
## That it is the same ground as Los Angeles County's (same origin and squares), that the freeway is gone and the roads
## of the sheets are there under the sheets' names, that only buildings of the time stand, that the groves are planted
## in rows and stand off the roads, and that the scene runs.

const SCENE := "res://expansions/arroyo-avenue-1931/arroyo.tscn"
const SAVE := "user://arroyo_check.json"
## The atlas's A and B on sheet 1 (Barranca Street, Oregon Avenue), on the ground (tools/atlas/marks.json).
const BARRANCA := Vector2(37220.4, 1725.9)
const OREGON := Vector2(38037.3, 1739.2)
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _near(pts: PackedVector2Array, at: Vector2) -> float:
	var best := 1e9
	for i in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(at, pts[i], pts[i + 1]).distance_to(at))
	return best


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var t0 := Time.get_ticks_msec()
	var s: Node3D = load(SCENE).instantiate()
	s.set("save_path", SAVE)
	root.add_child(s)
	await process_frame
	await process_frame
	print("  opened in %d ms: %d roads, %d squares" % [Time.get_ticks_msec() - t0, s.nr, s.squares.size()])
	check(s.built_ok and s.nx == 23 and s.nz == 14, "the corridor opens: 23 by 14 squares of 768 m, Covina and San Dimas to Walnut, West Covina to Pomona")
	var a: Vector2 = s._xz(-117.88128, 34.07189)
	check(a.distance_to(BARRANCA) < 3.0 and is_equal_approx(fmod(s.x0 + 62592.0, 768.0), 0.0) and is_equal_approx(fmod(s.z0 + 82176.0, 768.0), 0.0),
		"on Los Angeles County's own origin and squares: a place here is the same place there")
	# ---- the roads
	var kinds := {}
	var names := {}
	var km := {}
	var arroyo := PackedVector2Array()
	for ri in s.nr:
		var r: Dictionary = s.road(ri)
		kinds[str(r["k"])] = int(kinds.get(str(r["k"]), 0)) + 1
		var n := str(r["n"])
		names[n] = true
		var pts: PackedVector2Array = r["pts"]
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		km[n] = float(km.get(n, 0.0)) + length / 1000.0
		if n == "Arroyo Avenue" and str(r["k"]) == "secondary":
			arroyo = pts
	check(not kinds.has("motorway") and not kinds.has("motorway_link") and not kinds.has("trunk"), "no freeway, and no ramps")
	var want := ["Arroyo Avenue", "Arroyo Avenue (proposed)", "Arroyo Avenue (first survey)", "Garvey Avenue", "Holt Avenue", "Pomona and Covina Road",
		"Oregon Avenue", "Barranca Street", "Valley Boulevard", "Virginia Avenue", "Bellevue Avenue", "Union Avenue", "Orange Grove Avenue",
		"La Puente Road", "Roselawn Avenue", "San Dimas Avenue", "Pomona Boulevard"]
	var missing: Array = want.filter(func(n: String) -> bool: return not names.has(n))
	check(missing.is_empty(), "the roads the sheets draw, under the sheets' names (%d of them)%s" % [want.size(), "" if missing.is_empty() else ": missing " + str(missing)])
	var later: Array = ["San Bernardino Freeway", "Chino Valley Freeway", "Orange Freeway", "Pomona Freeway", "Fairplex Drive", "Ridgeway Street",
		"East Covina Hills Road", "Humane Way", "Mount Vernon Avenue"].filter(func(n: String) -> bool: return names.has(n))
	check(later.is_empty(), "and none under a later name%s" % ("" if later.is_empty() else ": " + str(later)))
	check(arroyo.size() > 1 and _near(arroyo, BARRANCA) < 6.0 and _near(arroyo, OREGON) < 6.0,
		"Arroyo Avenue, open, runs from the atlas's A to its B on sheet 1: Barranca Street to Oregon Avenue (%.1f and %.1f m off them)" % [_near(arroyo, BARRANCA), _near(arroyo, OREGON)])
	check(float(km.get("Arroyo Avenue (proposed)", 0.0)) > 3.0 and float(km.get("Arroyo Avenue (proposed)", 0.0)) < 5.0 and float(km.get("Arroyo Avenue (first survey)", 0.0)) > 1.2,
		"east of Oregon Avenue the new line is only staked: %.1f km across the tracts, and %.1f km of the first survey's line to Valley Boulevard" % [
		float(km.get("Arroyo Avenue (proposed)", 0.0)), float(km.get("Arroyo Avenue (first survey)", 0.0))])
	var staked := true
	for ri in s.nr:
		if str(s.road(ri)["n"]).begins_with("Arroyo Avenue (") and s.kind_of(ri) != "track":
			staked = false
	check(staked, "and nothing drives on it (a graded track)")
	# ---- the buildings
	var built := 0
	var tallest := 0.0
	for k in s.nx * s.nz:
		var tile: Dictionary = s._read_tile(k)
		built += int(tile["count"])
		for h: float in tile.get("h", []):
			tallest = maxf(tallest, h)
	check(built > 8000 and built < 10500 and int(s.towers["count"]) == 0, "only buildings the map dates to 1931 or before stand: %d of them, none a tower" % built)
	# ---- the land
	var grove := 0
	var earth := 0
	var hills := 0
	var city := 0
	var wet := 0
	var total := 0
	for j in range(0, s.gz - 1, 2):
		for i in range(0, s.gx - 1, 2):
			var cv: int = s.cover_ij(i, j)
			total += 1
			if cv == 20:
				grove += 1
			elif cv == 21:
				earth += 1
			elif cv == 2:
				hills += 1
			elif cv == 0:
				city += 1
			elif s.is_water(cv) or cv == 6:
				wet += 1
	check(grove > total * 0.3 and grove < total * 0.6 and hills > total * 0.3 and earth > total * 0.04 and city == 0 and grove + hills + earth + wet == total,
		"the land by rule: %d%% planted grove, %d%% open ground and hills, %d%% yards and roadsides (bare earth); the reservoir" % [
		roundi(100.0 * grove / total), roundi(100.0 * hills / total), roundi(100.0 * earth / total)])
	# A square of groves by Arroyo Avenue, east of Barranca: its trees in rows, and off the roads.
	var sq: int = s.square_at(Vector2(37600.0, 1900.0)) if s.has_method("square_at") else int((37600.0 - s.x0) / s.square) + int((1900.0 - s.z0) / s.square) * s.nx
	var trees: Array[Transform3D] = s._groves(sq)
	var on_grid := true
	var closest := 1e9
	var runs: Array = s.runs_in(sq)
	for tf in trees:
		var p := Vector2(tf.origin.x, tf.origin.z)
		if not is_zero_approx(fmod(p.x - s.x0, 8.0)) or not is_zero_approx(fmod(p.y - s.z0, 8.0)):
			on_grid = false
	for run in runs:
		var r: Dictionary = s.road(int(run[0]))
		var pts: PackedVector2Array = (r["pts"] as PackedVector2Array).slice(int(run[1]), int(run[2]) + 1)
		for tf in trees:
			closest = minf(closest, _near(pts, Vector2(tf.origin.x, tf.origin.z)) - float(r["w"]) / 2.0)
	check(trees.size() > 1500 and on_grid, "a square of groves by Arroyo Avenue has its trees in rows 8 m apart (%d trees)" % trees.size())
	check(closest > 1.5, "and they stand off the roads (the nearest %.1f m from a road's edge)" % closest)
	# ---- the scene's own time
	check(not s.sidewalks and not s.street_lamps and not s.signals_on and not s.banners and s.mayor == "", "country roads: no sidewalks, street lights, signals or banners")
	check(str(s.build.date_text()).contains("1931"), "the clock reads 1931 (%s)" % str(s.build.date_text()).get_slice(" · ", 0))
	check(int(s.metro.get("running")) == 0, "no trains of today's Metro")
	var cars := int(s.traffic.get("region_cars"))
	check(cars > 20 and cars < 4000, "a few cars: %d on all its roads" % cars)
	# ---- it runs: each place in turn, time passing
	var seen := 0
	for q in s.places.size():
		s._go_to(q)
		for f in 12:
			await process_frame
		if s._detailed.size() > 0:
			seen += 1
	check(seen == s.places.size(), "keys 1–%d go to its places, each drawn in detail" % s.places.size())
	s.toggle_drive()
	for f in 30:
		await process_frame
	check(s.mode == "drive", "and V gets in the car, parked on Arroyo Avenue")
	s.toggle_drive()
	print("%d failed" % fails)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit(1 if fails > 0 else 0)
