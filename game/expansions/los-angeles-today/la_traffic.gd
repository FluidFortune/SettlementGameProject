extends RefCounted
## The region's traffic. The roads are filled at a busy weekday's density (DENSITY, cars per kilometre of
## lane), and the cars on them are driven one by one within ZONE of where you're looking: as you go, the
## roads ahead fill with cars and those left behind are let go. region_cars is how many the whole region's
## roads hold at that density; live is how many are being driven.
##
## Each car is in one lane of one road and keeps behind the car ahead of it in that lane (the lane's
## cars are a chain: each knows the one ahead and the one behind). At the end of the road it waits
## for a green light where there is one, and for room in the lane it's turning into, then takes one
## of the roads that carry on from there (mostly straight on). Cars that drive out of the zone leave it,
## and as many come into it by the roads leading in, so it keeps its traffic.
##
## So many can't each be worked out every frame. A sixteenth of them are worked out each frame (each
## car every sixteenth frame, over the time since it last was); in between, the graphics card carries
## each car on along its heading at its speed, no further than it was found free to go. They're
## drawn as a few multimeshes with a shader (car.gdshader), not as nodes.

const CHUNKS := 16
const CAP := 160000  # cars that can be driven at once
var ZONE := 3600.0  # roads in squares this close to where you're looking are driven (a scene may set it lower)
const MOVE := 500.0  # the zone is moved when you've gone this far from its middle
const NEAR := 2700.0  # cars nearer the camera than this are worked out every time their turn comes
const FAR_EVERY := 5  # those further, every fifth time
const GAP := 7.5  # from the front of one car to the front of the next, standing
const ACCEL := 2.4
const BRAKE := 4.5
const LANE := 3.3
const FWY_LANE := 3.66
## Cars per kilometre of lane, by road: a busy weekday afternoon. (Half as many again as the 100,000 cars
## on the first, smaller map came to: the owner, 9 Dec, "Up the street numbers".)
const DENSITY := {"motorway": 87.0, "trunk": 64.0, "motorway_link": 47.0, "trunk_link": 41.0, "primary": 70.0, "primary_link": 35.0,
	"secondary": 58.0, "secondary_link": 29.0, "tertiary": 35.0, "tertiary_link": 23.0, "residential": 11.7, "unclassified": 11.7}

var s  # the scene (la.gd)
var n := CAP  # car slots
var live := 0  # cars being driven
var region_cars := 0
var alive := PackedByteArray()
var _free := PackedInt32Array()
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
var _zero := PackedByteArray()  # let go, still to be taken off the screen
# Per road, kept flat for speed (filled in when a road first comes into the zone): its length, width,
# height above the ground, speed, lanes each way, the signal at each end and whether that end runs along
# the signal's first way; and whether it's in the zone now.
var r_len := PackedFloat32Array()
var r_w := PackedFloat32Array()
var r_lift := PackedFloat32Array()
var r_speed := PackedFloat32Array()
var r_lanes := PackedInt32Array()  # per road * 2 + (1 going along it, 0 against)
var r_sig := PackedInt32Array()  # per road * 2 + end side
var r_axis_a := PackedByteArray()
var r_live := PackedByteArray()
var r_ready := PackedByteArray()
var _pts: Array = []
var _cum: Array = []
var _ys: Array = []
var _phase := 0
var _focus := Vector2.ZERO
var _zone_at := Vector2(INF, INF)
var _live_roads: Array[int] = []
var head := {}  # lane key -> the front car in it
var tail := {}  # lane key -> the back car
var now := 0.0
var stats := {"through": 0, "left": 0, "came": 0, "red": 0, "zone_moves": 0}
var _entries: Array = []  # [road, way]: where cars come into the zone (roads in it with nothing in it leading into them)
var _entry_w := PackedFloat32Array()
var _owed := 0  # cars that left the zone and haven't come back in yet
var _options := {}  # road * 2 + side -> [[road, way, straightness], ...]
var _frame := 0
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
## The car you drive, as the traffic sees it (set each frame while you drive): the roads it is on or across, each with
## where it is along the road (as mapped) and how far left of the road's middle. A car in a lane it stands in stops
## short of it, and your car can't be driven into theirs (owner, 19 Dec: "the Kettle literally drives THROUGH traffic").
var _block := {}  # road -> Vector2(along, left of middle)
const CAR_R := 1.05  # a car as two circles, 2.5 m apart: 4.6 m by 2.1 m
const CAR_HALF := 1.25


func setup() -> void:
	_rng.seed = 90012
	var nr: int = s.nr
	for arr_name in ["r_len", "r_w", "r_lift", "r_speed"]:
		var a: PackedFloat32Array = get(arr_name)
		a.resize(nr)
		set(arr_name, a)
	r_lanes.resize(nr * 2)
	r_sig.resize(nr * 2)
	r_axis_a.resize(nr * 2)
	r_live.resize(nr)
	r_ready.resize(nr)
	_pts.resize(nr)
	_cum.resize(nr)
	_ys.resize(nr)
	# (Packed arrays are values: each is sized by name, not through a list of them.)
	alive.resize(n)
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
	_zero.resize(n)
	_free.resize(n)
	for i in n:
		_free[i] = n - 1 - i
		paint[i] = _rng.randi() % 10
	# How many the region's roads hold at this density.
	var total := 0.0
	for kind in s.lane_km:
		total += float(DENSITY.get(kind, 0.0)) * float(s.lane_km[kind])
	region_cars = int(total * float(s.traffic_density))
	_build_meshes()


func _prep(ri: int) -> void:
	if r_ready[ri] == 1:
		return
	r_ready[ri] = 1
	var r: Dictionary = s.road(ri)
	var kind := str(r["k"])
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
	var pts: PackedVector2Array = r["pts"]
	for side in 2:
		var sig: int = s.sig_of[ri * 2 + side]
		r_sig[ri * 2 + side] = sig
		if sig >= 0:
			var dir := (pts[pts.size() - 1] - pts[pts.size() - 2]) if side == 1 else (pts[0] - pts[1])
			r_axis_a[ri * 2 + side] = 1 if absf(dir.normalized().dot(s._signals[sig]["axis"])) > 0.7 else 0


## Drives the roads near where you're looking: those coming into the zone are filled, those leaving it let go.
func refresh(force := false) -> void:
	var focus: Vector2 = s._focus()
	if not force and focus.distance_to(_zone_at) < MOVE:
		return
	_zone_at = focus
	stats["zone_moves"] = int(stats["zone_moves"]) + 1
	var want := {}
	var sq: float = s.square
	var ci := floori((focus.x - s.x0) / sq)
	var cj := floori((focus.y - s.z0) / sq)
	var span := ceili(ZONE / sq) + 1
	for j in range(maxi(cj - span, 0), mini(cj + span + 1, s.nz)):
		for i in range(maxi(ci - span, 0), mini(ci + span + 1, s.nx)):
			var centre := Vector2(s.x0 + (i + 0.5) * sq, s.z0 + (j + 0.5) * sq)
			if centre.distance_to(focus) > ZONE:
				continue
			var k: int = i + j * s.nx
			for q in range(s.run_off[k], s.run_off[k + 1]):
				var ri: int = s.run_flat[q * 3]
				if want.has(ri) or (s.r_flags[ri] & 2) != 0 or not DENSITY.has(s.kind_of(ri)):
					continue
				want[ri] = true
	var keep: Array[int] = []
	for ri in _live_roads:
		if want.has(ri):
			keep.append(ri)
		else:
			_clear_road(ri)
			r_live[ri] = 0
	var fresh: Array[int] = []
	for ri: int in want:
		if r_live[ri] == 0:
			_prep(ri)
			r_live[ri] = 1
			keep.append(ri)
			fresh.append(ri)
	_live_roads = keep
	_options.clear()
	for ri in fresh:
		_populate(ri)
	# Where cars come into the zone: the starts of roads in it that nothing in it leads into.
	_entries.clear()
	_entry_w.clear()
	var sum := 0.0
	for ri in _live_roads:
		var r: Dictionary = s.road(ri)
		for w: int in s._dirs(r):
			var start_side := 0 if w > 0 else 1  # the end it sets out from
			var into := false
			for e in s.ends_of(ri, start_side):
				if (e >> 1) != ri and r_live[e >> 1] == 1:
					into = true
					break
			if not into:
				sum += float(DENSITY[str(r["k"])]) * lanes(r, w)
				_entries.append([ri, w])
				_entry_w.append(sum)


## Fills a road's lanes at its density, as far as there are cars to spare.
func _populate(ri: int) -> void:
	var r: Dictionary = s.road(ri)
	var length := r_len[ri]
	for w: int in s._dirs(r):
		for l in lanes(r, w):
			var want := float(DENSITY[str(r["k"])]) * float(s.traffic_density) * length / 1000.0
			var room := int(length / (GAP + 1.5))
			var k := mini(int(want) + (1 if _rng.randf() < want - int(want) else 0), room)
			if k <= 0:
				continue
			var key := lane_key(ri, w, l)
			var spacing := length / k
			# From the back of the lane to the front: each new car is ahead of the one before.
			var prev := -1
			for j in k:
				if _free.is_empty():
					break
				var i := _alloc()
				_zero[i] = 0
				road[i] = ri
				way[i] = w
				lane[i] = l
				prog[i] = clampf(spacing * (j + 0.5) + _rng.randf_range(-0.25, 0.25) * maxf(spacing - GAP, 0.0), 0.0, length - 0.1)
				vmax[i] = speed_of(r, l) * _rng.randf_range(0.88, 1.08)
				lat[i] = offset(r, w, l)
				vel[i] = vmax[i] * 0.7
				next_road[i] = -1
				ahead[i] = -1
				behind[i] = prev
				last[i] = now
				if prev >= 0:
					ahead[prev] = i
				else:
					tail[key] = i
				prev = i
				_find_seg(i)
			if prev >= 0:
				head[key] = prev


## Lets go every car on a road.
func _clear_road(ri: int) -> void:
	for w in [1, -1]:
		for l in 8:
			var key := lane_key(ri, w, l)
			var i: int = tail.get(key, -1)
			while i >= 0:
				var nxt := ahead[i]
				_kill(i)
				i = nxt
			head.erase(key)
			tail.erase(key)


func _alloc() -> int:
	var i := _free[_free.size() - 1]
	_free.resize(_free.size() - 1)
	alive[i] = 1
	live += 1
	skip[i] = 0
	held[i] = 0.0
	return i


func _kill(i: int) -> void:
	if alive[i] == 0:
		return
	alive[i] = 0
	live -= 1
	_free.append(i)
	ahead[i] = -1
	behind[i] = -1
	_zero[i] = 1  # taken off the screen when its chunk is next written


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


func _find_seg(i: int) -> void:
	var cum: PackedFloat32Array = _cum[road[i]]
	var at := prog[i] if way[i] > 0 else r_len[road[i]] - prog[i]
	seg[i] = clampi(cum.bsearch(at) - 1, 0, cum.size() - 2)


## The roads in the zone that carry on from the end of one, with how straight on each is.
func options(ri: int, side: int) -> Array:
	var k := ri * 2 + side
	if not _options.has(k):
		var pts: PackedVector2Array = _pts[ri]
		var heading := (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized() if side == 1 else (pts[0] - pts[1]).normalized()
		var out: Array = []
		for e in s.ends_of(ri, side):
			var r2i: int = e >> 1
			if r2i == ri or r_live[r2i] == 0:
				continue
			var w2 := 1 if (e & 1) == 0 else -1
			if not (s._dirs(s.road(r2i)) as Array).has(w2):
				continue
			var p2: PackedVector2Array = _pts[r2i]
			var h2 := (p2[1] - p2[0]).normalized() if w2 > 0 else (p2[p2.size() - 2] - p2[p2.size() - 1]).normalized()
			out.append([r2i, w2, heading.dot(h2)])
		_options[k] = out
	return _options[k]


func _choose(i: int) -> void:
	var opts := options(road[i], 1 if way[i] > 0 else 0)
	if opts.is_empty():
		next_road[i] = -2  # nowhere: it leaves the zone here (or turns off where nothing is driven)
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
	lat[i] = offset(s.road(ri), w, l)
	_find_seg(i)


## Brings a car in at one of the roads into the zone. False if there was no room at the one tried.
func _come_in(i: int) -> bool:
	if _entries.is_empty():
		return false
	var at := _entry_w.bsearch(_rng.randf() * _entry_w[_entry_w.size() - 1])
	var pick: Array = _entries[clampi(at, 0, _entries.size() - 1)]
	var r: Dictionary = s.road(int(pick[0]))
	var l := _rng.randi() % lanes(r, int(pick[1]))
	if not _room(lane_key(int(pick[0]), int(pick[1]), l)):
		return false
	_join(i, int(pick[0]), int(pick[1]), l, 0.0)
	vel[i] = vmax[i] * 0.5
	last[i] = now
	# Into its batch's buffer now: the batch may not be worked out again for up to 16 frames, and till then the slot
	# would still hold the car that last had it.
	_write(_buf[i % CHUNKS], floori(float(i) / CHUNKS) * 16, i)
	stats["came"] = int(stats["came"]) + 1
	return true


## Leaves the zone: let go, and owed back at one of the ways in.
func _leave(i: int) -> void:
	_unlink(i)
	_kill(i)
	stats["left"] = int(stats["left"]) + 1
	_owed += 1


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
	if _block.has(ri):
		var b: Vector2 = _block[ri]
		var you := b.x if way[i] > 0 else length - b.x
		if you > p - 2.0 and absf(b.y - lat[i] * float(way[i])) < 2.6:
			room = minf(room, you - p - 6.0)
	var to_end := length - p
	var side := 1 if way[i] > 0 else 0
	if next_road[i] >= 0 and r_live[next_road[i]] == 0:
		next_road[i] = -1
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
			_leave(i)  # out of the zone (or up a road nothing's driven on)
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
		_leave(i)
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


## Works out a share of the cars and sends them to the graphics card. Those near where the camera
## is looking are worked out each time their turn comes; those further off, every few times.
func step(delta: float) -> void:
	now += delta
	_phase = s._phase()
	if _frame % 30 == 0:
		refresh()
	_focus = s._focus()
	# Cars that left come back in by the ways in, a few each frame.
	var tries := mini(_owed, 60)
	while tries > 0 and not _free.is_empty():
		tries -= 1
		var slot := _alloc()
		_zero[slot] = 0
		if _come_in(slot):
			_owed -= 1
		else:
			alive[slot] = 0
			live -= 1
			_free.append(slot)
	var near2 := NEAR * NEAR
	var c := _frame % CHUNKS
	_frame += 1
	var buf: PackedFloat32Array = _buf[c]
	var k := 0
	var i := c
	while i < n:
		if alive[i] == 1:
			var o := k * 16
			if skip[i] > 0:
				skip[i] -= 1
			else:
				_step(i)
				if alive[i] == 1:
					_write(buf, o, i)
					if Vector2(buf[o + 3], buf[o + 11]).distance_squared_to(_focus) > near2:
						skip[i] = FAR_EVERY - 1
				else:
					for q in 16:
						buf[o + q] = 0.0
					_zero[i] = 0
		elif _zero[i] == 1:
			_zero[i] = 0
			var o := k * 16
			for q in 16:
				buf[o + q] = 0.0
		k += 1
		i += CHUNKS
	_buf[c] = buf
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
	buf[o + 1] = 0.0
	buf[o + 2] = -f.x
	buf[o + 3] = p.x
	buf[o + 4] = 0.0
	buf[o + 5] = 1.0
	buf[o + 6] = 0.0
	buf[o + 7] = lerpf(ys[j], ys[j + 1], t) + r_lift[ri]
	buf[o + 8] = f.x
	buf[o + 9] = 0.0
	buf[o + 10] = -f.y
	buf[o + 11] = p.y
	# Speed, when, how far it may be carried on before it's worked out again, its paint.
	var free := r_len[ri] - prog[i] + 4.0
	var a := ahead[i]
	if a >= 0:
		free = minf(free, prog[a] - prog[i] - GAP)
	if _block.has(ri):
		free = 0.0
	buf[o + 12] = vel[i]
	buf[o + 13] = now
	buf[o + 14] = clampf(free, 0.0, vel[i] * 0.6)
	buf[o + 15] = float(paint[i])


## Where your car is (while you drive; `on` false when you don't), and how high: the roads it's on or across, for the cars on them.
func set_player(p: Vector2, y: float, on: bool) -> void:
	_block = near_roads(p, y) if on else {}


## The roads at `p` (on or across, at about height `y`): road -> Vector2(where along it as mapped, how far left of its
## middle).
func near_roads(p: Vector2, y: float) -> Dictionary:
	var found := {}
	var key := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	var best := {}
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for sg: Vector2i in s._segs_near(key + Vector2i(dx, dz)):
				var ri := sg.x
				if ri >= r_ready.size() or r_ready[ri] == 0:
					continue
				var pts: PackedVector2Array = _pts[ri]
				var a := pts[sg.y]
				var ab := pts[sg.y + 1] - a
				var l2 := maxf(ab.length_squared(), 0.0001)
				var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				var q := a + ab * t
				var d := p.distance_to(q)
				if d > r_w[ri] / 2.0 + 3.0 or d >= float(best.get(ri, INF)):
					continue
				var ys: PackedFloat32Array = _ys[ri]
				if absf(lerpf(ys[sg.y], ys[sg.y + 1], t) + r_lift[ri] - y) > 3.5:
					continue  # a road over or under yours
				best[ri] = d
				var dir := ab / sqrt(l2)
				var cum: PackedFloat32Array = _cum[ri]
				found[ri] = Vector2(cum[sg.y] + t * sqrt(l2), (p - q).dot(Vector2(-dir.y, dir.x)))
	return found


## Where a car is now, from how far it has come (not the graphics card's carrying on): [x, z, along x, along z].
func pose(i: int) -> Array:
	var ri := road[i]
	var pts: PackedVector2Array = _pts[ri]
	var cum: PackedFloat32Array = _cum[ri]
	var j := seg[i]
	var at := prog[i] if way[i] > 0 else r_len[ri] - prog[i]
	var t := clampf((at - cum[j]) / maxf(cum[j + 1] - cum[j], 0.001), 0.0, 1.0)
	var f := (pts[j + 1] - pts[j]).normalized() * float(way[i])
	return [pts[j].lerp(pts[j + 1], t) + Vector2(-f.y, f.x) * lat[i], f]


## How much room your car would have at `p` facing `heading` (negative: it would be in another car), from the cars on
## the roads it's on or across.
func room_at(p: Vector2, heading: Vector2, y: float) -> float:
	var least := INF
	var roads := near_roads(p, y)
	for ri: int in roads:
		var b: Vector2 = roads[ri]
		var nl := r_lanes.size()
		for w in [1, -1]:
			var per := r_lanes[ri * 2 + (1 if w > 0 else 0)] if ri * 2 + 1 < nl else 0
			for l in per:
				var i: int = head.get(lane_key(ri, w, l), -1)
				var guard := 0
				while i >= 0 and guard < 400:
					guard += 1
					var along := prog[i] if w > 0 else r_len[ri] - prog[i]
					if absf(along - b.x) < 14.0:
						var ps: Array = pose(i)
						var c: Vector2 = ps[0]
						var f: Vector2 = ps[1]
						for u in [-CAR_HALF, CAR_HALF]:
							for v in [-CAR_HALF, CAR_HALF]:
								least = minf(least, (p + heading * u).distance_to(c + f * v) - CAR_R * 2.0)
					i = behind[i]
	return least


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
		buf.resize(count * 16)  # all zero: no car there yet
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
