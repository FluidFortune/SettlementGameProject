extends SceneTree
## Headless checks for the Los Angeles scenario (the region, Santa Monica to Long Beach):
##   godot --headless --path game -s res://expansions/los-angeles-today/check_la.gd
## The heights are checked against places whose height the map records, and the freeways against
## the map's own lane counts and carriageway positions.

const SCENE := "res://expansions/los-angeles-today/la.tscn"
const SAVE := "user://la_check.json"
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _open() -> Node3D:
	var s: Node3D = load(SCENE).instantiate()
	s.set("save_path", SAVE)
	root.add_child(s)
	await process_frame
	await process_frame
	return s


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main_save := "res://saves/settlement_save.json"
	var before := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	var t0 := Time.get_ticks_msec()
	var s: Node3D = await _open()
	print("  ", s.timings)
	print("  opened in %d ms: %d roads, %d towers, %d squares" % [Time.get_ticks_msec() - t0, s.nr, int(s.towers["count"]), s.squares.size()])
	check(s.built_ok and s.squares.size() == 47 * 63, "the region opens: 47 by 63 squares of 768 m, Santa Monica to Long Beach")
	check(s.nr > 150000 and int(s.towers["count"]) > 500, "with its streets (%d) and its towers (%d over 40 m)" % [s.nr, int(s.towers["count"])])
	var tiles := DirAccess.get_files_at(s.DIR + "tiles").size()
	check(tiles == 47 * 63, "each square's buildings in their own file (%d files)" % tiles)
	# ---- the ground, against heights the map records
	var worst := 0.0
	var tested := 0
	for p in s.map["places"]:
		if str(p["ele"]) == "":
			continue
		var at := Vector2(float(p["p"][0]), float(p["p"][1]))
		var off := absf(float(s.ground(at.x, at.y)) - str(p["ele"]).to_float())
		if str(p["k"]) == "peak":
			worst = maxf(worst, off)
			tested += 1
	check(tested >= 8 and worst < 12.0, "the hills are where they are: %d peaks within %.1f m of their recorded heights" % [tested, worst])
	var lowest := INF
	var highest := -INF
	for j in range(0, s.gz, 16):
		for i in range(0, s.gx, 16):
			var h: float = s._h(i, j)
			lowest = minf(lowest, h)
			highest = maxf(highest, h)
	check(lowest < 0.0 and highest > 440.0, "from the sea to %d m (Mount Lee, and San Pedro Hill on the peninsula)" % int(highest))
	var bay: Vector2 = s._xz(-118.53 + 0.04, 33.96)
	var bi := clampi(roundi((bay.x - s.x0) / s.cell), 0, s.gx - 1)
	var bj := clampi(roundi((bay.y - s.z0) / s.cell), 0, s.gz - 1)
	check(s.cover[bj * s.gx + bi] >= s.SEA and absf(float(s.ground(bay.x, bay.y)) + 0.3) < 0.05, "Santa Monica Bay is the sea, flat at the shore's datum")
	# Dodger Stadium sits down in Chavez Ravine: its field is below the ridges round it.
	var field := Vector2.ZERO
	for a in s.map["named"]:
		if str(a["n"]) == "Dodger Stadium":
			field = Vector2(float(a["p"][0]), float(a["p"][1]))
	var rim := -INF
	for k in 24:
		var q: Vector2 = field + Vector2.from_angle(TAU * k / 24.0) * 150.0
		rim = maxf(rim, s.ground(q.x, q.y))
	var rise := rim - float(s.ground(field.x, field.y))
	check(field != Vector2.ZERO and rise > 20.0, "Dodger Stadium is built into the hill: the ground rises %d m above its field within 150 m" % int(rise))
	# ---- the landmarks: where they are, as high as they are
	var tops := {}
	for d in s.landmarks.drawn:
		tops[str(d[0])] = float(d[2])
	var lm_by := {}
	for lm in s.map["landmarks"]:
		lm_by[str(lm["n"])] = lm
	for want in ["Griffith Observatory", "Hollywood Bowl", "Greek Theatre", "Dodger Stadium", "Crypto.com Arena", "Walt Disney Concert Hall", "Union Station",
			"The Wiltern", "Central Library", "Capitol Records Building", "TCL Chinese Theatre", "Westin Bonaventure", "Wilshire Grand Center", "Pershing Square bell tower", "Hollywood Sign",
			"Sixth Street Viaduct", "Vincent Thomas Bridge", "Long Beach International Gateway", "The Queen Mary", "Battleship USS Iowa", "Korean Bell of Friendship",
			"Point Fermin Lighthouse", "Point Vicente Lighthouse", "Angels Gate Lighthouse", "the port's cranes", "Pacific Wheel", "West Coaster", "Third Street Promenade",
			"Venice sign", "Theme Building", "LAX control tower", "LAX gateway pylons", "Tommy Trojan", "Los Angeles Memorial Coliseum", "Royce Hall", "Powell Library",
			"Sacred Heart Chapel", "SoFi Stadium", "The Kia Forum", "Intuit Dome", "Beverly Center", "The Grove", "Original Farmers Market", "Academy Museum",
			"Petersen Automotive Museum", "La Brea Tar Pits", "Sunset Strip billboards", "Randy's Donuts", "Aquarium of the Pacific", "Sunken City"]:
		check(tops.has(want) and lm_by.has(want) and float(tops[want]) > float(lm_by[want]["base"]) + 1.0, "%s is there (top %d m above the sea)" % [want, int(tops.get(want, 0.0))])
	check(absf(float(tops["Wilshire Grand Center"]) - float(lm_by["Wilshire Grand Center"]["base"]) - 335.3) < 0.5, "the Wilshire Grand's spire tops out at 335 m, over its sail at 283 m")
	check(absf(float(tops["Griffith Observatory"]) - float(lm_by["Griffith Observatory"]["base"]) - 35.9) < 0.5 and float(lm_by["Griffith Observatory"]["base"]) > 330.0,
		"Griffith Observatory's dome is 35.9 m up, on its hill %d m above the sea" % int(float(lm_by["Griffith Observatory"]["base"])))
	for br in [["Vincent Thomas Bridge", 56.0], ["Long Beach International Gateway", 62.0]]:
		var deck := 0.0
		for pr in lm_by[br[0]]["prof"]:
			deck = maxf(deck, float(pr[1]))
		check(deck > float(br[1]), "the %s's deck is %d m over the water (%d m clear, as built)" % [br[0], int(deck), int(br[1])])
	# Buildings the map models in parts: City Hall, the U.S. Bank Tower (the Library Tower).
	var meta: PackedInt32Array = s.towers["meta"]
	var verts: PackedVector2Array = s.towers["verts"]
	for spot in [["Los Angeles City Hall", Vector2(3893, 3736), 138.4], ["the U.S. Bank Tower", Vector2(2817, 4029), 310.0]]:
		var tallest := 0.0
		var pieces := 0
		for n: int in s._towers_sq.get(s._square_of(spot[1]), []):
			var m: int = n * s.b_stride
			if verts[meta[m]].distance_to(spot[1]) < 45.0:
				pieces += 1
				tallest = maxf(tallest, meta[m + 3] / 100.0)
		check(absf(tallest - float(spot[2])) < 0.5 and pieces >= 3, "%s stands in %d mapped parts, %.1f m to its top" % [spot[0], pieces, tallest])
	var pk: Dictionary = lm_by["Dodger Stadium"]
	var cfv := Vector2(float(pk["cf"][0]), float(pk["cf"][1]))
	var hp := Vector2(float(pk["home"][0]), float(pk["home"][1]))
	var bearing := fposmod(rad_to_deg(atan2(cfv.x, -cfv.y)), 360.0)
	var level := 0.0
	for k in range(-40, 41, 10):
		var q := hp + cfv.rotated(deg_to_rad(k)) * 90.0
		level = maxf(level, absf(float(s.ground(q.x, q.y)) - float(pk["y"])))
	check(absf(bearing - 25.0) < 0.5 and level < 0.6, "Dodger Stadium: centre field %d degrees east of north, the outfield level (within %.1f m)" % [int(bearing), level])
	var bw: Dictionary = lm_by["Hollywood Bowl"]
	var st := Vector2(float(bw["stage"][0]), float(bw["stage"][1]))
	var back := Vector2(float(bw["c"][0]), float(bw["c"][1]))
	back = st + (back - st) * 1.6
	check(float(s.ground(back.x, back.y)) - float(s.ground(st.x, st.y)) > 15.0, "the Hollywood Bowl's seats climb the hill away from the shell (%d m)" % int(float(s.ground(back.x, back.y)) - float(s.ground(st.x, st.y))))
	# ---- the freeways to scale
	var lane_w := INF
	var lanes_seen := 0
	for ri in s.nr:
		if s.kind_of(ri) == "motorway" and s.r_lanes[ri] > 0:
			lanes_seen += 1
			lane_w = minf(lane_w, (s.r_w[ri] - 3.0) / s.r_lanes[ri])
	check(lanes_seen > 1500 and absf(lane_w - 3.66) < 0.01, "every freeway carriageway is its lanes at 3.66 m (12 ft) and its shoulders (%d checked)" % lanes_seen)
	# The 101's two carriageways, where the map draws them apart: they don't overlap, and there's room between.
	var gaps: Array[float] = []
	var overlaps := 0
	var fwy: Array = []
	for ri in s.nr:
		if s.kind_of(ri) == "motorway" and str(s.names[s.r_ref[ri]]).contains("US 101") and (s.r_flags[ri] & 1) == 0:
			fwy.append(s.road(ri))
	for k in range(0, fwy.size(), 3):
		var r: Dictionary = fwy[k]
		var pts: PackedVector2Array = r["pts"]
		var mid := (pts[0] + pts[1]) / 2.0
		var dir := (pts[1] - pts[0]).normalized()
		var best := INF
		var other_w := 0.0
		var other_lanes := 0
		for r2 in fwy:
			var p2: PackedVector2Array = r2["pts"]
			for i in p2.size() - 1:
				if (p2[i + 1] - p2[i]).normalized().dot(dir) > -0.9:
					continue
				var ab := p2[i + 1] - p2[i]
				var t := clampf((mid - p2[i]).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				var d := mid.distance_to(p2[i] + ab * t)
				if d < best:
					best = d
					other_w = float(r2["w"])
					other_lanes = int(r2["lanes"])
		if best < 60.0 and int(r["lanes"]) == 4 and other_lanes == 4:
			gaps.append(best - (float(r["w"]) + other_w) / 2.0)
			if best < (float(r["w"]) + other_w) / 2.0 - 0.6:
				overlaps += 1
	gaps.sort()
	var median := gaps[gaps.size() >> 1] if not gaps.is_empty() else 99.0
	check(gaps.size() >= 12 and absf(median) < 1.0 and overlaps * 10 <= gaps.size(),
		"where the 101 is four lanes each way, its carriageways drawn at 12 ft a lane fill the space the map gives them: median gap %.1f m between them, at %d places" % [median, gaps.size()])
	# ---- drawn as needed
	var lit: int = s._detailed.size()
	check(lit >= 9 and lit < 130, "the squares round where you're looking are drawn in detail (%d), the rest coarsely" % lit)
	s._view_to(Vector3(4100, 0, 1560), 0.0, -40.0, 600.0)
	for k in 80:
		s._process(0.05)
	check(s.squares[s._square_of(Vector2(4100, 1560))]["detail"] != null, "move the camera to Chavez Ravine and it's drawn in detail there")
	# ---- driving: along Sunset Boulevard, on the road the whole way
	var sunset: Array = []
	for ri in s.nr:
		if str(s.names[s.r_name[ri]]) == "West Sunset Boulevard" and (s.r_flags[ri] & 3) == 0 and s.kind_of(ri) == "primary":
			sunset.append(ri)
	var start: Vector2 = (s.road(sunset[sunset.size() >> 1])["pts"] as PackedVector2Array)[0]
	s._park_car(start)
	s.toggle_drive()
	var climbed := 0.0
	var last_y: float = s.car.position.y
	for k in 600:
		s.drive_step(1.0 / 30.0, 1.0 if s.car_speed < 15.0 else 0.0, 0.0)
		climbed += absf(s.car.position.y - last_y)
		last_y = s.car.position.y
	check(s.car_speed > 10.0, "the car gets going (%d mph)" % roundi(s.car_speed * 2.237))
	check(climbed > 0.5, "and goes up and down with the road (%.1f m of rise and fall in 20 s)" % climbed)
	s.toggle_drive()
	# ---- the traffic: the region's roads at a busy weekday's density, driven car by car round where you're looking
	var cars = s.traffic
	s._view_to(Vector3(2900, 0, 4300), 200.0, -26.0, 1100.0)
	s._stream(true)
	cars.refresh(true)
	print("  cars: %d driven, %d in the region" % [cars.live, cars.region_cars])
	check(cars.region_cars > 1000000, "the region's roads hold %d cars at this density" % cars.region_cars)
	check(cars.live > 40000, "round Downtown, %d of them are being driven" % cars.live)
	var by_kind := {}
	for i in range(0, cars.n, 7):
		if cars.alive[i] == 0:
			continue
		var kk: String = s.kind_of(cars.road[i])
		by_kind[kk] = int(by_kind.get(kk, 0)) + 7
	print("  by road: ", by_kind)
	var prog0: PackedFloat32Array = cars.prog.duplicate()
	var road0: PackedInt32Array = cars.road.duplicate()
	var clock := Time.get_ticks_msec()
	for k2 in 300:
		s._traffic_step(1.0 / 30.0)
	var per_frame := float(Time.get_ticks_msec() - clock) / 300.0
	var moved := 0
	for i in cars.n:
		if cars.alive[i] == 1 and (cars.road[i] != road0[i] or absf(cars.prog[i] - prog0[i]) > 3.0):
			moved += 1
	check(moved > cars.live * 0.5, "in ten seconds %d of them have moved" % moved)
	check(int(cars.stats["through"]) > 2000, "and %d have gone through a junction onto another road" % int(cars.stats["through"]))
	print("  a frame of traffic: %.1f ms" % per_frame)
	check(per_frame < 40.0, "a frame of traffic takes %.1f ms here" % per_frame)
	# Nobody drives through the car ahead: in every lane each car is behind the one ahead of it.
	var crossed := 0
	var lanes_checked := 0
	for key in cars.head:
		var c: int = cars.head[key]
		lanes_checked += 1
		while c >= 0 and cars.behind[c] >= 0:
			var b2: int = cars.behind[c]
			if cars.prog[c] - cars.prog[b2] < cars.GAP - 1.0:
				crossed += 1
			c = b2
	check(crossed * 200 < cars.live, "cars keep their distance in their lanes (%d too close, across %d lanes)" % [crossed, lanes_checked])
	# Every car is on its carriageway, within its side of the road. (Each is drawn where it was last worked out:
	# work them all out first, so cars that have just come into the zone are drawn where they are.)
	cars.step_all(0.0001)
	var off_road := 0
	var looked := 0
	for i in range(0, cars.n, 97):
		if cars.alive[i] == 0:
			continue
		looked += 1
		var r: Dictionary = s.road(cars.road[i])
		var at: Vector3 = cars.position_of(i)
		var p := Vector2(at.x, at.z)
		var pts: PackedVector2Array = r["pts"]
		var best := INF
		for q in pts.size() - 1:
			var ab := pts[q + 1] - pts[q]
			var t := clampf((p - pts[q]).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			best = minf(best, p.distance_to(pts[q] + ab * t))
		if best > float(r["w"]) / 2.0 - 0.8:
			off_road += 1
	check(off_road == 0 and looked > 300, "cars drive within their roads' lanes (%d off, of %d looked at)" % [off_road, looked])
	# At red lights they wait; on green they go.
	var waiting := 0
	var going := 0
	for k2 in 400:
		s._traffic_step(1.0 / 30.0)
		if k2 % 40 != 0:
			continue
		for i in range(0, cars.n, 5):
			if cars.alive[i] == 0:
				continue
			var side := 1 if cars.way[i] > 0 else 0
			var sig: int = cars.r_sig[cars.road[i] * 2 + side]
			if sig < 0 or cars.r_len[cars.road[i]] - cars.prog[i] > 25.0:
				continue
			if s._green_for(sig, cars.road[i], side):
				if cars.vel[i] > 2.0:
					going += 1
			elif cars.vel[i] < 0.1:
				waiting += 1
	check(waiting > 300 and going > 100, "cars wait at red lights (%d seen waiting) and go on the green (%d seen going)" % [waiting, going])
	check(int(cars.stats["left"]) > 0 and int(cars.stats["came"]) > 0, "cars drive out of the zone and others come into it (%d out, %d in)" % [int(cars.stats["left"]), int(cars.stats["came"])])
	# Go to Long Beach: the roads there fill, and those left behind are let go.
	s._go_to(9)
	s._stream(true)
	cars.refresh(true)
	var stray := 0
	for i in cars.n:
		if cars.alive[i] == 1 and cars.r_live[cars.road[i]] == 0:
			stray += 1
	var lb: Vector2 = s._xz(-118.19, 33.7625)
	var near_lb := 0
	for i in range(0, cars.n, 11):
		if cars.alive[i] == 1 and cars._pts[cars.road[i]][0].distance_to(lb) < 4500.0:
			near_lb += 11
	check(stray == 0 and near_lb > 10000 and cars.live < cars.n, "key 0 goes to Long Beach; its roads fill (%d cars near it) and Downtown's are let go (%d strays)" % [near_lb, stray])
	for k2 in 90:
		s._traffic_step(1.0 / 30.0)
	# ---- the Metro
	var metro = s.metro
	var light := 0
	var moved_trains := 0
	var at_stops := 0
	var d0 := []
	for line in metro.lines:
		for train in line["trains"]:
			d0.append(float(train["d"]))
		if bool(line["light"]):
			light += 1
	for k2 in 900:
		metro.step(0.1)
	var q2 := 0
	for line in metro.lines:
		for train in line["trains"]:
			if absf(float(train["d"]) - float(d0[q2])) > 50.0:
				moved_trains += 1
			if float(train["wait"]) > 0.0:
				at_stops += 1
			q2 += 1
	check(metro.lines.size() >= 10 and light >= 6 and metro.running >= 60, "the Metro's lines run (%d tracks, %d trains)" % [metro.lines.size(), metro.running])
	check(moved_trains > metro.running * 0.6 and at_stops > 3, "in 90 s %d trains have moved on and %d are standing at stations" % [moved_trains, at_stops])
	var a_line := 0
	for line in metro.lines:
		if str(line["ref"]) == "A":
			a_line = maxi(a_line, (line["stops"] as PackedFloat32Array).size())
	check(a_line >= 30, "the A Line, Long Beach to Azusa, stops at %d stations in the region" % a_line)
	# ---- along the streets, and the newer landmarks
	var named := {}
	for d in s.landmarks.drawn:
		named[str(d[0])] = true
	var theatres: Array = s.map["landmarks"].filter(func(l): return str(l["kind"]) == "marquee")
	check(theatres.size() >= 20, "%d theatres have their marquees and blade signs, Broadway's among them" % theatres.size())
	for want in ["Cinerama Dome", "Original Tommy's", "L.A. Live", "Eastern Columbia Building"]:
		check(named.has(want), "%s is there" % want)
	var on_broadway := 0
	for th in theatres:
		var at := Vector2(float(th["c"][0]), float(th["c"][1]))
		if at.x > 2600.0 and at.x < 3400.0 and at.y > 4000.0 and at.y < 5100.0:
			on_broadway += 1
	check(on_broadway >= 10, "%d of them in the Broadway theatre district" % on_broadway)
	check(s._signals.size() > 300, "%d junctions with signals" % s._signals.size())
	s._go_to(1)
	s._stream(true)
	var sq_dt: Node3D = s.squares[s._square_of(Vector2(2900, 4500))]["detail"]
	if sq_dt == null:
		s._detail(s._square_of(Vector2(2900, 4500)))
		sq_dt = s.squares[s._square_of(Vector2(2900, 4500))]["detail"]
	var instances := 0
	for ch in sq_dt.get_children():
		if ch is MultiMeshInstance3D:
			instances += (ch as MultiMeshInstance3D).multimesh.instance_count
	check(instances > 100, "downtown's streets have trees and street lights (%d in one square)" % instances)
	# ---- the screen, saving
	s._update_hud()
	await process_frame
	check(str(s._hud_right.text).contains("Mayor Zora") and str(s._hud_msg.text).contains("Mayor Zora") or str(s._hud_right.text).contains("Mayor Zora"),
		"Zora is the Mayor of Los Angeles: %s" % str(s._hud_right.text).get_slice("\n", 0))
	check(str(s._hud_right.text).contains("cars on the region's roads") and str(s._hud_right.text).contains("trains running"), "it says how many cars and trains: %s" % str(s._hud_right.text).get_slice("\n", 2))
	check(str(s._hud_top.text).contains("above the sea") and (s._hud_right as Label).get_global_rect().end.x <= 1280.0, "the readout says where you are and how high, and fits on the screen")
	check(s.banner_count > 100 and s.city_hall_banner != null and s.city_hall_banner.mesh != null,
		"Mayor Zora's banners hang on %d buildings round Downtown, and across the front of City Hall" % s.banner_count)
	var on_poles := 0
	var sq_d: Node3D = s.squares[s._square_of(Vector2(2900, 4500))]["detail"]
	for ch in sq_d.get_children():
		if ch is MultiMeshInstance3D and (ch as MultiMeshInstance3D).multimesh.mesh == s._banner_mesh:
			on_poles += (ch as MultiMeshInstance3D).multimesh.instance_count
	check(on_poles > 20, "and on the street lights (%d in one square downtown)" % on_poles)
	check(s.save() and FileAccess.file_exists(SAVE), "saves to its own file")
	var cam: Vector3 = s.rig.position
	s.queue_free()
	await process_frame
	var s2: Node3D = await _open()
	check(Vector2(s2.rig.position.x, s2.rig.position.z).distance_to(Vector2(cam.x, cam.z)) < 1.0, "and opens where it was left")
	s2.queue_free()
	await process_frame
	var after := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	check(after == before, "the 1827 save is untouched")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)
