extends SceneTree
## A drive around Los Angeles for the highlight video, filmed with Godot's movie maker (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --write-movie /tmp/la.avi \
##       --fixed-fps 30 --resolution 1280x720 -s res://expansions/los-angeles-today/tour_la.gd [-- only=1,3]
## The car is the player's car in drive mode, steered along real roads by this script (it follows a street by name from a
## starting point) instead of by the keys; the city, its traffic, trains and lights run as they do in play. Each clip's
## first and last frames are printed as "CLIP <n> <name> <first> <last>" so the edit can cut the settling frames away.

var s: Node3D
var only: Array = []
var frame := 0

## [name, lon, lat, bearing°, street (part of its name or ref; "" = straight on), seconds, m/s, hour, camera distance, pitch]
const CLIPS := [
	["griffith_park_to_downtown", "#-1420,-3200", 0.0, 152.0, "@view", 6.0, 0.0, 16.3, 900.0, -15.0],
	["hollywood_boulevard", -118.3440, 34.1016, 90.0, "Hollywood Boulevard", 13.0, 14.0, 16.2, 14.0, -26.0],
	["sunset_strip", -118.3850, 34.0912, 80.0, "Sunset Boulevard", 13.0, 15.0, 16.6, 14.0, -26.0],
	["wilshire_koreatown", -118.3115, 34.0617, 90.0, "Wilshire", 13.0, 15.0, 13.5, 14.0, -26.0],
	["broadway_banners", -118.2545, 34.0440, 35.0, "Broadway", 13.0, 12.0, 15.0, 13.0, -22.0],
	["sixth_street_viaduct", -118.2330, 34.0399, 95.0, "6th Street", 12.0, 15.0, 16.5, 18.0, -20.0],
	["the_110_into_downtown", -118.2740, 34.0280, 15.0, "Harbor Freeway", 9.5, 21.0, 15.6, 18.0, -22.0],
	["vincent_thomas_bridge", "@Vincent Thomas Bridge", 380.0, 70.0, "Seaside", 12.0, 22.0, 16.2, 20.0, -18.0],
	["palos_verdes_drive", "#-10161,38046", 0.0, 100.0, "Palos Verdes Drive", 13.0, 16.0, 16.6, 15.0, -22.0],
	["ocean_avenue_santa_monica", "@Pacific Wheel", 300.0, 140.0, "Ocean Avenue", 12.0, 13.0, 16.75, 14.0, -24.0],
	["the_101_through_hollywood", -118.3300, 34.1060, 135.0, "Hollywood Freeway", 12.0, 24.0, 15.9, 18.0, -22.0],
	["pacific_coast_highway", "#-19837,8005", 0.0, 120.0, "Pacific Coast Highway", 12.0, 20.0, 16.7, 16.0, -20.0],
]
const PREROLL := 50  # frames to let the camera settle and the squares load; cut in the edit
const SKIP := ["footway", "path", "steps", "track", "service", "pedestrian", "cycleway"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_tour.json"))
	s = load("res://expansions/los-angeles-today/la.tscn").instantiate()
	s.set("save_path", "user://la_tour.json")
	root.add_child(s)
	_run.call_deferred()


func _tick() -> void:
	if frame % 15 == 0:
		_trim_cars()
	await process_frame
	frame += 1


## The traffic's car meshes have room for 160,000 cars; the slots are handed out lowest first, so everything past the
## highest slot ever used is empty. Drawing only up to there gives the same picture, four times faster on a software
## renderer (the owner's GPU doesn't notice the difference).
func _trim_cars() -> void:
	var t = s.traffic
	var free: PackedInt32Array = t.get("_free")
	var n := int(t.get("n"))
	var j := 0
	while j < free.size() and free[j] == n - 1 - j:
		j += 1
	var used := n - j  # slots at or above this have never been used
	var per := ceili(float(used) / 16.0) + 64
	for mm: MultiMesh in t.get("_mm"):
		mm.visible_instance_count = mini(per, mm.instance_count)


func _run() -> void:
	for k in 5:
		await _tick()
	s._hud_keys.visible = false
	s.build.set_speed(0)
	s.detail_reach = 1300.0
	# Two shadow splits out to 500 m instead of four out to 1200 m: the same shadows near the car, a quarter of the work.
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.sun.directional_shadow_max_distance = 500.0
	if OS.get_cmdline_user_args().has("probe"):
		for c in CLIPS:
			if str(c[4]) == "@view":
				continue
			var r := _route(_start(c), float(c[3]), str(c[4]), float(c[6]) * (float(c[5]) + PREROLL / 30.0) + 60.0)
			var pts: PackedVector2Array = r[0]
			var ys: PackedFloat32Array = r[1]
			var want := float(c[6]) * (float(c[5]) + PREROLL / 30.0)
			var names: Array = []
			for f in [0.0, 0.33, 0.66, 0.99]:
				var k := int(f * maxf(pts.size() - 1, 0))
				if pts.size() > 0:
					names.append("%s/%s@%dm" % [s._road_name(pts[k], ys[k]), s.neighbourhood(pts[k]), int(ys[k])])
			if pts.size() == 0 or str(c[0]) == "the_110_into_downtown":
				var at0 := _start(c)
				var seen := {}
				for dz in range(-12, 13):
					for dx in range(-12, 13):
						for seg: Vector2i in s._segs_near(Vector2i(floori(at0.x / 32.0) + dx, floori(at0.y / 32.0) + dz)):
							var nm := "%s|%s|%s" % [s.names[s.r_name[seg.x]], s.names[s.r_ref[seg.x]], s.kind_of(seg.x)]
							if not seen.has(nm) and not s.kind_of(seg.x) in SKIP:
								seen[nm] = true
				print("  near ", c[0], " at ", at0, ": ", seen.keys())
				if str(c[4]) != "":
					var bestp := Vector2.ZERO
					var bd := INF
					for ri in s.nr:
						if _named(ri, str(c[4])) and not s.kind_of(ri) in SKIP:
							var a := int(s.r_poff[ri])
							for q in range(a, int(s.r_poff[ri + 1])):
								var g: float = (s.all_pts[q] as Vector2).distance_to(at0)
								if g < bd:
									bd = g
									bestp = s.all_pts[q]
					print("  nearest ", c[4], " ", bestp, " ", int(bd), " m away")
			var steep := 0.0
			var at_k := 0
			for k in range(1, ys.size()):
				var g := absf(ys[k] - ys[k - 1]) / maxf(pts[k].distance_to(pts[k - 1]), 0.3)
				if g > steep:
					steep = g
					at_k = k
			if OS.get_cmdline_user_args().has("trace") and str(c[0]) == "sixth_street_viaduct":
				for k in range(0, pts.size(), 20):
					print("  at ", k, " ", pts[k], " ", ys[k])
			print(c[0], " steepest ", snappedf(steep * 100.0, 0.1), "% at ", at_k, " m: ", pts[at_k], " ", ys[maxi(at_k - 2, 0)], " -> ", ys[mini(at_k + 2, ys.size() - 1)])
			print(c[0], " route ", pts.size(), " m (want ", int(want), ") ", names)
		quit()
		return
	for i in CLIPS.size():
		if not only.is_empty() and not only.has(str(i + 1)):
			continue
		await _clip(i + 1, CLIPS[i])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://la_tour.json"))
	quit()


## Where a clip starts: a place by longitude and latitude, or so many metres back from a landmark along the way it goes.
func _start(c: Array) -> Vector2:
	if c[1] is String and str(c[1]).begins_with("#"):
		var xz := str(c[1]).trim_prefix("#").split(",")
		return Vector2(float(xz[0]), float(xz[1]))
	if c[1] is String:
		for lm in s.map["landmarks"]:
			if "@" + str(lm["n"]) == str(c[1]) and lm["c"] is Array:
				var way := Vector2(sin(deg_to_rad(float(c[3]))), -cos(deg_to_rad(float(c[3]))))
				return Vector2(float(lm["c"][0]), float(lm["c"][1])) - way * float(c[2])
		push_error("no landmark " + str(c[1]))
		return Vector2.ZERO
	return s._xz(float(c[1]), float(c[2]))


func _set_hour(h: float) -> void:
	s.build.state["t_min"] = float(s.build.day()) * 1440.0 + h * 60.0
	s.hour = h
	s._update_sun()


func _clip(n: int, c: Array) -> void:
	_set_hour(float(c[7]))
	var at: Vector2 = _start(c)
	if str(c[4]) == "@view":
		# A look over the city from the hills: the camera turns slowly; nobody's driving.
		if s.mode == "drive":
			s.toggle_drive()
		s._view_to(Vector3(at.x, 0, at.y), float(c[3]), float(c[9]), float(c[8]))
		s.env.fog_density = 0.00004 * clampf(2500.0 / float(c[8]), 0.06, 1.0)
		s._stream(true)
		for k in 64:
			s._traffic_step(0.1)
		s._hud_msg.text = ""
		for k in PREROLL:
			await _tick()
		var view_first := frame
		var view_frames := int(float(c[5]) * 30.0)
		for k in view_frames:
			s.rig.yaw_deg = float(c[3]) + 9.0 * float(k) / view_frames
			s.rig._apply()
			await _tick()
		print("CLIP %d %s %d %d" % [n, c[0], view_first, frame])
		return
	var route := _route(at, float(c[3]), str(c[4]), float(c[6]) * (float(c[5]) + PREROLL / 30.0) + 60.0)
	var pts: PackedVector2Array = route[0]
	var ys: PackedFloat32Array = route[1]
	if pts.size() < 20:
		push_error("no route for " + str(c[0]))
		return
	var v := _speeds(pts, float(c[6]))
	s.env.fog_density = 0.00004
	s.mode = "drive"
	s.rig.distance = float(c[8])
	s.rig.pitch_deg = float(c[9])
	var d := 0.0
	_place(pts, ys, 0.0, v[0])
	s.rig.position = s.car.position
	s.rig.yaw_deg = rad_to_deg(s.car.rotation.y)
	s.rig._apply()
	s._stream(true)
	for k in 64:
		s._traffic_step(0.1)
	s._hud_msg.text = ""
	var total := pts.size() - 1  # metres: the route is in 1 m steps
	var first := -1
	var last_frame := int(float(c[5]) * 30.0) + PREROLL
	var cur: float = v[0]
	for k in last_frame:
		if k == PREROLL:
			first = frame
		var i := clampi(int(d), 0, total - 1)
		var sp: float = lerpf(v[i], v[i + 1], d - float(i))
		# A car ahead on the route: brake for it and wait behind it, as you would (not drive through it).
		var gap := _clear_ahead(pts, ys, d, 50.0)
		cur = move_toward(cur, minf(sp, sqrt(2.0 * 4.5 * maxf(gap, 0.0))), (3.0 if sp > cur else 9.0) / 30.0)
		d = minf(d + cur / 30.0, float(total))
		_place(pts, ys, d, cur)
		await _tick()
	print("CLIP %d %s %d %d  (%d m of %s)" % [n, c[0], first, frame, int(d), c[4]])


## How far along the route the car can go before it would be in another car (looking `reach` metres ahead, from just
## ahead of it: a car stopped behind isn't in its way).
func _clear_ahead(pts: PackedVector2Array, ys: PackedFloat32Array, d: float, reach: float) -> float:
	var last := pts.size() - 2
	var step := 3.0
	while step <= reach:
		var i := clampi(int(d + step), 0, last)
		var f := (pts[i + 1] - pts[i]).normalized()
		if float(s.traffic.room_at(pts[i], f, ys[i] + 0.2)) < 0.4:
			return step - 1.0
		step += 3.0
	return INF


## Puts the car at a distance along the route, facing along it.
func _place(pts: PackedVector2Array, ys: PackedFloat32Array, d: float, speed: float) -> void:
	var i := clampi(int(d), 0, pts.size() - 2)
	var t := clampf(d - float(i), 0.0, 1.0)
	var p := pts[i].lerp(pts[i + 1], t)
	var ahead := pts[mini(i + 4, pts.size() - 1)] - pts[maxi(i - 3, 0)]
	s.car.position = Vector3(p.x, lerpf(ys[i], ys[i + 1], t), p.y)
	s.car.rotation.y = atan2(-ahead.x, -ahead.y)
	s.car_speed = speed


## How fast to go along the route: the clip's speed, slower into bends, eased in and out.
func _speeds(pts: PackedVector2Array, top: float) -> PackedFloat32Array:
	var n := pts.size()
	var v := PackedFloat32Array()
	v.resize(n)
	for i in n:
		var a := pts[maxi(i - 8, 0)]
		var b := pts[i]
		var e := pts[mini(i + 8, n - 1)]
		var turn := absf(angle_difference((b - a).angle(), (e - b).angle())) if a != b and b != e else 0.0
		var radius := 16.0 / maxf(turn, 0.001)
		v[i] = minf(top, sqrt(2.2 * radius))
	for i in range(1, n):
		v[i] = minf(v[i], sqrt(v[i - 1] * v[i - 1] + 2.0 * 2.0))
	for i in range(n - 2, -1, -1):
		v[i] = minf(v[i], sqrt(v[i + 1] * v[i + 1] + 2.0 * 3.0))
	for i in n:
		v[i] = maxf(v[i], 3.0)
	return v


func _named(ri: int, want: String) -> bool:
	if want == "":
		return true
	if want.begins_with("="):
		return str(s.names[s.r_ref[ri]]) == want.substr(1)
	return str(s.names[s.r_name[ri]]).contains(want) or str(s.names[s.r_ref[ri]]).contains(want)


## A route along a street: from the stretch of it nearest a place going the given way, on at each junction to the
## same street (else straight on), for a given length. In 1 m steps, in the traffic's first lane.
func _route(at: Vector2, bearing: float, want: String, length: float) -> Array:
	var way := Vector2(sin(deg_to_rad(bearing)), -cos(deg_to_rad(bearing)))
	var best := Vector3i(-1, -1, 0)
	var score := INF
	var c0 := Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			for seg: Vector2i in s._segs_near(c0 + Vector2i(dx, dz)):
				if s.kind_of(seg.x) in SKIP or not _named(seg.x, want):
					continue
				var r: Dictionary = s.road(seg.x)
				var pts: PackedVector2Array = r["pts"]
				var dirv: Vector2 = (pts[seg.y + 1] - pts[seg.y]).normalized()
				for sgn in s._dirs(r):
					var dot := dirv.dot(way) * float(sgn)
					if dot < 0.6:
						continue
					var gap: float = pts[seg.y].distance_to(at) + (1.0 - dot) * 200.0
					if gap < score:
						score = gap
						best = Vector3i(seg.x, seg.y, sgn)
	if best.x < 0:
		return [PackedVector2Array(), PackedFloat32Array()]
	# The stretches, each as [road, from index, to index] in the order driven.
	var legs: Array = []
	var ri := best.x
	var sgn := best.z
	var from := best.y if sgn == 1 else best.y + 1
	var run := 0.0
	var seen := {}
	while run < length and legs.size() < 400:
		var r: Dictionary = s.road(ri)
		var pts: PackedVector2Array = r["pts"]
		var to := pts.size() - 1 if sgn == 1 else 0
		legs.append([ri, from, to])
		seen[ri] = true
		for i in range(from, to, sgn):
			run += pts[i].distance_to(pts[i + sgn])
		# On to the next stretch: the same street if it carries on, else the straightest way that may be driven.
		var dir_in: Vector2 = (pts[to] - pts[to - sgn]).normalized()
		var pick := Vector2i(-1, 0)
		var pick_score := INF
		for e: int in s.ends_of(ri, 1 if sgn == 1 else 0):
			var rj := e >> 1
			if rj == ri or seen.has(rj) or s.kind_of(rj) in SKIP:
				continue
			var side := e & 1
			var sj := 1 if side == 0 else -1
			if not s._dirs(s.road(rj)).has(sj):
				continue
			var qp: PackedVector2Array = s.road(rj)["pts"]
			var start := 0 if sj == 1 else qp.size() - 1
			var dir_out: Vector2 = (qp[start + sj] - qp[start]).normalized()
			var bend := 1.0 - dir_in.dot(dir_out)
			var sc := bend + (0.0 if _named(rj, want) else 3.0)
			if sc < pick_score:
				pick_score = sc
				pick = Vector2i(rj, sj)
		if pick.x < 0 or pick_score > 3.9:
			break
		ri = pick.x
		sgn = pick.y
		from = 0 if sgn == 1 else s.road(ri)["pts"].size() - 1
	# The centre line, then moved over into the first lane, smoothed, in 1 m steps.
	var line := PackedVector2Array()
	var hs := PackedFloat32Array()
	var off := PackedFloat32Array()
	for leg in legs:
		var r: Dictionary = s.road(int(leg[0]))
		var pts: PackedVector2Array = r["pts"]
		var ys: PackedFloat32Array = r["ys"]
		var lift := float(s.LIFT.get(str(r["k"]), 0.1)) + 0.05
		var o: float = s.traffic.offset(r, 1, 0)  # the traffic's own first lane, so the car keeps to a lane as the traffic does
		var a := int(leg[1])
		var b := int(leg[2])
		var step := 1 if b >= a else -1
		for i in range(a, b + step, step):
			if not line.is_empty() and line[line.size() - 1].distance_to(pts[i]) < 0.5:
				continue
			line.append(pts[i])
			hs.append(ys[i] + lift)
			off.append(o)
	var out := PackedVector2Array()
	var out_y := PackedFloat32Array()
	var cum := 0.0
	var i := 0
	var dist := 0.0
	while i < line.size() - 1:
		var seg_len := line[i].distance_to(line[i + 1])
		while dist <= cum + seg_len and seg_len > 0.0:
			var t := (dist - cum) / seg_len
			var p := line[i].lerp(line[i + 1], t)
			var dvec := (line[i + 1] - line[i]) / seg_len
			out.append(p + Vector2(-dvec.y, dvec.x) * lerpf(off[i], off[i + 1], t))
			out_y.append(lerpf(hs[i], hs[i + 1], t))
			dist += 1.0
		cum += seg_len
		i += 1
	# Smooth the corners (several passes of a moving average) so the car doesn't snap round them.
	for _round in 6:
		var sm := out.duplicate()
		for k in range(2, out.size() - 2):
			sm[k] = (out[k - 2] + out[k - 1] + out[k] + out[k + 1] + out[k + 2]) / 5.0
		out = sm
	return [out, out_y]
