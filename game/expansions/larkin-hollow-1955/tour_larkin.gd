extends SceneTree
## A drive around Hill Valley for the highlight video, filmed with Godot's movie maker (needs a display; Xvfb on a server):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --write-movie /tmp/hv.avi \
##       --fixed-fps 30 --resolution 1280x720 -s res://expansions/larkin-hollow-1955/tour_larkin.gd [-- only=2,3 probe]
## The town is a fresh one, grown the way shots_larkin.gd grows it: a boulevard, a new neighbourhood, the freeway with its
## ramps, and the monorail, all planned on the build bar and built by the game's own crews over game time. Then the
## Kettle is driven by this script along the town's roads (a route found through the traffic's own network of junctions,
## kept to the right-hand lane) instead of by the keys. Each clip's first and last frames are printed as
## "CLIP <n> <name> <first> <last>" so the edit can cut the settling frames away.

var s: Node3D
var only: Array = []
var frame := 0
var probe := false

## [name, waypoints (x, z, ...) or "@view", the view [x, z, yaw, pitch, distance] (empty for a drive), seconds, m/s, hour,
## camera distance, pitch]
const CLIPS := [
	["the_square", "@view", [215.0, 120.0, 40.0, -22.0, 170.0], 6.0, 0.0, 16.6, 0.0, 0.0],
	["main_street", [-22.0, 130.0, 215.0, 120.0, 520.0, 150.0], [], 14.0, 13.0, 15.8, 12.0, -18.0],
	["the_freeway_and_the_monorail", [72.0, 552.5, -700.0, 552.5], [], 16.0, 24.0, 16.4, 15.0, -17.0],
	["cedar_heights", [150.0, -520.0, 300.0, -700.0, 450.0, -820.0], [], 12.0, 11.0, 17.3, 12.0, -18.0],
	["the_square_at_night", [100.0, 130.0, 215.0, 120.0, 400.0, 60.0], [], 9.0, 9.0, 20.6, 12.0, -16.0],
	["up_the_ramp", [-340.0, 624.0, -116.0, 567.5, 488.9, 562.8], [], 11.0, 18.0, 11.0, 14.0, -18.0],
]
const PREROLL := 45


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
		if a == "probe":
			probe = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://larkin_tour.json"))
	s = load("res://expansions/larkin-hollow-1955/larkin.tscn").instantiate()
	s.set("save_path", "user://larkin_tour.json")
	root.add_child(s)
	_run.call_deferred()


func _tick() -> void:
	await process_frame
	frame += 1


func _run() -> void:
	for k in 5:
		await _tick()
	s._hud_help.visible = false
	_grow_the_town()
	if probe:
		_probe()
		quit()
		return
	for i in CLIPS.size():
		if not only.is_empty() and not only.has(str(i + 1)):
			continue
		await _clip(i + 1, CLIPS[i])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://larkin_tour.json"))
	quit()


## As shots_larkin.gd: a boulevard, a residential zone, the freeway with two ramps and the roads to them, then the
## monorail with its four kinds of station; the crews build it all over game time.
func _grow_the_town() -> void:
	var bd = s.build
	s.state["speed"] = 1
	s.state["t_min"] = 100.0 * 1440.0
	bd.toggle_bar()
	bd.pick_tool("boulevard")
	for p in [Vector2(-120, 600), Vector2(-120, 760), Vector2(-20, 880)]:
		bd.click(p)
	bd.finish_route()
	bd.approve()
	bd.pick_tool("residential")
	bd.click(Vector2(600, 600))
	bd.click(Vector2(840, 830))
	bd.approve()
	bd.pick_tool("freeway")
	for p in [Vector2(-700, 560), Vector2(500, 560), Vector2(1100, 300)]:
		bd.click(p)
	bd.finish_route()
	bd.approve()
	bd.pick_tool("ramp")
	bd.click(Vector2(0, 560))
	bd.click(Vector2(140, 610))
	bd.approve()
	bd.pick_tool("ramp")
	bd.click(Vector2(-200, 560))
	bd.click(Vector2(-340, 624))
	bd.approve()
	bd.pick_tool("street")
	bd.click(Vector2(504, 608))
	bd.click(Vector2(600, 632))
	bd.finish_route()
	bd.approve()
	bd.pick_tool("backroad")
	for p in [Vector2(640, 896), Vector2(640, 850), Vector2(720, 830)]:
		bd.click(p)
	bd.finish_route()
	bd.approve()
	bd.pick_tool("backroad")
	bd.click(Vector2(-340, 624))
	bd.click(Vector2(-248, 608))
	bd.finish_route()
	bd.approve()
	bd.toggle_bar()
	for d in 460:
		s.advance(1440.0)
	bd.stale()
	s.mono.toggle()
	bd.toggle_bar()
	bd.pick_tool("monorail")
	for p in [Vector2(-32, 850), Vector2(-120, 700), Vector2(-300, 560), Vector2(-640, 560)]:
		bd.click(p)
	bd.finish_route()
	bd.approve()
	for tool_at in [["st_stop", Vector2(-52, 828)], ["st_main", Vector2(-100, 735)], ["st_parkride", Vector2(-400, 530)], ["st_frontage", Vector2(-540, 560)]]:
		bd.pick_tool(tool_at[0])
		bd.click(tool_at[1])
		bd.approve()
	bd.toggle_bar()
	for d in 130:
		s.advance(1440.0)
	bd.stale()
	# A weekday: the monorail runs and the crews are out.
	var day := int(float(s.state["t_min"]) / 1440.0) + 1
	while (6 + day) % 7 != 2:
		day += 1
	s.state["t_min"] = day * 1440.0 + 8.0 * 60.0
	for k in 900:
		s.mono.frame(0.1, true)
		s.traffic.step(0.1)


func _probe() -> void:
	for k in s.landmarks:
		print("landmark ", k, " ", s.landmarks[k])
	var t = s.traffic
	t.ensure()
	print("junctions ", t.pos.size(), " edges ", t.edges.size())
	var kinds := {}
	for e in t.edges:
		kinds[str(e["kind"])] = int(kinds.get(str(e["kind"]), 0)) + 1
	print(kinds)
	for i in CLIPS.size():
		var c: Array = CLIPS[i]
		if c[1] is Array:
			var r := _route(c[1])
			var pts: PackedVector2Array = r[0]
			var ys: PackedFloat32Array = r[1]
			var marks: Array = []
			for k in range(0, pts.size(), 150):
				marks.append("(%d,%d h%d)" % [int(pts[k].x), int(pts[k].y), int(ys[k] - float(s.ground(pts[k].x, pts[k].y)))])
			print("clip ", i + 1, " route ", pts.size(), " m ", " ".join(marks))
	for k in t.edges.size():
		var e: Dictionary = t.edges[k]
		if str(e["kind"]) in ["exit", "entry", "end"]:
			var line: PackedVector2Array = e["path"]
			print(e["kind"], " ", k, " from ", t.pos[int(e["from"])], " to ", t.pos[int(e["to"])], " ", line[0], "->", line[line.size() - 1])


func _set_hour(h: float) -> void:
	s.state["t_min"] = floorf(float(s.state["t_min"]) / 1440.0) * 1440.0 + h * 60.0


func _clip(n: int, c: Array) -> void:
	_set_hour(float(c[5]))
	if str(c[1]) == "@view":
		var view: Array = c[2]
		s._set_mode("free", false)
		s.rig.chase = null
		var x := float(view[0])
		var z := float(view[1])
		s.rig.position = Vector3(x, s.ground(x, z), z)
		s.rig.pitch_deg = float(view[3])
		s.rig.distance = float(view[4])
		s._hud_msg.text = ""
		var view_frames := int(float(c[3]) * 30.0)
		for k in PREROLL + view_frames:
			s.rig.yaw_deg = float(view[2]) + 14.0 * float(maxi(k - PREROLL, 0)) / view_frames
			s.rig._apply()
			if k == PREROLL:
				print("CLIP %d %s %d" % [n, c[0], frame])
			await _tick()
		print("CLIP %d %s END %d" % [n, c[0], frame])
		return
	var route := _route(c[1])
	var pts: PackedVector2Array = route[0]
	var ys: PackedFloat32Array = route[1]
	if pts.size() < 20:
		push_error("no route for " + str(c[0]))
		return
	var v := _speeds(pts, route[2], float(c[4]))
	_place(pts, ys, 0.0, v[0])
	s._set_mode("drive", false)
	s.rig.distance = float(c[6])
	s.rig.pitch_deg = float(c[7])
	s.rig.yaw_deg = rad_to_deg(s.kettle.rotation.y)
	s.rig.position = s.kettle.position
	s.rig._apply()
	s._hud_msg.text = ""
	var total := pts.size() - 1
	var d := 0.0
	var frames := int(float(c[3]) * 30.0) + PREROLL
	var cur: float = v[0]
	for k in frames:
		if k == PREROLL:
			print("CLIP %d %s %d" % [n, c[0], frame])
		var i := clampi(int(d), 0, total - 1)
		var sp: float = lerpf(v[i], v[i + 1], d - float(i))
		# A car ahead on the route: the Kettle brakes for it and waits behind it, as you would.
		var gap := _clear_ahead(pts, ys, d, 45.0)
		cur = move_toward(cur, minf(sp, sqrt(2.0 * 4.5 * maxf(gap, 0.0))), (3.0 if sp > cur else 9.0) / 30.0)
		d = minf(d + cur / 30.0, float(total))
		_place(pts, ys, d, cur)
		await _tick()
	print("CLIP %d %s END %d (%d of %d m)" % [n, c[0], frame, int(d), total])
	s.kettle_speed = 0.0


## How far along the route the Kettle can go before it would be in a car (looking `reach` metres ahead).
func _clear_ahead(pts: PackedVector2Array, ys: PackedFloat32Array, d: float, reach: float) -> float:
	var last := pts.size() - 2
	var step := 3.0  # from just ahead: a car stopped behind the Kettle isn't in its way
	while step <= reach:
		var i := clampi(int(d + step), 0, last)
		var f := (pts[i + 1] - pts[i]).normalized()
		if s.traffic.room_at(pts[i], f, ys[i]) < 0.4:
			return step - 1.0
		step += 3.0
	return INF


func _place(pts: PackedVector2Array, ys: PackedFloat32Array, d: float, speed: float) -> void:
	var i := clampi(int(d), 0, pts.size() - 2)
	var t := clampf(d - float(i), 0.0, 1.0)
	var p := pts[i].lerp(pts[i + 1], t)
	var ahead := pts[mini(i + 4, pts.size() - 1)] - pts[maxi(i - 3, 0)]
	var y := lerpf(ys[i], ys[i + 1], t)
	var rise := ys[mini(i + 3, ys.size() - 1)] - ys[maxi(i - 3, 0)]
	s.kettle.position = Vector3(p.x, y, p.y)
	s.kettle.rotation = Vector3(atan2(rise, maxf(ahead.length(), 0.1)), atan2(-ahead.x, -ahead.y), 0.0)
	s.kettle_speed = speed


func _speeds(pts: PackedVector2Array, tops: PackedFloat32Array, top: float) -> PackedFloat32Array:
	var n := pts.size()
	var v := PackedFloat32Array()
	v.resize(n)
	for i in n:
		var a := pts[maxi(i - 8, 0)]
		var b := pts[i]
		var e := pts[mini(i + 8, n - 1)]
		var turn := absf(angle_difference((b - a).angle(), (e - b).angle())) if a != b and b != e else 0.0
		v[i] = minf(minf(top, tops[i]), sqrt(2.2 * 16.0 / maxf(turn, 0.001)))
	for i in range(1, n):
		v[i] = minf(v[i], sqrt(v[i - 1] * v[i - 1] + 2.0 * 2.0))
	for i in range(n - 2, -1, -1):
		v[i] = minf(v[i], sqrt(v[i + 1] * v[i + 1] + 2.0 * 3.0))
	for i in n:
		v[i] = maxf(v[i], 3.0)
	return v


func _nearest_node(p: Vector2) -> int:
	var t = s.traffic
	var best := -1
	var gap := INF
	for i in t.pos.size():
		if (t.outs[i] as Array).is_empty():
			continue
		var g := p.distance_to(t.pos[i])
		if g < gap:
			gap = g
			best = i
	return best


## The quickest way between junctions over the traffic's network (time by each stretch's speed).
func _path(a: int, b: int) -> Array:
	var t = s.traffic
	var best := {a: 0.0}
	var via := {}
	var open: Array = [[0.0, a]]
	while not open.is_empty():
		var low := 0
		for q in open.size():
			if float(open[q][0]) < float(open[low][0]):
				low = q
		var cur: Array = open[low]
		open.remove_at(low)
		var at := int(cur[1])
		if at == b:
			break
		if float(cur[0]) > float(best.get(at, INF)):
			continue
		for ei: int in t.outs[at]:
			var e: Dictionary = t.edges[ei]
			if not bool(e.get("ok", true)):
				continue
			var to := int(e["to"])
			var cost := float(cur[0]) + float(e["len"]) / maxf(float(e["v"]), 1.0)
			if cost < float(best.get(to, INF)):
				best[to] = cost
				via[to] = ei
				open.append([cost, to])
	var out: Array = []
	var node := b
	while node != a and via.has(node):
		var ei := int(via[node])
		out.push_front(ei)
		node = int(t.edges[ei]["from"])
	return out


## The route through the waypoints, in 1 m steps along the right-hand lane: [points, heights, speed limits].
func _route(way: Array) -> Array:
	var t = s.traffic
	t.ensure()
	var legs: Array = []
	var nodes: Array = []
	for i in range(0, way.size(), 2):
		nodes.append(_nearest_node(Vector2(float(way[i]), float(way[i + 1]))))
	for i in nodes.size() - 1:
		legs.append_array(_path(int(nodes[i]), int(nodes[i + 1])))
	var raw := PackedVector2Array()
	var hs := PackedFloat32Array()
	var lim := PackedFloat32Array()
	for ei: int in legs:
		var e: Dictionary = t.edges[ei]
		var line: PackedVector2Array = e["path"]
		var cum: PackedFloat32Array = e["cum"]
		var h: PackedFloat32Array = e["h"]
		var length := float(e["len"])
		var lat := 1.4 if int(e["lanes"]) == 2 else 0.0
		var d := 0.0
		var i := 0
		while d < length:
			while i < cum.size() - 2 and cum[i + 1] < d:
				i += 1
			var f := clampf((d - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001), 0.0, 1.0)
			var mid := line[i].lerp(line[i + 1], f)
			var dir := (line[i + 1] - line[i]).normalized()
			var p := mid + Vector2(-dir.y, dir.x) * (lerpf(float(e["off0"]), float(e["off1"]), d / length) + lat)
			var y: float = s.road_y(p) + 0.01
			if not h.is_empty():
				y = float(s.ground(mid.x, mid.y)) + t.DECK * lerpf(h[i], h[i + 1], f) + 0.16 + 0.01
			if raw.is_empty() or raw[raw.size() - 1].distance_to(p) > 0.4:
				raw.append(p)
				hs.append(y)
				lim.append(maxf(float(e["v"]) * 1.15, 18.0))
			d += 1.0
	for _round in 6:
		var sm := raw.duplicate()
		for k in range(2, raw.size() - 2):
			sm[k] = (raw[k - 2] + raw[k - 1] + raw[k] + raw[k + 1] + raw[k + 2]) / 5.0
		raw = sm
	return [raw, hs, lim]
