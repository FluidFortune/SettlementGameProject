extends RefCounted
## The city's traffic: 100,000 cars on its freeways and streets.
##
## Each car is in one lane of one road and keeps behind the car ahead of it in that lane (the lane's
## cars are a chain: each knows the one ahead and the one behind). At the end of the road it waits
## for a green light where there is one, and for room in the lane it's turning into, then takes one
## of the roads that carry on from there (mostly straight on). Cars leave by the roads off the map
## and come in by the roads onto it, so the city keeps its traffic.
##
## So many can't each be worked out every frame. A tenth of them are worked out each frame (each
## car every tenth frame, over the time since it last was); in between, the graphics card carries
## each car on along its heading at its speed, no further than it was found free to go. They're
## drawn as a few multimeshes with a shader (car.gdshader), not as nodes.

const CHUNKS := 16
const NEAR := 2700.0  # cars nearer the camera than this are worked out every time their turn comes
const FAR_EVERY := 5  # those further, every fifth time
const GAP := 7.5  # from the front of one car to the front of the next, standing
const ACCEL := 2.4
const BRAKE := 4.5
const LANE := 3.3
const FWY_LANE := 3.66
## Cars per kilometre of lane, by road, before the total is scaled to the number wanted.
const DENSITY := {"motorway": 30.0, "trunk": 22.0, "motorway_link": 16.0, "trunk_link": 14.0, "primary": 24.0, "primary_link": 12.0,
	"secondary": 20.0, "secondary_link": 10.0, "tertiary": 12.0, "tertiary_link": 8.0, "residential": 4.0, "unclassified": 4.0}

var s  # the scene (la.gd)
var n := 0
var road := PackedInt32Array()
var way := PackedInt32Array()  # +1 along the road as mapped, -1 against
var lane := PackedInt32Array()
var seg := PackedInt32Array()  # which stretch of the road's line it's on
var prog := PackedFloat32Array()  # how far it has come along the road, the way it's going
var vel := PackedFloat32Array()
var vmax := PackedFloat32Array()
var last := PackedFloat32Array()  # when it was last worked out
var ahead := PackedInt32Array()  # the car in front in its lane, or -1
var behind := PackedInt32Array()
var next_road := PackedInt32Array()  # where it's going next (-1: not chosen yet)
var next_way := PackedInt32Array()
var paint := PackedByteArray()
var held := PackedFloat32Array()  # how long it has been standing
var lat := PackedFloat32Array()  # how far right of its road's middle it drives
var skip := PackedByteArray()  # far cars: turns left before it's worked out again
# Per road, kept flat for speed: its length, width, height above the ground, speed, lanes each way,
# the signal at each end and whether that end runs along the signal's first way.
var r_len := PackedFloat32Array()
var r_w := PackedFloat32Array()
var r_lift := PackedFloat32Array()
var r_speed := PackedFloat32Array()
var r_lanes := PackedInt32Array()  # per road * 2 + (1 going along it, 0 against)
var r_sig := PackedInt32Array()  # per road * 2 + end side
var r_axis_a := PackedByteArray()
var _pts: Array = []
var _cum: Array = []
var _ys: Array = []
var _phase := 0
var _focus := Vector2.ZERO
var head := {}  # lane key -> the front car in it
var tail := {}  # lane key -> the back car
var now := 0.0
var stats := {"through": 0, "left": 0, "came": 0, "red": 0}
var _roads: Array = []  # indices of the roads cars drive on
var _ok := PackedByteArray()  # per road: 1 if cars drive on it
var _entries: Array = []  # [road, way]: where cars come onto the map (roads with nothing leading into them)
var _entry_w := PackedFloat32Array()
var _options := {}  # road * 2 + side -> [[road, way, straightness], ...]
var _frame := 0
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func setup(count: int) -> void:
	_rng.seed = 90012
	var nr: int = s.roads.size()
	_ok.resize(nr)
	r_len.resize(nr)
	r_w.resize(nr)
	r_lift.resize(nr)
	r_speed.resize(nr)
	r_lanes.resize(nr * 2)
	r_sig.resize(nr * 2)
	r_sig.fill(-1)
	r_axis_a.resize(nr * 2)
	_pts.resize(nr)
	_cum.resize(nr)
	_ys.resize(nr)
	var weight := 0.0
	var plan: Array = []  # [road, way, lane, cars wanted]
	for ri in s.roads.size():
		var r: Dictionary = s.roads[ri]
		var kind := str(r["k"])
		if not DENSITY.has(kind) or bool(r["t"]) or (r["pts"] as PackedVector2Array).size() < 2:
			continue
		_ok[ri] = 1
		_roads.append(ri)
		s._len(r)
		r_len[ri] = float(r["len"])
		r_w[ri] = float(r["w"])
		r_lift[ri] = float(s.LIFT.get(kind, 0.1))
		r_speed[ri] = float(s.SPEED.get(kind, 10.0))
		r_lanes[ri * 2 + 1] = lanes(r, 1)
		r_lanes[ri * 2] = lanes(r, -1)
		_pts[ri] = r["pts"]
		_cum[ri] = r["cum"]
		_ys[ri] = r["ys"]
		for side in 2:
			var sig: int = s._sig_at.get(s._key(_end_point(r, side)), -1)
			r_sig[ri * 2 + side] = sig
			if sig >= 0:
				var pts: PackedVector2Array = r["pts"]
				var dir := (pts[pts.size() - 1] - pts[pts.size() - 2]) if side == 1 else (pts[0] - pts[1])
				r_axis_a[ri * 2 + side] = 1 if absf(dir.normalized().dot(s._signals[sig]["axis"])) > 0.7 else 0
		for w: int in s._dirs(r):
			for l in lanes(r, w):
				var want := float(DENSITY[kind]) * float(r["len"]) / 1000.0
				plan.append([ri, w, l, want])
				weight += want
	var scale := float(count) / maxf(weight, 1.0)
	# Each lane gets its share, as many as fit; what doesn't fit goes to the lanes after.
	var spare := 0.0
	var placed: Array = []
	for pl in plan:
		var r: Dictionary = s.roads[int(pl[0])]
		var room := int(float(r["len"]) / (GAP + 1.5))
		var want := float(pl[3]) * scale + spare
		var k := mini(int(want), room)
		if _rng.randf() < want - int(want) and k < room:
			k += 1
		spare = maxf(want - k, 0.0) * 0.5
		if k > 0:
			placed.append([pl[0], pl[1], pl[2], k])
	for pl in placed:
		n += int(pl[3])
	n = mini(n, count)
	# (Packed arrays are values: each is sized by name, not through a list of them.)
	road.resize(n)
	way.resize(n)
	lane.resize(n)
	seg.resize(n)
	ahead.resize(n)
	behind.resize(n)
	next_road.resize(n)
	next_way.resize(n)
	prog.resize(n)
	vel.resize(n)
	vmax.resize(n)
	last.resize(n)
	held.resize(n)
	lat.resize(n)
	skip.resize(n)
	paint.resize(n)
	var i := 0
	for pl in placed:
		if i >= n:
			break
		var ri := int(pl[0])
		var r: Dictionary = s.roads[ri]
		var length := float(r["len"])
		var k := mini(int(pl[3]), n - i)
		var key := lane_key(ri, int(pl[1]), int(pl[2]))
		var spacing := length / k
		# From the back of the lane to the front: each new car is ahead of the one before.
		var prev := -1
		for j in k:
			road[i] = ri
			way[i] = int(pl[1])
			lane[i] = int(pl[2])
			prog[i] = clampf(spacing * (j + 0.5) + _rng.randf_range(-0.25, 0.25) * maxf(spacing - GAP, 0.0), 0.0, length - 0.1)
			vmax[i] = speed_of(r, int(pl[2])) * _rng.randf_range(0.88, 1.08)
			lat[i] = offset(r, int(pl[1]), int(pl[2]))
			vel[i] = vmax[i] * 0.7
			next_road[i] = -1
			ahead[i] = -1
			behind[i] = prev
			if prev >= 0:
				ahead[prev] = i
			else:
				tail[key] = i
			prev = i
			paint[i] = _rng.randi() % 10
			_find_seg(i)
			i += 1
		head[key] = prev
	# Where cars come onto the map: road ends nothing leads into.
	for ri in _roads:
		var r: Dictionary = s.roads[ri]
		for w: int in s._dirs(r):
			var start_side := 0 if w > 0 else 1  # the end it sets out from
			var into := false
			for e in s._ends.get(s._key(_end_point(r, start_side)), []):
				if int(e[0]) != ri:
					into = true
					break
			if not into:
				_entries.append([ri, w])
				_entry_w.append((_entry_w[_entry_w.size() - 1] if not _entry_w.is_empty() else 0.0) + float(DENSITY[str(r["k"])]) * lanes(r, w))
	_build_meshes()


## How many lanes a road has the way a car is going.
func lanes(r: Dictionary, _w: int) -> int:
	var total := maxi(int(r["lanes"]), 1)
	if (s._dirs(r) as Array).size() == 1:
		return mini(total, 8)
	return clampi(total >> 1, 1, 8)


func speed_of(r: Dictionary, l: int) -> float:
	return float(s.SPEED.get(str(r["k"]), 10.0)) * (1.0 - 0.05 * l)


func lane_key(ri: int, w: int, l: int) -> int:
	return (((ri << 1) | (1 if w > 0 else 0)) << 3) | l


## How far right of a road's middle a car in a lane drives (the way it's going).
func offset(r: Dictionary, w: int, l: int) -> float:
	var total := maxi(int(r["lanes"]), 1)
	var kind := str(r["k"])
	if (s._dirs(r) as Array).size() == 1:
		if kind in ["motorway", "motorway_link", "trunk", "trunk_link"]:
			return -float(r["w"]) / 2.0 + 0.6 + FWY_LANE * (l + 0.5)  # lane 0 the inside lane, by the barrier
		return LANE * (l + 0.5 - total / 2.0)
	var per := lanes(r, w)
	var middle := (total - per * 2) * LANE / 2.0  # a centre turn lane, if there's one
	return middle + LANE * (l + 0.5)


func _end_point(r: Dictionary, side: int) -> Vector2:
	var pts: PackedVector2Array = r["pts"]
	return pts[pts.size() - 1] if side == 1 else pts[0]


func _find_seg(i: int) -> void:
	var cum: PackedFloat32Array = _cum[road[i]]
	var at := prog[i] if way[i] > 0 else r_len[road[i]] - prog[i]
	seg[i] = clampi(cum.bsearch(at) - 1, 0, cum.size() - 2)


## The roads that carry on from the end of one, with how straight on each is.
func options(ri: int, side: int) -> Array:
	var k := ri * 2 + side
	if not _options.has(k):
		var r: Dictionary = s.roads[ri]
		var pts: PackedVector2Array = r["pts"]
		var heading := (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized() if side == 1 else (pts[0] - pts[1]).normalized()
		var out: Array = []
		for e in s._ends.get(s._key(_end_point(r, side)), []):
			var r2i := int(e[0])
			if r2i == ri or _ok[r2i] == 0:
				continue
			var r2: Dictionary = s.roads[r2i]
			var w2 := 1 if int(e[1]) == 0 else -1
			if not (s._dirs(r2) as Array).has(w2):
				continue
			var p2: PackedVector2Array = r2["pts"]
			var h2 := (p2[1] - p2[0]).normalized() if w2 > 0 else (p2[p2.size() - 2] - p2[p2.size() - 1]).normalized()
			out.append([r2i, w2, heading.dot(h2)])
		_options[k] = out
	return _options[k]


func _choose(i: int) -> void:
	var opts := options(road[i], 1 if way[i] > 0 else 0)
	if opts.is_empty():
		next_road[i] = -2  # nowhere: it leaves the map here (or turns off where nothing is drawn)
		return
	var total := 0.0
	for o in opts:
		total += 4.0 if float(o[2]) > 0.8 else (1.0 if float(o[2]) > -0.5 else 0.05)
	var pick := _rng.randf() * total
	for o in opts:
		pick -= 4.0 if float(o[2]) > 0.8 else (1.0 if float(o[2]) > -0.5 else 0.05)
		if pick <= 0.0:
			next_road[i] = int(o[0])
			next_way[i] = int(o[1])
			return
	next_road[i] = int(opts[0][0])
	next_way[i] = int(opts[0][1])


func _unlink(i: int) -> void:
	var key := lane_key(road[i], way[i], lane[i])
	var a := ahead[i]
	var b := behind[i]
	if a >= 0:
		behind[a] = b
	else:
		if b >= 0:
			head[key] = b
		else:
			head.erase(key)
	if b >= 0:
		ahead[b] = a
	else:
		if a >= 0:
			tail[key] = a
		else:
			tail.erase(key)
	ahead[i] = -1
	behind[i] = -1


## Is there room at the back of a lane for one more car?
func _room(key: int) -> bool:
	var t: int = tail.get(key, -1)
	return t < 0 or prog[t] > GAP * 1.6


func _join(i: int, ri: int, w: int, l: int, at: float) -> void:
	road[i] = ri
	way[i] = w
	lane[i] = l
	prog[i] = at
	next_road[i] = -1
	var key := lane_key(ri, w, l)
	var t: int = tail.get(key, -1)
	ahead[i] = t
	behind[i] = -1
	if t >= 0:
		behind[t] = i
	else:
		head[key] = i
	tail[key] = i
	vmax[i] = r_speed[ri] * (1.0 - 0.05 * l) * _rng.randf_range(0.88, 1.08)
	lat[i] = offset(s.roads[ri], w, l)
	_find_seg(i)


## Brings a car in at one of the roads onto the map. False if there was no room at the one tried.
func _come_in(i: int) -> bool:
	if _entries.is_empty():
		return false
	var at := _entry_w.bsearch(_rng.randf() * _entry_w[_entry_w.size() - 1])
	var pick: Array = _entries[clampi(at, 0, _entries.size() - 1)]
	var r: Dictionary = s.roads[int(pick[0])]
	var l := _rng.randi() % lanes(r, int(pick[1]))
	if not _room(lane_key(int(pick[0]), int(pick[1]), l)):
		return false
	_join(i, int(pick[0]), int(pick[1]), l, 0.0)
	vel[i] = vmax[i] * 0.5
	stats["came"] = int(stats["came"]) + 1
	return true


## Back into a lane at its start if there's room, else held at the front of the lane it was in.
func _rejoin(i: int, ri: int, w: int, l: int, length: float) -> void:
	if _room(lane_key(ri, w, l)):
		_join(i, ri, w, l, 0.0)
	else:
		_park_at_end(i, length)


## One car, worked out over the time since it last was.
func _step(i: int) -> void:
	var dt := minf(now - last[i], 2.0)
	last[i] = now
	if dt <= 0.0:
		return
	var ri := road[i]
	var length := r_len[ri]
	var p := prog[i]
	var v := vel[i]
	var room := INF
	var a := ahead[i]
	if a >= 0:
		room = prog[a] - p - GAP
	var to_end := length - p
	var side := 1 if way[i] > 0 else 0
	if to_end < 60.0:
		if next_road[i] == -1:
			_choose(i)
		var sig := r_sig[ri * 2 + side]
		var stop_line := to_end - minf(r_w[ri] * 0.3 + 2.0, 8.0)
		if sig >= 0 and (_phase == 1 or (r_axis_a[ri * 2 + side] == 1) != (_phase == 0)):
			room = minf(room, stop_line)
		elif next_road[i] >= 0:
			var nw := next_way[i]
			var nl := mini(lane[i], r_lanes[next_road[i] * 2 + (1 if nw > 0 else 0)] - 1)
			var t: int = tail.get(lane_key(next_road[i], nw, nl), -1)
			if t >= 0 and prog[t] <= GAP * 1.6:
				room = minf(room, to_end - 0.5)
	var want := minf(vmax[i], sqrt(2.0 * BRAKE * maxf(room, 0.0)))
	v = move_toward(v, want, (ACCEL if want > v else BRAKE * 2.0) * dt)
	if room <= 0.05:
		v = 0.0
	# Never further than there's room for, however long since it was last worked out.
	p += minf(v * dt, maxf(room, 0.0))
	held[i] = held[i] + dt if v < 0.3 else 0.0
	if p >= length:
		var nr := next_road[i]
		if nr == -2 or (nr == -1 and options(ri, side).is_empty()):
			# Off the map (or up a road nothing's drawn on): it comes back in somewhere else.
			_unlink(i)
			stats["left"] = int(stats["left"]) + 1
			if not _come_in(i):
				_rejoin(i, ri, way[i], lane[i], length)
			vel[i] = vmax[i] * 0.5
			return
		if nr >= 0:
			var nw := next_way[i]
			var nl := mini(lane[i], r_lanes[nr * 2 + (1 if nw > 0 else 0)] - 1)
			if _room(lane_key(nr, nw, nl)):
				_unlink(i)
				_join(i, nr, nw, nl, minf(p - length, GAP * 0.5))
				vel[i] = v
				stats["through"] = int(stats["through"]) + 1
				return
		p = length - 0.01
		v = 0.0
	if held[i] > 90.0:
		# Stuck behind something that isn't clearing: it gives up, and is next seen coming in elsewhere.
		_unlink(i)
		if not _come_in(i):
			_rejoin(i, ri, way[i], lane[i], length)
		held[i] = 0.0
		return
	prog[i] = p
	vel[i] = v
	# Its stretch of the road's line.
	var cum: PackedFloat32Array = _cum[ri]
	var at := p if way[i] > 0 else length - p
	var j := seg[i]
	while j < cum.size() - 2 and cum[j + 1] < at:
		j += 1
	while j > 0 and cum[j] > at:
		j -= 1
	seg[i] = j


func _park_at_end(i: int, length: float) -> void:
	# Back in the lane it was in, at the front (it was the front car): stands until there's room.
	var key := lane_key(road[i], way[i], lane[i])
	var h: int = head.get(key, -1)
	if h >= 0:
		prog[h] = minf(prog[h], length - GAP)
	ahead[i] = -1
	behind[i] = h
	if h >= 0:
		ahead[h] = i
	else:
		tail[key] = i
	head[key] = i
	prog[i] = length - 0.01
	vel[i] = 0.0


## Works out a share of the cars and sends them to the graphics card. Those near where the camera
## is looking are worked out each time their turn comes; those out of sight, every few times.
func step(delta: float) -> void:
	now += delta
	if n == 0:
		return
	_phase = s._phase()
	var rig: Node3D = s.rig
	_focus = Vector2(rig.position.x, rig.position.z)
	var near2 := NEAR * NEAR
	var c := _frame % CHUNKS
	_frame += 1
	var buf: PackedFloat32Array = _buf[c]
	var k := 0
	var i := c
	while i < n:
		var o := k * 16
		if skip[i] > 0:
			skip[i] -= 1
		else:
			_step(i)
			if Vector2(buf[o + 3], buf[o + 11]).distance_squared_to(_focus) > near2:
				skip[i] = FAR_EVERY - 1
			_write(buf, o, i)
		k += 1
		i += CHUNKS
	_mm[c].buffer = buf
	mat.set_shader_parameter("now", now)


## Works out every car (for the checks, and after a jump in time).
func step_all(delta: float) -> void:
	for k in CHUNKS:
		step(delta / CHUNKS)


func _write(buf: PackedFloat32Array, o: int, i: int) -> void:
	var ri := road[i]
	var pts: PackedVector2Array = _pts[ri]
	var ys: PackedFloat32Array = _ys[ri]
	var cum: PackedFloat32Array = _cum[ri]
	var j := seg[i]
	var w := way[i]
	var at := prog[i] if w > 0 else r_len[ri] - prog[i]
	var t := clampf((at - cum[j]) / maxf(cum[j + 1] - cum[j], 0.001), 0.0, 1.0)
	var f := (pts[j + 1] - pts[j]).normalized() * float(w)
	var p := pts[j].lerp(pts[j + 1], t) + Vector2(-f.y, f.x) * lat[i]
	# Rows of a 3x4 matrix: its basis turns the car's -Z to face f.
	buf[o] = -f.y
	buf[o + 2] = -f.x
	buf[o + 3] = p.x
	buf[o + 5] = 1.0
	buf[o + 7] = lerpf(ys[j], ys[j + 1], t) + r_lift[ri]
	buf[o + 8] = f.x
	buf[o + 10] = -f.y
	buf[o + 11] = p.y
	# Speed, when, how far it may be carried on before it's worked out again, its paint.
	var free := r_len[ri] - prog[i] + 4.0
	var a := ahead[i]
	if a >= 0:
		free = minf(free, prog[a] - prog[i] - GAP)
	buf[o + 12] = vel[i]
	buf[o + 13] = now
	buf[o + 14] = clampf(free, 0.0, vel[i] * 0.6)
	buf[o + 15] = float(paint[i])


## Where a car is drawn just now (as the graphics card has it, give or take its carrying on).
func position_of(i: int) -> Vector3:
	var buf: PackedFloat32Array = _buf[i % CHUNKS]
	var o := floori(float(i) / CHUNKS) * 16
	return Vector3(buf[o + 3], buf[o + 7], buf[o + 11])


func _build_meshes() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://expansions/los-angeles-today/car.gdshader")
	var mesh := _car_mesh()
	for c in CHUNKS:
		var count := int(ceil(float(n - c) / CHUNKS))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = count
		var buf := PackedFloat32Array()
		buf.resize(count * 16)
		var k := 0
		var i := c
		while i < n:
			last[i] = 0.0
			_write(buf, k * 16, i)
			k += 1
			i += CHUNKS
		mm.buffer = buf
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Cars_%d" % c
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(s.x0, -100.0, s.z0), Vector3(s.nx * s.square, 900.0, s.nz * s.square))
		s.add_child(mmi)
		_mm.append(mm)
		_buf.append(buf)


## A car: a body and a glass cabin (the red channel says which: 1 paint, 0 glass), its nose to -Z.
func _car_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var col := PackedColorArray()
	for part in [[Vector3(0, 0.62, 0), Vector3(1.8, 0.72, 4.5), 1.0], [Vector3(0, 1.22, 0.25), Vector3(1.62, 0.52, 2.3), 0.0]]:
		var c: Vector3 = part[0]
		var h: Vector3 = (part[1] as Vector3) / 2.0
		var paint_or_glass: float = part[2]
		for axis in 3:
			for sgn: float in [-1.0, 1.0]:
				var n3 := Vector3.ZERO
				n3[axis] = sgn
				var u := Vector3.ZERO
				var w := Vector3.ZERO
				u[(axis + 1) % 3] = h[(axis + 1) % 3]
				w[(axis + 2) % 3] = h[(axis + 2) % 3]
				var mid := c + n3 * h[axis]
				var q := [mid - u - w, mid + u - w, mid + u + w, mid - u + w]
				for t in [0, 1, 2, 0, 2, 3]:
					v.append(q[t])
					nn.append(n3)
					# The body's top under the cabin is paint; the cabin's sides glass, its roof paint.
					var g := paint_or_glass
					if paint_or_glass == 0.0 and axis == 1:
						g = 1.0
					col.append(Color(g, g, g))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
