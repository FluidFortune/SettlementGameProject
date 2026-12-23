extends SceneTree
## Headless checks for the Los Angeles scenario (the region: the whole of Los Angeles County):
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
	check(s.built_ok and s.squares.size() == 159 * 294, "the region opens: 159 by 294 squares of 768 m, the whole of Los Angeles County")
	check(s.nr > 150000 and int(s.towers["count"]) > 500, "with its streets (%d) and its towers (%d over 40 m)" % [s.nr, int(s.towers["count"])])
	_sun_and_winding(s)
	var tiles := DirAccess.get_files_at(s.DIR + "tiles").size()
	var inside: int = s.g_has.count(1)
	check(tiles == inside and DirAccess.get_files_at(s.DIR + "ground").size() == inside and inside > 20000,
		"each square inside the county line has its buildings and its ground in their own files (%d squares, of %d)" % [inside, s.squares.size()])
	var simi := Vector2(-45714.7, -12934.3)  # Simi Peak, over the line in Ventura County (732 m)
	check(s.g_has[s._square_of(simi)] == 0 and float(s.ground(simi.x, simi.y)) > 650.0 and not s.is_water(s.cover_at(simi.x, simi.y)),
		"beyond the county line the ground goes on, coarsely (Simi Peak, in Ventura County: %d m of 732)" % int(s.ground(simi.x, simi.y)))
	# ---- the ground, against heights the map records. Some of the map's peak heights are its own mistakes (Old Mount
	# Emma at 1 m; Sunset Peak's 1,723 m, where the survey has 1,765): so most of them, and the great summits close.
	var tested := 0
	var close := 0
	var summits := {"Mount San Antonio": 0.0, "Mount Baden-Powell": 0.0, "Mount Islip": 0.0, "Mount Wilson": 0.0, "Mount Lukens": 0.0,
		"San Pedro Hill": 0.0, "Mount Orizaba": 0.0, "Thirst": 0.0}
	for p in s.map["places"]:
		if str(p["ele"]) == "" or str(p["k"]) != "peak":
			continue
		var at := Vector2(float(p["p"][0]), float(p["p"][1]))
		var off := absf(float(s.ground(at.x, at.y)) - str(p["ele"]).to_float())
		tested += 1
		close += 1 if off < 12.0 else 0
		if summits.has(str(p["n"])):
			summits[str(p["n"])] = maxf(float(summits[str(p["n"])]), off + 0.001)
	var worst := 0.0
	for n in summits:
		worst = maxf(worst, 99.0 if float(summits[n]) == 0.0 else float(summits[n]))
	check(tested >= 200 and close >= tested * 0.85 and worst < 12.0,
		"the hills are where they are: %d of %d peaks within 12 m of their recorded heights; Mount Baldy, Baden-Powell, Islip, Wilson, Lukens, San Pedro Hill, Catalina's Orizaba and San Clemente's Thirst all within %.1f m" % [close, tested, worst])
	var lowest := INF
	var highest := -INF
	for cj in s.cgz:
		for ci in s.cgx:
			var h: float = s._ch(ci, cj)
			lowest = minf(lowest, h)
			highest = maxf(highest, h)
	check(lowest < 0.0 and highest > 3000.0, "from the sea to %d m (Mount San Antonio, Mount Baldy, on the county line)" % int(highest))
	var bay: Vector2 = s._xz(-118.53 + 0.04, 33.96)
	var bi := clampi(roundi((bay.x - s.x0) / s.cell), 0, s.gx - 1)
	var bj := clampi(roundi((bay.y - s.z0) / s.cell), 0, s.gz - 1)
	check(s.is_water(s.cover_ij(bi, bj)) and absf(float(s.ground(bay.x, bay.y)) + 0.3) < 0.05, "Santa Monica Bay is the sea, flat at the shore's datum")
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
	# (Through Woodland Hills and Calabasas the map draws them closer than 12 ft lanes and full shoulders allow: there
	# they overlap by up to 3 m, at 5 of the 29 places; so not more than one in four.)
	check(gaps.size() >= 12 and absf(median) < 1.0 and overlaps * 4 <= gaps.size(),
		"where the 101 is four lanes each way, its carriageways drawn at 12 ft a lane fill the space the map gives them: median gap %.1f m between them, at %d places (%d overlapping)" % [median, gaps.size(), overlaps])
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
	# Your car among them (owner, 19 Dec: "the Kettle literally drives THROUGH traffic"): set down in a lane of a busy
	# street between two cars and driven ahead, it stops against the car in front, and the car behind stops short of it.
	var pair := []
	for key in cars.head:
		var c: int = cars.head[key]
		while c >= 0 and cars.behind[c] >= 0 and pair.is_empty():
			var b2: int = cars.behind[c]
			var r2: Dictionary = s.road(cars.road[c])
			if cars.road[b2] == cars.road[c] and str(r2["k"]) in ["primary", "secondary", "tertiary"] and cars.prog[c] - cars.prog[b2] > 19.0 \
					and cars.prog[b2] > 20.0 and cars.r_len[cars.road[c]] - cars.prog[c] > 40.0 \
					and (cars.pose(c)[1] as Vector2).dot(cars.pose(b2)[1]) > 0.995 and (cars.pose(c)[0] as Vector2).distance_to(Vector2(2900, 4300)) < 350.0:
				pair = [c, b2]
			c = b2
		if not pair.is_empty():
			break
	if pair.is_empty():
		check(false, "found a street with room between two cars for yours")
	else:
		var lead: int = pair[0]
		var rear: int = pair[1]
		var pose0: Array = cars.pose(rear)
		var f0: Vector2 = pose0[1]
		var at0: Vector2 = pose0[0] + f0 * 9.5
		s.car.position = Vector3(at0.x, s.surface(at0, 999.0), at0.y)
		s.car.rotation.y = atan2(-f0.x, -f0.y)
		s.car_speed = 0.0
		s.mode = "drive"
		var least := INF
		var nearest := INF
		var rear_v := INF
		for k2 in 240:
			s.drive_step(1.0 / 30.0, 1.0 if k2 > 120 else 0.0, 0.0)
			s._traffic_step(1.0 / 30.0)
			var here := Vector2(s.car.position.x, s.car.position.z)
			var heading := Vector2(-sin(s.car.rotation.y), -cos(s.car.rotation.y))
			var rm: float = cars.room_at(here, heading, s.car.position.y)
			least = minf(least, rm)
			if k2 > 120:
				nearest = minf(nearest, rm)
			if k2 == 118:
				rear_v = cars.vel[rear] if cars.alive[rear] == 1 and cars.road[rear] == cars.road[lead] else 0.0
		print("  your car among the traffic: least room %.2f m; the car behind, after four seconds, at %.1f m/s" % [least, rear_v])
		check(least > -0.3 and nearest < 2.5, "driven up to the car in front, yours stops against it, never in it (least room %.2f m)" % least)
		check(rear_v < 0.5, "standing in the lane, the car behind stops short of yours (%.1f m/s)" % rear_v)
		s.mode = "free"
		s.car_speed = 0.0
		cars.set_player(Vector2.ZERO, 0.0, false)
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
			print("  off its lanes: car %d on road %d (%s, %.1f m wide, %d lanes, %d points), %.2f m from its line; %.1f m along of %.1f, lane %d, way %d" % [
				i, cars.road[i], s.kind_of(cars.road[i]), float(r["w"]), int(r["lanes"]), pts.size(), best, cars.prog[i], cars.r_len[cars.road[i]], cars.lane[i], cars.way[i]])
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
	s._go_to(5)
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
	check(stray == 0 and near_lb > 10000 and cars.live < cars.n, "key 6 goes to Long Beach; its roads fill (%d cars near it) and Downtown's are let go (%d strays)" % [near_lb, stray])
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
	check(str(s._hud_right.text).contains("cars on the region's roads") and str(s._hud_right.text).contains("trains running"), "it says how many cars and trains: %s" % str(s._hud_right.text).get_slice("\n", 3))
	check(str(s._hud_top.text).contains("above the sea") and (s._hud_right as Label).get_global_rect().end.x <= 1280.0, "the readout says where you are and how high, and fits on the screen")
	check(s.banner_count > 100 and s.city_hall_banner != null and s.city_hall_banner.mesh != null,
		"Mayor Zora's banners hang on %d buildings round Downtown, and across the front of City Hall" % s.banner_count)
	var on_poles := 0
	var sq_d: Node3D = s.squares[s._square_of(Vector2(2900, 4500))]["detail"]
	for ch in sq_d.get_children():
		if ch is MultiMeshInstance3D and (ch as MultiMeshInstance3D).multimesh.mesh == s._banner_mesh:
			on_poles += (ch as MultiMeshInstance3D).multimesh.instance_count
	check(on_poles > 20, "and on the street lights (%d in one square downtown)" % on_poles)
	var built: Dictionary = _building(s)
	check(s.save() and FileAccess.file_exists(SAVE), "saves to its own file")
	var cam: Vector3 = s.rig.position
	s.queue_free()
	await process_frame
	var s2: Node3D = await _open()
	check(Vector2(s2.rig.position.x, s2.rig.position.z).distance_to(Vector2(cam.x, cam.z)) < 1.0, "and opens where it was left")
	var reopened = s2.build
	check(reopened.state["added"].size() == int(built["added"]) and reopened.hidden(str(built["gone"])) and reopened.date_text() == str(built["date"]) and reopened.state["projects"].size() == int(built["projects"]),
		"with what was built, taken down and under way, on the same day (%s)" % reopened.date_text())
	s2.queue_free()
	await process_frame
	var after := FileAccess.get_modified_time(main_save) if FileAccess.file_exists(main_save) else -1
	check(after == before, "the 1827 save is untouched")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)


## Building: take down, renovate, rebuild, build on open ground, a park; crews, working hours; the squares redrawn.
## Two things that were wrong until 22 Dec and showed in no check: the sun stood in the north, and buildings whose
## outline came the other way round were drawn inside out (no sun on them; black under SSAO).
func _sun_and_winding(s: Node3D) -> void:
	var was: float = s.hour
	var bearings := []
	for h: float in [8.0, 12.0, 15.0]:
		s.hour = h
		s._update_sun()
		var to_sun: Vector3 = s.sun.global_transform.basis.z  # (a light shines along its -Z)
		bearings.append(fposmod(rad_to_deg(atan2(to_sun.x, -to_sun.z)), 360.0))  # 0 north (-z), 90 east (+x)
	s.hour = was
	s._update_sun()
	check(absf(bearings[1] - 180.0) < 1.0 and bearings[0] > 100.0 and bearings[0] < 140.0 and bearings[2] > 210.0 and bearings[2] < 240.0,
		"the sun is in the south-east in the morning, due south at noon, south-west at three (bearings %d, %d, %d)" % [int(bearings[0]), int(bearings[1]), int(bearings[2])])
	var backs := 0
	var faces := 0
	for order in 2:
		var ring := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 12), Vector2(8, 12), Vector2(8, 30), Vector2(0, 30)])
		if order == 1:
			ring.reverse()
		var bt = s.new_tri()
		s._draw_one(bt, PackedInt32Array([0, ring.size(), 1000, 2400, 0xC8C0B0, 0, 0, 0, 0, -1, 4]), ring, 0)
		for t in range(0, bt.v.size(), 3):
			faces += 1
			# A front, to the renderer, is wound clockwise seen from the side its normal faces.
			if (bt.v[t + 1] - bt.v[t]).cross(bt.v[t + 2] - bt.v[t]).dot(bt.n[t]) >= 0.0:
				backs += 1
	check(faces == 32 and backs == 0, "a building is drawn facing out whichever way round its outline comes (%d faces, %d inside out)" % [faces, backs])


func _building(s: Node3D) -> Dictionary:
	var b = s.build
	b.set_speed(0)
	check(b.date_text().begins_with("Mon 14 Dec 2026"), "the clock starts on a Monday: %s" % b.date_text())
	var c: Vector2 = s._xz(-118.2900, 34.0610)
	s._view_to(Vector3(c.x, 0, c.y), 200.0, -30.0, 500.0)
	s._stream(true)
	b.toggle_bar()
	check(b.bar_open(), "B opens the build bar")
	# Picking: what's under the middle of the screen, as a click.
	var hit: Dictionary = b.pick(Vector2(640, 360))
	check(hit.has("ground") or str(hit.get("key", "")) != "", "a click finds the building or the ground under it (%s)" % str(hit.get("key", "ground")))
	var keys: Array = b.buildings_in(PackedVector2Array([c + Vector2(-40, -40), c + Vector2(40, -40), c + Vector2(40, 40), c + Vector2(-40, 40)]))
	check(keys.size() >= 3, "dragging across a block picks its buildings (%d)" % keys.size())
	var k0: String = keys[0]
	var i0: Dictionary = b.info(k0)
	var sq := int(i0["sq"])
	b.select([k0])
	check(str(b._panel_text.text).contains("floor") and str(b._panel_text.text).contains("m²"), "picking one says what it is: %s" % str(b._panel_text.text).get_slice("\n", 0))
	# Taking it down.
	b.plan_bulldoze()
	check(not b._ok_btn.disabled and str(b._panel_text.text).contains("working days"), "taking it down is planned: %s" % str(b._panel_text.text).get_slice("\n", 1))
	b.approve()
	check(b.state["projects"].size() == 1 and b.hidden(k0) and s.squares[sq]["detail"] != null, "approved: a crew has it, and its square is drawn again without it (its site draws it)")
	b.state["t_min"] = float(b.day() + (5 - b.weekday())) * 1440.0 + 8.0 * 60.0  # Saturday morning
	var p0 := float(b.state["projects"][0]["prog"])
	var st0 := int(b.state["projects"][0]["stage"])
	b.advance(36.0 * 60.0)
	check(float(b.state["projects"][0]["prog"]) == p0 and int(b.state["projects"][0]["stage"]) == st0, "nobody works at weekends")
	b.advance(60.0 * 24.0 * 10.0)
	check(b.state["projects"].is_empty() and (b.state["edits"][k0] as Dictionary).has("gone") and b.state["lots"].size() == 1, "in ten days it's down and hauled away, a bare lot left")
	# Renovating the next: a new facade, two floors more, flats.
	var k1: String = keys[1]
	var h1 := float(b.info(k1)["h"])
	b.select([k1])
	b.plan_renovate({"facade": 4, "add": 2, "use": 1})
	b.approve()
	b.advance(60.0 * 24.0 * 120.0)
	var i1: Dictionary = b.info(k1)
	check(absf(float(i1["h"]) - h1 - 6.8) < 0.01 and int(i1["kind"]) == 4 and int(i1["col"]) == b._pack(b.FACADES[4][1]) and not b.hidden(k1),
		"renovated: two floors higher (%.1f m), sky blue, flats" % float(i1["h"]))
	# Rebuilding the third as apartments; a park on the bare lot.
	var k2: String = keys[2]
	b.select([k2])
	b.plan_rebuild("apartments", 7)
	check(not b._ok_btn.disabled and str(b._panel_text.text).contains("households"), "rebuilding as apartments: %s" % str(b._panel_text.text).get_slice("\n", 0))
	b.approve()
	var lot: PackedVector2Array = b._unflat(b.state["lots"][0]["poly"])
	b.tool = "build"
	b.plan_build(lot, "park")
	b.approve()
	# Across a street is refused.
	var across: PackedVector2Array = b.lot_from(c + Vector2(-200, -12), c + Vector2(200, 12))
	b.plan_build(across, "offices", 8)
	check(b._ok_btn.disabled and str(b._panel_text.text).contains("street"), "a lot across a street is refused: %s" % str(b._panel_text.text).get_slice("\n", 2))
	b.drop()
	# More projects than crews: the last waits.
	var many: Array = b.buildings_in(PackedVector2Array([c + Vector2(-300, -300), c + Vector2(300, -300), c + Vector2(300, 300), c + Vector2(-300, 300)]))
	var started := 0
	for key: String in many:
		if started >= 12 or b.hidden(key):
			continue
		b.select([key])
		b.plan_bulldoze()
		b.approve()
		started += 1
	var going := 0
	var waiting := 0
	for p in b.state["projects"]:
		if bool(p["crew"]):
			going += 1
		else:
			waiting += 1
	check(going == 12 and waiting >= 1, "twelve crews: %d projects under way, %d waiting" % [going, waiting])
	b.advance(60.0 * 24.0 * 200.0)
	var apts := 0
	for a in b.state["added"]:
		if int(a["kind"]) == 4:
			apts += 1
	check(apts >= 1 and b.state["parks"].size() == 1 and b.state["projects"].is_empty(), "the apartments and the park are finished, and the crews have done the rest")
	# A tower on a lot of its own, drawn with the skyline.
	var lot2: PackedVector2Array = b._unflat(b.state["lots"][b.state["lots"].size() - 1]["poly"])
	var lot_area: float = absf(b._area(lot2))
	b.plan_build(lot2, "tower", 30)
	var tower_ok: bool = not b._ok_btn.disabled
	if tower_ok:
		b.approve()
		b.advance(60.0 * 24.0 * 420.0)
	var tall := 0
	for a in b.state["added"]:
		if float(a["h"]) > 100.0:
			tall += 1
	check(tower_ok and tall >= 1 and s._sky_mi != null, "a 30-floor tower goes up on a cleared lot of %d m² in about a year, and stands on the skyline" % int(lot_area))
	var count := 0
	for ch in s.squares[sq]["detail"].get_children():
		if ch is MeshInstance3D:
			count += 1
	check(s.squares[sq]["detail"] != null and count > 0, "its square is drawn with all of it")
	b.toggle_bar()
	return {"added": b.state["added"].size(), "gone": k0, "date": b.date_text(), "projects": b.state["projects"].size()}
