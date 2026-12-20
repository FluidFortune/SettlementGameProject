extends RefCounted
## The rail lines and the Metro.
##
## Every rail line on the map is drawn where it runs in the open, square by square as each is drawn in
## detail: ballast and two rails at standard gauge (1.435 m); on a viaduct, a deck with its parapets and
## piers. Lines in tunnels aren't drawn (the B and D subway lines are underground all the way). The
## stations' platforms (raised, with a canopy) and the M signs at the subway's entrances are drawn
## everywhere, with the stations' names.
##
## The Metro's trains run their lines: the lines are OpenStreetMap's route relations for the A, B, C, D,
## E and K lines (each direction its own), chained into one track each. A light-rail train is three cars
## of 27 m; a subway train six of 23 m (underground, unseen). Each runs at up to 25 m/s, stops 25 s at
## each station on its line, and at the end of the line waits a minute before its next run.

const GAUGE := 1.435
const LIGHT_CAR := 27.0
const SUBWAY_CAR := 23.0
const VMAX := 25.0
const ACC := 1.1
const DWELL := 25.0
const HEADWAY := 3200.0  # metres between trains on a line, when they set out

var s  # the scene (la.gd)
var rails: Array = []  # [{k, n, pts, ys, b, t}]
var _rail_sq := {}  # square -> [[rail, from point, to point]]
var lines: Array = []  # [{n, ref, colour, pts, ys, u, cum, stops, light, trains: [{d, v, wait, next}]}]
var running := 0
var stations: Array = []
var _mm: MultiMesh
var _buf := PackedFloat32Array()
var _slots := 0
var _t := 0.0


func build() -> void:
	var d: Dictionary = JSON.parse_string(s._unzip("metro.json.gz").get_string_from_utf8())
	for r in d["rails"]:
		var flat: Array = r["p"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if pts.size() < 2:
			continue
		var ri := rails.size()
		rails.append({"k": str(r["k"]), "n": str(r["n"]), "pts": pts, "ys": PackedFloat32Array(r["y"]), "b": int(r["b"]) == 1, "t": int(r["t"]) == 1})
		var run_sq := -1
		var run_from := 0
		for i in pts.size() - 1:
			var k: int = s._square_of((pts[i] + pts[i + 1]) / 2.0)
			if k != run_sq:
				if run_sq >= 0:
					_add_run(run_sq, ri, run_from, i)
				run_sq = k
				run_from = i
		_add_run(run_sq, ri, run_from, pts.size() - 1)
	for ln in d["lines"]:
		var flat: Array = ln["p"]
		var pts := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			pts.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if pts.size() < 2:
			continue
		var cum := PackedFloat32Array([0.0])
		for i in pts.size() - 1:
			cum.append(cum[i] + pts[i].distance_to(pts[i + 1]))
		var colour := Color(0.8, 0.8, 0.82)
		if str(ln.get("colour", "")).begins_with("#"):
			colour = Color.html(str(ln["colour"]))
		var line := {"n": str(ln["n"]), "ref": str(ln["ref"]), "colour": colour, "pts": pts, "ys": PackedFloat32Array(ln["y"]),
			"u": PackedByteArray(ln["u"]), "cum": cum, "stops": PackedFloat32Array(ln.get("stops", [])), "light": str(ln["route"]) != "subway",
			"trains": []}
		# Trains set out along it a headway apart, as if they'd been running all day.
		var length := cum[cum.size() - 1]
		var at := 300.0
		while at < length - 200.0:
			(line["trains"] as Array).append({"d": at, "v": VMAX * 0.6, "wait": 0.0})
			at += HEADWAY
		lines.append(line)
		running += (line["trains"] as Array).size()
	stations = d["stations"]
	_build_trains()
	_build_stations(d["platforms"])


func _add_run(k: int, ri: int, a: int, b: int) -> void:
	if not _rail_sq.has(k):
		_rail_sq[k] = []
	(_rail_sq[k] as Array).append([ri, a, b])


## A square's rail lines (in the open).
func draw_square(bt, k: int) -> void:
	for run in _rail_sq.get(k, []):
		var r: Dictionary = rails[int(run[0])]
		if bool(r["t"]) or str(r["k"]) == "subway" and not bool(r["b"]):
			continue
		var pts: PackedVector2Array = r["pts"]
		var ys: PackedFloat32Array = r["ys"]
		var bridge := bool(r["b"])
		for i in range(int(run[1]), int(run[2])):
			var a := pts[i]
			var b := pts[i + 1]
			var d := (b - a).normalized()
			var nn := Vector2(-d.y, d.x)
			var ya := ys[i]
			var yb := ys[i + 1]
			if bridge:
				for sgn: float in [-1.0, 1.0]:
					bt.wall(s._v3(a + nn * sgn * 2.6, 0), s._v3(b + nn * sgn * 2.6, 0), ya + 0.9, ya - 1.2, s._v3(nn * sgn, 0), Color(0.7, 0.69, 0.66))
				bt.quad(s._v3(a + nn * 2.6, ya - 1.2), s._v3(a - nn * 2.6, ya - 1.2), s._v3(b - nn * 2.6, yb - 1.2), s._v3(b + nn * 2.6, yb - 1.2), Color(0.5, 0.49, 0.47))
				var gy: float = s.ground(a.x, a.y)
				if i % 3 == 1 and ya - gy > 3.5 and not s._pierless(a):  # (not under a bridge that stands on its own piers)
					for q in 4:
						var o := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
						var p0: Vector2 = a + (d * o[q].x + nn * o[q].y) * 0.9
						var p1: Vector2 = a + (d * o[(q + 1) % 4].x + nn * o[(q + 1) % 4].y) * 0.9
						bt.wall(s._v3(p0, 0), s._v3(p1, 0), ya - 1.2, gy - 0.5, s._v3((p0 + p1) / 2.0 - a, 0).normalized(), Color(0.68, 0.67, 0.64))
			bt.quad(s._v3(a + nn * 1.6, ya + 0.08), s._v3(a - nn * 1.6, ya + 0.08), s._v3(b - nn * 1.6, yb + 0.08), s._v3(b + nn * 1.6, yb + 0.08), Color(0.46, 0.43, 0.4))
			for sgn: float in [-1.0, 1.0]:
				var off := nn * sgn * GAUGE / 2.0
				bt.quad(s._v3(a + off + nn * 0.05, ya + 0.24), s._v3(a + off - nn * 0.05, ya + 0.24), s._v3(b + off - nn * 0.05, yb + 0.24), s._v3(b + off + nn * 0.05, yb + 0.24), Color(0.58, 0.56, 0.54))


## The height of the nearest open rail to a place, within reach (or NAN).
func rail_y(p: Vector2, reach: float) -> float:
	var best := NAN
	var gap := reach
	for run in _rail_sq.get(s._square_of(p), []):
		var r: Dictionary = rails[int(run[0])]
		var pts: PackedVector2Array = r["pts"]
		for i in range(int(run[1]), int(run[2]) + 1):
			var dd := pts[i].distance_to(p)
			if dd < gap:
				gap = dd
				best = NAN if bool(r["t"]) else (r["ys"] as PackedFloat32Array)[i]
	return best


## Platforms (a metre above the rails beside them, with a canopy), the M signs at the subway's entrances,
## and the stations' names.
func _build_stations(platforms: Array) -> void:
	var bt = s.new_tri()
	var glow = s.new_tri()
	for pl in platforms:
		var flat: Array = pl["p"]
		var poly := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			poly.append(Vector2(float(flat[i]), float(flat[i + 1])))
		if poly.size() < 3:
			continue
		var c := Vector2.ZERO
		for q in poly:
			c += q
		c /= poly.size()
		var ry := rail_y(c, 30.0)
		if is_nan(ry):
			continue  # beside a line in a tunnel, or no line near: underground
		var y := ry + 1.0
		var tris := Geometry2D.triangulate_polygon(poly)
		for t in range(0, tris.size(), 3):
			bt.v.append_array([s._v3(poly[tris[t]], y), s._v3(poly[tris[t + 1]], y), s._v3(poly[tris[t + 2]], y)])
			bt.v.append_array([s._v3(poly[tris[t]], y + 4.2), s._v3(poly[tris[t + 1]], y + 4.2), s._v3(poly[tris[t + 2]], y + 4.2)])
			for z in 3:
				bt.n.append(Vector3.UP)
				bt.c.append(Color(0.72, 0.7, 0.66))
			for z in 3:
				bt.n.append(Vector3.UP)
				bt.c.append(Color(0.55, 0.57, 0.6))
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var e := (b - a).normalized()
			bt.wall(s._v3(a, 0), s._v3(b, 0), y, y - 1.3, Vector3(e.y, 0, -e.x), Color(0.6, 0.59, 0.56))
			if i % 3 == 0:
				bt.wall(s._v3(a, 0), s._v3(a + e * 0.25, 0), y + 4.2, y, Vector3(e.y, 0, -e.x), Color(0.45, 0.47, 0.5))
	for st in stations:
		var p := Vector2(float(st["p"][0]), float(st["p"][1]))
		var y: float = s.ground(p.x, p.y)
		if str(st["k"]) == "subway_entrance":
			s._prism(bt, Vector3(p.x, y, p.y), 0.12, 3.2, 6, Color(0.15, 0.15, 0.16))
			s._box3(glow, Vector3(p.x, y + 3.6, p.y), Vector3(0.9, 0.9, 0.9), Color(0.95, 0.95, 0.95))
			var lb := Label3D.new()
			lb.text = "M"
			lb.font_size = 64
			lb.pixel_size = 0.012
			lb.modulate = Color(0.08, 0.08, 0.08)
			lb.outline_size = 0
			lb.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			lb.position = Vector3(p.x, y + 3.6, p.y)
			lb.visibility_range_end = 450.0
			s.add_child(lb)
		elif str(st["n"]) != "":
			var ry := rail_y(p, 60.0)
			var lb := Label3D.new()
			lb.text = "M · " + str(st["n"])
			lb.font_size = 26
			lb.pixel_size = 0.1
			lb.outline_size = 8
			lb.modulate = Color(0.75, 0.88, 1.0)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.position = Vector3(p.x, (ry if not is_nan(ry) else y) + 14.0, p.y)
			lb.visibility_range_begin = 60.0
			lb.visibility_range_end = 1600.0
			s.add_child(lb)
	var mi = bt.commit(s.mat)
	mi.name = "Stations"
	s.add_child(mi)
	var gm = glow.commit(s.glow_mat)
	gm.name = "MetroSigns"
	s.add_child(gm)


func _build_trains() -> void:
	for line in lines:
		var cars := 3 if bool(line["light"]) else 6
		_slots += (line["trains"] as Array).size() * cars
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.metallic = 0.3
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _car_mesh()
	_mm.instance_count = _slots
	_buf.resize(_slots * 16)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Trains"
	mmi.multimesh = _mm
	mmi.material_override = m
	mmi.custom_aabb = AABB(Vector3(s.x0, -100.0, s.z0), Vector3(s.nx * s.square, 900.0, s.nz * s.square))
	s.add_child(mmi)
	_write_all()


## A rail car, 27 m (scaled for a subway car), its nose to -Z: a silver body, a band in its line's colour
## (from the instance's colour), dark windows.
func _car_mesh() -> ArrayMesh:
	var t = s.new_tri()
	s._box3(t, Vector3(0, 2.1, 0), Vector3(2.65, 2.6, LIGHT_CAR - 0.6), Color(1, 1, 1))
	s._box3(t, Vector3(0, 0.55, 0), Vector3(2.4, 0.6, LIGHT_CAR - 2.0), Color(0.25, 0.25, 0.26))
	s._box3(t, Vector3(0, 2.55, 0), Vector3(2.68, 0.9, LIGHT_CAR - 1.2), Color(0.18, 0.2, 0.24))
	s._box3(t, Vector3(0, 3.5, 0), Vector3(1.0, 0.3, 4.0), Color(0.3, 0.3, 0.32))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = t.v
	arr[Mesh.ARRAY_NORMAL] = t.n
	arr[Mesh.ARRAY_COLOR] = t.c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func step(delta: float) -> void:
	_t += delta
	for line in lines:
		var cum: PackedFloat32Array = line["cum"]
		var length := cum[cum.size() - 1]
		var stops: PackedFloat32Array = line["stops"]
		for train: Dictionary in line["trains"]:
			if float(train["wait"]) > 0.0:
				train["wait"] = float(train["wait"]) - delta
				if float(train["wait"]) <= 0.0 and float(train["d"]) >= length - 1.0:
					train["d"] = 0.0  # its next run, from the other end
				continue
			var dd := float(train["d"])
			var v := float(train["v"])
			# The next stop ahead (or the end of the line).
			var next := length
			var q := stops.bsearch(dd + 0.5)
			if q < stops.size():
				next = stops[q]
			var to_go := next - dd
			var want := minf(VMAX, sqrt(maxf(2.0 * ACC * to_go, 0.0)))
			v = move_toward(v, want, ACC * 1.5 * delta)
			dd = minf(dd + maxf(v, 0.8) * delta, next)
			if dd >= next - 0.2:
				dd = next
				v = 0.0
				train["wait"] = DWELL if next < length - 1.0 else 60.0
				if next < length - 1.0:
					dd = next + 0.6  # so it's past this stop when it sets out again
			train["d"] = dd
			train["v"] = v
	_write_all()


func _write_all() -> void:
	var slot := 0
	for line in lines:
		var light := bool(line["light"])
		var cars := 3 if light else 6
		var car_len := LIGHT_CAR if light else SUBWAY_CAR
		var pts: PackedVector2Array = line["pts"]
		var ys: PackedFloat32Array = line["ys"]
		var u: PackedByteArray = line["u"]
		var cum: PackedFloat32Array = line["cum"]
		var col: Color = (line["colour"] as Color).lerp(Color(0.85, 0.86, 0.88), 0.45)
		for train: Dictionary in line["trains"]:
			for c in cars:
				var at := float(train["d"]) - c * (car_len + 1.0) - car_len / 2.0
				var o := slot * 16
				slot += 1
				var j := clampi(cum.bsearch(at) - 1, 0, cum.size() - 2)
				if at < 0.0 or u[j] == 1 or u[j + 1] == 1:
					for z in 12:
						_buf[o + z] = 0.0
					continue
				var t := clampf((at - cum[j]) / maxf(cum[j + 1] - cum[j], 0.001), 0.0, 1.0)
				var f := (pts[j + 1] - pts[j]).normalized()
				var p := pts[j].lerp(pts[j + 1], t)
				var sc := car_len / LIGHT_CAR
				_buf[o] = -f.y
				_buf[o + 1] = 0.0
				_buf[o + 2] = -f.x * sc
				_buf[o + 3] = p.x
				_buf[o + 4] = 0.0
				_buf[o + 5] = 1.0
				_buf[o + 6] = 0.0
				_buf[o + 7] = lerpf(ys[j], ys[j + 1], t) + 0.25
				_buf[o + 8] = f.x
				_buf[o + 9] = 0.0
				_buf[o + 10] = -f.y * sc
				_buf[o + 11] = p.y
				_buf[o + 12] = col.r
				_buf[o + 13] = col.g
				_buf[o + 14] = col.b
				_buf[o + 15] = 1.0
	_mm.buffer = _buf
